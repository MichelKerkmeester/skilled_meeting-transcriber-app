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

A user opens it from the "People" item in the sidebar. The default order puts that item directly after "Meetings" and directly before "Chat".

---

## 2. HOW IT WORKS

### The sidebar item

The sidebar row reads "People" and uses the `person.text.rectangle` symbol. `SidebarOrder.tabs` restores a saved order, drops duplicates and appends a destination that the saved order does not name, so an order saved before the page existed shows "People" at the end of the list. Dragging the row or choosing "Move up", "Move down" and "Reset sidebar order" writes the saved order.

### The search bar, the scope and the sort

The screen opens with the 48 point search bar the other list screens use: "Search people or emails…" on the left and two chips on the right. The scope chip reads "Everyone" and offers "Everyone", "Named voices" and "Unnamed voices". The sort chip names the sort, such as "Sort: Name, A to Z", and its menu lists every column under "Sort by" and the two directions of the active one under "Order". Typing keeps the rows whose words hold every word of the search, a person by name or email address and an unnamed voice by its speaker label or its meeting title, and tints the match in the name. A search or a scope with no rows keeps the header and shows "No matching people" under it.

### The table

The page is a Finder list view: one table under a 28 point header that reads "Name", "Email", "Source", "Meetings", "Last met" and "Voice". A click on a header sorts by that column and a second click reverses it, with a small arrow after the active name. A name or an email sorts from A, a count or a date from the top, as Finder sorts names up and dates down. Names compare without case or accents, an empty email sorts last both ways, and a tie falls back to the name. The sort chip and the header always agree, and the sort is kept for the next visit, as the zoom level is.

Two groups follow, each opened by a small line with its title and count. "Needs a name" comes first in amber with a dot and the words "stays on top whatever the sort", because a voice nobody named is the one thing to do here, and the sort never moves it. Its rows read "Who is Speaker 3?" with a question mark in the circle, the meeting the voice was heard in, which opens that meeting, "1" under Meetings, the day it was heard under Last met and a play button for its own sample. The group keeps the 20 most recent voices, and when more exist a line under them reads "Showing the 20 most recent unnamed voices." "Voices" follows in gray, one 36 point row per person with a confirmed voice, in the chosen sort.

A person's row shows a fold triangle, the initials in a 22 point circle, the name, the email address or "No email", where the address came from as a neutral badge ("Contacts", "Calendar", "Manual" or "Local"), the number of meetings the person took part in, right-aligned in a fixed column, the day last met ("Today", "9 Dec", or "6 Nov 2024" in another year) and the voice: a round play button, the sample drawn as bars and the count, such as "3 samples". A meeting counts once for a person, whether the person was a participant, a named speaker or a confirmed voice in it, and a deleted meeting does not count. Last met reads the newest of those same meetings, so it never falls behind the newest meeting the row folds out. The Meetings and Voice columns keep fixed widths, so the play buttons and sample bars line up down the table, and the selection plate stays inside the list edges when the scroller shows.

### Editing an email

The email is a field like the name. A click on it, or "Edit email" in the Actions panel, puts the caret in it, with "name@example.com" as the placeholder when there is none. Return saves the address, Tab and Shift-Tab move between the name and email fields, and Escape puts the stored address back. An empty field clears the hand-set address. A malformed address keeps the field open and shows "Enter an email like name@example.com." under the row, and leaving the field puts the stored address back with "Email not saved." in the bar. A hand-set address is kept as the person's own identifier, shows first on the row with the "Manual" badge, and calendar sync never replaces it or renames the person through it. The bar reads "Editing email of" with the name while the field holds the caret.

In a narrow window the columns give way in turn: Source first, then Email, Last met and Meetings, so the name that edits and the voice that plays stay at every width, at 200 percent zoom as at the 520 point minimum window.

### Editing a name

The name is a field at every moment, plain text at rest, a hairline while the pointer is on the row and a raised field well while it holds the caret. A click puts the caret in it, as Return and Command R do on the selected row, as Finder renames on Return. Return saves and gives the keyboard back to the search field, and so does leaving the name by a click elsewhere. Escape puts the stored name back first and leaves the field on a second press. Tab and Shift-Tab move to the next or the previous name the table can edit. The bar reads "Save" while a name is being edited. Speaker names in every meeting follow the new name, and the bar says "Renamed to" with the name. A name that is empty is refused with "A name can't be empty", and a name another person already has with "Someone else already has that name. Choose another name." A name that Contacts owns shows a lock and no field: a click or Return says that the name comes from Contacts and is changed there, because Contacts writes it again the next time the person is added to a meeting.

### Keys, playing and folding

The first row is selected when the screen opens. Up and down move the selection and a click selects. Space plays the selected row's voice and stops it on a second press, as Quick Look previews a file, while the search field is empty, so a name with a space can still be typed into a search. A person plays the newest stored sample, an unnamed voice its own. A refusal leaves a note in the bar, such as "The recording of this meeting is not kept, so this sample cannot play." The Right Arrow key folds the person's meetings out under the row and the Left Arrow key folds them in, while the search is empty, as Finder opens a folder in list view. The triangle does the same on a click. The folded rows list up to five meetings, newest first, under a thin indent guide, with their day in the Last met column and its type, and a click opens one. When there are more, a last row such as "Show 20 more" is a visible button, and a click on it folds out the next twenty in place. "Open a meeting…" in the Actions panel still lists them all. On an unnamed voice Return opens its meeting, where "Who is this" names the label.

### Until the first read, empty and failed states

Until the first read finishes, the screen shows a small progress indicator. A finished read with no voices shows "No voices yet" above "Use Who is this on a speaker label in a meeting, and voice memory keeps a sample to recognize that person later." and the line "An agent can name speakers too, with muesli-cli speakers assign.". When "Remember voices" is off it shows "Voice memory is off" above "Turn on Remember voices in Settings, under Meetings, to keep voice samples. Press Command-K and choose Voice settings and calibration to go there." A first read that fails shows "Voices could not be loaded." in the place of the table. A later read that fails keeps the table on screen and pins that note at the bottom of the screen. While the screen is shown, a name or a voice changed elsewhere, at a meeting's stop, in a meeting view or in a review, reloads the table and any meetings folded out.

### The action bar and the panel

The action bar heads the page, above the search bar, and counts on the left, such as "6 people, 2 voices need a name". On the right it shows "Play" with Space while the selected row has a voice, the primary action with Return ("Edit name" for a person, "Name voice" for an unnamed voice, "Save" while a name or an email is edited), "Ask" with Command J and "Actions" with Command K.

Command K opens the action panel. For a person it lists "Edit name" (Command R), "Edit email", "Play sample" (Space), "Show meetings" or "Hide meetings" (the Right or Left Arrow), "Merge with…" (Command Shift M), "Open a meeting…", "Delete a sample…" and "Forget voice…" (Control X), the last two in coral. For an unnamed voice it lists "Name voice" with Return and "Play sample". Under them, for the screen, come "Ask about meetings" (Command J), "Review older meetings…", "Voice settings and calibration…" and "Forget all voices…". A right click on a row offers the same row actions. The keys are checked against the app menu, so none takes a key a menu item owns.

"Merge with…" lists the people who share a contact or an email address with the selected person and merges the two after the same "Merge these people?" confirmation as the people directory, keeping the name chosen there. The kept person is then selected. It is dimmed when nobody shares one.

### Voice settings and calibration

"Voice settings and calibration…" opens a sheet with what the screen drew below its lists before it became a list. "Speaker names" names the switches "Remember voices", "Name speakers automatically" and "Show live speaker names", which live in Settings only, and its "Open Settings" button closes the sheet and opens Settings at Meetings. Then follow "Older meetings" with "Review older meetings" and, after a finished review, "Undo last review"; "Calibration" with the threshold table; and "Voice data" with "Forget all voices". "Done" closes it. "Review…" closes this sheet first and opens the review sheet once it has gone, so two sheets never swap in place. A failed "Forget all voices" leaves the selected person, the sample list and the calibration table as they were and adds "Voices could not be forgotten.".
### Library page review

The Voices board governs the page. Unnamed voice rows show the speaker label on line one and a calendar icon with the meeting title on a labelled second line, so the title stays with the speaker when columns collapse at 200 percent zoom and at the 520 point minimum width; decorative sample bars give way before the title and Play stays beside the name with its Space hint. The action panel explains which name can change, uses the single verb Rename for named people and states why Merge is disabled when no duplicate shares a contact or email. Delete a sample stays separate from Forget voice. The editing bar shows the editing context and an Esc hint beside Save instead of library totals, a folded meeting date aligns under Last met, and focus stays on the person after Save or Cancel. The empty state links to Meetings, explains how to begin and keeps the agent CLI guidance in help. The compact bar keeps the unnamed split such as "12 people · 2 unnamed". People names use the shared `MuesliSearchHighlightLogic` highlight.

---

An empty People page shows the shared borderless `MuesliEmptyState` with "No people yet" and "Name speakers in a meeting to add them here.", a primary "New meeting" action with its Command-N key cap and a secondary "Import audio" action. Both actions come from the shared `MuesliCreationActions` pair, with their titles and shortcut owned there, shared with the empty Meetings library. When a transcript still holds a generic speaker label with no applied name it adds a route to that meeting. The scope and sort chips, the search field and the outlined icon tile stay hidden while the collection is truly empty, command syntax stays in help, the local voice sample note is explained where a speaker is named and the footer reads "Voice samples stay on this Mac" beside Ask and Actions.

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/people-view.swift` | Handler | line 52: PeopleView draws the search bar with its scope and sort chips, the table, the panel and the dialogs, and publishes the action bar |
| `muesli-native/sources/muesli-native-app/people-view.swift` | Handler | line 290: table draws the header, the pinned and the named groups, the rows and the folded meetings |
| `muesli-native/sources/muesli-native-app/people-view.swift` | Handler | line 600: commit saves an edited name through the store or says why it cannot |
| `muesli-native/sources/muesli-native-app/people-view.swift` | Handler | line 749: play plays or stops the selected row's voice on Space or its play button |
| `muesli-native/sources/muesli-native-app/people-view.swift` | Handler | line 799: toggleFold folds a person's meetings out or in |
| `muesli-native/sources/muesli-native-app/people-view.swift` | Handler | line 838: itemActions lists the panel actions of a person or an unnamed voice, which a right click offers too |
| `muesli-native/sources/muesli-native-app/people-view.swift` | Handler | line 1073: settingsSheet holds the row that opens the switches in Settings, the review, the calibration and the voice data |
| `muesli-native/sources/muesli-native-app/people-view.swift` | Handler | line 1178: lastReviewRow draws "Undo last review" once a review finished and shows the caption of an undo that failed |
| `muesli-native/tests/muesli-tests/design-review-experimental-tests.swift` | Automated test | line 15: DesignReviewExperimentalTests covers the empty People starting points, unnamed meeting route, hidden chips and keyboard focus contract |
| `muesli-native/sources/muesli-native-app/people-table-layout.swift` | Shared | line 60: PeopleTable holds the columns and the order they give way in, the sort, the cell words and the keys |
| `muesli-native/sources/muesli-native-app/people-table-layout.swift` | Shared | line 30: PeopleSort is the column and direction, kept per page in the user defaults |
| `muesli-native/sources/muesli-native-app/people-table.swift` | Handler | line 54: PeopleTableRow draws a person's row with the fold triangle, the name field or its Contacts lock, and every field |
| `muesli-native/sources/muesli-native-app/people-table.swift` | Handler | line 160: PeopleVoiceCell draws the play button, the sample bars and the sample count |
| `muesli-native/sources/muesli-native-app/people-table.swift` | Handler | line 249: PeopleVoiceTableRow draws an unnamed voice pinned above the people |
| `muesli-native/sources/muesli-native-app/people-list-layout.swift` | Shared | line 66: PeopleListLogic builds the sections and filters them by search and scope |
| `muesli-native/sources/muesli-native-app/people-list-layout.swift` | Shared | line 13: PeopleShortcuts names the keys the table answers itself |
| `muesli-native/sources/muesli-native-app/people-view-model.swift` | Shared | line 103: PeopleViewModel reads the people with their email, source and meeting counts and the unnamed voices, folds out meetings, finds the sample a row plays, and renames and merges |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-editable-table.swift` | Shared | The shared header, sort chip, text cell, group line, disclosure triangle and folded-out row the table is built from |
| `muesli-native/sources/muesli-native-app/person-voice-detail-view.swift` | Handler | line 78: ForgetAllVoicesButton holds the "Forget all voices" control and its confirmation |
| `muesli-native/sources/muesli-core/speaker-identity-store.swift` | Shared | line 1224: meetingCountsByPerson counts the meetings of each person |
| `muesli-native/sources/muesli-core/speaker-identity-store.swift` | Shared | line 1304: meetingPersonFacts reads the first email address and the strongest source of every person, read only |
| `muesli-native/sources/muesli-core/speaker-identity-store.swift` | Shared | line 334: MeetingPersonEmail checks a typed address and names the hand-set identifier |
| `muesli-native/sources/muesli-core/speaker-identity-store.swift` | Shared | line 1244: lastMeetingStartByPerson reads the newest meeting of each person by every route |
| `muesli-native/sources/muesli-core/speaker-identity-store.swift` | Shared | line 1339: setManualEmail stores, replaces or clears the hand-set email of a person |
| `muesli-native/sources/muesli-native-app/people-view.swift` | Handler | line 673: commitEmail saves a typed email or keeps the field open with the format error |
| `muesli-native/sources/muesli-core/speaker-identity-store.swift` | Shared | line 1369: renamePerson stores a new name and refuses an empty, taken or Contacts name |
| `muesli-native/sources/muesli-native-app/sidebar-order.swift` | Shared | line 12: SidebarOrder keeps the saved order that decides where "People" sits |
| `muesli-native/sources/muesli-native-app/design-system/organisms/sidebar-view.swift` | Handler | line 823: sidebarItem draws the navigation row that opens a destination, with its drag source and its reorder menu |
| `muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | Handler | Routes the "People" destination to `PeopleView` and draws its action bar |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/people-table-tests.swift` | Automated test | Checks every column's sort both ways, the empty email last, the unnamed voices pinned above the sort, the header clicks, the kept sort, the name commit and revert, Return, Space and the side arrows, Tab over the names, the columns a narrow window drops, the email search, the cell words, and the email and source read of each person |
| `muesli-native/tests/muesli-tests/people-list-layout-tests.swift` | Automated test | Checks the two sections, unnamed first, the scope, the search, the bar words, Return and the first selection, the keys against the app menu, the bottom edge, the meeting counts, the rename rules and the model's rename and merge |
| `muesli-native/tests/muesli-tests/action-bar-header-tests.swift` | Automated test | Checks that the action bar heads the page with the smaller title and that the panel drops from it |
| `muesli-native/tests/muesli-tests/people-view-model-tests.swift` | Automated test | Checks the people list with its sample counts, an unnamed voice row, a forgotten voice, the calibration summary and that each switch writes the same config field as Settings |
| `muesli-native/tests/muesli-tests/people-sidebar-order-tests.swift` | Automated test | Checks that "People" sits between "Meetings" and "Chat", that an older saved order gains it at the end and that it moves like any other destination |
| `muesli-native/tests/muesli-tests/speaker-people-page-tests.swift` | Automated test | Checks the failed first read, the sample read error that clears on a new selection, the 20 row limit on unnamed voices, a failed forget that keeps the selection, and a failed forget that keeps the calibration summary |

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
