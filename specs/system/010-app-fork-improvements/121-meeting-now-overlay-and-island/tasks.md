---
title: "Tasks: Meeting now overlay and island"
description: "The Meeting now veil over the whole display, the redesigned recording island beside the notch and the Bluetooth audio device panel."
trigger_phrases: ["meeting now", "recording island", "meeting now veil", "bluetooth audio panel"]
importance_tier: normal
contextType: implementation
---
# Tasks: Meeting now overlay and island

<!-- SPECKIT_LEVEL: 2 -->
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core + level2-verify | v2.2 -->

<!-- ANCHOR:notation -->
## Task Notation

A checked task names the file and line or the log that proves it.
<!-- /ANCHOR:notation -->

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Read the two operator findings of 2026-12-21, the Meeting and Audio boards and the current overlay, notch and widget code.
<!-- /ANCHOR:phase-1 -->

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T002 Present Meeting now in its own veil panel over the active display (`app/native/sources/native-app/design-system/organisms/meeting-now-overlay.swift:1219`, level at `:1223`, controller at `app/native/sources/native-app/controller.swift:4740`).
- [x] T003 Put the Capture label on its own line above the switch and build the Meeting board states (`app/native/sources/native-app/design-system/organisms/meeting-now-overlay.swift:1113`, notice at `:907`, urgency at `:417`, blocked action at `:326`).
- [x] T004 Draw the recording island with live bars, even slots and edge clearance (`app/native/sources/native-app/recording-island.swift:17`, view at `:102`, geometry at `app/native/sources/native-app/notch-indicator-controller.swift:138`, bars at `app/native/sources/native-app/notch-indicator-controller.swift:1096`).
- [x] T005 Route Bluetooth audio only from explicit buttons and draw the Audio board states (`app/native/sources/native-app/design-system/organisms/bluetooth-audio-panel.swift:135`, connect and cancel at `app/native/sources/native-app/bluetooth-audio.swift:209` and `:215`).
- [x] T008 Give the veil the keyboard and hold stray keys until Tab (`app/native/sources/native-app/design-system/organisms/meeting-now-overlay.swift:1275`, routing at `:492`).
- [x] T009 Regroup the actions when they no longer fit one row (`app/native/sources/native-app/design-system/organisms/meeting-now-overlay.swift:593`) and hang the Options state below the split button, over the card edge.
- [x] T010 Return the keyboard to the restored device button after Retry (`app/native/sources/native-app/design-system/organisms/bluetooth-audio-panel.swift:216`, target at `:69`).
- [x] T011 Show every gallery description in full (`app/native/sources/native-app/widgets/widget-editor.swift:560`) and move the island onto tokens outside the exempt prefix (`app/native/sources/native-app/recording-island.swift:166`).
- [x] T012 Hold the veil while dictation, Quill or Computer Use sends keys to the front app (`app/native/sources/native-app/controller.swift:4673`, hold at `:4679`).
- [x] T013 Take the keyboard back after an app switch (`app/native/sources/native-app/design-system/organisms/meeting-now-overlay.swift:1340`, rule at `:1379`).
- [x] T014 End the Bluetooth focus return when the person moves on (`app/native/sources/native-app/design-system/organisms/bluetooth-audio-panel.swift:235`).
- [x] T015 Give every filled or bordered text button side padding through one shared label (`app/native/sources/native-app/design-system/atoms/button-style.swift:92`).
- [x] T016 Draw the floating island on one line with even visible gaps (`app/native/sources/native-app/recording-island.swift:19`, paused label at `:213`, second line rule at `:295`).
- [x] T017 Keep the no-link time range whole at zoomed sizes (`app/native/sources/native-app/design-system/organisms/meeting-now-overlay.swift:928`).
- [x] T018 Hold the card's layout while the clock runs (`app/native/sources/native-app/design-system/organisms/meeting-now-overlay.swift:941`, longest lines at `:144`).
- [x] T019 Leave the keyboard to a window on another display (`app/native/sources/native-app/design-system/organisms/meeting-now-overlay.swift:1340`, rule at `:1387`, window at `:1396`, dashboard at `app/native/sources/native-app/controller.swift:4718`).
- [x] T020 Look again while an alert or a sheet holds a due veil, and step aside for a new alert (`app/native/sources/native-app/controller.swift:4830`, `app/native/sources/native-app/design-system/organisms/meeting-now-overlay.swift:1342`).
- [x] T021 Widen the island and the classic pill for a notice (`app/native/sources/native-app/recording-island.swift:51`, `app/native/sources/native-app/floating-indicator-controller.swift:1872`).
- [x] T022 Pad the Open buttons of the model terms and Follow up in the Quill answer (`app/native/sources/native-app/about-acknowledgements.swift:1121`, `app/native/sources/native-app/design-system/organisms/quill-answer-panel.swift:126`).
- [x] T023 Find the window that really has the keyboard (`app/native/sources/native-app/veil-keyboard.swift:54`, reads at `:101`, use at `app/native/sources/native-app/design-system/organisms/meeting-now-overlay.swift:1396`).
- [x] T024 Leave the search and the sheet of a dashboard on another display alone (`app/native/sources/native-app/controller.swift:4748`, `:4656`).
- [x] T025 Return a dragged classic pill to its place after a notice (`app/native/sources/native-app/floating-indicator-controller.swift:307`).
- [x] T026 Keep the desktop click when a later click only passes through (`app/native/sources/native-app/veil-keyboard.swift:72`, store at `app/native/sources/native-app/design-system/organisms/meeting-now-overlay.swift:1313`).
- [x] T027 Drop the desktop click when a press lands on the Dock (`app/native/sources/native-app/veil-keyboard.swift:72`, `dockClickDropsTheDesktopClick` in `app/native/tests/transcriber-tests/meeting-now-overlay-tests.swift:616`).
<!-- /ANCHOR:phase-2 -->

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T006 Re-take and view every changed render (the whole set drawn again in the fourth round with no picture to replace, the five pictures the third round changed viewed and copied, the rest left because only a date differed, `check_set.py` RESULT: PASS).
- [x] T007 Build with the repo entry and pass the gate twice (the build prints its ok line (signature, com.skilled.transcriber, no update feed, LocalVQE, maintenance settings, maintenance markers, Shortcuts metadata, log w121-logs/build-s1.log), and the gate passed at the fourth review fix head (3915 tests in 334 suites, w121-logs/fin-s1.log), with the two runs at the final head in the lane summary).
<!-- /ANCHOR:phase-3 -->

<!-- ANCHOR:completion -->
## Completion Criteria

Every task above is checked with evidence and every criterion in `acceptance-criteria.md` is Met.
<!-- /ANCHOR:completion -->

<!-- ANCHOR:cross-refs -->
## Cross-References

See [spec](spec.md), [plan](plan.md) and [acceptance criteria](acceptance-criteria.md).
<!-- /ANCHOR:cross-refs -->

<!-- ANCHOR:protocol -->
## Verification Protocol

Build with `scripts/app.sh build`, run the gate twice from the shared slot and compare counts, then view every re-taken picture.
<!-- /ANCHOR:protocol -->

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] Both operator findings and the Meeting and Audio boards were read before the first edit.
<!-- /ANCHOR:pre-impl -->

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] Design-system tokens only, `convention_check.py` prints violations=0.
- [x] No native menu for a dropdown: the Join options use `TranscriberActionPanel`.
<!-- /ANCHOR:code-quality -->

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] Urgency, blocked action, veil panel, key routing and compact action tests (`app/native/tests/transcriber-tests/meeting-now-overlay-tests.swift:234`, `:244`, `:256`, `:278`, `:304`, `:346`, `:360`, `:406`, `:471`, `:616`, `:651`, `:667`, `:683`, `:703`).
- [x] Island geometry and bar tests (`app/native/tests/transcriber-tests/notch-indicator-tests.swift:936`, `:952`, `:968`, `:996`, `:1056`, `:1072`, `:1082`).
- [x] Connect, cancel, retry, panel logic and keyboard focus tests (`app/native/tests/transcriber-tests/bluetooth-audio-tests.swift:160`, `:193`, `:213`, `:235`, `:258`, `:283`).
<!-- /ANCHOR:testing -->

<!-- ANCHOR:fix-completeness -->
## FIX ADDENDUM: FIX COMPLETENESS

- [x] The compact layout at 125 percent zoom, the blocked microphone with and without a link, the no-link event, the final seconds, the paused island and the housed and floating island were each drawn and viewed.
<!-- /ANCHOR:fix-completeness -->

<!-- ANCHOR:security -->
## Security

- [x] Renders and tests use invented names and sample devices only. No hardware read in a render fixture.
<!-- /ANCHOR:security -->

<!-- ANCHOR:docs -->
## Documentation

- [x] Design-system README, manifest, catalog card and component folder for the Bluetooth audio panel, and DESIGN.md for the veil and island.
- [x] Feature catalog entries for the overlay, the notch indicator and widgets, the manual playbook scenario and every moved anchor re-pointed (`check_catalog_anchors.py` violations=0).
<!-- /ANCHOR:docs -->

<!-- ANCHOR:file-org -->
## File Organization

- [x] The island has its own source file and the panel sits with the other organisms. Evidence stays in this packet.
<!-- /ANCHOR:file-org -->

<!-- ANCHOR:summary -->
## Verification Summary

Build prints its ok line (signature, com.skilled.transcriber, no update feed, LocalVQE, maintenance settings, maintenance markers, Shortcuts metadata, log w121-logs/build-s1.log). Gate passed at the fourth review fix head, gate exit=0 (3915 tests in 334 suites, w121-logs/fin-s1.log). Renders and the four checkers pass.
<!-- /ANCHOR:summary -->
