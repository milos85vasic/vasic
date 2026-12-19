#!/usr/bin/env bash
# pre-review-checklist.sh -- §11.4.276(H.10)(A1): mechanical pre-review checklist; a review is NOT dispatched while it fails.
# READ-ONLY (git log/diff/show only). Classification: project script.
#
# USAGE  pre-review-checklist.sh [--root DIR] [--limit N] BASE..HEAD
#        pre-review-checklist.sh --prove-failure
# RULES  trailers  every non-merge commit: `Roadmap-Item:` directly above `Co-Authored-By:`, a blank line before that
#                  block, a non-empty author email in <user@host> form
#        revision  an ADDED docs/**/*.md carries a Revision header in its first 40 lines; a MODIFIED one that had it
#                  keeps it and changes its value
#        counts    within one touched .md file's ADDED lines the same counted noun ("N findings") is not quoted with
#                  two different numbers
#        username  no home-directory path (/home/<name>/, /Users/<name>/) in any added line (a bare username without
#                  a path is NOT detected: honest limit)
#        slice     changed lines (added + deleted) <= slice_line_limit (--limit, else docs/governance/review-budget.yaml);
#                  over the limit is a finding carrying split advice (H.1)
# EXIT   0 clean | 1 finding | 2 cannot determine (bad root/range, no limit, git failure) -- 2 is never a pass
# PRC_DISABLE=rule[,rule]  switches rules off; exists only so --prove-failure can show each rule is what catches its case.
set -u
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd); ROOT=$(cd "$HERE/.." && pwd); LIMIT=""; RANGE=""; PROVE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --root) ROOT="${2:-}"; shift 2 ;;
    --limit) LIMIT="${2:-}"; shift 2 ;;
    --prove-failure) PROVE=1; shift ;;
    -h|--help) sed -n '2,19p' "$0"; exit 0 ;;
    -*) echo "pre-review-checklist: unknown argument: $1" >&2; exit 2 ;;
    *) RANGE="$1"; shift ;;
  esac
done
SELF="$HERE/pre-review-checklist.sh"
on() { case ",${PRC_DISABLE:-}," in *",$1,"*) return 1 ;; *) return 0 ;; esac; }

if [ "$PROVE" = 1 ]; then
  W=$(mktemp -d "${TMPDIR:-/tmp}/prc-proof.XXXXXX") || exit 2; trap 'rm -rf "${W:?}"' EXIT INT TERM
  R="$W/fx"; git init -q "$R" || exit 2
  G() { git -C "$R" -c user.name=t -c user.email=t@example.invalid "$@"; }
  MSG=$'subj\n\nbody\n\nRoadmap-Item: VSC-1\nCo-Authored-By: A <a@example.invalid>'
  mkdir -p "$R/docs"; echo base > "$R/docs/x.txt"; G add -A; G commit -q -m base; G branch -M main; BASE=$(G rev-parse HEAD)
  mk() { # branch file-content-writer message
    G switch -q -c "$1" main; eval "$2"; G add -A; G commit -q -m "$3"; }
  GOODDOC=$'# t\n\n| Revision | 1 |\n\nok\n'
  mk good 'printf "%s" "$GOODDOC" > "$R/docs/good.md"' "$MSG"
  mk trailers 'printf "%s" "$GOODDOC" > "$R/docs/t.md"' $'subj\n\nRoadmap-Item: VSC-1\n\nCo-Authored-By: A <a@example.invalid>'
  mk revision 'printf "# t\n\nno header\n" > "$R/docs/r.md"' "$MSG"
  mk counts 'printf "%s\n3 findings\n5 findings\n" "$GOODDOC" > "$R/docs/c.md"' "$MSG"
  mk username 'printf "%s\n$(printf "/home/%s/x" alice)\n" "$GOODDOC" > "$R/docs/u.md"' "$MSG"
  mk slice 'for i in $(seq 1 60); do echo "l$i"; done > "$R/docs/s.txt"' "$MSG"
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
  chk "rc2: unresolvable range" 2 bash "$SELF" --root "$R" --limit 50 "nonexistent1..nonexistent2"
  chk "rc2: root is not a repository" 2 bash "$SELF" --root "$W" --limit 50 "$BASE..good"
  chk "rc2: no slice limit declared anywhere" 2 bash "$SELF" --root "$R" "$BASE..good"
  chk "rc2: no range given" 2 bash "$SELF" --root "$R" --limit 50
  echo "MUTATION PROOF: $N cases, $P passed, $F failed (M-* are the 5 rule mutations, each shown caught and shown rule-specific)"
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
DIFF=$(g diff -U0 --no-color --no-renames "$BASE" "$HEAD") || { echo "UNDET git diff failed" >&2; exit 2; }
if [ -z "$LIMIT" ]; then
  if g cat-file -e "$HEAD:docs/governance/review-budget.yaml" 2>/dev/null; then
    LIMIT=$(g show "$HEAD:docs/governance/review-budget.yaml" | sed -n 's/^slice_line_limit:[[:space:]]*\([0-9][0-9]*\).*/\1/p' | head -1)
  fi
fi
case "$LIMIT" in ''|*[!0-9]*) echo "UNDET no numeric slice_line_limit (--limit or docs/governance/review-budget.yaml)" >&2; exit 2 ;; esac
FIND=0; find_() { FIND=$((FIND+1)); echo "FINDING $*"; }

if on trailers; then
  for c in $COMMITS; do
    msg=$(g log -n1 --format=%B "$c") || { echo "UNDET git log failed" >&2; exit 2; }
    s=$(printf '%s\n' "$msg" | awk -v c="${c:0:12}" '
      { L[NR]=$0 } END { ca=0; for(i=1;i<=NR;i++) if (L[i] ~ /^Co-Authored-By:/) { ca=i; break }
        if (!ca) { print c ": no Co-Authored-By trailer"; exit }
        if (L[ca] !~ /<[^<>@ ]+@[^<>@ ]+>/) print c ": Co-Authored-By has no non-empty <email>"
        if (ca<2 || L[ca-1] !~ /^Roadmap-Item:[ ]*[^ ]/) { print c ": Roadmap-Item is not directly above Co-Authored-By"; exit }
        if (ca<3 || L[ca-2] !~ /^[ \t]*$/) print c ": no blank line before the trailer block" }')
    [ -n "$s" ] && while IFS= read -r l; do find_ trailers "$l"; done <<<"$s"
  done
fi

if on revision; then
  while IFS=$'\t' read -r st path; do
    case "$path" in docs/*.md) : ;; *) continue ;; esac
    if [ "$st" = A ]; then
      g show "$HEAD:$path" | head -40 | grep -qi 'revision' || find_ revision "$path: added doc has no Revision header in its first 40 lines"
    elif [ "$st" = M ]; then
      b=$(g show "$BASE:$path" | head -40 | grep -i 'revision' | head -1)
      if [ -n "$b" ]; then
        h=$(g show "$HEAD:$path" | head -40 | grep -i 'revision' | head -1)
        [ -n "$h" ] || find_ revision "$path: Revision header was removed"
        [ -z "$h" ] || [ "$h" != "$b" ] || find_ revision "$path: modified but its Revision header is unchanged"
      fi
    fi
  done < <(g diff --name-status --no-renames "$BASE" "$HEAD" | awk -F'\t' '{print $1"\t"$2}')
fi

if on counts; then
  s=$(printf '%s\n' "$DIFF" | awk '
    /^\+\+\+ b\// { f=substr($0,7); md=(f ~ /\.md$/); next } /^\+\+\+ / { md=0; next }
    md && /^\+/ { line=$0
      while (match(line, /[0-9]+ (commits?|files?|findings?|rounds?|gates?|checks?|rows?|items?|mutants?|mutations?)/)) {
        t=substr(line,RSTART,RLENGTH); line=substr(line,RSTART+RLENGTH); split(t,a," "); n=a[2]; sub(/s$/,"",n)
        k=f SUBSEP n; if (!(k in seen)) { seen[k]=a[1]; } else if (seen[k]!=a[1] && !(k in rep)) { rep[k]=1; print f ": \"" n "\" quoted as " seen[k] " and " a[1] } } }')
  [ -n "$s" ] && while IFS= read -r l; do find_ counts "$l"; done <<<"$s"
fi

if on username; then
  s=$(printf '%s\n' "$DIFF" | awk '
    /^\+\+\+ b\// { f=substr($0,7); next } /^\+\+\+ / { next }
    /^\+/ && match($0, /\/(home|Users)\/[A-Za-z0-9_.-]+\//) { p=substr($0,RSTART,RLENGTH)
      if (p !~ /\/(home|Users)\/(user|runner|you|me|name|username|example)\//) print f ": home path " p }')
  [ -n "$s" ] && while IFS= read -r l; do find_ username "$l"; done <<<"$s"
fi

if on slice; then
  n=$(g diff --numstat --no-renames "$BASE" "$HEAD" | awk '$1 ~ /^[0-9]+$/ { t+=$1+$2 } END { print t+0 }')
  [ "$n" -le "$LIMIT" ] || find_ slice "$n changed lines exceed slice_line_limit $LIMIT: split into separate items before round 1 (H.1)"
fi

if [ "$FIND" -gt 0 ]; then echo "pre-review-checklist: $FIND finding(s) in $RANGE -- do NOT dispatch the review"; exit 1; fi
echo "pre-review-checklist: clean in $RANGE ($(printf '%s\n' "$COMMITS" | grep -c .) commit(s), limit $LIMIT)"; exit 0
