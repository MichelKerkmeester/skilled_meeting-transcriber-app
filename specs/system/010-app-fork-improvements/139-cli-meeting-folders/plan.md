---
title: "Implementation Plan: Manage meeting folders from the command line"
description: "Add the folders commands over the store functions of the app and tell an open app to read again."
trigger_phrases:
  - "cli meeting folders plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Manage meeting folders from the command line

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|---|---|
| **Language/Stack** | Swift with SwiftUI on macOS 14.2 or later |
| **Framework** | The design system of the app |
| **Storage** | The present database and the setting `folderOrder` |
| **Testing** | Swift Testing suites in `app/native/tests/transcriber-tests` |

### Overview
The commands use the functions the app uses, with checks the app does in its screens. A notice tells an open app to read its folders again.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] The operator chose the scope, the delete, the open app and the rule for sessions

### Definition of Done
- [x] All acceptance criteria met
- [x] The suites of the changed files print `issues 0`
- [x] All checkers print `violations=0`
- [x] This packet passes strict validation
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Plain functions over a context, as the dictionary commands

### Key Components
- **FoldersCLI**: the commands as functions a test calls without a process
- **Store checks**: parent, double name, cycle and unknown id, answered as errors
- **Folder order**: the same careful write of `config.json` as the dictionary commands
- **Notice**: one distributed notice without content, heard by a relay in the app

### Data Flow
A command checks, keeps a backup, writes in one transaction, reads back and posts the notice. The app then reads its folders and meetings again.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---|---|---|---|
| `transcriber-cli spec` | Lists the commands | adds the new ones | Spec test |
| Sidebar and Meetings | Read folders at start and after own changes | read again on the notice | Relay test |
| `move_meetings.py` | Moves meetings with the app closed | stays | Its present tests |
| `AGENTS.md` and both skills | Forbid folder changes | the new wording | Read in full |

Required inventories:
- Every place that says a session never creates, renames or deletes a folder.
- Every place that says speakers commands wait for a closed app.
- Every writer of `folderOrder`.
<!-- /ANCHOR:affected-surfaces -->


---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|---|---|---|
| Unit | Each command, refusals, backup, order, warning | `FoldersCommandTests` |
| Relay | The app reads again on the notice | `FoldersCommandTests` |
| Manual | Each command on a made-up library | The built command line tool |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|---|---|---|---|
| Joined version with packets 137 and 138 | Internal | In test | Build goes on, the join waits |
| Shared heavy build slot | External | In use by the tests | Compile waits |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a present test fails for a reason of this packet.
- **Procedure**: revert its commits. The folders made with it stay ordinary folders.
<!-- /ANCHOR:rollback -->

---


---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|---|---|---|
| Setup | The joined version | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Close and landing |
<!-- /ANCHOR:phase-deps -->

---
