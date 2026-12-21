#!/usr/bin/env bash
# build-cv-pdfs.sh — build the CV PDF for every language and validate each with
# the §11.4.168 exported-document validator, using the flags it really accepts.
#
# Why this exists (VSC-472): the CV build used for PR #162 lived in an untracked
# work directory as scripts/pdfs.sh and called _tests/export/validate-pdf.js with
# flags it does not accept. The validator then ignored them (it ignored ALL
# unknown flags until VSC-472), so the validation step did not do what it said.
# This tracked driver replaces that lost script.
#
# Usage:
#   bash scripts/build-cv-pdfs.sh --out <dir> [--langs "en de ..."]   build + validate
#   bash scripts/build-cv-pdfs.sh --validate-dir <dir> [--langs ...]  validate only
#   bash scripts/build-cv-pdfs.sh --prove-failure                      paired mutation proof
# Default langs: en plus every _content_<lang>/docs/cv.md present.
#
# SAFETY: PDFs are only ever written under --out. --out inside milosvasic.ru/ or
# vasic.digital/ (the live site submodules) is refused (rc 2); publishing a
# regenerated PDF is a separate, approved deploy step, never this script.
# build-pdfs.sh builds all three documents per language; only the CV is judged.
#
# Exit (2 is never a pass): 0 every CV PDF validated PASS; 1 a PDF is missing or
# the validator reported FAIL; 2 could not run (bad args, missing toolchain,
# validator UNDETERMINED).
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
VAL="$ROOT/_tests/export/validate-pdf.js"
BUILD="$ROOT/_tools/pdf/build-pdfs.sh"

OUT="" ; VDIR="" ; LANGS="" ; PROVE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --out) OUT="${2:-}"; shift 2 ;;
    --validate-dir) VDIR="${2:-}"; shift 2 ;;
    --langs) LANGS="${2:-}"; shift 2 ;;
    --prove-failure) PROVE=1; shift ;;
    *) echo "build-cv-pdfs: unknown argument '$1'" >&2; exit 2 ;;
  esac
done

default_langs() {
  printf 'en'
  for d in "$ROOT"/_content_*/docs/cv.md; do
    [ -f "$d" ] || continue
    l="${d#"$ROOT"/_content_}"; printf ' %s' "${l%%/*}"
  done
}

# validate_dir <dir> <langs>: validate Milos_Vasic_CV_<LANG>.pdf for each lang.
validate_dir() {
  local dir="$1" langs="$2" l up pdf rc worst=0 fails=0 undet=0 n=0
  command -v node >/dev/null 2>&1 || { echo "build-cv-pdfs: node missing" >&2; return 2; }
  for l in $langs; do
    up="$(printf '%s' "$l" | tr '[:lower:]' '[:upper:]')"
    pdf="$dir/Milos_Vasic_CV_${up}.pdf"; n=$((n+1))
    if [ ! -f "$pdf" ]; then echo "[cv-pdfs] $l: MISSING $pdf"; fails=$((fails+1)); continue; fi
    node "$VAL" --pdf "$pdf" --out "$dir/validation" --name "cv-$l" \
      --min-words 40 --min-ocr-words 15 --min-images 1 >"$dir/validation-$l.log" 2>&1
    rc=$?
    echo "[cv-pdfs] $l: validator rc=$rc ($(tail -n 2 "$dir/validation-$l.log" | grep -o 'verdict=[A-Z]*' | tail -1))"
    case "$rc" in 0) ;; 1) fails=$((fails+1)) ;; *) undet=$((undet+1)) ;; esac
  done
  [ "$n" -gt 0 ] || { echo "build-cv-pdfs: no languages to validate" >&2; return 2; }
  echo "[cv-pdfs] $n language(s): $fails fail, $undet undetermined"
  [ "$fails" -gt 0 ] && return 1
  [ "$undet" -gt 0 ] && return 2
  return 0
}

if [ "$PROVE" = 1 ]; then
  FIX="$ROOT/_tests/export/fixtures"
  T="$(mktemp -d "${TMPDIR:-/tmp}/cvpdfs-prove.XXXXXX")" || exit 2
  trap 'rm -rf "$T"' EXIT
  [ -f "$FIX/golden-good.pdf" ] && [ -f "$FIX/golden-bad.pdf" ] \
    || { echo "prove: fixtures missing (run _tests/export/build-fixtures.sh)" >&2; exit 2; }
  fail=0; undet=0
  run() { # name expected-rc-class dir-setup...
    local name="$1" want="$2" d="$T/$1"; mkdir -p "$d"; shift 2
    "$@" "$d"; bash "$0" --validate-dir "$d" --langs en >"$d.log" 2>&1; local rc=$?
    case "$want:$rc" in
      0:0|bad:1) echo "PASS $name (rc=$rc)" ;;
      *:2) echo "UNDET $name (rc=2: toolchain could not run)"; undet=1 ;;
      *) echo "FAIL $name: wanted $want, got rc=$rc"; fail=1 ;;
    esac
  }
  put_good() { cp "$FIX/golden-good.pdf" "$1/Milos_Vasic_CV_EN.pdf"; }
  put_bad() { cp "$FIX/golden-bad.pdf" "$1/Milos_Vasic_CV_EN.pdf"; }
  put_trunc() { head -c 300 "$FIX/golden-good.pdf" > "$1/Milos_Vasic_CV_EN.pdf"; }
  put_none() { :; }
  run "C0 control: good PDF validates" 0 put_good
  run "M1 broken PDF (raw markup leak, no images) must fail" bad put_bad
  run "M2 missing CV PDF must fail" bad put_none
  # M3: a truncated/corrupt file must not pass (any non-zero acceptable, never 0)
  d="$T/M3"; mkdir -p "$d"; put_trunc "$d"; bash "$0" --validate-dir "$d" --langs en >"$d.log" 2>&1; rc=$?
  if [ "$rc" -eq 0 ]; then echo "FAIL M3 truncated PDF passed"; fail=1; else echo "PASS M3 truncated PDF rejected (rc=$rc)"; fi
  # M4: validator must reject an unknown flag (the original VSC-472 defect), not ignore it
  node "$VAL" --pdf "$FIX/golden-good.pdf" --out "$T/m4" --name m4 --expects zzz >/dev/null 2>&1; rc=$?
  if [ "$rc" -eq 2 ]; then echo "PASS M4 unknown validator flag rejected (rc=2)"; else echo "FAIL M4 unknown flag gave rc=$rc"; fail=1; fi
  [ "$fail" = 1 ] && exit 1
  [ "$undet" = 1 ] && exit 2
  echo "prove-failure: all mutations caught, control green"; exit 0
fi

[ -n "$LANGS" ] || LANGS="$(default_langs)"
for l in $LANGS; do
  [ -d "$ROOT/_content_$l/docs" ] || [ "$l" = en ] || { echo "build-cv-pdfs: no content for language '$l'" >&2; exit 2; }
done

if [ -n "$VDIR" ]; then validate_dir "$VDIR" "$LANGS"; exit $?; fi

[ -n "$OUT" ] || { echo "build-cv-pdfs: --out <dir> required" >&2; exit 2; }
mkdir -p "$OUT" || exit 2
ABS="$(cd "$OUT" && pwd)"
case "$ABS/" in
  "$ROOT/milosvasic.ru/"*|"$ROOT/vasic.digital/"*) echo "build-cv-pdfs: refusing --out inside a live site submodule" >&2; exit 2 ;;
esac
for t in pandoc weasyprint pdftoppm; do
  command -v "$t" >/dev/null 2>&1 || { echo "build-cv-pdfs: $t missing" >&2; exit 2; }
done
build_rc=0
for l in $LANGS; do
  if OUT_DIR_OVERRIDE="$ABS" VASIC_OUT_DIR_OVERRIDE="$ABS/company" bash "$BUILD" "$l" >"$ABS/build-$l.log" 2>&1; then
    echo "[cv-pdfs] $l: built"
  else
    echo "[cv-pdfs] $l: BUILD FAILED (see $ABS/build-$l.log)"; build_rc=1
  fi
done
validate_dir "$ABS" "$LANGS"; vrc=$?
[ "$build_rc" = 1 ] && [ "$vrc" != 2 ] && exit 1
exit "$vrc"
