#!/usr/bin/env bash
# verify-cv-positions.sh -- every copy of a position's dates equals _content/career/profile.yaml (VSC-537).
# Entry point for the check registry. It runs _tools/career/check_positions.py (dates, every copy) and
# _tools/career/cv_md.py (the position lines of the 15 cv.md files are what the source generates, text included).
#
# USAGE  verify-cv-positions.sh [--root DIR] [--site DIR] [--umbrella-only] [--prove-failure]
#        --site is the milosvasic.ru checkout (default: <root>/milosvasic.ru); --umbrella-only leaves it out.
# EXIT   0 all copies equal the source | 1 a copy differs | 2 could not determine (never a pass)
# SAFETY read-only; --prove-failure works on copies in its own temporary directory.
set -u
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd); ROOT=$(cd "$HERE/.." && pwd); ARGS=(); MD=(); PROVE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --root|--site) [ -n "${2:-}" ] || { echo "verify-cv-positions: $1 needs a directory" >&2; exit 2; }
            ARGS+=("$1" "$2"); [ "$1" = --root ] && MD=("$1" "$2"); shift 2 ;;
    --umbrella-only) ARGS+=("$1"); shift ;;
    --prove-failure) ARGS=(--prove-failure); PROVE=1; shift ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    *) echo "verify-cv-positions: unknown argument: $1" >&2; exit 2 ;;
  esac
done
python3 -c 'import yaml' 2>/dev/null || { echo "verify-cv-positions: python3 with PyYAML is needed -- exit 2" >&2; exit 2; }
TMPDIR=$(mktemp -d) || exit 2
export TMPDIR
trap 'rm -rf "${TMPDIR:?}"' EXIT
python3 "$ROOT/_tools/career/check_positions.py" ${ARGS[@]+"${ARGS[@]}"}; dates=$?
if [ "$PROVE" = 1 ]; then
  python3 "$ROOT/_tools/career/test_cv_md.py"; text=$?
else
  python3 "$ROOT/_tools/career/cv_md.py" ${MD[@]+"${MD[@]}"}; text=$?
fi
# A difference outranks "could not determine"; any other code that is not 0 is "could not determine".
if [ "$dates" = 1 ] || [ "$text" = 1 ]; then exit 1; fi
if [ "$dates" = 0 ] && [ "$text" = 0 ]; then exit 0; fi
exit 2
