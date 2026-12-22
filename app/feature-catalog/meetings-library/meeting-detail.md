---
title: "Meeting detail view"
description: "The approved meeting page shows one meeting with a path bar, a title header with people, an inset player card, Notes and Transcript tabs with always-visible page actions, the always-editable notes block editor with its Notes toolbar and block handles, a context rail, recording and processing surfaces and a 38 point action bar."
trigger_phrases:
  - "meeting detail view"
  - "meeting page"
  - "meeting notes and transcript"
  - "meeting context rail"
  - "export a meeting"
  - "edit meeting notes"
version: 1.0.0.0
---

# Meeting detail view

## 1. OVERVIEW

The meeting detail view is the approved meeting page: a path bar, a title header with the people control, an inset player card, Notes and Transcript tabs over the document, a context rail, live recording and processing surfaces and the action bar on its bottom edge.

The user reaches it by selecting a row on the "Meetings" screen. The old date meetings column was retired.

---

## 2. HOW IT WORKS

`MeetingDetailView` composes the approved page from shared design-system parts. `TranscriberPathBar` carries back, forward and the trail Meetings then the folder then the title. The 104 point meeting header gives the title its own line in `MarqueeTitleTextField` with a trailing `HeaderPeopleControl` built from `TranscriberAvatarStack` and a people count that opens `TranscriberPersonCard` over the page. The metadata line holds the date and time, the duration when the meeting is not recording, a folder chip that opens the move menu through the shared menu panel, and a stored capture mode summary.

The finished page places the 58 point inset `TranscriberCard` player above the `TranscriberUnderlineTabs` row. Beside the tabs the always-visible `TranscriberPageActions` row shows Template, Regenerate summary, Copy, Export and Ask on Notes and Add to notes, Copy, Export and Ask on Transcript, and every action stays clickable without a shortcut menu. `MeetingTranscriptView` draws saved turns through `TranscriberTranscriptTurn` in the speaker gutter with a time gutter, fixed 118 point speaker column and message text. Its find bar uses `TranscriberSearchField`, `TranscriberMatchCount.findPosition`, previous and next buttons, the `All speakers` menu and the following playback control. `TranscriptFollowingState` suspends following on manual scroll and resumes on activation, and `TranscriptPlayback` seeks 2 part meeting-relative times in place. `TranscriberSearchHighlightLogic` draws find matches in the transcript and notes search target while citations and the playback row keep separate roles.

The notes surface is the always-editable notes block editor `NotesBlockEditor` with the persistent `TranscriberNotesToolbar`, hover and focus `TranscriberBlockHandle`, a `TranscriberSelectionBubble`, action item rows with owner, due and timestamp chips, and a 720 point prose column. `MeetingNotesView` stays for read-only previews and imports. `TranscriberPageActions` and the 38 point `TranscriberActionBar` footer keep the notes and transcript actions visible, with `Notes`, `Saved on this Mac`, Copy notes, Ask and Actions on the notes tab. `MeetingNotesStructure` parses decision times, action item owner and due metadata and chapter markers from stored notes without adding schema. `MeetingPageLayout` holds the 760 point narrow breakpoint, column widths and narrow rules.

The 344 point `TranscriberContextRail` shows people with talk time from stored speaker durations, chapters from timed notes markers and related meetings as 44 point `TranscriberListRow` rows. Its sections hide when empty, its talk meter hides with no durations and the rail itself hides below 760 points and on recording and processing.

A live recording shows the `TranscriberSegmentedControl` layout chooser in the path bar, `TranscriberRecordingBar` with the state, timer, capture mode label and Pause and Stop controls, two equal panes with `TranscriberPaneHeader` titles, the editable My notes editor and live `TranscriberTranscriptTurn` rows. A processing meeting shows `TranscriberNotice` in its progress banner presentation with `ProgressStatusRow` rows. `MeetingProcessingBannerModel` derives a determinate transcription row only from reported processed audio seconds and otherwise leaves it indeterminate, and the summary row reads Waiting for transcript, Queued or Summarizing. The editable My notes pane stays editable while processing runs.

The 38 point `TranscriberActionBar` foot names the open tab or mode and keeps Copy notes or Copy transcript, Ask with Command-J and Actions with Command-K. Completed meetings use the Notes footer with Saved on this Mac and the Transcript footer, while live and processing meetings keep their Live notes or My notes bar. `MeetingDetailActionLogic` lists every page action in the Command-K panel.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-detail-view.swift` | Handler | line 159: MeetingDetailView builds the approved page, its header and its actions |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | line 1690: meetingPageContent composes the path bar, header, body and action bar |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | line 1758: pageHeader draws the title, people control, metadata, duration and folder chip |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | line 1935: finishedPage lays out the player card, tabs, document and context rail |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | line 2226: recordingPage draws the recording bar, layout chooser and the notes and live transcript panes |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | line 2380: processingPage draws the progress banner and editable My notes |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | line 3146: MeetingTranscriptView draws the speaker gutter, find bar and following playback |
| `native/sources/native-app/meeting-detail-view.swift` | Shared | line 3093: TranscriptPlayback places transcript times in the saved recording |
| `native/sources/native-app/meeting-notes-view.swift` | Handler | line 8: MeetingNotesView draws the reading surface, decision rows, action item rows and shared highlight |
| `native/sources/native-app/meeting-page-models.swift` | Shared | line 14: MeetingPageLayout holds the breakpoints and narrow rules |
| `native/sources/native-app/design-system/molecules/underline-tabs.swift` | Shared | line 35: TranscriberUnderlineTabs draws the document tabs with their Mist rule, key caps, tooltips and focus ring |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | line 159: MeetingDetailView builds the header, the content modes and the actions |
| `native/sources/native-app/meeting-detail-chrome.swift` | Shared | line 91: MeetingDetailPrimaryAction picks what Return copies |
| `native/sources/native-app/meeting-detail-chrome.swift` | Shared | line 143: MeetingDetailActionLogic lists the panel actions for each state |
| `native/sources/native-app/meeting-detail-chrome.swift` | Shared | line 15: MeetingDetailShortcuts names every key of the page |
| `native/sources/native-app/design-system/atoms/time-link.swift` | Shared | line 39: TranscriberTimeLink draws the shared source-time control |
| `native/sources/native-app/design-system/molecules/decision-row.swift` | Shared | line 11: TranscriberDecisionRow draws a numbered decision with its time link |
| `native/sources/native-app/design-system/molecules/action-item-row.swift` | Shared | line 59: TranscriberActionItemRow draws an action item with owner and due columns |
| `native/sources/native-app/design-system/molecules/transcript-turn.swift` | Shared | line 14: TranscriberTranscriptTurn draws a saved gutter turn or live turn |
| `native/sources/native-app/design-system/molecules/recording-bar.swift` | Shared | line 35: TranscriberRecordingBar draws the recording state row and controls |
| `native/sources/native-app/design-system/organisms/context-rail.swift` | Shared | line 213: TranscriberContextRail draws People, Chapters and In folder sections |
| `native/sources/native-app/design-system/molecules/notice.swift` | Shared | line 120: TranscriberNotice draws the progress banner and status rows |
| `native/sources/native-app/design-system/tokens/meeting-page-metrics.swift` | Shared | line 9: MeetingPageMetrics holds the shared meeting page sizes |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-page-tests.swift` | Automated test | Checks the page frame, header, player, notes, decisions, action items, rail, transcript, find bar, following playback, recording, processing and narrow rules |
| `native/tests/transcriber-tests/meeting-exporter-tests.swift` | Automated test | Checks the default document mode and the notes content choice |
| `native/tests/transcriber-tests/meeting-chat-notes-action-tests.swift` | Automated test | Checks notes saving and citation handling |
| `native/tests/transcriber-tests/meeting-detail-chrome-tests.swift` | Automated test | Checks the Return rule, the panel actions for each state, Escape and the page keys against the app menu |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/meeting-detail.md`
- Origin: fork-changed (raycast-layout-meeting-detail)

Related references:
- [meeting-notes.md](meeting-notes.md) - Edits the notes stored with a meeting
- [transcript-view.md](transcript-view.md) - Switches a meeting between notes and transcript
- [related-meetings.md](related-meetings.md) - The In folder and shared people rail section
- [speaker-names-in-outputs.md](speaker-names-in-outputs.md) - Carries the speaker names into the transcript, the copies and the exports
