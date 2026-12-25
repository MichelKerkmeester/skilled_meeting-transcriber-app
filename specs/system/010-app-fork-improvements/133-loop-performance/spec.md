---
title: "Feature Specification: Phase 133: loop-performance"
description: "A loop led by one agent that finds, builds, measures and keeps speed and memory repairs of the app until two rounds in a row gain less than the bar."
trigger_phrases:
  - "loop performance"
  - "phase 133 loop performance"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 133: loop-performance

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1 |
| **Status** | In progress. The rounds and their numbers stand in the implementation summary |
| **Created** | 2026-12-24 |
| **Branch** | `perf-loop` |
| **Parent Spec** | ../spec.md |
| **Phase** | 133 of 133 |
| **Predecessor** | 132-research-app-speed-and-memory |
| **Successor** | None |
| **Handoff Criteria** | The loop stands converged, capped or no_progress, `run/report.md` is written and the end measures match the kept gains |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 133** of the app fork improvements packet. It is a loop that runs round after round until it converges.

**Scope Boundary**: the app code under `app/native`. No change the person can see, no push, no install and no other loop.

**Dependencies**:
- Packet `132-research-app-speed-and-memory`, whose ranked findings are the first candidates
- Packet `130-app-performance`, whose items PF-01 to PF-16 are not proposed again

**Deliverables**:
- Repairs kept only when their number moved, each with its before and after in `run/rounds.tsv` and `rounds/<NNN>/result.json`
- `run/report.md` at the end, with a table of before and after per page
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The operator asked for a loop that analyzes, researches and implements further performance improvements of the Skilled Transcriber app on its own, until it can say it has converged. Packet 132 ranked the causes and packet 130 repaired the common clicks, but no round has measured a repair against a base yet.

### Purpose
Find, build, measure and keep speed and memory repairs until two rounds in a row gain less than the bar, and write down what was kept and what was dropped.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
N/A: the base measure has not run yet. The first compile of `perf-loop` runs beside the research of round 1 and no median stands in the measures folder.
<!-- /ANCHOR:measured-behavior -->

---

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- The app code under `app/native`, read, repaired and measured round by round
- Research by workers, with a second look at each finding before it is built
- At most three repairs a round, whose files do not overlap
- A review of each repair, the touched suites, then a measure of ten pages with five runs each

### Out of Scope
- Any change the person can see, hear or do
- A push, an install or the opening of the app
- Other loops, and the files of their open tasks

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `133-loop-performance/` | Create | This packet: spec, plan, tasks, summary and metadata |
| `app/native/` | Modify | One repair at a time, kept only when its number moved |
<!-- /ANCHOR:scope -->

---

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | One agent leads the loop and workers research, build and review | `run/state.json` names the round, the step and the workers |
| REQ-002 | Each finding gets a second look before it is built | The round record names the second look |
| REQ-003 | At most three repairs a round, whose files do not overlap | `rounds/<NNN>/result.json` lists at most three repair ids |
| REQ-004 | Each repair carries a test that fails without it, then a review, the suites and a measure of ten pages with five runs each | The round record names the test, the review and the medians |
| REQ-005 | A repair that does not move its number is taken out again | `result.json` lists it under dropped with the reason |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-006 | The loop ends only when two rounds in a row kept nothing above the bar, which is 5 percent instructions, 10 percent time on a page and 10 percent memory | `run/state.json` says converged and `run/rounds.tsv` shows the two rounds, or the loop stands capped at round 10, which the operator set on 25 December or no_progress after three rounds that failed for a technical reason |
| REQ-007 | The end measures match the kept gains and the report is written | `run/report.md` stands with a before and after per page |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: Two rounds in a row gain less than the bar on every page and on memory
- **SC-002**: No serious finding is open, meaning no leak, no hang and no step that holds the main thread over 250 ms
- **SC-003**: `run/report.md` gives a table of before and after per page, what was dropped and what the operator has to choose
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | The operator records | No compile and no test while recording | `bin/wait-rec.sh` runs before each compile and test run |
| Risk | A finding of packet 132 is repaired already | A repair could do nothing | Check each finding against the code first |
| Risk | A kept repair slows another page | The gain is not real | Keep a repair only when no other page got worse |
| Dependency | The Vibe command line with a valid sign-in | A worker stops at a usage limit | Wait 20 minutes and try again |
| Risk | The design loop works beside this loop | Two loops could edit one file | Leave out the files of its open tasks |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- Which findings of round 1 hold up against the code as it is now?
- What does the base measure print for the ten pages?
- Which repair of round 1 moves its number beyond the spread?
<!-- /ANCHOR:questions -->

---
