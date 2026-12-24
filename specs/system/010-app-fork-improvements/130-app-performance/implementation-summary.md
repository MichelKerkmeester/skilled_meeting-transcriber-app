---
title: "Implementation Summary: App performance"
description: "State of the packet: the performance budget is written for the tree of packet 129 and has not run there."
trigger_phrases:
  - "app performance summary"
  - "app performance state"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/130-app-performance"
    last_updated_at: "2026-12-22T21:00:00Z"
    last_updated_by: "performance-builder"
    recent_action: "Moved the budget to the counters of the merged tree, parsed only"
    next_safe_action: "Build the merged tree, run the budget and record every stored value"
    blockers:
      - "No build of the merged tree yet"
    key_files:
      - "slices.md"
      - "app/native/tests/transcriber-tests/performance-budget-tests.swift"
    completion_pct: 40
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary: App performance

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 130-app-performance |
| **Completed** | Not completed. Nothing of the merged tree is compiled or measured |
| **Level** | 2 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

**Slice 0.** `PerformanceBudgetTests` measures an invented library in a process of its own and stands in the gate list. It reads the counters of this tree. `PerformanceCounters` got the name `globalSearch` and a second scope for the main thread.

The test keeps the library connection open, as the app does in `start()`, which the budget never calls. Without that every read would open its own connection. It also fails when the counters count nothing for its library, so a limit of 0 cannot pass by mistake.

A limit is an upper bound, which an action that does nothing also passes. Each step that opens a page, goes back or types a letter therefore checks that the app was not there before the action and is there after it. The two steps with a refresh limit need exactly one refresh in every repeat.

A new step scrolls the list by 600 points in each repeat, the test PF-08 names.

**Slice 1, PF-01.** `MeetingPlaybackModel.tick()` returns early when nothing plays and the playhead has not moved. Two tests hold it.

**Slice 3, a missing test.** `unfinishedResumeKeepsRecordingOfPass` takes a waiting automatic pass through a resume that fails. The pass keeps to its own recording (PF-07 and PF-09).

**PF-12, PF-04 and PF-15** came with slices K, B and C of packet 129. Insights shows the saved figures first, the list measures its columns once per change of its rows, and the transcript is built on the first visit of its tab. The budget holds the last two with a counter each.

### Limits

| Count | Limit | Item |
|-------|-------|------|
| Refreshes, go to Meetings and back to the list | Exactly 1 | PF-10 |
| Connections, go to Meetings, open a folder and a subfolder, unchanged refresh, a letter in the list search | 0 | PF-03 |
| Global searches on the main thread | 0 | Already so |
| Announcements while paused | 0 | PF-01 |
| Width measurements, arrow key | 0, written and not run | PF-04 |
| List drawings, unchanged refresh and at rest | 0, written and not run | PF-02 |
| Transcript builds on a page that opens on its notes | 0, written and not run | PF-15 |

### Stored instructions, record again on the merged tree

In millions, until the page is drawn: go to Meetings 1800, open a folder 1111, open a subfolder 1588, back to the list 1786, open a middle meeting 908, open the longest meeting 1085, a letter in the list search 94, a letter in global search 2.7, an arrow key 386, an unchanged refresh 498, the list at rest 1.3 per second, a paused recording 1.1 per second. The scroll of the list has no value, so it is printed and not judged.

All come from `w130` at the landing head `82c81d69`, before packets 120 to 129 and before PF-02 and PF-03. "Back to the list" was taken from a return to a subfolder.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The budget was written first on `w130` and run without PF-01 to show that it sees the paused redraw. PF-01 and its tests followed there.

A rule of 2026-12-22 then ended every build and test in a lane. After it, a review led to two repairs of the budget test. It sets its zoom and view in the argument domain of its own process, not in the shared preferences, and the step "back to the list" starts from All meetings. Both are parsed, not compiled and not run. A stand-alone program of a few lines showed that a value set in that domain is read back and not stored.

The budget then moved to the tree of packet 129, which already had a counters file with another interface. That file stayed, and the test was written to it.

A second review found that "back to the list" passed when Back did nothing. The check read only the folder location, which an open meeting does not change. The repair went into the shared step, so the other steps are held to it as well.

The three speed branches then joined the tree that also holds the release and the page slices. Every Back walks the page history there, so the budget calls `stepPage(forward: false)`. The memory loop shows the list before its first meeting, because Back would otherwise return to the paused recording.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| The budget measures in a process of its own | Figures of one process hold the work of all its suites (ADR-001) |
| Counts stand at their goal | PF-03 and PF-10 are in the tree (ADR-002) |
| No limit without a counter | A limit that nothing counts would always pass |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| `PerformanceBudgetTests` in its present version | Not compiled, not run |
| `swiftc -frontend -parse` on the six Swift files | No message |
| A small program with the counters file alone | A search from another thread counts once, one from the main thread counts in both scopes |
| A small program with the shape of the shared step | A Back that does nothing stops the first repeat, and a missing reset does too |
| First version on `w130`, PF-01 line removed | 4 issues, the paused recording announced 20 times and took 136.8 M per second |
| First version on `w130` with PF-01 | 3 of 5 asked runs passed, 1.1 M per second. The fourth was ended before it finished, the fifth did not start |
| Full gate | Not run |
| Pictures | None drawn. No page changes its look |
| `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `convention_check.py`, `check_notice_lines.py` | 0 violations each |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. Every stored instruction value is older than this tree and is recorded again on it. Until then a pass or a failure on instructions says little.
2. The instruction values hold for this machine and toolchain.
3. Pointer movement, the graphics processor and the installed app are not measured.
4. With one kept connection, a step that reads the library still opens none. The limit on the list search therefore no longer shows that typing reads nothing.
5. The budget never opens Insights, so it would not show that the saved figures stopped coming first (T013).
6. A home of its own does not move the preferences. The measuring process reads the shared domain of the test host, under its own zoom and view. The test writes neither there. App code that runs inside it can still write other keys to that domain, as in any test of the app.
7. The README picture check reports the index as older than the app code, as it did before this part.
<!-- /ANCHOR:limitations -->
