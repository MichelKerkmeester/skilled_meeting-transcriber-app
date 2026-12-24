---
title: "Feature Specification: Phase 132: research-app-speed-and-memory"
description: "Deep research of 24 December 2026 into slow window resizing, memory that stays or grows, energy use, and whether any part of the app would gain from Rust."
trigger_phrases:
  - "research app speed and memory"
  - "phase 132 research app speed and memory"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 132: research-app-speed-and-memory

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1 |
| **Status** | Complete |
| **Created** | 2026-12-24 |
| **Branch** | `op-perf-research` |
| **Parent Spec** | ../spec.md |
| **Phase** | 132 of 132 |
| **Predecessor** | 131-remove-board |
| **Successor** | None |
| **Handoff Criteria** | `research/research.md` ranks the repairs with file, line, effort and proof, ready to become tasks of packet 130 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 132** of the app fork improvements packet. It is research only.

**Scope Boundary**: reading the app code, one saved sample of the installed app and public documentation. No app code changes, no build, no test run and no reading of the data of the running app.

**Dependencies**:
- Packet `130-app-performance`, whose items PF-01 to PF-16 are not proposed again

**Deliverables**:
- `research/research.md` with ranked findings, the state of each memory suspicion and a yes or no on Rust per part
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The operator reports that the app still feels slow and laggy when the window is resized, and asked for memory leaks to be found, for the best speed, and whether parts should be rebuilt in Rust. Packet 130 made common clicks cheaper but never measured a changing window width, the peak of memory or the background work.

### Purpose
Know which causes in the code explain the lag, the memory and the background load, in which order to repair them, and which measurement proves each repair.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ sed -n '17,19p' live-1.txt
Physical footprint:         347.1M
Physical footprint (peak):  1.1G
Main thread of the sample: 2934 samples, 1873 of them waiting, 604 in layout
Log of 24 December 10:59: meeting detection held up 7.7 s, 6.1 s of it in the browser read, at a load of 217
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Trace what runs on each step of a window resize, on start-up and on navigation
- Follow each object, timer, observer, cache, buffer and model to the line that ends it
- Read the background detection, the calendar, the database and the transcription work
- Judge Rust per part against what Swift, Accelerate, Metal and Core ML already give

### Out of Scope
- Changing app code - the repairs become tasks of packet 130
- Measuring the running app - the brief forbids it, so each speed claim names the measurement that settles it

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `132-research-app-speed-and-memory/research/` | Create | The state of the research run and `research.md` |
<!-- /ANCHOR:scope -->

---

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | The run uses at most 30 iterations and only the model `mistral-5-flash` | `ls research/lineages/*/iterations/*.md` lists at most 30 files |
| REQ-002 | Each finding names file and line, and each claim without a measurement is marked as a hypothesis | `rg -c "HYPOTHESIS" research/research.md` prints a count above zero |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-003 | `research.md` answers Rust with yes or no per part | `rg -n "Rust" research/research.md` finds the table |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `research/research.md` stands on disk with the records of its 30 iterations
- **SC-002**: The ten strongest findings each name a repair, an effort and a proof
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | The Mistral sign-in of the machine | A lineage stops when it expires | Resume the lineage from its saved state with `--only-lineage` |
| Risk | A finding rests on reading code, not on a measurement | A repair could gain less than expected | Each finding names the measurement to take first |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- How long does one width step of the window take on each main page? Packet 130 has no step for it yet.
- What is the memory footprint during and after the end of a long meeting?

<!-- BEGIN GENERATED: deep-research/spec-findings -->
### Research Findings

- The main view stores its own size on each resize step and describes the window twice.
- The Meetings page repeats work that does not depend on the width, and can read the database on each step.
- The end of a meeting can load a whole recording into memory. No leak is proven.
- Browser reads skip their pause on each app switch and each minute, and one path has no time limit.
- Rust is not advised for any part.

Source: `research/research.md`, 30 iterations, stopped at the limit.
<!-- END GENERATED: deep-research/spec-findings -->
<!-- /ANCHOR:questions -->

---


