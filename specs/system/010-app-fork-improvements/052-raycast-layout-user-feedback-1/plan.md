---
title: "Implementation Plan: Phase 52: raycast-layout-user-feedback-1"
description: "How the four user requests are built in the Raycast language: reuse the meeting page renderer and the Meetings list pieces, add no new search variant, keep color to the mapping ledger, then tests, before and after renders, records and the patch."
trigger_phrases:
  - "raycast layout user feedback plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 52: raycast-layout-user-feedback-1

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS 14.2, Swift Testing |
| **Clone** | `~/transcriber-recovery/052` at `d81a564`; `~/transcriber-recovery/052-work/base` is a clean worktree for the baseline and the patch check |
| **Cache** | `~/Library/Caches/transcriber-fork-recovery-052`, seeded from the 049 SwiftPM cache |
| **Work folder** | `~/transcriber-recovery/052-work`: scripts, gate, render and build logs, the before and after renders and the side-by-side images |
| **Testing** | The gate (`TEST_FILTERS` of `scripts/fork.sh`), `fork.sh build`, the catalog, playbook and convention checkers, the screenshot render and set check |

### Overview
There is no mockup, so every value comes from the Raycast Style Reference, the mapping ledger or a piece that already landed. The pane reuses `MeetingNotesView`; the column reuses the Meetings search bar, `TranscriberListRow`, `TranscriberListSectionHeader` and the day groups; the player takes the primary button style and the scope chip; the People heroes use the raised well, the hairline and the top highlight of the list pieces. Color stays inside the ledger: Info Blue for played media and the filled play button, recorded as a new row of the ledger at the review's and coordinator's call, amber only for the "needs input" eyebrow, no coral.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Gate baseline at `d81a564` from the coordinator (the work began on `4391285`, 2078 tests in 191 suites): 2099 tests in 194 suites
- [x] Checker baseline from a clean worktree: anchors 42, playbook 0, convention 21 and 0
- [x] Plan and the four open choices approved by the coordinator

### Definition of Done
- [x] The gate passes twice from the final tree
- [x] `fork.sh build` prints `ok`
- [x] Checkers at the baseline
- [x] Each change rendered before and after and viewed
- [x] `scratch/052.patch` applies on `d81a564`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `MeetingsDetailPane`: pinned facts, then `MeetingNotesView(alignsToPageEdge: true, compact: true)` filling the rest; `notesMarkdown`, `peopleNames`, `displayName`, `peopleSummary`.
- `MeetingNotesView.compact` and `quoteContent(from:)`; `MeetingNotesRhythm.compactListLeadingInset`, `quoteBarWidth`, `quoteTextInset`.
- `MeetingsColumn` and `MeetingsColumnLogic` in `meetings-column.swift`; `MeetingsView` wraps the open meeting in the column, a hairline and the page, with its own key monitor for the three column keys and `@AppStorage("meetings_column_hidden")`.
- `MeetingPlayerLayout` and `RecordingWaveformView` (now internal, with `duration` and `presetHover`) in `meeting-recording-player-view.swift`.
- `PeopleListLogic.sections` puts unnamed first; `PeopleListLogic.Hero`, `hero(for:...)`, `mostHeard`; `PeopleSectionHero` in `people-view.swift`.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Setup
Clone, cache, before render, checker baseline, Style Reference and mapping ledger read, plan approved.

### Phase 2: Build and records
Pane, column, player, People; tests; catalog, playbook and user guide; screenshots.

### Phase 3: Verify and hand back
Gate twice, build, checkers, after render and side-by-side images, packet docs, patch with `git apply --check`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- Pane: the whole notes come through uncut with their markdown, the transcript fallback, two names and a count, an address read as a name, and the edges that stay as written.
- Notes: a quote line, a bare `>`, a greater-than sign inside text, the compact inset.
- Column: its keys are free in the app menu and on the page, held Command routes them while a notes editor keeps them, the steps at both ends, the narrow-page and stored-hidden rules.
- Player: played split at the playhead, pointer clamp, time words including a non-finite value.
- People: unnamed first, hero words and counts, the truncated count, the person heard most and its tie.
- The full gate twice with a delta against the baseline.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- None beyond the base commit. No worker agents were used.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is applied to main. If the patch is applied and must be undone, `git apply -R scratch/052.patch` restores `d81a564`. The one new stored value, `meetings_column_hidden`, is ignored once the code is gone.
<!-- /ANCHOR:rollback -->
