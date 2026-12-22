---
title: "Feature Specification: Competitor idea designs for the Skilled Transcriber fork"
description: "Research packet that turns thirteen unplanned competitor ideas into concrete Skilled Transcriber fork-patch or skill-change designs, ranked by value against effort."
trigger_phrases:
  - "competitor idea designs"
  - "competitor idea designs for the Skilled Transcriber fork"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Competitor idea designs for the Skilled Transcriber fork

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
| **Created** | 2026-12-05 |
| **Branch** | `scaffold/012-competitor-idea-designs` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE
<!-- FILL: State the problem in two sentences: what breaks, and for whom. GOOD: The rotate-logs script never deletes old archives, so a host that copies `logs/archive` fills its disk. WEAK: The script has issues with output. -->

### Problem Statement
The competitor research in `specs/system/014-competitor-research` ranked fifteen ideas, and thirteen of them are neither planned in packet 010 nor designed anywhere. Nobody has said which Skilled Transcriber source site each idea would touch, what the patch would look like, what it would cost to keep across a repin or which competitor code it may legally learn from.

### Purpose
One ranked set of concrete designs, each with exact source sites, types, data flow, competitor evidence, licence route, test plan, effort, phase interaction and repin risk, so the next packet to plan is chosen from evidence.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
<!-- FILL: Run the command this change affects and paste the command and its verbatim output. Quote every number the spec states about current behavior from this block. Write `N/A:` and a reason when no command applies. GOOD: `bash scripts/rotate-logs.sh` with 10 archives, then `ls logs/archive | wc -l` prints 10. WEAK: The script deletes old logs. -->
```text
N/A: research packet. Its evidence is the lineage iteration files under research/lineages/ and the synthesis in research/research.md.
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE
<!-- FILL: List three to five things this change does, each starting with a verb. Before you list a new file, module, option, layer or dependency, name what fails today without it, or drop it. GOOD: Add a `--keep <n>` option that deletes all but the newest n archives in `logs/archive/`. WEAK: Update the script and docs. -->

### In Scope
- Design thirteen ideas (numbered 2, 3, 5 to 15 in the competitor research) as fork patches or skill changes, each against the committed source with fork patches 0001 to 0008 applied.
- Cite the competitor code each design learns from with file and line, and state the licence route for it.
- Rank the designs by value against effort and name which to plan next.
- Record where the executors disagreed.

### Out of Scope
- Writing any patch or skill change. This packet only designs.
- Custom words in meetings, the Whisper vocabulary hint and the dictionary UI. Packet 010 already plans them.
- Copying Shiyin (AGPL) or Biscotti (PolyForm) code. Both are design reference only.
- Reading meeting content or app data. Those stay private to the operator.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| research/research.md | Create | Synthesis of all four lineages |
| research/lineages/ | Create | One folder per lineage with iteration files and deltas |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
<!-- FILL: Write one testable requirement per row. Name the exact command or output. GOOD: With 10 archives, `bash scripts/rotate-logs.sh --keep 3` exits 0 and `ls logs/archive | wc -l` prints 3. WEAK: The option should work well. -->
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | Each of the thirteen ideas has a design with Skilled Transcriber source sites as file and line, types and functions, data flow, test plan, effort, phase interaction and repin risk. | `rg -o 'SOURCE: ' research/research.md | wc -l` prints a count above 60 and each idea has its own heading. |
| REQ-002 | Every competitor code citation names its clone path, line and licence route. Shiyin and Biscotti are marked design reference only. | `rg -n 'AGPL|PolyForm' research/research.md` shows each as design reference only and no ported code from either. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-003 | The synthesis ranks all thirteen ideas by value against effort and names the ones to plan next. | `research/research.md` holds one ranked table with thirteen rows and a section that names the next packets. |
| REQ-004 | The synthesis records where the executors disagreed. | `research/research.md` holds a disagreement section that names the lineage labels. |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA
<!-- FILL: Write one measurable outcome per line. A command can prove it. GOOD: With 10 archives in `logs/archive`, `bash scripts/rotate-logs.sh --keep 3` leaves 3. WEAK: The feature is successful. -->

- **SC-001**: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/012-competitor-idea-designs --strict` prints `RESULT: PASSED`.
- **SC-002**: `research/research.md` exists and holds a design, a ranking and a disagreement section for the thirteen ideas.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES
<!-- FILL: Name one dependency and one risk. Give each a concrete mitigation. GOOD: A script that reads `--keep` with no value could delete every archive. Mitigation: reject a missing value with exit 2 and test it. WEAK: There may be some risk. -->

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | LLM Gateway credit for the two `cli-pi` lineages | High: a billing error can return empty text with exit 0 | Read the iteration files, treat an empty or truncated one as failed and rerun the remaining iterations on `cli-mistral-vibe`. |
| Risk | A cited line number drifts while patch 0009 and phase 007 edit `transcriber-app/` | Med: a design points at the wrong line | Read the committed tree with `git show HEAD:<path>` and check each tag before synthesis. |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS
<!-- FILL: Write each open question as one line. Write `None` when nothing blocks. GOOD: Does a missing `--keep` value delete every archive? Decision: no, a missing value exits 2. WEAK: Edge cases are unclear. -->

- Which design does the operator want planned first? Decision: the synthesis recommends it and the operator confirms.

<!-- BEGIN GENERATED: deep-research/spec-findings -->
Abridged from `research/research.md`. The synthesis ranks all thirteen ideas and recommends this order:
- Plan first: one skill change with ideas 3 and 6, the MCP script of idea 11 and a recipe form of idea 15.
- Then a fork patch for idea 2, a fork patch for idea 7 and one planning pass for ideas 8 and 9.
- Hold ideas 5, 12 and 13 until the operator settles the speaker route.
<!-- END GENERATED: deep-research/spec-findings -->
<!-- /ANCHOR:questions -->

---
