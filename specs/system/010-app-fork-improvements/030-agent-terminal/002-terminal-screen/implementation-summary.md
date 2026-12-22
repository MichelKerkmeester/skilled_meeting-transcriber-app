---
title: "Implementation Summary: terminal-screen"
description: "Done: closed on 2026-12-18 in the t030 lane. The Agent terminal was built as the Terminal mode of the Chat page (since packet 070 the Terminal face of the separate chat window), gated and staged. The manual check in the running app stays deferred to the operator."
trigger_phrases:
  - "terminal screen implementation summary"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/030-agent-terminal/002-terminal-screen"
    last_updated_at: "2026-12-18T22:00:00Z"
    last_updated_by: "t030-lane"
    recent_action: "Closed the phase records"
    next_safe_action: "Run the operator manual check"
    packet_purpose: "Purpose: Terminal mode of the Chat page (now the Terminal face of the separate chat window) opens a login shell in the prepared folder, so one command starts any of the three agents with the Skilled Transcriber skill already linked."
    blockers:
      - "Manual check in the running app deferred to the operator"
    key_files:
      - "specs/system/010-app-fork-improvements/030-agent-terminal/002-terminal-screen/tasks.md"
      - "specs/system/010-app-fork-improvements/030-agent-terminal/002-terminal-screen/scratch/manual-check.txt"
      - "specs/system/010-app-fork-improvements/030-agent-terminal/002-terminal-screen/scratch/phase2.patch"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "terminal-screen"
      parent_session_id: null
    session_ref:
      runtime: "claude"
      sessionId: "4f3cb37d-6792-43db-9db8-c4088f251047"
      workspace: "~/MEGA/Development/AI Systems/AI Systems/Skilled Transcriber Meeting Transcriptions"
      savedAt: "2026-12-09T22:11:38Z"
      locatorKind: "transcript_path"
      version: 1
    completion_pct: 95
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary: terminal-screen

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 002-terminal-screen |
| **Completed** | Closed on 2026-12-18 in the t030 lane. Built and gated. The manual check in the running app (T013) is deferred to the operator |
| **Level** | 2 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

The Chat page has a Chat | Terminal switch at its top. Chat mode is the meeting chat as before. Terminal mode asks for an agent folder and a skill folder, prepares the folder, and opens a login shell there when the operator clicks Start. The shell is SwiftTerm's local-process view. The session owns that view, so switching to Chat and back, or to another page and back, shows the same shell and its output, and quitting the app hangs the shell up. Nothing runs before the click. Nothing was installed: the build is staged in the cache and the manual check is the operator's.

**Amendment 2026-12-09.** The first build put the terminal on its own sidebar tab. The operator saw the installed build and decided: "nah it needs to be part of chat page not seperate page", then chose a "Chat / Terminal switch", "similar to orca.dev". The tab case, its sidebar row and its route are gone, and `sidebar-order.swift` and the three older tests that the tab had changed are byte-identical to the start commit again. The mode is a plain value, `ChatPageMode`, held by `AppState.chatPageMode`, so a trip to another page and back keeps it. A wrapper view above the meeting chat draws the switch, which is why no `meeting-chat` file changed. An entry that opens the chat by intent (the Open Chat arrow of the docked chat, a chat found by search) sets Chat mode in `showMeetingChat`, and the sidebar row and the chat's back button keep the mode through `showMeetingChatIndex`. The docked chat stays chat only.

### Phase 2: terminal-screen

A launch plan decides the shell (`$SHELL`, else `/bin/zsh`, with `-l -i`), the folder and the environment before any process exists. It puts the app's own `Contents/MacOS` folder first on `PATH`, refuses a folder that is missing, and carries no meeting text. A folder preparer does in Swift what the phase 001 recipe proved: `AGENTS.md`, a `CLAUDE.md` that imports it and the skill linked into `.claude/skills/`, `.opencode/skills/` and `.pi/skills/`. It is idempotent, keeps every file the operator wrote, repoints a stale link, and refuses a runtime folder that is itself a link.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| `agent-terminal-launch-plan.swift`, `agent-terminal-folder-preparer.swift`, `agent-terminal-view.swift`, `agent-terminal-screen.swift` | Created | The plan, the preparer, the session with its SwiftUI host and the screen |
| `agent-terminal-launch-plan-tests.swift`, `agent-terminal-folder-preparer-tests.swift` | Created | 8 and 5 tests |
| `chat-terminal-page.swift`, `chat-page-mode-tests.swift` | Created | The mode, the Chat page that hosts the switch and 3 tests (amendment) |
| `app-state.swift`, `dashboard-root-view.swift`, `controller.swift` | Modified | The `chatPageMode` property, the Chat route that shows the page and the two chat entry points |
| `models.swift` | Modified | Config keys `agent_terminal_folder` and `agent_terminal_skill_folder`, empty by default |
| `Package.swift`, `Package.resolved`, `NOTICE` | Modified | SwiftTerm `exact: "1.99.6"`, its two transitive packages and its MIT notice |
| `scripts/fork.sh` | Modified | Three suites in the gate list, and `TRANSCRIBER_TRUST_PACKAGE_PLUGINS=1` for the build |
| `features.tsv`, `markers.json`, `fork-delta.txt`, fork `README.md` | Modified | The `agent-terminal` feature row, a 73 byte marker, eight `only-new` lines and the README row with its counts |
| 39 files under `feature-catalog/` | Modified | 43 anchors moved by the lines this change added |
| `references/history-and-open-items.md` | Modified | One dated timeline row |
| `scratch/` of this packet | Created | Dependency, baseline, gate, runs, manual-check template, checkpoint patch and commit message |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

Tests first. Each new suite failed to build before its code existed, then passed, and each behavior test failed on a one-line mutant that was reverted (`scratch/runs.txt`). The amendment followed the same order: the docs were amended before any code, and `ChatPageModeTests` failed to build before `ChatPageMode` existed. The gate and the staged build ran with Skilled Transcriber open, under `nice -n 19`. The plan and the preparer are plain values so the tests reach every decision. Only the drawn terminal is left to the manual check.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Pin SwiftTerm v1.99.6, not v1.99.5 | The operator approved the dependency on 2026-12-09 with this change. Tag commit 2ac12e98 is the revision `Package.resolved` records |
| The folder is a config key with a Choose button, not an entry of `settings-definitions.swift` | Those settings are choice lists that voice control discovers by itself, and a free path does not fit them |
| A second config key holds the skill folder | An installed app has no repository to find the skill from, and the preparer needs it to link |
| The session owns the terminal view, not the SwiftUI view | The dashboard builds a fresh screen on each tab switch, which would otherwise end the shell |
| `fork.sh build` sets `TRANSCRIBER_TRUST_PACKAGE_PLUGINS=1` | xcodebuild refuses SwiftTerm's build plugin otherwise. It trusts every package plugin of the build. The plugin runs git read-only and writes two Swift files |
| A Chat | Terminal switch on the Chat page, not a tab (amendment 2026-12-09) | The operator rejected the separate page after seeing the build. The first build's tab and the test changes it forced are reverted |
| A wrapper view hosts the switch, so no chat file changes | The switch needs only a bar above the chat view, and 27 upstream chat files would conflict on every merge |
| The docked chat stays chat only | It is a short strip under Timeline, Dictations and Meetings. The terminal view is one AppKit view that fits one host, so a second host would take it from the Chat page |
| `showMeetingChat` sets Chat mode and `showMeetingChatIndex` keeps the mode | Callers of the first want a conversation, such as the Open Chat arrow. The sidebar row and the chat's back button are not requests for the chat |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Gate | 1422 tests in 114 suites passed in 29.384 s (1406 plus 16), names.sh 0 of 1547 missing |
| `bash scripts/fork.sh build` | `ok ... fork markers, Shortcuts metadata` |
| `bash -n` and shellcheck on `scripts/fork.sh` | exit 0 and exit 0 |
| `convention_check.py` | `violations=0` |
| Catalog anchors, playbook scenarios | `violations=0` and `violations=0`, after 43 anchors moved |
| Checkpoint patch | Rebuilds the tree from 02883c7 in a scratch clone with 0 differing files over 60 files, clone removed |
| Manual check | Deferred to the operator: the operator fills `scratch/manual-check.txt`, seven lines with the `mode:` line. Not claimed done |
| t030 lane close | Phase 003 landed the start policy, notice, private-mode behaviour, guardrail suite, catalog entry and MUE-282 scenario in this lane. The packet and its phases pass `validate.sh --strict` |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **The drawn terminal is unproven.** Prompt, `ls`, resize, paste, an agent starting, the mode switch keeping the shell and quitting the app are the operator's check. The switch itself was never shown on screen: only the mode logic is unit tested.
2. **The app folder is not first on `PATH` inside the shell.** A login zsh runs path_helper and the profile, which moved a fake app folder to place 24 of 25 in a probe. `transcriber-cli` still resolves while no earlier folder holds a copy, and none does on this Mac today.
3. **SwiftTerm brings two more packages into `Package.resolved`,** swift-png and h. They are conditioned on non-Apple platforms.
4. **`fork-delta.txt` was already stale.** `delta=changed` at 02883c7 and now with the same lines, because the speaker identification work never updated it. This phase added its own six lines only.
5. **The link exposes the whole skill repository.** Phase 003 added the permanent notice about where content goes, the start policy and the private-mode behaviour. The manual check of the notice, Start and private mode is the operator's.
<!-- /ANCHOR:limitations -->

---

<!-- ANCHOR:operator-items -->
## Operator Items Left

- Run the manual check of T013 in the built app and fill `scratch/manual-check.txt` with the seven pass lines. It stays unticked and is not claimed done.
- Apply or reject the amendment to line 13 of the root `AGENTS.md`, stated in `003-privacy-guardrails/spec.md` section 3. The root file is unchanged.
- Record whether the installs of 2026-12-10 noted in `references/history-and-open-items.md` supersede the phase 002 manual check.
<!-- /ANCHOR:operator-items -->
