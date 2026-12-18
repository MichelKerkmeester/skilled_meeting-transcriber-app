---
title: "Acceptance Criteria: Phase 2: terminal-screen"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "terminal screen acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/030-agent-terminal/002-terminal-screen"
    last_updated_at: "2026-12-09T08:00:00Z"
    last_updated_by: "speckit-plan"
    recent_action: "Wrote the acceptance criteria for the screen"
    next_safe_action: "Run phase 001, then T001 to T014 of tasks.md"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-002-terminal-screen"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 2: terminal-screen

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.
> A deferred row names the operator step it waits on. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/030-agent-terminal/002-terminal-screen
**Level:** 2
**Status:** Closed on 2026-12-18 in the t030 lane: automated rows Met, manual check deferred to the operator
**Date:** 2026-12-18
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Amended 2026-12-09 (was: the enum has a new case). Given the change is committed, When the tab enum, the sidebar order and the chat files are compared with the start commit, Then the enum and the sidebar order are byte-identical, nothing names an `agentTerminal` tab and no chat file changed | `git diff --stat <start> -- muesli-app/native/muesli-native/sources/muesli-native-app/sidebar-order.swift` prints nothing, `rg -c 'agentTerminal' muesli-app/native/muesli-native/sources/muesli-native-app/app-state.swift` prints nothing (the config keys sit in `models.swift`) and `git diff --name-only <start>..HEAD -- '*meeting-chat*'` prints nothing Evidence 2026-12-09: `git diff --stat 02883c7` on `sidebar-order.swift`, `people-sidebar-order-tests.swift` and `window-appearance-tests.swift` prints nothing, `rg agentTerminal` over the Swift sources finds only the config keys `agentTerminalFolder` and `agentTerminalSkillFolder`, and `git diff --name-only 02883c7 -- '*meeting-chat*'` prints nothing, with no untracked chat file. The change is in the working tree and not committed yet, so the start-to-HEAD form of the check runs after the commit. | Met | - |
| AC-002 | REQ-002 | Given a folder that exists and one that does not, When the launch plan is built for each, Then the first is a login shell in that folder with the app folder first on `PATH` and the second throws an error naming it | `swift test --filter AgentTerminalLaunchPlanTests` exits 0 Evidence 2026-12-09: `AgentTerminalLaunchPlanTests`, 8 tests, exit 0, and each test failed on a one-line mutant. | Met | - |
| AC-003 | REQ-003 | Given a config that holds a transcript fixture string, When the launch plan is built, Then no argument and no environment value holds it | the fixture-string test of `AgentTerminalLaunchPlanTests` passes Evidence 2026-12-09: `noMeetingText` passes with a fixture string in the user name, the summary language and a custom word, and fails when the plan adds the user name to the environment. | Met | - |
| AC-004 | REQ-004 | Given an empty folder, When the preparer runs twice, Then the second run changes nothing and an existing `AGENTS.md` is kept | `swift test --filter AgentTerminalFolderPreparerTests` exits 0 Evidence 2026-12-09: `AgentTerminalFolderPreparerTests`, 5 tests, exit 0, and each behavior failed on a one-line mutant. An existing AGENTS.md, CLAUDE.md and a real skill folder are kept, and a second run leaves the modification times as they were. | Met | - |
| AC-005 | REQ-005 | Given an empty folder setting, When Terminal mode opens, Then it shows the choose-folder state and starts no shell | `rg -n '/Users/' app/muesli-native/sources/muesli-native-app/agent-terminal-*.swift` prints nothing, the guardrail suite proves the start policy refuses every non-operator trigger, and `scratch/manual-check.txt` holds `mode: pass` (amended 2026-12-09: the `mode:` line carries the no-shell-before-Start check that the first build left to an `idle:` line) Evidence 2026-12-18: the path scan prints nothing and `AgentTerminalGuardrailTests` refuses app launch, tab open, folder preparation, setting change and restored state. The operator's `mode:` line stays in the manual check template. | Deferred to the operator | The code and tests are done. The `mode:` line in `scratch/manual-check.txt` is a manual check in the running app and stays unticked, not claimed done. |
| AC-006 | REQ-006 | Given the manifest, When it is read, Then one terminal library is pinned with `exact:` and `NOTICE` names it | `rg -n 'exact:' muesli-app/native/muesli-native/Package.swift` lists the new line Evidence 2026-12-09: `exact: "1.99.6"` is on line 43 of `Package.swift`, `Package.resolved` records revision 2ac12e98, and `rg -c SwiftTerm muesli-app/NOTICE` prints 1. | Met | - |
| AC-007 | REQ-007 | Given the fork bookkeeping, When the gate and the build run, Then both pass with the three new suites in the list | gate exits 0 with the baseline count plus the new tests and `bash scripts/fork.sh build` ends with its `ok` line Evidence 2026-12-09, re-run after the amendment: the gate exits 0 with 1422 tests in 114 suites (1406 plus 16), names.sh reports 0 of 1547 missing, and `bash scripts/fork.sh build` ends `ok ... fork markers, Shortcuts metadata`. See `scratch/gate.txt`. | Met | - |
| AC-008 | REQ-008 | Given the new files, When the convention check runs, Then it finds no violation | `python3 muesli-app/fork/conversion/convention_check.py` prints `violations=0` Evidence 2026-12-09, re-run after the amendment: `python3 -I muesli-app/fork/conversion/convention_check.py muesli-app` prints `violations=0`. | Met | - |
| AC-009 | REQ-009 | Given the built app, When the operator runs the manual check, Then all seven lines pass (amended 2026-12-09, was six: the `mode:` line is new) | `rg -c '^(prompt|ls|resize|paste|agent|mode|quit): pass' scratch/manual-check.txt` prints 7 | Deferred to the operator | Manual check in the built app is the operator's and is not claimed done. The template carries the seven lines. |
| AC-010 | REQ-001 | Given the Chat page, When the mode is switched, a page change and a return happen, and an entry opens the chat, Then Chat is the default, the mode is kept across the page change, an intent entry sets Chat, the index entry keeps the mode, and the docked chat shows chat only. That no switch starts a shell holds by construction (the mode is a plain value with no session) and is checked in the app by the `mode:` line | `swift test --filter ChatPageModeTests` exits 0, a one-line mutant of each behavior fails a test, and `rg -c 'docked: true' muesli-app/native/muesli-native/sources/muesli-native-app/dashboard-root-view.swift` prints 1 with no terminal view named in that block Evidence 2026-12-09: `ChatPageModeTests`, 3 tests, exit 0. They fail on five one-line mutants (a changed label, the Chat set removed from `showMeetingChat`, a reset of the mode on a page change, a changed default, the restore removed from `showMeetingChatIndex`). `rg -c 'docked: true'` over `dashboard-root-view.swift` prints 1 (line 113) with no terminal type in that block. | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Deferred to the operator` | Parked behind an operator manual check in the running app. Not claimed done. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met` or `Unmet`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation:
the point of a waiver is that someone recorded the reasoning, so an unbacked
waiver is treated as an unmet criterion rather than as a pass.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Eight rows are `Met` on code, tests and records observed in the t030 lane on 2026-12-18. AC-005 and AC-009 are `Deferred to the operator`: their automated parts are Met and the manual check lines stay unticked in the template, never claimed done. The amendment of 2026-12-09 moved the terminal from a tab to the Terminal mode of the Chat page: AC-001, AC-005, AC-007 and AC-009 were reworded in place, AC-008 was re-evidenced and a new row, AC-010, covers the mode. Packet 070 later moved the same screen to the Terminal face of the separate chat window, and the code and tests still hold.
<!-- /ANCHOR:closure -->
