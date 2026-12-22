---
title: "Feature Specification: Phase 30: agent-terminal"
description: "An embedded Agent terminal screen in the Skilled Transcriber fork, beside the meeting chat. It starts with a proof that the Skilled Transcriber skill loads in claude, opencode and pi, then builds the screen and the privacy guardrails around it."
trigger_phrases:
  - "agent terminal phase parent spec"
  - "Skilled Transcriber agent terminal"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/030-agent-terminal"
    last_updated_at: "2026-12-09T08:00:00Z"
    last_updated_by: "speckit-plan"
    recent_action: "Planned the phase parent and its three children"
    next_safe_action: "Run phase 001, the skill-loading proof, then plan phase 002"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "template-session"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: phase-parent-spec | v2.3 -->

<!-- SPECKIT_LEVEL: 2 -->

# Feature Specification: Phase 30: agent-terminal

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the t030 lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-09 |
| **Branch** | `t030` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | system/010-app-fork-improvements |
| **Predecessor** | 029-app-intents-build |
| **Successor** | None |
| **Handoff Criteria** | Phase 001 proves the skill loads in all three CLIs, phase 002 ships the screen with its tests, and phase 003 ships the three guardrails and the root rule amendment is proposed to the operator |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The Skilled Transcriber fork answers questions about meetings only through its chat, which uses the one summary backend the operator set in settings. The operator also works with three coding agents on this Mac, `claude`, `opencode` and `pi`, and the Skilled Transcriber skill (`sk-cli-skilled-transcriber`) can drive the library for all of them. Today the operator leaves the app, opens a terminal and starts an agent by hand, in a folder that may or may not hold the skill. Nothing proves that each agent finds the skill from one prepared folder.

### Purpose
The operator opens an Agent terminal screen inside the app, beside the meeting chat, and an agent in it already has the Skilled Transcriber skill. A proof comes first, so no Swift is written for a skill route that does not work.

### Measured Behavior
```text
$ grep -c "SwiftTerm" transcriber-app/native/Package.swift
0
$ grep -n "case meetingChat" transcriber-app/native/sources/native-app/app-state.swift
17:    case meetingChat
$ sed -n 2p SKILL.md
name: sk-cli-skilled-transcriber
$ git log -1 --format=%h
ff66b23
```
These lines were run on 2026-12-09 at the head named above. The app has no terminal view and no terminal dependency today.

> **Phase-parent note:** This spec.md is the only authored document at the parent level, apart from the decision record of the operator's answers. Plans, tasks and acceptance criteria live in the three children.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Prove, with a prepared folder outside the repository, that `claude`, `opencode` and `pi` each list the Skilled Transcriber skill. No Swift is written in this phase.
- Add an Agent terminal screen to the app, as its own sidebar tab beside the meeting chat. The chat stays as it is. **Amended 2026-12-09:** the operator saw the first build and decided the terminal is part of the Chat page, not a separate page ("nah it needs to be part of chat page not seperate page", then the "Chat / Terminal switch", "similar to orca.dev"). The tab and its sidebar row are gone. The Chat page has a Chat / Terminal mode switch at its top, Chat mode is the meeting chat as before and Terminal mode shows the agent shell in the same space. The shell keeps running in Chat mode. Phase 002 holds the amended scope. The words "its own sidebar tab" and the tab case in the table below describe the first build and are kept as history.
- Add three guardrails: the terminal starts only when the operator starts it, it shows a visible notice about where content goes, and it is off in private mode.
- State the amendment these answers make to the meeting-content rule in the repository's root `AGENTS.md` (line 13). This packet does not edit that file.

### Out of Scope
- Replacing the meeting chat - the chat keeps citations, saved sessions, scope picker, export, attachments and the on-device option, and removing it would conflict with 27 upstream chat files on every merge.
- Passing meeting text to an agent at launch - agents fetch what they need through `transcriber-cli`, which keeps the operator's choice of what an agent reads visible.
- A launcher limited to approved providers - a shell can run anything, so it would only look like a control.
- Any edit to the root `AGENTS.md` - the operator decides that amendment, and the packet only states it.
- A hardcoded folder path in a tracked file - the repository is public, so the prepared folder is a setting.
- Install of the fork build - install points belong to the conversion phases.

### Files to Change

Source paths are under `transcriber-app/native/sources`, written `$S`. The set is the plan of the design read and is rechecked in each child.

| File Path | Change Type | Phase | Description |
|-----------|-------------|-------|-------------|
| a folder outside the repository, `scratch/` of phase 001 | Create | 001-skill-loading-proof | The prepared folder recipe and the three proof logs |
| `$S/native-app/` four new files | Create | 002-terminal-screen | Launch plan, folder preparer, terminal view wrapper and screen |
| `$S/native-app/app-state.swift`, `dashboard-root-view.swift`, `sidebar-view.swift`, `sidebar-order.swift`, `settings-definitions.swift` | Modify | 002-terminal-screen | New tab case, its routing, its sidebar row and the folder setting |
| `transcriber-app/native/Package.swift`, `transcriber-app/NOTICE` | Modify | 002-terminal-screen | One pinned terminal dependency and its license notice. `transcriber-app/native/xcode/project.yml` changes only if xcodegen does not resolve the dependency through the `TranscriberNative` package |
| `scripts/fork.sh`, `transcriber-app/fork/features.tsv`, `transcriber-app/fork/markers.json`, `transcriber-app/fork/conversion/fork-delta.txt` | Modify | 002-terminal-screen | Test filters and the fork feature record |
| `$S/native-app/` the new files of 002 | Modify | 003-privacy-guardrails | Start gate, notice and private-mode handling |
| `transcriber-app/feature-catalog/`, `transcriber-app/manual-testing-playbook/` | Modify | 003-privacy-guardrails | One catalog entry and one scenario that pass both checkers |

> **Path note:** packet 074-flatten-app-layout moved `transcriber-app/` to `app/`, so every `transcriber-app/` path above resolves under `app/` today. The rows are kept as the plan was written.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:phase-map -->
## PHASE DOCUMENTATION MAP

> This spec uses phased decomposition. Each phase is an independently executable child spec folder. All implementation details (plan, tasks, checklist, decisions, continuity) live inside the phase children.

| Phase | Folder | Focus | Status |
|-------|--------|-------|--------|
| 1 | 001-skill-loading-proof/ | A prepared folder outside the repository, with `AGENTS.md`, a `CLAUDE.md` that imports it and the Skilled Transcriber skill linked into `.claude/skills/`, `.opencode/skills/` and `.pi/skills/`. Each of claude, opencode and pi is launched there through Terminal.app and must list the skill. No Swift | Complete |
| 2 | 002-terminal-screen/ | An Agent terminal that runs a login shell in the prepared folder, shown as the Terminal mode of the Chat page (amended 2026-12-09, was a sidebar tab) and since packet 070 the Terminal face of the separate chat window, with a folder setting, a launch plan, a folder preparer and one pinned terminal dependency | Done: closed on 2026-12-18 in the t030 lane, manual checks in the running app deferred to the operator |
| 3 | 003-privacy-guardrails/ | Start only on the operator's action, a permanent notice about where content goes and a screen that is off in private mode, plus the stated amendment to the root rule | Done: closed on 2026-12-18 in the t030 lane, manual checks in the running app deferred to the operator |

### Phase Transition Rules

- Each phase MUST pass `validate.sh` independently before the next phase begins
- Parent spec tracks aggregate progress via this map
- Use `/speckit:resume [parent-folder]/[NNN-phase]/` to resume a specific phase
- Run `validate.sh --recursive` on parent to validate all phases as integrated unit
- Phase 002 starts only after phase 001 prints three proof lines. If one CLI does not list the skill, phase 001 records the failure and its fallback, and the operator decides before phase 002
- Phase 002 may land behind the operator's start action only. A build that ships the screen without the guardrails of phase 003 is not installed
- The order of this phase against the conversion phases of the parent is not set by the operator. This packet assumes it runs after phase 029 and does not block phase 026
- Each phase ends with a commit and push on the operator's go-ahead for that phase

### Phase Handoff Criteria

| From | To | Criteria | Verification |
|------|-----|----------|--------------|
| 001-skill-loading-proof | 002-terminal-screen | The skill is listed by claude, opencode and pi from one prepared folder, with the exact folder layout recorded, or a failure and a fallback recorded for each CLI that did not list it | `rg -c 'sk-cli-skilled-transcriber' 001-skill-loading-proof/scratch/proof-*.log` prints one count above 0 per CLI, and `001-skill-loading-proof/scratch/result.txt` holds one `listed` or `not-listed` line per CLI |
| 002-terminal-screen | 003-privacy-guardrails | The tab opens a login shell in the configured folder, refuses a missing folder, and its launch plan puts no meeting text in arguments or environment | `gate "$(gate_list)"` exits 0 with the new suites in the filter list, and `bash scripts/fork.sh build` ends with its `ok` line |
<!-- /ANCHOR:phase-map -->

---

<!-- ANCHOR:questions -->
## 4. OPEN QUESTIONS

- Which terminal library and exact pin does phase 002 take? The design read names SwiftTerm and infers its MIT license and SwiftPM support. Phase 002 task T001 confirms both before any dependency edit. UNKNOWN until then.
- Does each CLI follow a skill folder that is a symlink? The design read infers it and phase 001 is the test. A fallback per CLI is in the plan of phase 001.
- What exact wording must the notice carry, and where does the operator want the amendment text for the root `AGENTS.md`? Phase 003 proposes both and the operator decides.
- A parent `goal.md` for this phase and a binding row 030 in the goal of packet 010 are not written by the planning run. The goal of 010 is at 3,997 of 4,000 characters, so the row needs `/create:goal specs/system/010-app-fork-improvements phase-add` with cuts, and 030 needs its own phase-parent goal beside its three child goals.
<!-- /ANCHOR:questions -->

---

## RELATED DOCUMENTS

- **Phase children**: See sub-folders `[0-9][0-9][0-9]-*/` for per-phase spec.md, plan.md, tasks.md
- **Parent Spec**: See `../spec.md`
- **Graph Metadata**: See `graph-metadata.json` for `derived.last_active_child_id` pointer
- **Decision record**: `decision-record.md` holds the operator's answers of 2026-12-09
