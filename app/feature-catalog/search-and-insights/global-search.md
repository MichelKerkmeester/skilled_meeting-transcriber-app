---
title: "Global search panel"
description: "The global search panel searches dictations, meetings, commands, Quill, Cotypist and chats from one field."
trigger_phrases:
  - "global search panel"
  - "search all history"
  - "search dictations and meetings"
  - "find menu search"
version: 1.0.0.0
---

# Global search panel

## 1. OVERVIEW

The global search panel searches dictations, meetings, commands, Quill, Cotypist and chats from one field.

A person opens the panel from the "Search" row at the top of the sidebar or from the "Find" menu command (Command-F), which finds a setting instead while the Settings page is open, words in the open chat while the chat window has the keyboard and words in the open transcript while a meeting with a transcript is open in Meetings, and the panel floats over the dimmed dashboard window. In this fork, a multi-word query matches a document that holds every word in any position, while a quoted run still requires its words to sit together.

---

## 2. HOW IT WORKS

### Overlay, field and scope

`GlobalSearchOverlay` dims the window behind the panel with black at 60 percent and floats the panel 70 points below the top edge, with a 14 point radius, a hairline edge, the inset top highlight and a deep shadow, as the approved mockup draws it. The panel comes and goes with an opacity fade of 150 milliseconds and no slide or scale, and with Reduce Motion on it appears and leaves at once (`GlobalSearchTransition`). A click on the dimmed window closes it, and while it is open the screens beneath leave their keys and VoiceOver to it (`transcriberKeyMonitorsSuspended`). The panel's search line is the shared `TranscriberSearchBar` every list draws on one 48 point line with a gray hairline under it and a gray circled x at the field's trailing edge while it holds text. All uses the placeholder `Search all history…`. A kind scope uses `Search <sentenceName>…`, for example `Search meetings…`. Quill and Cotypist retain their capitals. People uses `Search people…`. The field is simply active: a blinking caret at the end of any text, no selection, no focus ring and no border of any color. The x empties the query and keeps the caret in the field. The panel routes the arrows, Return and Escape from its key monitor while the field holds the caret, and leaves them to an input method that is still composing (`GlobalSearchKeyLogic`). When the panel closes, the view that had the keyboard before gets it back (`GlobalSearchFocusReturn`). A small scope chip on the right of the field, "All kinds · By date" with a down chevron, selects "All" or one kind and names the current sort with it: "Dictations", "Meetings", "Commands", "Quill", "Cotypist" or "Chats". "People" after "Meetings" switches the list to meeting participants. `GlobalSearchScope` lists the choices and sets the request, so one menu replaces the row of chips that ran past the panel edge.

### Filters, groups and rows

The period ("Any time", "Today", "Past 7 days" and "Past 30 days") is the action panel's "Date range" page. "Filter by app…" in the action panel shows a row under the field with a shared `TranscriberSearchField` of that placeholder, which narrows results by app name or bundle ID and, like the search field, shows focus with its caret alone. The row stays while it filters, and also holds the way back from one person's meetings. `refreshResponse` and `refreshPeople` wait 200 milliseconds before a search when the caller asks for a debounce. Results are grouped under a small gray header per kind, "Meetings", "Dictations" and so on, in a fixed order, "Meetings" and "Dictations" first and then the other kinds, each keeping its ranked order (`GlobalSearchRowLogic.groupedByKind`), and the arrow keys walk them in that order. A result is one `TranscriberListRow` line that `GlobalSearchRowLogic` fills: the kind icon, the title (the kind name when the result has none) with the shared title highlight, the excerpt on the same line unless it repeats the title with the same shared highlight, then the app name, the `TranscriberMatchCount` count such as "50 matches" or "1 match" in its trailing column and the date such as "09.10.2026" in a right-aligned trailing column of one width. The panel is 620 points wide and as tall as its rows, from room for three rows up to 580 points. It holds its height while a search loads, grows only as far as an open action panel needs, and takes the full height for a preview. A person row shows the initials, the name, the email address and the number of meetings the person is in, such as "3 meetings", read in the same query that finds the people (`searchMeetingPeopleWithMeetingCounts`).

### Match counts and excerpts

The match count is how many times the query matches in the item: a meeting's title, notes and transcript together, never its attendee list, a dictation's text, a chat's title and turns, and the text of the other kinds. A search returns its page first, with the index snippet as the excerpt and any snippet line that lists attendees or email addresses left out, so results never wait on counting. The panel then reads every count and excerpt for that page in one query in a second pass (`GlobalSearchService.summarized`, through `GlobalSearchIndex.matchSummaries`), and a new keystroke cancels that pass. FTS5's `highlight` marks every match the index made, and `GlobalSearchMatchText` counts those marks, so the count is the index's own match and typing never waits on a scan per row. The excerpt is one sentence that holds a match: the first matching sentence of the notes, else of the transcript without its time and speaker, with list marks removed and a long sentence trimmed to a short lead before the hit so the words after it, such as a date, survive the one-line row. A line that lists attendees, recipients or email addresses never gives the excerpt, and a meeting that matches only in its title or attendee list shows no excerpt.

### Sort order

The scope chip also holds "Sort by" with "Date" and "Matches". "Date" keeps the search's own order within each kind, title matches first and then the newest. "Matches" puts the results with the most matches first within each kind, keeps that order for ties, and the chip then reads "All kinds · By matches". Selection follows the record ID, so a selected meeting stays selected after a sort change or a summary pass. With this sort on, a new query's page waits for its counts and appears once, already in order. Counts that land later fill the rows in place and never reorder them until the next query or sort change. The one exception is choosing "Matches" while a date-sorted page is still counting: that sort found no counts to order by, so the rows take the matches order once the counts arrive. The People list has no order to choose.

### Pre-query state, keys and the action panel

All keeps `Search all history…`, `Search everything, or start with` and `All history` before the first search. Before any query in All, a left-aligned line reading `Search everything, or start with` stands above the kind buttons Dictations, Meetings, People, Commands, Quill, Cotypist and Chats. A kind scope instead uses the placeholder `Search <sentenceName>…`, the pre-query line `Search <sentenceName>, or start with` and the pre-first-search footer `All <sentenceName>`. For example, Meetings uses `Search meetings…`, `Search meetings, or start with` and `All meetings`. People opens the people list immediately, so it has the placeholder `Search people…` and no pre-query kind choices. Its settled footer is `1 person` or `<N> people`, including `0 people`, not `All people`. No matches suggests other words ("Try other words.") when nothing narrows the search, offers the visible "Clear filters" action when a filter is active and keeps the unavailable-source notice and Try again for partial results. Up and down move the selection and Return opens it, with a click to select and a double click to open. The action bar along the bottom shows the count ("3 results"), the Return action ("Open" or "Show meetings"), "Actions" with Command-K and "Close" with the `esc` key cap. The action panel lists "Open", "Copy text" whenever the preview has no error, "Show more meetings" and "Back to people" when they apply, then the "Search filters" row that opens a child page holding "Search in", "Date range" and "Filter by app…". A preview offers "Copy text" and "Back to results". A short panel bounds the action panel between the search line and the footer (`maximumHeight`), scrolls only its list, keeps the highlighted action in view and keeps Escape stepping back one level at a time. In the search field, Escape empties a typed query first and closes the panel only when the field is empty (`TranscriberSearchFieldLogic`). Tab and Shift-Tab never leave the panel: they move between the search field and the app filter while that row shows, walk the kind buttons while the pre-query choices show, and otherwise keep the caret in the search field. The search field keeps every other key, and `GlobalSearchShortcuts` holds no key a menu item owns. For a normal search, a result whose title holds every query term sorts before the rest, and the rest sort by date.

### Opening a result

Selecting a result resolves it against its source store. A dictation, command, Quill conversation or Cotypist session opens a text preview with "Copy text". The preview draws the text through `TranscriberSearchHighlight` with `TranscriberSearchHighlightLogic.terms(in: request.text)`, so the words the rows marked stay marked in the text they open, on the shared `searchHighlight` tint. A meeting opens the meeting document and a chat selects the saved chat. The panel rechecks the visible query every 5 seconds in `body` and refreshes when the database revision changes. When a source cannot be read, the panel names the unavailable sources and offers "Try again".

### Search highlight

Titles and excerpts tint the words the query matched through the one shared design-system search highlight, so a reader sees why a row came back. `TranscriberSearchHighlightLogic.terms` keeps the query words of two or more characters, lowercased, without duplicates and longest first, and a joined word such as "follow-up" also counts whole. `TranscriberSearchHighlightLogic.ranges` finds each one without regard to case or accents and folds touching runs into one, as well as two runs that only a hyphen or apostrophe separates, so "follow-up" tints as one run whether the query wrote "follow-up" or "follow up", and the panel draws those runs in primary text on the shared `searchHighlight` tint, Mist at 21 percent, rather than in colored text. The tint differs from the selected row's `surfaceSelected` plate, so the match stays visible on the selected row, which is the first row when results land.

### Meeting landing

A meeting row opens the meeting at the place the query matched. `MeetingSearchTarget.locate` looks in the notes first, then the transcript, then the person's own notes beside a summary, bringing the own notes into view for that last match, because a summary is what the reader reads first. When a rewritten summary no longer holds the whole phrase, its words of three or more letters are tried longest first in the notes, the transcript and the own notes, and the first one found carries the reader to the match instead. The request is spent once the meeting is shown, so a later visit opens the meeting the way it always did.

### Empty and cut sections

A search section that the panel's height cuts counts with a plus. The empty, no match, no people and error panels are 229 points high, and their title keeps to one line.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/global-search-panel.swift` | Handler | line 376: GlobalSearchPanel declares the panel, its request state and its result rows |
| `native/sources/native-app/global-search-layout.swift` | Shared | `GlobalSearchScope`, `GlobalSearchRowLogic` and `GlobalSearchActionLogic` define the scope menu, the one-line rows and the action panel |
| `native/sources/native-app/global-search-worker.swift` | Shared | `GlobalSearchWorker` checks database revisions and validates chat sources |
| `native/sources/transcriber-core/global-search-service.swift` | Shared | `GlobalSearchService` searches the index over saved records and collects the unavailable kinds |
| `native/sources/transcriber-core/global-search-index.swift` | Shared | `GlobalSearchIndex` maintains the full text index and quotes each query term |
| `native/sources/native-app/dashboard-root-view.swift` | Handler | Floats `GlobalSearchOverlay` over the window and suspends the key monitors beneath it |
| `native/sources/transcriber-core/global-search-match-text.swift` | Shared | `GlobalSearchMatchText` turns the index's match marks into the count and the excerpt sentence |
| `native/sources/native-app/design-system/molecules/search-bar.swift` | Shared | `TranscriberSearchBar`, the panel's search line, with `TranscriberSearchFieldLogic` for Escape and the clear button and `TranscriberMatchCount` for the "N matches" accessory |
| `native/sources/native-app/design-system/molecules/search-highlight.swift` | Shared | `TranscriberSearchHighlightLogic` (terms, ranges, merged runs) and the `TranscriberSearchHighlight` view, the one shared search highlight the titles, excerpts and preview draw |
| `native/sources/native-app/design-system/organisms/sidebar-view.swift` | Handler | The sidebar "Search" row opens the panel |
| `native/sources/native-app/app-delegate.swift` | Handler | The "Find" menu item calls `find(from:everywhere:)` with the window that has the keyboard |
| `native/sources/native-app/app-state.swift` | Shared | Holds `globalSearchPresented` |
| `native/sources/native-app/controller.swift` | Handler | `find(from:everywhere:)` presents the global search in the history window, or the search of the page or window that has the keyboard |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | `MeetingSearchTarget.locate` finds where a meeting hit lands, notes before transcript |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/global-search-tests.swift` | Automated test | Checks multi-word matches, quoted phrases and literal operator text |
| `native/tests/transcriber-tests/global-search-presentation-tests.swift` | Automated test | Checks person pagination, keyboard selection and stale search rejection |
| `native/tests/transcriber-tests/global-search-worker-tests.swift` | Automated test | Checks source validation: read-only stores, main database recovery after restoration, deleted destinations, chat evidence invalidation and surviving chat turns |
| `native/tests/transcriber-tests/global-search-layout-tests.swift` | Automated test | Checks the scope menu order and its request, the one-line rows, the count line, the panel actions, the keys and that no panel key belongs to a menu item |
| `native/tests/transcriber-tests/search-highlight-tests.swift` | Automated test | Checks the shared search highlight terms, ranges, accent folding, merged overlaps, explicit range and attributed content input and the tinted text |
| `native/tests/transcriber-tests/meeting-search-target-tests.swift` | Automated test | Checks where a meeting hit lands, which surface wins and the word that stands in for a gone phrase |
| `native/tests/transcriber-tests/global-search-match-text-tests.swift` | Automated test | Checks the counts without attendee lines, the excerpt sentence, the skipped list lines, the index read and the service's counted results |
| `native/tests/transcriber-tests/search-bar-tests.swift` | Automated test | Checks Escape, the count labels and accessories, the sort by matches, the people counts and the fade settings |

---

## 4. SOURCE METADATA

- Group: Search and insights
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `search-and-insights/global-search.md`
- Origin: fork-changed (global-search-terms-and-cli-search)

Related references:
- [search-results.md](search-results.md) - Shows dictation and meeting matches in two tabs
- [../meetings-library/meetings-activity.md](../meetings-library/meetings-activity.md) - Shows captured activity in day groups
