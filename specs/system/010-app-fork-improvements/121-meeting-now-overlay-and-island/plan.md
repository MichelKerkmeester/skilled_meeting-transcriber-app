---
title: "Implementation Plan: Meeting now overlay and island"
description: "The Meeting now veil over the whole display, the redesigned recording island beside the notch and the Bluetooth audio device panel."
trigger_phrases: ["meeting now", "recording island", "meeting now veil", "bluetooth audio panel"]
importance_tier: normal
contextType: implementation
---
# Implementation Plan: Meeting now overlay and island

<!-- SPECKIT_LEVEL: 2 -->
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core + level2-verify | v2.2 -->

<!-- ANCHOR:summary -->
## 1. SUMMARY

Move the Meeting now card out of the dashboard into its own borderless panel over the active display, rebuild the card to the Meeting boards with the Capture label on its own line, replace the notch capsule during a meeting with a recording island of live bars and even gaps, and give the Bluetooth audio widget a shared device panel with explicit buttons and the five Audio board states.
<!-- /ANCHOR:summary -->

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

The repo build prints its ok line, the gate passes twice with zero failures and equal counts at or above 3800 tests, every changed render is re-taken and viewed, and the set, README image, catalog anchor, playbook and convention checkers stay green.
<!-- /ANCHOR:quality-gates -->

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `MeetingDisplayPanel` is a borderless nonactivating `NSPanel` one level above the main menu and below the pop-up menu level. It floats, so it becomes key without activating the app, and its key monitor holds every key but Escape until Tab. It takes the keyboard back when another app comes forward, unless the keyboard is on another display. `VeilKeyboardRule` in `veil-keyboard.swift` finds it from the Accessibility focus, the last click beside the veil, the focused window, the frontmost document and then a floating window. The controller owns one instance, orders it out on dismiss and holds it while dictated or automated keys are still on their way. `MeetingDisplayContent` hosts the card and the microphone check.
- `RecordingIslandView` and `RecordingIslandLayout` live in `recording-island.swift`. The notch controller swaps its geometry to the island while a meeting records, and the existing waveform view gains an island style.
- `TranscriberBluetoothAudioPanel` is a tier 2 organism with a pure logic enum. `BluetoothAudio` gains explicit connect, cancel and retry with a switch generation that drops stale answers.
<!-- /ANCHOR:architecture -->

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. Read the operator findings, the Meeting and Audio boards and the current code.
2. Build the veil and the card states, then the island, then the device panel.
3. Add tests, renders and the design-system, catalog and playbook entries.
4. Build, gate twice, view every render and record the evidence.
5. Fix the findings of the three reviews, then repeat step 4.
<!-- /ANCHOR:phases -->

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Swift Testing suites drive real key events through the veil panel, read its laid out buttons, follow the real keyboard focus in the device panel and measure the gallery tile. They also pin the pure logic and the window ordering: status urgency boundaries, the blocked microphone action, the veil level against the menu bar and pop-up levels, the island geometry beside a housing and floating, the island bar frames, the explicit connect, cancel and retry path and the panel logic. The screenshot suite draws every state from invented fixtures with a frozen clock and sample devices.
<!-- /ANCHOR:testing -->

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

AppKit window levels and screen geometry, SwiftUI, AVFoundation for the microphone authorization read and the existing paired device provider.
<!-- /ANCHOR:dependencies -->

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Revert the lane commits in reverse order. There is no data migration and no settings change.
<!-- /ANCHOR:rollback -->

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

Renders follow the code they draw. The design-system entry for the device panel lands in the same commit as the panel.
<!-- /ANCHOR:phase-deps -->
