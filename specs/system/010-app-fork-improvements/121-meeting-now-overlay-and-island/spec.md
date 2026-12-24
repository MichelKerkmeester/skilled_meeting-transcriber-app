---
title: "Feature Specification: Meeting now overlay and island"
description: "The Meeting now veil over the whole display, the redesigned recording island beside the notch and the Bluetooth audio device panel, built from the operator's reports and the Veil boards."
trigger_phrases: ["meeting now", "recording island", "meeting now veil", "bluetooth audio panel"]
importance_tier: normal
contextType: implementation
---
# Feature Specification: Meeting now overlay and island

<!-- SPECKIT_LEVEL: 2 -->
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core + level2-verify | v2.2 -->

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|---|---|
| **Level** | 2 |
| **Status** | Complete |
| **Created** | 2026-12-21 |
| **Branch** | w121 |
<!-- /ANCHOR:metadata -->

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

The operator reported two broken surfaces on 2026-12-21. In the Meeting now overlay the Capture label collapsed to one letter per line because the switch beside it took the width, the card read cramped, and the overlay was drawn inside the app window when it must cover the whole screen above every app. The recording island beside the notch showed a faint dotted line instead of live bars, crowded the Meeting label against close, spaced its controls unevenly and hugged the menu bar edge. The d1220 Veil boards for Meeting and Audio, picked "build as drawn", set the intended look for every Meeting now state and for the Bluetooth audio device panel.

The purpose is a readable veil over the whole display, an island that reads as live with even spacing and breathing room, and the Meeting and Audio boards built as drawn.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:scope -->
## 3. SCOPE

In scope:
- The Meeting now veil: its own borderless panel over the active display, the card layout and the Before, Started, NoLink, Narrow, Options, Live, Soon, Final and Blocked states.
- The recording island beside the notch and as a floating capsule on a display without a housing.
- The Bluetooth audio widget's live device panel in its Devices, Loading, Connecting, Error and Empty states.
- Renders, tests, the design-system package, the feature catalog and the manual playbook for those surfaces.

Out of scope:
- The Themes boards (operator: "Skip theme options"), the other d1220 boards and any rename of identifiers, bundle ids, folders or app-name strings.
- Installing, relaunching or driving the app, and pushing the branch while the licence hold stands.
<!-- /ANCHOR:scope -->

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

- REQ-001 The Meeting now overlay is a veil over the whole active display above every app and the menu bar, never only the app window, and it never activates the app. The veil takes the keyboard and the pointer together: Escape dismisses it while another app is active, and no other key acts or reaches the covered app before Tab enters the card. It waits while dictation, Quill or Computer Use still sends keys to the front app, and takes the keyboard back when another app comes forward. A window on another display is not covered and keeps the keyboard, as do the desktop and a floating or search panel there, and a floating window never stands in for the document that has the keys. A veil that waited for an alert or a sheet appears within a second after it closes, and an alert that opens over the veil moves it aside.
- REQ-002 The Capture label takes its own line above the named switch, so no width can squeeze it, and the card follows the Meeting boards: the clock and status line, the no-link badge, the secondary actions at the right, the compact action layout when the actions no longer fit one row, the Options panel, the in-person consequence, the amber final seconds and the blocked microphone notice with Join only.
- REQ-003 The recording island draws solid live waveform bars that never fall below a visible minimum, keeps one even gap between the drawn close, label, waveform, pause and stop, holds one line while it floats, and keeps clearance from the screen edge. A notice in the island or the classic meeting pill reads in full, and it never moves the pause and stop buttons of the island.
- REQ-004 The Bluetooth audio panel routes audio only from explicit device buttons and draws the Devices, Loading, Connecting, Error and Empty boards. After a keyboard Retry the focus returns to the restored device button, unless the person moved to another control.
- REQ-005 Every widget gallery description reads in full at every editor width, and the recording island draws from design-system tokens inside the convention scan.
- REQ-006 A filled or bordered text button keeps side air between its label and its border, and the no-link card shows its whole time range at zoomed sizes. The card keeps one layout from the countdown to the end of the event, so its buttons never move while the clock runs.
<!-- /ANCHOR:requirements -->

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

The build prints its ok line, two gate runs pass with zero failures and equal counts at or above 3800 tests, every changed render is re-taken and viewed, and `check_set.py`, `check_readme_images.py` and the catalog and playbook checkers stay green.
<!-- /ANCHOR:success-criteria -->

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

- A veil above the menu bar could hide the Join options panel. The veil sits below the pop-up menu level, which a test pins.
- A veil that takes the keyboard could turn leftover typing into a join. A key monitor holds every key but Escape until Tab.
- A veil that takes the keyboard during a dictation would swallow the text. It waits until the text has arrived.
- A late hardware answer for a cancelled Bluetooth connection could move the output. A switch generation counter drops stale answers.
- The identity lane is still renaming in parallel, so this branch is rebased onto its final head before it lands.
<!-- /ANCHOR:risks -->

<!-- ANCHOR:nfr -->
## 7. NON-FUNCTIONAL REQUIREMENTS

Design-system tokens only, no native menu for a dropdown, no hardware read in a render fixture, invented names only in tracked files and renders, and the camera region stays black and noninteractive.
<!-- /ANCHOR:nfr -->

<!-- ANCHOR:edge-cases -->
## 8. EDGE CASES

An event without a link, a denied microphone with and without a link, 125 percent zoom, a display narrower than the card, the last three seconds before the start, a display without a camera housing, a paused meeting, a second display, an alert that opens or closes around the lead time, a notice of 60 letters, a cancelled or failed Bluetooth connection and no paired device.
<!-- /ANCHOR:edge-cases -->

<!-- ANCHOR:questions -->
## 9. OPEN QUESTIONS

The licence hold on the Veil port stays in place, so the branch is committed locally and never pushed until the operator clears it.
<!-- /ANCHOR:questions -->
