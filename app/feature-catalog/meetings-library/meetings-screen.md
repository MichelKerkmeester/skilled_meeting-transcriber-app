---
title: "Meetings screen"
description: "The Meetings screen is a keyboard browser of meetings with one path header, a search field, a gray line of figures with Privacy and the date range, the Up next line, date-grouped rows with people, a detail pane and an action bar."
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

The Meetings screen is a keyboard browser of meetings: one header row with the path and the view switch, a search field, a gray line of figures and controls, the Up next line, one row per meeting and an action bar along the bottom edge. The browser and its three views are described in [folder-browser.md](folder-browser.md). Its scope menu also turns it into the activity feed that replaced the Timeline page.

The user opens it from the "Meetings" item in the sidebar. The page has no title: the path header is the top of the page.

---

## 2. HOW IT WORKS

At All meetings the header shows the shared `MuesliPageActions` row with New folder, Move, Copy notes, Export and Ask, the search row keeps the Last meeting sort menu and the Grid, List and Panel view switch, and the 38 point `MuesliActionBar` footer keeps All meetings, Open meeting, Ask and Actions visible. The search field reads "Search meetings…" and narrows the rows to the meetings whose title holds the typed text, ignoring case and accents. The scope menu on its right reads "All meetings" or the folder being shown, with an up and down chevron, and lists every folder by its path, the record sources when the device filter applies, an "Activity" section with "All activity", "Dictations", "Cotypist", "Quill" and "Vidshots", and "People", which opens the people directory with its "Meetings" and "People" switch. An activity turns the page into the activity feed, described in [meetings-activity.md](meetings-activity.md), and the chip then reads its name. "All meetings", a folder or a source turns it back. The bar holds nothing else. iCloud sync is the action panel's "Sync with iCloud" command, or "Set up iCloud sync…" while sync is off. A failed sync shows "iCloud sync failed" with a Retry button in the action bar until it syncs again.

Under the search field one gray line reads the figures, such as "6 day streak  18.2k words dictated  142 avg WPM" with the figures in white; each opens its Insights section, and Insights then goes "Back to Meetings". The library-wide meetings figure stays on the activity feed, since the action bar already counts this list, and an empty library shows no line at all. The right end holds the "Privacy" switch bound to `private_mode`, a small gray switch with a Slate track and an Ash knob, and the date menu with "All time", "Last 2 days", "Last week", "Last 2 weeks", "Last month" and "Last 3 months", which narrows the list as the action panel's "Date range" does and shows the chosen range's name in an accent capsule. While privacy is on, a note under the line reads "Only meetings and their recordings are saved on this Mac. Time Turner and Cotypist are paused."

At All meetings the Up next line shows the next event of the day, described in [today-overview.md](today-overview.md), and steps aside while a search or a person filter is set. A live, processing or failed meeting is an ordinary row with its status tag.

The rows arrive in day groups from `FolderBrowserLogic.sections`, each under a small gray uppercased header that reads "Today", "Yesterday", or the weekday, day and month of an older day. A meeting whose start time cannot be read keeps its own group at the end. Inside a folder the groups read This week, Last week, Earlier in the month and then the month. Each row is one 44 point `MuesliListRow`: a 16 point icon for its state, the title, then the accessories that `MeetingsListLogic.accessories` returns: a coral "Recording", amber "Processing" or coral "Failed" tag, the device tag of a synced meeting, the short folder name at All meetings and Unfiled, up to three of the meeting's people as initials avatars with a +N count, a small gray speaker symbol when the meeting keeps a saved recording the meeting page can play, the start time and the length. A Granola import shows no length.

In a window wide enough for the list and a 320 point pane, a detail pane on the right follows the selection: the title, status, date and length, the people, the folder and the template, then the notes, the agenda typed before the meeting or the transcript. The facts stay pinned at the top while the whole text scrolls under them, drawn by the meeting page's own renderer: headings, bold and italic, bullet and numbered lists, checkboxes and quotes, with nothing cut off. The people line shows two names and a count such as "+5", which opens the whole list, and a hover lists everyone; a bare address reads as the name in front of its at sign, so "jordan.vale@example.com" shows as "Jordan Vale". A calendar event shows its time, guests and link host. A narrower window hides the pane, and a click on a row then opens the meeting as before.

A quiet copy button sits right of a meeting's title in the pane. Its tooltip reads "Copy summary (⇧⌘C)" when the notes have a summary section, else "Copy notes (⇧⌘C)". It puts the meeting's summary on the pasteboard as markdown: the text under the first heading that names a summary, such as "## Summary" or "## Meeting Summary", up to the next heading of the same or a higher level, without the heading itself. Notes with no such heading, or with an empty summary section or a "Summary failed" heading, copy whole, and so do an agenda or a transcript when the meeting has no notes. The button shows a check for a moment, and the action bar names what was copied for three seconds: "Copied the summary", or "Copied the notes", "Copied the agenda" or "Copied the transcript". The button is dimmed when the meeting has no text yet. The Command-K panel action does the same for the selected meeting with Shift-Command-C, under the same title, in a narrow window too, as the meeting page copies its notes with that key.

The keyboard, the action bar and the action panel are described in [meetings-list-keyboard.md](meetings-list-keyboard.md). Return or a double click runs the selected row's primary action, "Open meeting", which calls `showMeetingDocument` and replaces the list with the meeting page. Escape on the meeting page goes back to the list while no text input holds the keyboard.

An empty library shows "No meetings yet" with no figures line above it. An empty folder shows "No meetings in this folder". An origin filter with no rows shows "No meetings from this Mac" or "No meetings from iPhone". `MeetingBrowserLogic.emptyStateActions` asks for "Clear filters" when the date range, the source or the search hides every row, and that button resets all three. A scope with no meeting at all offers "New meeting" and "Import audio" instead. Dropping an audio file on the page calls `importAudioFileFromURL`.

---

A pristine library with no meetings, query or filter merges the results and preview into one pane: the 252 point folder column keeps All meetings selected, Unfiled and the Folders add action, beside one centered "No meetings yet" state with "Record a meeting or use an audio file.", a primary "New meeting" with its Command-N key cap and a secondary "Import audio" from the shared `MuesliCreationActions` pair. The footer states "0 meetings" once, no separate "Nothing selected" pane appears, unavailable history, sort and scope tools stay hidden and the saved view preference stays untouched until the first meeting exists. The compact rail and preview thresholds scale with the live zoom factor, so a zoomed window crosses them at the same unzoomed width. In the wide browser the sort chip stays compact below 940 points before the compact rail takes over under 760, and the empty state reads `MeetingBrowserLogic.emptyStateActions` directly.

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/design-review-experimental-tests.swift` | Automated test | line 15: DesignReviewExperimentalTests covers the pristine Meetings pane and the compact rail decisions |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 2595: MeetingsEmptyLibraryLogic and MeetingsCompactRailLogic decide the pristine library and compact rail |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 349: MeetingsView builds the path header, the search row, the figures line, the rows, the detail pane and the action bar |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 556: statsLine draws the figures, the Privacy switch, the date menu and the privacy note |
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-stats-line.swift` | Shared | line 76: MuesliPrivacyControl binds the Privacy switch to `private_mode` |
| `muesli-native/sources/muesli-native-app/activity-list-components.swift` | Shared | line 398: StatlineDateMenu draws the date menu at the end of the gray line |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Handler | line 52: MeetingsListLogic orders the selection and builds each row's accessories |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Handler | line 566: MeetingsDetailPane draws the pane that follows the selection |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 520: MeetingsPreviewCopy picks the summary section, or the whole text, that Copy summary puts on the pasteboard |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 803: copySummary puts the text on the pasteboard and names it in the action bar |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 2580: MuesliListSectionHeader draws one section header per date group, with the Up next line above at All meetings |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 1890: folderActionSections lists the view, sort, icon size and Use as defaults in the action panel |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 2412: sections groups the rows by day, or by week and month inside a folder |
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift` | Shared | line 138: MuesliListRow draws the one-line row with its accessories and selection plate |
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-stats-line.swift` | Shared | line 76: MuesliPrivacyControl binds the Privacy switch to `private_mode` |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | `showMeetingsHome` sets the selected folder and the route, and `showMeetingDocument` sets the selected meeting and the route |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/meetings-navigation-tests.swift` | Automated test | Checks browser defaults, the route into a meeting document, the day groups, the title filter, the empty state actions and selection reconcile when the browser moves from All meetings into a folder |
| `muesli-native/tests/muesli-tests/meetings-list-layout-tests.swift` | Automated test | Checks the selection order, the row accessories, that the Meetings list trades the docked composer for the action bar, the text Copy summary takes, its fallback to the whole notes and its Shift-Command-C key |
| `muesli-native/tests/muesli-tests/meeting-detail-chrome-tests.swift` | Automated test | Checks the saved recording symbol on a row |

## 3b. DESIGN REVIEW UPDATE

The meetings area adopts the shared `MuesliSearchHighlight` and `MuesliMatchCount` styles. Meeting search highlights every occurrence in titles, subtitles, the preview title and the preview Agenda and notes, keeps the meeting total separate from the occurrence total, puts per-item counts on the secondary line and leaves the query focus in place while arrows move selection. The legacy tabbed `SearchResultsView` route is no longer reached from Meetings: the search entry and Command-F open the shared global search panel over the preserved draft. The empty library spans the unused panes with one empty state, New meeting first with the Command-N key cap and Import audio beside it. The meetings screen now opens at the All meetings browser, proven by `MeetingsAreaDesignTests` and the re-taken renders `01z-meetings-browser-all`, `01z4-meetings-search-matches` and `01z5-meetings-global-search`.

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/meetings-screen.md`
- Origin: fork-changed (meetings-list-review)

Related references:
- [meeting-filters.md](meeting-filters.md) - Filters and sorts the meeting list
- [meeting-detail.md](meeting-detail.md) - Shows notes, transcript and media for one meeting
- [today-overview.md](today-overview.md) - The day overview behind the Up next line
- [meetings-list-keyboard.md](meetings-list-keyboard.md) - Keyboard selection, the action bar and the action panel
- [meetings-activity.md](meetings-activity.md) - The activity feed the scope menu turns the page into
