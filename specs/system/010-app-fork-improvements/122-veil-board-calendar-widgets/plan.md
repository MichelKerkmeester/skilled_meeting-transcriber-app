---
title: "Implementation Plan: Veil board, calendar and widgets boards"
description: "How the board list and its states, the note editor sheet, the calendar cards and the widgets editor with its design pass were built and checked."
trigger_phrases:
  - "veil board calendar widgets plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Veil board, calendar and widgets boards

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 5 with SwiftUI on macOS 14.2 |
| **Storage** | The board JSON file through `BoardStore`, widget placement in UserDefaults through `MyWidgets` |
| **Testing** | Swift Testing suites in `app/native/tests/transcriber-tests`, run by the gate through `GATE_TEST_FILTERS` |
| **Design** | `app/design-system/README.md`, the picked board PNGs and their design notes |

### Overview

Build each surface from its picked boards on the existing design-system parts, adding a part to the design system only where a shared component gains a capability (the action bar page action and the empty state glyph ink). Make the board store honest about its load before the list draws its states. Extend the widget kinds while retaining the stored placement format and change the editor arrangement, the gallery, the inspector and the widget chrome, adding pointer and keyboard moves on top of the existing placement.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- Brief, `AGENTS.md`, the local code skill, the design-system README, the picks and the design notes read.
- The board PNGs read and never copied into the repository.

### Definition of Done

- Build passes and two gates pass with zero failures and equal counts at or above 3800 tests.
- Convention, catalog, playbook, README image and screenshot set checks pass.
- This packet passes strict validation.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `BoardStore.Phase` (`loading`, `ready`, `unavailable`) gates every edit and save, and `load()` reads off the main thread, keeping a corrupt file aside before starting fresh.
- `BoardListView` owns the list states and reuses `BoardView` for the cards view, so both views share one store and one set of filters.
- `TranscriberActionBar` gains an optional page action drawn as a filled compact button, so a page names its primary action once.
- `CalendarCard` and `CalendarCheck` are feature-local to the calendar settings, since no other surface uses them.
- `WidgetEditorView` measures its own width to place the side panel beside or below the board, and Move lives in the view as a start position plus a collision check against the other widgets' boxes on the editor page.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. Board: store phase, list page and states, cards option, destination switch.
2. Editor: the Veil sheet, saved state, pin, tools and the save failure.
3. Calendar: accounts card, inline consent, Mac calendars card and access notice.
4. Widgets: editor layout, gallery list, inspector, Move, widget headers and battery meter.
5. Docs, renders, checks, build, two gates and this packet.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `BoardStoreTests` checks the missing, unreadable and corrupt file loads, the refusal of edits before ready and the list row text.
- `WidgetLayoutTests` checks the widget kinds, the gallery and inspector, resize, undo, persistence and layout, and that a move onto another widget is refused.
- The render suite draws every board, editor, calendar and widgets state from fixtures.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- The two shared heavy slots for builds, gates and renders.
- The Veil licence clearance before any push.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Revert the lane's commits on `w122`. The board format is unchanged. Before reverting to a version without Dictation, remove new Dictation tiles or restore the pre-update widget defaults.
<!-- /ANCHOR:rollback -->
