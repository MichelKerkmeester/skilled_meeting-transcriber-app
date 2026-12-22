---
title: "Feature Specification: Generic identity cleanup"
description: "Replace organization names, operator names, branded fixtures and personal paths across the public Skilled Transcriber skill repository with generic wording, local settings and neutral examples."
trigger_phrases:
  - "generic identity cleanup"
  - "repository name cleanup"
  - "generic operator wording"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Generic identity cleanup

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
The public skill repository still named the operator and one organization in instruction prose, examples, vocabulary snapshots, filing rules, test fixtures, paths and tracked spec records. External readers saw organization-specific and personal identifiers where generic wording or machine-local settings work.

### Purpose
Keep the operator unnamed in instructions as "the operator", replace organization-specific labels and examples with neutral placeholders, read local folder choices from `local-settings.json`, and use home-relative paths in docs and `$HOME` in workflow scripts.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ python3 -m unittest discover -s tests
Ran 16 tests in 0.003s
OK
$ bash scripts/status.sh
ok    templates: Meeting,Daily; default Meeting; summaries via claude_code
$ python3 -I scripts/resummarize_meetings.py --list --exclude 183
target_count=173
daily= 93
meeting= 80
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Replace operator-name prose with "the operator" in instructions, references, playbooks and history.
- Replace organization-specific labels, vocabulary examples, test fixtures and historical mirror names with neutral placeholders and generic wording.
- Move filing rule 9's folder name into the git-ignored `local-settings.json` under `company_folder` or `TRANSCRIBER_COMPANY_FOLDER`.
- Replace absolute personal home paths in tracked docs with `~` and in workflow scripts with `$HOME`-derived values.
- Update changelog, history and this packet.

### Out of Scope
- Renaming the live library folder, live custom words or installed app links.
- Rewriting git history.
- Removing copyright, license, repository URL or external handle identifiers.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `AGENTS.md`, `SKILL.md`, `USER-GUIDE.md`, `references/`, `feature-catalog/`, `manual-testing-playbook/` | Modify | Generic operator and example wording |
| `scripts/file_new_meeting.py`, `local-settings.json` | Modify | Rule 9 folder configurable locally |
| `assets/config-snapshot/custom-words.json`, `assets/config-snapshot/README.md` | Modify | Neutral example vocabulary snapshot |
| `specs/system/` historical packets, `specs/system/020-generic-identity-cleanup/` | Modify, Create | Generic mirror names, fixtures, paths and cleanup record |
| `transcriber-app/native/tests/transcriber-tests/dictionary-browser-tests.swift` | Modify | Neutral test fixture |
| `references/history-and-open-items.md`, `changelog/` | Modify, Create | Timeline and release record |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance criteria |
|----|-------------|---------------------|
| REQ-001 | No organization-name mentions remain in tracked files | Tracked scan for the old organization name returns no matches |
| REQ-002 | Operator-name prose is generic | Operator instructions and examples say "the operator"; only legal copyright and external URL identifiers keep the personal name |
| REQ-003 | Examples, fixtures and paths are neutral | Snapshots, specs and workflow scripts use neutral fixtures and home-relative or `$HOME` paths |
| REQ-004 | Live filing behavior stays intact | `company_folder` local setting preserves rule 9; synthetic mandatory and monthly titles resolve to rule 9 |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance criteria |
|----|-------------|---------------------|
| REQ-005 | Skill checks stay green | 16 unit tests pass; `status.sh` exits 0; list and validate counts hold |
| REQ-006 | Docs and packets validate | Typed doc checks, changelog shape and packet 020 strict validation pass |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: Tracked scan for the old organization name returns 0 matches; operator-name hits are limited to legal copyright and external URLs.
- **SC-002**: `python3 -m unittest discover -s tests` passes 16 tests; `status.sh` exits 0; `resummarize_meetings.py --list --exclude 183` prints 173/93/80.
- **SC-003**: Packet 020 strict validates `RESULT: PASSED`; changelog shape check reports `fail=0`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Genericizing rule 9 folder name breaks live hook filing | Medium | Read `company_folder` from `local-settings.json` and keep existing live value |
| Risk | Fixture renaming changes sort order | Low | Use replacement words with the same alphabetical position and matching assertions |
| Risk | Bulk path replacement breaks scripts | Low | Use `$HOME` template expressions in JS and check `node-check.sh` and file checks |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- None blocking. Legal copyright, repository URLs, external handles and live library folder names stay as they are because they are identity or functional data.
<!-- /ANCHOR:questions -->
