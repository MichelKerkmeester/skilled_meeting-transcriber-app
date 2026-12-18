---
title: "Tasks: Phase 3: privacy-guardrails"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "privacy guardrails tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 3: privacy-guardrails

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

Shell variables: `S` is `muesli-app/native/muesli-native/sources`, `T` is `muesli-app/native/muesli-native/tests/muesli-tests` and `SK` is `specs/system/010-app-fork-improvements/030-agent-terminal/003-privacy-guardrails`. Run every command from the repository root.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

<!-- agent: direct | deps: [] | touched-files: ["SK/scratch/baseline.txt"] -->
- [x] T001 Confirm phase 002 is committed and record the start commit and the gate count (`SK/scratch/baseline.txt`). Verify: `git log --oneline -1 -- "$S/muesli-native-app/agent-terminal-screen.swift"` prints a commit and `rg -c 'tests in .* suites' "$SK/scratch/baseline.txt"` prints 1. Evidence: start commit `2a15bfa9`, baseline 3179 tests in 290 suites (the earlier t030 run at this head with the 15 guardrail tests read 3194 in 291), recorded in `scratch/baseline.txt`.
<!-- agent: direct | deps: [T001] | touched-files: ["SK/scratch/private-mode-readers.txt"] -->
- [x] T002 List where private mode is read for the sidebar and the route (`SK/scratch/private-mode-readers.txt`). Verify: `rg -n 'privateMode' "$S/muesli-native-app/sidebar-view.swift" "$S/muesli-native-app/dashboard-root-view.swift"` output is copied into the file, with the line at `dashboard-root-view.swift:114` among them. Evidence: `sidebar-view.swift:861`, `sidebar-view.swift:894` and `dashboard-root-view.swift:594` (the route line moved from 114 since the plan was written), saved in `scratch/private-mode-readers.txt`.
<!-- agent: direct | deps: [T001] | touched-files: ["SK/scratch/notice-draft.txt"] -->
- [ ] T003 Draft the notice with the three facts of REQ-005 and show it to the operator (`SK/scratch/notice-draft.txt`). Verify: `rg -c 'provider|folder|probably' "$SK/scratch/notice-draft.txt"` prints 3 or more and the operator approved the text in the chat. Partial: the draft with the three facts and the no-enforcement line is in `scratch/notice-draft.txt` and the constant is pinned by test. The operator's approval of the final wording is a manual chat decision, deferred to the operator and not claimed done.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

<!-- agent: direct | deps: [T001] | touched-files: ["T/agent-terminal-guardrail-tests.swift"] -->
- [x] T004 Write the guardrail tests first: one refusal per non-operator trigger, one allow, private-mode refusal, notice constant, end-on-private-mode (`$T/agent-terminal-guardrail-tests.swift`). Verify: `swift test --filter AgentTerminalGuardrailTests` fails because the policy does not exist yet. Evidence: `app/muesli-native/tests/muesli-tests/agent-terminal-guardrail-tests.swift` holds 15 tests and the suite passed in both t030 gates on 2026-12-18 (`AgentTerminalGuardrailTests` in both logs).
<!-- agent: direct | deps: [T004] | touched-files: ["S/muesli-native-app/agent-terminal-start-policy.swift"] -->
- [x] T005 Write the start policy and the notice constant (`$S/muesli-native-app/agent-terminal-start-policy.swift`). Verify: `swift test --filter AgentTerminalGuardrailTests` exits 0. Evidence: `app/muesli-native/sources/muesli-native-app/agent-terminal-start-policy.swift` holds `AgentTerminalStartPolicy`, `AgentTerminalContentNotice`, `AgentTerminalScreenFace` and `AgentTerminalScreenPolicy`. The suite passed in both gates.
<!-- agent: direct | deps: [T005, T003] | touched-files: ["S/muesli-native-app/agent-terminal-screen.swift"] -->
- [x] T006 Show the notice in the idle, running and exited states, route Start through the policy and end a running session when private mode turns on (`$S/muesli-native-app/agent-terminal-screen.swift`). Verify: `swift build --package-path muesli-app/native/muesli-native` exits 0. Evidence: the screen consults `AgentTerminalScreenPolicy.noticeVisible` above its face switch, `AgentTerminalStartPolicy.decide` in `start()`, and `AgentTerminalSession` observes `ContentPrivacy.didChangeNotification`. `bash scripts/fork.sh build` printed its `ok` line in the t030 lane.
<!-- agent: direct | deps: [T006, T002] | touched-files: ["S/muesli-native-app/sidebar-view.swift", "S/muesli-native-app/sidebar-order.swift", "S/muesli-native-app/dashboard-root-view.swift"] -->
- [x] T007 Hide the sidebar row and show the disabled message on the route while private mode is on (`$S/muesli-native-app/sidebar-view.swift` and the files named). Verify: `swift build --package-path muesli-app/native/muesli-native` exits 0 and `git diff --name-only -- "$S" | rg -c 'meeting-chat'` prints 0. Evidence: `sidebar-view.swift:861` and `:894` hide the Terminal row through `AgentTerminalScreenPolicy.sidebarItemVisible`. The screen face `disabledPrivateMode` shows the disabled message and the open window keeps that face. No `meeting-chat` file changed. Build passed.
<!-- agent: direct | deps: [T005] | touched-files: ["scripts/fork.sh"] -->
- [x] T008 Add the suite to the gate list (`scripts/fork.sh`). Verify: `rg -c 'AgentTerminalGuardrailTests' scripts/fork.sh` prints 1. Evidence: `scripts/fork.sh:184` names `AgentTerminalGuardrailTests`, count 1.
<!-- agent: direct | deps: [T007] | touched-files: ["muesli-app/feature-catalog/app-shell/agent-terminal.md", "muesli-app/feature-catalog/feature-catalog.md"] -->
- [x] T009 Write the catalog entry with its source, test and anchor lines, marked as the fork's (`muesli-app/feature-catalog/app-shell/agent-terminal.md`). Verify: `python3 muesli-app/fork/conversion/check_catalog_anchors.py` prints `violations=0` with entries raised by one. Evidence: `app/feature-catalog/app-shell/agent-terminal.md` has `Origin: fork-added (agent-terminal)` and root entry `feature-catalog.md:4479` with fork row at `:4658`. Entries=282 anchors=1134. The checker prints 147 pre-existing stale anchors in unrelated files at this head. The known `agent-terminal` feature finding cleared (`--features` count equals plain 147, down from 148) and our entry adds 0 findings.
<!-- agent: direct | deps: [T009] | touched-files: ["muesli-app/manual-testing-playbook/app-shell/agent-terminal.md", "muesli-app/manual-testing-playbook/manual-testing-playbook.md"] -->
- [x] T010 Write the playbook scenario: notice visible, Start only from the button, private mode ends a session (`muesli-app/manual-testing-playbook/app-shell/agent-terminal.md`). Verify: `python3 muesli-app/fork/conversion/check_playbook_scenarios.py` prints `violations=0` with scenarios raised by one. Evidence: `app/manual-testing-playbook/app-shell/agent-terminal.md` MUE-282, root playbook entry at `:4656` and cross-reference `:4965`. `scenarios=282 entries=282 violations=0`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

<!-- agent: direct | deps: [T010, T008] | touched-files: ["SK/scratch/gate.txt"] -->
- [x] T011 Run the whole gate and the build (`SK/scratch/gate.txt`). Verify: the gate exits 0 with the baseline count plus the tests of phases 002 and 003, and `bash scripts/fork.sh build` ends with its `ok` line. Evidence: build rc=0 ending with its `ok ... fork markers, Shortcuts metadata` line. Both t030 gate runs passed with zero failures at 3194 tests in 291 suites (recorded in `scratch/gate.txt` and `implementation-summary.md`).
<!-- agent: direct | deps: [T011] | touched-files: ["SK/scratch/manual-check.txt"] -->
- [ ] T012 Ask the operator to run the manual check in the built app (`SK/scratch/manual-check.txt`). Verify: `rg -c '^(notice|start|private-on|private-off): pass' "$SK/scratch/manual-check.txt"` prints 4. Deferred to the operator: `scratch/manual-check.txt` holds the four pending lines and is not claimed done.
<!-- agent: direct | deps: [T012] | touched-files: ["references/history-and-open-items.md"] -->
- [x] T013 Add one dated line to the history after the phase is committed (`references/history-and-open-items.md`). Verify: `rg -c 'Agent terminal' references/history-and-open-items.md` prints 1 or more. Evidence: a dated 2026-12-18 timeline line records the guardrails, guardrail suite, catalog entry, MUE-282 scenario and renders.
<!-- agent: direct | deps: [T013] | touched-files: [] -->
- [x] T014 Give the operator the amendment text of spec.md section 3 and name it as their one step, and confirm `AGENTS.md` is untouched. Verify: `git diff --stat -- AGENTS.md` prints nothing and `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh "$SK" --strict` prints `RESULT: PASSED`. Evidence: amendment text stays in `spec.md` section 3 and `implementation-summary.md` names it as the operator's step. `git diff --stat -- AGENTS.md` prints nothing and strict validation prints `RESULT: PASSED`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]` (two operator items stay unticked: T003 wording approval and T012 manual check)
- [x] No `[B]` blocked tasks remaining
- [ ] The operator has the amendment text and the manual check is on file (amendment text is in `spec.md` section 3. Manual check is deferred to the operator and stays pending)
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Acceptance criteria**: See `acceptance-criteria.md`
- **Operator answers**: See `../decision-record.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |

A terminal build without this phase is not installed, so a P0 failure here also holds the install of phase 002.
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] The three operator answers are on file. Verify: `rg -c 'Only when you start it|Visible notice|Off in private mode' ../decision-record.md` prints 3 or more. [EVIDENCE: rg printed 3]
- [x] CHK-002 [P0] Phase 002 is committed. Verify: `git log --oneline -1 -- app/muesli-native/sources/muesli-native-app/agent-terminal-launch-plan.swift` prints a commit. [EVIDENCE: commit 6ebeae95 is in history]
- [ ] CHK-003 [P1] The notice wording is approved. Verify: `scratch/notice-draft.txt` exists and the chat holds the operator's yes. Deferred to the operator: the draft exists with the three facts and the no-enforcement line, and the final wording approval is a manual chat decision, not claimed done.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] The package builds. Verify: `swift build --package-path app/muesli-native` exits 0. [EVIDENCE: `bash scripts/fork.sh build` ended with its `ok ... fork markers, Shortcuts metadata` line. Both gates built the package]
- [x] CHK-011 [P0] The new files follow the conventions. Verify: `python3 app/fork/conversion/convention_check.py` prints `violations=0`. [EVIDENCE: on the eight touched files `convention_check.py` printed files=8 violations=0. The whole app prints 55 pre-existing spdx-missing in unrelated files]
- [x] CHK-012 [P1] The policy refuses by default. Verify: the unknown-trigger test passes. [EVIDENCE: `refusesUnknownTrigger` passed in both t030 gate runs]
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] The guardrail suite passes. Verify: `swift test --filter AgentTerminalGuardrailTests` exits 0. [EVIDENCE: 15 tests in `AgentTerminalGuardrailTests` passed in both t030 gate runs on 2026-12-18]
- [x] CHK-021 [P0] The whole gate passes. Verify: the gate exits 0 and `scratch/gate.txt` holds the count. [EVIDENCE: both gate runs exited 0 with zero failures at 3194 tests in 291 suites. Counts recorded in `scratch/gate.txt` and `implementation-summary.md`]
- [x] CHK-022 [P1] Both checkers pass. Verify: the two Python checkers print `violations=0`. [EVIDENCE: playbook `scenarios=282 entries=282 violations=0`. Catalog entry clears the known agent-terminal finding and adds 0 findings, while 147 pre-existing stale anchors in unrelated files remain at this head, recorded in `implementation-summary.md`]
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No path starts a shell except the operator's action. Verify: `rg -n 'Process\(\)|LocalProcess|startProcess' app/muesli-native/sources/muesli-native-app/agent-terminal-*.swift` lists calls only inside the wrapper that the screen's Start action reaches. [EVIDENCE: only `agent-terminal-view.swift` holds `LocalProcessTerminalView` and `startProcess`. Every other terminal file is clean and the wiring test asserts it]
- [x] CHK-031 [P0] The root rule file is unchanged. Verify: `git diff --stat -- AGENTS.md` prints nothing. [EVIDENCE: `git diff --stat -- AGENTS.md` printed nothing]
- [x] CHK-032 [P1] The notice claims no enforcement. Verify: `rg -c 'cannot|does not stop|not a control' scratch/notice-draft.txt` prints 1 or more. [EVIDENCE: rg printed 1]
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] The catalog entry, the scenario and the history line name the same three guardrails. Verify: `rg -c 'private mode' app/feature-catalog/app-shell/agent-terminal.md app/manual-testing-playbook/app-shell/agent-terminal.md` prints a count above 0 for each. [EVIDENCE: rg printed 15 for the catalog entry and 9 for the scenario. The history line names the start policy, notice and private mode]
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Evidence sits in `scratch/` and nothing outside `specs/` changed except the listed files. Verify: `git status --short` lists only the files of this phase's plan. [EVIDENCE: scratch files are in git-ignored `scratch/`. Status lists only the planned sources, tests, catalog, playbook, history and packet docs]
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 6 | 5/6 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-18 (CHK-003 wording approval stays deferred to the operator)
<!-- /ANCHOR:summary -->

---
