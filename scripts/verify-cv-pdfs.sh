#!/usr/bin/env bash
# verify-cv-pdfs.sh -- the two tracked CV PDFs still match what their sources build (VSC-613).
# assets/milosvasic.ru/static/cv/ tracks Milos_Vasic_CV_Android_Mobile_FullStack_EN.pdf and
# Milos_Vasic_CV_AI_Engineer_EN.pdf. Nothing compared them with their sources; commits 62d7a364 and
# f5aa9164 each had to regenerate them after a source change. Measured 2027-01-01 on the host that built
# them: the build IS byte-reproducible when SOURCE_DATE_EPOCH is the tracked file's CreationDate (two
# rebuilds and the tracked file had the same sha256), so this check rebuilds and compares.
#
# For each PDF: rebuild (_tools/cv_android/build.py, build_ai.py) into a temporary directory at the tracked
# file's own CreationDate epoch, then
#   identical bytes                                  -> PASS
#   bytes differ, same Producer, text differs        -> FAIL (stale against its source)
#   bytes differ, same Producer, text same           -> FAIL (same toolchain, different file)
#   bytes differ, other Producer (TeX engine)        -> UNDET if the text is equal (other toolchain: byte
#                                                       equality cannot be asked of it), FAIL if the text differs
# HONEST LIMIT: on another toolchain this check can only compare extracted text, and says so (UNDET, never PASS).
#
# USAGE  verify-cv-pdfs.sh [--root DIR] [--only android|ai] [--prove-failure]
# EXIT   0 every selected PDF rebuilds byte-identically | 1 a PDF is stale or differs | 2 could not determine
# SAFETY read-only on the tree; builds into a temporary directory. About 20 s per PDF.
set -u
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd); ROOT=$(cd "$HERE/.." && pwd); ONLY=""; PROVE=0
PDFDIR=""
while [ $# -gt 0 ]; do
  case "$1" in
    --root) [ -n "${2:-}" ] || { echo "verify-cv-pdfs: --root needs a directory" >&2; exit 2; }; ROOT="$2"; shift 2 ;;
    --pdf-dir) [ -n "${2:-}" ] || { echo "verify-cv-pdfs: --pdf-dir needs a directory" >&2; exit 2; }; PDFDIR="$2"; shift 2 ;;
    --only) case "${2:-}" in android|ai) ONLY="$2"; shift 2 ;; *) echo "verify-cv-pdfs: --only android|ai" >&2; exit 2 ;; esac ;;
    --prove-failure) PROVE=1; shift ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "verify-cv-pdfs: unknown argument: $1" >&2; exit 2 ;;
  esac
done
[ -n "$PDFDIR" ] || PDFDIR="$ROOT/assets/milosvasic.ru/static/cv"

producer_of() { pdfinfo "$1" 2>/dev/null | sed -n 's/^Producer:[[:space:]]*//p'; }
text_of()     { pdftotext -layout "$1" - 2>/dev/null; }

# check_one LABEL PDF-NAME BUILDER   -> prints the verdict line, returns 0|1|2
check_one() {
  local label="$1" name="$2" builder="$3" tracked="$PDFDIR/$2" tmp iso epoch rebuilt ptrack preb brc
  for t in pdfinfo pdftotext lualatex python3; do
    command -v "$t" >/dev/null 2>&1 || { echo "UNDET  $label: $t not found"; return 2; }
  done
  [ -f "$tracked" ] || { echo "UNDET  $label: $tracked is absent"; return 2; }
  [ -f "$ROOT/_tools/cv_android/$builder" ] || { echo "UNDET  $label: builder _tools/cv_android/$builder is absent under $ROOT"; return 2; }
  iso=$(pdfinfo -isodates "$tracked" 2>/dev/null | sed -n 's/^CreationDate:[[:space:]]*//p')
  epoch=$(python3 -I -c 'import sys,datetime; print(int(datetime.datetime.fromisoformat(sys.argv[1]).timestamp()))' "$iso" 2>/dev/null) \
    || { echo "UNDET  $label: cannot read a CreationDate from $name (got '${iso}')"; return 2; }
  tmp=$(mktemp -d) || return 2
  python3 "$ROOT/_tools/cv_android/$builder" --out "$tmp" --epoch "$epoch" > "$tmp/build.log" 2>&1; brc=$?
  if [ "$brc" != 0 ]; then
    echo "UNDET  $label: the build itself failed (rc $brc), so the PDF cannot be compared; last lines:"; tail -n 4 "$tmp/build.log" | sed 's/^/         /'
    rm -rf "$tmp"; return 2
  fi
  rebuilt="$tmp/$name"
  [ -f "$rebuilt" ] || { echo "UNDET  $label: the builder wrote no $name"; rm -rf "$tmp"; return 2; }
  if cmp -s "$tracked" "$rebuilt"; then
    echo "PASS   $label: rebuilt at epoch $epoch, byte-identical to the tracked file (sha256 $(sha256sum "$tracked" | cut -c1-16))"
    rm -rf "$tmp"; return 0
  fi
  ptrack=$(producer_of "$tracked"); preb=$(producer_of "$rebuilt")
  [ -n "${CVPDF_PROVE_REBUILT_PRODUCER:-}" ] && preb="$CVPDF_PROVE_REBUILT_PRODUCER"   # --prove-failure only
  if ! cmp -s <(text_of "$tracked") <(text_of "$rebuilt"); then
    echo "FAIL   $label: the tracked PDF's text differs from what its source builds now - it is stale (tracked $(stat -c %s "$tracked") bytes, rebuilt $(stat -c %s "$rebuilt") bytes)"
    rm -rf "$tmp"; return 1
  fi
  if [ "$ptrack" = "$preb" ]; then
    echo "FAIL   $label: same toolchain ($ptrack) and same text, but the bytes differ (tracked $(stat -c %s "$tracked"), rebuilt $(stat -c %s "$rebuilt"))"
    rm -rf "$tmp"; return 1
  fi
  echo "UNDET  $label: text equal, bytes differ, but the engine differs (tracked '$ptrack', here '$preb'): byte equality cannot be asked of another toolchain. NOT a pass."
  rm -rf "$tmp"; return 2
}

run_all() {
  local rc=0 r worst=0
  if [ -z "$ONLY" ] || [ "$ONLY" = android ]; then check_one android Milos_Vasic_CV_Android_Mobile_FullStack_EN.pdf build.py; r=$?; [ $r -gt $worst ] && worst=$r; [ $r = 1 ] && rc=1; fi
  if [ -z "$ONLY" ] || [ "$ONLY" = ai ]; then check_one ai Milos_Vasic_CV_AI_Engineer_EN.pdf build_ai.py; r=$?; [ $r -gt $worst ] && worst=$r; [ $r = 1 ] && rc=1; fi
  [ $rc = 1 ] && return 1
  return $worst
}

if [ "$PROVE" = 0 ]; then run_all; exit $?; fi

# --prove-failure: tracked-PDF variants in a temporary directory; each must be answered exactly as stated.
T=$(mktemp -d) || exit 2
trap 'rm -rf "${T:?}"' EXIT
fails=0
A=Milos_Vasic_CV_Android_Mobile_FullStack_EN.pdf; I=Milos_Vasic_CV_AI_Engineer_EN.pdf
SRC="$ROOT/assets/milosvasic.ru/static/cv"
[ -f "$SRC/$A" ] && [ -f "$SRC/$I" ] || { echo "UNDET  verify-cv-pdfs: no tracked PDFs under $SRC to build fixtures from"; exit 2; }
variant() { mkdir -p "$T/$1"; cp "$SRC/$A" "$T/$1/$A"; cp "$SRC/$I" "$T/$1/$I"; }
case_() {  # name want-rc needle [env assignment]
  local out rc
  out=$(env "${4:-CVPDF_X=}" bash "${BASH_SOURCE[0]}" --root "$ROOT" --pdf-dir "$T/$1" --only android 2>&1); rc=$?
  if [ "$rc" = "$2" ] && grep -qF -- "$3" <<<"$out"; then printf 'PROOF OK   %-22s rc=%s and named: %s\n' "$1" "$rc" "$3"
  else printf 'PROOF FAIL %-22s rc=%s (wanted %s) needle=%s\n%s\n' "$1" "$rc" "$2" "$3" "$out"; fails=$((fails+1)); fi
}
variant clean;     case_ clean 0 "byte-identical"
variant stale;     cp "$SRC/$I" "$T/stale/$A";          case_ stale 1 "it is stale"
variant padded;    printf '\n' >> "$T/padded/$A";       case_ padded 1 "same toolchain"
variant othertool; printf '\n' >> "$T/othertool/$A";    case_ othertool 2 "the engine differs" CVPDF_PROVE_REBUILT_PRODUCER=fakeTeX-0.0
variant missing;   rm -f "$T/missing/$A";               case_ missing 2 "is absent"
if [ "$fails" = 0 ]; then echo "ALL MUTATIONS CAUGHT"; exit 0; fi
echo "$fails PROOF CASE(S) FAILED"; exit 1
