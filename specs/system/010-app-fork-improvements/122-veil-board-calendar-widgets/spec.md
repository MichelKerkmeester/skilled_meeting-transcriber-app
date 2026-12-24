---
title: "Feature Specification: Veil board, calendar and widgets boards"
description: "Build the picked Veil-port boards for the board page, the note editor, the calendar settings cards and the widgets editor: a list board with loading, empty, failure, search and selection states, the Veil editor sheet, calendar account cards with inline consent and inline event forms, and a widgets editor with a side gallery, an inspector, pointer and keyboard move, a weekly dictation tile and a design pass on every widget."
trigger_phrases:
  - "veil board list"
  - "board loading states"
  - "veil note editor"
  - "calendar accounts card"
  - "widgets gallery editor"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Veil board, calendar and widgets boards

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator board picks of 2026-12-20 and 2026-12-21 |
| **Status** | Done: built, gated twice and re-rendered from fixtures on branch `w122`, never pushed while the Veil licence hold stands, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-21 |
| **Branch** | `w122`, a lane clone of the integration head `1cdab970` |
| **Parent** | `specs/system/010-app-fork-improvements` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request

The operator picked the d1220 Veil boards for the Board, Calendar, Editor and Widgets surfaces, and the r1221 Board-Loading boards (all nine) and Widgets-Gallery boards (all twelve) in their place for those two sets. On Widgets-Gallery Main the note reads "Designs of widgets could be better", so the gallery is built as drawn and each widget gets its own design pass. The Themes boards are skipped.

### Problem Statement

The board page opened straight into a masonry of cards with no loading, failure or empty state, and edits made before the board file was read could be lost. The note editor sheet carried a format bar and a plain footer that did not match the Veil editor boards. The calendar settings mixed link buttons and loose rows, with account consent hidden in a sheet. The widgets editor stacked a tall board, a grid of gallery cards and an inspector card down the pane, the widgets used small uppercase captions, and a widget could be moved only by changing its numbers.

### Purpose

The board, editor, calendar cards and widgets editor read like their picked boards in design-system tokens, every state the boards draw exists in code with a render, and nothing writes before the data it would replace has been read.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
$ git show 1cdab970:app/native/sources/native-app/board/board-store.swift | grep -n "func edit"
301:    private func edit(_ change: (inout Stored) -> Void) {
$ git show 1cdab970:app/native/sources/native-app/board/board-store.swift | grep -c "phase"
0

$ git show 1cdab970:app/native/sources/native-app/widgets/widget-kinds.swift | grep -c "textCase(.uppercase)"
4
```

The store had no phase, so `edit` ran whether or not the board file had been read. Four widget captions drew uppercase tracked labels.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Rebuild the board page as a list with loading, failure, empty, search, no-results, selection, narrow and cards states, and give `BoardStore` a load phase that refuses edits and saves before the file is read.
- Redesign the note editor sheet on the Veil editor boards with a saved-state footer, a pin control, label and colour tools and a retryable save failure.
- Rework the calendar settings into a Calendar accounts card with inline consent and a Calendars on this Mac card with a warning notice while access is off.
- Rebuild the widgets editor as a header row, a board well and a side panel that holds the gallery list or the inspector, add keyboard Move with a refused overlap, and give every widget a quiet glyph header and the battery a meter.
- Update the design system, catalog, playbook, pending changelog, tests and renders for every changed surface.
- Add local weekly Dictation to the gallery beside Weather, and share six by six guides across drag and keyboard moves.
- Present event forms inline with the writable destination and draft retained on failure.

### Out of Scope

- The Themes boards, which the operator skipped.
- Pushing, installing or driving the installed app. The lane is Veil-port code held for the licence clearance.

### Files Changed

| File | Change |
|------|--------|
| `app/native/sources/native-app/board/board-list.swift` | New list page, its states, filters and destination switch |
| `app/native/sources/native-app/board/board-store.swift` | Load phase, guarded edits and saves, save failure |
| `app/native/sources/native-app/board/board-view.swift`, `note-editor.swift`, `note-card.swift`, `notes-area.swift`, `board-metrics.swift` | Cards view as an option, Veil editor sheet, pull-down, metrics |
| `app/native/sources/native-app/design-system/organisms/action-bar.swift`, `molecules/empty-state.swift` | Page action button and glyph ink |
| `app/native/sources/native-app/calendar-integration-views.swift`, `calendar-event-editing.swift`, `settings-view.swift`, `app-state.swift`, `settings-options.swift` | Calendar cards, inline consent, inline event forms, Add event button, access notice, provider refresh and jump panel wiring |
| `app/native/sources/native-app/widgets/widget-editor.swift`, `widget-kinds.swift`, `my-widgets.swift`, `widget-data.swift`, `bluetooth-audio-widget.swift` | Editor layout, gallery list, inspector, Move, hover and loading states, widget headers, battery meter and the dictation count |
| `app/native/sources/native-app/dashboard-root-view.swift`, `meetings-view.swift` | Board page host and the Meetings and Board switch |
| `app/native/tests/transcriber-tests/*` | Board store tests, widget move test and render fixtures |
| `app/design-system/*`, `app/feature-catalog/*`, `app/manual-testing-playbook/*`, `app/changelog/v0.1.1.0.md`, `app/assets/screenshots/*` | Docs and renders |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement | Priority |
|----|-------------|----------|
| R1 | The board page draws loading, failure, empty, search, no-results, selection, narrow and cards states as drawn, and refuses edits and saves until the board file is read | P0 |
| R2 | The note editor sheet matches the Veil editor boards and keeps a draft open with Retry when a save fails | P0 |
| R3 | The calendar settings show the Calendar accounts card with inline consent and the Calendars on this Mac card with a warning notice while access is off | P0 |
| R4 | The widgets editor shows the header row, board well and side panel, the gallery as list rows with Review while calendar access is off, and the inspector in place of the gallery on selection | P0 |
| R5 | Move widget steps one cell per arrow key, Return places, Escape restores, and a step onto another widget is refused with a notice | P0 |
| R6 | Every widget opens with a glyph header in sentence case and the battery alone draws a figure and a meter, all in tokens | P1 |
| R7 | Common actions stay visible buttons, no native menu, picker or context menu is added, and every value is a token | P0 |
| R8 | Design system, catalog, playbook, changelog and renders match the changed surfaces, and every checker stays at zero | P0 |
| R9 | Build and two gates pass with zero failures and equal counts at or above 3800 tests | P0 |
| R10 | The gallery offers a local weekly Dictation tile beside Weather, nine kinds for the nine places of a page, and drag and keyboard moves share the six by six steps | P1 |
| R11 | The widgets editor draws the hover ring and handle, the loading tiles, the refused move notice, and the narrow scrolled and selected inspector states | P1 |
| R12 | New and edit event forms open inline in the calendar card with the writable destination named, invalid ranges left editable and a failed save retaining the draft | P1 |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- Two gate runs pass with zero failures and equal counts at or above 3800 tests.
- `convention_check.py app`, the catalog anchor checker and the playbook checker print `violations=0`, and the README image check and `check_set.py` pass.
- Every changed screen is re-rendered from fixtures and viewed.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Risk | Mitigation |
|------|------------|
| Veil-port code is under a licence hold | Commits stay local on `w122` and are never pushed |
| An edit before the board read would overwrite the stored board | `BoardStore` refuses edits and saves until the phase is ready, proven by `BoardStoreTests` |
| Catalog anchors cite line numbers the edits shift | Anchors re-pointed and the checker held at zero |
| Board picks carry invented names | Renders use fixtures only, and no operator screenshot is copied |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS AND DEFAULTS

None block closure. The defaults taken are listed in `implementation-summary.md` under Known Limitations: the sidebar Board entry kept, keyboard formatting in the sheet and Preview screen expanded inside Settings. The operator decided on 22 December that the board keeps opening as cards with a visible switch, that Weather stays in the gallery, that the System widget shows the upload speed and that two entries in one calendar are two meetings.
<!-- /ANCHOR:questions -->
