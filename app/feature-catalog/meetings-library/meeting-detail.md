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

`MeetingDetailView` composes the approved page from shared design-system parts. `MuesliPathBar` carries back, forward and the trail Meetings then the folder then the title. The 104 point meeting header gives the title its own line in `MarqueeTitleTextField` with a trailing `HeaderPeopleControl` built from `MuesliAvatarStack` and a people count that opens `MuesliPersonCard` over the page. The metadata line holds the date and time, the duration when the meeting is not recording, a folder chip that opens the move menu through the shared menu panel, and a stored capture mode summary.

The finished page places the 58 point inset `MuesliCard` player above the `MuesliUnderlineTabs` row. Beside the tabs the always-visible `MuesliPageActions` row shows Template, Regenerate summary, Copy, Export and Ask on Notes and Add to notes, Copy, Export and Ask on Transcript, and every action stays clickable without a shortcut menu. `MeetingTranscriptView` draws saved turns through `MuesliTranscriptTurn` in the speaker gutter with a time gutter, fixed 118 point speaker column and message text. Its find bar uses `MuesliSearchField`, `MuesliMatchCount.findPosition`, previous and next buttons, the `All speakers` menu and the following playback control. `TranscriptFollowingState` suspends following on manual scroll and resumes on activation, and `TranscriptPlayback` seeks 2 part meeting-relative times in place. `MuesliSearchHighlightLogic` draws find matches in the transcript and notes search target while citations and the playback row keep separate roles.

The notes surface is the always-editable notes block editor `NotesBlockEditor` with the persistent `MuesliNotesToolbar`, hover and focus `MuesliBlockHandle`, a `MuesliSelectionBubble`, action item rows with owner, due and timestamp chips, and a 720 point prose column. `MeetingNotesView` stays for read-only previews and imports. `MuesliPageActions` and the 38 point `MuesliActionBar` footer keep the notes and transcript actions visible, with `Notes`, `Saved on this Mac`, Copy notes, Ask and Actions on the notes tab. `MeetingNotesStructure` parses decision times, action item owner and due metadata and chapter markers from stored notes without adding schema. `MeetingPageLayout` holds the 760 point narrow breakpoint, column widths and narrow rules.

The 344 point `MuesliContextRail` shows people with talk time from stored speaker durations, chapters from timed notes markers and related meetings as 44 point `MuesliListRow` rows. Its sections hide when empty, its talk meter hides with no durations and the rail itself hides below 760 points and on recording and processing.

A live recording shows the `MuesliSegmentedControl` layout chooser in the path bar, `MuesliRecordingBar` with the state, timer, capture mode label and Pause and Stop controls, two equal panes with `MuesliPaneHeader` titles, the editable My notes editor and live `MuesliTranscriptTurn` rows. A processing meeting shows `MuesliNotice` in its progress banner presentation with `ProgressStatusRow` rows. `MeetingProcessingBannerModel` derives a determinate transcription row only from reported processed audio seconds and otherwise leaves it indeterminate, and the summary row reads Waiting for transcript, Queued or Summarizing. The editable My notes pane stays editable while processing runs.

The 38 point `MuesliActionBar` foot names the open tab or mode and keeps Copy notes or Copy transcript, Ask with Command-J and Actions with Command-K. Completed meetings use the Notes footer with Saved on this Mac and the Transcript footer, while live and processing meetings keep their Live notes or My notes bar. `MeetingDetailActionLogic` lists every page action in the Command-K panel.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/meeting-detail-view.swift` | Handler | line 160: MeetingDetailView builds the approved page, its header and its actions |
| `muesli-native/sources/muesli-native-app/meeting-detail-view.swift` | Handler | line 1691: meetingPageContent composes the path bar, header, body and action bar |
| `muesli-native/sources/muesli-native-app/meeting-detail-view.swift` | Handler | line 1759: pageHeader draws the title, people control, metadata, duration and folder chip |
| `muesli-native/sources/muesli-native-app/meeting-detail-view.swift` | Handler | line 1936: finishedPage lays out the player card, tabs, document and context rail |
| `muesli-native/sources/muesli-native-app/meeting-detail-view.swift` | Handler | line 2226: recordingPage draws the recording bar, layout chooser and the notes and live transcript panes |
| `muesli-native/sources/muesli-native-app/meeting-detail-view.swift` | Handler | line 2377: processingPage draws the progress banner and editable My notes |
| `muesli-native/sources/muesli-native-app/meeting-detail-view.swift` | Handler | line 3140: MeetingTranscriptView draws the speaker gutter, find bar and following playback |
| `muesli-native/sources/muesli-native-app/meeting-detail-view.swift` | Shared | line 3087: TranscriptPlayback places transcript times in the saved recording |
| `muesli-native/sources/muesli-native-app/meeting-notes-view.swift` | Handler | line 9: MeetingNotesView draws the reading surface, decision rows, action item rows and shared highlight |
| `muesli-native/sources/muesli-native-app/meeting-page-models.swift` | Shared | line 14: MeetingPageLayout holds the breakpoints and narrow rules |
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-underline-tabs.swift` | Shared | line 35: MuesliUnderlineTabs draws the document tabs with their Mist rule, key caps, tooltips and focus ring |
| `muesli-native/sources/muesli-native-app/meeting-detail-view.swift` | Handler | line 82: MeetingDetailView builds the header, the content modes and the actions |
| `muesli-native/sources/muesli-native-app/meeting-detail-view.swift` | Handler | line 501: slimHeader draws the crumb, the title and the meta line, and documentTabs draws the Notes and Transcript tabs over the document |
| `muesli-native/sources/muesli-native-app/meeting-detail-chrome.swift` | Shared | line 91: MeetingDetailPrimaryAction picks what Return copies |
| `muesli-native/sources/muesli-native-app/meeting-detail-chrome.swift` | Shared | line 143: MeetingDetailActionLogic lists the panel actions for each state |
| `muesli-native/sources/muesli-native-app/meeting-detail-chrome.swift` | Shared | line 15: MeetingDetailShortcuts names every key of the page |
| `muesli-native/sources/muesli-native-app/design-system/atoms/muesli-time-link.swift` | Shared | line 39: MuesliTimeLink draws the shared source-time control |
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-decision-row.swift` | Shared | line 11: MuesliDecisionRow draws a numbered decision with its time link |
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-action-item-row.swift` | Shared | line 59: MuesliActionItemRow draws an action item with owner and due columns |
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-transcript-turn.swift` | Shared | line 14: MuesliTranscriptTurn draws a saved gutter turn or live turn |
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-recording-bar.swift` | Shared | line 35: MuesliRecordingBar draws the recording state row and controls |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-context-rail.swift` | Shared | line 213: MuesliContextRail draws People, Chapters and In folder sections |
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-notice.swift` | Shared | line 102: MuesliNotice draws the progress banner and status rows |
| `muesli-native/sources/muesli-native-app/design-system/tokens/muesli-meeting-page-metrics.swift` | Shared | line 9: MeetingPageMetrics holds the shared meeting page sizes |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/meeting-page-tests.swift` | Automated test | Checks the page frame, header, player, notes, decisions, action items, rail, transcript, find bar, following playback, recording, processing and narrow rules |
| `muesli-native/tests/muesli-tests/meeting-exporter-tests.swift` | Automated test | Checks the default document mode and the notes content choice |
| `muesli-native/tests/muesli-tests/meeting-chat-notes-action-tests.swift` | Automated test | Checks notes saving and citation handling |
| `muesli-native/tests/muesli-tests/meeting-detail-chrome-tests.swift` | Automated test | Checks the Return rule, the panel actions for each state, Escape and the page keys against the app menu |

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
