#!/usr/bin/env bash
# ───────────────────────────────────────────────────────────────
# COMPONENT: UI LOOP GATE RUNNER
# ───────────────────────────────────────────────────────────────
# Runs the fork's filtered test gate for one checkout and writes a log that
# node-check.sh can read: a "root:" header, the full test output and a last
# line "gate exit=<n> seconds=<n>".
#
# Usage: gate.sh <checkout root> <log path> [<package cache dir>]
#        gate.sh --rerun <checkout root> <failed log> <rerun log> [<package cache dir>]
# The cache dir defaults to TRANSCRIBER_FORK_CACHE or the checkout's own cache under
# ~/Library/Caches/transcriber-fork/<tree>, matching scripts/fork.sh.
# The --rerun form reruns each suite the failed log names on its own, into the
# "-flakes" log node-check.sh pairs with it.

set -uo pipefail

rerun=0
if [[ "${1:-}" == "--rerun" ]]; then
    rerun=1
    shift
fi
root="$1"
# Canonical path, so the default cache key matches scripts/fork.sh's SKILL_ROOT.
root="$(cd "${root}" 2>/dev/null && pwd || printf '%s' "${root}")"
default_cache() {
    local tree="$1" name
    name="$(basename "${tree}" | tr -cs 'A-Za-z0-9._-' '-')$(printf '%s' "${tree}" | shasum -a 256 | cut -c1-12)"
    printf '%s' "${HOME}/Library/Caches/transcriber-fork/${name}"
}
if [[ "${rerun}" == 1 ]]; then
    failed="$2"
    log="$3"
    cache="${4:-${TRANSCRIBER_FORK_CACHE:-$(default_cache "${root}")}}"
else
    log="$2"
    cache="${3:-${TRANSCRIBER_FORK_CACHE:-$(default_cache "${root}")}}"
fi

if [[ "${rerun}" == 1 ]]; then
    # The log names suites by display name; the test filter matches type names,
    # so map each display name to the type its @Suite attribute decorates.
    tests="${root}/app/native/tests"
    filter=""
    while IFS= read -r suite; do
        type="$(grep -rh -A3 "@Suite(\"${suite}\"" "${tests}" | grep -oE '(struct|class|enum|actor) [A-Za-z0-9_]+' | head -1 | awk '{print $2}')"
        filter="${filter}${filter:+|}${type:-${suite}}"
    done < <(grep -o 'Suite "[^"]*" failed' "${failed}" | sed 's/^Suite "//; s/" failed$//' | sort -u)
else
    filter="$(awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/ /,"");printf "%s|",$0}' "${root}/scripts/fork.sh")"
    filter="${filter%|}"
fi
[[ -n "${filter}" ]] || { echo "no test filter found" >&2; exit 2; }

# Gates run one at a time on this machine: the timing suites (planning budget,
# streaming VAD, speaker playback) fail when two test runs share the cores.
# Waiters queue by ticket, landing gates of the main checkout first and then in
# arrival order, and only the first ticket tries the lock. A lock or ticket
# left by a dead runner is cleared.
lock="${HOME}/mue""sli-recovery/.gate-lock"
queue="${HOME}/mue""sli-recovery/.gate-queue"
mkdir -p "${queue}"
case "${root}" in
    */mue''sli-recovery/*) prio=1 ;;
    *) prio=0 ;;
esac
ticket="${prio}-$(date +%s)-$$"
: > "${queue}/${ticket}"
trap 'rm -f "${queue}/${ticket}"' EXIT
while :; do
    first=""
    while IFS= read -r t; do
        if kill -0 "${t##*-}" 2>/dev/null; then
            first="${t}"
            break
        fi
        rm -f "${queue}/${t}"
    done < <(ls "${queue}" | sort)
    if [[ "${first}" == "${ticket}" ]] && mkdir "${lock}" 2>/dev/null; then
        break
    fi
    holder="$(cat "${lock}/pid" 2>/dev/null || true)"
    if [[ -n "${holder}" ]] && ! kill -0 "${holder}" 2>/dev/null; then
        rm -rf "${lock}"
        continue
    fi
    sleep 5
done
echo $$ > "${lock}/pid"
rm -f "${queue}/${ticket}"

# A landing gate of the main checkout gets a quiet machine: clone compiles
# (compiler processes whose arguments name a transcriber-fork-recovery cache) pause
# while it runs and resume when it ends, so the window tests' fixed settles
# hold. Test and render processes never pause, because some carry time limits.
# A compile that a dead landing gate left paused resumes here first.
clone_compiles() {
    ps -axo pid=,stat=,comm=,args= | awk -v want="$1" '$3 ~ /(swift-frontend|swift-driver|swift-build|swiftc|clang|ld)$/ && /mue''sli-fork-recovery/ && (want == "any" || $2 ~ /^T/) {print $1}'
}
stale="$(clone_compiles stopped | tr '\n' ' ')"
[[ -n "${stale// /}" ]] && kill -CONT ${stale} 2>/dev/null
paused=""
if [[ "${prio}" == 0 ]]; then
    paused="$(clone_compiles any | tr '\n' ' ')"
    [[ -n "${paused// /}" ]] && kill -STOP ${paused} 2>/dev/null
fi
trap '[[ -n "${paused// /}" ]] && kill -CONT ${paused} 2>/dev/null; rm -rf "${lock}"' EXIT

# The full run takes one filter. A rerun runs each failed suite alone and
# serially: the planning budget tests starve when another test in the same
# process holds the main actor, so a parallel rerun repeats that interference
# instead of retesting them.
run_tests() {
    local pkg="${cache}/src/transcriber-native" scratch="${cache}/spm/test" type worst=0
    local -a types
    if [[ "${rerun}" == 0 ]]; then
        swift test --package-path "${pkg}" --scratch-path "${scratch}" --filter "${filter}" 2>&1
        return
    fi
    IFS='|' read -r -a types <<< "${filter}"
    for type in "${types[@]}"; do
        swift test --package-path "${pkg}" --scratch-path "${scratch}" --filter "${type}" --no-parallel 2>&1 || worst=$?
    done
    return "${worst}"
}

mkdir -p "$(dirname "${log}")"
start="$(date +%s)"
preview_status=0
preview_seconds=0
if [[ "${rerun}" == 0 ]]; then
    preview_start="$(date +%s)"
    mkdir -p "${cache}"
    TRANSCRIBER_FORK_CACHE="${cache}" bash "${root}/scripts/fork.sh" previews > "${log}.previews.log" 2>&1
    preview_status=$?
    preview_seconds=$(( $(date +%s) - preview_start ))
fi
{
    printf 'root: %s\n' "${root}"
    printf 'head: %s\n' "$(git -C "${root}" rev-parse --short HEAD)"
    if [[ "${rerun}" == 0 ]]; then
        printf 'previews exit=%s seconds=%s\n' "${preview_status}" "${preview_seconds}"
    fi
    run_tests
} > "${log}"
tests_status=$?
status="${tests_status}"
if [[ "${preview_status}" -ne 0 ]]; then
    status="${preview_status}"
fi
printf 'gate exit=%s seconds=%s\n' "${status}" "$(( $(date +%s) - start ))" >> "${log}"
tail -2 "${log}"
exit "${status}"
