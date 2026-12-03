#!/usr/bin/env bash
# scripts/worktree-bootstrap.sh — make a FRESH git worktree of this umbrella able to
# reach a verdict (gap register B5: UG-06, UG-09, UG-10, UG-14 share this root cause:
# uninitialised submodules and no test dependencies, which show up as rc 2 / false DRIFT).
#
# It initialises every submodule declared in .gitmodules at the commit the INDEX pins
# (never bumps a gitlink), optionally borrowing objects from another checkout with
# git's --reference so no full clone is needed, and optionally links _tests/node_modules.
#
# usage: scripts/worktree-bootstrap.sh [--root DIR] [--reference DIR] [--link-node-modules DIR] [--dry-run]
#   --root DIR               worktree to bootstrap (default: the checkout containing this script)
#   --reference DIR          another checkout whose submodule object stores are borrowed
#   --link-node-modules DIR  symlink DIR/_tests/node_modules into the root's _tests/ if absent
#   --dry-run                print what would be done, change nothing
# exit: 0 every declared submodule initialised AND `git submodule status` runs clean
#       2 could not complete or could not determine (named, never a pass)
#       64 bad usage
# It only mutates the named root. It is a lifecycle tool (registered `exempt`), and it
# asserts nothing about the repository other than the post-condition it prints.
set -u
ROOT=""; REF=""; LINK=""; DRY=0
while [ $# -gt 0 ]; do
    case "$1" in
        --root) [ $# -ge 2 ] || { echo "worktree-bootstrap: --root needs a value" >&2; exit 64; }; ROOT="${2:-}"; shift 2 ;;
        --reference) [ $# -ge 2 ] || { echo "worktree-bootstrap: --reference needs a value" >&2; exit 64; }; REF="${2:-}"; shift 2 ;;
        --link-node-modules) [ $# -ge 2 ] || { echo "worktree-bootstrap: --link-node-modules needs a value" >&2; exit 64; }; LINK="${2:-}"; shift 2 ;;
        --dry-run) DRY=1; shift ;;
        -h|--help) sed -n 2,20p "$0"; exit 0 ;;
        *) echo "worktree-bootstrap: unknown argument '$1'" >&2; exit 64 ;;
    esac
done
[ -n "$ROOT" ] || ROOT="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
if [ ! -f "$ROOT/.gitmodules" ] || ! git -C "$ROOT" rev-parse --git-dir >/dev/null 2>&1; then
    echo "worktree-bootstrap: COULD NOT DETERMINE — $ROOT is not a git checkout with a .gitmodules" >&2
    exit 2
fi
fail=0; n=0; paths=()
while read -r _ path; do
    [ -n "$path" ] || continue
    n=$((n+1)); paths+=("$path")
    refarg=()
    if [ -n "$REF" ] && [ -e "$REF/$path/.git" ]; then refarg=(--reference "$REF/$path"); fi
    if [ "$DRY" = 1 ]; then
        echo "would: git -C $ROOT submodule update --init ${refarg[*]:-} $path"; continue
    fi
    if timeout 300 git -C "$ROOT" submodule update --init "${refarg[@]}" -- "$path" >/dev/null 2>&1; then
        echo "ok      $path"
    else
        echo "FAILED  $path (not initialised; a private repository needs credentials, or the pinned commit is unreachable)" >&2
        fail=$((fail+1))
    fi
done < <(git -C "$ROOT" config -f .gitmodules --get-regexp 'submodule\..*\.path')
if [ -n "$LINK" ]; then
    if [ -e "$ROOT/_tests/node_modules" ]; then echo "keep    _tests/node_modules (already present)"
    elif [ ! -d "$LINK/_tests/node_modules" ]; then echo "FAILED  --link-node-modules: $LINK/_tests/node_modules does not exist" >&2; fail=$((fail+1))
    elif [ "$DRY" = 1 ]; then echo "would: ln -s $LINK/_tests/node_modules $ROOT/_tests/node_modules"
    else ln -s "$LINK/_tests/node_modules" "$ROOT/_tests/node_modules" && echo "linked  _tests/node_modules"; fi
fi
if [ "$DRY" = 1 ]; then echo "dry run: $n submodule(s) declared"; [ "$fail" -eq 0 ] || exit 2; exit 0; fi
undet() { echo "worktree-bootstrap: COULD NOT DETERMINE — $*" >&2; }
# An empty list means .gitmodules declared nothing or could not be read; neither is a bootstrap.
if [ "$n" -eq 0 ]; then undet "no submodule path could be read from $ROOT/.gitmodules"; exit 2; fi
# The exit status of `git submodule status` is checked on its own: when it aborts, the
# lines it did not print are NOT initialised submodules, so counting them proves nothing.
unin=unknown
if out="$(git -C "$ROOT" submodule status -- "${paths[@]}")"; then
    unin="$(printf '%s\n' "$out" | grep -c '^-')"
else
    undet "'git submodule status' failed for the declared submodules (git's message is above)"
fi
# The unscoped form also covers gitlinks .gitmodules does not declare; git aborts on those.
whole=0
if ! err="$(git -C "$ROOT" submodule status 2>&1 >/dev/null)"; then
    whole=1
    undet "'git submodule status' aborted: $err"
    undeclared="$(comm -23 \
        <(git -C "$ROOT" ls-files -s | awk -F'\t' '$1 ~ /^160000 / {print $2}' | LC_ALL=C sort -u) \
        <(printf '%s\n' "${paths[@]}" | LC_ALL=C sort -u))"
    if [ -n "$undeclared" ]; then
        echo "gitlinks in the index with NO .gitmodules entry (NOT initialised by this script):" >&2
        printf '%s\n' "$undeclared" | sed 's/^/  /' >&2
    fi
fi
echo "post-condition: $n declared, $unin uninitialised, $fail step(s) failed"
if [ "$whole" -ne 0 ] || [ "$fail" -gt 0 ] || [ "$unin" != 0 ]; then exit 2; fi
exit 0
