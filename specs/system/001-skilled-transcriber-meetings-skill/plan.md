---
title: "Implementation Plan: Skilled Transcriber Meetings system and operator skill"
description: "Build a private system folder modelled on HolyArrs NAS, with one standalone operator skill that reads Skilled Transcriber through its CLI and database, files meetings with a guarded script, and writes recaps from a read-only collector."
trigger_phrases:
  - "Skilled Transcriber meetings skill plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Skilled Transcriber Meetings system and operator skill

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Markdown skill docs, bash and Python 3 (standard library only) |
| **Framework** | Skilled `sk-create-skill` standalone skill shape, mirrored from `sk-holyarrs-nas` |
| **Storage** | Skilled Transcriber's `~/Library/Application Support/Skilled Transcriber/transcriber.db` (SQLite) and `config.json`, read through `transcriber-cli` where it can |
| **Testing** | `validate_skill_package.py --strict`, the scripts run against the live library, a manual testing playbook |

### Overview
The system folder copies the HolyArrs NAS layout: an `AGENTS.md` entry point, an operator guide, a private context folder and a local spec track. The skill routes each request to one reference, reads Skilled Transcriber through `transcriber-cli`, and uses three scripts for the work the CLI cannot do: a status check, a meeting collector for recaps and a guarded folder move.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `validate_skill_package.py sk-cli-skilled-transcriber --strict` prints `PASS (exit 0)` and `validate.sh <packet> --strict` prints `RESULT: PASSED`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Routed reference skill.

### Key Components
- **`SKILL.md` and `ROUTER.md`**: the workflow, the rules and the intent-to-reference map.
- **`scripts/status.sh`**: read-only check of the app, CLI, database, folders and templates; without it a session cannot tell a healthy library from a broken one without reading the database by hand.
- **`scripts/collect_meetings.py`**: read-only digest of a date range; without it each recap re-derives the SQL for folders and people.
- **`scripts/move_meetings.py`**: the only folder write; the CLI has no folder command, and a hand-written UPDATE while the app runs can be lost.

### Data Flow
A request routes to a reference. Reads go through `transcriber-cli` or the read-only collector. A note rewrite goes through `transcriber-cli meetings update-notes`. A folder move goes through `move_meetings.py`, which checks the app is closed, backs up the database, updates `folder_id`, and is followed by relaunching Skilled Transcriber and reading the result back through the CLI.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. Setup creates the private folder, its git-ignore entry and this packet. Implementation writes the system docs, the skill, its three scripts and its asset snapshots. Verification runs the scripts against the live library, the two strict validators and an independent DeepSeek review.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Script argument handling and refusals: Skilled Transcriber running, unknown folder, unknown id | bash, python3, a copy of the database under `scratch/` |
| Integration | `status.sh`, `collect_meetings.py` and a move on a database copy | the live library and `transcriber-cli` |
| Manual | The playbook scenarios: status, recap, filing, action items | a fresh session in the folder |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Skilled Transcriber 0.8.6 and its bundled `transcriber-cli` | External | Green | No reads or note writes; the skill reports it and stops |
| `sqlite3` and `python3` from macOS | External | Green | No collector or move; reads fall back to the CLI |
| `vibe` 3.1.2 with the `deepseek-flash` row | External | Green | No independent review; recorded as a deviation |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a script corrupts or loses a folder assignment, or the folder leaks into the AI Systems repository.
- **Procedure**: quit Skilled Transcriber and copy the dated `transcriber-backup-*.db` over `transcriber.db`; remove the `.gitignore` line and the folder to undo the system itself.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Gate 3 answer: new private system | Implementation |
| Implementation | The folder and packet exist | Verification |
| Verification | All files written | Closing the packet |
<!-- /ANCHOR:phase-deps -->

---
