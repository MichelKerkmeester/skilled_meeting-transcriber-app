---
title: "Feature Specification: Generic meeting template names"
description: "Rename the two branded meeting templates to the generic names Meeting and Daily across the public skill repository, config snapshot, scripts, tests, live Skilled Transcriber metadata and exports."
trigger_phrases:
  - "generic template names"
  - "meeting template rename"
  - "daily template rename"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Generic meeting template names

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1 |
| **Status** | Complete |
| **Created** | 2026-12-15 |
| **Branch** | `main` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The public skill repository named its meeting templates after one organization, so external readers saw branded template names in docs, scripts, snapshot data and test fixtures. The names also appeared in the live Skilled Transcriber config, meeting metadata and exported notes.

### Purpose
Use the generic template names **Meeting** (default) and **Daily** everywhere, with the skill scripts, status check, router signals, docs, snapshot and live library matching the same names.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ python3 -I scripts/resummarize_meetings.py --list --exclude 183
target_count=173
daily= 93
meeting= 80
$ python3 -m unittest discover -s tests
Ran 16 tests in 0.003s
OK
$ bash scripts/status.sh
ok    templates: Meeting,Daily; default Meeting; summaries via claude_code
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Rename the template names to **Meeting** and **Daily** in the config snapshot, references, feature catalog, playbook, changelog, README files and tracked spec packets.
- Rename script constants, docstrings, display keys and test fixtures from the old branded names to generic names.
- Update the router and skill keyword signals to use `meeting template` and `daily template`.
- Rename the live Skilled Transcriber custom template names and stored meeting template names with Skilled Transcriber closed after config and database backups.
- Refresh the notes exports so the Template header uses the generic names.

### Out of Scope
- Changing template prompts, icons, ids or default template selection.
- Renaming the operator's folders, custom words or other library data.
- Committing or pushing the change to the public repository without the operator's go-ahead.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `scripts/render_summary.py`, `scripts/resummarize_meetings.py`, `scripts/status.sh`, `scripts/collect_meetings.py` | Modify | Generic template names, constants, mapping and checks |
| `assets/config-snapshot/meeting-templates.json`, `assets/config-snapshot/README.md` | Modify | Snapshot template names and description |
| `references/`, `feature-catalog/`, `manual-testing-playbook/`, `README.md`, `USER-GUIDE.md`, `AGENTS.md`, `SKILL.md`, `ROUTER.md` | Modify | Generic names, routing signals and docs |
| `changelog/v1.1.5.0.md`, `changelog/v1.1.6.0.md`, `changelog/v1.1.7.0.md`, `changelog/README.md` | Create, Modify | Historical wording and release note |
| `tests/test_render_summary.py`, `tests/test_resummarize_meetings.py` | Modify | Generic fixtures and test names |
| `specs/system/017-summary-template-format/`, `specs/system/018-batch-resummarize-workflow/`, `specs/system/019-generic-template-names/`, `specs/system/010-app-fork-improvements/033-ui-references/ui-improvements-plan.md` | Create, Modify | Packet records and historical plan wording |
| Skilled Transcriber live config, `transcriber.db` and `meeting-notes/` | Modify | Renamed template metadata and refreshed exports, with backups |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance criteria |
|----|-------------|---------------------|
| REQ-001 | Generic names replace branded names in the skill and public docs | `git grep` finds no branded template names, identifiers or output keys |
| REQ-002 | Scripts and tests use the generic names | 16 unit tests pass; `--list --exclude 183` prints 173/93/80; `--validate` reports `bad=0` |
| REQ-003 | Live Skilled Transcriber metadata matches the snapshot | Config and database counts show Meeting 88 and Daily 93; `status.sh` exits 0 |
| REQ-004 | Exports and history use the generic names | Notes exports have generic Template headers; history records the rename and backups |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance criteria |
|----|-------------|---------------------|
| REQ-005 | Docs and packets validate | Typed `validate_document.py` checks report 0 issues; packets 017, 018 and 019 pass strict validation; changelog shape passes |
| REQ-006 | Router keyword parity is preserved | ROUTER bullets equal `INTENT_SIGNALS` keywords |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `python3 -m unittest discover -s tests` passes 16 tests and `--list --exclude 183` prints `target_count=173`, `daily= 93`, `meeting= 80`.
- **SC-002**: `bash scripts/status.sh` exits 0 and prints `templates: Meeting,Daily; default Meeting; summaries via claude_code`.
- **SC-003**: `git grep` finds no branded template names in tracked files; packet 019 strict validation prints `RESULT: PASSED`; changelog shape check reports `fail=0`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Live config or database rename could leave old template metadata | Medium | Back up both, update in one closed-app transaction, read back counts and run `status.sh` |
| Risk | Existing exports keep old Template labels | Low | Refresh exports with `export_notes.py --all`; leave the pre-existing unmatched file untouched |
| Risk | Router keywords and docs drift | Low | Keep ROUTER bullets equal to machine keywords and run typed doc validation |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- None blocking. The pre-existing `validate_skill_package.py` folder-name mismatch remains outside this change.
<!-- /ANCHOR:questions -->
