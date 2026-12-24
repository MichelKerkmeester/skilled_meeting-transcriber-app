---
title: "Implementation Plan: App performance"
description: "Measure first, then repair in slices with one owner per file."
trigger_phrases:
  - "app performance plan"
  - "performance order of slices"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: App performance

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift with SwiftUI and AppKit on macOS |
| **Framework** | The app's observable page state and SQLite store |
| **Storage** | No database change in this part |
| **Testing** | Swift Testing, with a budget suite that measures in a process of its own |

### Overview

Slice 0 puts counts and instruction values into the gate, so each item shows its effect. Slice 1 stops the redraw of a paused recording. The later slices follow section 2 of `slices.md`.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- [x] The causes are measured and checked
- [x] This part touches no app file beside the counters and one line in the search worker

### Definition of Done

- [ ] All acceptance criteria met
- [ ] One full gate passes with the budget in it, on the merged tree
- [x] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

Count in the app, judge in a test. The app only adds to numbers in debug builds.

### Key Components

- **PerformanceCounters**: a count per name and scope. The scope is the path of the library, so suites side by side stay apart. A search counts a second time in a scope for the main thread.
- **PerformanceBudgetTests**: the gate's test starts the same test bundle once more with only this suite and a temporary home folder, then reads the `BUDGET` lines of that process. That process keeps the library connection open, as the app does at start.
- **Fixture**: 210 invented meetings, 11 folders of which four are subfolders, one transcript of 100,000 characters, a silent recording, zoom 150 and a window of 2160 by 1269 points that is never ordered in.

### Data Flow

Each step resets, settles, acts, draws and reads instructions. Counts are read again after the page has come to rest. The step for PF-08 scrolls the list by 600 points in each repeat.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

| Slice | Items | State |
|-------|-------|-------|
| 0 | Budget and counters | Written, not compiled and not run in this form |
| 1 | PF-01 | Written, not compiled and not run on this tree |
| 2 | PF-03, PF-13, PF-12 | Written in packet 129, not measured |
| 3 | PF-02, PF-10, PF-07, PF-06, PF-11 first half, PF-14 first step, PF-09 | Written in packet 129, not measured |
| 4 | PF-04, PF-08 | Written in packet 129, not measured |
| 5 | PF-05, PF-11 second half | Open |
| 6 | PF-15 | Written in packet 129, not measured |

PF-06 needs PF-02 and PF-03. Slices 4 to 6 and PF-12 land before stage 2 of packet 129, or go to the owners that packet names.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Paused, seek, end and rewind of the player | Swift Testing |
| Budget | Counts, instructions and memory of the common steps | `PerformanceBudgetTests` |
| Manual | The clicks that still feel slow | The operator, after an install |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| A build of the merged tree | Internal | Red | No value can be recorded |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: the budget fails without a change in the app's work, or playback stops updating.
- **Procedure**: revert the commits found by the packet's `Spec:` trailer. No stored format changes.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Slice 0 | None | The judging of every later slice |
| Slice 1 | None | None |
| Slices 2 to 6 | None | Close |
<!-- /ANCHOR:phase-deps -->

---

<!-- ANCHOR:effort -->
## L2: EFFORT ESTIMATION

Sizes stand with each item in `slices.md`.
<!-- /ANCHOR:effort -->

---

<!-- ANCHOR:enhanced-rollback -->
## L2: ENHANCED ROLLBACK

The budget suite is taken out by removing its line from the gate list. PF-01 is one line and reverts alone.
<!-- /ANCHOR:enhanced-rollback -->
