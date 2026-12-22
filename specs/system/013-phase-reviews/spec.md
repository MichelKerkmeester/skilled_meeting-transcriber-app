---
title: "Feature Specification: Short deep reviews of each fork improvement phase before its commit"
description: "A phase of the Skilled Transcriber fork improvements ships as a patch with no independent read. A short fan-out deep review before the commit reports its defects as ranked findings."
trigger_phrases:
  - "phase reviews"
  - "short deep reviews of each fork improvement phase"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Short deep reviews of each fork improvement phase before its commit

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1 |
| **Status** | Draft |
| **Created** | 2026-12-05 |
| **Branch** | `main` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Each phase of the Skilled Transcriber fork improvements ends as a patch that only the session which wrote it has read. The operator then answers a commit question on that patch with no second opinion on data loss, concurrency or tests that cannot fail.

### Purpose
Before each phase's commit question, one short fan-out deep review reports the phase's defects as ranked findings, each with a fix proposal, without changing any reviewed file. This packet holds those reviews, and the first one covers phase 007.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ git diff --shortstat -- transcriber-app/native
 2 files changed, 845 insertions(+), 59 deletions(-)
$ wc -l transcriber-app/fork/patches/0009-auto-export-overwrite-and-log-rotation.patch
    1033 transcriber-app/fork/patches/0009-auto-export-overwrite-and-log-rotation.patch
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Review the uncommitted patch `0009-auto-export-overwrite-and-log-rotation.patch` and its changes in `MeetingMarkdownAutoExporter.swift` and `MeetingMarkdownAutoExporterTests.swift`.
- Run one fan-out of two lineages, one `cli-pi` lineage on LLM Gateway and one `cli-mistral-vibe` lineage, three iterations each.
- Write `review/review-report.md` with each finding at P0, P1 or P2, with file:line evidence and a fix proposal.
- Check each reported finding against the working tree before the report ranks it.

### Out of Scope
- Fixing any finding - this run only reports, and the phase 007 packet fixes.
- Packets `011-fork-patch-deep-review` and `012-competitor-idea-designs` - other runs own them.
- Running `fork.sh` or `swift test` in the shared fork cache - another session uses it.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `specs/system/013-phase-reviews/review/` | Create | Deep-review packet: config, state, lineages, report |
| `transcriber-app/native/TranscriberNative/` | None | Review target, read-only |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | The review never modifies a reviewed file, a patch or the fork cache. | `git status --short` before and after the run lists the same paths outside `specs/personal/`. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-002 | Every reported finding carries severity, file:line, the defect and a fix proposal. | Each row of the Active Finding Registry in `review/review-report.md` has all four. |
| REQ-003 | Both lineages run their three iterations, and a failed lineage is rerun on the other executor. | `review/orchestration-summary.json` lists both lineages with three iterations each. |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `review/review-report.md` exists with a verdict and a merged, deduplicated finding list.
- **SC-002**: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/013-phase-reviews --strict` prints `RESULT: PASSED`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | LLM Gateway credit for the `cli-pi` lineage | Med: an exhausted balance fails the lineage | Rerun it on `cli-mistral-vibe` and record the switch |
| Risk | The phase 007 implementer edits the working tree while the review reads it | Med: a line number could drift | Cite lines as the working tree shows them at review time and verify each finding there |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- None.
<!-- /ANCHOR:questions -->

---
