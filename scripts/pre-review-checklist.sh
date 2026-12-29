#!/usr/bin/env bash
# pre-review-checklist.sh -- §11.4.276(H.10)(A1): mechanical pre-review checklist; a review is NOT dispatched while it fails.
# READ-ONLY (git log/diff/show only). Classification: project script.
#
# USAGE  pre-review-checklist.sh [--root DIR] [--limit N] BASE..HEAD
#        pre-review-checklist.sh --prove-failure
# RULES  trailers  every non-merge commit: `Roadmap-Item:` directly above `Co-Authored-By:`, a blank line before that
#                  block, a non-empty author email in <user@host> form
#                  EVERY Co-Authored-By line must carry a non-empty <email>
#        revision  an ADDED docs/**/*.md (extension case-insensitive) carries a Revision header line in its first 40
#                  lines; a MODIFIED one that had it keeps it and changes its value. Accepted forms (a prose mention of
#                  the word does NOT count): table row `| **Revision** | 3 |` or `| Revision | 3 |`; `**Revision:** 3`;
#                  `Revision: 3` (optionally after `>`, `-`, `*`, `_`). The line must start with the word Revision.
#        counts    within one paragraph of one touched .md file's ADDED lines (a blank line, a heading or a new hunk
#                  starts a new paragraph) the same counted noun ("N findings") is not quoted with two different numbers
#                  EXEMPT (operator decision 2026-12-21, docs/governance/OPERATOR-DECISION-GENERATED-SUMMARIES-COUNTS-2026-12-21.md):
#                  exactly the tracker-generated summaries listed in GENSUM (docs/workable-items/Issues_Summary.md and
#                  Fixed_Summary.md, exact paths); every other .md, whatever its name, is still checked. The number of
#                  exempt files in the range is printed on every run when `counts` is on.
#        username  no home-directory path (/home/<name>/, /Users/<name>/, any non-ASCII <name> included) in any added
#                  line; binary files are scanned as bytes (a hit is a finding) and counted in the summary, never skipped
#                  silently (a bare username without a path is NOT detected: honest limit). A name directly after
#                  /home/ or /Users/ is a finding even without a trailing slash (VSC-450). Placeholders allowed: user,
#                  runner, you, me, name, username, example, and exactly $NAME, ${NAME}, %s, %d, a bare `$` (as in
#                  $(whoami)); a name like `$alice-x` or `%alice` after the home prefix are findings (VSC-452).
#                  DELTA-SCANNED DBs (data: `delta_scanned_binaries: [paths]` in docs/governance/review-budget.yaml,
#                  default docs/workable_items.db): the home-path scan reads only the ADDED lines of `sqlite3 .dump`
#                  base-vs-head, never the whole binary (VSC-457). sqlite3 missing / unreadable DB => rc 2, never exempt.
#        slice     changed lines (added + deleted) <= slice_line_limit (--limit, else docs/governance/review-budget.yaml);
#                  each changed BINARY file weighs max(1, ceil(bytes/1024)) lines (its larger side, KiB); over the limit
#                  is a finding carrying split advice (H.1). A delta-scanned DB weighs only the changed lines of its
#                  `sqlite3 .dump` diff (base vs head), not its size.
#                  EXEMPT (operator decision 2026-12-27, docs/governance/OPERATOR-DECISION-EVIDENCE-SLICES-2026-12-27.md; VSC-559):
#                  an EVIDENCE-ONLY range, where EVERY changed path is a plain data file (mode 100644, no `#!` first line) under a path_prefix
#                  of `slice_line_limit_exempt` with one of that entry's extensions (or exact `filenames`, such as SHA256SUMS). Any other changed path
#                  ends the exemption for the whole range: every line counts, evidence lines too. The key is DATA in docs/governance/review-budget.yaml,
#                  read from BASE, never from the PR's own HEAD; no key means no exemption. A used exemption is printed (NOTE).
#                  Only `slice` is relaxed: every other rule still reads the evidence.
#        range    BASE..HEAD is measured from `git merge-base BASE HEAD`, so a branch BEHIND BASE is not charged for (or credited with)
#                 what BASE gained since the branch point (VSC-MB). Policy keys (slice_line_limit_exempt, delta_scanned_binaries)
#                 are still read from the supplied BASE tip. Unrelated histories (no merge base) => rc 2.
#        trailers key is case-sensitive: a lowercase `co-authored-by:` is NOT a trailer here and is a finding (VSC-453).
#        revision  value must be a positive integer (VSC-449).
# LIMITS delta-scanned DBs: a username stored in a BLOB column appears as X'hex' in the dump, so the delta scan cannot see it
#        (honest limit). The list is read from BASE, not from the PR's own HEAD.
#        An EMPTY list `delta_scanned_binaries: []` does NOT disable delta scanning: the key's value is read as empty and the
#        default docs/workable_items.db applies (VSC-458; there is no way to switch the delta scan off by data, use PRC_DISABLE).
#        The key is optional and exists only in the umbrella docs/governance/review-budget.yaml; a repository without it
#        gets the default (VSC-460).
# ROOT   --root defaults to THIS script's own repository (the one containing it); to check another repository pass --root DIR
#        (its toplevel) with a range valid in that repository.
# EXIT   0 clean | 1 finding | 2 cannot determine (bad root/range, EMPTY or reversed range with no commits, no limit,
#        git failure) -- 2 is never a pass
# PRC_SQLITE3=cmd overrides the sqlite3 binary; PRC_PROVE_TARGET=script makes --prove-failure exercise another copy
#   of the script (used to show the battery RED against the old script).
# PRC_DISABLE=rule[,rule]  switches rules off; exists only so --prove-failure can show each rule is what catches its case.
#   `exempt` switches the evidence-only exemption off (stricter, never looser).
set -u
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd); ROOT=$(cd "$HERE/.." && pwd); LIMIT=""; RANGE=""; PROVE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --root) ROOT="${2:-}"; shift 2 ;;
    --limit) LIMIT="${2:-}"; shift 2 ;;
    --prove-failure) PROVE=1; shift ;;
    -h|--help) awk 'NR>1 && /^#/ {print; next} NR>1 {exit}' "$0"; exit 0 ;;
    -*) echo "pre-review-checklist: unknown argument: $1" >&2; exit 2 ;;
    *) RANGE="$1"; shift ;;
  esac
done
SELF="${PRC_PROVE_TARGET:-$HERE/pre-review-checklist.sh}"
SQL3="${PRC_SQLITE3:-sqlite3}"
# a home-path NAME is a placeholder only in these exact forms (VSC-452)
HOMEFN='function bad(n){ if (n ~ /^(user|runner|you|me|name|username|example|\$)$/) return 0; if (n ~ /^\$[A-Za-z_][A-Za-z0-9_]*$/) return 0; if (n ~ /^\$\{[A-Za-z_][A-Za-z0-9_]*\}$/) return 0; if (n ~ /^%[0-9]*[sd]$/) return 0; return 1 }'
HOMETOK='/(home|Users)/[^/[:space:]"\047`<>)(]+'
badtok() { LC_ALL=C awk "$HOMEFN"' { n=$0; sub(/^\/(home|Users)\//,"",n); if (bad(n)) print }'; }
GENSUM="docs/workable-items/Issues_Summary.md docs/workable-items/Fixed_Summary.md"
on() { case ",${PRC_DISABLE:-}," in *",$1,"*) return 1 ;; *) return 0 ;; esac; }

if [ "$PROVE" = 1 ]; then
  W=$(mktemp -d "${TMPDIR:-/tmp}/prc-proof.XXXXXX") || exit 2; trap 'rm -rf "${W:?}"' EXIT INT TERM
  R="$W/fx"; git init -q "$R" || exit 2
  G() { git -C "$R" -c user.name=t -c user.email=t@example.invalid "$@"; }
  MSG=$'subj\n\nbody\n\nRoadmap-Item: VSC-1\nCo-Authored-By: A <a@example.invalid>'
  mkdir -p "$R/docs"; echo base > "$R/docs/x.txt"; G add -A; G commit -q -m base; G branch -M main; BASE=$(G rev-parse HEAD)
  mk() { # branch file-content-writer message
    G switch -q -c "$1" main; eval "$2"; G add -A; G commit -q -m "$3"; } # DANGER-OK: eval runs only fixed fixture-writer literals defined in this --prove-failure block, never external input
  GOODDOC=$'# t\n\n| Revision | 1 |\n\nok\n'
  mk good 'printf "%s" "$GOODDOC" > "$R/docs/good.md"' "$MSG"
  mk trailers 'printf "%s" "$GOODDOC" > "$R/docs/t.md"' $'subj\n\nRoadmap-Item: VSC-1\n\nCo-Authored-By: A <a@example.invalid>'
  mk revision 'printf "# t\n\nno header\n" > "$R/docs/r.md"' "$MSG"
  mk counts 'printf "%s\n3 findings\n5 findings\n" "$GOODDOC" > "$R/docs/c.md"' "$MSG"
  mk username 'printf "%s\n$(printf "/home/%s/x" alice)\n" "$GOODDOC" > "$R/docs/u.md"' "$MSG"
  mk slice 'for i in $(seq 1 60); do echo "l$i"; done > "$R/docs/s.txt"' "$MSG"
  # --- VSC-439..445 fixtures: bad commit per fix + a control that must stay clean ---
  MSG2=$'subj\n\nbody\n\nRoadmap-Item: VSC-1\nCo-Authored-By: A <a@example.invalid>\nCo-Authored-By: B <b@example.invalid>'
  MSG3=$'subj\n\nbody\n\nRoadmap-Item: VSC-1\nCo-Authored-By: A <a@example.invalid>\nCo-Authored-By: B <>'
  mk f2bad 'printf "%s" "$GOODDOC" > "$R/docs/g.md"' "$MSG3"
  mk f2ok 'printf "%s" "$GOODDOC" > "$R/docs/g.md"' "$MSG2"
  mk f3prose 'printf "# t\n\nsee the revision history below\n" > "$R/docs/p.md"' "$MSG"
  mk f3forms 'printf "# a\n\n**Revision:** 2\n" > "$R/docs/a.md"; printf "# b\n\nRevision: 1\n" > "$R/docs/b.md"; printf "# c\n\n| **Revision** | 3 |\n" > "$R/docs/c.md"' "$MSG"
  mk f3upper 'printf "# u\n\nno header\n" > "$R/docs/UP.MD"' "$MSG"
  mk f3upperok 'printf "%s" "$GOODDOC" > "$R/docs/UP.MD"' "$MSG"
  mk f4uni 'printf "%s\n/home/%s/x\n" "$GOODDOC" "милош" > "$R/docs/u.md"' "$MSG"
  mk f4quoted 'printf "%s\n/home/%s/x\n" "$GOODDOC" "alice" > "$R/docs/q \"é\" x.md"' "$MSG"
  mk f4bin 'printf "\000\001/home/%s/y\000" alice > "$R/docs/b.bin"' "$MSG"
  mk f4binok 'printf "\000\001clean\000" > "$R/docs/b.bin"' "$MSG"
  mk f5bin '{ printf "\000"; head -c 61440 /dev/zero | tr "\0" "\1"; } > "$R/docs/big.bin"' "$MSG"
  mk f6diffpara 'printf "%s\n3 findings in alpha\n\n5 findings in beta\n" "$GOODDOC" > "$R/docs/c.md"' "$MSG"
  mk f6upper 'printf "%s\n3 findings\n5 findings\n" "$GOODDOC" > "$R/docs/C.MD"' "$MSG"
  # --- generated-summaries exemption (operator decision 2026-12-21) ---
  SUMTXT=$'| Revision | 1 |\n\n5 rows\n8 rows\n'
  mk gsum 'mkdir -p "$R/docs/workable-items"; printf "%s" "$SUMTXT" > "$R/docs/workable-items/Issues_Summary.md"' "$MSG"
  mk gsumfake 'mkdir -p "$R/docs/workable-items" "$R/docs/other"; printf "%s" "$SUMTXT" > "$R/docs/workable-items/Other_Summary.md"; printf "%s" "$SUMTXT" > "$R/docs/other/Issues_Summary.md"' "$MSG"
  # --- VSC-457 delta-scanned DB fixtures (need sqlite3) + VSC-449/450/452/453 ---
  HM=/home
  command -v "$SQL3" >/dev/null 2>&1 || { echo "UNDET --prove-failure needs sqlite3 for the DB cases" >&2; exit 2; }
  G switch -q -c dbbase main; DB="$R/docs/workable_items.db"
  "$SQL3" "$DB" "create table t(id integer primary key, v text); with recursive c(x) as (select 1 union all select x+1 from c where x<3000) insert into t select x, printf('row %d padding padding padding padding',x) from c; insert into t(v) values ('see $(printf $HM/%s/pre alice)');"
  G add -A; G commit -q -m dbbase "-m" ""; DBB=$(G rev-parse HEAD)
  mkd() { G switch -q -c "$1" dbbase; "$SQL3" "$DB" "$2"; G add -A; G commit -q -m "$3"; }
  mkd dbsmall "update t set v='changed' where id=5" "$MSG"
  mkd dbpre "insert into t(v) values ('unrelated delta')" "$MSG"
  mkd dbhome "insert into t(v) values ('$(printf $HM/%s/y bob)')" "$MSG"
  mkd dbplace "insert into t(v) values ('$HM/\$USER/ok')" "$MSG"
  G switch -q -c dbother dbbase; cp "$DB" "$R/docs/other.db"; "$SQL3" "$R/docs/other.db" "update t set v='c' where id=5"; G add -A; G commit -q -m "$MSG"
  G switch -q -c dbgarb dbbase; printf '\000\001%s/bob/secret' "$HM" > "$DB"; G add -A; G commit -q -m "$MSG"
  G switch -q -c dbcbase main; mkdir -p "$R/docs"; printf '\000\001%s/bob/secret' "$HM" > "$DB"; G add -A; G commit -q -m "$MSG"; CB=$(G rev-parse HEAD)
  G switch -q -c dbcvalid dbcbase; cp "$R/../valid.db" "$DB" 2>/dev/null || "$SQL3" "$DB.n" "create table t(a); insert into t values(1);"; [ -f "$DB.n" ] && mv -f "$DB.n" "$DB"; G add -A; G commit -q -m "$MSG"
  G switch -q -c dbcboth dbcbase; printf '\000\001%s/carol/x' "$HM" > "$DB"; G add -A; G commit -q -m "$MSG"
  G switch -q -c dbevil dbbase; mkdir -p "$R/docs/governance"; head -c 512000 /dev/urandom > "$R/docs/evil.db"; printf 'delta_scanned_binaries: [docs/evil.db]\n' > "$R/docs/governance/review-budget.yaml"; G add -A; G commit -q -m "$MSG"
  # VSC-458: `[]` is not an off switch (fallback to the default DB); VSC-459: a home path stored in a BLOB column is NOT seen
  G switch -q -c dbempty dbbase; mkdir -p "$R/docs/governance"; printf 'delta_scanned_binaries: []\n' > "$R/docs/governance/review-budget.yaml"; G add -A; G commit -q -m "$MSG"; EB=$(G rev-parse HEAD)
  G switch -q -c dbemptyhome dbempty; "$SQL3" "$DB" "insert into t(v) values ('$(printf $HM/%s/z dave)')"; G add -A; G commit -q -m "$MSG"
  G switch -q -c dbblob dbbase; "$SQL3" "$DB" "insert into t(v) values (X'$(printf '%s' "$HM/erin/b" | od -An -tx1 | tr -d ' \n')')"; G add -A; G commit -q -m "$MSG"
  G switch -q main
  mk v449 'printf "# t\n\nRevision: abc\n" > "$R/docs/v.md"' "$MSG"
  mk v449zero 'printf "# t\n\n| Revision | 0 |\n" > "$R/docs/v.md"' "$MSG"
  mk v450 'printf "%s\nsee $HM/%s here\n" "$GOODDOC" carol > "$R/docs/v.md"' "$MSG"
  mk v452 'printf "%s\n$HM/\$%s-x/ $HM/%%%s/y\n" "$GOODDOC" alice alice > "$R/docs/v.md"' "$MSG"
  mk v452ok 'printf "%s\n$HM/\$USER/x $HM/\${USER}/y $HM/%%s/z $HM/\$(whoami)/w\n" "$GOODDOC" > "$R/docs/v.md"' "$MSG"
  mk v453 'printf "%s" "$GOODDOC" > "$R/docs/v.md"' $'subj\n\nRoadmap-Item: VSC-1\nco-authored-by: A <a@example.invalid>'
  # --- VSC-559 slice_line_limit_exempt fixtures (operator decision 2026-12-27): exbase declares the key, main does not ---
  G switch -q -c exbase main; mkdir -p "$R/docs/governance" "$R/evidence"; echo old > "$R/evidence/old.txt"
  seq 1 90 > "$R/evidence/long.txt"; { echo "#!/bin/sh"; seq 1 89; } > "$R/evidence/bang.txt"; seq 1 90 > "$R/evidence/exec.txt"; chmod 755 "$R/evidence/exec.txt"
  printf '# path_prefix: docs/\nslice_line_limit: 50\nslice_line_limit_exempt:\n  # - path_prefix: docs/\n  #   extensions: [txt]\n  - path_prefix: evidence/\n    extensions: [txt, md, json,]\n    filenames: [SHA256SUMS]   # note\n    decision: "x extensions: [sh]"\n  - note: "path_prefix: evidence/"\n    extensions: [log]\n  - path_prefix: evidence/\n    extensions: [csv] and more\nother:\n  - path_prefix: docs/\n    extensions: [txt]\n' > "$R/docs/governance/review-budget.yaml"
  G add -A; G commit -q -m exbase; EXB=$(G rev-parse HEAD); cp "$R/docs/governance/review-budget.yaml" "$W/exkey.yaml"
  mkx() { G switch -q -c "$1" "$2"; mkdir -p "$R/evidence/x" "$R/docs/governance"; eval "$3"; G add -A; G commit -q -m "$MSG"; } # DANGER-OK: eval runs only fixed fixture-writer literals defined in this --prove-failure block, never external input
  mkx ev exbase 'seq 1 90 > "$R/evidence/x/a.txt"'
  mkx evmix exbase 'seq 1 90 > "$R/evidence/x/a.txt"; seq 1 60 > "$R/docs/y.txt"'
  mkx evmix300 exbase 'seq 1 90 > "$R/evidence/x/a.txt"; seq 1 30 > "$R/docs/y.txt"'
  mkx evcode exbase 'seq 1 90 > "$R/evidence/x/run.sh"'
  mkx evlook exbase 'mkdir -p "$R/evidenceX"; seq 1 90 > "$R/evidenceX/a.txt"'
  mkx evdocs exbase 'seq 1 90 > "$R/docs/y.txt"'
  mkx evlink exbase 'seq 1 90 > "$R/evidence/x/a.txt"; ln -s ../../docs/x.txt "$R/evidence/x/l.txt"'
  mkx evname exbase 'seq 1 90 > "$R/evidence/x/SHA256SUMS"'
  mkx evname2 exbase 'seq 1 90 > "$R/evidence/x/run-SHA256SUMS"'
  mkx evname3 exbase 'seq 1 90 > "$R/evidence/x/txt"'
  mkx evhome exbase 'seq 1 90 > "$R/evidence/x/a.txt"; echo "$HM/$(printf %s frank)/x" >> "$R/evidence/x/a.txt"'
  mkx evafter exbase 'mkdir -p "$R/scripts"; seq 1 90 > "$R/evidence/x/a.txt"; echo 1 > "$R/scripts/z.sh"'
  mkx evinner exbase 'mkdir -p "$R/docs/evidence"; seq 1 90 > "$R/docs/evidence/a.txt"'
  mkx evren exbase 'mkdir -p "$R/scripts"; mv "$R/evidence/old.txt" "$R/scripts/old.txt"; seq 1 90 > "$R/evidence/x/a.txt"'
  mkx evjs exbase 'seq 1 90 > "$R/evidence/x/run.js"'
  mkx evnopre exbase 'seq 1 90 > "$R/evidence/x/a.log"'
  mkx evmod exbase 'seq 101 190 > "$R/evidence/long.txt"'
  mkx evdel exbase 'git -C "$R" rm -q evidence/long.txt'
  mkx evunbang exbase 'seq 101 190 > "$R/evidence/bang.txt"'
  mkx evunexec exbase 'seq 101 190 > "$R/evidence/exec.txt"; chmod 644 "$R/evidence/exec.txt"'
  mkx evtext exbase 'seq 1 90 > "$R/evidence/x/a.csv"'
  mkx evcomma exbase 'seq 1 90 > "$R/evidence/x/a.txt,md"'
  mkx evdot exbase 'seq 1 90 > "$R/evidence/x/.txt"'
  mkx evempty exbase 'seq 1 90 > "$R/evidence/x/a."'
  mkx evexec exbase 'seq 1 90 > "$R/evidence/x/a.txt"; chmod 755 "$R/evidence/x/a.txt"'
  mkx evbang exbase '{ echo "#!/bin/sh"; seq 1 89; } > "$R/evidence/x/a.txt"'
  mkl() { G switch -q -c "$1" exbase; mkdir -p "$R/evidence/x"; seq 1 90 > "$R/evidence/x/a.txt"; G add -A; G update-index --add --cacheinfo "160000,$EXB,$2"; G commit -q -m "$MSG"; G switch -q -f main; } # adds a gitlink
  mkl evgit evidence/x/sub.txt; mkl evsub submodules/m
  # VSC-MB: a branch BEHIND main. mbtopic = 10 lines on the old base; mbadv = main + 80 lines merged since; mbbig = 60 lines on the old base
  mk mbtopic 'seq 1 10 > "$R/docs/mbt.txt"' "$MSG"
  mk mbbig 'seq 1 60 > "$R/docs/mbb.txt"' "$MSG"
  G switch -q -c mbadv main; seq 1 80 > "$R/docs/mba.txt"; G add -A; G commit -q -m adv; G switch -q main
  G switch -q -c unrel --orphan 2>/dev/null || G checkout -q --orphan unrel; G rm -rfq . 2>/dev/null; echo u > "$R/u.txt"; G add -A; G commit -q -m "$MSG"; G switch -q main
  mkx evnokey main 'seq 1 90 > "$R/evidence/x/a.txt"'
  mkx addkey main 'cp "$W/exkey.yaml" "$R/docs/governance/review-budget.yaml"; seq 1 90 > "$R/evidence/x/a.txt"'
  mkx addwide main 'printf "slice_line_limit_exempt:\n  - path_prefix: docs/\n    extensions: [txt, yaml]\n" > "$R/docs/governance/review-budget.yaml"; seq 1 90 > "$R/docs/y.txt"'
  G switch -q main
  P=0; F=0; N=0
  chk() { # name want-rc cmd...
    local n="$1" want="$2"; shift 2; local o rc; o=$("$@" 2>&1); rc=$?; N=$((N+1))
    if [ "$rc" = "$want" ]; then P=$((P+1)); echo "ok   $n (rc $rc)"; else F=$((F+1)); echo "FAIL $n: want rc $want got $rc"; echo "$o" | sed 's/^/     /'; fi; }
  has() { local rule="$1" b="$2" o; o=$(bash "$SELF" --root "$R" --limit 50 "$BASE..$b" 2>&1); case "$o" in *"FINDING $rule "*) return 0 ;; *) echo "$o" >&2; return 1 ;; esac; }
  chk "control: good commit is clean" 0 bash "$SELF" --root "$R" --limit 50 "$BASE..good"
  for r in trailers revision counts username slice; do
    chk "M-$r: bad commit is a finding (rc 1)" 1 bash "$SELF" --root "$R" --limit 50 "$BASE..$r"
    chk "M-$r: the $r finding is named" 0 has "$r" "$r"
    chk "M-$r: with rule $r disabled the case passes" 0 env PRC_DISABLE="$r" bash "$SELF" --root "$R" --limit 50 "$BASE..$r"
  done
  chk "F1: empty range H..H is rc 2" 2 bash "$SELF" --root "$R" --limit 50 "$BASE..$BASE"
  chk "F1: reversed range is rc 2" 2 bash "$SELF" --root "$R" --limit 50 "good..$BASE"
  chk "F2: second Co-Authored-By without email is a finding" 0 has trailers f2bad
  chk "F2 control: two valid Co-Authored-By lines are clean" 0 bash "$SELF" --root "$R" --limit 50 "$BASE..f2ok"
  chk "F3: prose mention of revision is a finding" 0 has revision f3prose
  chk "F3 control: the documented Revision forms are clean" 0 bash "$SELF" --root "$R" --limit 50 "$BASE..f3forms"
  chk "F3/F6: uppercase .MD without header is a finding" 0 has revision f3upper
  chk "F3/F6 control: uppercase .MD with header is clean" 0 bash "$SELF" --root "$R" --limit 50 "$BASE..f3upperok"
  chk "F4: non-ASCII username path is a finding" 0 has username f4uni
  chk "F4: quoted filename keeps its label" 0 bash -c 'bash "$1" --root "$2" --limit 50 "$3..f4quoted" | grep -qF "docs/q \"é\" x.md: home path"' _ "$SELF" "$R" "$BASE"
  chk "F4: binary file with a home path is a finding" 0 has username f4bin
  chk "F4 control: clean binary passes (and is noted, not silent)" 0 bash "$SELF" --root "$R" --limit 50 "$BASE..f4binok"
  chk "F5: a 60 KiB binary counts toward the slice limit" 0 has slice f5bin
  chk "F6: same noun, two numbers, same paragraph in an uppercase .MD is a finding" 0 has counts f6upper
  chk "F6 control: different numbers in different paragraphs are clean" 0 bash "$SELF" --root "$R" --limit 50 "$BASE..f6diffpara"
  chk "F7: -h says --root defaults to the script's own repository" 0 bash -c 'bash "$1" -h | grep -q "defaults to THIS"' _ "$SELF"
  chk "GS1: a tracker-generated summary with mixed counts is exempt (clean)" 0 bash "$SELF" --root "$R" --limit 50 "$BASE..gsum"
  chk "GS1: ...and the exemption count is printed (1 file)" 0 bash -c 'bash "$1" --root "$2" --limit 50 "$3..gsum" | grep -qF "generated summaries exempt by operator decision 2026-12-21: 1 file(s)"' _ "$SELF" "$R" "$BASE"
  chk "GS2: same content in a hand-written doc is still a finding" 0 has counts counts
  chk "GS3: files merely NAMED like a summary (not allow-listed paths) are NOT exempt" 1 bash "$SELF" --root "$R" --limit 50 "$BASE..gsumfake"
  chk "GS3: ...the counts finding is named" 0 has counts gsumfake
  chk "GS4: the exemption count prints on every run, also 0" 0 bash -c 'bash "$1" --root "$2" --limit 50 "$3..good" | grep -qF "exempt by operator decision 2026-12-21: 0 file(s)"' _ "$SELF" "$R" "$BASE"
  hasd() { local rule="$1" b="$2" o; o=$(bash "$SELF" --root "$R" --limit 50 "$DBB..$b" 2>&1); case "$o" in *"FINDING $rule "*) return 0 ;; *) return 1 ;; esac; }
  chk "VSC-457: tiny row change in a 100+ KiB DB stays clean (slice by delta)" 0 bash "$SELF" --root "$R" --limit 50 "$DBB..dbsmall"
  chk "VSC-457: DB with pre-existing placeholder-ish home literal and unrelated delta is clean" 0 bash "$SELF" --root "$R" --limit 50 "$DBB..dbpre"
  chk "VSC-457: a real username added in a DB row is caught" 0 hasd username dbhome
  chk "VSC-457: ...and is rc 1" 1 bash "$SELF" --root "$R" --limit 50 "$DBB..dbhome"
  chk "VSC-457: placeholder added in a DB row is clean" 0 bash "$SELF" --root "$R" --limit 50 "$DBB..dbplace"
  chk "VSC-457: with username disabled the DB home case passes (rule-specific)" 0 env PRC_DISABLE=username bash "$SELF" --root "$R" --limit 50 "$DBB..dbhome"
  chk "VSC-457: sqlite3 missing is rc 2, never exempt" 2 env PRC_SQLITE3=/nonexistent/sqlite3 bash "$SELF" --root "$R" --limit 50 "$DBB..dbsmall"
  chk "VSC-457: an UNLISTED binary DB still weighs by size" 0 hasd slice dbother
  chk "VSC-457: an UNLISTED binary DB is still byte-scanned" 0 hasd username dbother
  chk "VSC-457: listed DB overwritten by a non-database file holding a home path is rc 2" 2 bash "$SELF" --root "$R" --limit 50 "$DBB..dbgarb"
  chk "VSC-457: ...and never clean (old script found it)" 0 bash -c '! bash "$1" --root "$2" --limit 50 "$3..dbgarb" >/dev/null 2>&1' _ "$SELF" "$R" "$DBB"
  chk "VSC-457: corrupt base, valid head is rc 2" 2 bash "$SELF" --root "$R" --limit 50 "$CB..dbcvalid"
  chk "VSC-457: corrupt base and corrupt head is rc 2" 2 bash "$SELF" --root "$R" --limit 50 "$CB..dbcboth"
  chk "VSC-457: a PR listing its own blob in the YAML does not dodge size weighing" 0 hasd slice dbevil
  chk "VSC-457: ...and the changed list is NOTEd" 0 bash -c 'bash "$1" --root "$2" --limit 50 "$3..dbevil" | grep -q "^NOTE delta_scanned_binaries changed"' _ "$SELF" "$R" "$DBB"
  chk "VSC-458: delta_scanned_binaries: [] falls back to the default DB (a real name added in it is still caught)" 0 bash -c 'bash "$1" --root "$2" --limit 50 "$3..dbemptyhome" | grep -q "^FINDING username .*DB delta adds home path"' _ "$SELF" "$R" "$EB"
  chk "VSC-458: ...and it is the DB-delta path, not the raw-binary scan (no 'binary file contains')" 0 bash -c '! bash "$1" --root "$2" --limit 50 "$3..dbemptyhome" | grep -q "binary file contains"' _ "$SELF" "$R" "$EB"
  chk "VSC-459: a home path stored in a BLOB column is not seen by the delta scan (documented limit, rc 0)" 0 bash "$SELF" --root "$R" --limit 50 "$DBB..dbblob"
  chk "VSC-449: non-numeric Revision value is a finding" 0 has revision v449
  chk "VSC-449: Revision 0 is a finding" 0 has revision v449zero
  chk "VSC-450: bare home-prefix name without trailing slash is a finding" 0 has username v450
  chk "VSC-452: \$alice-x and %alice names are findings (only exact \$NAME, \${NAME}, %s, %d pass)" 0 has username v452
  chk "VSC-452 control: \$NAME, \${NAME}, %s, \$(cmd) forms are clean" 0 bash "$SELF" --root "$R" --limit 50 "$BASE..v452ok"
  chk "VSC-453: lowercase co-authored-by is not a trailer (finding)" 0 has trailers v453
  chk "VSC-451: -h prints no code lines" 1 bash -c 'bash "$1" -h | grep -qE "^(set -u|HERE=)"' _ "$SELF"
  ex() { bash "$SELF" --root "$R" --limit 50 "$1..$2"; } # VSC-559: evidence-only exemption
  exf() { local o; o=$(ex "$1" "$2" 2>&1); case "$o" in *"FINDING slice $3 "*) return 0 ;; *) echo "$o" >&2; return 1 ;; esac; }
  chk "VSC-559 ev: evidence-only range of 90 lines is clean at limit 50" 0 ex "$EXB" ev
  chk "VSC-559 ev: ...and the exemption is printed, never silent" 0 bash -c 'bash "$1" --root "$2" --limit 50 "$3..ev" | grep -qF "NOTE slice: evidence-only range exempt by operator decision 2026-12-27: 1 file(s)"' _ "$SELF" "$R" "$EXB"
  chk "VSC-559 ev: with the exemption switched off the same range is a finding" 1 env PRC_DISABLE=exempt bash "$SELF" --root "$R" --limit 50 "$EXB..ev"
  chk "VSC-559 evmix: evidence plus a long document is a finding (rc 1)" 1 ex "$EXB" evmix
  chk "VSC-559 evmix300: evidence plus a document UNDER the limit counts ALL 120 lines" 0 exf "$EXB" evmix300 120
  chk "VSC-559 evcode: a script under evidence/ is not exempt" 0 exf "$EXB" evcode 90
  chk "VSC-559 evlook: evidenceX/ is not the prefix" 0 exf "$EXB" evlook 90
  chk "VSC-559 evdocs: a commented entry or one under another key exempts nothing" 0 exf "$EXB" evdocs 90
  chk "VSC-559 evlink: a symlink under evidence/ ends the exemption" 0 exf "$EXB" evlink 91
  chk "VSC-559 evname: a declared filename without extension (SHA256SUMS) is exempt" 0 ex "$EXB" evname
  chk "VSC-559 evname2: a name that only ends like it is not" 0 exf "$EXB" evname2 90
  chk "VSC-559 evname3: a file without extension NAMED like an extension is not" 0 exf "$EXB" evname3 90
  chk "VSC-559 evhome: the username rule still reads exempt evidence" 1 ex "$EXB" evhome
  chk "VSC-559 evafter: another path that sorts AFTER evidence/ ends the exemption" 0 exf "$EXB" evafter 91
  chk "VSC-559 evinner: docs/evidence/ alone is not the prefix" 0 exf "$EXB" evinner 90
  chk "VSC-559 evren: evidence renamed out of evidence/ is not exempt" 0 exf "$EXB" evren 92
  chk "VSC-559 evjs: .js is not .json" 0 exf "$EXB" evjs 90
  chk "VSC-559 evnopre: an entry without its own path_prefix exempts nothing" 0 exf "$EXB" evnopre 90
  chk "VSC-559 evmod: modified evidence is exempt" 0 ex "$EXB" evmod
  chk "VSC-559 evdel: deleted evidence is exempt" 0 ex "$EXB" evdel
  chk "VSC-559 evunbang: a #! file turned into data is not exempt" 0 exf "$EXB" evunbang 180
  chk "VSC-559 evunexec: an executable turned into data is not exempt" 0 exf "$EXB" evunexec 180
  chk "VSC-559 evtext: a list followed by text is not read" 0 exf "$EXB" evtext 90
  chk "VSC-559 evcomma: a name ending .txt,md does not match the list" 0 exf "$EXB" evcomma 90
  chk "VSC-559 evdot: a file named only .txt is not exempt" 0 exf "$EXB" evdot 90
  chk "VSC-559 evempty: an empty extension never matches a trailing comma" 0 exf "$EXB" evempty 90
  chk "VSC-559 evexec: an executable file is not exempt, whatever its extension" 0 exf "$EXB" evexec 90
  chk "VSC-559 evbang: a file starting with #! is not exempt, whatever its extension" 0 exf "$EXB" evbang 90
  chk "VSC-559 evgit: a gitlink under evidence/ is not exempt" 0 exf "$EXB" evgit 91
  chk "VSC-559 evsub: a gitlink counts even when git is configured to ignore submodules" 0 env GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=diff.ignoreSubmodules GIT_CONFIG_VALUE_0=all \
    bash -c 'bash "$1" --root "$2" --limit 50 "$3..evsub" | grep -q "^FINDING slice 91 "' _ "$SELF" "$R" "$EXB"
  chk "VSC-559 evnokey: no key at BASE means no exemption" 0 exf "$BASE" evnokey 90
  chk "VSC-559 addkey: a range that adds the key itself gets no exemption" 1 ex "$BASE" addkey
  chk "VSC-559 addwide: a key covering its own file, only in HEAD, is not read" 1 ex "$BASE" addwide
  chk "VSC-MB: a branch behind BASE is measured from the merge base (10 lines, clean)" 0 bash "$SELF" --root "$R" --limit 50 mbadv..mbtopic
  chk "VSC-MB mutant: the old two-point range charges the 80 merged lines (false finding)" 1 env PRC_DISABLE=mergebase bash "$SELF" --root "$R" --limit 50 mbadv..mbtopic
  chk "VSC-MB: the false finding is the slice rule" 0 bash -c 'PRC_DISABLE=mergebase bash "$1" --root "$2" --limit 50 mbadv..mbtopic | grep -q "^FINDING slice 90 "' _ "$SELF" "$R"
  chk "VSC-MB control: a branch behind BASE that is genuinely over the limit is still a finding" 1 bash "$SELF" --root "$R" --limit 50 mbadv..mbbig
  chk "VSC-MB control: a branch not behind BASE is unchanged" 0 bash "$SELF" --root "$R" --limit 50 "$BASE..mbtopic"
  chk "VSC-MB: unrelated histories are rc 2, never a pass" 2 bash "$SELF" --root "$R" --limit 50 mbadv..unrel
  chk "rc2: unresolvable range" 2 bash "$SELF" --root "$R" --limit 50 "nonexistent1..nonexistent2"
  chk "rc2: root is not a repository" 2 bash "$SELF" --root "$W" --limit 50 "$BASE..good"
  chk "rc2: no slice limit declared anywhere" 2 bash "$SELF" --root "$R" "$BASE..good"
  chk "rc2: no range given" 2 bash "$SELF" --root "$R" --limit 50
  echo "MUTATION PROOF: $N cases, $P passed, $F failed (M-* are the 5 rule mutations, each shown caught and shown rule-specific; F1-F7 and VSC-457/449/450/452/453/451 add a bad case and a control per fix; VSC-559 covers the evidence-only exemption)"
  [ "$F" = 0 ] && exit 0 || exit 1
fi

[ -d "$ROOT" ] || { echo "UNDET root not a directory: $ROOT" >&2; exit 2; }
[ -n "$RANGE" ] || { echo "UNDET no BASE..HEAD range given" >&2; exit 2; }
case "$RANGE" in *..*) : ;; *) echo "UNDET range must be BASE..HEAD" >&2; exit 2 ;; esac
BASE=${RANGE%%..*}; HEAD=${RANGE##*..}
g() { git -C "$ROOT" "$@"; }
[ "$(g rev-parse --show-toplevel 2>/dev/null | { read -r p; cd "$p" 2>/dev/null && pwd -P; })" = "$(cd "$ROOT" && pwd -P)" ] \
  || { echo "UNDET root is not a repository toplevel: $ROOT" >&2; exit 2; }
g rev-parse -q --verify "$BASE^{commit}" >/dev/null && g rev-parse -q --verify "$HEAD^{commit}" >/dev/null \
  || { echo "UNDET cannot resolve range $RANGE" >&2; exit 2; }
COMMITS=$(g rev-list --no-merges "$BASE..$HEAD") || { echo "UNDET git rev-list failed" >&2; exit 2; }
[ "$(g rev-list --count "$BASE..$HEAD" 2>/dev/null)" -gt 0 ] 2>/dev/null \
  || { echo "UNDET range $RANGE contains no commits (empty or reversed): nothing to check, never a pass" >&2; exit 2; }
# VSC-MB: every tree comparison below runs from the MERGE BASE, not from the supplied BASE tip. A branch BEHIND main would otherwise
# see everything merged to main since its branch point as reversed changes (a false "N changed lines" finding). BASE0 (the supplied
# tip) is kept for the policy keys, which stay read from it and never from the PR's own HEAD. PRC_DISABLE=mergebase restores the old
# two-point behaviour so --prove-failure can show the rule is what fixes the case.
BASE0="$BASE"
if on mergebase; then
  BASE=$(g merge-base "$BASE0" "$HEAD" 2>/dev/null) && [ -n "$BASE" ] || { echo "UNDET no merge base between $BASE0 and $HEAD (unrelated histories): cannot determine, never a pass" >&2; exit 2; }
fi
DIFF=$(g -c core.quotePath=false diff -U0 --no-color --no-renames "$BASE" "$HEAD") || { echo "UNDET git diff failed" >&2; exit 2; }
if [ -z "$LIMIT" ]; then
  if g cat-file -e "$HEAD:docs/governance/review-budget.yaml" 2>/dev/null; then
    LIMIT=$(g show "$HEAD:docs/governance/review-budget.yaml" | sed -n 's/^slice_line_limit:[[:space:]]*\([0-9][0-9]*\).*/\1/p' | head -1)
  fi
fi
case "$LIMIT" in ''|*[!0-9]*) echo "UNDET no numeric slice_line_limit (--limit or docs/governance/review-budget.yaml)" >&2; exit 2 ;; esac
# delta-scanned binaries: DATA in review-budget.yaml read from $BASE (never from the PR's own HEAD, so a PR cannot list
# its own blob to dodge weighing); safe default when absent. A changed list is NOTEd; new entries are ordinary binaries.
dlist() { local k; k=$(g show "$1:docs/governance/review-budget.yaml" 2>/dev/null | sed -n 's/^delta_scanned_binaries:[[:space:]]*\[\(.*\)\].*/\1/p' | head -1)
  if [ -n "$k" ]; then printf '%s' "$k" | tr ',"\047' '   '; else printf 'docs/workable_items.db'; fi; }
DELTAS=$(dlist "$BASE0"); DH=$(dlist "$HEAD")
[ "$(printf '%s\n' $DELTAS | sort)" = "$(printf '%s\n' $DH | sort)" ] \
  || echo "NOTE delta_scanned_binaries changed in $RANGE (base: $DELTAS; head: $DH): the BASE list is used, new entries are weighed as ordinary binaries"
# slice_line_limit_exempt (VSC-559): `prefix<TAB>extensions|filenames<TAB>a,b` rows of the BASE copy; comments stripped;
# an entry without a prefix above its lists, or without a list, exempts nothing. Line-based: a key counts only at the start of its line.
EXEMPT=$(g show "$BASE0:docs/governance/review-budget.yaml" 2>/dev/null | awk '
  { sub(/(^|[ \t])#.*/,"") }
  /^slice_line_limit_exempt:/ { on=1; next }
  /^[^ \t-]/ { on=0 }
  on && /^[ \t]*-/ { p="" }
  on && /^[ \t]*(-[ \t]+)?path_prefix:/ { p=$0; sub(/^[^:]*:/,"",p); gsub(/["\047 \t]/,"",p) }
  on && /^[ \t]*(-[ \t]+)?(extensions|filenames):[ \t]*\[.*\][ \t]*$/ { k=($0 ~ /^[ \t]*(-[ \t]+)?extensions:/) ? "extensions" : "filenames"
    e=$0; sub(/^[^[]*\[/,"",e); sub(/\].*/,"",e); gsub(/["\047 \t]/,"",e); if (p!="" && e!="") print p "\t" k "\t" e }')
isexempt() { local pre kind list b="${1##*/}" t; while IFS=$'\t' read -r pre kind list; do [ -n "$pre" ] || continue
    case "$1" in "$pre"*) ;; *) continue ;; esac
    if [ "$kind" = filenames ]; then t="$b"; else case "$b" in ?*.*) t="${b##*.}" ;; *) continue ;; esac; fi
    case "$t" in ''|*,*) continue ;; esac
    case ",$list," in *",$t,"*) return 0 ;; esac; done <<<"$EXEMPT"; return 1; }
plaindata() { # oldmode newmode oldoid newoid: 100644 on every side that exists, and no `#!` first line
  local x; case "$1 $2" in "100644 100644"|"000000 100644"|"100644 000000") ;; *) return 1 ;; esac
  for x in "$3" "$4"; do case "$x" in *[!0]*) [ "$(g cat-file blob "$x" | head -c 2 | tr -d '\0')" != '#!' ] || return 1 ;; esac; done; }
isdelta() { local d; for d in $DELTAS; do [ "$d" = "$1" ] && return 0; done; return 1; }
declare -A DCNT DADD; TD=""
dbdump() { # ref path out: sqlite3 .dump of the blob, empty when absent at that ref
  : >"$3"; g cat-file -e "$1:$2" 2>/dev/null || return 0
  g show "$1:$2" >"$3.db" 2>/dev/null || return 1
  # `sqlite3 <garbage> .dump` exits 0 with an ERROR stub: validate first, a non-database is cannot-determine (rc 2)
  [ "$("$SQL3" "$3.db" 'PRAGMA integrity_check;' 2>/dev/null)" = ok ] || return 1
  "$SQL3" "$3.db" .dump >"$3" 2>/dev/null && ! grep -aq '^/\*\*\*\* ERROR' "$3"; }
dbdelta() { local p="$1" k; [ -z "${DCNT[$p]:-}" ] || return 0
  command -v "$SQL3" >/dev/null 2>&1 || { echo "UNDET $p is a delta-scanned DB but sqlite3 is not available: cannot determine, never exempt" >&2; exit 2; }
  [ -n "$TD" ] || { TD=$(mktemp -d "${TMPDIR:-/tmp}/prc-db.XXXXXX") || exit 2; trap 'rm -rf "${TD:?}"' EXIT; }
  k=$(printf '%s' "$p" | cksum | tr -d ' ')
  dbdump "$BASE" "$p" "$TD/$k.b" && dbdump "$HEAD" "$p" "$TD/$k.h" || { echo "UNDET cannot dump $p at $BASE or $HEAD: not a valid SQLite database, so the delta cannot be determined (rc 2, never clean)" >&2; exit 2; }
  { [ -s "$TD/$k.b" ] || ! g cat-file -e "$BASE:$p" 2>/dev/null; } && { [ -s "$TD/$k.h" ] || ! g cat-file -e "$HEAD:$p" 2>/dev/null; } \
    || { echo "UNDET sqlite3 could not read $p (not a database?)" >&2; exit 2; }
  diff "$TD/$k.b" "$TD/$k.h" >"$TD/$k.d"; [ $? -le 1 ] || { echo "UNDET diff of $p dumps failed" >&2; exit 2; }
  DADD[$p]="$TD/$k.d"; DCNT[$p]=$(grep -aEc '^[<>]' "$TD/$k.d")
}
FIND=0; find_() { FIND=$((FIND+1)); echo "FINDING $*"; }

if on trailers; then
  for c in $COMMITS; do
    msg=$(g log -n1 --format=%B "$c") || { echo "UNDET git log failed" >&2; exit 2; }
    s=$(printf '%s\n' "$msg" | awk -v c="${c:0:12}" '
      { L[NR]=$0 } END { ca=0; for(i=1;i<=NR;i++) if (L[i] ~ /^Co-Authored-By:/) { ca=i; break }
        if (!ca) { print c ": no Co-Authored-By trailer"; exit }
        for(i=1;i<=NR;i++) if (L[i] ~ /^Co-Authored-By:/ && L[i] !~ /<[^<>@ ]+@[^<>@ ]+>/) print c ": Co-Authored-By line " i " has no non-empty <email>"
        if (ca<2 || L[ca-1] !~ /^Roadmap-Item:[ ]*[^ ]/) { print c ": Roadmap-Item is not directly above Co-Authored-By"; exit }
        if (ca<3 || L[ca-2] !~ /^[ \t]*$/) print c ": no blank line before the trailer block" }')
    [ -n "$s" ] && while IFS= read -r l; do find_ trailers "$l"; done <<<"$s"
  done
fi

REVRE='^[[:space:]>|*_-]*revision[[:space:]*_]*(:|\|)[[:space:]*_|]*[1-9][0-9]*([^0-9A-Za-z._-]|$)'
revline() { head -40 | grep -iE -m1 "$REVRE"; }
if on revision; then
  while IFS=$'\t' read -r st path; do
    lp=$(printf '%s' "$path" | tr 'A-Z' 'a-z'); case "$lp" in docs/*.md) : ;; *) continue ;; esac
    if [ "$st" = A ]; then
      g show "$HEAD:$path" | revline >/dev/null || find_ revision "$path: added doc has no Revision header in its first 40 lines"
    elif [ "$st" = M ]; then
      b=$(g show "$BASE:$path" | revline)
      if [ -n "$b" ]; then
        h=$(g show "$HEAD:$path" | revline)
        [ -n "$h" ] || find_ revision "$path: Revision header was removed"
        [ -z "$h" ] || [ "$h" != "$b" ] || find_ revision "$path: modified but its Revision header is unchanged"
      fi
    fi
  done < <(g diff --name-status --no-renames "$BASE" "$HEAD" | awk -F'\t' '{print $1"\t"$2}')
fi

if on counts; then
  s=$(printf '%s\n' "$DIFF" | awk -v gen="$GENSUM" '
    BEGIN { n=split(gen, G, " "); for (i=1;i<=n;i++) EX[G[i]]=1 }
    /^\+\+\+ / { f=substr($0,5); sub(/[ \t]+$/,"",f); gsub(/^"|"$/,"",f); gsub(/\\"/,"\"",f); sub(/^b\//,"",f); md=(tolower(f) ~ /\.md$/) && !(f in EX); delete seen; delete rep; next }
    /^@@/ { delete seen; next }
    md && /^\+([[:space:]]*$|#)/ { delete seen }
    md && /^\+/ { line=$0
      while (match(line, /[0-9]+ (commits?|files?|findings?|rounds?|gates?|checks?|rows?|items?|mutants?|mutations?)/)) {
        t=substr(line,RSTART,RLENGTH); line=substr(line,RSTART+RLENGTH); split(t,a," "); n=a[2]; sub(/s$/,"",n)
        k=f SUBSEP n; if (!(k in seen)) { seen[k]=a[1]; } else if (seen[k]!=a[1] && !(k in rep)) { rep[k]=1; print f ": \"" n "\" quoted as " seen[k] " and " a[1] } } }')
  [ -n "$s" ] && while IFS= read -r l; do find_ counts "$l"; done <<<"$s"
  nx=0; for x in $GENSUM; do g diff --quiet "$BASE" "$HEAD" -- "$x" 2>/dev/null || nx=$((nx+1)); done
  echo "NOTE counts: generated summaries exempt by operator decision 2026-12-21: $nx file(s)"
fi

if on username; then
  s=$(printf '%s\n' "$DIFF" | LC_ALL=C awk "$HOMEFN"'
    /^\+\+\+ / { f=substr($0,5); sub(/[ \t]+$/,"",f); gsub(/^"|"$/,"",f); gsub(/\\"/,"\"",f); sub(/^b\//,"",f); next }
    /^\+/ { rest=$0; while (match(rest, /\/(home|Users)\/[^\/[:space:]"\047`<>)(]+/)) { p=substr(rest,RSTART,RLENGTH); rest=substr(rest,RSTART+RLENGTH)
      n=p; sub(/^\/(home|Users)\//,"",n); if (bad(n)) print f ": home path " p } }')
  [ -n "$s" ] && while IFS= read -r l; do find_ username "$l"; done <<<"$s"
  NBIN=0
  while IFS=$'\t' read -r -d '' a d path; do
    [ "$a" = "-" ] || continue; NBIN=$((NBIN+1))
    if isdelta "$path"; then
      dbdelta "$path"; hit=$(grep -a '^>' "${DADD[$path]}" | LC_ALL=C grep -aoE "$HOMETOK" | badtok | head -1)
      [ -z "$hit" ] || find_ username "$path: DB delta adds home path $hit"; continue
    fi
    ref="$HEAD"; g cat-file -e "$HEAD:$path" 2>/dev/null || ref="$BASE"
    hit=$(g show "$ref:$path" 2>/dev/null | LC_ALL=C grep -aoE "$HOMETOK" | badtok | head -1)
    [ -z "$hit" ] || find_ username "$path: binary file contains home path $hit"
  done < <(g diff -z --numstat --no-renames "$BASE" "$HEAD")
  [ "$NBIN" = 0 ] || echo "NOTE username: $NBIN binary file(s) scanned as bytes"
fi

if on slice; then
  n=0; NEX=0 # NEX: exempt files; back to 0 as soon as one changed path is not exempt evidence
  if on exempt && [ -n "$EXEMPT" ]; then
    while IFS= read -r -d '' meta && IFS= read -r -d '' path; do # raw records ":oldmode newmode ... status" NUL path NUL
      read -r om nm oo no _ <<<"${meta#:}"
      { isexempt "$path" && plaindata "$om" "$nm" "$oo" "$no"; } || { NEX=0; break; }; NEX=$((NEX+1))
    done < <(g diff -z --raw --no-abbrev --no-renames --ignore-submodules=none "$BASE" "$HEAD")
    [ "$NEX" = 0 ] || echo "NOTE slice: evidence-only range exempt by operator decision 2026-12-27: $NEX file(s)"
  fi
  [ "$NEX" -gt 0 ] || while IFS=$'\t' read -r -d '' a d path; do
    if [ "$a" = "-" ] && isdelta "$path"; then dbdelta "$path"; n=$((n+${DCNT[$path]}))
    elif [ "$a" = "-" ]; then # binary: weight = max(1, ceil(KiB)) of the larger side
      sz=0; for r in "$BASE" "$HEAD"; do x=$(g cat-file -s "$r:$path" 2>/dev/null || echo 0); [ "$x" -gt "$sz" ] && sz=$x; done
      w=$(( (sz+1023)/1024 )); [ "$w" -ge 1 ] || w=1; n=$((n+w))
    else n=$((n+a+d)); fi
  done < <(g diff -z --numstat --no-renames --ignore-submodules=none "$BASE" "$HEAD")
  [ "$n" -le "$LIMIT" ] || find_ slice "$n changed lines exceed slice_line_limit $LIMIT: split into separate items before round 1 (H.1)"
fi

if [ "$FIND" -gt 0 ]; then echo "pre-review-checklist: $FIND finding(s) in $RANGE -- do NOT dispatch the review"; exit 1; fi
echo "pre-review-checklist: clean in $RANGE ($(printf '%s\n' "$COMMITS" | grep -c .) commit(s), limit $LIMIT)"; exit 0
