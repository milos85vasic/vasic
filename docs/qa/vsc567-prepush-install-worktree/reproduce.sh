#!/usr/bin/env bash
# VSC-567: does `pre-push-gates.sh --install`, run in a linked worktree, put the hook where git reads it?
# Usage: reproduce.sh <worktree of a SCRATCH clone; once fixed, this installs a real hook there>. rc 0 = yes, 1 = no (the defect), 2 = cannot determine.
cd "${1:?worktree}" || exit 2
eff="$(git rev-parse --path-format=absolute --git-path hooks/pre-push)" || exit 2
[ ! -e "$eff" ] || { echo "a hook is already installed at the effective path: cannot determine"; exit 2; }
bash scripts/pre-push-gates.sh --install | grep '^Installed' || exit 2
echo "git reads: $eff"
if [ -x "$eff" ]; then echo "OK: hook is at the path git reads"; else echo "DEFECT: nothing at the path git reads, so a push runs no gate"; exit 1; fi
