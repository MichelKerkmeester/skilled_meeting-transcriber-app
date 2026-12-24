---
title: "Feature Specification: App performance"
description: "Make the app answer faster: a performance budget in the gate, a paused recording that costs nothing and fourteen further items."
trigger_phrases:
  - "app performance"
  - "performance budget"
  - "app feels slow"
  - "performance packet"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: App performance

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator request of 2026-12-22 |
| **Status** | In progress. Slice 0 stands on the tree of packet 129, not compiled and not run. Slices 1 to 4 and 6 stand there too, except PF-11 second half. PF-05 and PF-11 second half are open |
| **Created** | 2026-12-22 |
| **Branch** | `speed-Budget`, from `d129-next` at `55f6ae7ea`. The first version was made on `w130`, from the landing head `82c81d69` |
| **Parent** | `specs/system/010-app-fork-improvements` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request

The operator reported that "the transcriber app feels a bit slow" and asked for "better app performance".

### Problem Statement

The app is quiet at rest and feels slow on use. One refresh of the page state runs on nearly every click, note save and setting change. It opens the database about ten times on the main thread and redraws the page even when nothing changed. A meeting with a recording also redraws ten times a second while the recording is paused.

### Purpose

Common clicks do less work, a resting page does none, and a budget in the gate keeps it that way.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Measured with the first version of `PerformanceBudgetTests` on the debug build at the landing head `82c81d69`, paused recording without and with PF-01. The present version has not run:

```text
BUDGET instructions paused recording at rest, per second 136.8
BUDGET count announcements in 20 ticks while paused 20 limit 0
BUDGET instructions paused recording at rest, per second 1.1
BUDGET count announcements in 20 ticks while paused 0 limit 0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- The sixteen items PF-01 to PF-16 of `slices.md`, in its seven slices and its order.
- This part: slice 0, the budget test and the counter it still needed.

### Out of Scope

- Changes to what a recording captures, which model runs or where data goes.
- Parallel analysis of meetings, which the plan measured as no faster.

### Files Changed in This Part

| File | Change |
|------|--------|
| `app/native/sources/transcriber-core/performance-counters.swift` | The name `globalSearch` and a second scope for the main thread. The file itself came with PF-03 |
| `app/native/sources/native-app/global-search-worker.swift` | One line that counts a search |
| `app/native/tests/transcriber-tests/performance-budget-tests.swift` | New: the budget |
| `scripts/gate-config.sh` | The new suite in the gate list |

### Where Each Count Comes From

| Count | Source | State |
|-------|--------|-------|
| Library connections of the main thread | `mainThreadConnection`, scope: the path of the library | Came with PF-03 |
| Refreshes | `libraryRefreshCount` of the controller | Came with PF-10 |
| Global searches, all and on the main thread | `globalSearch`, first line of `searchResponse` | This part |
| Width measurements and list drawings | A counter in the list | Written, not run |
| Transcript builds | A counter in the meeting page | Written, not run |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers

| ID | Requirement |
|----|-------------|
| REQ-001 | The budget runs in the gate on an invented library, fails on a count above its stored value and on instructions 20 percent above it, warns at 10 percent and only prints milliseconds. |
| REQ-002 | A paused recording announces nothing over 20 ticks, and seek, the end of the file and the rewind still work (PF-01). |
| REQ-003 | The budget reads nothing of the person's library or support folder and plays no sound. |

### P1 - Required

| ID | Requirement |
|----|-------------|
| REQ-004 | The budget is steady on a busy machine over five runs. |
| REQ-005 | The items PF-02 to PF-16 are built in later parts, or closed with a reason, each lowering the stored values it names. |

Acceptance criteria live in `acceptance-criteria.md`.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: a paused recording costs at most 20 million instructions per second.
- **SC-002**: the gate passes with the budget in it.
- **SC-003**: every count that today is not at its goal names the item that lowers it.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Other suites run beside the budget in one process | Counts and instructions of others are counted | The test starts the test bundle once more with only this suite |
| Risk | Packets 120 to 129 change the measured pages | Stored values no longer fit at landing | Record the values again at the landed head and name what moved them |
| Risk | A new Xcode or macOS moves the instruction counts | A false failure | Record the values again and say so in the commit |
| Dependency | PF-01 | Without it the limit on a paused recording fails | Both are in this tree |
| Risk | The budget never calls `start()` | Every read opens its own connection and PF-03 seems to do nothing | The test keeps the connection open itself, as the app does at start |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS

- **NFR-P01**: a release build does no counting.
- **NFR-S01**: counters hold numbers only, and fixtures hold invented text only.
<!-- /ANCHOR:nfr -->

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- A seek while paused still moves the playhead on screen.
- Reaching the end stops the player and rewinds it.
- Play at the end starts from the beginning.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

This part is small. The whole packet is Level 2 with one folder and slices, like its neighbour packet 129.
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- Default pending operator: the automatic second pass after a meeting stays on (PF-07 keeps the result readable meanwhile).
- After PF-01 to PF-05 the operator is asked which clicks still feel slow.
<!-- /ANCHOR:questions -->
