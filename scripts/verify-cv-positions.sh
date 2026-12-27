#!/usr/bin/env bash
# verify-cv-positions.sh -- every copy of a position's dates equals _content/career/profile.yaml (VSC-537).
# Entry point for the check registry; the check itself is _tools/career/check_positions.py (its header has the details).
#
# USAGE  verify-cv-positions.sh [--root DIR] [--site DIR] [--umbrella-only] [--prove-failure]
#        --site is the milosvasic.ru checkout (default: <root>/milosvasic.ru); --umbrella-only leaves it out.
# EXIT   0 all copies equal the source | 1 a copy differs | 2 could not determine (never a pass)
# SAFETY read-only; --prove-failure works on copies in its own temporary directory.
set -u
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd); ROOT=$(cd "$HERE/.." && pwd); ARGS=()
while [ $# -gt 0 ]; do
  case "$1" in
    --root) ARGS+=(--root "${2:-}"); shift; [ $# -gt 0 ] && shift ;;
    --site) ARGS+=(--site "${2:-}"); shift; [ $# -gt 0 ] && shift ;;
    --umbrella-only) ARGS+=(--umbrella-only); shift ;;
    --prove-failure) ARGS=(--prove-failure); shift ;;
    -h|--help) sed -n '2,8p' "$0"; exit 0 ;;
    *) echo "verify-cv-positions: unknown argument: $1" >&2; exit 2 ;;
  esac
done
python3 -c 'import yaml' 2>/dev/null || { echo "verify-cv-positions: python3 with PyYAML is needed -- exit 2" >&2; exit 2; }
TMPDIR=$(mktemp -d) || exit 2
export TMPDIR
trap 'rm -rf "${TMPDIR:?}"' EXIT
python3 "$ROOT/_tools/career/check_positions.py" ${ARGS[@]+"${ARGS[@]}"}
