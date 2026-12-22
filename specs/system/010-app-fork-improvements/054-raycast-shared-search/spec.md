---
title: "Feature Specification: Phase 54: raycast-shared-search"
description: "One shared search bar on every list screen with only a caret on focus, per-item match counts from the search index, sentence excerpts that skip attendee lines, Sort by matches, and a global search panel that fades in over the window."
trigger_phrases:
  - "raycast shared search"
  - "phase 54 raycast"
  - "shared search bar"
  - "search match counts"
  - "global search fade"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 54: raycast-shared-search

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Complete |
| **Created** | 2026-12-12 |
| **Branch** | none; started in the clone `~/transcriber-recovery/054` at `d81a564`, rebased onto `e04239f`, then `b659f56` and then `9d42410` and handed back as `scratch/054.patch` |
| **Parent Spec** | ../spec.md |
| **Phase** | 54 of 60 |
| **Predecessor** | 053-raycast-background-tint |
| **Successor** | 055-raycast-dictionary-list |
| **Handoff Criteria** | The patch applies with `git apply --check` to a clean `9d42410`, the gate passes twice from the final tree, `fork.sh build` prints its `ok` line, the checkers hold the baseline and the search states sit beside the approved mockup |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the search bars of the list screens on main (Meetings, Timeline, Dictations, People, Settings and the Chat index field), the global search panel and its presentation, the search index and service in TranscriberCore, the activity search in `DictationStore`, their tests, renders, catalog, playbook, user guide, READMEs and the pending changelog entry. The Dictionary, Models and Shortcuts screens are rewritten by other nodes and adopt the shared bar when they rebase.

**Dependencies**:
- Main of the nested repo at `9d42410`.
- The approved search mockup (`~/transcriber-recovery/mockups/search.html` and `search.png`) and the Raycast Style Reference (`transcriber-app/design-system/styles/raycast/DESIGN.md`).
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
Each list screen built its own search field from the shared pieces, so small differences crept in, and Escape did different things on different screens. A search showed which items matched but not how often, so "a colleague is mentioned 50 times in meeting A" was invisible. A meeting row's excerpt came from an FTS snippet, which could be the attendee list. The global search panel was a system sheet: it slid down slowly and its field drew the blue focus ring.

### Purpose
Give every list one search bar, show a match count per item from the search index, show one sentence with the match, and make the global search panel fade in place with only a caret in its field.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ checkers (clean export of 9d42410)
anchors: violations=42   playbook: violations=0   convention sources: violations=21   tests: 0
$ render (d81a564, before the rebase)
render exit=0, 87 screen pictures
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- `TranscriberSearchBar` and `TranscriberSearchField`: the magnifying glass, a bare 14 point field, an optional gray count and the screen's scope chip; only the caret on focus, no focus ring or border; Escape clears, then gives the keyboard back.
- Match counts: global search results ("50 matches", "1 match"), a meeting's title, notes and transcript without its attendee lines, a dictation's text, a person's meetings, from one index read per search; the Meetings, Timeline and Dictations list searches show the same kind of count.
- Excerpts: one sentence with the match, notes before transcript, without the transcript's time and speaker, skipping attendee and email lines.
- Sort by Date (default) or Matches in the global search scope chip.
- The global search panel as an overlay over the dimmed window with an opacity fade of 140 ms, instant with Reduce Motion, the field active with a caret.
- Tests, renders, catalog, playbook, user guide, READMEs and a changelog bullet.

### Out of Scope
- `dictionary-view.swift`, `models-view.swift` and `shortcuts-view.swift`, rewritten by other nodes.
- Changing which items a list search keeps: the Meetings list still filters by title, the activity lists by substring.
- The search index schema.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Every list screen on main except Dictionary, Models and Shortcuts uses the shared search bar, with caret-only focus and the Escape rule |
| REQ-002 | Global results and the Meetings, Timeline and Dictations searches show per-item match counts from one read per search, with Sort by matches in the global scope chip |
| REQ-003 | The global search panel fades in and out with opacity only in 120 to 150 ms, instant with Reduce Motion, and its field shows only a caret |
| REQ-004 | The gate passes twice from the final tree and `fork.sh build` prints its `ok` line |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-005 | Excerpts show one sentence with the match and skip attendee and email lines |
| REQ-006 | Tests cover counting, excerpt choice, sort and the transition settings, and the cost of counting is measured |
| REQ-007 | The panel and two list screens are rendered and set beside the mockup |
| REQ-008 | Catalog, playbook, user guide, READMEs and the changelog follow, and the checkers hold the baseline |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The comparison images in `~/transcriber-recovery/054-work/sbs/` show the panel and the two list screens next to the mockup and the `9d42410` render.
- **SC-002**: `git apply --check` of `scratch/054.patch` exits 0 on a clean `9d42410`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Counting a page of long transcripts | Typing could feel slow | Counts come from FTS5 `highlight` for the shown page in one query on the search worker, after the 200 ms debounce; measured in `implementation-summary.md` |
| Risk | The overlay lives in the dashboard window, where list key monitors also listen | The list beneath could take the arrows and Return | `transcriberKeyMonitorsSuspended` turns the monitors beneath off while the panel is open, as a sheet did |
| Risk | Parallel nodes rewrite Dictionary, Models and Shortcuts | Conflicts in those files | Those files are untouched; the bar's API is documented in the source README for them |
| Dependency | Patch on `9d42410` | Applies only there | `git apply --check` on a clean checkout |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- What still differs from the mockup is listed in `implementation-summary.md`.
<!-- /ANCHOR:questions -->
