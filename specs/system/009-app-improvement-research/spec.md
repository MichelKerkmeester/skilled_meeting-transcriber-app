---
title: "Feature Specification: Skilled Transcriber app improvement research"
description: "Research packet that ranks fork-patch and upstream-issue ideas for the Skilled Transcriber macOS app by value against patch size."
trigger_phrases:
  - "app improvement research"
  - "Skilled Transcriber app improvement research"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Skilled Transcriber app improvement research

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA
<!-- FILL: Fill every row: level, priority, status, date and branch. Use the real branch name. GOOD: Priority P1. Status Draft. Branch `feat/rotate-logs-keep`. WEAK: Priority TBD. Status maybe. -->

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P2 |
| **Status** | Draft |
| **Created** | 2026-12-04 |
| **Branch** | `scaffold/009-app-improvement-research` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE
<!-- FILL: State the problem in two sentences: what breaks, and for whom. GOOD: The rotate-logs script never deletes old archives, so a host that copies `logs/archive` fills its disk. WEAK: The script has issues with output. -->

### Problem Statement
The fork carries few patches and nobody has ranked what else in the Skilled Transcriber app is worth patching. Candidate fixes sit across detection, transcription, summaries, vocabulary, hooks, search and the CLI, and some are already tracked upstream.

### Purpose
A ranked list of ideas, each with value, patch size, risk, upstream status and file:line evidence.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
<!-- FILL: Run the command this change affects and paste the command and its verbatim output. Quote every number the spec states about current behavior from this block. Write `N/A:` and a reason when no command applies. GOOD: `bash scripts/rotate-logs.sh` with 10 archives, then `ls logs/archive | wc -l` prints 10. WEAK: The script deletes old logs. -->
```text
N/A: research packet. Its evidence is the iteration files under research/lineages/.
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE
<!-- FILL: List three to five things this change does, each starting with a verb. Before you list a new file, module, option, layer or dependency, name what fails today without it, or drop it. GOOD: Add a `--keep <n>` option that deletes all but the newest n archives in `logs/archive/`. WEAK: Update the script and docs. -->

### In Scope
- Read the transcriber-app source and upstream public issues and PRs.
- Rank improvement ideas for the fork patch set or an upstream issue.
- Record the evidence in research/research.md.

### Out of Scope
- Writing any patch - this packet only reports findings.
- Reading meeting content or app data - private to the operator.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| research/research.md | Create | Synthesis of both lineages |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
<!-- FILL: Write one testable requirement per row. Name the exact command or output. GOOD: With 10 archives, `bash scripts/rotate-logs.sh --keep 3` exits 0 and `ls logs/archive | wc -l` prints 3. WEAK: The option should work well. -->
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | Each idea carries value, size, risk, upstream status and file:line | `research/research.md` section 3 holds a row per idea |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-002 | No private data is read | The iteration files cite only transcriber-app paths and upstream issues |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA
<!-- FILL: Write one measurable outcome per line. A command can prove it. GOOD: With 10 archives in `logs/archive`, `bash scripts/rotate-logs.sh --keep 3` leaves 3. WEAK: The feature is successful. -->

- **SC-001**: Two lineages finish 20 iterations each with no failed iteration.
- **SC-002**: research/research.md ranks at most 15 ideas.
<!-- BEGIN GENERATED: deep-research/spec-findings -->
Findings from research/research.md (40 iterations, two lineages):

- Fork patch 1: harden `MeetingHookRunner.swift` (exit status race, log rotation, richer payload).
- Fork patch 2: dictionary slider and model clamp mismatch plus import diagnostics.
- Upstream issues: search phrase handling, template export and import, CLI meetings search, folder list ordering, summary output language.
- Do not patch: speaker work, mid-word splits and other items upstream already tracks.
<!-- END GENERATED: deep-research/spec-findings -->
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES
<!-- FILL: Name one dependency and one risk. Give each a concrete mitigation. GOOD: A script that reads `--keep` with no value could delete every archive. Mitigation: reject a missing value with exit 2 and test it. WEAK: There may be some risk. -->

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | GitHub via gh | Upstream status unknown | Mark status UNKNOWN |
| Risk | Lineage anchors drift from source | Med | Re-read an anchor before writing a patch |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS
<!-- FILL: Write each open question as one line. Write `None` when nothing blocks. GOOD: Does a missing `--keep` value delete every archive? Decision: no, a missing value exits 2. WEAK: Edge cases are unclear. -->

- None blocking.
<!-- /ANCHOR:questions -->

---


