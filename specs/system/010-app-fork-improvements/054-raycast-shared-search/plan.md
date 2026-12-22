---
title: "Implementation Plan: Phase 54: raycast-shared-search"
description: "How search becomes consistent: one shared bar view, match counts and sentence excerpts read from the FTS5 index once per search, a sort in the scope chip, and the global search panel as a fading overlay, then tests, renders, records and the patch."
trigger_phrases:
  - "raycast shared search plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 54: raycast-shared-search

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI, AppKit and SQLite FTS5 on macOS, Swift Testing |
| **Clone** | `~/transcriber-recovery/054`, started at `d81a564` and rebased onto `e04239f`, then `b659f56` and then `9d42410` |
| **Cache** | `~/Library/Caches/transcriber-fork-recovery-054`, seeded from the 055 SwiftPM cache (matching `Package.resolved`) |
| **Work folder** | `~/transcriber-recovery/054-work`: helper scripts, logs, before and after renders, comparison images, the loop gate logs |
| **Testing** | The gate (`TEST_FILTERS` of `scripts/fork.sh`), `fork.sh build`, the catalog, playbook and convention checkers, the screenshot render |

### Overview
The approved mockup (`search.html`) gives the panel numbers: `.dim` black at 60 percent, `.float` 620 points wide, 70 points from the top, a 14 point radius, a `0 30px 80px` shadow at 90 percent and the inset top highlight. The bar numbers come from the landed shared pieces: `.transcriberField(chrome: .bare)` with the magnifying glass at 14 points, `.transcriberListSearchBar()` and `TranscriberScopeChipLabel` with `.transcriberScopeChip()`.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Checker baseline from a clean export of `9d42410`: anchors 7, playbook 0, convention 21 and 0
- [x] Before render of the clean tree

### Definition of Done
- [x] The gate passes twice from the final tree, timing flakes rerun alone
- [x] `fork.sh build` prints `ok` and the staged app is newer than every Swift file
- [x] Checkers at the baseline
- [x] Panel and list states rendered and set beside the mockup
- [x] `scratch/054.patch` applies on `9d42410`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `search-bar.swift` (new): `TranscriberSearchBar`, `TranscriberSearchField`, `TranscriberSearchFieldLogic`, `TranscriberMatchCount`, the preset search environment and the caret-at-end helper.
- `global-search-match-text.swift` (new, TranscriberCore): `GlobalSearchMatchSummary` and `GlobalSearchMatchText`, which read FTS5 match marks into a count and an excerpt sentence.
- `global-search-index.swift`, `global-search-service.swift`: `matchSummaries` for one page in one query; the service sets `matchCount` and the excerpt on each result, and counts screen history in its OCR text.
- `dictation-store.swift`, `storage-models.swift`: `timelineSearch` returns counts from the pass that filters; `searchMeetingPeopleWithMeetingCounts` and `MeetingPersonSearchHit`; `TimelineSearchPage`.
- `global-search-panel.swift`, `global-search-layout.swift`: `GlobalSearchOverlay` with the fade, `GlobalSearchTransition`, `GlobalSearchSort`, people counts, Escape and the caret-only native field.
- `dashboard-root-view.swift`, `list-keyboard.swift`: the overlay replaces the sheet, and `transcriberKeyMonitorsSuspended` keeps the screens beneath from taking keys.
- Adoption: Meetings, Timeline, Dictations, People, Settings and the Chat index field; counts in the Meetings, Timeline and Dictations rows.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Setup and baseline
Clone, cache, before render, checker baseline.

### Phase 2: Bar, counts, excerpts, panel
Core counting, store and service, shared bar and adoption, panel overlay, tests, renders, records.

### Phase 3: Verify and hand back
Build last, gate twice with the loop runner, checkers, side by sides, packet docs, patch with `git apply --check`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- Two new gated suites, added to `TEST_FILTERS`: `GlobalSearchMatchTextTests` (counts without attendee lines, excerpt choice, list lines, speaker-only matches, long and far matches, marking, the index read, the service) and `TranscriberSearchBarTests` (Escape, count labels and accessories, sort, people counts, transition settings, key monitor suspension, store counts).
- A timing test that runs only with `TRANSCRIBER_SEARCH_BENCH` set, so the gate never depends on machine speed.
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

Nothing is applied to main. If the patch is applied and must be undone, `git apply -R scratch/054.patch` restores `9d42410`. No config key, stored format or index schema changes.
<!-- /ANCHOR:rollback -->
