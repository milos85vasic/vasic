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
# SAFETY: PDFs and logs are only ever written under --out (or --validate-dir).
# Both must resolve, PHYSICALLY (symlinks followed, longest existing prefix
# resolved), to a path OUTSIDE this repository checkout; anything inside it,
# including the live site submodules milosvasic.ru/ and vasic.digital/, is
# refused (rc 2) BEFORE any directory is created. Publishing a regenerated PDF
# is a separate, approved deploy step, never this script.
# Proof-only switches: CVPDFS_ROOT (fixture root) and
# CVPDFS_DISABLE=physical|checkfirst|argcount weaken one guard so
# --prove-failure can show each guard is what catches its case. They are IGNORED
# (unset at startup) in every normal invocation, even if inherited from the
# environment: they are honoured only when CVPDFS_PROVE_TOKEN matches the secret
# file a running --prove-failure created under CVPDFS_PROVE_DIR, which only the
# prove child invocations receive.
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

# Proof-only switches are stripped from the environment unless this process is a
# prove child carrying the per-run secret token (see header).
PROOF_ROOT="" ; PROOF_DISABLE=""
if [ -n "${CVPDFS_PROVE_TOKEN:-}" ] && [ -n "${CVPDFS_PROVE_DIR:-}" ] \
   && [ -f "$CVPDFS_PROVE_DIR/.token" ] && [ "$(cat "$CVPDFS_PROVE_DIR/.token" 2>/dev/null)" = "$CVPDFS_PROVE_TOKEN" ]; then
  PROOF_ROOT="${CVPDFS_ROOT:-}"; PROOF_DISABLE="${CVPDFS_DISABLE:-}"
fi
unset CVPDFS_ROOT CVPDFS_DISABLE CVPDFS_PROVE_TOKEN CVPDFS_PROVE_DIR

OUT="" ; VDIR="" ; LANGS="" ; PROVE=0 ; CHECK=""
dis() { case " $PROOF_DISABLE " in *" $1 "*) return 0 ;; esac; return 1; }
# need_value <opt> <argc> <value>: an option needing a value must have a non-empty one.
need_value() {
  dis argcount && return 0
  if [ "$2" -lt 2 ] || [ -z "$3" ]; then echo "build-cv-pdfs: option $1 needs a non-empty value" >&2; exit 2; fi
}
while [ $# -gt 0 ]; do
  case "$1" in
    --out) need_value "$1" "$#" "${2:-}"; OUT="${2:-}"; shift 2 ;;
    --validate-dir) need_value "$1" "$#" "${2:-}"; VDIR="${2:-}"; shift 2 ;;
    --langs) need_value "$1" "$#" "${2:-}"; LANGS="${2:-}"; shift 2 ;;
    --check-out) need_value "$1" "$#" "${2:-}"; CHECK="${2:-}"; shift 2 ;;
    --prove-failure) PROVE=1; shift ;;
    *) echo "build-cv-pdfs: unknown argument '$1'" >&2; exit 2 ;;
  esac
done

# phys_path <path>: physical absolute path; resolves the longest existing prefix
# with `cd -P` (so symlinks anywhere in it are followed) and appends the rest.
# A not-yet-existing remainder containing '..' is refused (rc 1).
phys_path() {
  local p="$1" rest="" base d
  case "$p" in /*) ;; *) p="$PWD/$p" ;; esac
  while [ ! -e "$p" ]; do
    [ -L "$p" ] && return 1   # dangling symlink: its target is unknown, refuse
    base="${p##*/}"; [ "$base" = ".." ] && return 1
    rest="/$base$rest"; p="${p%/*}"; [ -n "$p" ] || p="/"
  done
  if [ -d "$p" ]; then d="$(cd -P "$p" 2>/dev/null && pwd -P)" || return 1
  else d="$(cd -P "$(dirname "$p")" 2>/dev/null && pwd -P)/$(basename "$p")" || return 1; fi
  [ "$d" = "/" ] && d=""
  printf '%s%s\n' "$d" "$rest"
}

# guard_out <dir>: rc 0 only if <dir> is physically outside the repo checkout.
# Creates nothing.
guard_out() {
  local want="$1" proot pout
  if dis physical; then proot="$ROOT"; pout="$(case "$want" in /*) printf %s "$want" ;; *) printf '%s/%s' "$PWD" "$want" ;; esac)"
  else
    proot="$(cd -P "$ROOT" && pwd -P)" || return 2
    pout="$(phys_path "$want")" || { echo "build-cv-pdfs: cannot resolve '$want' ('..' in a missing path?)" >&2; return 2; }
  fi
  case "$pout/" in
    "$proot/"*) echo "build-cv-pdfs: refusing '$want' (resolves to $pout, inside the repository checkout; live site dirs milosvasic.ru/ and vasic.digital/ included)" >&2; return 2 ;;
  esac
  return 0
}

[ -n "$PROOF_ROOT" ] && ROOT="$PROOF_ROOT"
if [ -n "$CHECK" ]; then guard_out "$CHECK"; exit $?; fi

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
  REALROOT="$ROOT"; TOK="$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')"; printf '%s' "$TOK" > "$T/.token"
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
  # ---- guard arms (VSC-472 review round): fixture root, nothing live is touched ----
  FR="$T/fixroot"; OUTSIDE="$T/outside"; mkdir -p "$FR/milosvasic.ru/downloads" "$FR/vasic.digital" "$OUTSIDE"
  ln -s "$FR/milosvasic.ru" "$OUTSIDE/lnk"; ln -s "$FR" "$OUTSIDE/rootlnk"
  # arm <name> <mutation|-> <expect-refused:yes|no> -- args...   runs under timeout so a hang cannot stall the gate
  g() { local name="$1" mut="$2" want="$3"; shift 4
    local rc; CVPDFS_PROVE_DIR="$T" CVPDFS_PROVE_TOKEN="$TOK" CVPDFS_ROOT="$FR" CVPDFS_DISABLE="$([ "$mut" = - ] || echo "$mut")" timeout 10 bash "$0" "$@" >/dev/null 2>&1; rc=$?
    if [ "$want" = yes ] && [ "$rc" -eq 2 ]; then echo "PASS $name (rc=2)"; return 0; fi
    if [ "$want" = no ]  && [ "$rc" -ne 2 ]; then echo "CAUGHT $name: mutated guard no longer refuses (rc=$rc)"; return 0; fi
    echo "FAIL $name: expected refusal=$want, rc=$rc"; return 1; }
  # live-state tests: each arm needs the guard to refuse; its mutation must stop refusing
  g "G1 symlink to live site dir refused" - yes -- --check-out "$OUTSIDE/lnk" || fail=1
  g "G1m (mutation: logical paths) is caught" physical no -- --check-out "$OUTSIDE/lnk" || fail=1
  g "G2 symlink under a parent refused" - yes -- --check-out "$OUTSIDE/lnk/downloads" || fail=1
  g "G2m (mutation) is caught" physical no -- --check-out "$OUTSIDE/lnk/downloads" || fail=1
  g "G2b symlink to repo root, missing child, refused" - yes -- --check-out "$OUTSIDE/rootlnk/vasic.digital/new/deep" || fail=1
  g "G2c '..' in a missing path refused" - yes -- --check-out "$OUTSIDE/nope/../../x" || fail=1
  g "G3 plain in-repo path refused" - yes -- --check-out "$FR/milosvasic.ru/downloads" || fail=1
  CVPDFS_PROVE_DIR="$T" CVPDFS_PROVE_TOKEN="$TOK" CVPDFS_ROOT="$FR" timeout 10 bash "$0" --check-out "$OUTSIDE/ok" >/dev/null 2>&1; rc=$?
  if [ "$rc" -eq 0 ]; then echo "PASS G3c outside path accepted (rc=0)"; else echo "FAIL G3c guard refuses a legitimate outside path (rc=$rc)"; fail=1; fi
  # G4: refusal must precede mkdir (nonexistent --out under the live site path)
  CVPDFS_PROVE_DIR="$T" CVPDFS_PROVE_TOKEN="$TOK" CVPDFS_ROOT="$FR" timeout 10 bash "$0" --out "$FR/vasic.digital/x/y" --langs en >/dev/null 2>&1; rc=$?
  if [ "$rc" -eq 2 ] && [ ! -e "$FR/vasic.digital/x" ]; then echo "PASS G4 refused, directory not created"; else echo "FAIL G4 rc=$rc created=$([ -e "$FR/vasic.digital/x" ] && echo yes || echo no)"; fail=1; fi
  CVPDFS_PROVE_DIR="$T" CVPDFS_PROVE_TOKEN="$TOK" CVPDFS_ROOT="$FR" CVPDFS_DISABLE=checkfirst timeout 10 bash "$0" --out "$FR/vasic.digital/z/y" --langs en >/dev/null 2>&1
  if [ -e "$FR/vasic.digital/z" ]; then echo "CAUGHT G4m mutation (mkdir before check) leaves a directory"; else echo "FAIL G4m mutation not detectable"; fail=1; fi
  # A: missing option value => rc 2, never a hang
  for o in --out --langs --validate-dir --check-out; do
    timeout 10 bash "$0" "$o" >/dev/null 2>&1; rc=$?
    if [ "$rc" -eq 2 ]; then echo "PASS A1 '$o' without value rc=2"; else echo "FAIL A1 '$o' without value rc=$rc (124 = hang)"; fail=1; fi
    timeout 10 bash "$0" "$o" "" >/dev/null 2>&1; rc=$?
    if [ "$rc" -eq 2 ]; then echo "PASS A1e '$o' empty value rc=2"; else echo "FAIL A1e '$o' empty value rc=$rc"; fail=1; fi
  done
  CVPDFS_PROVE_DIR="$T" CVPDFS_PROVE_TOKEN="$TOK" CVPDFS_DISABLE=argcount timeout 5 bash "$0" --langs >/dev/null 2>&1; rc=$?
  if [ "$rc" -eq 124 ]; then echo "CAUGHT A1m mutation (no arg count check) hangs (rc=124)"; else echo "FAIL A1m mutation not detectable (rc=$rc)"; fail=1; fi
  # G2d: dangling symlink (target unknown) refused
  ln -s "$T/nonexistent-target/x" "$OUTSIDE/dangling"
  timeout 10 bash "$0" --check-out "$OUTSIDE/dangling" >/dev/null 2>&1; rc=$?
  if [ "$rc" -eq 2 ]; then echo "PASS G2d dangling symlink refused (rc=2)"; else echo "FAIL G2d dangling symlink rc=$rc"; fail=1; fi
  # ---- N arms: the proof-only switches must be IGNORED in NORMAL mode (no token) ----
  # Uses the REAL repo root as the thing to protect; --check-out creates nothing.
  ln -s "$REALROOT/milosvasic.ru" "$OUTSIDE/reallnk"; mkdir -p "$T/decoy"
  CVPDFS_ROOT="$T/decoy" timeout 10 bash "$0" --check-out "$REALROOT/milosvasic.ru/downloads" >/dev/null 2>&1; rc=$?
  if [ "$rc" -eq 2 ]; then echo "PASS N1 inherited CVPDFS_ROOT ignored in normal mode, live path refused (rc=2)"; else echo "FAIL N1 inherited CVPDFS_ROOT defeated the guard (rc=$rc)"; fail=1; fi
  CVPDFS_PROVE_DIR="$T" CVPDFS_PROVE_TOKEN="$TOK" CVPDFS_ROOT="$T/decoy" timeout 10 bash "$0" --check-out "$REALROOT/milosvasic.ru/downloads" >/dev/null 2>&1; rc=$?
  if [ "$rc" -ne 2 ]; then echo "CAUGHT N1m mutation (switch honoured in normal mode) accepts live path (rc=$rc)"; else echo "FAIL N1m mutation not detectable"; fail=1; fi
  CVPDFS_DISABLE=physical timeout 10 bash "$0" --check-out "$OUTSIDE/reallnk" >/dev/null 2>&1; rc=$?
  if [ "$rc" -eq 2 ]; then echo "PASS N2 inherited CVPDFS_DISABLE=physical ignored, symlink to live site refused (rc=2)"; else echo "FAIL N2 rc=$rc"; fail=1; fi
  CVPDFS_PROVE_DIR="$T" CVPDFS_PROVE_TOKEN="$TOK" CVPDFS_DISABLE=physical timeout 10 bash "$0" --check-out "$OUTSIDE/reallnk" >/dev/null 2>&1; rc=$?
  if [ "$rc" -ne 2 ]; then echo "CAUGHT N2m mutation (switch honoured) accepts symlink to live site (rc=$rc)"; else echo "FAIL N2m mutation not detectable"; fail=1; fi
  NZ="$REALROOT/vasic.digital/zz-prove-$$"
  CVPDFS_DISABLE=checkfirst timeout 10 bash "$0" --out "$NZ" --langs en >/dev/null 2>&1; rc=$?
  if [ "$rc" -eq 2 ] && [ ! -e "$NZ" ]; then echo "PASS N3 inherited CVPDFS_DISABLE=checkfirst ignored, refused, nothing created"; else echo "FAIL N3 rc=$rc created=$([ -e "$NZ" ] && echo yes || echo no)"; [ -d "$NZ" ] && rmdir "$NZ"; fail=1; fi
  CVPDFS_PROVE_DIR="$T" CVPDFS_PROVE_TOKEN="$TOK" CVPDFS_ROOT="$FR" CVPDFS_DISABLE=checkfirst timeout 10 bash "$0" --out "$FR/vasic.digital/n3m/y" --langs en >/dev/null 2>&1
  if [ -e "$FR/vasic.digital/n3m" ]; then echo "CAUGHT N3m mutation (switch honoured) creates the directory"; else echo "FAIL N3m mutation not detectable"; fail=1; fi
  CVPDFS_DISABLE=argcount timeout 5 bash "$0" --langs >/dev/null 2>&1; rc=$?
  if [ "$rc" -eq 2 ]; then echo "PASS N4 inherited CVPDFS_DISABLE=argcount ignored (rc=2)"; else echo "FAIL N4 rc=$rc"; fail=1; fi
  [ "$fail" = 1 ] && exit 1
  [ "$undet" = 1 ] && exit 2
  echo "prove-failure: all mutations caught, control green"; exit 0
fi

[ -n "$LANGS" ] || LANGS="$(default_langs)"
for l in $LANGS; do
  [ -d "$ROOT/_content_$l/docs" ] || [ "$l" = en ] || { echo "build-cv-pdfs: no content for language '$l'" >&2; exit 2; }
done

if [ -n "$VDIR" ]; then guard_out "$VDIR" || exit 2; validate_dir "$VDIR" "$LANGS"; exit $?; fi

[ -n "$OUT" ] || { echo "build-cv-pdfs: --out <dir> required" >&2; exit 2; }
if dis checkfirst; then mkdir -p "$OUT" || exit 2; fi
guard_out "$OUT" || exit 2
mkdir -p "$OUT" || exit 2
ABS="$(cd -P "$OUT" && pwd -P)"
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
