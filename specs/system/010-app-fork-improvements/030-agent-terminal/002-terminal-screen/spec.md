---
title: "Feature Specification: Phase 2: terminal-screen"
description: "The app has no way to run an agent inside it. This phase adds a Chat / Terminal mode switch to the Chat page. Terminal mode opens a login shell in a prepared folder, with a folder setting, a tested launch plan, a tested folder preparer and a tested mode."
trigger_phrases:
  - "terminal screen"
  - "phase 2 terminal screen"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 2: terminal-screen

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the t030 lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-09 |
| **Branch** | `main`, closed in the `t030` lane |
| **Parent Spec** | ../spec.md |
| **Phase** | 2 of 3 |
| **Predecessor** | 001-skill-loading-proof |
| **Successor** | 003-privacy-guardrails |
| **Handoff Criteria** | Terminal mode of the Chat page opens a login shell in the configured folder, refuses a missing folder, the three new test suites are in the gate list and pass, and `bash scripts/fork.sh build` ends with its `ok` line |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 2** of the Muesli Agent terminal. It is the only phase that writes Swift for the screen. Chat mode of the Chat page is the meeting chat exactly as before, and Terminal mode of the same page shows the agent shell.

> **Later history.** Packet 070-chat-popover-redesign retired the Chat page and hosts the same screen as the Terminal face of the separate chat window (`app/muesli-native/sources/muesli-native-app/chat-window-controller.swift:153`), with the sidebar Terminal item at `app/muesli-native/sources/muesli-native-app/sidebar-view.swift:861`. The screen and its tests still hold.

> **Amendment 2026-12-09.** The first build added the screen as its own sidebar tab. The operator saw that build and decided against it: "nah it needs to be part of chat page not seperate page", then chose a "Chat / Terminal switch", "similar to orca.dev" where "you can switch between chat and terminal mode". The tab case, its sidebar row and its route are removed. One compact segmented switch (Chat | Terminal) sits at the top of the Chat page. The shell keeps running while the page is in Chat mode, and switching back shows the same shell and its output. The decision-record of this packet carries the operator's answers, which the orchestrator saves. Text below that names the tab is amended in place and marked.

**Scope Boundary**: The mode switch on the Chat page, the terminal screen it shows, the launch plan, the folder preparer, the folder setting, one pinned terminal dependency and the fork bookkeeping. The notice, the private-mode rule and the root rule amendment belong to phase 003. This phase starts a shell only on the operator's click of a Start button, and nothing installs.

**Dependencies**:
- Phase 001 printed three `listed` lines, or the operator accepted a `not-listed` line
- A terminal view library whose license and pin task T001 confirms

**Deliverables**:
- Five new Swift files and three new test files under the app and test folders (the fifth file and the third test file are the amendment: the mode and the Chat page that hosts it)
- Edits to the app state, the Chat route, the two chat entry points of the controller, the config model, the package manifest and `NOTICE`
- Fork bookkeeping rows so `fork.sh` gates and reports the new files
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The operator works with `claude`, `opencode` and `pi` in separate terminal windows, away from the meeting the question is about. The app's chat cannot run those agents, and replacing the chat would lose its citations, saved sessions, scope picker and on-device option. A terminal mode in the app is the smallest change that puts an agent next to the meeting. Amended 2026-12-09: a separate sidebar tab was built first and rejected, because the operator wants chat and terminal in the same page and switchable at any time.

### Purpose
Terminal mode of the Chat page opens a login shell in the prepared folder, so one command starts any of the three agents with the Muesli skill already linked. The operator moves between the meeting chat and the agent in one pane.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ grep -c "SwiftTerm" muesli-app/native/muesli-native/Package.swift
0
$ sed -n 10,23p muesli-app/native/muesli-native/sources/muesli-native-app/app-state.swift
enum DashboardTab: String, CaseIterable {
    case timeline
    case timeTurner
    case dictations
    case vidshots
    case insights
    case meetings
    case meetingChat
    case people
    case dictionary
    case models
    case shortcuts
    case settings
    case about
}
$ grep -rln 'DashboardTab' muesli-app/native/muesli-native/sources --include='*.swift' | wc -l
9
$ grep -rn 'Process()' muesli-app/native/muesli-native/sources --include='*.swift' | wc -l
9
$ grep -c "app-sandbox" muesli-app/scripts/MuesliLocalOnly.entitlements
0
```
The enum has 13 cases and 9 source files name it. The app already starts child processes in 9 places. The fork build signs with `MuesliLocalOnly.entitlements`, which holds no sandbox key, so a child process can run.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Amended 2026-12-09, replaces the tab work: `DashboardTab` gets no new case, the sidebar gets no new row and there is no new route. The Chat page gets a Chat / Terminal mode switch at its top, held in app state so a trip to another page and back keeps the mode. Chat mode is the existing meeting chat view, unchanged. Terminal mode is the agent screen: the setup pane (agent folder, skill folder, Prepare folder, Start) until a shell exists, then the shell
- The shell keeps running while the page is in Chat mode, and switching back shows the same shell and its output. Nothing starts a shell until the operator clicks Start in Terminal mode
- The docked chat (the chat strip under the Timeline, Dictations and Meetings pages) stays chat only
- Entries that open the chat by intent (the docked chat's Open Chat button and a chat found by search) land in Chat mode. The sidebar row and the chat's own back button keep the mode the operator chose
- Write a launch plan that starts `$SHELL -l -i` in the configured folder, puts the app's own `Contents/MacOS` folder first on `PATH` so `muesli-cli` resolves, and refuses a missing folder
- Write a folder preparer that repeats the recipe of phase 001 in Swift and never overwrites an operator file
- Wrap one terminal view library for SwiftUI and show it in a screen with a Start button and an exited state
- Add a folder setting with no default path, and record the fork feature in `features.tsv`, `markers.json`, `fork-delta.txt` and the gate list

### Out of Scope
- The notice, the private-mode rule and the amendment text - phase 003 owns them
- Passing any meeting text through arguments or environment - the launch plan carries none, and a test proves it
- A hand-built terminal emulator - all three agents are full-screen programs that need colour, mouse and paste, which the library gives
- Replacing the meeting chat - 27 upstream chat files would conflict on every merge. Amended 2026-12-09: the chat files may now change, but only for the switch. The built switch needs no edit to any `meeting-chat*` file, because a wrapper view above the chat hosts it
- Install of the app - install points belong to the conversion phases

### Files to Change

Source paths are relative to the system folder. `$S` is `muesli-app/native/muesli-native/sources` and `$T` is `muesli-app/native/muesli-native/tests/muesli-tests`. Line numbers were read at commit `ff66b23`. Exact names of the new files are the proposal of this plan.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `$S/muesli-native-app/agent-terminal-launch-plan.swift` | Create | Pure value that builds the executable, arguments, folder and environment, and refuses a missing folder |
| `$S/muesli-native-app/agent-terminal-folder-preparer.swift` | Create | Idempotent folder and link preparer, the Swift form of the phase 001 recipe |
| `$S/muesli-native-app/agent-terminal-view.swift` | Create | `NSViewRepresentable` around the library's local-process terminal view |
| `$S/muesli-native-app/agent-terminal-screen.swift` | Create | The Terminal mode content: folder state, Start button, running and exited states |
| `$S/muesli-native-app/chat-terminal-page.swift` | Create | Amended 2026-12-09: `ChatPageMode` (Chat, Terminal) and the Chat page view that hosts the switch, the meeting chat and the terminal screen |
| `$T/agent-terminal-launch-plan-tests.swift`, `$T/agent-terminal-folder-preparer-tests.swift`, `$T/chat-page-mode-tests.swift` | Create | Suites `AgentTerminalLaunchPlanTests`, `AgentTerminalFolderPreparerTests` and `ChatPageModeTests` (the third is the amendment) |
| `$S/muesli-native-app/app-state.swift` | Modify | Amended 2026-12-09: one property, `chatPageMode`, beside `selectedTab`. The first build also added a `DashboardTab` case, which is removed again |
| `$S/muesli-native-app/dashboard-root-view.swift` (Chat route at lines 299-300) | Modify | Amended 2026-12-09: the Chat route shows the Chat page view instead of the chat view. The docked chat at line 112 stays as it is |
| `$S/muesli-native-app/muesli-controller.swift` (`showMeetingChat`, `showMeetingChatIndex`) | Modify | Amended 2026-12-09: an intent entry sets Chat mode, and the index entry keeps the mode |
| `$S/muesli-native-app/sidebar-view.swift`, `sidebar-order.swift`, `feature-tour.swift`, `new-feature-badge.swift`, `onboarding-flow.swift`, `meeting-chat-scope-policy.swift` | None | Amended 2026-12-09: the first build changed `sidebar-order.swift` for the tab. That change is reverted, so the file is byte-identical to the start commit |
| `$S/muesli-native-app/models.swift` (the config model) | Modify | The two folder settings, empty by default |
| `muesli-app/native/muesli-native/Package.swift` | Modify | One dependency with an `exact:` pin and one product on the app target |
| `muesli-app/NOTICE` and a license file for the library | Modify | License notice |
| `scripts/fork.sh` (gate list at line 133), `muesli-app/fork/features.tsv`, `muesli-app/fork/markers.json`, `muesli-app/fork/conversion/fork-delta.txt` | Modify | Three suites, one feature row with `-` as its number, one marker of 16 bytes or more and the `only-new` lines |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Amended 2026-12-09 (was: a `DashboardTab` case and a sidebar row). The Chat page has a Chat / Terminal mode switch held in app state, `DashboardTab` has no `agentTerminal` case and the sidebar has no Agent terminal row. The mode defaults to Chat, a trip to another page and back keeps it, an entry that opens the chat by intent sets Chat, and the docked chat is chat only. The mode logic is unit tested and no `meeting-chat-*` file needs to change: `git diff --name-only <start>..HEAD -- '*meeting-chat*'` prints nothing. |
| REQ-002 | The launch plan for a folder that exists returns the executable `$SHELL` with arguments `["-l", "-i"]`, the folder as working directory and a `PATH` whose first entry is the app's `Contents/MacOS` folder. For a missing folder it throws an error that names the folder. `swift test --filter AgentTerminalLaunchPlanTests` exits 0. |
| REQ-003 | The launch plan carries no meeting text: no argument and no environment value differs from the app's own environment except `PATH`, and a test fails if a value holds a transcript fixture string. |
| REQ-004 | The folder preparer creates the folder, `AGENTS.md`, `CLAUDE.md` and three skill links, run twice it changes nothing the first run made and it never overwrites an existing `AGENTS.md` or `CLAUDE.md`. `swift test --filter AgentTerminalFolderPreparerTests` exits 0. |
| REQ-005 | The folder is a setting with an empty default. `rg -n '/Users/' $S/muesli-native-app/agent-terminal-*.swift` prints nothing, and an empty setting shows a choose-folder state with no shell started. |
| REQ-006 | One terminal library is pinned with `exact:` in `Package.swift`, and `NOTICE` and a license file name it. `rg -n 'exact:' muesli-app/native/muesli-native/Package.swift` lists the new line. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-007 | The gate list names the three new suites, `features.tsv` holds one new row, `markers.json` one new key, `fork-delta.txt` the `only-new` lines, and `bash scripts/fork.sh build` ends with its `ok` line. |
| REQ-008 | `python3 muesli-app/fork/conversion/convention_check.py` prints `violations=0` for the new files, which carry the header, section dividers and kebab-case names of `muesli-app/fork/code-conventions.md`. |
| REQ-009 | The operator runs a manual check in the built app and `scratch/manual-check.txt` records: a prompt appears, `ls` prints, the window resizes without a broken screen, copy and paste work, `claude` starts from the prompt, and switching between Chat and Terminal keeps the shell. How the terminal draws stays a manual check. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: In the built app the operator opens the Chat page, switches to Terminal, clicks Start and types `claude`, and the agent lists the Muesli skill. Switching to Chat and back shows the same shell, and Chat mode is the meeting chat unchanged. (Amended 2026-12-09, was: opens the tab.)
- **SC-002**: The gate runs the baseline test count plus the new tests and passes, so the change is covered and the rest is not disturbed.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | The terminal library, whose MIT license and SwiftPM support the design read inferred and did not fetch | High: no library, no screen | Task T001 confirms both and records the pin before any manifest edit. If it fails, the phase stops and the operator decides |
| Risk | A process started by the app probably inherits its microphone, contacts, calendar and automation permissions (entitlements lines 5-14, inference) | Medium | Phase 003 states it in the notice. This phase starts no process without a click |
| Risk | Amended 2026-12-09: nine files name `DashboardTab`, and the first build added a case to it. No case is added now, so no switch changes | Low | The mode lives in app state and the enum is byte-identical to the start commit |
| Risk | A programmatic jump to the Chat page, such as the docked chat's Open Chat button, could land in Terminal mode and hide the chat the operator asked for | Medium | `showMeetingChat` sets Chat mode, and a test covers it |
| Risk | An app opened from Finder does not get the shell's `PATH`, so `claude` may not resolve | Medium | A login shell reads the operator's profile. The launch plan never starts an agent binary directly |
| Risk | Edits to `app-state.swift`, `dashboard-root-view.swift` and `muesli-controller.swift` conflict with upstream changes at the next `repin` | Low | Each edit is one line or one short block, and no chat file changes |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: Opening any other page, or the Chat page in either mode, costs nothing new: no terminal object exists until the operator clicks Start in Terminal mode.
- **NFR-P02**: N/A - the terminal's drawing speed is the library's.

### Security
- **NFR-S01**: The launch plan holds no meeting text and no key. A test builds the plan from a fixture config and searches every argument and value.
- **NFR-S02**: The preparer writes only inside the configured folder and never follows a link out of it to write.

### Reliability
- **NFR-R01**: A shell that exits shows an exited state with a Restart button, and the app does not crash.
- **NFR-R02**: Quitting the app ends the child process. The task list checks it by hand.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: the setting is empty, and Terminal mode shows the choose-folder state and starts nothing.
- Maximum input: a folder path with spaces and non-ASCII characters starts the shell in that folder, and a test covers it.
- Failure path: a folder that no longer exists throws the missing-folder error, and the screen shows it with the folder name and a Prepare button.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 14/25 | Four new files, two test files, about 10 edited files, 300 to 500 lines |
| Risk | 10/25 | New dependency, child process, nine files on a shared enum |
| Research | 6/20 | Library license and pin to confirm, view lifetime across tab changes |
| **Total** | **30/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Does the shell session survive a switch to another page, and to Chat mode? Proposal: the session owns the terminal view while the app runs, so the session survives both. Decision: the operator confirms in the manual check, on the `mode:` line.
- Amended 2026-12-09: what does the docked chat show? Decision of this amendment: chat only. It is a short strip under the Timeline, Dictations and Meetings pages. The terminal view is one AppKit view owned by the session, and it can sit in one place at a time, so a second host would take it away from the Chat page. The operator's wording named the Chat page only.
- Which library and pin? UNKNOWN until T001.
- Where do the new files go for the upstream merge tool? They are `only-new` files, and T010 checks that `fork-delta.txt` and `renames.json` need no more than the delta lines.
<!-- /ANCHOR:questions -->

---
