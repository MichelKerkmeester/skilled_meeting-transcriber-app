---
title: "Feature Specification: Meeting page and notes"
description: "The meeting page hides its actions at the bottom, notes carry a fixed toolbar over empty notes, header crumbs are dead, and a transcript row cannot name its speaker. This packet fixes all five operator reports from 2026-12-21."
trigger_phrases:
  - "meeting page and notes"
  - "floating notes toolbar"
  - "notes divider block"
  - "meeting header breadcrumbs"
  - "assign speaker from transcript"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Meeting page and notes

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | In progress |
| **Created** | 2026-12-21 |
| **Branch** | `w120`, first landing on `repair` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The operator reported five faults on the meeting page on 2026-12-21. Copy notes, Ask and Actions sit in a bar along the bottom, the notes toolbar is fixed over empty or unfocused notes and can overflow the pane, a `***` line stays raw text, the header crumbs do nothing when clicked, and a transcript row offers no way to say who a speaker is.

### Purpose
The meeting page carries its actions at the top, notes show no chrome until text is selected, dividers render and copy back as raw Markdown, crumbs and history navigate, and a speaker can be named from any transcript row.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ grep -n "placement: .footer" app/native/sources/native-app/meeting-detail-view.swift   (at 1cdab970)
three hits, all in pageActionBar: the page action bar is drawn as a footer.
$ grep -n "hasMenu: false" app/native/sources/native-app/meeting-detail-view.swift       (at 1cdab970)
the Meetings and folder crumbs are built with hasMenu false and no tap action.
$ grep -n "TranscriberNotesToolbar(model" app/native/sources/native-app/notes-block-editor.swift  (at 1cdab970)
one hit at the top of NotesBlockEditor.body: the toolbar is always drawn above the document.
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Move the meeting page action bar into the header block under the path bar and stop the sidebar count from wrapping.
- Replace empty notes with an inline empty state and an Add notes button on the live, processing and finished pages.
- Replace the fixed notes toolbar with a compact bar that floats over a text selection, and render `***`, `---` and `___` lines as dividers that copy back unchanged.
- Make header crumbs links and walk one app-wide page history with the chevrons and Command-[ and Command-].
- Put the Today band back above the merged meetings browser, with compact, folded and calendar access states.
- Give every row that opens a place in the meetings browser a newest meeting line and one height.
- Make every part of the path a link on the Meetings list, in a folder, on the narrow page and on an opened meeting, with the folder menus behind a caret that keeps its room.
- Open a people picker on the shared action panel from a transcript row's speaker, on the transcript tab and the live transcript pane.

### Out of Scope
- The floating meeting transcript panel's bubbles - its rows use a separate bubble view with no speaker names model, so it stays for a follow-up.
- Undo and redo rows in the Actions panel - the page Actions panel has no access to the editor's undo manager, so undo stays on the keyboard and the Edit menu.

### First Landing

The packet lands in two parts. Four reviews found ways to lose text in the new notes editor, so that part is being rebuilt and the rest lands first.

- **In the first landing**: REQ-001, REQ-004, REQ-005 and REQ-009, the sidebar count of REQ-007 and the single spinner in the processing row.
- **Still open**: REQ-002, REQ-003, REQ-006, REQ-008, REQ-010, REQ-011 and the code mark label of REQ-007.
- The notes editor, the notes toolbar and the way notes are saved are byte for byte those of `7cd0328d`. No file named `notes-*` under the app sources changes.
- REQ-006, the empty notes row with Add notes, needs the rebuilt editor. In the present editor text typed into empty notes reaches no block and is not saved, so a button that leads there would invite the loss. The fault is older than this packet.

### Recording Start

On 2026-12-22 a recording of the operator did not start. macOS asked for system audio, `AudioDeviceStart` waited 30.4 seconds for the answer, and the start counted that wait against its 20 seconds while the microphone waited behind it. The page showed Recording 00:00 with a waveform all the time. REQ-017 to REQ-019 cover the repair, which is separate from the notes editor.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/native/sources/native-app/meeting-detail-view.swift` | Modify | Header action bar, crumb navigation, empty notes, speaker picker wiring |
| `app/native/sources/native-app/notes-block-editor.swift` | Modify | Floating bar placement, divider display, hover handles |
| `app/native/sources/native-app/notes-block-document.swift` | Modify | Divider markers `***`, `---`, `___` |
| `app/native/sources/native-app/design-system/organisms/notes-toolbar.swift` | Modify | Floating bar groups and overflow |
| `app/native/sources/native-app/design-system/molecules/empty-state.swift` | Modify | Inline layout |
| `app/native/sources/native-app/design-system/molecules/transcript-turn.swift` | Modify | Speaker menu trigger |
| `app/native/sources/native-app/design-system/molecules/pane-header.swift` | Modify | Crumb links |
| `app/native/sources/native-app/meetings-today-overview.swift`, `today-finished-group.swift`, `meetings-list-layout.swift`, `calendar-monitor.swift`, `models.swift` and the settings files | Modify | Today band, its layout, calendar access and the two stored choices |
| `app/native/sources/native-app/design-system/organisms/meetings-folder-browser.swift`, `meetings-list-layout.swift` | Modify | Path parts as links, carets, the folded list and the rules behind them |
| `app/native/sources/native-app/transcript-speaker-picker.swift` | Create | Picker sections and one-line split |
| `app/native/sources/native-app/app-state.swift`, `controller.swift`, `dashboard-root-view.swift`, `meetings-view.swift`, `insights-view.swift` | Modify | App-wide page history |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:watch-set -->
### Watch Set
```text
app/native/sources/native-app/meeting-detail-view.swift
app/native/sources/native-app/notes-block-editor.swift
app/native/sources/native-app/design-system/organisms/notes-toolbar.swift
app/native/sources/native-app/transcript-speaker-picker.swift
```
<!-- /ANCHOR:watch-set -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The meeting page draws Copy notes, Ask and Actions in the header block under the path bar on every meeting state, and no bar along the bottom. Copy and Ask appear only there, and the row beside the tabs keeps the actions of its tab. |
| REQ-002 | No notes editor draws a fixed toolbar. A compact bar appears only while text is selected, above the selection or below it near the top edge, inside the prose column. |
| REQ-003 | A line of three or more `*`, `-` or `_` characters renders as a divider when typed, pasted or loaded, also right under a text line, and the serialized Markdown keeps the line byte for byte. |
| REQ-004 | Clicking the Meetings part of the path opens the library root and a folder part opens that folder. Back and forward walk one page history, and each step moves it by exactly one real visit. |
| REQ-011 | The saved notes load back as they were shown after any edit, whatever line ending they are stored with, and an edit changes only the lines it touches. |
| REQ-017 | The microphone records without waiting for system audio. System audio joins at its true place on the same clock, or is named as refused and can be asked for again. Time in which macOS shows a question does not count against a start. |
| REQ-018 | Until sound is recorded the page and the pill say Starting and what the start waits for. A failed start names its cause in one sentence and offers Try again and Record with the microphone only. |
| REQ-019 | A failed start leaves no meeting with the status recording. The next launch settles old rows without audio and text and touches no other. |
| REQ-020 | System audio counts as granted only after macOS stored that answer, so Settings and setup ask before a meeting does. |
| REQ-005 | Clicking a transcript row's speaker opens an action panel people picker with search and a New person row. A pick names every line, Just this line splits one line, and You and Others take per-line picks only. |
| REQ-012 | On every page with a path bar one click on a part before the last opens that place at its top level, without the old selection, and Back returns. The last part opens a selected folder that is not open yet and is plain otherwise. The folder menu sits behind a caret and a right click, the folded middle lists the hidden parts, and pointing at the path moves nothing. The click ends the search and the person filter, leaves People or an activity feed, and shows the list from its top, also when its place was already open. On a narrow window the library root lists its places and a folder its subfolders. |
| REQ-008 | The text on screen always equals what the notes document draws, so typing, pasting, joining lines, undo and redo save exactly what shows. Text typed into empty notes is saved. |
| REQ-021 | With Always or Ask every time a meeting that a crash, a force quit or a power loss interrupts keeps its audio. The next launch makes the file playable and attaches it or asks, and nothing is deleted before that has succeeded, also with two recordings, a launch that is cut off and a full disk. |
| REQ-022 | An in-person meeting whose microphone stops without a report raises the microphone notice and asks for a handoff within a few seconds. A silent room and a pause raise nothing. |
| REQ-014 | The Today band stands above the list across the full width at All meetings and the Meetings root, in Icons, List and Columns, with recorded, processing, live and upcoming meetings as cards, the finished group and the day line. Every card action and key works, and the band and the Up next line never show together. |
| REQ-015 | The list keeps at least half of the page at 1225 by 800, at 100 and at 150 percent zoom. The band folds with a visible control and remembers it. |
| REQ-016 | The band never vanishes without a word. Without calendar access it keeps today's recorded meetings and names what is missing with one button, a closed row stays closed and returns in Settings, access works without a restart, and with nothing left today the header names the next meeting of the coming days. |

### P0 - Today band, added 2026-12-22

The operator asked for the day view back on the Meetings page. Packet 112 had cut it down to the Up next line as a default pending the operator. REQ-012 belongs to a sibling lane of this packet.

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-006 | Empty notes show one quiet line with an Add notes button and no editor frame or toolbar, on the live, processing and finished pages. |
| REQ-007 | The code mark label and the sidebar count never wrap. |
| REQ-009 | The meeting Actions panel opens under the header button that opens it. |
| REQ-010 | List and task markers draw as soon as the notes open and sit on their text line. |
| REQ-013 | Every row that opens a place, All meetings, Unfiled and each folder, in every column, state and width, has a second line naming its newest meeting and the same height. An empty place reads "No meetings". Operator request of 2026-12-22. |
| REQ-030 | The arrows, Command-[ and Command-], the mouse buttons and the swipe walk one history. It leaves out deleted meetings and folders. Back returns to the chat a meeting was opened from, and to Meetings when no page came before. Under an open search or meeting reminder no key changes the page or starts a recording. |
| REQ-031 | The people picker lists everyone in People and finds them by typed text. New person with a name someone has chooses that person. A name that was not saved is reported as not saved, and a split line gets its speaker back. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: Two gate runs pass with zero failures and equal counts at or above 3800 tests.
- **SC-002**: The re-taken renders of the meeting page, the notes editor and the changed components show each fix, and `check_set.py` and `check_readme_images.py` pass.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | `SpeakerAssignmentService` and `MeetingSpeakerNamesModel` | A refused write leaves the old name | The model reports the failure and the toast offers Undo for a saved pick |
| Risk | A one-line split rewrites the stored transcript | Med | `relabel` changes only a line that opens with the label, and Undo restores the original text |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: Block frames are re-measured on scroll so the floating bar and handles track the text. No measurement was taken, so this is judged by eye in the renders.

### Security
- **NFR-S01**: Fixtures and renders use invented names only. No meeting content leaves the app.

### Reliability
- **NFR-R01**: A failed speaker write reports in a toast and leaves the transcript unchanged.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: empty notes show the inline empty state, and a caret with no selection shows no bar.
- Maximum input: a selection near the editor's top edge places the bar below it, and a wide selection clamps the bar inside the prose column.
- Failure path: a per-line pick on a turn split out of a longer line returns nil from `relabel`, and the page says the line could not be split.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 16/25 | About 20 Swift files, one new file, docs and renders |
| Risk | 10/25 | Transcript rewrite on a one-line split, guarded and undoable |
| Research | 6/20 | Existing assignment, panel and history paths reused |
| **Total** | **32/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

Defaults taken for the Today band, pending the operator:
- The band covers the whole of today and names the next meeting up to three days ahead, also with a reminder window of six or twelve hours.
- A folder with a meeting of today shows a band of its own meetings, without events, as it did before packet 112. Unfiled shows none, as before.
- With a folder, Unfiled or All meetings marked in Icons or Columns, the preview pane of a narrow page names no meeting.
- Where no preview pane shows, one click on a meeting card or a finished row opens the meeting, as before packet 112. An event card is only selected.
- A folder and Unfiled show no band.
- A setup for dictation only never shows the row about calendar access.
- Command-T selects a card in the open band and starts the event in the folded line.
- The band is compact when the page is lower than 620 points at actual size.

Decided by the operator on 2026-12-22: Command-T joins the next meeting in one press, also with the band open and on the narrow page. While a meeting is recorded, or when nothing can be joined, it selects the card. The folded band has no card to select, so there it runs the action its line names, as before.

- Should the selection bubble component be retired now that the notes editor no longer draws it? Left for the operator.
<!-- /ANCHOR:questions -->

---
