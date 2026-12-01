#!/usr/bin/env bash
# verify-gitlink-declarations.sh - every gitlink is declared in .gitmodules and every
# .gitmodules declaration has a gitlink, in the INDEX and in HEAD.
#
# WHY (VSC-436): commit 2cf23df committed two nested clones (HelixQA/, challenges/) with a
# blanket add. git recorded them as mode-160000 entries with no .gitmodules section, so
# `git submodule status|update|foreach` aborted with rc 128 for the WHOLE repository and
# every fresh clone got two empty directories. No gate compared the index with
# .gitmodules: verify-governance-cascade.sh C6 and verify-manifest-pins.sh both start
# from the declarations, so an undeclared gitlink is invisible to them.
#
# Checked, twice: the index against the staged .gitmodules (what would be committed; an
# unstaged .gitmodules edit does not count), and HEAD against HEAD's .gitmodules (what a
# push carries; lines are prefixed "HEAD:"). A repository with no commit yet has no HEAD.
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

    # The index is what would be committed; HEAD is what a push carries. A stray entry
    # that is committed and then only un-staged is clean in one and present in the other.
    git -C "$real" ls-files -s -z >"$tmp/index" 2>"$tmp/err" || undet "git ls-files failed: $(cat "$tmp/err")"
    local rec stage
    while IFS= read -r -d '' rec; do
        stage="${rec%%$'\t'*}"; stage="${stage##* }"
        [ "$stage" = 0 ] || undet "the index has unmerged entries (first: ${rec#*$'\t'})"
    done <"$tmp/index"

    local head=1 ref
    if ! git -C "$real" rev-parse -q --verify 'HEAD^{commit}' >/dev/null 2>&1; then
        # Only a branch that does not exist yet is "no commit"; anything else is unreadable.
        ref="$(git -C "$real" symbolic-ref -q HEAD)" || undet "HEAD does not resolve to a commit"
        git -C "$real" show-ref -q --verify "$ref" 2>/dev/null && undet "HEAD does not resolve to a commit"
        [ ! -e "$(git -C "$real" rev-parse --path-format=absolute --git-path "$ref")" ] \
            || undet "HEAD does not resolve to a commit"
        head=0
    fi

    local bad=0 links=0 mods=0 summary
    judge "" "$tmp/index" ':.gitmodules'
    local index_links=$links index_mods=$mods
    summary="no commit yet, so only the index was judged"
    if [ "$head" -eq 1 ]; then
        git -C "$real" ls-tree -r -z HEAD >"$tmp/head" 2>"$tmp/err" || undet "git ls-tree HEAD failed: $(cat "$tmp/err")"
        judge "HEAD: " "$tmp/head" 'HEAD:.gitmodules'
        summary="HEAD agrees too ($links gitlink(s), $mods declaration(s))"
    fi

    if [ "$bad" -ne 0 ]; then
        echo "FAIL: gitlinks and .gitmodules disagree (lines marked HEAD: are in the commit; others are staged)."
        echo "      A nested clone added by mistake: git rm --cached <path>, ignore the path, and commit."
        echo "      A real submodule: add it with 'git submodule add', plus its helix-deps.yaml entry."
        return 1
    fi
    echo "PASS: $index_links index gitlink(s), $index_mods .gitmodules declaration(s), both directions agree; $summary."
    return 0
}

# judge PREFIX LISTING GITMODULES-BLOB: compares one tree (NUL-separated "<mode> ...\t<path>")
# with the .gitmodules of that same tree. Uses check()'s locals: real, tmp, bad, links, mods.
judge() {
    local prefix="$1" listing="$2" blob="$3"
    declare -A link=() declared=() url=() secpath=()
    local rec meta path
    links=0
    while IFS= read -r -d '' rec; do
        meta="${rec%%$'\t'*}"; path="${rec#*$'\t'}"
        if [ "${meta%% *}" = 160000 ]; then link["$path"]=1; links=$((links + 1)); fi
    done <"$listing"

    local have=0 found=0
    if git -C "$real" cat-file -e "$blob" 2>/dev/null; then
        have=1
        git -C "$real" config --blob "$blob" --null --list >"$tmp/mods" 2>"$tmp/err" \
            || undet "${prefix}.gitmodules does not parse: $(cat "$tmp/err")"
        local kv key val name
        while IFS= read -r -d '' kv; do
            key="${kv%%$'\n'*}"; val="${kv#*$'\n'}"
            case "$key" in
                submodule.*.path) name="${key#submodule.}"; secpath["${name%.path}"]="$val" ;;
                submodule.*.url)  name="${key#submodule.}"; [ -n "$val" ] && url["${name%.url}"]=1 ;;
            esac
        done <"$tmp/mods"
    fi
    mods=${#secpath[@]}

    local n
    for n in "${!secpath[@]}"; do
        path="${secpath[$n]}"
        if [ -n "${declared[$path]:-}" ]; then
            echo "${prefix}DUPLICATE  path '$path' is declared by sections '${declared[$path]}' and '$n'"; found=1
        fi
        declared["$path"]="$n"
        [ -n "${url[$n]:-}" ] || { echo "${prefix}NO-URL     section '$n' (path '$path') has no url"; found=1; }
        [ -n "${link[$path]:-}" ] || { echo "${prefix}ORPHAN     path '$path' is declared in .gitmodules but has no gitlink there"; found=1; }
    done
    for path in "${!link[@]}"; do
        [ -n "${declared[$path]:-}" ] || { echo "${prefix}UNDECLARED gitlink '$path' has no .gitmodules entry (git submodule status aborts)"; found=1; }
    done
    if [ "$found" -ne 0 ]; then bad=1
    elif [ "$have" -eq 0 ] && [ "$links" -ne 0 ]; then undet "internal: ${prefix}gitlinks without .gitmodules produced no finding"; fi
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

    # --- HEAD is what a push carries: a clean index must not hide a bad commit ----------------
    fresh; "${G[@]}" clone -q "$t/up" "$t/m/HelixQA" 2>/dev/null; "${G[@]}" -C "$t/m" add -A 2>/dev/null
    "${G[@]}" -C "$t/m" commit -qm stray; "${G[@]}" -C "$t/m" rm -q --cached HelixQA
    expect "M7 stray gitlink committed, removal only staged" 1 "HEAD: UNDECLARED gitlink 'HelixQA'" "$t/m"
    "${G[@]}" -C "$t/m" commit -qm removed
    expect "M7 control: the removal committed" 0 "PASS: 1 index gitlink(s)" "$t/m"

    fresh; "${G[@]}" -C "$t/m" rm -q --cached 'sub/real one'; "${G[@]}" -C "$t/m" commit -qm orphan
    "${G[@]}" -C "$t/m" reset -q HEAD~1 -- 'sub/real one'
    expect "M8 committed ORPHAN, gitlink only restored in the index" 1 "HEAD: ORPHAN" "$t/m"

    "${G[@]}" init -q -b main "$t/unborn"
    expect "control: unborn HEAD is judged on the index alone" 0 "no commit yet" "$t/unborn"

    # an object id that this repository does not hold: the id of content that is hashed but never stored
    fresh; echo 'never stored' | "${G[@]}" -C "$t/m" hash-object --stdin >"$t/m/.git/$("${G[@]}" -C "$t/m" symbolic-ref HEAD)"
    expect "U4 HEAD names a missing commit" 2 "COULD NOT DETERMINE" "$t/m"

    if [ "$bad" -eq 0 ]; then echo "PROVE-FAILURE: PASS (mutations M1-M8 caught, U1-U4 undetermined, controls green)"; return 0; fi
    echo "PROVE-FAILURE: FAIL"; return 1
}

if [ "$mode" = prove ]; then prove; else check; fi
