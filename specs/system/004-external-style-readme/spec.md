---
title: "Feature Specification: Skilled Transcriber external-style README"
description: "The Skilled Transcriber Meetings README becomes a front page in the style of the public Product Owner, Prompt Improver and Media Editor repositories, written so it names no person, meeting or folder of the operator's."
trigger_phrases:
  - "Skilled Transcriber external-style readme"
  - "Skilled Transcriber public readme"
importance_tier: "normal"
contextType: "documentation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Skilled Transcriber external-style README

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P2 |
| **Status** | Complete |
| **Created** | 2026-12-02 |
| **Branch** | none (private folder, local git with no commits) |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The Skilled Transcriber Meetings README is a skill README for the operator. Product Owner, Prompt Improver and Media Editor each open on a public front page: badges, a pitch, what's inside, quick start, how it works, FAQ and troubleshooting. On 2026-12-02 the operator chose to prepare Skilled Transcriber Meetings for a public repository, with publishing held back until the private files are split out.

### Purpose
The README reads like the other three front pages and is safe to show anyone: it names no team member, email address, meeting, folder or company of the operator's.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ grep -nE '^## ' README.md   (before)
## 1. OVERVIEW
## 2. QUICK START
...
## 8. RELATED DOCUMENTS
No badges. The overview names the operator, the company, the import source and the meeting count.

$ grep -nE '^## ' "Media Editor/README.md"
## 1. 📝 SUMMARY
## 2. 🎁 WHAT YOU GET
...
## 15. 📚 RELATED DOCUMENTS
Three badges and a coffee link above the first section.
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Rewrite `README.md` as a front page in the layout of the three public READMEs, with badges for the repository `MichelKerkmeester/meeting-transcription-agent-cli-skill`.
- A section that names what a new user replaces: the filing rules, the hook's title rules, the template and vocabulary snapshots and the template check in `status.sh`.
- One bullet in `changelog/v1.1.2.0.md`.
- On the operator's request of 2026-12-02: remove the home folder path from `AGENTS.md`, rewrite every spec doc so it names no meeting title, meeting id, team member or transcript quote, and move the packets' scratch copies of old references to the git-ignored `context/spec-scratch/`.
- On the operator's choice of 2026-12-02: split `specs/` like Media Editor, with `specs/personal/` git-ignored and `specs/system/` tracked. After the operator renamed this folder to `Skilled Transcriber Meeting Transcriptions`, update the AI Systems `.gitignore` line, the path in `USER-GUIDE.md`, and the hook and export paths in Skilled Transcriber's settings once Skilled Transcriber is closed.
- Link the Skilled Transcriber repository in the README and add an install step taken from its README.

### Out of Scope
- Publishing, a remote, a commit, a `LICENSE` file or a change to the `AGENTS.md` rule that keeps the folder private.
- Removing private names from the references, scripts, specs, catalog and playbook. That split comes before any publish.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `README.md` | Rewrite | Public-style front page |
| `changelog/v1.1.2.0.md` | Modify | One release bullet |
| `AGENTS.md` | Modify | The spec tooling line names no home folder |
| `.gitignore`, `specs/personal/README.md`, `specs/personal/z_archive/README.md`, four `.gitkeep` files | Modify, Create | The personal and system spec split |
| AI Systems `.gitignore`, `USER-GUIDE.md` | Modify | The renamed folder |
| `specs/system/**` | Modify | Meeting details replaced with generic wording, scratch copies moved out |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | The README names no person, email address, meeting, folder or company of the operator's | A scan for the team's names, `@`, the company name, `Biscotti`, the folder names and meeting ids finds nothing |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-002 | The README follows the front-page layout of the three public READMEs | Badges, numbered emoji sections from Overview to Related Documents, `validate_document.py` reports no error |
| REQ-003 | Every command and path in the README exists | Each script's `--help` runs and each linked file resolves |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `validate_document.py README.md` exits 0 with no error.
- **SC-002**: The privacy scan of `README.md` prints no match.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | The badges point at a repository that does not exist yet | Low | They show "repo not found" until the repository is created under that name |
| Risk | The README links into files that still hold private names | Med | Nothing is published. The split is listed as the step before publishing |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- None. The repository name is a proposal the operator can change before publishing.
<!-- /ANCHOR:questions -->

---
