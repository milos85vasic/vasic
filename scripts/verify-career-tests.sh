#!/usr/bin/env bash
# verify-career-tests.sh -- run the career unit tests under _tools/career as a registered check (VSC-605).
# Before this, only test_cv_md.py ran in a check (verify-cv-positions.sh); the vault tests ran nowhere.
#
# USAGE  verify-career-tests.sh [--root DIR] [--pattern GLOB | --all] [--prove-failure]
#        default pattern: test_vault*.py (measured on a fresh clone: 94 tests, about 35 s).
#        --all runs every test_*.py (slow: PDF and browser builds; not a default for that reason).
# EXIT   0 every selected test ran and passed, none skipped
#        1 a test failed or errored
#        2 could not determine: no python3, no tests found, or a test was SKIPPED. A skip is a test that did
#          not run; it is never counted as a pass. The skip reasons are printed with their counts.
# SAFETY read-only; --prove-failure builds throwaway fixture roots in its own temporary directory.
set -u
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd); ROOT=$(cd "$HERE/.." && pwd); PATTERN='test_vault*.py'; PROVE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --root) [ -n "${2:-}" ] || { echo "verify-career-tests: --root needs a directory" >&2; exit 2; }
            ROOT="$2"; shift 2 ;;
    --pattern) [ -n "${2:-}" ] || { echo "verify-career-tests: --pattern needs a glob" >&2; exit 2; }
            PATTERN="$2"; shift 2 ;;
    --all) PATTERN='test_*.py'; shift ;;
    --prove-failure) PROVE=1; shift ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) echo "verify-career-tests: unknown argument: $1" >&2; exit 2 ;;
  esac
done

# run_tests ROOT PATTERN -> prints the verdict, returns 0 | 1 | 2
run_tests() {
  local root="$1" pat="$2" log rc ran skipped
  command -v python3 >/dev/null 2>&1 || { echo "UNDET  verify-career-tests: python3 not found"; return 2; }
  [ -d "$root/_tools/career" ] || { echo "UNDET  verify-career-tests: no _tools/career under $root"; return 2; }
  log=$(mktemp) || return 2
  ( cd "$root" && python3 -I -m unittest discover -s _tools/career -p "$pat" -t . -v ) > "$log" 2>&1; rc=$?
  ran=$(sed -n 's/^Ran \([0-9][0-9]*\) test.*/\1/p' "$log" | tail -n1)
  skipped=$(grep -cE "\.\.\. skipped " "$log")
  if [ -z "$ran" ]; then
    echo "UNDET  verify-career-tests: unittest printed no 'Ran N tests' line (rc $rc); last lines:"; tail -n 5 "$log"
    rm -f "$log"; return 2
  fi
  if [ "$ran" -eq 0 ]; then
    echo "UNDET  verify-career-tests: pattern $pat matched 0 tests - nothing was checked"; rm -f "$log"; return 2
  fi
  if [ "$rc" -ne 0 ]; then
    echo "FAIL   verify-career-tests: rc $rc over $ran test(s), pattern $pat"; grep -E '^(FAIL|ERROR):' "$log" | head -n 20
    rm -f "$log"; return 1
  fi
  if [ "$skipped" -gt 0 ]; then
    echo "UNDET  verify-career-tests: $ran test(s) ran, $skipped SKIPPED - skipped tests did not run and are not a pass. Reasons:"
    grep -E "\.\.\. skipped " "$log" | sed -E "s/.*\.\.\. skipped //" | sort | uniq -c | sort -rn | sed 's/^/         /'
    rm -f "$log"; return 2
  fi
  echo "PASS   verify-career-tests: $ran test(s) ran and passed, 0 skipped (pattern $pat)"
  rm -f "$log"; return 0
}

if [ "$PROVE" = 0 ]; then
  run_tests "$ROOT" "$PATTERN"; exit $?
fi

# --prove-failure: each case builds a fixture root and the check must answer exactly as stated.
T=$(mktemp -d) || exit 2
trap 'rm -rf "${T:?}"' EXIT
fails=0
mk() { mkdir -p "$T/$1/_tools/career"; : > "$T/$1/_tools/career/__init__.py"; printf '%s\n' "$2" > "$T/$1/_tools/career/test_vault_x.py"; }
case_() {  # name want-rc want-substring
  local out rc
  out=$(run_tests "$T/$1" 'test_vault*.py' 2>&1); rc=$?
  if [ "$rc" = "$2" ] && grep -qF -- "$3" <<<"$out"; then printf 'PROOF OK   %-28s rc=%s and named: %s\n' "$1" "$rc" "$3"
  else printf 'PROOF FAIL %-28s rc=%s (wanted %s) needle=%s\n%s\n' "$1" "$rc" "$2" "$3" "$out"; fails=$((fails+1)); fi
}
HDR='import unittest
class T(unittest.TestCase):'
mk pass   "$HDR
    def test_a(self): self.assertTrue(True)"
mk fail   "$HDR
    def test_a(self): self.assertTrue(False)"
mk skip   "$HDR
    @unittest.skip('vault.js absent')
    def test_a(self): pass
    def test_b(self): pass"
mk empty  "import unittest"
mk broken "import not_a_module_anywhere"
case_ pass   0 "1 test(s) ran and passed, 0 skipped"
case_ fail   1 "FAIL   verify-career-tests"
case_ skip   2 "vault.js absent"
case_ empty  2 "matched 0 tests"
case_ broken 1 "FAIL"
out=$(run_tests "$T/nonexistent" 'test_vault*.py' 2>&1); rc=$?
if [ "$rc" = 2 ]; then echo "PROOF OK   no _tools/career            rc=2 and named: no _tools/career"; else echo "PROOF FAIL no _tools/career rc=$rc"; fails=$((fails+1)); fi
if [ "$fails" = 0 ]; then echo "ALL MUTATIONS CAUGHT"; exit 0; fi
echo "$fails PROOF CASE(S) FAILED"; exit 1
