---
title: "Tasks: Phase 2: terminal-screen"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "terminal screen tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 2: terminal-screen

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

Shell variables: `S` is `muesli-app/native/muesli-native/sources`, `T` is `muesli-app/native/muesli-native/tests/muesli-tests` and `SK` is `specs/system/010-app-fork-improvements/030-agent-terminal/002-terminal-screen`. Run every command from the repository root. `gate` is the whole-filter-list test run the parent packet uses.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

<!-- agent: direct | deps: [] | touched-files: ["SK/scratch/dependency.txt"] -->
- [x] T001 Confirm the terminal library: its license, its latest release tag and that it installs through SwiftPM, and write the pin (`SK/scratch/dependency.txt`). Verify: `rg -c '^(license|pin|swiftpm): ' "$SK/scratch/dependency.txt"` prints 3 and the license line reads MIT or another permissive license. Result: SwiftTerm, MIT, pin v1.99.5 (v1.99.6 is one day old), SwiftPM with tools 6.2 on local Swift 6.3.3, macOS 11 minimum.
<!-- agent: direct | deps: [] | touched-files: ["SK/scratch/baseline.txt"] -->
- [x] T002 Record the baseline: start commit and the gate's test and suite count (`SK/scratch/baseline.txt`). Verify: `rg -c 'tests in .* suites' "$SK/scratch/baseline.txt"` prints 1. Result: 02883c7, 1406 tests in 111 suites passed, 0 of 1547 baseline names missing.
<!-- agent: direct | deps: [] | touched-files: ["SK/scratch/tab-consumers.txt"] -->
- [x] T003 List every file and line that switches over `DashboardTab` (`SK/scratch/tab-consumers.txt`). Verify: `rg -n 'DashboardTab' "$S" --glob '*.swift' -l | wc -l` prints the same number as the file's file count, which was 9 at `ff66b23`. Result: 8 files and 27 lines at ff66b23 from `git grep` on the commit; the 9 in this task was a miscount, and the working tree also reads 8.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

<!-- agent: direct | deps: [T002] | touched-files: ["T/agent-terminal-launch-plan-tests.swift"] -->
- [x] T004 Write the launch plan tests first: login shell arguments, working directory, `PATH` first entry, missing folder error naming the folder, spaces and non-ASCII path, and no fixture transcript string in any value (`$T/agent-terminal-launch-plan-tests.swift`). Verify: `swift test --filter AgentTerminalLaunchPlanTests` fails because the type does not exist yet. Result: red first, `AgentTerminalLaunchPlanTests` did not build (22 errors `cannot find AgentTerminalLaunchPlan`, 8 and 6 for the two config keys), then 8 tests pass. Each of the 8 tests failed on a one-line mutant that was then reverted, in `scratch/runs.txt`.
<!-- agent: direct | deps: [T004] | touched-files: ["S/muesli-native-app/agent-terminal-launch-plan.swift"] -->
- [x] T005 Write the launch plan (`$S/muesli-native-app/agent-terminal-launch-plan.swift`). Verify: `swift test --filter AgentTerminalLaunchPlanTests` exits 0. Result: `swift test --filter AgentTerminalLaunchPlanTests` exits 0, 8 tests in 1 suite, 0.014 s. Also added the config keys `agent_terminal_folder` and `agent_terminal_skill_folder` to `models.swift`.
<!-- agent: direct | deps: [T002] | touched-files: ["T/agent-terminal-folder-preparer-tests.swift", "S/muesli-native-app/agent-terminal-folder-preparer.swift"] -->
- [x] T006 Write the preparer tests, then the preparer: first run, second run changes nothing, an existing `AGENTS.md` is kept, links point at the skill root (`$T/agent-terminal-folder-preparer-tests.swift`, `$S/muesli-native-app/agent-terminal-folder-preparer.swift`). Verify: `swift test --filter AgentTerminalFolderPreparerTests` exits 0. Result: red first (12 errors `cannot find AgentTerminalFolderPreparer`), then `swift test --filter AgentTerminalFolderPreparerTests` exits 0, 5 tests. Eight mutants over three runs, each caught. The skill root comes from a second config key, because an installed app has no repository to find it from.
<!-- agent: direct | deps: [T001] | touched-files: ["muesli-app/native/muesli-native/Package.swift", "muesli-app/NOTICE"] -->
- [x] T007 Add the pinned dependency, its product on the app target and its license notice (`muesli-app/native/muesli-native/Package.swift`, `muesli-app/NOTICE`). Verify: `rg -n 'exact:' muesli-app/native/muesli-native/Package.swift` lists the new line and `rg -c '<library name>' muesli-app/NOTICE` prints 1 or more. Result: `exact: "1.99.6"` on line 43 of `Package.swift` (the operator moved the pin from v1.99.5 to v1.99.6, commit 2ac12e98), product `SwiftTerm` on the app target, `rg -c SwiftTerm muesli-app/NOTICE` prints 1. `Package.resolved` gained SwiftTerm and two transitive packages, swift-png and h, in `scratch/dependency.txt`.
<!-- agent: direct | deps: [T005, T007] | touched-files: ["S/muesli-native-app/agent-terminal-view.swift", "S/muesli-native-app/agent-terminal-screen.swift"] -->
- [x] T008 Write the view wrapper and the screen with the idle, running and exited states, and no process before Start (`$S/muesli-native-app/agent-terminal-view.swift`, `$S/muesli-native-app/agent-terminal-screen.swift`). Verify: `swift build --package-path muesli-app/native/muesli-native` exits 0. Result: `swift build` exits 0 in 66 s. The session owns the terminal view so a tab switch keeps the shell, and `start` is reached only from the Start and Restart buttons.
<!-- agent: direct | deps: [T003, T008] | touched-files: ["S/muesli-native-app/app-state.swift", "S/muesli-native-app/dashboard-root-view.swift", "S/muesli-native-app/sidebar-view.swift", "S/muesli-native-app/sidebar-order.swift", "S/muesli-native-app/muesli-settings-definitions.swift"] -->
- [x] T009 SUPERSEDED 2026-12-09 by T017 and T018: the operator saw the installed build and rejected a separate page ("nah it needs to be part of chat page not seperate page"), so the tab case, its route, its sidebar row and the changes that the tab forced on three older tests are removed again. The original text and result follow as history. Add the tab case, its route, its sidebar row, every switch case from `tab-consumers.txt` and the folder setting (`$S/muesli-native-app/app-state.swift` and the files named). Verify: `swift build --package-path muesli-app/native/muesli-native` exits 0 and `git diff --name-only -- "$S" | rg -c 'meeting-chat'` prints 0. Result: red first (the sidebar test did not build), then the suite passes with 6 tests. `swift build` exits 0 and `git diff --name-only -- "$S" | rg -c meeting-chat` prints nothing. The sidebar row needed no edit to `sidebar-view.swift`, which draws every tab of `SidebarOrder.defaults`. The folder setting is two config keys with a Choose button on the screen, not an entry in `muesli-settings-definitions.swift`, whose settings are choice lists that voice control discovers. Two older tests in `window-appearance-tests.swift` and one in `people-sidebar-order-tests.swift` now expect the new tab after Chat.
<!-- agent: direct | deps: [T009] | touched-files: ["scripts/fork.sh", "muesli-app/fork/features.tsv", "muesli-app/fork/markers.json", "muesli-app/fork/conversion/fork-delta.txt"] -->
- [x] T010 Add the two suites to the gate list, one `features.tsv` row with `-` as its number, one marker of 16 bytes or more and the delta lines (`scripts/fork.sh`, `muesli-app/fork/features.tsv`, `muesli-app/fork/markers.json`, `muesli-app/fork/conversion/fork-delta.txt`). Verify: `python3 -I -c "import json; json.load(open('muesli-app/fork/markers.json')); print('ok')"` prints `ok` and `rg -c 'AgentTerminal' scripts/fork.sh` prints 2. Result: both suites in the gate list (`rg -c AgentTerminal scripts/fork.sh` prints 2), `features.tsv` row `agent-terminal`, a 73 byte marker found in the staged binary, six `only-new` lines in `fork-delta.txt` and a fork README row. `markers.json` parses (`ok`). 22 feature catalog anchors moved with the added lines and were fixed, and `check_catalog_anchors.py` ends `violations=0` again.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-2b -->
## Phase 2b: Amendment 2026-12-09, terminal mode inside the Chat page

The operator chose a Chat / Terminal switch on the Chat page over a separate tab. These tasks follow the amended `spec.md`. Tests come first, and the docs were amended before any code.

<!-- agent: direct | deps: [T009] | touched-files: ["SK/spec.md", "SK/plan.md", "SK/tasks.md", "SK/acceptance-criteria.md", "SK/scratch/manual-check.txt", "030-agent-terminal/spec.md"] -->
- [x] T015 Amend the packet docs before any code: spec scope and requirements, plan, tasks, acceptance criteria, the manual-check template with its new `mode:` line, and a dated note in the parent spec where it names the tab. Verify: `rg -c 'Amendment 2026-12-09|Amended 2026-12-09' "$SK/spec.md" "$SK/plan.md"` prints a count above 0 for each and `rg -c '^mode: ' "$SK/scratch/manual-check.txt"` prints 1. Result: done before the first code edit. The decision-record files were not touched, because the orchestrator saves the operator's answers.
<!-- agent: direct | deps: [T015] | touched-files: ["T/chat-page-mode-tests.swift"] -->
- [x] T016 Write the page mode tests first: Chat is the default, the two modes and labels in order, the mode survives a change of `selectedTab` and back, `showMeetingChat` sets Chat from Terminal, and `showMeetingChatIndex` keeps Terminal (`$T/chat-page-mode-tests.swift`). Verify: `swift test --filter ChatPageModeTests` fails because `ChatPageMode` does not exist yet. Result: red first, the suite did not build (35 errors: `AppState` has no member `chatPageMode`, `ChatPageMode` not in scope), in `scratch/runs.txt`.
<!-- agent: direct | deps: [T016] | touched-files: ["S/muesli-native-app/chat-terminal-page.swift", "S/muesli-native-app/app-state.swift", "S/muesli-native-app/muesli-controller.swift", "S/muesli-native-app/dashboard-root-view.swift"] -->
- [x] T017 Write `ChatPageMode`, the Chat page view with the switch, the `AppState.chatPageMode` property, the two controller entry changes and the Chat route (`$S/muesli-native-app/chat-terminal-page.swift` and the files named). Verify: `swift test --filter ChatPageModeTests` exits 0, a one-line mutant of each behavior fails a test, and `git diff --name-only 02883c7 -- '*meeting-chat*'` prints nothing. Result: `swift test --filter ChatPageModeTests` passed, 3 tests in 0.070 s. Five one-line mutants over three runs each failed a test (label, Chat set on intent entry, reset on page change, default mode, mode restore on the index entry), each reverted with cmp identical. The page is a wrapper above `MeetingChatView`, so no `meeting-chat` file changed and `git diff --name-only 02883c7 -- '*meeting-chat*'` prints nothing. The controller change is two spots: `showMeetingChat` sets Chat and `showMeetingChatIndex` keeps the mode.
<!-- agent: direct | deps: [T017] | touched-files: ["S/muesli-native-app/app-state.swift", "S/muesli-native-app/sidebar-order.swift", "T/people-sidebar-order-tests.swift", "T/window-appearance-tests.swift"] -->
- [x] T018 Remove the tab: the `agentTerminal` case, its sidebar row, label and icon, its route, the sidebar test that asserted it, and restore the three older tests (two in `window-appearance-tests.swift`, one in `people-sidebar-order-tests.swift`) to their start-commit form. Verify: `rg -c 'agentTerminal' "$S" "$T"` finds only config keys, and `git diff --stat 02883c7 -- "$S/muesli-native-app/sidebar-order.swift" "$T/people-sidebar-order-tests.swift" "$T/window-appearance-tests.swift"` prints nothing. Result: the enum case is gone, `sidebar-order.swift` and the three older tests are byte-identical to 02883c7 (`git diff --stat` on the four files prints nothing) and `rg agentTerminal` over the Swift sources finds only the two config keys. The three tests pass in the whole gate.
<!-- agent: direct | deps: [T017] | touched-files: [] -->
- [x] T019 Decide the docked chat and record why: it stays chat only, because it is a strip under three pages and the terminal view is one AppKit view that fits one host. Verify: `dashboard-root-view.swift` still passes `docked: true` to `MeetingChatView` and names no terminal there. The reason is in `spec.md` section 10 and `plan.md` section 3. Result: `rg -c 'docked: true' dashboard-root-view.swift` prints 1 at line 113, and no terminal type is named in the docked block.
<!-- agent: direct | deps: [T017, T018] | touched-files: ["scripts/fork.sh", "muesli-app/fork/features.tsv", "muesli-app/fork/markers.json", "muesli-app/fork/conversion/fork-delta.txt", "muesli-app/fork/README.md", "references/history-and-open-items.md"] -->
- [x] T020 Update the fork bookkeeping for the third suite and the mode: gate list, delta lines, the fork README row, the history timeline row, the catalog entries that named the tab, and any catalog anchor the edits moved. Verify: `rg -c ChatPageModeTests scripts/fork.sh` prints 1, `check_catalog_anchors.py` and `check_playbook_scenarios.py` print `violations=0`. Result: `rg -c ChatPageModeTests scripts/fork.sh` prints 1. Two `only-new` delta lines, the README row and the history row (1,422 tests in 114 suites) are rewritten for the mode, and no catalog entry named the tab. 43 catalog anchors moved by the added lines and were fixed with the checker's own symbol match: `check_catalog_anchors.py` prints `entries=241 anchors=603 violations=0` and `check_playbook_scenarios.py` prints `violations=0`.
<!-- agent: direct | deps: [T020] | touched-files: ["SK/scratch/gate.txt", "SK/scratch/phase2.patch", "SK/scratch/phase2.files", "SK/scratch/phase2.msg"] -->
- [x] T021 Run the whole gate, the build and the checks again, then regenerate the checkpoint patch for the whole phase and rebuild it in a scratch clone. Verify: the gate exits 0 with 0 of 1547 baseline names missing, `bash scripts/fork.sh build` prints its `ok` line, `convention_check.py` prints `violations=0`, and the clone has 0 differing files. Result: gate `Test run with 1422 tests in 114 suites passed after 29.384 seconds`, exit 0, `names.sh` baseline names 1547 missing 0 new 151. `bash scripts/fork.sh build` ends `ok ... fork markers, Shortcuts metadata`. `convention_check.py` prints `violations=0`, `bash -n` and shellcheck exit 0. `phase2.patch` holds 60 files (8 new, 52 modified), and the clone at 02883c7 has 0 of 60 files differing and the same set of modified files. Details in `scratch/gate.txt`.
<!-- /ANCHOR:phase-2b -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

<!-- agent: direct | deps: [T010] | touched-files: ["SK/scratch/gate.txt"] -->
- [x] T011 Re-run by T021 after the 2026-12-09 amendment (the figures below are the first build). Run the whole gate and the build (`SK/scratch/gate.txt`). Verify: the gate exits 0 with the baseline count plus the new tests, and `bash scripts/fork.sh build` ends with its `ok` line. Result: the gate passes with 1420 tests in 113 suites (1406 plus 14) and names.sh reports 0 of 1547 missing. `bash scripts/fork.sh build` ends `ok ... fork markers, Shortcuts metadata`, after one fix: xcodebuild stopped at SwiftTerm's build plugin, so `cmd_build` sets `MUESLI_TRUST_PACKAGE_PLUGINS=1`. Details in `scratch/gate.txt`.
<!-- agent: direct | deps: [T011] | touched-files: [] -->
- [x] T012 Re-run by T021 after the 2026-12-09 amendment. Run the convention check over the new files (`muesli-app/fork/conversion/convention_check.py`). Verify: it prints `violations=0`. Result: `python3 -I muesli-app/fork/conversion/convention_check.py muesli-app` prints `violations=0`.
<!-- agent: direct | deps: [T021] | touched-files: ["SK/scratch/manual-check.txt"] -->
- [ ] T013 Ask the operator to run the manual check in the built app: prompt, `ls`, resize, copy and paste, `claude` starts, switching Chat and Terminal keeps the shell, quitting the app ends the child (`SK/scratch/manual-check.txt`). Verify: `rg -c '^(prompt|ls|resize|paste|agent|mode|quit): pass' "$SK/scratch/manual-check.txt"` prints 7. Deferred to the operator: the template with its seven lines holds no result yet and is not claimed done.
<!-- agent: direct | deps: [T013] | touched-files: [] -->
- [x] T014 Validate the packet and report. Verify: `bash /Users/michelkerkmeester/MEGA/Development/Skilled/.skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh "$SK" --strict` prints `RESULT: PASSED`. Evidence: strict validation prints `RESULT: PASSED` in the t030 lane on 2026-12-18.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]` (T013 manual check stays unticked as an operator item)
- [x] No `[B]` blocked tasks remaining
- [ ] The gate and the build pass and the operator's manual check is on file (gate and build pass. The manual check is deferred to the operator)
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Acceptance criteria**: See `acceptance-criteria.md`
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

A failing gate blocks every later task. Nothing installs in this phase.
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] The three phase 001 result lines are on file. Verify: `wc -l < specs/system/010-app-fork-improvements/030-agent-terminal/001-skill-loading-proof/scratch/result.txt` prints 3. Met: `wc -l` of the result file prints 3, all `listed`.
- [x] CHK-002 [P0] The library license is permissive and recorded. Verify: `rg -n '^license: ' "$SK/scratch/dependency.txt"` prints one line. Met: `rg -n '^license: '` prints one line, MIT.
- [x] CHK-003 [P1] The baseline is recorded. Verify: `rg -c 'tests in' "$SK/scratch/baseline.txt"` prints 1.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] The package builds. Verify: `swift build --package-path muesli-app/native/muesli-native` exits 0. Met: `swift build` exit 0 (66 s), and the gate build and `fork.sh build` compile the package.
- [x] CHK-011 [P0] The new files follow the conventions. Verify: `convention_check.py` prints `violations=0`. Met: `convention_check.py` prints `violations=0`.
- [x] CHK-012 [P1] No absolute home path in the new files. Verify: `rg -n '/Users/' "$S"/muesli-native-app/agent-terminal-*.swift` prints nothing. Met: `rg -n '/Users/'` over the four new source files prints nothing.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Both new suites pass. Verify: `swift test --filter AgentTerminalLaunchPlanTests` and `--filter AgentTerminalFolderPreparerTests` exit 0. Met: 8 tests in `AgentTerminalLaunchPlanTests`, 5 in `AgentTerminalFolderPreparerTests` and, after the 2026-12-09 amendment, 3 in `ChatPageModeTests`, all exit 0.
- [x] CHK-021 [P0] The whole gate passes with the new count. Verify: the gate exits 0 and `scratch/gate.txt` holds the count. Met: after the 2026-12-09 amendment the gate exits 0 with 1422 tests in 114 suites, in `scratch/gate.txt`. (The first build had 1420 in 113.)
- [ ] CHK-022 [P1] The manual check passed. Verify: `rg -c ': pass' "$SK/scratch/manual-check.txt"` prints 7 (six lines at the first build, the `mode:` line added by the 2026-12-09 amendment).
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] The plan holds no meeting text. Verify: the launch plan suite's fixture-string test passes. Met: `noMeetingText` passes and fails when the plan adds `userName` to the environment.
- [ ] CHK-031 [P0] No shell starts before the click. Verify: the screen's idle state has no process, and the manual check records it. Open: in code `AgentTerminalSession.start` is called only by the Start and Restart buttons, the session holds no terminal view until then and the mode switch is a plain value that holds no session, but the manual check (`mode:` line) has not run.
- [x] CHK-032 [P1] The dependency is pinned by version, not by branch. Verify: `rg -n 'branch:' muesli-app/native/muesli-native/Package.swift` prints no line for the new package. Met: `rg -n 'branch:' Package.swift` prints nothing, and the new package uses `exact:`.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] The fork README table of fork features names the new row. Verify: `rg -c 'agent-terminal' muesli-app/fork/README.md muesli-app/fork/features.tsv` prints a count above 0 for each. Met: `rg -c agent-terminal` prints 1 for `muesli-app/fork/README.md` and 1 for `features.tsv`.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] New app files sit in `muesli-native-app/` and new tests in `muesli-tests/`, with kebab-case names. Verify: `git status --short | rg 'agent-terminal' | rg -c '[A-Z]'` prints 0. Met: `git status --short | rg agent-terminal | rg -c '[A-Z]'` prints nothing, all six files are kebab-case in the two folders. After the 2026-12-09 amendment `chat-terminal-page.swift` and `chat-page-mode-tests.swift` join them, also kebab-case.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 7/8 |
| P1 Items | 6 | 5/6 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-18 in the t030 lane. The manual check (CHK-022, CHK-031) stays deferred to the operator and is not claimed done
<!-- /ANCHOR:summary -->

---
