---
title: "Decision Record: Phase 26: conversion-install"
description: "The whole-app comparison also names the later approved changes, so its criterion is superseded by one that names them."
trigger_phrases:
  - "conversion install decision record"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/026-conversion-install"
    last_updated_at: "2026-12-09T02:40:00Z"
    last_updated_by: "implement-session"
    recent_action: "Recorded the comparison criterion change"
    next_safe_action: "The operator confirms or reverses ADR-001"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "implement-026-conversion-install"
      parent_session_id: null
    completion_pct: 60
    open_questions: []
    answered_questions: []
---
# Decision Record: Phase 26: conversion-install

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:adr-001 -->
## ADR-001: The comparison criterion names the later approved changes

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-09 |
| **Deciders** | The implementing session, as recommended, under the operator's overnight instruction. The operator may reverse it |

---

<!-- ANCHOR:adr-001-context -->
### Context

REQ-001 and AC-001 say the comparison from the last generated commit to `HEAD` names only the two `Package.swift` files. The plan was written on 2026-12-06, before phases 021, 028 and 029 and before the gate stability fix. On 2026-12-09 the comparison also named two test files with a logic difference, five documents or config files with changed bytes, 15 files only in the old tree and 19 only in the new one.

### Constraints

- Decision D1 of the goal: this phase changes no file of the app tree
- Every difference must be traced to a change that was approved, or the file goes back to its owning phase
<!-- /ANCHOR:adr-001-context -->

---

<!-- ANCHOR:adr-001-decision -->
### Decision

**We chose**: supersede AC-001 with AC-010, which accepts the two manifests and, besides them, only differences that were each traced to an approved change and proven to be of that kind.

**How it works**: `scratch/whole-app.txt` lists every line of the comparison with its reason. The two test files are `ForkQueryPlanTests.swift`, whose built file name follows the rename of phase 015, and `FeedbackCaptureTranscriptTests.swift`, whose test was fixed in `cf5d8a6` on the operator's answer. The documents and the Xcode project changed in folder path spellings only. The 15 old files are upstream CI and agent files on the remove list, and the 19 new ones are READMEs.
<!-- /ANCHOR:adr-001-decision -->

---

<!-- ANCHOR:adr-001-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Supersede with a criterion that names the traced changes** | Honest about what the tool printed. No app file changes | The operator did not see it before it was written | 8/10 |
| Mark AC-001 met | Short | False: the tool names more than the two files | 1/10 |
| Leave AC-001 unmet and send the files back to their phases | Strict | The changes are approved ones, so there is nothing to undo | 3/10 |

**Why this one**: It keeps the proof exact without reverting approved work.
<!-- /ANCHOR:adr-001-alternatives -->

---

<!-- ANCHOR:adr-001-consequences -->
### Consequences

**What improves**:
- The record says what the comparison really printed and why each line is there

**What it costs**:
- The goal's first completion criterion stays unticked, because the goal is frozen. Mitigation: the goal log names this record

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A real logic change hides among the traced lines | H | Each line was checked on its own: the two test files compare as equal once their one approved change is applied |
<!-- /ANCHOR:adr-001-consequences -->

---

<!-- ANCHOR:adr-001-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | AC-001 cannot be met as worded after phases 021, 028 and the test fix |
| 2 | **Beyond Local Maxima?** | PASS | Three options above |
| 3 | **Sufficient?** | PASS | One criterion replaced, nothing else |
| 4 | **Fits Goal?** | PASS | The goal asks to prove the conversion changed no logic, and the trace does that |
| 5 | **Open Horizons?** | PASS | A later run names the same traced files, and anything new stands out |
<!-- /ANCHOR:adr-001-five-checks -->

---

<!-- ANCHOR:adr-001-impl -->
### Implementation

**What changes**:
- `acceptance-criteria.md`: AC-001 becomes Superseded by ADR-001, AC-010 is added

**How to roll back**: set AC-001 back to Unmet and remove AC-010 and this record.
<!-- /ANCHOR:adr-001-impl -->
<!-- /ANCHOR:adr-001 -->
