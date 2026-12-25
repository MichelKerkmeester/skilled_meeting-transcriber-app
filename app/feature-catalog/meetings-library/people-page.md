---
title: "People page"
description: "The People screen lists the voices this Mac remembers as a sortable table with every field on its row, a name and an email that edit in place, a voice that plays on Space and meetings that fold out under the row."
trigger_phrases:
  - "people page"
  - "stored voices"
  - "voice memory page"
  - "people sidebar destination"
version: 1.0.0.0
---

# People page

## 1. OVERVIEW

The People screen lists the voices this Mac remembers as a sortable table with every field on its row, a name and an email that edit in place, a voice that plays on Space and meetings that fold out under the row.

A user opens it from the "People" item in the sidebar. The default order puts that item directly after "Templates" and directly before "Dictionary" in the Library section. "Chat" sits in the App section.

---

## 2. HOW IT WORKS

### The sidebar item

The sidebar row reads "People" and uses the `person.text.rectangle` symbol. `SidebarOrder.tabs` restores a saved order, drops duplicates and appends a destination that the saved order does not name, so an order saved before the page existed shows "People" at the end of the list. Dragging the row or choosing "Move up", "Move down" and "Reset sidebar order" writes the saved order.

### The search bar, the scope and the sort

The screen opens with the 48 point search bar the other list screens use: "Search people or emails…" on the left and two chips on the right. The scope chip reads "Everyone" and offers "Everyone", "Named voices" and "Unnamed voices". The sort chip names the sort, such as "Sort: Name, A to Z", and its menu lists every column under "Sort by" and the two directions of the active one under "Order". Typing keeps the rows whose words hold every word of the search, a person by name or email address and an unnamed voice by its speaker label or its meeting title, and tints the match in the name. A search or a scope with no rows keeps the header and shows "No matching people" under it.

### The table

The page is a Finder list view: one table under a 28 point header that reads "Name", "Email", "Source", "Meetings", "Last met" and "Voice". A click on a header sorts by that column and a second click reverses it, with a small arrow after the active name. A name or an email sorts from A, a count or a date from the top, as Finder sorts names up and dates down. Names compare without case or accents, an empty email sorts last both ways, and a tie falls back to the name. The sort chip and the header always agree, and the sort is kept for the next visit, as the zoom level is.

Two groups follow, each opened by a small line with its title and count. "Needs a name" comes first in amber with a dot and, while the hint fits, the words "Play a sample to identify the speaker", because a voice nobody named is the one thing to do here, and the sort never moves it. Its rows read "Who is Speaker 3?" with a question mark in the circle, the meeting the voice was heard in, which opens that meeting, "1" under Meetings, the day it was heard under Last met and a play button for its own sample. The group keeps the 20 most recent voices, and when more exist a line under them reads "Showing the 20 most recent unnamed voices." "Voices" follows in gray, one 36 point row per person with a confirmed voice, in the chosen sort.

A person's row shows a fold triangle, the initials in a 22 point circle, the name, the email address or "No email", where the address came from as a neutral badge ("Contacts", "Calendar", "Manual" or "Local"), the number of meetings the person took part in, right-aligned in a fixed column, the day last met ("Today" or a date such as "09.12.2026") and the voice: a round play button, the sample drawn as bars and the count, such as "3 samples". A meeting counts once for a person, whether the person was a participant, a named speaker or a confirmed voice in it, and a deleted meeting does not count. Last met reads the newest of those same meetings, so it never falls behind the newest meeting the row folds out. The Meetings and Voice columns keep fixed widths, so the play buttons and sample bars line up down the table, and the selection plate stays inside the list edges when the scroller shows.

The column headings stay in place while the rows scroll under them. A search or scope that finds nothing, a failed read and the empty page show the shared empty state with one button that leads on.

### Editing an email

The email is a field like the name. A click on it, or "Edit email" in the action bar or the Actions panel, puts the caret in it, with "name@example.org" as the placeholder when there is none. Return saves the address, Tab and Shift-Tab move between the name and email fields, and Escape puts the stored address back. An empty field clears the hand-set address. A malformed address keeps the field open and shows "Enter a full address like name@example.org." under the row, and moving to another field brings the caret back to it. Only Escape or Cancel puts the stored address back. A hand-set address is kept as the person's own identifier, shows first on the row with the "Manual" badge, and calendar sync never replaces it or renames the person through it.

In a narrow window the columns give way in turn: Source first, then Email, Last met and Meetings, so the name that edits and the voice that plays stay at every width, at 200 percent zoom as at the 520 point minimum window. While an address is typed, its field stands in the Email column or on a line under the name when that column has no room. It is the same field in both places, so the caret stays when a zoom, the window or a longer address moves it.

### Editing a name

The name is a field at every moment, plain text at rest, a hairline while the pointer is on the row and a raised field well while it holds the caret. A click puts the caret in it, as Return and Command R do on the selected row, as Finder renames on Return. Return saves and gives the keyboard back to the search field, and so does leaving the name by a click elsewhere, unless the name is refused. A refused name keeps its text, the caret and the reason under the field. Escape puts the stored name back first and leaves the field on a second press. Tab and Shift-Tab move to the next or the previous name the table can edit. The bar reads "Save" while a name is being edited. Speaker names in every meeting follow the new name, and the bar says "Renamed to" with the name. A name that is empty is refused with "A name can't be empty", and a name another person already has with "Someone else already has that name. Choose another name." A name that Contacts owns shows a lock and no field: a click or Rename says that the name comes from Contacts and is changed there, while Return (the primary action, Edit email) opens the email field, because Contacts writes it again the next time the person is added to a meeting.

### Keys, playing and folding

The first row is selected when the screen opens. Up and down move the selection and a click selects. Space plays the selected row's voice and stops it on a second press, as Quick Look previews a file, while the search field is empty, so a name with a space can still be typed into a search. A person plays the newest stored sample, an unnamed voice its own. A refusal leaves a note in the bar, such as "No kept recording is known to hold this sample, so it cannot play." The Right Arrow key folds the person's meetings out under the row and the Left Arrow key folds them in, while the search is empty, as Finder opens a folder in list view. The triangle does the same on a click. The folded rows list up to five meetings, newest first, under a thin indent guide, with their day in the Last met column and its type, and a click opens one. When there are more, a last row such as "Show 20 more" is a visible button, and a click on it folds out the next twenty in place. "Open a meeting" in the Actions panel still lists them all. On an unnamed voice Return opens its meeting, where "Who is this" names the label.

### Until the first read, empty and failed states

Until the first read finishes, the screen shows a small progress indicator. A finished read with no voices shows "No people yet" above "Name a speaker in a meeting to keep a voice sample on this Mac." and the line "An agent can name speakers too, with transcriber-cli speakers assign.". When "Remember voices" is off it shows "Voice memory is off" above "Turn on Remember voices in Settings, under Meetings, to keep voice samples." A first read that fails shows "Voices could not be loaded." in the place of the table. A later read that fails keeps the table on screen and pins that note at the bottom of the screen. While the screen is shown, a name or a voice changed elsewhere, at a meeting's stop, in a meeting view or in a review, reloads the table and any meetings folded out.

### The action bar and the panel

The action bar heads the page, above the search bar, and reads "People" with the totals beside it, such as "4 people · 1 unnamed". On the right it shows "Edit email" while a person is selected, or "Play" with Space on an unnamed voice, the primary action with Return ("Rename" for a person, "Edit email" when Contacts owns the name and "Name voice" for an unnamed voice), "Ask" with Command J and "Actions" with Command K. When the window is too narrow for all of them beside the totals, the bar gives up "Play" and "Ask" first and then "Edit email", which stay in the Actions panel, so the totals, the primary action and "Actions" are whole at the 520 point minimum window. While a name or an email holds the caret the bar carries the shared edit session: the person and the field, such as "Jordan Vale · Email", "Editing" until the text changes and then "Unsaved" with a warning dot, one "Cancel" with Escape and one "Save" with Command S. Return still saves the field. A malformed email adds "1 error" to the bar, which puts the caret back in the email, and Save stays off until the text changes. Cancel puts the stored value back and returns the keyboard to the row in one step. In a narrow window the person, the field, "Unsaved" and the error take a line of their own above "Cancel", "Save", "Ask" and "Actions", so none of them is cut.

Command K opens the action panel. For a person it lists "Rename" (Command R), "Edit email", "Play sample" (Space), "Show meetings" or "Hide meetings" (the Right or Left Arrow), "Merge with" (Command Shift M), "Open a meeting", "Delete a sample" and "Forget voice…" (Control X), the last two in coral. For an unnamed voice it lists "Name voice" with Return and "Play sample". Under them, for the screen, come "Ask about meetings" (Command J), "Review older meetings…", "Voice settings and calibration…" and "Forget all voices…". A right click on a row offers the same row actions. The keys are checked against the app menu, so none takes a key a menu item owns.

"Merge with" lists the people who share a contact or an email address with the selected person and merges the two after the same "Merge these people?" confirmation as the people directory, keeping the name chosen there. The kept person is then selected. It is dimmed when nobody shares one.

### Voice settings and calibration

"Voice settings and calibration…" opens a sheet with what the screen drew below its lists before it became a list. "Speaker names" names the switches "Remember voices", "Name speakers automatically" and "Show live speaker names", which live in Settings only, and its "Open Settings" button closes the sheet and opens Settings at Meetings. Then follow "Older meetings" with "Review older meetings" and, after a finished review, "Undo last review"; "Calibration" with the threshold table; and "Voice data" with "Forget all voices". "Done" closes it. "Review…" closes this sheet first and opens the review sheet once it has gone, so two sheets never swap in place. A failed "Forget all voices" leaves the selected person, the sample list and the calibration table as they were and adds "Voices could not be forgotten.".
### Library page review

The Voices board governs the page. Unnamed voice rows show the speaker label on line one and a calendar icon with the meeting title on a labelled second line, so the title stays with the speaker when columns collapse at 200 percent zoom and at the 520 point minimum width; decorative sample bars give way before the title and Play stays beside the name with its Space hint. The action panel explains which name can change, uses the single verb Rename for named people and states why Merge is disabled when no duplicate shares a contact or email. Delete a sample stays separate from Forget voice. The editing bar shows the editing context and an Esc hint beside Save instead of library totals, a folded meeting date aligns under Last met, and focus stays on the person after Save or Cancel. The empty state links to Meetings, explains how to begin and keeps the agent CLI guidance in help. The compact bar keeps the unnamed split such as "12 people · 2 unnamed". People names use the shared `TranscriberSearchHighlightLogic` highlight.

---

An empty People page shows the shared borderless `TranscriberEmptyState` with "No people yet" and "Name a speaker in a meeting to keep a voice sample on this Mac.", a "Start meeting" action with its Command-N key cap and an "Import audio" action. Both actions come from the shared `TranscriberCreationActions` pair, with their titles and shortcut owned there, shared with the empty Meetings library. When a transcript still holds a generic speaker label with no applied name it adds a route to that meeting. The scope and sort chips, the search field and the outlined icon tile stay hidden while the collection is truly empty, command syntax stays in help, the local voice sample note is explained where a speaker is named and the action bar reads "People" with the Start meeting primary action beside Ask and Actions.

The Meetings column also leaves whenever the Name column is narrower than an unnamed voice's meeting title, at any width.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/people-view.swift` | Handler | line 50: PeopleView draws the search bar with its scope and sort chips, the table, the panel and the dialogs, and publishes the action bar |
| `native/sources/native-app/people-view.swift` | Handler | line 463: table draws the header, the pinned and the named groups, the rows and the folded meetings |
| `native/sources/native-app/people-view.swift` | Handler | line 747: submitEdit saves an edited name through the store or says why it cannot |
| `native/sources/native-app/people-view.swift` | Handler | line 850: play plays or stops the selected row's voice on Space or its play button |
| `native/sources/native-app/people-view.swift` | Handler | line 948: toggleFold folds a person's meetings out or in |
| `native/sources/native-app/people-view.swift` | Handler | line 1002: itemActions lists the panel actions of a person or an unnamed voice, which a right click offers too |
| `native/sources/native-app/people-view.swift` | Handler | line 1255: settingsSheet holds the row that opens the switches in Settings, the review, the calibration and the voice data |
| `native/sources/native-app/people-view.swift` | Handler | line 1366: lastReviewRow draws "Undo last review" once a review finished and shows the caption of an undo that failed |
| `native/tests/transcriber-tests/design-review-experimental-tests.swift` | Automated test | line 16: DesignReviewExperimentalTests covers the empty People starting points, unnamed meeting route, hidden chips and keyboard focus contract |
| `native/sources/native-app/people-table-layout.swift` | Shared | line 60: PeopleTable holds the columns and the order they give way in, the sort, the cell words and the keys |
| `native/sources/native-app/people-table-layout.swift` | Shared | line 748: PeopleTableWidthMemory keeps the measured cells of the table between the steps of a window resize, keyed by the rows, the open edit, the day, the zoom and the font, so a step that changes none of them only shares the new width out |
| `native/sources/native-app/people-table-layout.swift` | Shared | line 30: PeopleSort is the column and direction, kept per page in the user defaults |
| `native/sources/native-app/people-table.swift` | Handler | line 55: PeopleTableRow draws a person's row with the fold triangle, the name field or its Contacts lock, and every field |
| `native/sources/native-app/people-table.swift` | Handler | line 315: PeopleVoiceCell draws the play button, the sample bars and the sample count |
| `native/sources/native-app/people-table.swift` | Handler | line 388: PeopleVoiceTableRow draws an unnamed voice pinned above the people |
| `native/sources/native-app/people-list-layout.swift` | Shared | line 66: PeopleListLogic builds the sections and filters them by search and scope |
| `native/sources/native-app/people-list-layout.swift` | Shared | line 13: PeopleShortcuts names the keys the table answers itself |
| `native/sources/native-app/people-view-model.swift` | Shared | line 276: PeopleViewModel reads the people with their email, source and meeting counts and the unnamed voices, folds out meetings, finds the sample a row plays, and renames and merges |
| `native/sources/native-app/design-system/organisms/editable-table.swift` | Shared | The shared header, sort chip, text cell, group line, disclosure triangle and folded-out row the table is built from |
| `native/sources/native-app/person-voice-detail-view.swift` | Handler | line 88: ForgetAllVoicesButton holds the "Forget all voices" control and its confirmation |
| `native/sources/transcriber-core/speaker-identity-store.swift` | Shared | line 1240: meetingCountsByPerson counts the meetings of each person |
| `native/sources/transcriber-core/speaker-identity-store.swift` | Shared | line 1320: meetingPersonFacts reads the first email address and the strongest source of every person, read only |
| `native/sources/transcriber-core/speaker-identity-store.swift` | Shared | line 335: MeetingPersonEmail checks a typed address and names the hand-set identifier |
| `native/sources/transcriber-core/speaker-identity-store.swift` | Shared | line 1260: lastMeetingStartByPerson reads the newest meeting of each person by every route |
| `native/sources/transcriber-core/speaker-identity-store.swift` | Shared | line 1355: setManualEmail stores, replaces or clears the hand-set email of a person |
| `native/sources/native-app/people-view.swift` | Handler | line 758: store saves a typed email or keeps the field open with the format error |
| `native/sources/transcriber-core/speaker-identity-store.swift` | Shared | line 1385: renamePerson stores a new name and refuses an empty, taken or Contacts name |
| `native/sources/native-app/sidebar-order.swift` | Shared | line 12: SidebarOrder keeps the saved order that decides where "People" sits |
| `native/sources/native-app/design-system/organisms/sidebar-view.swift` | Handler | line 1495: sidebarItem draws the navigation row that opens a destination, with its drag source and its reorder menu |
| `native/sources/native-app/dashboard-root-view.swift` | Handler | Routes the "People" destination to `PeopleView` and draws its action bar |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/people-table-tests.swift` | Automated test | Checks every column's sort both ways, the empty email last, the unnamed voices pinned above the sort, the header clicks, the kept sort, the name commit and revert, Return, Space and the side arrows, Tab over the names, the columns a narrow window drops, the email search, the cell words, the email and source read of each person, and that the width memory measures the cells once over 96 widths that change no row |
| `native/tests/transcriber-tests/people-list-layout-tests.swift` | Automated test | Checks the two sections, unnamed first, the scope, the search, the bar words, Return and the first selection, the keys against the app menu, the bottom edge, the meeting counts, the rename rules and the model's rename and merge |
| `native/tests/transcriber-tests/action-bar-header-tests.swift` | Automated test | Checks that the action bar heads the page with the smaller title and that the panel drops from it |
| `native/tests/transcriber-tests/people-view-model-tests.swift` | Automated test | Checks the people list with its sample counts, an unnamed voice row, a forgotten voice, the calibration summary and that each switch writes the same config field as Settings |
| `native/tests/transcriber-tests/people-sidebar-order-tests.swift` | Automated test | Checks that People sits between Templates and Chat in SidebarOrder.defaults, that an older saved order gains it at the end and that it moves like any other destination. |
| `native/tests/transcriber-tests/speaker-people-page-tests.swift` | Automated test | Checks the failed first read, the sample read error that clears on a new selection, the 20 row limit on unnamed voices, a failed forget that keeps the selection, and a failed forget that keeps the calibration summary |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/people-page.md`
- Origin: fork-added (people-page)

Related references:
- [voice-samples.md](voice-samples.md) - The samples a person's row plays
- [older-meeting-speaker-review.md](older-meeting-speaker-review.md) - The review "Review older meetings…" opens
- [voice-match-calibration.md](voice-match-calibration.md) - The threshold table the calibration section shows
