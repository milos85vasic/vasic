#!/usr/bin/env bash
# =============================================================================
# no-hardcoding gate (#67, §11.4.6 anti-bluff / §11.4.140-141 / §11.4.216)
# -----------------------------------------------------------------------------
# Builds the generator output into a throwaway dir and fails (exit 1) on any
# hardcoded-content regression, BEFORE deploy. Complements the live Playwright
# v171-hardcoding suite (which guards production). Checks:
#   1. Footer © year is GENERATED, not hardcoded — build with buildYear=2099 and
#      assert every footer reads "© 2099"; a stray "© <other year>" in a footer
#      means the year was hardcoded somewhere (regression of the v1.7.1 fix).
#   2. No English product summary/tagline phrases leak onto non-EN product pages.
#   3. No English creative section headings on non-EN product pages.
#   4. "Linux" stays Latin in localized content (no transliteration).
#
# Check 0 (build produced real output) runs BEFORE all of the above and is what
# stops this gate from being vacuous: checks 1-4 are all "grep finds nothing"
# assertions, so an empty $OUT would make every one of them report ✅ and the
# script exit 0 while having verified precisely nothing. The generator's exit
# status is checked per language and the output is asserted non-empty, so a
# gate that finds no violations because there is no content to violate does NOT
# pass.
#
# ── THREE-VALUED EXIT (this fleet's convention; 2 is NEVER a pass) ───────────
#   0  clean — every check was EVALUATED and every one holds
#   1  a real finding — the checks ran and at least one content violation stands
#   2  COULD NOT DETERMINE — the gate had no usable input, so ZERO content
#      assertions were evaluated (toolchain absent, generator failed, output
#      empty or too small, or an anti-vacuity positive control found no subject)
# Precedence: a confirmed finding (1) outranks could-not-determine (2).
#
# WHY die() NOW EXITS 2 AND NOT 1 — a correction, measured 2026-09-06.
# Every die() call site is an "the audit had no input" condition and the
# message said so in its own words ("gate could not run"), yet the script
# exited 1. Driven with a stub `go` that built a generator emitting nothing,
# this gate printed "❌ FAIL — gate could not run: generator wrote no output
# directory for lang 'en'" and returned **1** — an unusable build reported as a
# confirmed hardcoding violation. That is a manufactured accusation, the mirror
# image of a bluffed pass, and it is now rc 2. A MISSING GO TOOLCHAIN already
# returned 2 (measured: PATH-stubbed `go` -> rc 2), so the two halves of the
# same condition disagreed with each other.
#
# Usage:
#   bash _tools/audit-hardcoding.sh                 build, then audit (default)
#   bash _tools/audit-hardcoding.sh --root DIR      audit another checkout
#   bash _tools/audit-hardcoding.sh --audit-only D  audit an EXISTING output
#                                                   tree; performs no build
#   bash _tools/audit-hardcoding.sh --prove-failure this gate's §1.1 proof
#
# §1.1 PAIRED MUTATION PROOF: `--prove-failure`. Every mutation is DATA — a
# synthetic generator-output tree written under mktemp — and NOT an edit to
# this script. A proof that edits the program it proves is testing a program
# that will never ship.
# =============================================================================
# NOTE: deliberately NOT `set -e`. Every failure path below is made explicit
# instead, so no check can be skipped or masked by implicit control flow.
set -uo pipefail

SELF="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
AUDIT_ONLY=""
PROVE=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --root)          shift; ROOT="${1:-}" ;;
    --audit-only)    shift; AUDIT_ONLY="${1:-}" ;;
    --prove-failure) PROVE=1 ;;
    -h|--help)       sed -n '/^# Usage:/,/^# =====/p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "audit-hardcoding.sh: unknown option '$1'" >&2; exit 2 ;;
  esac
  shift
done

FAILS=0
UNDETS=0
# A part of the audit could not be evaluated; keep going, so that a confirmed
# finding elsewhere is still reported (1 outranks 2, and 2 outranks 0).
undet(){ echo "  ◍ $1"; UNDETS=$((UNDETS+1)); }
fail(){ echo "  ❌ $1"; FAILS=$((FAILS+1)); }
ok(){   echo "  ✅ $1"; }
# Hard stop: the gate has no usable input, so ZERO content assertions were
# evaluated. That is COULD NOT DETERMINE (rc 2), never a pass and never a
# finding about the content.
die(){  echo "  ◍ $1"; echo ""; echo "[audit] ◍ UNDETERMINED — gate could not run: $1"; exit 2; }

# EN + representative non-EN langs (Latin, Cyrillic, RTL, Devanagari, Hangul).
LANGS=(en de ru ar hi ko)
# The langs whose LOCALIZED product pages checks 2 and 3 actually read.
NONEN_LANGS=(de ru ar hi ko)
# Floors for the non-empty assertion. A real build currently emits 35 HTML files
# per language, 33 of them localized product pages; these bounds are slack on
# purpose — they exist to catch "emitted nothing" / "emitted a stub", not to
# pin an exact page count that ordinary content changes would break.
MIN_HTML_PER_LANG=20
MIN_PRODUCT_PAGES=10

EN_PHRASES=('self-hostable media collection' 'for the free world')
EN_HEADS=('Why we built it' 'Short description' 'Long description' 'The problem we set out to solve')
declare -A TRANSLIT=([hi]='लिनक्स' [ko]='리눅스' [ar]='لينكس')

# Read EVERY <footer> of every HTML file under a directory. Tags (and so URLs),
# comments, scripts and numeric entities are removed first; every standalone
# 4-digit number left in a footer counts as a year, so the form of the © sign
# (entity, no space, ranges, brand name in between) does not matter. Output, one
# record per line:
#   Y <year> <file>   a year found in a footer
#   N - <file>        a footer with no year at all
#   U - <file>        a <footer> that is never closed
#   E - <file>        a file that could not be opened or read
# -C0 keeps the input as bytes whatever PERL_UNICODE says.
footer_scan() {
  find "$1" -type f -name '*.html' -exec perl -C0 -e '
    for my $file (@ARGV) {
      my ($h, $s);
      unless (open($h, "<:raw", $file)) { print "E - $file\n"; next }
      { local $/; $s = <$h>; }
      unless (defined $s && close($h)) { print "E - $file\n"; next }
      $s =~ s/<!--.*?-->//sg;
      $s =~ s/<(script|style)\b[^>]*>.*?<\/\1\s*>//sgi;
      my $open = () = $s =~ /<footer\b/gi;
      my $closed = 0;
      while ($s =~ /<footer\b[^>]*>(.*?)<\/footer\s*>/sgi) {
        my $f = $1; $closed++;
        $f =~ s/<[^>]*>/ /g;
        $f =~ s/&#(?:[0-9]+|[xX][0-9a-fA-F]+);/ /g;
        my @years = $f =~ /(?<![0-9])([0-9]{4})(?![0-9])/g;
        if (@years) { print "Y $_ $file\n" for @years } else { print "N - $file\n" }
      }
      print "U - $file\n" if $open != $closed;
    }' {} +
}

# -----------------------------------------------------------------------------
# run_checks <output-dir>
# Checks 0-4 against an ALREADY-PRODUCED generator output tree. Returns 0 when
# every check holds and 1 when a content violation stands; exits 2 via die()
# when the tree cannot be audited at all.
# -----------------------------------------------------------------------------
run_checks() {
  local OUT="$1" l f p h n_html n_index n_prod FOOTERS STRAY leak2 leak3 leak4
  # "DIR/" must behave like "DIR": per-language records are matched by path prefix.
  while [ "${OUT%/}" != "$OUT" ] && [ "$OUT" != "/" ]; do OUT="${OUT%/}"; done

  echo "[audit] 0. build produced real output (asserted BEFORE any content check)"
  for l in "${LANGS[@]}"; do
    [ -d "$OUT/$l" ] || die "generator wrote no output directory for lang '$l'"
    n_html=$(find "$OUT/$l" -type f -name '*.html' | wc -l | tr -d '[:space:]')
    [ "$n_html" -ge "$MIN_HTML_PER_LANG" ] \
      || die "lang '$l' produced $n_html HTML file(s), expected >= $MIN_HTML_PER_LANG"
    [ -s "$OUT/$l/sitemap.xml" ] || die "lang '$l' produced no non-empty sitemap.xml"
    n_index=$(find "$OUT/$l" -type f -name 'index.html' -size +0c | wc -l | tr -d '[:space:]')
    [ "$n_index" -ge 1 ] || die "lang '$l' produced no non-empty index.html"
  done
  for l in "${NONEN_LANGS[@]}"; do
    n_prod=$(find "$OUT/$l/products/$l" -maxdepth 1 -type f -name '*.html' 2>/dev/null \
               | wc -l | tr -d '[:space:]')
    [ "$n_prod" -ge "$MIN_PRODUCT_PAGES" ] \
      || die "lang '$l' produced $n_prod localized product page(s) under products/$l/, expected >= $MIN_PRODUCT_PAGES — checks 2 and 3 would have had nothing to read"
  done
  ok "all ${#LANGS[@]} language builds non-empty (>= $MIN_HTML_PER_LANG HTML each; >= $MIN_PRODUCT_PAGES localized product pages per non-EN lang)"

  echo "[audit] 1. footer © year is generated (2099 sentinel), never hardcoded"
  # The generator wraps the © text in a span inside <footer> (to sit beside the
  # version badge, _tools/gen/i18n.go footerHTML), so the WHOLE footer element is
  # read, and EVERY footer must yield a readable year.
  command -v perl >/dev/null 2>&1 || die "perl is required to read <footer> elements"
  SCAN=$(footer_scan "$OUT") || die "the footer scan did not run to completion"
  before=$UNDETS
  # Positive control, PER LANGUAGE: a build whose footers carry no year would
  # otherwise satisfy "no stray years" only because there is nothing to read.
  for l in "${LANGS[@]}"; do
    printf '%s\n' "$SCAN" | awk -v p="$OUT/$l/" '$1=="Y" && index($0,p) {f=1} END {exit !f}' \
      || undet "check 1 found no year inside any <footer> in the '$l' build — the assertion has no subject"
  done
  for kind in "N:footer(s) with no readable year" "U:file(s) with an unclosed <footer>" "E:HTML file(s) that could not be read"; do
    n=$(printf '%s\n' "$SCAN" | grep -c "^${kind%%:*} ")
    [ "$n" -eq 0 ] || undet "check 1: $n ${kind#*:}, e.g. $(printf '%s\n' "$SCAN" | grep -m1 "^${kind%%:*} " | cut -d' ' -f3- | sed "s|^$OUT/||")"
  done
  STRAY=$(printf '%s\n' "$SCAN" | awk '$1=="Y" && $2!="2099" {print $2}' | sort -u | tr '\n' ' ')
  if [ -n "$STRAY" ]; then fail "hardcoded footer year(s) found in a 2099 build: $STRAY"
  elif [ "$UNDETS" -eq "$before" ]; then ok "all footers render the generated year (2099)"; fi

  echo "[audit] 2. no English product summary/tagline leak on non-EN product pages"
  leak2=0
  for l in "${NONEN_LANGS[@]}"; do
    for f in "$OUT/$l/products/$l/"*.html; do
      [ -f "$f" ] || continue
      for p in "${EN_PHRASES[@]}"; do
        if grep -qF "$p" "$f"; then fail "EN summary '$p' leaked into ${f#$OUT/}"; leak2=1; fi
      done
    done
  done
  [ "$leak2" -eq 0 ] && ok "no English product summary/tagline leak on non-EN pages"

  echo "[audit] 3. no English creative section headings on non-EN product pages"
  leak3=0
  for l in "${NONEN_LANGS[@]}"; do
    for f in "$OUT/$l/products/$l/"*.html; do
      [ -f "$f" ] || continue
      for h in "${EN_HEADS[@]}"; do
        if grep -qF "$h" "$f"; then fail "EN heading '$h' on ${f#$OUT/}"; leak3=1; fi
      done
    done
  done
  [ "$leak3" -eq 0 ] && ok "no English creative headings on non-EN pages"

  echo "[audit] 4. 'Linux' stays Latin in localized content (no transliteration)"
  leak4=0
  for l in hi ko ar; do
    if grep -rqF "${TRANSLIT[$l]}" "$OUT/$l" 2>/dev/null; then fail "transliterated Linux (${TRANSLIT[$l]}) in $l output"; leak4=1; fi
  done
  [ "$leak4" -eq 0 ] && ok "no transliterated Linux in localized output"

  echo ""
  if [ "$FAILS" -gt 0 ]; then
    echo "[audit] ❌ FAIL [DEFECT] — $FAILS violation(s)"
    return 1
  fi
  if [ "$UNDETS" -gt 0 ]; then
    echo "[audit] ◍ UNDETERMINED — $UNDETS part(s) of the audit could not be evaluated"
    return 2
  fi
  echo "[audit] ✅ PASS — no hardcoded-content violations"
  return 0
}

# ─────────────────────────────────────────────────────────────────────────────
# §1.1 PAIRED MUTATION PROOF  —  --prove-failure
#
# The control is a SYNTHETIC output tree that is green BY CONSTRUCTION, so a red
# live tree can never silently disable the battery. Every mutation is a change
# to that FIXTURE TREE — data — and this script's own source is never touched.
# Each case re-invokes the REAL entry point as `--audit-only <fixture>`, so the
# code under test is the shipped code path and not a copy.
#
#   0  every mutation produced the required verdict
#   1  a mutation was NOT caught, or was caught with the wrong verdict
#   2  the proof could not be carried out (no sandbox) — never a pass
# ─────────────────────────────────────────────────────────────────────────────
if [ "$PROVE" -eq 1 ]; then
  echo "AUDIT-HARDCODING §1.1 PAIRED MUTATION PROOF"
  echo "----------------------------------------------------------------------"
  P_PASS=0; P_FAIL=0
  p_ok(){  P_PASS=$((P_PASS+1)); printf '✅ %-30s %s\n' "$1" "$2"; }
  p_bad(){ P_FAIL=$((P_FAIL+1)); printf '❌ %-30s %s\n' "$1" "$2"; }

  SB="$(mktemp -d "${TMPDIR:-/tmp}/audithc-proof.XXXXXX")" || {
    echo "UNDETERMINED: cannot create a sandbox, so nothing was proved." >&2; exit 2; }
  trap 'rm -rf "$SB"' EXIT INT TERM

  # Build the green-by-construction fixture tree. 23 HTML per lang (12 localized
  # product pages + index + 10 others), a sitemap, and one sentinel-year footer
  # per page — comfortably over every floor check 0 asserts.
  # $2, when given, replaces the footer markup — that is how the "no footer
  # subject at all" mutation is expressed as DATA rather than as an edit.
  mk_fixture() {
    local base="$1" foot="${2-<footer class=\"c\">© 2099</footer>}" l i body
    body="<html><body>Linux${foot}</body></html>"
    rm -rf "$base"
    for l in "${LANGS[@]}"; do
      mkdir -p "$base/$l/products/$l"
      printf '<url>%s</url>\n' "$l" >"$base/$l/sitemap.xml"
      printf '%s\n' "$body" >"$base/$l/index.html"
      # 25 non-product pages, so that removing every localized product page
      # still leaves the per-lang HTML floor satisfied — that is what lets M7
      # exercise the MIN_PRODUCT_PAGES control on its own rather than tripping
      # the MIN_HTML_PER_LANG one first.
      i=1; while [ "$i" -le 25 ]; do
        printf '%s\n' "$body" >"$base/$l/page$i.html"; i=$((i+1))
      done
      i=1; while [ "$i" -le 12 ]; do
        printf '%s\n' "$body" >"$base/$l/products/$l/p$i.html"; i=$((i+1))
      done
    done
  }

  # Run the REAL entry point against a fixture and compare the exit code.
  expect() {
    local label="$1" want="$2" dir="$3" out rc
    out="$(bash "$SELF" --audit-only "$dir" 2>&1)"; rc=$?
    if [ "$rc" -eq "$want" ]; then
      p_ok "$label" "rc=$rc as required"
    else
      p_bad "$label" "expected rc=$want, got rc=$rc — $(printf '%s' "$out" | grep -m1 -E '❌|◍' | head -c 120)"
    fi
  }

  F="$SB/tree"

  mk_fixture "$F"
  expect "CONTROL clean fixture" 0 "$F"

  mk_fixture "$F"
  printf '<footer class="c">© 2024</footer>\n' >>"$F/de/page3.html"
  expect "M1 hardcoded footer year" 1 "$F"

  mk_fixture "$F"
  printf '%s\n' "${EN_PHRASES[0]}" >>"$F/de/products/de/p1.html"
  expect "M2 EN summary on non-EN page" 1 "$F"

  mk_fixture "$F"
  printf '%s\n' "${EN_HEADS[0]}" >>"$F/ru/products/ru/p2.html"
  expect "M3 EN heading on non-EN page" 1 "$F"

  mk_fixture "$F"
  printf '%s\n' "${TRANSLIT[hi]}" >>"$F/hi/products/hi/p1.html"
  expect "M4 transliterated Linux" 1 "$F"

  # --- the anti-vacuity half: a tree that cannot be audited must NOT pass ----
  mk_fixture "$F" ""
  expect "M5 no footer subject at all" 2 "$F"

  # --- the shape the generator really emits: the © text sits in a span inside
  #     <footer>, followed by the version badge (_tools/gen/i18n.go footerHTML)
  REAL='<footer class="od-footer"><span class="od-footer__copy" data-i18n="footer.text">© 2099 X</span><span class="site-version">v1</span></footer>'
  mk_fixture "$F" "$REAL"
  expect "CONTROL real generator markup" 0 "$F"

  mk_fixture "$F" "$REAL"
  printf '%s\n' "${REAL/© 2099/© 2024}" >>"$F/de/page3.html"
  expect "M10 hardcoded year in span" 1 "$F"

  mk_fixture "$F" "$REAL"
  printf '%s\n' '<footer class="od-footer"><span>© 2099 X</span><small>© 2023 Y</small></footer>' >>"$F/ru/page4.html"
  expect "M11 second hardcoded year" 1 "$F"

  mk_fixture "$F" "$REAL"
  for f in "$F/hi/"*.html "$F/hi/products/hi/"*.html; do printf '<html><body>Linux</body></html>\n' >"$f"; done
  expect "M12 one lang without footer" 2 "$F"

  mk_fixture "$F" "$REAL"
  printf '%s\n' '<p>© 2001 quoted outside any footer</p>' >>"$F/de/page5.html"
  expect "CONTROL year outside footer" 0 "$F"

  # --- every footer must be readable, in whatever form the © or the tag takes
  n=13
  for bad in '<footer>&copy; 2024 X</footer>' '<footer>&#169; 2024 X</footer>' \
             '<footer>©2024 X</footer>' '<footer>©&nbsp;2024 X</footer>' \
             '<footer>© Brand 2024</footer>' '<FOOTER>© 2024 X</FOOTER >' \
             '<footer>© 2099–2024 X</footer>'; do
    mk_fixture "$F" "$REAL"
    for f in "$F/de/products/de/"*.html; do printf '<html><body>%s</body></html>\n' "$bad" >"$f"; done
    expect "M$n unusual stray year form" 1 "$F"; n=$((n+1))
  done

  mk_fixture "$F" "$REAL"
  printf '%s\n' '<footer>no year here</footer>' >>"$F/de/page6.html"
  expect "M20 one footer without a year" 2 "$F"

  mk_fixture "$F" "$REAL"
  printf '%s\n' '<footer>© 2024 never closed' >>"$F/de/page7.html"
  expect "M21 unclosed footer" 2 "$F"

  # An unreadable page cannot be simulated for a user that can read everything.
  mk_fixture "$F" "$REAL"; chmod 000 "$F/de/page8.html"
  if [ -r "$F/de/page8.html" ]; then
    echo "UNDETERMINED: this user can read a mode-000 file; M22/M23 cannot run." >&2; exit 2; fi
  expect "M22 unreadable page" 2 "$F"
  printf '%s\n' '<footer>© 2024 X</footer>' >>"$F/ru/page4.html"
  expect "M23 finding beats unreadable" 1 "$F"
  chmod 644 "$F/de/page8.html"

  # --- a confirmed finding outranks could-not-determine (header: 1 outranks 2)
  mk_fixture "$F" "$REAL"
  for f in "$F/hi/"*.html "$F/hi/products/hi/"*.html; do printf '<html><body>Linux</body></html>\n' >"$f"; done
  printf '%s\n' '<footer>© 2024 X</footer>' >>"$F/en/page3.html"
  expect "M24 stray year beats no-subject" 1 "$F"

  mk_fixture "$F" "$REAL"
  for f in "$F/hi/"*.html "$F/hi/products/hi/"*.html; do printf '<html><body>Linux</body></html>\n' >"$f"; done
  printf '%s\n' "${EN_PHRASES[0]}" >>"$F/de/products/de/p1.html"
  expect "M25 EN leak beats no-subject" 1 "$F"

  mk_fixture "$F" '<footer><a href="/x/2001">v</a><!-- 2002 -->&#8212; © 2099 X</footer>'
  expect "CONTROL digits in markup" 0 "$F"

  mk_fixture "$F" "$REAL"
  PERL_UNICODE=SD expect "CONTROL with PERL_UNICODE" 0 "$F"

  mk_fixture "$F" "$REAL"
  expect "CONTROL trailing slash" 0 "$F/"

  rm -rf "$F"; mkdir -p "$F"
  expect "M6 empty output tree" 2 "$F"

  mk_fixture "$F"
  rm -f "$F/ko/products/ko/"*.html
  expect "M7 no localized product page" 2 "$F"

  mk_fixture "$F"
  : >"$F/ar/sitemap.xml"
  expect "M8 empty sitemap" 2 "$F"

  expect "M9 output tree absent" 2 "$SB/never-created"

  mk_fixture "$F"
  expect "CONTROL restored" 0 "$F"

  echo "----------------------------------------------------------------------"
  if [ "$P_FAIL" -gt 0 ]; then
    echo "❌ AUDIT-HARDCODING §1.1 PROOF: FAIL — $P_FAIL of $((P_PASS + P_FAIL)) case(s) did not behave as required."
    exit 1
  fi
  echo "✅ AUDIT-HARDCODING §1.1 MUTATION PROOF: PASS — every green control passed and"
  echo "   every mutation was caught with the right THREE-VALUED verdict: a content"
  echo "   violation as rc 1, and an unauditable tree as rc 2 — never as a pass, and never"
  echo "   as an accusation about the content."
  exit 0
fi

# ─────────────────────────────────────────────────────────────────────────────
# Normal operation
# ─────────────────────────────────────────────────────────────────────────────
if [ -n "$AUDIT_ONLY" ]; then
  [ -d "$AUDIT_ONLY" ] || die "--audit-only target is not a directory: $AUDIT_ONLY"
  echo "[audit] auditing an existing output tree (no build): $AUDIT_ONLY"
  run_checks "$AUDIT_ONLY"
  exit $?
fi

GEN="$ROOT/_tools/gen"
OUT="$(mktemp -d)"
BIN="$(mktemp)"
LOG="$(mktemp)"
trap 'rm -rf "$OUT" "$BIN" "$LOG"' EXIT

echo "[audit] building generator with buildYear=2099 (sentinel year) ..."
( cd "$GEN" && go build -ldflags "-X main.buildYear=2099" -o "$BIN" . ) || {
  echo "  ◍ generator build failed (toolchain absent or source unbuildable)"
  echo ""
  echo "[audit] ◍ UNDETERMINED — gate could not run: the generator did not build"
  exit 2; }

echo "[audit] generating ${#LANGS[@]} language builds into a throwaway dir ..."
for l in "${LANGS[@]}"; do
  "$BIN" -site vasic.digital -lang "$l" -root "$ROOT" -out "$OUT/$l" >"$LOG" 2>&1
  rc=$?
  if [ "$rc" -ne 0 ]; then
    echo "  generator output for lang '$l':"
    sed 's/^/    | /' "$LOG"
    die "generator exited $rc for lang '$l' — nothing to audit"
  fi
done

run_checks "$OUT"
exit $?
