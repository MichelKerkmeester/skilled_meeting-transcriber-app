---
title: "Feature Specification: Graph loop for iterative Skilled Transcriber UI and UX improvement"
description: "The open Raycast UI and UX items of the Skilled Transcriber fork are worked by in-session agents with no bound, no shared verdict rule and no record. This packet holds a /deep:loop graph that iterates each item with an Opus medium designer and an Opus high reviewer until it lands, then audits the whole app."
trigger_phrases:
  - "ui ux improvement loop"
  - "graph loop for iterative Skilled Transcriber ui and ux"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Graph loop for iterative Skilled Transcriber UI and UX improvement

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Superseded: closed on 2026-12-18 in the recD lane, the build, refine and review lane convention of the parent goal replaced the node-rotation loop and produced the packets it planned, the helper scripts are retired, nothing is restarted |
| **Created** | 2026-12-12 |
| **Branch** | Built against the nested repo main of 2026-12-12. Tracked in the fresh public history since `6ebeae95` |
| **Closure** | 2026-12-18, recD lane, operator decision: close as superseded. The loop never started. The vehicle was replaced first by the parent Wednesday-queue loop and then by the 2026-12-17 UI wave amendment, which retired the loop and bound packets 087 to 108 (`specs/system/010-app-fork-improvements/goal.md:133`), under the lane convention of parent decision D10 (`specs/system/010-app-fork-improvements/goal.md:54`, amended at `:132`) and the worker rule at `specs/system/010-app-fork-improvements/wednesday-queue.md:54`. The convention produced the packets this loop planned: 050-raycast-layout-chat, 052-raycast-layout-user-feedback-1, 053-raycast-background-tint, 054-raycast-shared-search, 055-raycast-dictionary-list, 056-raycast-models-list, 057-raycast-shortcuts-table, 058-transcriber-cli-ui-inspection and 060-changelog-tracking all exist under `specs/system/010-app-fork-improvements/`, and the node areas were later rebuilt on purpose by 088-dictionary-inline-fields, 089-people-inline-fields and 093-settings-modal. The helper scripts `scripts/node-check.sh`, `scripts/next-meeting-done-check.sh` and `scripts/workflows/node-rotation.js` are marked retired in their headers (ADR-003). The `nodes/` folders and the `.skilled` runner are absent at HEAD and are not restored (ADR-004). The ADRs sit in `decision-record.md` and the operator items in `implementation-summary.md` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Eight Raycast UI and UX items (050, 052 to 058) were worked by in-session Opus medium agents that end with their session. Nothing bounds how often a design goes back and forth, nothing records each review verdict, and nothing checks the whole app against the mockups once every item lands.

### Purpose
A bounded `/deep:loop` graph, with one child loop per item, drives each item from design through Opus high review to landing, and closes only when every review says land as is and a whole-app audit finds no gap above minor.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ git -C "AI Systems/Skilled Transcriber Meeting Transcriptions" log origin/main --oneline -2
85782c0 feat(transcriber-app): give Chat a searchable index with full-width rows
40385e5 feat(transcriber-app): give Settings and Models a Raycast section list and form rows
$ bash .../059-ui-ux-improvement-loop/scripts/node-check.sh design-done 050
OK: 050 had already landed as 85782c0 when the loop took it over
$ bash .../059-ui-ux-improvement-loop/scripts/node-check.sh design-done 052
FAIL: child loop for 052 is not done and the node has not landed
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Declare the graph loop in `goal.md` and `loop.md`: 20 items over nodes 050, 052, 053, 054, 055, 056, 057, 058, 060, the real-window checks and the final audit.
- Declare one rotation child loop per node under `nodes/`, capped at 4 rotations, and one for the final audit, capped at 3.
- Add `scripts/node-check.sh`, the verify command every item runs.

### Out of Scope
- Starting the loop, dispatching designers, building or landing - the operator starts the loop.
- Editing tracked files of the nested repo or the other node packets - each node's designer owns its own packet.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `goal.md` | Create | Loop row (graph) and the frozen loop decisions |
| `loop.md` | Create | The 20 graph items with dependencies and verify commands |
| `nodes/*/goal.md`, `nodes/*/loop.md` | Create | Child rotation loops: seed, review, design; audit, fix |
| `scripts/node-check.sh` | Create | Verify subcommands for seed, review, design, design-done, land, real-window checks, audit, audit fix |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | `loop.cjs check` prints `"ok":true,"shape":"graph"` for this packet and `"ok":true,"shape":"rotation"` for every folder under `nodes/`. |
| REQ-002 | Every verify command exits nonzero on the untouched seed state, so no item can be recorded verified before its work exists. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-003 | The graph edges match the requested order: tint after 050 and 052 land, search after the tint lands, 055 to 057 after the search lands, real-window checks after all lands, final audit last. |
| REQ-004 | Only the design reviewer and the final audit use Opus high; every other worker is Opus medium. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `loop.cjs status` on this packet prints `"stop":"done"` with 20 of 20 items done.
- **SC-002**: The final audit's last note reads `GAPS blocker=0 major=0`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | 058 `transcriber-cli ui` | Real-window checks cannot run without it | 058 starts at once and the real-window item waits for its land |
| Risk | In-session agents land nodes while the loop starts | Duplicate landing | Design items pass on an already-landed commit; land items need only the land note |
| Risk | A verify runs longer than the runner's 120 s ceiling | Item failed on timeout | Verifies read logs and git state only; builds and gates run in the executors |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: Each verify finishes inside the runner's 120 s ceiling; it runs no build and no test suite.

### Security
- **NFR-S01**: No verify reads `meeting-notes/`, `local-settings.json`, `config.json` or `~/Library/Application Support/Skilled Transcriber`.

### Reliability
- **NFR-R01**: A verify writes no file, so rerunning it changes nothing.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: a node with no notes yet fails its verify with the missing note named.
- Maximum input: a node that never converges stops its child loop at 4 rotations (capped) and the graph stops blocked on it.
- Failure path: a gate log that failed passes only when every failed suite passed in its `-flakes` rerun log.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 12/25 | One graph, ten child loops, one 300-line helper |
| Risk | 10/25 | Writes only the git-ignored packet; landing runs later under the loop |
| Research | 8/20 | Loop contract and runner semantics for rotation and graph shapes |
| **Total** | **30/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- None. Execution mode is `:auto`, chosen by the operator (goal.md D10).
<!-- /ANCHOR:questions -->

---
