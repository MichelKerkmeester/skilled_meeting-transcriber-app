---
title: "Feature Specification: Phase 3: vocabulary-folder-improvement"
description: "The vocabulary reference implies custom words fix meeting transcripts, which they do not, and nothing reviews the folder tree as a whole. This phase corrects the vocabulary scope, adds a review workflow with a key-free helper script, adds a folder structure review and wires the release."
trigger_phrases:
  - "vocabulary folder improvement"
  - "phase 3 vocabulary folder improvement"
  - "Skilled Transcriber vocabulary review"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 3: vocabulary-folder-improvement

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1 |
| **Status** | Complete |
| **Created** | 2026-12-01 |
| **Branch** | none (private folder, local git with no commits) |
| **Parent Spec** | ../spec.md |
| **Phase** | 3 of 3 |
| **Predecessor** | 002-transcript-summary-improvement |
| **Successor** | None |
| **Handoff Criteria** | Skill package validator passes and the release note names version 1.1.2.0 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 3** of the Skilled Transcriber skill upgrade: CLI capabilities and improvement workflows specification.

**Scope Boundary**: Vocabulary and folder structure workflows, the helper script, and the release wiring for all three phases (catalog, playbook, changelog, guide, manifest).

**Dependencies**:
- Phases 1 and 2, whose references the catalog, playbook and changelog describe.
- `config.json` `custom_words`, read through the script only; the file also holds API keys.

**Deliverables**:
- `scripts/vocabulary.py`, a corrected and extended `references/templates-and-vocabulary.md`, a structure review in `references/filing.md`, catalog and playbook entries, the 1.1.2.0 changelog, guide updates and a regenerated leaf manifest.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
`references/templates-and-vocabulary.md` line 68 says custom words "affect new transcriptions only", which a reader takes to include meetings. Five recent meetings still hold a misheard form of the operator's name 28 times although the vocabulary maps it to the right name, and upstream issue #414 confirms the dictionary applies to dictation, not meeting transcription. Separately, filing only places single meetings by rule; nothing checks whether the tree itself still fits: empty folders, overfull folders, recurring titles without a rule.

### Purpose
A session can find vocabulary misses across meetings, propose entries safely, and review the folder tree against the rules, with the real reach of custom words stated plainly.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ grep -n "affect new transcriptions" references/templates-and-vocabulary.md
68:The 34 entries are in [`../assets/config-snapshot/custom-words.json`](../assets/config-snapshot/custom-words.json). Add one the same way as a template change, with a new UUID, then update the snapshot. Custom words affect new transcriptions only; they do not rewrite past transcripts.
$ ls scripts/
collect_meetings.py
move_meetings.py
status.sh
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Add `scripts/vocabulary.py` with `export`, which writes a portable dictionary without any key, and `scan`, which counts each entry's misheard form across meetings.
- Correct the vocabulary scope and add the review workflow in `references/templates-and-vocabulary.md`.
- Add a folder structure review to `references/filing.md`.
- Add catalog entries, playbook scenarios, the 1.1.2.0 changelog, and update `README.md`, `USER-GUIDE.md`, the history file and the leaf manifest.

### Out of Scope
- Adding or changing vocabulary entries or folders - the workflows propose; the operator approves and the app owns folders.
- A post-meeting hook that applies the dictionary - open item 4 is still the operator's decision.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `scripts/vocabulary.py` | Create | Key-free dictionary export and mishearing scan |
| `references/templates-and-vocabulary.md` | Modify | Scope corrected, review workflow |
| `references/filing.md` | Modify | Folder structure review |
| `ROUTER.md`, `SKILL.md` | Modify | Keywords and references for both reviews |
| `feature-catalog/`, `manual-testing-playbook/` | Create/Modify | Entries and scenarios for the new features |
| `changelog/v1.1.2.0.md`, `SKILL.md` version, `README.md`, `USER-GUIDE.md` | Create/Modify | Release note and guides |
| `references/history-and-open-items.md` | Modify | Timeline line and the dictionary finding |
| `leaf-manifest.json`, `leaf-aliases.json` | Modify | Regenerated |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | `vocabulary.py export` writes only `word`, `replacement` and `matching_threshold` | The exported file's keys are exactly those three and `grep -ciE 'api|key|token'` on it prints 0 |
| REQ-002 | `vocabulary.py scan` reads the database read-only and reports misheard forms per meeting | On 2026-11-29 to 2026-12-01 it reports the misheard name 28 times across 5 meetings |
| REQ-003 | The vocabulary reference states that custom words do not reach meeting transcripts | `rg -n '#414' references/templates-and-vocabulary.md` prints a line and line 68's claim is gone |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-004 | The folder structure review exists and names the operator as the one who creates folders | `rg -n 'STRUCTURE REVIEW' references/filing.md` prints a line |
| REQ-005 | The skill package validator passes after the release wiring | `validate_skill_package.py --strict` exits 0 |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `scan` reproduces the 28 misheard-name hits the before-state count found.
- **SC-002**: `validate_skill_package.py --strict` exits 0 and `status.sh` exits 0 with no `FAIL` line.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | `config.json` shape | A Skilled Transcriber update renames `custom_words` | `export` exits 2 with a named error when the key is missing |
| Risk | The script prints or copies an API key | High | It reads one named key and writes three named fields; a test greps the output |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- None
<!-- /ANCHOR:questions -->

---
