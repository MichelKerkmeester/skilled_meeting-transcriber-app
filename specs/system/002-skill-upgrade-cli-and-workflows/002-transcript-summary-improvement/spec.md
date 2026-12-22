---
title: "Feature Specification: Phase 2: transcript-summary-improvement"
description: "The skill has no procedure for improving a meeting after it is recorded, so speaker names, misheard words and weak summaries are fixed ad hoc. This phase adds one reference with checked workflows for transcripts, speaker names and summaries."
trigger_phrases:
  - "transcript summary improvement"
  - "phase 2 transcript summary improvement"
  - "improve Skilled Transcriber transcript"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 2: transcript-summary-improvement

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
| **Phase** | 2 of 3 |
| **Predecessor** | 001-cli-capability-reference |
| **Successor** | 003-vocabulary-folder-improvement |
| **Handoff Criteria** | `references/improving-meetings.md` exists and `ROUTER.md` routes improvement requests to it |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 2** of the Skilled Transcriber skill upgrade: CLI capabilities and improvement workflows specification.

**Scope Boundary**: Workflows for one meeting's transcript, speaker names and summary. Vocabulary and folders belong to phase 3.

**Dependencies**:
- Phase 1's `references/cli-capabilities.md` for the `transcribe` options the workflows use.
- The `update-notes` write path and the boundary that `raw_transcript` is never edited.

**Deliverables**:
- `references/improving-meetings.md`, an `IMPROVE` intent in `ROUTER.md`, and the skill's workflow and rules updated to reach it.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
On 2026-12-01 a meeting summary named people as "Speaker 2" and "Speaker 3", with a guessed and misspelled name, and the transcript held a misheard form of the operator's name. The fix that session made, naming speakers only where the transcript proves who spoke and writing through `update-notes`, exists only in that conversation. No reference says how to check a transcript's quality, get a cleaner reading copy, compare models or review a summary against its transcript.

### Purpose
Any session can improve one meeting's reading, speaker names and summary through a checked, reversible procedure that leaves the stored transcript untouched.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ ls references/improving-meetings.md
ls: references/improving-meetings.md: No such file or directory
$ grep -c -iE "speaker|re-transcri|reading copy" references/*.md
references/history-and-open-items.md:1
references/data-model.md:1
references/recaps-and-actions.md:0
references/filing.md:0
references/system-map.md:1
references/templates-and-vocabulary.md:0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Create `references/improving-meetings.md` with a quality check, a corrected reading copy through `transcribe --dictionary`, a model comparison on a clip, evidence-based speaker naming and a summary review written through `update-notes`.
- Add an `IMPROVE` intent to `ROUTER.md`.
- Add the reference, its triggers and its rules to `SKILL.md`.

### Out of Scope
- Re-transcribing or re-summarizing a meeting in the app - it replaces the transcript or summary and stays the operator's action.
- Changing the meeting templates - phase 3 and the existing template procedure own config changes.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `references/improving-meetings.md` | Create | Transcript, speaker and summary workflows |
| `ROUTER.md` | Modify | `IMPROVE` intent and resource entry |
| `SKILL.md` | Modify | Triggers, references and rules |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | Every workflow leaves `raw_transcript` unchanged and writes notes only through `update-notes` after saving the original | The reference names the backup step and `rg -n 'raw_transcript' references/improving-meetings.md` shows it is read only |
| REQ-002 | Speaker names follow evidence rules: named only when the transcript ties a line to a person | The reference lists the allowed evidence and the forbidden sources (order, roster, name match) |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-003 | The corrected reading copy command works on a saved recording | Running the documented command on a 70 s clip with the exported dictionary prints the right name where the plain run prints the misheard form |
| REQ-004 | The router sends improvement requests to the reference | "improve the transcript and summary of the weekly sync" selects `references/improving-meetings.md` |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The documented reading-copy command corrects the name mishearing on a real clip from one meeting.
- **SC-002**: The router selects the new reference for an improvement request and the system map for every request.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | `transcriber-cli transcribe` on a saved `.m4a` | Without it there is no reading copy | Fall back to the stored transcript and name the gap |
| Risk | A reading copy written to a shared folder leaks meeting content | High | The workflow writes to `$TMPDIR` and deletes it after use |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- None
<!-- /ANCHOR:questions -->

---
