---
title: "Implementation Plan: Phase 2: terminal-screen"
description: "A pure launch plan, a folder preparer and a page mode carry the logic and the tests. A thin wrapper around one pinned terminal library draws the shell in Terminal mode of the Chat page, and nothing starts until the operator clicks Start."
trigger_phrases:
  - "terminal screen plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 2: terminal-screen

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftPM package `muesli-app/native/muesli-native` |
| **Framework** | SwiftUI and AppKit. One terminal view library, pinned with `exact:` |
| **Storage** | One config key for the folder path. No database change |
| **Testing** | Swift Testing suites run by the fork gate, plus a manual check of the drawn terminal |

### Overview
Put the decisions in two plain types that tests can reach: the launch plan and the folder preparer. Wrap the library's local-process view in a small `NSViewRepresentable` and show it in a screen with a Start button.

> **Amendment 2026-12-09.** The first build routed a new `DashboardTab` case to that screen. The operator rejected the separate page and chose a Chat / Terminal switch on the Chat page. The amended plan keeps the screen and replaces the tab wiring: a third plain type, `ChatPageMode`, holds the mode, `AppState` keeps it, and a wrapper view above the meeting chat draws the switch and shows either the chat or the screen. The 300 to 500 line estimate comes from the design read.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] `scratch/result.txt` of phase 001 holds three lines and the operator has read them
- [x] `git log -1 --format=%h` is recorded as the start commit in `goal.md` section 4 (Evidence: start commit `02883c7`, recorded in the phase record)
- [x] Task T001 recorded the library license and pin

### Definition of Done
- [x] All acceptance criteria met or deferred to the operator with the manual check unticked
- [x] `swift test --filter AgentTerminalLaunchPlanTests` and `--filter AgentTerminalFolderPreparerTests` exit 0, and the gate over the filter list exits 0 with the baseline count plus the new tests
- [x] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Pure core, thin view.

### Key Components
- **Launch plan** (`agent-terminal-launch-plan.swift`): a value built from the configured folder and the app's bundle path. It names the executable (`$SHELL`, with `/bin/zsh` as the fallback), the arguments `-l -i`, the working directory and the environment. It throws for a missing folder. It is the one place a test can prove that no meeting text is passed.
- **Folder preparer** (`agent-terminal-folder-preparer.swift`): creates the folder, writes `AGENTS.md` and `CLAUDE.md` when absent and links the skill into the three skill folders. It reads the skill root from the app's resources or the configured skill path, which task T006 settles.
- **Terminal view wrapper** (`agent-terminal-view.swift`): `NSViewRepresentable` over the library's local-process view. It starts the process from the plan and reports exit.
- **Screen** (`agent-terminal-screen.swift`): states idle, running and exited, a folder row, and the Start, Prepare and Restart buttons.
- **Page mode and Chat page** (`chat-terminal-page.swift`, amendment 2026-12-09, replaces the tab wiring): `ChatPageMode` has the cases Chat and Terminal, defaults to Chat and carries the switch labels. `AppState.chatPageMode` holds it, so a trip to another page and back keeps it. `ChatTerminalPage` draws one compact segmented switch (Chat | Terminal) in a slim bar at the top, then shows either `MeetingChatView`, unchanged, or `AgentTerminalScreen`. The Chat route in `dashboard-root-view.swift:299-300` shows the page. Switching mode never starts a process, and the session keeps the terminal view, so the shell runs on while the page is in Chat mode and the same shell and output show on return.
- **Chat entries** (`muesli-controller.swift`): `showMeetingChat` sets Chat mode, because its callers open the chat by intent (the docked chat's Open Chat button and a chat found by search). `showMeetingChatIndex`, which the sidebar row and the chat's own back button use, keeps the mode.
- **Docked chat**: stays chat only. It is a short strip under three pages, and the terminal view is one AppKit view that the session hands to one host at a time, so a second host would take the shell away from the Chat page.
- **No tab**: `DashboardTab`, `SidebarOrder` and the three older tests that the first build changed return to their start-commit form.

Each new file exists because a test or a view needs it: without the plan nothing tests the environment, without the preparer the setup stays a manual recipe, the two view files are the minimum for SwiftUI to host an AppKit view, and the page file holds the mode that a test reaches and the one view that composes the switch with the two screens.

### Data Flow
The setting gives a folder. The Chat page shows the screen when the mode is Terminal. The screen builds a launch plan from the folder. On Start the wrapper starts the plan's process in the library view. Keystrokes and output stay between the view and the shell. Nothing from a meeting enters the plan.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state. Setup confirms the library, records the baseline and lists the enum consumers. Implementation writes the tests first, then the plan, the preparer, the view, the screen and the fork rows. The amendment (tasks T015 to T020) writes the mode test first, removes the tab, adds the mode and the Chat page, then repeats the fork rows, the gate and the build. Verification runs the gate and the build, the convention check and the operator's manual check.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Launch plan fields, missing folder, spaces and non-ASCII path, no meeting text. Preparer: first run, second run, existing operator file, link target. Page mode: default Chat, the two switch labels in order, kept across a page change, set to Chat by an intent entry and kept by the index entry. That a switch starts no shell is true by construction, since the mode is a plain value that holds no session, and the manual `mode:` line checks it in the app | Swift Testing, filters `AgentTerminalLaunchPlanTests`, `AgentTerminalFolderPreparerTests` and `ChatPageModeTests` |
| Integration | The fork gate over the whole filter list and `bash scripts/fork.sh build` | `scripts/fork.sh` |
| Manual | Drawing, resize, copy and paste, an agent starting, switching Chat and Terminal keeps the shell, quitting the app ends the child | The built app, operator |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| A SwiftPM terminal view library | External | Yellow: license and pin unconfirmed | No screen. The phase stops at T001 |
| Phase 001 result | Internal | Yellow: not run | The skill route is unproven, so the preparer's layout is a guess |
| `xcodegen` and full Xcode on the build Mac | External | Green: required since the phase 029 build change | The build cannot run without them |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: The gate fails and a fix is not in reach, or the manual check shows a broken screen.
- **Procedure**: Revert the one commit of this phase with `git revert <hash>`. The fork has no installed copy of it, because nothing installs here.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | phase 001 result, network access for the library check | Implementation |
| Implementation | the library pin and the enum consumer list | Verification |
| Verification | a green build | phase 003 of the parent |
<!-- /ANCHOR:phase-deps -->

---
