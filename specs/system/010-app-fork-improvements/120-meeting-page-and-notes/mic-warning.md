---
title: "Microphone warning back on the live meeting"
description: "Record of the repair that shows the running meeting's microphone warning again, on its page and by the sidebar's recording row."
---

# Microphone warning back on the live meeting

## What was lost

The rebuilt meeting page no longer drew the warning for a silent or missing microphone. The health tracker, the controller and `AppState.activeMeetingAudioWarning` still carried it, and no view read it.

## What stands now

| Place | Part | Hooked in |
| --- | --- | --- |
| Live meeting page | `MeetingAudioWarningNotice`, the warning panel of `TranscriberNotice` | `recordingPage` in `meeting-detail-view.swift`, right after `recordingBar(meeting)` |
| Sidebar, on every other page | `MeetingAudioWarningSidebarNotice`, the new `compact` presentation, a glyph in the rail | `captureControl` in `sidebar-view.swift`, after the live pill |
| Head of the page, while the window draws no sidebar | `MeetingAudioWarningPageHeadNotice`, the warning panel of `TranscriberNotice` | the top inset of the detail column in `dashboard-root-view.swift`, under `FilingNoticeBar` |
| VoiceOver | `MeetingAudioWarningRules.announcement` | `didSet` of `activeMeetingAudioWarning` in `app-state.swift` |

All three notices live in `meeting-audio-warning-notice.swift`. The words are the two of `MeetingMicHealthState.userMessage`. The old warning had no action, so this one has none.

## The narrow window

Under 600 points times the zoom a window with a meeting as the open document draws no sidebar, rail included. At 150 percent that is under 900 points, and the smallest window there is 780. The View menu keys and Settings change the page only, so the document stays open, and Dictionary, Settings and another meeting's page had no place for the warning. The page head notice covers them. The hiding rule itself is unchanged: counting a meeting as open only while its page shows would bring the rail back for Dictionary and Settings, not for another meeting's page.

On the code before this repair the new tests failed in all three places, 3 of 3 cases at 100 percent and 9 of 9 at 150 and 200 percent.

The page head notice never lays out wider than the window, because the Settings page lays out wider than a window of 780 points at 150 percent and the card ran past its edge.

On the final code the three warning suites passed, 11 tests in one run with the zoom suite. An earlier focused run over 477 tests in 54 suites had 2 issues, both in one focus timing case of the responsive sidebar suite, which then passed alone with 16 tests.

## Choices, default pending operator

- The sidebar leaves the warning out while the meeting's own page is open, so it reads once.
- VoiceOver speaks when the warning appears or its words change, and again after it went and came back.
- The sidebar notice never lays out wider than the visible sidebar.

## Evidence

- The four view tests of `meeting-audio-warning-view-tests.swift` ran on the code before the change: three failed with five issues, and the one that checks another meeting's warning passed.
- Focused run on the final code: 593 tests in 47 suites with 3 issues, all in one timing case of `MeetingMicrophoneDeliveryTests`. That suite then passed alone with 20 tests.
- Zoom run in its own process: the notice stays inside the window, below and clear of Stop, at 100, 150 and 200 percent at two window sizes each.
- Pictures `07o-meeting-recording-mic-silent`, `07n-meeting-mic-silent-elsewhere` and the `notice` gallery.
- No full gate and no full picture set in the lane. Both run once on the merged tree.

## Merge notes

- Another lane wraps `recordingBar(meeting)` in a starting branch. The notice line belongs beside the recording bar, in the branch that draws it.
- The catalog line anchors moved with the added lines. Run `check_catalog_anchors.py` after the merge.

## Seen and left as it was

- At narrow widths and at 150 and 200 percent the recording bar wraps Stop and the notes toolbar runs out of its pane, with or without the warning.
- When the sidebar rows scroll with a standing scroll bar, the whole column lays out about 10 points wider than it shows.
