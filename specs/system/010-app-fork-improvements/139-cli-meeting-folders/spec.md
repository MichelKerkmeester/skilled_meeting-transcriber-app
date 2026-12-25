---
title: "Feature Specification: Manage meeting folders from the command line"
description: "transcriber-cli lists, creates, renames, moves, reorders and deletes meeting folders and files meetings, also while the app is open."
trigger_phrases:
  - "cli meeting folders"
  - "transcriber-cli folders"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Manage meeting folders from the command line

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|---|---|
| **Level** | 2 |
| **Priority** | P1, operator request of 2026-12-25 |
| **Status** | In progress |
| **Created** | 2026-12-25 |
| **Branch** | `pkt-139` from `d129-rel` |
| **Parent** | `specs/system/010-app-fork-improvements` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### User Request

The operator asked on 2026-12-25 for a transcriber-cli that can create, edit and manage meeting folders, and chose these answers: all of it, a delete as in the app, folders and speakers while the app is open, and a session does it only when asked.

### Problem Statement
A session can read the folder of a meeting but cannot make or change one. Meetings move only through a script that needs the app closed.

### Purpose
The operator asks for a tidy library, and the session does it without a step in the app.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
$ grep -n "func .*Folder" app/native/sources/transcriber-core/dictation-store.swift
```

The store has `createFolder`, `renameFolder`, `deleteFolder`, `moveMeeting`, `moveFolder` and `listFolders`. `createFolder` checks neither the parent nor a double name, and `moveFolder` returns without a word on a cycle. The order of folders is the setting `folderOrder` in `config.json`.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- `folders list` prints the tree with ids, parents, order and meeting counts.
- `folders create`, `rename`, `move` (to another parent or the top), `reorder` and `file` (one or more meetings into a folder or to unfiled).
- `folders delete` lists what will move and changes nothing. With `--confirm` it deletes: meetings become unfiled, subfolders go one level up.
- An open app shows the change by itself.
- A rename that breaks a filing rule in the local settings is done with a warning that names the rule number.
- The rule for sessions in both skills and `AGENTS.md`, in the wording the operator chose. The speakers commands may write while the app is open.

### Out of Scope
- Deleting a meeting or a recording.
- Any other database write while the app is open.
- Changing the filing rules themselves.
- Folder pages, colours or icons in the app.

### Files to Change

| File Path | Change Type | Description |
|---|---|---|
| `app/native/sources/transcriber-cli/folders-command.swift` | Create | The commands |
| `app/native/sources/transcriber-cli/cli.swift` | Modify | Registers them and lists them in `spec` |
| `app/native/sources/transcriber-core/` | Modify | Checked folder writes and the notice |
| `app/native/sources/native-app/` | Modify | The open app reads folders again on the notice |
| `app/native/tests/transcriber-tests/folders-command-tests.swift` | Create | Tests on a store of their own |
| `scripts/gate-config.sh`, `app/scripts/run_ci_test_shard.sh` | Modify | The new suite |
| `AGENTS.md` | Modify | The rule for sessions |
| `app/`, `sk-cli--skilled-transcriber/`, `sk-code--skilled-transcriber/` | Modify | Documents follow |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:watch-set -->
### Watch Set

```text
app/native/sources/transcriber-cli/folders-command.swift
app/native/sources/transcriber-cli/cli.swift
```
<!-- /ANCHOR:watch-set -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

REQ ids run in one sequence across the P0 and P1 tables.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|---|---|---|
| REQ-001 | Every command changes exactly what it names and answers with the state before and after. | Tests per command pass |
| REQ-002 | A delete without the confirmation changes nothing and lists the meetings and subfolders that would move. | A test compares the store before and after |
| REQ-003 | A confirmed delete never deletes a meeting. | A test counts the meetings |
| REQ-004 | An unknown id, a cycle, an empty name and a double name under one parent are refused with a reason. | Refusal tests pass |
| REQ-005 | An open app shows the change and never loses one of its own. | Relay and order tests pass |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|---|---|---|
| REQ-006 | A rename that breaks a filing rule warns. | A test with made-up rules |
| REQ-007 | Skill, `AGENTS.md`, catalog, playbook and changelog say the same. | All checkers print `violations=0` |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The new suite and the present folder, speaker and dictionary suites print `issues 0`.
- **SC-002**: Each command runs once on a made-up library, never on the real one.
- **SC-003**: The operator asks a session for a folder and it appears in the open app.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|---|---|---|---|
| Dependency | An installed app version that hears the notice | An older app shows the change after a restart | The answer says so |
| Risk | Two writers on one database | Medium | The store waits for its lock, and every change is one transaction |
| Risk | The app saves its own settings over a new order | Medium | Read back, write once more, then fail loudly, as the dictionary commands do |
<!-- /ANCHOR:risks -->

---


---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS

### Performance

- **NFR-P01**: A command answers within a second on the real size of a library.

### Security

- **NFR-S01**: No answer prints `config.json`, a key or a transcript.

### Reliability

- **NFR-R01**: Every write keeps a dated backup first: the settings file for the order, the folder rows for a folder change.
<!-- /ANCHOR:nfr -->

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- A folder moved to its present parent changes nothing and says so.
- A list of meetings with one unknown id changes none of them.
- A database with a broken tree still lists every folder.
- A folder without a place in the order stands last, by its id, as in the app.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|---|---|---|
| Scope | 14/25 | Commands, notice and rules |
| Risk | 14/25 | Writes while the app is open |
| Research | 3/20 | The dictionary commands show the pattern |
| **Total** | **31/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- None. The operator answered all four on 2026-12-25.
<!-- /ANCHOR:questions -->

---
