#!/usr/bin/env bash
# verify-gitlink-declarations.sh - every gitlink in the INDEX is declared in the INDEX
# .gitmodules, and every .gitmodules declaration has a gitlink.
#
# WHY (VSC-436): commit 2cf23df committed two nested clones (HelixQA/, challenges/) with a
# blanket add. git recorded them as mode-160000 entries with no .gitmodules section, so
# `git submodule status|update|foreach` aborted with rc 128 for the WHOLE repository and
# every fresh clone got two empty directories. No gate compared the index with
# .gitmodules: verify-governance-cascade.sh C6 and verify-manifest-pins.sh both start
# from the declarations, so an undeclared gitlink is invisible to them.
#
# Checked (both sides are read from the index, i.e. from what would be committed; an
# unstaged .gitmodules edit does not count):
#   UNDECLARED  a gitlink whose path no .gitmodules section names
#   NO-URL      a .gitmodules section with a path and no url
#   ORPHAN      a declared path that has no gitlink
#   DUPLICATE   two sections naming the same path
#
# usage: verify-gitlink-declarations.sh [--root DIR] | --prove-failure
# exit : 0 consistent | 1 finding | 2 could not determine (never a pass) | 64 bad usage
# Read-only on the checked repository. --prove-failure writes only inside its own mktemp
# directory. Dependencies: bash, git, coreutils.
set -u
export LC_ALL=C
self="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
root="$(dirname "$(dirname "$self")")"
mode=check
while [ $# -gt 0 ]; do
    case "$1" in
        --root) [ $# -ge 2 ] || { echo "usage: --root DIR" >&2; exit 64; }; root="$2"; shift 2 ;;
        --prove-failure) mode=prove; shift ;;
        -h|--help) sed -n '2,23p' "$self"; exit 0 ;;
        *) echo "unknown argument: $1" >&2; exit 64 ;;
    esac
done

undet() { echo "COULD NOT DETERMINE - $*"; exit 2; }

check() {
    command -v git >/dev/null 2>&1 || undet "git is not available"
    local top real
    real="$(cd "$root" 2>/dev/null && pwd -P)" || undet "no such directory: $root"
    top="$(git -C "$real" rev-parse --show-toplevel 2>/dev/null)" || undet "not a git work tree: $root"
    # An empty placeholder directory inside another repository would otherwise judge the parent.
    [ "$(cd "$top" && pwd -P)" = "$real" ] || undet "$root is not the top level of a git work tree (top level: $top)"

    local tmp; tmp="$(mktemp -d)" || undet "mktemp failed"
    # shellcheck disable=SC2064
    trap "rm -rf -- '$tmp'" EXIT

    git -C "$real" ls-files -s -z >"$tmp/index" 2>"$tmp/err" || undet "git ls-files failed: $(cat "$tmp/err")"
    declare -A link=() declared=() url=() secpath=()
    local rec meta path stage links=0
    while IFS= read -r -d '' rec; do
        meta="${rec%%$'\t'*}"; path="${rec#*$'\t'}"
        stage="${meta##* }"
        [ "$stage" = 0 ] || undet "the index has unmerged entries (first: $path)"
        if [ "${meta%% *}" = 160000 ]; then link["$path"]=1; links=$((links + 1)); fi
    done <"$tmp/index"

    local have=0
    if git -C "$real" cat-file -e :.gitmodules 2>/dev/null; then
        have=1
        git -C "$real" config --blob :.gitmodules --null --list >"$tmp/mods" 2>"$tmp/err" \
            || undet "the staged .gitmodules does not parse: $(cat "$tmp/err")"
        local kv key val name
        while IFS= read -r -d '' kv; do
            key="${kv%%$'\n'*}"; val="${kv#*$'\n'}"
            case "$key" in
                submodule.*.path) name="${key#submodule.}"; secpath["${name%.path}"]="$val" ;;
                submodule.*.url)  name="${key#submodule.}"; [ -n "$val" ] && url["${name%.url}"]=1 ;;
            esac
        done <"$tmp/mods"
    fi

    local bad=0 n
    for n in "${!secpath[@]}"; do
        path="${secpath[$n]}"
        if [ -n "${declared[$path]:-}" ]; then
            echo "DUPLICATE  path '$path' is declared by sections '${declared[$path]}' and '$n'"; bad=1
        fi
        declared["$path"]="$n"
        [ -n "${url[$n]:-}" ] || { echo "NO-URL     section '$n' (path '$path') has no url"; bad=1; }
        [ -n "${link[$path]:-}" ] || { echo "ORPHAN     path '$path' is declared in .gitmodules but the index has no gitlink there"; bad=1; }
    done
    for path in "${!link[@]}"; do
        [ -n "${declared[$path]:-}" ] || { echo "UNDECLARED gitlink '$path' has no .gitmodules entry (git submodule status aborts)"; bad=1; }
    done

    if [ "$bad" -ne 0 ]; then
        echo "FAIL: index gitlinks and the staged .gitmodules disagree."
        echo "      A nested clone added by mistake: git rm --cached <path>, then ignore the path."
        echo "      A real submodule: add it with 'git submodule add', plus its helix-deps.yaml entry."
        return 1
    fi
    [ "$have" -eq 1 ] || [ "$links" -eq 0 ] || undet "internal: gitlinks without .gitmodules produced no finding"
    echo "PASS: $links index gitlink(s), ${#secpath[@]} .gitmodules declaration(s), both directions agree."
    return 0
}

prove() {
    local t; t="$(mktemp -d)" || { echo "UNDETERMINED: mktemp failed"; return 2; }
    # shellcheck disable=SC2064
    trap "rm -rf -- '$t'" EXIT
    local -a G=(env -u GIT_DIR -u GIT_WORK_TREE -u GIT_INDEX_FILE GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
                git -c user.email=a@b -c user.name=t -c protocol.file.allow=always -c advice.addEmbeddedRepo=false)
    "${G[@]}" init -q -b main "$t/up" && "${G[@]}" -C "$t/up" commit -q --allow-empty -m a \
        || { echo "UNDETERMINED: cannot build the sandbox"; return 2; }
    "${G[@]}" init -q -b main "$t/base" \
        && "${G[@]}" -C "$t/base" submodule add -q "$t/up" 'sub/real one' >/dev/null 2>&1 \
        && "${G[@]}" -C "$t/base" commit -qm base \
        || { echo "UNDETERMINED: cannot build the sandbox"; return 2; }

    local bad=0 out rc
    # expect LABEL WANT-RC NEEDLE DIR
    expect() {
        out="$(env GIT_CONFIG_GLOBAL=/dev/null bash "$self" --root "$4" 2>&1)"; rc=$?
        if [ "$rc" = "$2" ] && grep -qF -- "$3" <<<"$out"; then echo "  ok   $1 (rc=$rc)"
        else echo "  BAD  $1: want rc=$2 containing '$3', got rc=$rc"; printf '%s\n' "$out" | sed 's/^/         /'; bad=1; fi
    }
    fresh() { rm -rf -- "$t/m"; cp -a "$t/base" "$t/m"; }

    expect "control: declared submodule, path with a space" 0 "PASS: 1 index gitlink(s)" "$t/base"

    # M1 is the real defect, reproduced the way 2cf23df made it: a nested clone plus a blanket add.
    fresh; "${G[@]}" clone -q "$t/up" "$t/m/HelixQA" 2>/dev/null; "${G[@]}" -C "$t/m" add -A 2>/dev/null
    expect "M1 nested clone swept in by 'add -A'" 1 "UNDECLARED gitlink 'HelixQA'" "$t/m"
    if "${G[@]}" -C "$t/m" submodule status >/dev/null 2>&1; then echo "  BAD  M1: git submodule status did not abort, the fixture is not the defect"; bad=1
    else echo "  ok   M1 fixture really breaks git submodule status"; fi

    fresh; "${G[@]}" -C "$t/m" rm -q --cached .gitmodules
    expect "M2 gitlink with no staged .gitmodules at all" 1 "UNDECLARED gitlink 'sub/real one'" "$t/m"

    fresh; "${G[@]}" clone -q "$t/up" "$t/m/late" 2>/dev/null; "${G[@]}" -C "$t/m" add late 2>/dev/null
    "${G[@]}" config -f "$t/m/.gitmodules" submodule.late.path late
    "${G[@]}" config -f "$t/m/.gitmodules" submodule.late.url "$t/up"
    expect "M3 declaration present only UNSTAGED" 1 "UNDECLARED gitlink 'late'" "$t/m"
    "${G[@]}" -C "$t/m" add .gitmodules
    expect "M3 control: the same declaration staged" 0 "PASS: 2 index gitlink(s)" "$t/m"

    fresh; "${G[@]}" config -f "$t/m/.gitmodules" --unset 'submodule.sub/real one.url'; "${G[@]}" -C "$t/m" add .gitmodules
    expect "M4 section without url" 1 "NO-URL" "$t/m"

    fresh; "${G[@]}" -C "$t/m" rm -q --cached 'sub/real one'
    expect "M5 declaration without a gitlink" 1 "ORPHAN" "$t/m"

    fresh; "${G[@]}" config -f "$t/m/.gitmodules" submodule.twin.path 'sub/real one'
    "${G[@]}" config -f "$t/m/.gitmodules" submodule.twin.url "$t/up"; "${G[@]}" -C "$t/m" add .gitmodules
    expect "M6 two sections for one path" 1 "DUPLICATE" "$t/m"

    fresh; printf '[submodule "x\n' >"$t/m/.gitmodules"; "${G[@]}" -C "$t/m" add .gitmodules
    expect "U1 unparseable .gitmodules" 2 "COULD NOT DETERMINE" "$t/m"
    mkdir -p "$t/plain"
    GIT_CEILING_DIRECTORIES="$t" expect "U2 not a git work tree" 2 "COULD NOT DETERMINE" "$t/plain"
    mkdir -p "$t/base/emptydir"
    expect "U3 a directory inside another repository" 2 "not the top level" "$t/base/emptydir"

    if [ "$bad" -eq 0 ]; then echo "PROVE-FAILURE: PASS (mutations M1-M6 caught, U1-U3 undetermined, controls green)"; return 0; fi
    echo "PROVE-FAILURE: FAIL"; return 1
}

if [ "$mode" = prove ]; then prove; else check; fi
