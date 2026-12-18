---
title: "Meetings screen"
description: "The Meetings screen is a keyboard list of meetings with a search field on top, a gray line of figures with Privacy and the date range, the Today band, one-line rows, a detail pane and an action bar."
trigger_phrases:
  - "meetings screen"
  - "meetings list"
  - "open a meeting"
  - "meetings search field"
  - "meeting detail pane"
  - "privacy switch"
  - "stats line"
version: 1.0.0.0
---

# Meetings screen

## 1. OVERVIEW

The Meetings screen is a keyboard list of meetings: a search field on top, a gray line of figures and controls, the Today band, one line per meeting and an action bar along the bottom edge. Its scope menu also turns it into the activity feed that replaced the Timeline page.

The user opens it from the "Meetings" item in the sidebar. The page has no title: the search field is the top of the page.

---

## 2. HOW IT WORKS

The search field reads "Search meetings…" and narrows the rows to the meetings whose title holds the typed text, ignoring case and accents. The scope menu on its right reads "All meetings" or the folder being shown, with an up and down chevron, and lists every folder by its path, the record sources when the device filter applies, an "Activity" section with "All activity", "Dictations", "Cotypist", "Quill" and "Vidshots", and "People", which opens the people directory with its "Meetings" and "People" switch. An activity turns the page into the activity feed, described in [meetings-activity.md](meetings-activity.md), and the chip then reads its name; "All meetings", a folder or a source turns it back. The bar holds nothing else; iCloud sync is the action panel's "Sync with iCloud" command, or "Set up iCloud sync…" while sync is off. A failed sync shows "iCloud sync failed" with a Retry button in the action bar until it syncs again.

Under the search field one gray line reads the figures, such as "6 day streak  18.2k words dictated  142 avg WPM" with the figures in white; each opens its Insights section, and Insights then goes "Back to Meetings". The library-wide meetings figure stays on the activity feed, since the action bar already counts this list, and an empty library shows no line at all. The right end holds the "Privacy" switch bound to `private_mode`, a small gray switch with a Slate track and an Ash knob, and the date menu with "All time", "Last 2 days", "Last week", "Last 2 weeks", "Last month" and "Last 3 months", which narrows the list as the action panel's "Date range" does and shows the chosen range's name in an accent capsule. While privacy is on, a note under the line reads "Only meetings and their recordings are saved on this Mac. Time Turner and Cotypist are paused."

Under that line the Today band shows the current day, described in [today-overview.md](today-overview.md). It shows on the whole library and in a folder with a meeting today, and steps aside while a search is typed.

The rows arrive in day groups from `MeetingBrowserLogic.dayGroups`, each under a small gray uppercased header that reads "Today", "Yesterday", or the weekday, day and month of an older day. A meeting whose start time cannot be read keeps its own group at the end. The Group by Date or Folder choice in the scope chip and in the View section of the action panel switches the same list to folder sections: Date stays the default and the choice is remembered, Folder is disabled when no folder exists, each folder that holds meetings gets a header with its full path, and Unfiled comes last. Each row is one `MuesliListRow` of about 38 points: a 16 point icon for its state, the title, then the accessories that `MeetingsListLogic.accessories` returns: a coral "Recording", amber "Processing" or coral "Failed" tag, the device tag of a synced meeting, the folder path when the meeting sits outside the browsed folder and outside its own folder section, a small gray speaker symbol when the meeting keeps a saved recording the meeting page can play, the start time and the length. A Granola import shows no length.

In a window wide enough for the list and a 320 point pane, a detail pane on the right follows the selection: the title, status, date and length, the people, the folder and the template, then the notes, the agenda typed before the meeting or the transcript. The facts stay pinned at the top while the whole text scrolls under them, drawn by the meeting page's own renderer: headings, bold and italic, bullet and numbered lists, checkboxes and quotes, with nothing cut off. The people line shows two names and a count such as "+5", which opens the whole list, and a hover lists everyone; a bare address reads as the name in front of its at sign, so "jordan.vale@example.com" shows as "Jordan Vale". A calendar event shows its time, guests and link host. A narrower window hides the pane, and a click on a row then opens the meeting as before.

A quiet copy button sits right of a meeting's title in the pane. Its tooltip reads "Copy summary (⇧⌘C)" when the notes have a summary section, else "Copy notes (⇧⌘C)". It puts the meeting's summary on the pasteboard as markdown: the text under the first heading that names a summary, such as "## Summary" or "## Meeting Summary", up to the next heading of the same or a higher level, without the heading itself. Notes with no such heading, or with an empty summary section or a "Summary failed" heading, copy whole, and so do an agenda or a transcript when the meeting has no notes. The button shows a check for a moment, and the action bar names what was copied for three seconds: "Copied the summary", or "Copied the notes", "Copied the agenda" or "Copied the transcript". The button is dimmed when the meeting has no text yet. The Command-K panel action does the same for the selected meeting with Shift-Command-C, under the same title, in a narrow window too, as the meeting page copies its notes with that key.

The keyboard, the action bar and the action panel are described in [meetings-list-keyboard.md](meetings-list-keyboard.md). Return or a double click runs the selected row's primary action, "Open meeting", which calls `showMeetingDocument` and replaces the list with the meeting page. Escape on the meeting page goes back to the list while no text input holds the keyboard.

An empty library shows "No meetings yet" with no figures line above it. An empty folder shows "No meetings in this folder". An origin filter with no rows shows "No meetings from this Mac" or "No meetings from iPhone". `MeetingBrowserLogic.emptyStateActions` asks for "Clear filters" when the date range, the source or the search hides every row, and that button resets all three. A scope with no meeting at all offers "New meeting" and "Import audio" instead. Dropping an audio file on the page calls `importAudioFileFromURL`.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 349: MeetingsView builds the search row, the Today band, the rows, the detail pane and the action bar |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 959: statsLine draws the figures, the Privacy switch, the date menu and the privacy note |
| `muesli-native/sources/muesli-native-app/activity-list-components.swift` | Shared | line 406: PrivacyStatlineControl binds the Privacy switch to `private_mode` |
| `muesli-native/sources/muesli-native-app/activity-list-components.swift` | Shared | line 438: StatlineDateMenu draws the date menu at the end of the gray line |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Handler | line 52: MeetingsListLogic orders the selection and builds each row's accessories |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Handler | line 585: MeetingsDetailPane draws the pane that follows the selection |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 484: MeetingsPreviewCopy picks the summary section, or the whole text, that Copy summary puts on the pasteboard |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 1448: copySummary puts the text on the pasteboard and names it in the action bar |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 391: groupingStored remembers the Group by Date or Folder choice through @AppStorage, Date by default |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 1093: MuesliListSectionHeader draws one section header per day or folder section, with the Today band above |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 1347: viewActions lists Group by Date and Folder and the sort order in the action panel View section |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 921: MeetingsGrouping names the Date and Folder grouping choices and their labels |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 990: sections returns the day sections or the folder sections with Unfiled last |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 1115: folderAccessoryHidden hides the path inside the meeting's section and the browsed folder |
| `muesli-native/sources/muesli-native-app/muesli-list-components.swift` | Shared | line 247: MuesliListRow draws the one-line row with its accessories and selection plate |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | `showMeetingsHome` sets the selected folder and the route, and `showMeetingDocument` sets the selected meeting and the route |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/meetings-navigation-tests.swift` | Automated test | Checks browser defaults, the route into a meeting document, the day groups, the title filter, the empty state actions and selection reconcile across a grouping change |
| `muesli-native/tests/muesli-tests/meetings-list-layout-tests.swift` | Automated test | Checks the selection order, the row accessories, that the Meetings list trades the docked composer for the action bar, the text Copy summary takes, its fallback to the whole notes and its Shift-Command-C key, and the Date and Folder grouping sections, headers, Unfiled last, folder filter, duplicate names, folder accessory hiding and preference fallback |
| `muesli-native/tests/muesli-tests/meeting-detail-chrome-tests.swift` | Automated test | Checks the saved recording symbol on a row |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/meetings-screen.md`
- Origin: fork-changed (meetings-list-review)

Related references:
- [meeting-filters.md](meeting-filters.md) - Filters and sorts the meeting list
- [meeting-detail.md](meeting-detail.md) - Shows notes, transcript and media for one meeting
- [today-overview.md](today-overview.md) - The Today band at the top of the list
- [meetings-list-keyboard.md](meetings-list-keyboard.md) - Keyboard selection, the action bar and the action panel
- [meetings-activity.md](meetings-activity.md) - The activity feed the scope menu turns the page into
