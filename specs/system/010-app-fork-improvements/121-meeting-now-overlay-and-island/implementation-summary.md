---
title: "Implementation Summary: Meeting now overlay and island"
description: "The Meeting now veil over the whole display, the redesigned recording island beside the notch and the Bluetooth audio device panel."
trigger_phrases: ["meeting now", "recording island", "meeting now veil", "bluetooth audio panel"]
importance_tier: normal
contextType: implementation
---
# Implementation Summary: Meeting now overlay and island

<!-- SPECKIT_LEVEL: 2 -->
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core + level2-verify | v2.2 -->

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|---|---|
| **Level** | 2 |
| **Status** | Complete |
| **Created** | 2026-12-21 |
| **Branch** | w121 |
<!-- /ANCHOR:metadata -->

<!-- ANCHOR:what-built -->
## What Was Built

- REQ-001 Meeting now is a veil: `MeetingDisplayPanel` covers the display under the pointer above every app and the menu bar, and never activates the app. It takes the keyboard and the pointer together, Escape works while another app is active, and other keys stop at the veil until Tab. It waits while dictation, Quill or Computer Use still sends keys to the front app, and takes the keyboard back after an app switch. It leaves the keyboard to a window, the desktop or a search panel on another display, and comes back by itself after an alert or a sheet.
- REQ-002 The card follows the Meeting boards, with Capture on its own line above the switch, the amber final seconds, the no-link badge, the Options panel, the compact action layout and the blocked microphone notice with Join only.
- REQ-003 The recording island draws nine live bars and one line with even visible gaps, split around the camera housing or floating with edge clearance. A notice widens the pill to the left until it reads in full.
- REQ-004 The Bluetooth audio panel routes audio only from explicit buttons and draws the five Audio boards. A keyboard Retry returns the focus to the restored device button, unless the person moved on.
- REQ-005 Widget gallery descriptions show in full at every width, and the island draws from tokens inside the convention scan.
- REQ-006 Filled and bordered text buttons share one padded label, and the no-link card keeps its time range whole at zoomed sizes. The card holds one layout while the clock runs.
<!-- /ANCHOR:what-built -->

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

Local commits on `w121`: the veil and card, the island, the panel with its design-system entry, the re-pointed catalog anchors, the re-taken pictures, the island file move under the notch prefix with its screenshot Head update, then this packet. A review then found one P1 and seven P2 defects. Five fix commits, the re-taken pictures and this update closed all eight. A second review found one P1 and four P2 defects. Six app commits, one test commit, the re-taken pictures and this update close those five, plus the same faults found elsewhere: tight buttons across the app, the truncated no-link time range, a veil over an app alert and stale "inside the app window" copy. A third review found seven P2 defects through two lenses, two of them the same jump of the card. Six app commits, one documentation commit, the re-taken pictures and this update close them, plus the same faults found elsewhere: an alert hidden behind the veil, a silenced dashboard on a second display, the cut notice in the classic pill and the Follow up button without side padding. A fourth review found one P2 defect, the veil guessed the wrong keyboard window. Two app commits and one documentation commit close it, with three older faults that review named beside it: a search and a sheet on a second display, and a dragged pill that stayed displaced after a notice. A fifth review found one P2 defect, a click in a menu, the Dock or a notification erased the desktop click. One app commit closes it. A sixth review found one P2 defect, a click on the Dock that brought a covered Finder window forward left the keyboard behind the veil. One app commit closes it. Renders were drawn offscreen in the test host with invented fixtures. Nothing was pushed, installed or launched.
<!-- /ANCHOR:how-delivered -->

<!-- ANCHOR:decisions -->
## Key Decisions

- The operator finding puts the capture switch below its label, while the boards draw it beside. The finding wins because the beside layout is what collapsed the label.
- The veil sits one level above the main menu and below the pop-up menu level, so the Join options panel still opens above it.
- The veil is modal for keys as it is for clicks. Letting both through would leave the decision behind the work, and letting only keys through caused blind typing. Default pending operator.
- The veil steps aside for dictation, Quill and Computer Use, because their synthetic keys go to the window that holds the keyboard. Taking the keyboard back after an app switch keeps one input model, and macOS password prompts are left alone. Default pending operator.
- The veil leaves a window on another display alone, because that window is in plain sight. It still takes the keyboard once when it appears. Default pending operator.
- The veil asks Accessibility for the focus when that access is there, on a worker with a 0.3 second limit, because an app that hangs must not hold the main thread. Clicks beside the veil are watched only while it is up, and only the clicked window and the documents on screen at that moment are kept in memory.
- A notice grows the island to the left only, because pause and stop must not move under the pointer.
- The card reserves the longest line of its clock. An event whose longest line does not fit beside the badge shows the badge on its own line from the start, instead of changing shape later.
- The island gap is measured between drawn parts, because equal slots around unequal glyphs look uneven.
- The compact action layout follows whether the row fits, since the panel always has the width of the display.
- Beside a camera housing the waveform moves to the left wing and the right wing stays at most 78 points, so the island keeps clear of the privacy indicator.
- The recording island is an app view in `recording-island.swift`, documented in DESIGN.md and kept as an extra gallery, not a shared design-system component.
<!-- /ANCHOR:decisions -->

<!-- ANCHOR:verification -->
## Verification

- Build: prints its ok line (signature, com.skilled.transcriber, no update feed, LocalVQE, maintenance settings, maintenance markers, Shortcuts metadata, log w121-logs/build-s1.log).
- Gate: passed at the fourth review fix head, gate exit=0 (3915 tests in 334 suites, w121-logs/fin-s1.log). The conventions suite passes with the island inside its scan and no baseline change.
- Mutation: with the key hold, the floating panel, the compact rows, the focus move and the full descriptions each broken, their tests fail (w121-logs/mut-r2.log). With the delivery hold, the keyboard reclaim, the stacked status row, the focus clear, the button padding and the glyph gaps each broken, theirs fail too (16 issues in w121-logs/mut-o1.log, 4 in w121-logs/mut-focus.log). With the reserved line, the display check, the alert call, the dialog check and both notice widths broken, theirs fail as well (17 issues in w121-logs/mut-p2.log). With the document order, the click, its expiry, the sheet check and the kept pill place broken, their tests fail (10 issues in w121-logs/mut-q.log), and the search check fails alone (w121-logs/mut-r.log).
- Fifth round: the overlay and keyboard suites pass (120 tests in 25 suites, w121-logs/f5/new.log). On the earlier sources the new test fails for the four passing levels (w121-logs/f5/old.log). The full gate and the build were not run again.
- Sixth round: the overlay and keyboard suites pass (121 tests in 25 suites, w121-logs/f6/new.log). On the earlier sources the Dock expectations fail with three issues (w121-logs/f6/old.log). The full gate and the build were not run again.
- Renders: in the fourth round the whole set was drawn again and compared by pixel (w121-logs/renders1). No veil, island or pill picture changed. The differences are dates, clock times, the name of the app in front and a three point shift in the narrow recording screen that came and went between two draws of the same view code, so no picture was replaced. In the third the whole set was drawn, the five pictures this round changed viewed and copied (23d, 52, the new 56j and the island and Quill answer galleries). The other differences were a date and were not copied. `check_set.py` prints pngs=352 linked=352 contact_sheet_images=352 blank=0 RESULT: PASS. `check_readme_images.py` RESULT: PASS.
- Checkers: catalog anchors entries=264 anchors=1139 violations=0, playbook scenarios=264 violations=0, convention violations=0.
<!-- /ANCHOR:verification -->

<!-- ANCHOR:limitations -->
## Known Limitations

Live Bluetooth hardware, a real camera housing and the installed app stay outside the test scope. The tests send keys to the veil panel but cannot show macOS handing it the keyboard from another active app or on a second display, so the playbook scenario checks that by hand. Without Accessibility access the veil cannot see a search panel that opened by shortcut from an app that is not in front, and takes the keyboard back from it. A click in it does not help there when macOS draws it at the level of the Dock or higher. Without that access the veil also cannot tell the Window menu of the Finder from New Folder, so after a desktop click, choosing the covered front Finder window from that menu leaves the keyboard with that window behind the veil until another app comes forward, a document or the Dock is clicked or the front Finder document changes. After a meeting recording ends, a due veil appears with the next calendar check, up to a minute later, as before this packet. At 200 percent zoom the capture switch is wider than the card, as before this packet. The branch is not pushed while the licence hold on the Veil port stands.
<!-- /ANCHOR:limitations -->
