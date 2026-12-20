---
title: "Meeting detail view"
description: "The meeting detail view shows one meeting under a slim header, with the action bar on its bottom edge and every action in the Command-K panel."
trigger_phrases:
  - "meeting detail view"
  - "meeting notes and transcript"
  - "export a meeting"
  - "edit meeting notes"
version: 1.0.0.0
---

# Meeting detail view

## 1. OVERVIEW

The meeting detail view shows one meeting under a slim header, with the action bar on its bottom edge and every action in the Command-K panel.

The user reaches it by selecting a row on the "Meetings" screen.

---

## 2. HOW IT WORKS

The page keeps the document and drops the chrome above it. One 48 point header line holds a gray crumb back to where the meeting was opened, "Meetings ›" from the browser and its activity feed, "Chat ›" or "Search ›" elsewhere (Escape goes back too, as its tooltip says), then the 14 point title in `MarqueeTitleTextField`, still editable in place, and a gray meta line right after it: the start time, the length for a meeting that is neither in progress nor a Granola import, and up to two people with a count for the rest. A filed meeting shows its folder as a gray tag beside the line. The header carries no document switch, so the title, the meta line and the folder keep the room. "Notes" and "Transcript" are tabs directly over the document, below the player: `MuesliUnderlineTabs` draws 14 point medium labels in Ash that turn white under the pointer, the chosen tab white over a 2 point Mist rule, all on one list hairline, each tab with its own key cap, `⌥⌘1` and `⌥⌘2`, which its tooltip names too. The tabs keep a 2 point Mist focus ring, stay in place but dimmed while the notes or the transcript are edited, and draw on every meeting page, wherever it was opened from. The compact quick notes layout keeps its small switch. When the line is tight, as beside the meetings column, the meta line folds its second name into the count, as in "Avery Quinn +2", then leaves the people out, and only then is it cut short. The people stay under "Edit people…". Command-1 to Command-9 stay with the View menu's sidebar rows. A live recording shows a coral "Recording" tag with its clock, amber when paused or preparing, and a "Processing" meeting an amber tag. The notes run the full width of the page from a 28 point inset, with 14 point headings and 13 point body text in the secondary ink on a 20 point line box, so a wide window never strands them in a narrow centered column. A heading sits close to what it introduces and well apart from what came before, a list block has a margin above it and its text starts 40 points in, and editing the notes or the transcript keeps the same full-width frame. While recording, the live notes and the transcript sit in two columns split by a hairline, the notes text on the same 28 point inset. When the meeting has a saved recording, the player sits under the header line as a raised row with the skip buttons around a filled Mist play button, the waveform, the time, the speed chip and a `space` key cap. A line starting with `>` draws as a quote: a 2 point bar with its text 12 points in.

A meeting opened from the Meetings list shows a 260 point meetings column between the sidebar and the page: the shared `MuesliSearchBar` the Meetings list uses, "Search meetings…" or "Search" with the folder's name, then the same one-line rows grouped by day in the list's own sort, each with its status before its start time, a filled coral dot while recording, an amber dot while processing and an open coral ring for a failed meeting, so a failed meeting never reads as live, the full title in its tooltip, the open meeting on the selection plate. A click opens another meeting. Option-Command-Up and Option-Command-Down open the meeting before or after the open one in the order the column draws; Option-Command-F, or "Search meetings list" in the Command-K panel, puts the keyboard in the column's search field, showing the column first if it is folded away; there the plain arrows do the same and Return opens the first match, and Escape clears the query, then hands the keyboard back to the page. Option-Command-L folds the column away or brings it back, and so do the button at the right of the column's search bar, "Hide meetings list" or "Show meetings list" in the Command-K panel, which also lists "Previous meeting" and "Next meeting", and, while the column is folded away, a small button at the start of the header. The choice is kept between launches. Plain arrows still scroll the document. When the page is narrower than 900 points the column steps aside by itself and comes back when the window grows, and Option-Command-L leaves the choice alone there. Option-Command-F still answers there: it opens the app's search, which finds meetings too, and the Command-K panel lists it as "Search meetings". A meeting opened from a chat citation shows no column, so its way back to the chat stays.

The column's trailing hairline resizes it with the mouse. Over a grab area 8 points wide around the line the pointer turns into the left and right resize cursor and the line brightens to Iron; a drag makes the column anywhere from 200 to 440 points wide, in whole points, and never so wide that the page keeps less than the 640 points it has beside a 260 point column in a 900 point page. The width is kept between launches under `meetings_column_width`, beside the folded choice, and a double-click on the hairline puts the 260 point default back and forgets the stored width. A stored width wider than the page allows draws at the page's limit and comes back when the window grows. With VoiceOver the edge reads as "Meetings list width" and its adjust action moves it 20 points a step.

`MeetingDocumentMode` and the tabs pick notes or transcript. `defaultDocumentMode` returns notes for note-only, recording, processing and failed meetings. For a completed Granola import it returns notes when the manual notes or the formatted notes hold text. For any other completed meeting it returns notes when the meeting has structured notes. It returns transcript otherwise. Notes render through `MeetingNotesView` and the transcript renders as speaker bubbles. Note-only, recording, processing and failed meetings use `MarkdownRichTextEditor` for manual notes. A processing meeting also keeps the "Notes" and "Transcript" tabs of a finished one (`MeetingDocumentTabsPolicy`), with their keys and Command-K actions: Notes holds the editor and Transcript waits with "Transcribing…" until the transcript is saved, then fills in place.

The 37 point action bar of the Meetings list holds the bottom edge here too. On the left it names the document, "Notes", "Transcript", "Live notes" or "Processing", or a toast for three seconds. On the right it names the Return action, then "Ask" with Command-J and "Actions" with Command-K. Return always copies what the page shows: "Copy notes" on Notes and on every page that shows the notes editor, "Copy transcript" on Transcript. Resuming a recording is never on Return, so a stray Return never starts one. Return copies only while no text field holds the keyboard. Escape goes back while no text field holds the keyboard, after it closes the composer when that is open.

Command-K opens the action panel with every action the header buttons used to hold, in sections, each with its shortcut:

- Meeting: "Copy notes" or "Copy transcript" (Shift-Command-C), "Show notes" (Option-Command-1), "Show transcript" (Option-Command-2) and "Ask about this meeting" (Command-J).
- Recording, finished meeting: "Resume recording" (Shift-Command-R), "Start a follow-up" and, with a saved recording, "Play or pause recording" (Option-Command-P).
- Recording, live meeting: "Stop recording" (Command-period, shown and left to the Meeting menu), "Pause recording" or "Resume recording", "Mark this moment" (Shift-Command-M, from the notes editor too), "Record screen…" and "Discard recording…".
- Notes: "Export…" (Command-E, a page with "Export notes" or "Export transcript" and "Export full meeting"), "Regenerate notes" (Command-R, "Apply template" after a template is chosen), "Regenerate with…" (a page of the configured providers and their models), "Change template…" (Command-T, a page of Auto, the built-in and custom templates and "Manage templates…"), "Restore previous notes" after a Regenerate, "Re-transcribe…" (a page of the downloaded meeting models) and "Edit notes" or "Edit transcript" (Option-Command-E, "Done editing" while an edit is open). A live meeting lists only "Change template…" here.
- Organize: "Rename…", "Move to folder…" (Shift-Command-M, a page of Unfiled, every folder and "New folder…"; no key on a live meeting, where Mark holds it), "Edit people…" (Shift-Command-P, a popover with the people control under the meta line) and "Show recording in Finder".
- "Delete meeting…" (Control-X), last of the meeting's own rows and coral, behind the confirmation alert.
- View, on a meeting opened from the Meetings list and after all of the above: "Hide meetings list" or "Show meetings list" (Option-Command-L), "Search meetings list" (Option-Command-F), "Previous meeting" (Option-Command-Up) and "Next meeting" (Option-Command-Down). A page too narrow for the column lists "Search meetings" (Option-Command-F) alone.

None of these keys belongs to a menu item, and each works with the panel closed. Three controls stay visible beside the header when the page needs them, one at a time: Stop on a live recording, so it never hides behind a key, "Re-transcribe" on a failed meeting with a saved recording, the only way back from that state, and the "AI notes" and "My notes" switch above the notes of a meeting that has both. While an edit is open a "Done" button sits above the editor.

The transcript pane and the exports show the speaker names applied to the meeting, and the copy does the same while no edit is in progress. `SpeakerNameLayer` writes those names over the numbered labels as the transcript is read, so the stored transcript keeps its labels. A window under 600 points wide keeps the compact quick notes header with its own buttons.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-underline-tabs.swift` | Shared | line 35: MuesliUnderlineTabs draws the document tabs with their Mist rule, key caps, tooltips and focus ring |
| `muesli-native/sources/muesli-native-app/meeting-detail-view.swift` | Handler | line 186: MeetingDetailView builds the header, the content modes and the actions |
| `muesli-native/sources/muesli-native-app/meeting-detail-view.swift` | Handler | line 2266: slimHeader draws the crumb, the title and the meta line, and documentTabs draws the Notes and Transcript tabs over the document |
| `muesli-native/sources/muesli-native-app/meeting-detail-chrome.swift` | Shared | line 91: MeetingDetailPrimaryAction picks what Return copies |
| `muesli-native/sources/muesli-native-app/meeting-detail-chrome.swift` | Shared | line 143: MeetingDetailActionLogic lists the panel actions for each state |
| `muesli-native/sources/muesli-native-app/meeting-detail-chrome.swift` | Shared | line 15: MeetingDetailShortcuts names every key of the page |
| `muesli-native/sources/muesli-native-app/meeting-exporter.swift` | Handler | line 161: SpeakerNameLayer.resolve writes the applied speaker names into every exported transcript |
| `muesli-native/sources/muesli-native-app/meeting-notes-view.swift` | Handler | Renders the notes document line by line |
| `muesli-native/sources/muesli-native-app/meetings-column.swift` | Handler | line 173: MeetingsColumn draws the meetings column beside an open meeting |
| `muesli-native/sources/muesli-native-app/meetings-column.swift` | Shared | line 14: MeetingsColumnLogic holds the column width and its limits, the stored width, its narrow-page rule, its keys, where Option-Command-F goes, the step to the next meeting and each row's status mark |
| `muesli-native/sources/muesli-native-app/meetings-column.swift` | Handler | line 279: MeetingsColumnResizeHandle draws the hairline the mouse drags, with the resize cursor its AppKit view owns and the double-click reset |
| `muesli-native/sources/muesli-native-app/markdown-rich-text-editor.swift` | Handler | Edits manual notes in place |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/meeting-exporter-tests.swift` | Automated test | Checks the default document mode and the notes content choice |
| `muesli-native/tests/muesli-tests/meeting-chat-notes-action-tests.swift` | Automated test | Checks notes saving and citation handling |
| `muesli-native/tests/muesli-tests/meeting-detail-chrome-tests.swift` | Automated test | Checks the Return rule, the panel actions for each state, Escape, the page keys and the meetings column keys against the app menu, the column's steps and narrow-page rule, the failed row's open ring, the narrow-page search, and the dragged width's limits, its stored value across a relaunch and its reset |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/meeting-detail.md`
- Origin: fork-changed (raycast-layout-meeting-detail)

Related references:
- [meeting-notes.md](meeting-notes.md) - Edits the notes stored with a meeting
- [transcript-view.md](transcript-view.md) - Switches a meeting between notes and transcript
- [speaker-names-in-outputs.md](speaker-names-in-outputs.md) - Carries the speaker names into the transcript, the copies and the exports