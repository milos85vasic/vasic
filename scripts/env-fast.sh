# shellcheck shell=bash
# scripts/env-fast.sh: put a NEW agent run's clones, Go caches and temp files on the fast drive (VSC-481).
#
# USAGE (opt-in; nothing sources this file by itself)
#   . "$HOME/Projects/vasic/scripts/env-fast.sh" || exit     # first line of a new agent run
#   git clone <url> "$AGENT_WT_ROOT/<name>"
#   GOCACHE="$AGENT_MUT_GOCACHE" <mutation run>              # mutation runs only; see below
#   bash scripts/env-fast.sh --check                         # 0 ready | 2 BLOCKED; prints the values
#   bash scripts/env-fast.sh --prove-failure                 # paired proof (§1.1)
#
# SETS                    under $VASIC_FAST_STORE (docs/storage-policy.md section 3)
#   AGENT_WT_ROOT         agent-wt           parent directory for new clones and work trees
#   GOCACHE, GOMODCACHE   gocache, gomodcache   the shared caches, so a new run starts warm
#   AGENT_MUT_GOCACHE     gocache-mut        mutation runs, so that cache can be cleared alone
#   BOUNDED_RUN_TMP_ROOT  bounded-tmp        TMPDIR root of admitted jobs. bounded-run replaces TMPDIR and
#                         GOTMPDIR itself, so setting those two has no effect inside an admitted job.
#
# BLOCKED (rc 2, nothing exported) when the drive is not named, when its directory is missing or lies on the
# root filesystem (an unmounted "nofail" drive would silently fill the system disk), or below 100 GiB free.
# Do not source it in a run that is already under way: its caches and temp root would change half way.
# Release candidates use their own empty GOCACHE, because a shared one can hide a cold-build fault.
_env_fast() {
    local store=${VASIC_FAST_STORE:-} conf="${XDG_CONFIG_HOME:-$HOME/.config}/vasic/storage.env" free mnt
    # shellcheck source=/dev/null
    if [ -z "$store" ] && [ -r "$conf" ]; then store=$(. "$conf" >/dev/null 2>&1; printf '%s' "${VASIC_FAST_STORE:-}"); fi
    [ -n "$store" ] || { echo "env-fast: BLOCKED: VASIC_FAST_STORE is not set and not in $conf" >&2; return 2; }
    [ -d "$store" ] || { echo "env-fast: BLOCKED: $store does not exist (drive not mounted?)" >&2; return 2; }
    read -r free mnt < <(df -Pk -- "$store" 2>/dev/null | awk 'NR==2{print int($4 / 1048576), $6}')
    case "${free:-}" in ''|*[!0-9]*) echo "env-fast: BLOCKED: cannot read the free space of $store" >&2; return 2 ;; esac
    [ "$mnt" != / ] || { echo "env-fast: BLOCKED: $store is on the root filesystem (drive not mounted?)" >&2; return 2; }
    [ "$free" -ge 100 ] || { echo "env-fast: BLOCKED: $store has $free GiB free, 100 needed" >&2; return 2; }
    mkdir -p -- "$store/agent-wt" "$store/bounded-tmp" "$store/gocache" "$store/gomodcache" "$store/gocache-mut" \
        || { echo "env-fast: BLOCKED: cannot create the directories under $store" >&2; return 2; }
    export AGENT_WT_ROOT="$store/agent-wt" BOUNDED_RUN_TMP_ROOT="$store/bounded-tmp" \
        GOCACHE="$store/gocache" GOMODCACHE="$store/gomodcache" AGENT_MUT_GOCACHE="$store/gocache-mut"
}

_env_fast_prove() (
    self=$1; pass=0; fail=0
    T=$(mktemp -d "${XDG_CACHE_HOME:-$HOME/.cache}/env-fast-prove.XXXXXX") || exit 2
    trap 'rm -rf -- "$T"' EXIT
    # a df whose answer each case chooses, so the proof does not depend on this host's drives
    mkdir "$T/bin" "$T/store"
    printf '#!/bin/sh\necho header\necho "dev 1 1 $((FREE_GIB * 1048576)) 1%% $MNT"\n' >"$T/bin/df"; chmod +x "$T/bin/df"
    # t NAME WANT FREE_GIB MOUNT STORE [SCRIPT]: source it in a clean shell; print rc and what was exported
    t() {
        got=$(env -u VASIC_FAST_STORE -u BOUNDED_RUN_TMP_ROOT -u AGENT_WT_ROOT PATH="$T/bin:$PATH" XDG_CONFIG_HOME="$T/none" FREE_GIB="$3" MNT="$4" \
            ${5:+VASIC_FAST_STORE="$5"} bash -c '. "$1" 2>/dev/null; echo "$? ${AGENT_WT_ROOT-unset} ${BOUNDED_RUN_TMP_ROOT-unset}"' _ "${6:-$self}")
        if [ "$got" = "$2" ]; then pass=$((pass + 1)); echo "  ok   $1"; else fail=$((fail + 1)); echo "  FAIL $1: got '$got', want '$2'"; fi
    }
    good="0 $T/store/agent-wt $T/store/bounded-tmp"; blocked='2 unset unset'
    t "E1 mounted drive with 100 GiB free: values exported" "$good" 100 /fast "$T/store"
    t "E2 99 GiB free: BLOCKED, nothing exported" "$blocked" 99 /fast "$T/store"
    t "E3 store on the root filesystem: BLOCKED" "$blocked" 500 / "$T/store"
    t "E4 store directory missing: BLOCKED" "$blocked" 500 /fast "$T/absent"
    t "E5 no drive named anywhere: BLOCKED" "$blocked" 500 /fast ""
    sed 's/ -ge 100 \]/ -ge 0 ]/' "$self" >"$T/m1.sh"; sed 's|\[ "$mnt" != / \]|true|' "$self" >"$T/m2.sh"
    t "M1 a mutant without the free-space floor exports at 99 GiB (E2 would FAIL)" "$good" 99 /fast "$T/store" "$T/m1.sh"
    t "M2 a mutant without the mount check exports onto the root disk (E3 would FAIL)" "$good" 500 / "$T/store" "$T/m2.sh"
    echo "env-fast --prove-failure: $pass passed, $fail failed"
    [ "$fail" -eq 0 ]
)

if [ "${BASH_SOURCE[0]}" != "$0" ]; then
    _env_fast
else
    set -u   # only when executed: a file-level set -u would change the shell that sources this file
    case "${1:-}" in
        --check) _env_fast || exit 2
                 printf '%s=%s\n' AGENT_WT_ROOT "$AGENT_WT_ROOT" GOCACHE "$GOCACHE" GOMODCACHE "$GOMODCACHE" \
                     AGENT_MUT_GOCACHE "$AGENT_MUT_GOCACHE" BOUNDED_RUN_TMP_ROOT "$BOUNDED_RUN_TMP_ROOT" ;;
        --prove-failure) _env_fast_prove "${BASH_SOURCE[0]}"; exit $? ;;
        *) echo "usage: . $0  (source it) | $0 --check | $0 --prove-failure" >&2; exit 2 ;;
    esac
fi
