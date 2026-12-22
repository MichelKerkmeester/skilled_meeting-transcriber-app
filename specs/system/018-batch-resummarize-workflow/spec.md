---
title: "Feature Specification: Skilled Transcriber batch resummarize workflow"
description: "Add a reusable skill workflow and helper for re-summarizing many meeting summaries from updated Meeting and Daily templates with target discovery, validation, backups, apply, template metadata update and re-export."
trigger_phrases:
  - "batch resummarize workflow"
  - "Skilled Transcriber batch resummarize"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Skilled Transcriber batch resummarize workflow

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
| **Branch** | `scaffold/018-batch-resummarize-workflow` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The skill documented single-meeting review but had no reusable workflow or helper for replacing many existing summaries after a template change. Each batch run required rebuilding target discovery, template mapping, prompt parity, backups, validation and metadata updates by hand.

### Purpose
Add `scripts/resummarize_meetings.py`, `references/batch-resummarize.md`, the `RESUMMARIZE` route, tests, catalog and playbook coverage so a future session can run the bulk workflow safely and repeatably.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ python3 -I scripts/resummarize_meetings.py --list --exclude <id>
target_count=173
daily= 93
meeting= 80
$ python3 -m unittest discover -s tests
Ran 16 tests in 0.003s
OK
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Add a deterministic helper with `--list`, `--generate`, `--validate`, `--apply-notes` and `--apply-templates` modes, `--exclude`, batch slicing, configurable engine/model and `--dry-run`.
- Align the helper with the sk-code-skilled Python standards: type hints, docstrings, named constants and specific exception handling.
- Add a reference documenting approvals, template mapping, subagent content-blind batches, backups, rollback, canonical render, re-export and verification, following the sk-create-skill reference template.
- Add a `RESUMMARIZE` router intent, SKILL/AGENTS/SKILL-keyword routing updates, a feature catalog entry, NOTE-004, README/scripts README/references README updates, unit tests, changelog 1.1.6.0 and history record.

### Out of Scope
- Changing the live meeting summaries in this change.
- Changing the template prompts or fixing the skill folder name mismatch.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `scripts/resummarize_meetings.py` | Create | Batch helper |
| `tests/test_resummarize_meetings.py` | Create | Synthetic unit tests |
| `references/batch-resummarize.md` | Create | Workflow reference |
| `ROUTER.md`, `SKILL.md`, `AGENTS.md` | Modify | Route, keyword metadata and request registry |
| `README.md`, `references/README.md`, `scripts/README.md` | Modify | Public overview, reference index and script inventory |
| `feature-catalog/`, `manual-testing-playbook/` | Create, Modify | Catalog entry, NOTE-004 and indexes |
| `changelog/`, `references/history-and-open-items.md` | Modify, Create | Release notes and history |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance criteria |
|----|-------------|---------------------|
| REQ-001 | Helper handles target discovery, mapping, generation, validation, apply and metadata update | `python3 -I scripts/resummarize_meetings.py --list --exclude <id>` prints 173/93/80; tests pass |
| REQ-002 | Workflow documents operator approvals, backups, rollback and re-export | `references/batch-resummarize.md` covers all steps and commands |
| REQ-003 | Routing and docs expose the new workflow | `ROUTER.md` contains `RESUMMARIZE` intent and maps it to the reference; SKILL/AGENTS route it; NOTE-004 and catalog entry exist |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance criteria |
|----|-------------|---------------------|
| REQ-004 | Unit tests cover target filtering, mapping, participants, validation and instructions | `python3 -m unittest discover -s tests` passes 16 tests |
| REQ-005 | Changelog, README and history record the release | `check_changelog_shape.py` passes; history has 2026-12-15 line; validator strict passes |
| REQ-006 | Helper follows sk-code-skilled Python standards | All functions have type hints, docstrings, named constants and specific exception handling; no lines over 120 columns outside the header |
| REQ-007 | Reference, catalog, playbook and routing surfaces pass sk-doc validation | `validate_document.py` with explicit types reports 0 issues; `ROUTER.md` bullet keywords match `INTENT_SIGNALS`; SKILL keyword comment carries resummarize phrases |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `python3 -m unittest discover -s tests` passes and `--list --exclude <id>` prints `target_count=173`, `daily= 93`, `meeting= 80`.
- **SC-002**: `validate.sh specs/system/018-batch-resummarize-workflow --strict` prints `RESULT: PASSED` and changelog shape check reports `fail=0`.
- **SC-003**: `validate_document.py --type reference references/batch-resummarize.md`, `--type feature_catalog`, `--type playbook_feature`, `--type changelog`, `--type skill`, `--type skill_router`, and `--type readme` on the READMEs all report 0 issues.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Alternate provider use could conflict with the meeting-content boundary | High | Reference requires explicit operator yes and records the approved model; script never prints meeting content. |
| Risk | Duplicated prompt text can drift from the app source | Med | Reference tells a session to check the app summary source before a batch; script follows the installed app's prompt structure. |
| Risk | Template metadata update requires the app closed | Med | Script refuses while Skilled Transcriber runs, backs up the database and checks integrity. |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- None blocking. The skill folder-name mismatch reported by `validate_skill_package.py` is pre-existing and outside this change.
<!-- /ANCHOR:questions -->
