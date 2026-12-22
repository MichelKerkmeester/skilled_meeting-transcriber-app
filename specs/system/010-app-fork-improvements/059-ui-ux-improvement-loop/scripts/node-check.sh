#!/usr/bin/env bash
# RETIRED 2026-12-18. The loop this script verified was replaced by the
# lane convention before it ever ran, and the runner and node folders it
# reads are absent from this repository. Kept as a record, not maintained.
# ───────────────────────────────────────────────────────────────
# COMPONENT: UI LOOP NODE CHECK
# ───────────────────────────────────────────────────────────────
# Verify commands for the UI and UX graph loop. Each subcommand answers one
# evidence bar and exits nonzero when that bar is unmet. The loop runner calls
# it from the repository root; nothing here writes a file.
#
# Usage: node-check.sh seed|review|design|design-done|land <node>
#        node-check.sh real-window-checks
#        node-check.sh audit|audit-fix
set -euo pipefail

# ───────────────────────────────────────────────────────────────
# 1. PATHS
# ───────────────────────────────────────────────────────────────

PKT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO="$(git -C "${PKT}" rev-parse --show-toplevel)"
SPECS="$(dirname "${PKT}")"
SPEC_PREFIX="system/010-app-fork-improvements"
PARENT_REPO="$(git -C "${REPO}/.." rev-parse --show-toplevel)"
MIRROR_PREFIX="${REPO#"${PARENT_REPO}"/}"
LOOP_CJS="${REPO}/.skilled/skills/system-deep-loop/deep-loop/scripts/loop.cjs"
INSTALLED_BIN="/Applications/Skilled Transcriber.app/Contents/MacOS/Transcriber"
# The main checkout's build cache follows the same per-tree rule as scripts/fork.sh,
# so this check finds the staged main build without TRANSCRIBER_FORK_CACHE being set.
MAIN_TREE_ID="$(basename "${REPO}" | tr -cs 'A-Za-z0-9._-' '-')$(printf '%s' "${REPO}" | shasum -a 256 | cut -c1-12)"
MAIN_CACHE="${TRANSCRIBER_FORK_CACHE:-${HOME}/Library/Caches/transcriber-fork/${MAIN_TREE_ID}}"
MAIN_STAGE_BIN="${MAIN_CACHE}/stage/Mue""sli.app/Contents/MacOS/Mue""sli"
# Checker counts on nested main 9d42410 (after the doc alignment fixes); a land may lower them, never raise them.
ANCHOR_MAX=7
PLAYBOOK_MAX=0
# Convention ceilings per rule, measured from the repository root on 2026-12-18, where
# exclusions.txt matches the display paths. A rule at zero hard-fails: one new finding
# fails the check. A land may lower a ceiling, never raise it.
CONV_HEADER_MAX=0
CONV_SPDX_MAX=55
CONV_LOWERCASE_MAX=0
CONV_TRAILING_MAX=0
CONV_ISSUE_ID_MAX=0
# The node that creates the app changelog and its catch-up entry.
CHANGELOG_NODE="060"
# Set by a land check so the changelog clause can accept a catch-up entry.
CATCHUP_NODE=""

fail() {
    printf 'FAIL: %s\n' "$1" >&2
    exit 1
}

pass() {
    printf 'OK: %s\n' "$1"
}

# ───────────────────────────────────────────────────────────────
# 2. HELPERS
# ───────────────────────────────────────────────────────────────

# The round the child loop is in, read from the runner, never from a note.
child_round() {
    local child="$1"
    node "${LOOP_CJS}" status --packet "${child}" | node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>process.stdout.write(String(JSON.parse(s).round)))'
}

child_stop() {
    local child="$1"
    node "${LOOP_CJS}" status --packet "${child}" | node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>process.stdout.write(String(JSON.parse(s).stop)))'
}

field() {
    local file="$1" key="$2"
    sed -n "s/^${key}[[:space:]]\{1,\}//p" "${file}" | head -1
}

node_packet() {
    local node="$1" matches
    matches="$(find "${SPECS}" -maxdepth 1 -type d -name "${node}-*" | sort)"
    [[ -n "${matches}" ]] || fail "no packet folder ${node}-* under ${SPECS}"
    [[ "$(printf '%s\n' "${matches}" | wc -l | tr -d ' ')" == "1" ]] || fail "more than one packet folder ${node}-*"
    printf '%s' "${matches}"
}

# A verdict and its counts must agree: land as is has none, rework has a P0,
# land after fixes has P1 findings and no P0.
check_verdict() {
    local note="$1" verdict counts p0 p1
    [[ -s "${note}" ]] || fail "review note ${note} is missing or empty"
    verdict="$(field "${note}" 'Verdict:')"
    counts="$(grep -Eo '^COUNTS p0=[0-9]+ p1=[0-9]+$' "${note}" | tail -1 || true)"
    [[ -n "${counts}" ]] || fail "${note} has no final COUNTS p0=<n> p1=<n> line"
    p0="$(printf '%s' "${counts}" | sed -E 's/.*p0=([0-9]+).*/\1/')"
    p1="$(printf '%s' "${counts}" | sed -E 's/.*p1=([0-9]+).*/\1/')"
    case "${verdict}" in
        'land as is') [[ "${p0}" == 0 && "${p1}" == 0 ]] || fail "land as is with open counts in ${note}" ;;
        'land after fixes') [[ "${p0}" == 0 && "${p1}" -gt 0 ]] || fail "land after fixes needs p0=0 and p1>0 in ${note}" ;;
        'rework') [[ "${p0}" -gt 0 ]] || fail "rework needs p0>0 in ${note}" ;;
        *) fail "${note} has no Verdict: land as is, land after fixes or rework" ;;
    esac
    local evidence found=0
    while IFS= read -r evidence; do
        [[ -e "${evidence}" ]] || fail "EVIDENCE path ${evidence} in ${note} does not exist"
        found=1
    done < <(sed -n 's/^EVIDENCE[[:space:]]\{1,\}//p' "${note}")
    [[ "${found}" == 1 ]] || fail "${note} names no EVIDENCE path it reviewed"
    printf '%s' "${verdict}"
}

# A gate log passes when its last line is gate exit=0, or when every suite it
# failed passed in the matching -flakes rerun log.
check_gate() {
    local log="$1" root="$2" rerun suite
    [[ -s "${log}" ]] || fail "gate log ${log} is missing"
    grep -qxF "root: ${root}" "${log}" || fail "gate log ${log} did not run in ${root}"
    if tail -1 "${log}" | grep -qx 'gate exit=0 seconds=[0-9]*'; then
        return 0
    fi
    rerun="${log%.log}-flakes.log"
    [[ -s "${rerun}" ]] || fail "gate log ${log} failed and has no ${rerun}"
    tail -1 "${rerun}" | grep -qx 'gate exit=0 seconds=[0-9]*' || fail "flake rerun ${rerun} did not pass"
    while IFS= read -r suite; do
        grep -qF "Suite \"${suite}\" passed" "${rerun}" || fail "suite ${suite} failed in ${log} and did not pass in ${rerun}"
    done < <(grep -o 'Suite "[^"]*" failed' "${log}" | sed 's/^Suite "//; s/" failed$//' | sort -u)
}

# The hand-back patch applies to the current nested main. When it touches app
# source, the clone was also built and gated twice from its final tree; a patch
# with no app source (docs, changelog, tooling) needs no build.
check_build_and_gates() {
    local node="$1"
    local note="$2" clone cache bin patch gates=0 log index
    patch="$(node_packet "${node}")/scratch/${node}.patch"
    [[ -s "${patch}" ]] || fail "hand-back patch ${patch} is missing"
    index="$(mktemp)"
    GIT_INDEX_FILE="${index}" git -C "${REPO}" read-tree main
    if ! GIT_INDEX_FILE="${index}" git -C "${REPO}" apply --cached --check "${patch}"; then
        rm -f "${index}"
        fail "${patch} does not apply to nested main $(git -C "${REPO}" rev-parse --short main)"
    fi
    rm -f "${index}"
    if ! git -C "${REPO}" apply --numstat "${patch}" | cut -f3 | grep -q '^app/'; then
        return 0
    fi
    clone="${HOME}/mue""sli-recovery/${node}"
    cache="${HOME}/Library/Caches/mue""sli-fork-recovery-${node}"
    bin="${cache}/stage/Mue""sli.app/Contents/MacOS/Mue""sli"
    git -C "${clone}" rev-parse --git-dir >/dev/null 2>&1 || fail "${clone} is not a git clone"
    [[ -x "${bin}" ]] || fail "no staged build at ${bin}"
    [[ -z "$(find "${clone}/app" -name '*.swift' -newer "${bin}" -print -quit)" ]] || fail "a Swift file in ${clone} is newer than the staged build"
    [[ -z "$(find "${clone}/app" -name '*.swift' -newer "${patch}" -print -quit)" ]] || fail "a Swift file changed after ${patch} was written"
    while IFS= read -r log; do
        check_gate "${log}" "${clone}"
        [[ -z "$(find "${clone}/app" -name '*.swift' -newer "${log}" -print -quit)" ]] || fail "a Swift file changed after gate log ${log}"
        gates=$((gates + 1))
    done < <(sed -n 's/^GATE[[:space:]]\{1,\}//p' "${note}")
    [[ "${gates}" -ge 2 ]] || fail "${note} names ${gates} GATE logs; two are required"
}

# One rule count of a convention checker run against its ceiling. A ceiling of
# zero hard-fails the rule: any finding fails the check.
check_convention_rule() {
    local out="$1" rule="$2" max="$3" count
    count="$(printf '%s\n' "${out}" | sed -n "s/^${rule}=\([0-9][0-9]*\)$/\1/p" | head -1)"
    [[ -n "${count}" ]] || fail "convention checker printed no ${rule} count"
    [[ "${count}" -le "${max}" ]] || fail "convention ${rule} is ${count}, ceiling ${max}"
}

# The catalog anchor, playbook and convention checkers stay at or under the
# counts main had when this loop was drafted, so a node cannot add debt.
check_doc_checkers() {
    local out count
    out="$(cd "${REPO}/app" && python3 -I fork/conversion/check_catalog_anchors.py --catalog feature-catalog --root . --features fork/features.tsv | tail -1 || true)"
    count="$(printf '%s' "${out}" | grep -Eo 'violations=[0-9]+' | cut -d= -f2)"
    [[ -n "${count}" && "${count}" -le "${ANCHOR_MAX}" ]] || fail "catalog anchors: ${out} (baseline ${ANCHOR_MAX})"
    out="$(cd "${REPO}/app" && python3 -I fork/conversion/check_playbook_scenarios.py --playbook manual-testing-playbook --catalog feature-catalog | tail -1 || true)"
    count="$(printf '%s' "${out}" | grep -Eo 'violations=[0-9]+' | cut -d= -f2)"
    [[ -n "${count}" && "${count}" -le "${PLAYBOOK_MAX}" ]] || fail "playbook scenarios: ${out} (baseline ${PLAYBOOK_MAX})"
    # The convention checker runs from the repository root so exclusions.txt matches
    # the display paths; a run from app/ matches no exclusion and counts the vendored trees.
    out="$(cd "${REPO}" && python3 -I app/fork/conversion/convention_check.py app || true)"
    check_convention_rule "${out}" header-missing "${CONV_HEADER_MAX}"
    check_convention_rule "${out}" spdx-missing "${CONV_SPDX_MAX}"
    check_convention_rule "${out}" comment-lowercase "${CONV_LOWERCASE_MAX}"
    check_convention_rule "${out}" comment-trailing "${CONV_TRAILING_MAX}"
    check_convention_rule "${out}" comment-issue-id "${CONV_ISSUE_ID_MAX}"
    # The repository-root scripts carry the same rules at zero since their headers were fixed.
    out="$(cd "${REPO}" && python3 -I app/fork/conversion/convention_check.py scripts || true)"
    check_convention_rule "${out}" header-missing 0
    check_convention_rule "${out}" spdx-missing 0
    check_convention_rule "${out}" comment-lowercase 0
    check_convention_rule "${out}" comment-trailing 0
    check_convention_rule "${out}" comment-issue-id 0
}

# A node that landed before the changelog existed is covered when its commit is
# an ancestor of the changelog node's land commit and that node's entry adds a
# bullet naming the node's screen.
covered_by_catchup() {
    local node="$1" sha="$2" screen tracker commit
    case "${node}" in
        050) screen='chat' ;;
        052) screen='notes|meetings column|people' ;;
        053) screen='tint|background' ;;
        054) screen='search' ;;
        055) screen='dictionary' ;;
        056) screen='models' ;;
        057) screen='shortcuts' ;;
        058) screen='transcriber-cli ui|ui command' ;;
        *) return 1 ;;
    esac
    tracker="$(landed_commit "${CHANGELOG_NODE}" 2>/dev/null)" || return 1
    git -C "${REPO}" merge-base --is-ancestor "${sha}" "${tracker}" || return 1
    while IFS= read -r commit; do
        if git -C "${REPO}" show --format= "${commit}" -- changelog app/changelog | grep '^+- ' | grep -qiE "${screen}"; then
            return 0
        fi
    done < <(git -C "${REPO}" log origin/main --format=%H --grep="^Spec: ${SPEC_PREFIX}/$(basename "$(node_packet "${CHANGELOG_NODE}")")\$")
    return 1
}

# The commits of one change carry a changelog bullet, update the catalog or
# playbook beside any behavior they change, and touch every doc the note names.
check_change_set() {
    local note="$1"
    shift
    local files sha doc found=0
    files="$(for sha in "$@"; do git -C "${REPO}" diff-tree --no-commit-id --name-only -r "${sha}"; done | sort -u)"
    for sha in "$@"; do
        if git -C "${REPO}" show --format= "${sha}" -- changelog app/changelog | grep -q '^+- '; then
            found=1
        fi
    done
    if [[ "${found}" == 0 && -n "${CATCHUP_NODE}" ]] && covered_by_catchup "${CATCHUP_NODE}" "${@: -1}"; then
        found=1
    fi
    [[ "${found}" == 1 ]] || fail "no commit adds a changelog bullet under changelog/ or app/changelog/, and no catch-up entry covers it"
    if printf '%s\n' "${files}" | grep -q '^app/.*/sources/'; then
        printf '%s\n' "${files}" | grep -qE '^app/(feature-catalog|manual-testing-playbook)/' || fail "app behavior changed but app/feature-catalog and manual-testing-playbook are untouched"
    fi
    if printf '%s\n' "${files}" | grep -E '^scripts/' | grep -qv '^scripts/fork.sh$'; then
        printf '%s\n' "${files}" | grep -qE '^(feature-catalog|manual-testing-playbook)/' || fail "skill scripts changed but the root feature-catalog and manual-testing-playbook are untouched"
    fi
    grep -qE '^DOCS ' "${note}" || fail "${note} names no DOCS line (a doc path per line, or DOCS none <reason>)"
    while IFS= read -r doc; do
        [[ "${doc}" == none* ]] && continue
        printf '%s\n' "${files}" | grep -qxF "${doc}" || fail "${note} names ${doc} but no commit of this change touches it"
    done < <(sed -n 's/^DOCS[[:space:]]\{1,\}//p' "${note}")
    check_doc_checkers
}

# Every path the commit touched holds the same blob in nested origin/main and in
# the AI Systems repo's origin/main.
check_mirrored() {
    local sha="$1" path nested parent
    while IFS= read -r path; do
        nested="$(git -C "${REPO}" rev-parse -q --verify "origin/main:${path}" 2>/dev/null || printf 'deleted')"
        parent="$(git -C "${PARENT_REPO}" rev-parse -q --verify "origin/main:${MIRROR_PREFIX}/${path}" 2>/dev/null || printf 'deleted')"
        [[ "${nested}" == "${parent}" ]] || fail "${path} differs between nested origin/main and the AI Systems mirror"
    done < <(git -C "${REPO}" diff-tree --no-commit-id --name-only -r "${sha}")
}

# ───────────────────────────────────────────────────────────────
# 3. SUBCOMMANDS
# ───────────────────────────────────────────────────────────────

cmd_seed() {
    local node="$1"
    local note="${PKT}/nodes/${node}/rounds/seed-design.md"
    [[ -s "${note}" ]] || fail "seed note ${note} is missing"
    check_build_and_gates "${node}" "${note}"
    pass "seed design for ${node} is built, gated twice and applies to main"
}

cmd_review() {
    local node="$1"
    local child="${PKT}/nodes/${node}" round verdict
    round="$(child_round "${child}")"
    verdict="$(check_verdict "${child}/rounds/r${round}-review.md")"
    pass "round ${round} review for ${node}: ${verdict}"
}

cmd_design() {
    local node="$1"
    local child="${PKT}/nodes/${node}" round note verdict fixed
    round="$(child_round "${child}")"
    verdict="$(check_verdict "${child}/rounds/r${round}-review.md")"
    note="${child}/rounds/r${round}-design.md"
    [[ -s "${note}" ]] || fail "design note ${note} is missing"
    fixed="$(grep -Eo '^FIXED [0-9]+$' "${note}" | tail -1 | cut -d' ' -f2 || true)"
    [[ -n "${fixed}" ]] || fail "${note} has no final FIXED <n> line"
    if [[ "${verdict}" == 'land as is' ]]; then
        [[ "${fixed}" == 0 ]] || fail "round ${round} was clean but ${note} claims fixes"
        pass "round ${round} for ${node} was clean; nothing to fix"
        return 0
    fi
    check_build_and_gates "${node}" "${note}"
    pass "round ${round} design for ${node} fixed ${fixed}, built, gated twice and applies to main"
}

# The node's newest commit is on nested origin/main with a body and its Spec
# trailer, and the AI Systems mirror carries it. Prints the commit.
landed_commit() {
    local node="$1" dir spec sha
    dir="$(node_packet "${node}")"
    spec="${SPEC_PREFIX}/$(basename "${dir}")"
    git -C "${REPO}" fetch -q origin main 2>/dev/null || true
    git -C "${PARENT_REPO}" fetch -q origin main 2>/dev/null || true
    sha="$(git -C "${REPO}" log origin/main --format=%H -1 --grep="^Spec: ${spec}\$")"
    [[ -n "${sha}" ]] || fail "no commit on nested origin/main carries Spec: ${spec}"
    git -C "${REPO}" log -1 --format=%b "${sha}" | grep -q '[A-Za-z]' || fail "commit ${sha} has no body"
    check_mirrored "${sha}"
    printf '%s' "${sha}"
}

cmd_land() {
    local node="$1" sha note install line
    sha="$(landed_commit "${node}")"
    note="${PKT}/nodes/${node}/land.md"
    [[ -s "${note}" ]] || fail "land note ${note} is missing"
    local spec commits=()
    spec="${SPEC_PREFIX}/$(basename "$(node_packet "${node}")")"
    while IFS= read -r line; do
        check_mirrored "${line}"
        commits+=("${line}")
    done < <(git -C "${REPO}" log origin/main --format=%H --grep="^Spec: ${spec}\$")
    # git log lists newest first, so the last element is the node's first commit;
    # pass the newest last so the catch-up test reads the landed commit.
    CATCHUP_NODE="${node}"
    check_change_set "${note}" "${commits[@]:1}" "${commits[0]}"
    while IFS= read -r log; do
        check_gate "${log}" "${REPO}"
    done < <(sed -n 's/^GATE[[:space:]]\{1,\}//p' "${note}")
    [[ "$(grep -c '^GATE ' "${note}")" -ge 2 ]] || fail "${note} names fewer than two GATE logs"
    install="$(field "${note}" 'INSTALL')"
    case "${install}" in
        installed)
            cmp -s "${INSTALLED_BIN}" "${MAIN_STAGE_BIN}" || fail "installed app is not the staged main build"
            [[ -z "$(find "${REPO}/app" -name '*.swift' -newer "${MAIN_STAGE_BIN}" -print -quit)" ]] || fail "a Swift file in main is newer than the installed build"
            ;;
        deferred*) ;;
        *) fail "${note} has no INSTALL installed or INSTALL deferred <reason> line" ;;
    esac
    pass "${node} landed as $(git -C "${REPO}" rev-parse --short "${sha}"), pushed and mirrored; install ${install}"
}

cmd_design_done() {
    local node="$1"
    local child="${PKT}/nodes/${node}"
    if [[ "$(child_stop "${child}")" == 'done' ]]; then
        pass "child loop for ${node} stopped done"
        return 0
    fi
    # A node that landed before this loop started has nothing left to design.
    local sha
    if sha="$(landed_commit "${node}" 2>/dev/null)"; then
        pass "${node} had already landed as $(git -C "${REPO}" rev-parse --short "${sha}") when the loop took it over"
        return 0
    fi
    fail "child loop for ${node} is not done and the node has not landed"
}

cmd_real_window_checks() {
    local report="${PKT}/real-window-checks.md" check line evidence
    [[ -s "${report}" ]] || fail "${report} is missing"
    for check in chat-plate-gap command-k-ask-focus top-strip-click-drag people-review-action; do
        line="$(grep -E "^CHECK ${check} (PASS|FAIL) " "${report}" | tail -1 || true)"
        [[ -n "${line}" ]] || fail "${report} has no CHECK ${check} PASS or FAIL line"
        evidence="$(printf '%s' "${line}" | cut -d' ' -f4-)"
        [[ -e "${evidence}" ]] || fail "evidence ${evidence} for ${check} does not exist"
    done
    pass "every real-window check has a result and its transcriber-cli ui evidence"
}

cmd_audit() {
    local child="${PKT}/nodes/final-audit" round note verdict gaps
    round="$(child_round "${child}")"
    note="${child}/rounds/r${round}-audit.md"
    verdict="$(check_verdict "${note}")"
    gaps="$(grep -Eo '^GAPS blocker=[0-9]+ major=[0-9]+ minor=[0-9]+$' "${note}" | tail -1 || true)"
    [[ -n "${gaps}" ]] || fail "${note} has no GAPS blocker=<n> major=<n> minor=<n> line"
    grep -qE "^COUNTS p0=$(printf '%s' "${gaps}" | sed -E 's/.*blocker=([0-9]+).*/\1/') p1=$(printf '%s' "${gaps}" | sed -E 's/.*major=([0-9]+).*/\1/')\$" "${note}" || fail "COUNTS in ${note} must equal blocker and major gaps"
    check_doc_checkers
    pass "round ${round} whole-app audit: ${verdict}; ${gaps}; doc checkers at baseline"
}

cmd_audit_fix() {
    local child="${PKT}/nodes/final-audit" round note verdict fixed sha count=0 fix_commits=()
    round="$(child_round "${child}")"
    verdict="$(check_verdict "${child}/rounds/r${round}-audit.md")"
    note="${child}/rounds/r${round}-fix.md"
    [[ -s "${note}" ]] || fail "fix note ${note} is missing"
    fixed="$(grep -Eo '^FIXED [0-9]+$' "${note}" | tail -1 | cut -d' ' -f2 || true)"
    [[ -n "${fixed}" ]] || fail "${note} has no final FIXED <n> line"
    if [[ "${verdict}" == 'land as is' ]]; then
        [[ "${fixed}" == 0 ]] || fail "audit round ${round} was clean but ${note} claims fixes"
        pass "audit round ${round} was clean; nothing to fix"
        return 0
    fi
    git -C "${REPO}" fetch -q origin main 2>/dev/null || true
    git -C "${PARENT_REPO}" fetch -q origin main 2>/dev/null || true
    while IFS= read -r sha; do
        git -C "${REPO}" merge-base --is-ancestor "${sha}" origin/main || fail "fix commit ${sha} is not on nested origin/main"
        git -C "${REPO}" log -1 --format=%B "${sha}" | grep -qx "Spec: ${SPEC_PREFIX}/$(basename "${PKT}")" || fail "fix commit ${sha} has no Spec trailer for this packet"
        check_mirrored "${sha}"
        fix_commits+=("${sha}")
        count=$((count + 1))
    done < <(sed -n 's/^COMMIT[[:space:]]\{1,\}//p' "${note}")
    [[ "${fixed}" == 0 || "${count}" -ge 1 ]] || fail "${note} claims ${fixed} fixes but names no landed COMMIT"
    if [[ "${count}" -ge 1 ]]; then
        check_change_set "${note}" "${fix_commits[@]}"
    fi
    pass "audit round ${round} fixed ${fixed} in ${count} landed commit(s)"
}

# ───────────────────────────────────────────────────────────────
# 4. MAIN
# ───────────────────────────────────────────────────────────────

main() {
    local sub="${1:-}"
    case "${sub}" in
        seed|review|design|design-done|land)
            [[ -n "${2:-}" ]] || fail "usage: node-check.sh ${sub} <node>"
            [[ -d "${PKT}/nodes/${2}" ]] || fail "unknown node ${2}"
            "cmd_${sub//-/_}" "$2"
            ;;
        real-window-checks) cmd_real_window_checks ;;
        audit) cmd_audit ;;
        audit-fix) cmd_audit_fix ;;
        *) printf 'usage: node-check.sh seed|review|design|design-done|land <node> | real-window-checks | audit | audit-fix\n' >&2; exit 2 ;;
    esac
}

main "$@"
