---
title: "Acceptance Criteria: Meeting page and notes"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "meeting page and notes acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/120-meeting-page-and-notes"
    last_updated_at: "2026-12-22T00:00:00Z"
    last_updated_by: "w120"
    recent_action: "Split off the first landing without the notes editor"
    next_safe_action: "Land the rebuilt notes editor and meet the open criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-120-meeting-page-and-notes"
      parent_session_id: null
    completion_pct: 40
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Meeting page and notes

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA
<!-- FILL: Fill the packet id, the level, the status and the date. GOOD: `004-rotate-logs-keep`. Level 1. Draft. 2026-10-24. WEAK: Packet TBD. -->

**Packet:** `120-meeting-page-and-notes`
**Level:** 2
**Status:** In progress
**Date:** 2026-12-21
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA
<!-- FILL: Write one row per requirement. The Then clause names a command. GOOD: AC-001: When `--keep 3` runs, Then `ls logs/archive | wc -l` prints 3. WEAK: The feature works. When a row repeats a review until no P0 or P1 is left, name a round cap and the exit for a round that makes no progress in the same row. GOOD: review again after each fix, at most 3 rounds, and a round whose P1 count does not fall stops with its findings kept as follow-ups. WEAK: review again until a round reports 0 active P1. -->

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver | Verified-At |
|-------|-----|---------------------|--------------|--------|--------|-------------|
| AC-001 | REQ-001 | Given any meeting state, When the page draws, Then Copy notes, Ask and Actions sit in the header under the path bar, nothing draws along the bottom and the tab row repeats neither Copy nor Ask | `app/native/tests/transcriber-tests/action-bar-header-tests.swift:80` asserts the header order and `app/native/sources/native-app/meeting-detail-view.swift:1680` draws the bar. `app/native/tests/transcriber-tests/notes-block-editor-tests.swift:643` holds the tab rows to their own actions. Renders `04m-meeting-notes-1440.png`, `07-meeting-recording-side-by-side.png`, `10-meeting-processing.png` | Met | - | 96838c8d |
| AC-002 | REQ-002 | Given a notes editor, When no text is selected, Then no toolbar draws, and When text is selected, Then a compact bar floats above it or below it near the top edge | Open. It belongs to the notes editor, which is not in the first landing | Unmet | - | - |
| AC-003 | REQ-003 | Given a line of three or more `*`, `-` or `_`, also right under a text line, When the notes load, take typing or a paste, and save, Then it shows as a divider and the Markdown keeps the line as written | Open. It belongs to the notes editor, which is not in the first landing | Unmet | - | - |
| AC-004 | REQ-004 | Given a meeting page, When the Meetings or a folder part of the path is clicked, Then the library root or that folder opens, and the chevrons, Cmd-[ and Cmd-] walk one page history with one entry per real visit | `app/native/tests/transcriber-tests/meetings-folder-browser-tests.swift:203` and `app/native/tests/transcriber-tests/meetings-folder-browser-tests.swift:217` pass and `app/native/sources/native-app/controller.swift:6654` steps the history | Met | - | 96838c8d |
| AC-005 | REQ-005 | Given a transcript row, When its speaker is clicked, Then an action panel picker opens with search, people and New person, a pick names every line, Just this line splits one, and You or Others take a line pick only with one quiet reason | `app/native/tests/transcriber-tests/transcript-turns-tests.swift:193`, `app/native/tests/transcriber-tests/transcript-turns-tests.swift:221` and `app/native/tests/transcriber-tests/transcript-turns-tests.swift:246` pass, sections built at `app/native/sources/native-app/transcript-speaker-picker.swift:99` | Met | - | 96838c8d |
| AC-006 | REQ-006 | Given a meeting with no notes, When the live, processing or finished page draws, Then one quiet line with an Add notes button shows and no editor frame or toolbar | Open. It belongs to the notes editor, which is not in the first landing | Unmet | - | - |
| AC-007 | REQ-007 | Given a narrow window or a long folder name, When the toolbar and sidebar draw, Then the code mark label and the row count stay on one line | The row count keeps one line in `app/native/sources/native-app/design-system/organisms/sidebar-view.swift`. The code mark label is part of the notes toolbar and stays open | Unmet | - | - |
| AC-008 | - | Given the final tree, When the app gate runs twice, Then both runs pass with zero failures and equal counts above 3800 | One full gate passed 4127 tests in 345 suites and the release build passed at 64f92778. The second run belongs to the full landing | Unmet | - | - |
| AC-009 | REQ-002 | Given the two narrow notes boards, When they render, Then they show different states and each state text matches its picture | Open. It belongs to the notes editor, which is not in the first landing | Unmet | - | - |
| AC-010 | REQ-008 | Given notes with marks, time links or dividers, When text is typed, pasted, joined or undone, Then the saved Markdown and the text on screen stay the same and the caret stays at its text | Open. It belongs to the notes editor, which is not in the first landing | Unmet | - | - |
| AC-011 | REQ-008 | Given empty notes, When text is typed or pasted, Then it is saved, undone and redone | Open. It belongs to the notes editor, which is not in the first landing | Unmet | - | - |
| AC-012 | REQ-009 | Given a meeting page of any state, When Actions opens, Then its panel hangs under the header button and no page places it at the bottom | `app/native/tests/transcriber-tests/action-bar-header-tests.swift:38` passes. Renders `04b-meeting-action-panel.png`, `07d-meeting-recording-action-panel.png`, `10c-meeting-processing-discard.png` | Met | - | 96838c8d |
| AC-013 | REQ-010 | Given notes with lists or tasks, also short live notes, When the page opens, Then every row shows its marker on its text line | Open. It belongs to the notes editor, which is not in the first landing | Unmet | - | - |
| AC-014 | REQ-008 | Given notes of any mix of lines, When any selection is deleted or replaced, Then only the touched lines change, no empty line stays behind, hidden chapter lines stay and one undo restores the notes | Open. It belongs to the notes editor, which is not in the first landing | Unmet | - | - |
| AC-015 | REQ-005 | Given a speaker the page shows by a person's name, When a pick names every line, Then the heading, the New person dialog and the Undo toast all say that name | `app/native/tests/transcriber-tests/transcript-turns-tests.swift:193` passes and `app/native/sources/native-app/transcript-speaker-picker.swift:41` words the dialog | Met | - | 96838c8d |
| AC-019 | REQ-013 | Given the column or icon view at 100 and 150 percent, also the empty library and a folder being renamed, When the place rows draw, Then each has its newest meeting line or "No meetings" and all have one height | `app/native/tests/transcriber-tests/place-row-height-tests.swift:61` and `app/native/tests/transcriber-tests/place-row-height-tests.swift:117` pass in the zoom suite | Met | - | 239974fb |
| AC-045 | REQ-030 | Given any page, When Back or Forward comes from an arrow, a key, a mouse button or a swipe, Then all take the same step, skip what was deleted, return to the chat or to Meetings where nothing else came before, and do nothing under an open search or meeting reminder | `app/native/tests/transcriber-tests/path-bar-navigation-tests.swift` `oneHistory`, `backSkipsWhatIsGone`, `backFromAFirstMeetingAndAChatSource` and `coveredPageKeepsStill` pass on the hosted dashboard | Met | - | 5bdb9b7d |
| AC-046 | REQ-031 | Given more than a hundred people, a taken name or a store that refuses the write, When a transcript speaker is picked, Then the person is found, the namesake is chosen, and the page says when the name was not saved | `app/native/tests/transcriber-tests/speaker-picker-add-person-tests.swift` `pickerFindsEveryone`, `newPersonChoosesTheNamesake` and `failedSaveSaysSo` pass | Met | - | 5bdb9b7d |
| AC-037 | REQ-021 | Given a half written recording with its reference, When the app launches, Then Always attaches a playable file, any other setting asks first, and a step that fails leaves the file for the next launch | `app/native/tests/transcriber-tests/meeting-crash-recovery-tests.swift` | Met | - |
| AC-038 | REQ-022 | Given an in-person meeting, When the automatic microphone delivers no block, Then the notice state is set and the other recorder starts, and When the room is silent or the meeting is paused, Then neither happens | `app/native/tests/transcriber-tests/meeting-microphone-arrival-tests.swift` | Met | - |
| AC-016 | REQ-011 | Given notes stored with Windows line endings, When the last line of a nested list or table is deleted, Then the heading or task below keeps its marker, state and owner and the endings stay | Open. It belongs to the notes editor, which is not in the first landing | Unmet | - | - |
| AC-017 | REQ-011 | Given any mix of lines, marks, links, emoji and dividers, When random edits, undo and redo run on them, Then the text matches a plain text model, untouched lines stay, the saved Markdown loads back as shown, the caret stays in range and each undo returns the exact earlier notes | Open. It belongs to the notes editor, which is not in the first landing | Unmet | - | - |
| AC-027 | REQ-017 | Given a call side that is ready, slow, refused or hanging, When a recording starts, Then the microphone records, a stop lets go of the capture and a second try starts | `app/native/tests/transcriber-tests/meeting-start-source-tests.swift:19` and the three tests below it pass, and fail on the code before | Met | - | 93cfc522 |
| AC-028 | REQ-017 | Given a call side that joins late, When the recording stops, Then its audio lies at the same place in the chunk, the kept recording and the system file | `app/native/tests/transcriber-tests/meeting-start-tests.swift:89` passes | Met | - | 93cfc522 |
| AC-029 | REQ-018 | Given a start that waits or failed, When the page draws, Then it says Starting with its reason, or the cause with both ways on, also in the narrow Meetings page | Renders `07e-meeting-starting.png`, `07h-meeting-start-failed.png` and `07i-meetings-start-failed.png` | Met | - | c92d2609 |
| AC-030 | REQ-019 | Given a failed start and old rows, When the draft is deleted and the app launches, Then no empty row says recording and a row with audio or text is unchanged | `app/native/tests/transcriber-tests/meeting-start-tests.swift:258` passes | Met | - | c92d2609 |
| AC-031 | REQ-017 | Given a system audio start that ends while macOS still asks, When the question is answered, Then system audio joins or is named as refused without a click | `app/native/tests/transcriber-tests/meeting-start-tests.swift:74` and `app/native/tests/transcriber-tests/meeting-start-tests.swift:223` pass, and fail without the repair | Met | - | 5447e022 |
| AC-032 | REQ-017 | Given a tap that starts and gives only zeros, When the permission is refused or unknown, Then the page does not claim system audio, says so and places the first real sound at its true place | `app/native/tests/transcriber-tests/meeting-start-tests.swift:95`, `:111`, `:130` and `:201` pass, and fail without the repair. Not tried with a real refusal | Met | - | 5447e022 |
| AC-033 | REQ-018 | Given another meeting open or the compact list, When a start fails or runs, Then the failure shows on the Meetings page and the row says Starting | `app/native/tests/transcriber-tests/meeting-start-tests.swift:359` and `app/native/tests/transcriber-tests/meeting-start-tests.swift:375` pass. Render `07k-meetings-starting-compact.png` | Met | - | 5447e022 |
| AC-034 | REQ-020 | Given a new app identity where nobody answered the system audio question, When Settings or setup draws, Then the System Audio row is not granted and its button asks, waits for the answer, and opens System Settings after a refusal | `app/native/tests/transcriber-tests/core-audio-system-recorder-tests.swift` `unansweredIsNotGranted` and `waitsForTheAnswer` pass. The buttons were not tried on a real refusal | Met | - | a9a1dfe8 |
| AC-035 | REQ-018 | Given system audio that is late, silent or refused, When the meeting is paused or macOS allows system audio, Then the note does not say that the microphone is recording, or names no permission. Else it offers Open permissions beside Try again | `app/native/tests/transcriber-tests/meeting-start-tests.swift:313` and `:332` pass. Renders `07f`, `07j` and `07l` | Met | - | a9a1dfe8 |
| AC-036 | REQ-018 | Given a meeting that starts, When its actions open in the Meetings list, Then they do not say that another meeting is recording | `app/native/tests/transcriber-tests/meetings-area-design-tests.swift` `actionPanelExplainsRecordingOwnership` passes | Met | - | a9a1dfe8 |
| AC-020 | REQ-014 | Given meetings of today and calendar events, When All meetings or the Meetings root opens in List or Columns, Then the recorded, processing, live and upcoming ones stand as cards across the full width, and the arrows, Command-T, Return and the card actions work | `app/native/tests/transcriber-tests/today-band-tests.swift:329`, `app/native/tests/transcriber-tests/today-band-tests.swift:408`, `app/native/tests/transcriber-tests/today-band-tests.swift:431` and `app/native/tests/transcriber-tests/today-band-tests.swift:442` pass, and all fail with the band taken out. Render `02-meetings-today.png` and `02s-meetings-today-root.png` | Met | - | a756756b |
| AC-021 | REQ-014 | Given a folded band, a search, a person filter or a folder, When the page draws, Then the Up next line stands in place of a folded band, never beside it, and a search, a person and a folder show no band | `app/native/tests/transcriber-tests/today-band-tests.swift:388` and `app/native/tests/transcriber-tests/today-band-tests.swift:347` pass, and `app/native/tests/transcriber-tests/meeting-detail-chrome-tests.swift:430` holds the rule | Met | - | a756756b |
| AC-022 | REQ-015 | Given any number of meetings, When the page is 1225 by 800 at 100 or 150 percent, Then the list keeps at least half of it, and the fold is remembered | `app/native/tests/transcriber-tests/today-band-tests.swift:468` passes in the focused suites, `app/native/tests/transcriber-tests/today-band-tests.swift:480` in the zoom run, and `app/native/tests/transcriber-tests/today-band-tests.swift:388` reads the saved choice | Met | - | a756756b |
| AC-023 | REQ-016 | Given no calendar access, When the page draws, Then today's recorded meetings stay, one row names what is missing with one button, a closed row stays closed and events appear without a restart | `app/native/tests/transcriber-tests/today-band-tests.swift:83`, `app/native/tests/transcriber-tests/today-band-tests.swift:99`, `app/native/tests/transcriber-tests/today-band-tests.swift:117`, `app/native/tests/transcriber-tests/today-band-tests.swift:135`, `app/native/tests/transcriber-tests/today-band-tests.swift:148` and `app/native/tests/transcriber-tests/today-band-tests.swift:370` pass, and the notice tests fail with the row taken out | Met | - | a756756b |
| AC-024 | REQ-016 | Given nothing left today, When the header draws, Then it names the next meeting of the coming days outside the reminder window, or says none is left | `app/native/tests/transcriber-tests/today-band-tests.swift:162` and `app/native/tests/transcriber-tests/today-band-tests.swift:360` pass, and the first fails with the old event window | Met | - | a756756b |
| AC-025 | REQ-014 | Given a selected card on the narrow page or at 150 percent, When Command-L, Shift-Command-M or a key of the open Actions panel is pressed, Then it runs as on the wide page | `app/native/tests/transcriber-tests/today-band-tests.swift:529` and `app/native/tests/transcriber-tests/today-band-tests.swift:612` pass | Met | - | 0cc609ef |
| AC-026 | REQ-014 | Given a page without a preview pane, When a meeting card or finished row is clicked once, Then the meeting opens, and an event card is only selected | `app/native/tests/transcriber-tests/today-band-tests.swift:549` and `app/native/tests/transcriber-tests/today-band-tests.swift:612` pass | Met | - | 0cc609ef |
| AC-047 | REQ-013 | Given Icons or Columns with a folder or All meetings marked, When a meeting shortcut is pressed or the Actions panel opens, Then no meeting is reached, on the narrow page as on the wide one, and a delete question names its meeting | `app/native/tests/transcriber-tests/today-band-tests.swift:589` and `app/native/tests/transcriber-tests/today-band-tests.swift:608` pass, and `app/native/tests/transcriber-tests/activity-list-layout-tests.swift:124` holds the question | Met | - | 976eb53a |
| AC-048 | REQ-013 | Given a live card or row whose meeting is not the one that records, When its actions show, Then Stop, Pause and the capture mode are not offered, and the menu names the meeting that records | `app/native/tests/transcriber-tests/today-band-tests.swift:623` passes | Met | - | 976eb53a |
| AC-049 | REQ-014 | Given the Icons view on the narrow page or at 150 percent, When it holds more folders than one row, Then every folder and the fold button of the band stand inside the window | `app/native/tests/transcriber-tests/today-band-tests.swift:682` passes, and `app/native/tests/transcriber-tests/today-band-tests.swift:754` in the zoom run. Render `01j-meetings-grouped-narrow-150.png` | Met | - | 976eb53a |
| AC-050 | REQ-013 | Given a next event with a call and nothing recording, When Command-T is pressed with the band open, folded or on the narrow page, Then that call is joined in one press, and while a meeting records or nothing can be joined the card is selected | `app/native/tests/transcriber-tests/meetings-list-layout-tests.swift:894`, `app/native/tests/transcriber-tests/today-band-tests.swift:545` and `app/native/tests/transcriber-tests/today-band-tests.swift:623` pass. The join itself opens a call, so no test runs it | Met | - | 976eb53a |
| AC-051 | REQ-013 | Given a left-over recording status beside the meeting that records, When Command-T, the narrow list or the scrolling row look for the live meeting, Then they take the one that records | `app/native/tests/transcriber-tests/meetings-list-layout-tests.swift:907`, `app/native/tests/transcriber-tests/today-band-tests.swift:623` and `app/native/tests/transcriber-tests/design-review-experimental-tests.swift:221` pass | Met | - | 976eb53a |
| AC-052 | REQ-013 | Given a page without a preview pane, When Stop or a capture icon of a card is clicked, Then the meeting does not open as well | `app/native/tests/transcriber-tests/today-band-tests.swift:659` passes | Met | - | 976eb53a |
| AC-018 | REQ-012 | Given the Meetings list, a nested folder, a narrow window or an opened meeting, When a part of the path is clicked, Then its place opens without the old selection and Back returns, and When the pointer rests on a part, Then no part moves, and Given a search, a person filter, People or an activity feed, When a part is clicked, Then none of them stays, and Given a list scrolled down with its first row selected, When a part is clicked, Then the list stands at its top | `app/native/tests/transcriber-tests/path-bar-navigation-tests.swift:299` and the tests under it send real mouse events and pass, and failed at 702ff130 or without the resets. Renders `path-bar.png`, `01q-folder-browser-path-hidden.png` and `01d-meetings-narrow-root.png` | Met | - | 4fe30f34 |

`Verified-At` stays last because `check-completion.sh` reads Status and Waiver by position. When a row turns `Met`, write the commit its evidence was observed at, plus `:<digest12>` when the rule hands one out, so EVIDENCE_STATE_FINGERPRINT can warn once a watched path moves past it.

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met` or `Unmet`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation:
the point of a waiver is that someone recorded the reasoning, so an unbacked
waiver is treated as an unmet criterion rather than as a pass.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT
<!-- FILL: Write Yes or No and one sentence. Name a criterion by its id only when it blocks closure. Never write a count of criteria or an id range, because every added row makes it wrong. GOOD: No. AC-002 is unmet. WEAK: All eight criteria AC-001 to AC-008 are met. -->

**Closeable:** No

The criteria of the notes editor are open until its rebuild lands.
<!-- /ANCHOR:closure -->
