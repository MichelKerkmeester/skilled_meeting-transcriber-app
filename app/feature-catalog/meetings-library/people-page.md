---
title: "People page"
description: "The People screen lists the voices this Mac remembers as a keyboard list, with the selected person detailed in a pane and every action in the Command-K panel."
trigger_phrases:
  - "people page"
  - "stored voices"
  - "voice memory page"
  - "people sidebar destination"
version: 1.0.0.0
---

# People page

## 1. OVERVIEW

The People screen lists the voices this Mac remembers as a keyboard list, with the selected person detailed in a pane and every action in the Command-K panel.

A user opens it from the "People" item in the sidebar. The default order puts that item directly after "Meetings" and directly before "Chat".

---

## 2. HOW IT WORKS

### The sidebar item

The sidebar row reads "People" and uses the `person.text.rectangle` symbol. `SidebarOrder.tabs` restores a saved order, drops duplicates and appends a destination that the saved order does not name, so an order saved before the page existed shows "People" at the end of the list. Dragging the row or choosing "Move up", "Move down" and "Reset sidebar order" writes the saved order.

### The search bar and its scope

The screen opens with the 48 point search bar the other list screens use: "Search people…" on the left and a scope chip on the right that reads "Everyone". The chip menu offers "Everyone", "Named voices" and "Unnamed voices". Typing keeps the rows whose words hold every word of the search, a person by name and an unnamed voice by its speaker label or its meeting title. A search or a scope with no rows shows "No matching people".

### The list

One list holds two sections, unnamed voices first because they need a name. Each section opens with a raised hero block. The unnamed one has an amber "Action needed" eyebrow, the count such as "1 unnamed voice", the line "These voices were heard in meetings but have no name yet. Name them so muesli can label future meetings." and a "Name voice" button, with a Return glyph only while an unnamed voice is selected, that selects the first unnamed voice and opens its meeting. The named one has a "Voice memory" eyebrow, the count such as "2 named voices", a line on what voice memory does and "Most heard" with the person in the most meetings. While a search narrows the list, both count the rows shown, such as "1 of 2 named voices", and the unnamed line reads in the singular for one voice. "Voices" lists each person with a stored voice as a one-line, 36 point row: the initials in a 22 point Iron circle, the name, and on the right the number of meetings the person took part in and the number of stored samples, such as "4 meetings" and "1 sample". "Unnamed voices" sits above it in the same list, because the approved mockup draws them as a section rather than a filter. Its rows show a question mark in the circle, the speaker label, the meeting title in gray, the day the voice was heard and the Return key with "name". The section keeps the 20 most recent voices, and when more exist a line under them reads "Showing the 20 most recent unnamed voices." A meeting counts once for a person, whether the person was a participant, a named speaker or a confirmed voice in it, and a deleted meeting does not count.

The first row is selected when the screen opens. Up and down move the selection, Return runs the primary action, a click selects and a double click runs it. A row shown under a right click offers the same actions as the panel.

Until the first read finishes, the list shows a small progress indicator. A finished read with no voices shows "No voices yet" above "Use Who is this on a speaker label in a meeting, and voice memory keeps a sample to recognize that person later." and the line "An agent can name speakers too, with muesli-cli speakers assign.". When "Remember voices" is off it shows "Voice memory is off" above "Turn on Remember voices in Settings, under Meetings, to keep voice samples. Press Command-K and choose Voice settings and calibration to go there." A first read that fails shows "Voices could not be loaded." in the place of the list. A later read that fails keeps the list on screen and pins that note at the bottom of the screen. While the screen is shown, a name or a voice changed elsewhere, at a meeting's stop, in a meeting view or in a review, reloads the list and the selected person's pane.

### The pane

A window at least 820 points wide shows a 330 point pane on the right of the list. For a person it shows the initials in a 36 point circle beside the name and "Last heard" with the day, month and year. Between two hairlines follow "Samples", such as "1 voice sample", and "Contact", which reads "From Contacts" for a person whose name comes from Apple Contacts and "Named in Muesli" otherwise. Each stored sample gets a line with a "Play" button, the sample drawn as bars and its length, such as "0:06". "Meetings" lists the meetings of the person, newest first, and a click opens one. For an unnamed voice the pane shows the speaker label, "Heard" with the day, the meeting and "Not named yet", a line that explains how to name it, and "Open meeting".

### The action bar and the panel

The action bar counts the rows on the left, such as "3 people". On the right it shows "Rename" with Command R while a person is selected, the primary action with Return ("Play sample" for a person, "Name voice" for an unnamed voice), "Ask" with Command J and "Actions" with Command K. Return plays the first sample of the person or stops it, and on an unnamed voice opens its meeting, where "Who is this" names the label.

Command K opens the action panel. For a person it lists "Play sample", "Rename…" (Command R), "Merge with…" (Command Shift M), "Open a meeting…", "Delete a sample…" and "Forget voice…" (Control X), the last two in coral. For an unnamed voice it lists "Name voice" with Return. Under them, for the screen, come "Ask about meetings" (Command J), "Review older meetings…", "Voice settings and calibration…" and "Forget all voices…". The keys are checked against the app menu, so none takes a key a menu item owns.

"Rename…" asks for a new name, and speaker names in every meeting follow it. A name that is empty is refused with "Type a name for this person.", and a name another person already has with "Someone else already has that name. Choose another name." A person named by Contacts is not renamed here: the screen says that the name comes from Contacts and is changed there, because Contacts writes it again the next time the person is added to a meeting. "Merge with…" lists the people who share a contact or an email address with the selected person and merges the two after the same "Merge these people?" confirmation as the people directory, keeping the name chosen there. The kept person is then selected. It is dimmed when nobody shares one.

### Voice settings and calibration

"Voice settings and calibration…" opens a sheet with what the screen drew below its lists before it became a list. "Speaker names" names the switches "Remember voices", "Name speakers automatically" and "Show live speaker names", which live in Settings only, and its "Open Settings" button closes the sheet and opens Settings at Meetings. Then follow "Older meetings" with "Review older meetings" and, after a finished review, "Undo last review"; "Calibration" with the threshold table; and "Voice data" with "Forget all voices". "Done" closes it. "Review…" closes this sheet first and opens the review sheet once it has gone, so two sheets never swap in place. A failed "Forget all voices" leaves the selected person, the sample list and the calibration table as they were and adds "Voices could not be forgotten.".

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/people-view.swift` | Handler | line 13: PeopleView draws the search bar, the list, the pane, the panel and the dialogs, and publishes the action bar |
| `muesli-native/sources/muesli-native-app/people-view.swift` | Handler | line 401: itemActions lists the panel actions of a person or an unnamed voice, which a right click offers too |
| `muesli-native/sources/muesli-native-app/people-view.swift` | Handler | line 575: settingsSheet holds the row that opens the switches in Settings, the review, the calibration and the voice data |
| `muesli-native/sources/muesli-native-app/people-view.swift` | Handler | line 687: lastReviewRow draws "Undo last review" once a review finished and shows the caption of an undo that failed |
| `muesli-native/sources/muesli-native-app/people-list-layout.swift` | Shared | line 62: PeopleListLogic builds the sections, filters them by search and scope, and words the rows, the pane and the bar |
| `muesli-native/sources/muesli-native-app/people-list-layout.swift` | Shared | line 12: PeopleShortcuts names the keys the list answers itself |
| `muesli-native/sources/muesli-native-app/people-view-model.swift` | Shared | line 82: PeopleViewModel reads the people, their meeting counts and the unnamed voices, loads the selected person's samples, meetings and merge candidates, and renames and merges |
| `muesli-native/sources/muesli-native-app/people-view.swift` | Handler | line 912: PeopleSectionHero draws the block that opens each section, with Name voice on the unnamed one |
| `muesli-native/sources/muesli-native-app/person-voice-detail-view.swift` | Handler | line 13: PersonVoiceDetailView draws the pane of a person |
| `muesli-native/sources/muesli-native-app/person-voice-detail-view.swift` | Handler | line 108: UnnamedVoiceDetailView draws the pane of an unnamed voice |
| `muesli-native/sources/muesli-native-app/person-voice-detail-view.swift` | Handler | line 292: ForgetAllVoicesButton holds the "Forget all voices" control and its confirmation |
| `muesli-native/sources/muesli-core/speaker-identity-store.swift` | Shared | line 1149: meetingCountsByPerson counts the meetings of each person |
| `muesli-native/sources/muesli-core/speaker-identity-store.swift` | Shared | line 1208: renamePerson stores a new name and refuses an empty, taken or Contacts name |
| `muesli-native/sources/muesli-native-app/sidebar-order.swift` | Shared | line 12: SidebarOrder keeps the saved order that decides where "People" sits |
| `muesli-native/sources/muesli-native-app/sidebar-view.swift` | Handler | line 684: sidebarItem draws the navigation row that opens a destination, with its drag source and its reorder menu |
| `muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | Handler | Routes the "People" destination to `PeopleView` and draws its action bar |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/people-list-layout-tests.swift` | Automated test | Checks the two sections, unnamed first, their hero words and the person heard most, and the scope, the search, the row accessories, the bar and pane words, Return and the first selection, the keys against the app menu, the bottom edge, the meeting counts, the rename rules and the model's rename and merge |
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
- [voice-samples.md](voice-samples.md) - The samples the pane of a person plays
- [older-meeting-speaker-review.md](older-meeting-speaker-review.md) - The review "Review older meetings…" opens
- [voice-match-calibration.md](voice-match-calibration.md) - The threshold table the calibration section shows
