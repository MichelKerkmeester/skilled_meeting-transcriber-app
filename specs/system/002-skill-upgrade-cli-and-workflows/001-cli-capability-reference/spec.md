---
title: "Feature Specification: Phase 1: cli-capability-reference"
description: "The skill's system map names nine of the twenty transcriber-cli commands and none of the transcribe options that matter for improving meetings. This phase adds one reference with every command, flag, model and limit, loaded on demand."
trigger_phrases:
  - "cli capability reference"
  - "phase 1 cli capability reference"
  - "Skilled Transcriber cli capabilities"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 1: cli-capability-reference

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
| **Phase** | 1 of 3 |
| **Predecessor** | None |
| **Successor** | 002-transcript-summary-improvement |
| **Handoff Criteria** | `references/cli-capabilities.md` exists and `ROUTER.md` routes CLI requests to it |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 1** of the Skilled Transcriber skill upgrade: CLI capabilities and improvement workflows specification.

**Scope Boundary**: The CLI reference and its routing. Workflows that use the CLI belong to phases 2 and 3.

**Dependencies**:
- The installed `transcriber-cli` (Skilled Transcriber 0.8.6) and its `spec` output, the authority over any document.
- Skilled Transcriber's own `transcriber-agent` skill and `cli-contract.md` in the Skilled Transcriber repository.

**Deliverables**:
- `references/cli-capabilities.md`, a CLI section in `references/system-map.md` that points to it, and a `CLI` intent in `ROUTER.md`.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
`references/system-map.md` names nine of the twenty commands `transcriber-cli spec` prints, and its `transcribe` row shows neither `--model` nor `--dictionary`. A session therefore cannot tell that it may re-transcribe a saved recording with any of 24 local models, apply the custom vocabulary to the result, read Skilled Transcriber's built-in templates, or which commands this setup must not run.

### Purpose
One reference tells an agent every CLI capability, its output contract, its risk and whether this setup allows it.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ transcriber-cli spec | python3 -c "...len(commands)"
20
$ grep -oE "transcriber-cli [a-z-]+( [a-z-]+)?" references/system-map.md | sort -u
transcriber-cli history sample
transcriber-cli info
transcriber-cli meetings get
transcriber-cli meetings list
transcriber-cli meetings update-notes
transcriber-cli skills get
transcriber-cli skills list
transcriber-cli spec
transcriber-cli transcribe
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Create `references/cli-capabilities.md`: all 20 commands with usage, the JSON envelope and error fields, the 24 transcription models, both dictionary formats, and an allowed, ask-first or off verdict per command.
- Replace the CLI table in `references/system-map.md` §5 with the everyday commands and a pointer to the new reference.
- Add a `CLI` intent to `ROUTER.md` and the new reference to `SKILL.md` §7.

### Out of Scope
- Workflows that use these commands - phases 2 and 3 own them.
- Running `model-terms medasr --accept`, `--save-meeting` or `--summarize` - each needs the operator's yes.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `references/cli-capabilities.md` | Create | The CLI contract for agents |
| `references/system-map.md` | Modify | §5 keeps the everyday commands and points to the reference |
| `ROUTER.md` | Modify | `CLI` intent and resource map entry |
| `SKILL.md` | Modify | Reference list and workflow step 3 |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | The reference names every command the installed CLI prints | Each of the 20 `name` values from `transcriber-cli spec` appears in `references/cli-capabilities.md` |
| REQ-002 | Each command carries a verdict for this setup: allowed, ask first, or off | `rg -c 'Off by decision' references/cli-capabilities.md` prints at least 1 and the Time Turner and captures rows say off |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-003 | The router sends CLI questions to the reference | `rg -n 'cli-capabilities.md' ROUTER.md` prints a line |
| REQ-004 | The reference lists the 24 transcription models the installed `transcribe --help` names | A script comparing the help text with the reference prints `missing: []` |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: A check over `transcriber-cli spec` names no command missing from `references/cli-capabilities.md`.
- **SC-002**: `validate_skill_package.py --strict` still passes with the new reference in place.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | The installed CLI version | A later Skilled Transcriber release adds or renames commands | The reference says `transcriber-cli spec` is the authority and records the version it was checked against |
| Risk | An agent runs `--summarize` and sends a transcript to the summary backend unasked | Med | Mark it ask first and name the data it sends |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- None
<!-- /ANCHOR:questions -->

---
