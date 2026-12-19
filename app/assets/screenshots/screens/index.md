---
title: "Skilled Transcriber screen captures"
description: "Every page, sheet and floating surface of the installed Skilled Transcriber build, drawn from invented fixture data in its one Dark appearance, with the commit, the build and the time they were taken."
trigger_phrases:
  - "Skilled Transcriber screen captures"
  - "Skilled Transcriber screenshots"
  - "Skilled Transcriber app screenshots"
importance_tier: "normal"
contextType: "reference"
version: 1.0.0.0
---

# Skilled Transcriber screen captures

Head: 1aa52231187370fc2f67218797a8e73c09cffac8
tree: that commit as committed, built in the test host, with nothing uncommitted beside these pictures
app: Skilled Transcriber 0.1.1.0 (the fork), drawn in the test host at 100 percent zoom, 1x pixels
installed: not this tree: Skilled Transcriber is not installed yet, and /Applications/Muesli.app is the old upstream-named build
taken: 2026-12-19, the fixture renders at head 1aa52231 with the changed states re-taken in the review round
font: Inter, bundled with the app; Phosphor icons for glyphs
window: skipped

This set shows the tree named above, with the one Dark appearance styled from the Raycast Style Reference in `app/design-system/styles/`. That tree is not installed yet. It holds 187 screen states, each drawn with the window in the dark appearance, the only one Skilled Transcriber has. The [contact sheet](./contact-sheet.html) shows every published picture on one page, the screens and the components.

Every picture is drawn from code by the render suite `ScreenshotReferenceRenderTests`, in `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift`. It hosts each view in a borderless window with the theme's appearance, over a temporary store and config seeded with invented meetings, people, dictations and dictionary words, and keeps the first render that repeats pixel for pixel. No window of the running app was captured, so no real meeting, person or setting appears. The suite refuses to run while the home folder is the real one, so a view that scans the home folder reads an empty temporary home instead. It is off in the normal gate and runs only with `MUESLI_SCREENSHOT_RENDER=1`.

To redraw the pictures, run this from the system folder. It writes `screens/dark/`, `components/dark/` and a `manifest.tsv` into this folder:

```bash
H=$(mktemp -d); C="$HOME/Library/Caches/muesli-fork"
rsync -a --delete --filter='P muesli-native/local-vqe/lib/' --exclude=/fork/ app/ "$C/src/" \
  && CFFIXED_USER_HOME="$H" MUESLI_SCREENSHOT_RENDER=1 MUESLI_SCREENSHOT_ROOT="$PWD/app/assets/screenshots" \
     swift test --package-path "$C/src/muesli-native" --scratch-path "$C/spm/test" --filter ScreenshotReferenceRenderTests
```

The two index files and the contact sheet are written from that manifest by `build_index.py`, which the change that added this set keeps in its spec folder (`specs/system/010-app-fork-improvements/037-screenshot-reference/scratch/build_index.py`, gitignored with the personal specs; the Dark-only copy sits in `039-dark-only-raycast/scratch/`), and `check_set.py` beside it checks the links, the counts and that no picture is blank. The manifest is moved out of this folder after that.

Folder: `dark/`, one picture per state. Main window pages are 1225 by 800 points, the size the UI build checked its pages at. A name ending in `-full` is the same state drawn at the page's whole height, so a long page shows in one picture. Sheets and floating surfaces are drawn at their own size.

The fixtures carry fixed dates in October 2025, so the lists group by those days and the Insights heatmap, which counts back from today, stays empty. The Today band fixtures pin their own moment, so its cards do not move between runs. The About page reads the version from the app bundle; the test host has none, so it shows its fallback `v0.2.0` where the installed app shows 0.8.6. The permission rows of Settings, General and the onboarding permission step show the access macOS gives the test process, not the app's own grants. Calendars come from an invented reader, two under "Fixture account" (Work and Team) and Holidays under "Subscribed Calendars", with no events, so no picture lists the calendars or accounts of the Mac that draws it. The suite pins the region to English (Europe), so dates, times, sizes and the Apple Speech "System Language" label read the same on every Mac; the Calendars and permission rows still show the real access state of the Mac that draws them. The Welcome step shows a plain folder icon because the test host has no app icon.

A picture marked moving in the table never drew the same pixels twice in a row, for example because a spinner turns, so it shows one frame of the motion. This set has 1 such picture.

| Shot | State | Size | Moving | Picture |
|---|---|---|---|---|
| 01-meetings-list | Meetings opening on its default Columns view at All meetings: column 1 with All meetings, Unfiled and the folders, the Up next row, day-grouped meeting rows with a folder chip, an avatar stack, the time and the length, the one-row header with the full path, the meta figure and the view switch, and the preview pane | 1225x800 | stable | [dark](./dark/01-meetings-list.png) |
| 01b-meetings-action-panel | Meetings list with the action panel open for the selected meeting | 1225x800 | stable | [dark](./dark/01b-meetings-action-panel.png) |
| 01c-meetings-chat-panel | Meetings list with the floating Ask panel open over the action bar | 1225x800 | stable | [dark](./dark/01c-meetings-chat-panel.png) |
| 01c-meetings-chat-panel-200 | Meetings at 200 percent zoom: the compact rail resolves to one title-first list level while the preview hides, with the floating Ask panel open over the action bar | 1225x800 | stable | [dark](./dark/01c-meetings-chat-panel-200.png) |
| 01c-meetings-chat-panel-expanded | Meetings list with the floating Ask panel opened on a saved conversation: the 44 point header with its title and model, the gray question pill, the plain answer and the composer, inside one frame | 1225x800 | stable | [dark](./dark/01c-meetings-chat-panel-expanded.png) |
| 01c-meetings-chat-panel-min | Meetings list with the floating Ask panel at the 520 point minimum window width | 520x760 | stable | [dark](./dark/01c-meetings-chat-panel-min.png) |
| 01d-meetings-narrow | Meetings in a narrow window: the content cannot hold two 220 point columns, so the browser resolves to List at All meetings and the preview pane is hidden | 860x760 | stable | [dark](./dark/01d-meetings-narrow.png) |
| 01e-meetings-pane-long-notes | Meetings list detail pane: the Copy summary button beside the title, long notes drawn as markdown and scrolling under the pinned facts, a long people list folded to two names and a count | 330x760 | stable | [dark](./dark/01e-meetings-pane-long-notes.png) |
| 01f-meetings-search-counts | Meetings searched for "launch": the shared search bar with its total, and each meeting's match count in title, notes and transcript | 1225x800 | stable | [dark](./dark/01f-meetings-search-counts.png) |
| 01g-meetings-pane-markdown | Meetings list detail pane: notes with every markdown block, headings of all six levels, rules, nested lists, checkboxes, a table and code | 330x2796 | stable | [dark](./dark/01g-meetings-pane-markdown.png) |
| 01h-meetings-grouped-by-folder | Meetings root in Icons view: All meetings and Unfiled pinned above the Folders section of timeline tiles, the icon-size slider in the one-row header beside the view switch, and the library summary in the preview pane | 1225x800 | stable | [dark](./dark/01h-meetings-grouped-by-folder.png) |
| 01i-meetings-unfiled | Unfiled in List view with a search for "Quillet": the one matching meeting row and the Unfiled summary in the preview pane | 1225x800 | stable | [dark](./dark/01i-meetings-unfiled.png) |
| 01j-meetings-grouped-narrow | Icons view at the root in a narrow window: the preview pane hidden, the timeline tiles across the narrower grid and the header slider kept | 860x760 | stable | [dark](./dark/01j-meetings-grouped-narrow.png) |
| 01l-meetings-grouped-collapsed | Meetings root in List view: the sortable header over Name, Latest, Last meeting, Meetings, Recorded and People, All meetings and Unfiled first, Client projects folded open to show Workshops, and the folder summary in the preview pane | 1225x800 | stable | [dark](./dark/01l-meetings-grouped-collapsed.png) |
| 01m-meetings-folder-filter-grouped | Icons view inside Client projects: the Workshops tile in the Folders section, then the folder's own meetings as week-grouped list rows rather than thumbnails, and the path Meetings, Client projects in the header | 1225x800 | stable | [dark](./dark/01m-meetings-folder-filter-grouped.png) |
| 01n-folder-browser-inside | Icons view inside Client projects with Brennix Labs onboarding selected: its list row on the selection plate, the meeting notes and person chips in the preview pane, and the header path ending in the meeting | 1225x800 | stable | [dark](./dark/01n-folder-browser-inside.png) |
| 01o-folder-browser-columns | Columns view inside Client projects with Brennix Labs onboarding selected: column 1, the Client projects column with Workshops and its week-grouped meetings, and the meeting notes in the preview pane | 1225x800 | stable | [dark](./dark/01o-folder-browser-columns.png) |
| 01p-folder-browser-action-panel | Meetings browser with the action panel open: the View rows Icons, List and Columns, the Sort by rows, the Order rows, Icon size and Use as defaults, with no Group by rows | 1225x800 | stable | [dark](./dark/01p-folder-browser-action-panel.png) |
| 01q-folder-browser-path-menu | The Meetings part of the header path bar opened as the app's own Menu panel anchored under the bar: All meetings, Unfiled and the top-level folders | 1225x800 | stable | [dark](./dark/01q-folder-browser-path-menu.png) |
| 01r-folder-browser-sort-menu | Folder browser with the toolbar sort chip opened as the app's own Menu panel anchored under it: the five sort keys under Sort by with the current key checked and the two directions under Order | 1225x800 | stable | [dark](./dark/01r-folder-browser-sort-menu.png) |
| 01s-sidebar-compact-rail-600 | Meetings list at a 600 point compact width: the sidebar is the 68 point icon rail and the compact rail keeps one title-first list level while the preview hides before titles squeeze | 600x760 | stable | [dark](./dark/01s-sidebar-compact-rail-600.png) |
| 01t-sidebar-compact-overlay-600 | Meetings list at a 600 point compact width with the sidebar opened as the overlay: the full 196 point sidebar on a raised surface with a shadow, a scrim over the detail and the detail width unchanged | 600x760 | stable | [dark](./dark/01t-sidebar-compact-overlay-600.png) |
| 01u-browser-all | Merged browser at 1440 by 900 matching the All meetings artboard: column 1, the Up next row with Join, day groups with folder chips and avatar stacks, and the preview pane | 1440x900 | stable | [dark](./dark/01u-browser-all.png) |
| 01v-browser-nested | Merged browser at 1440 by 900 inside Client projects, Workshops: three columns, the parent column in compact rows, the Workshops meetings grouped This week, Last week and by month, and person chips in the preview pane | 1440x900 | stable | [dark](./dark/01v-browser-nested.png) |
| 01w-browser-rail | Compact rail inside Client projects, Workshops at 740 by 900: the 68 point sidebar rail, the workshops path header and view switch, one title-first list level and the 243 point preview pane | 740x900 | stable | [dark](./dark/01w-browser-rail.png) |
| 01x-browser-person | Person card open from a row's avatar inside Workshops: the initials avatar, name, meetings together, last meeting, shared folders, and Open in People, Meetings with the person and Rename speaker in the Menu panel | 1440x900 | stable | [dark](./dark/01x-browser-person.png) |
| 01y-browser-columns-root | Columns view at the Meetings root: column 1 alone with All meetings selected, the Folders header with its add button, and the library summary in the preview pane | 1225x800 | stable | [dark](./dark/01y-browser-columns-root.png) |
| 01z-meetings-compact-rail-740 | Meetings at 740 by 900 matching the Rail board: the 68 point rail, the Meetings then All meetings path header with the view switch, the search row with Last meeting sort and All meetings scope chips, one title-first list level beside the 243 point preview and the footer with the total, Open meeting, Ask and Actions | 740x900 | stable | [dark](./dark/01z-meetings-compact-rail-740.png) |
| 02-meetings-today | All meetings with a recording, a processing meeting and three events coming up: the Up next row with its Join key and the live meeting as a Recording row | 1225x800 | stable | [dark](./dark/02-meetings-today.png) |
| 02b-meetings-today-quiet-day | All meetings on a day with nothing recorded yet: the Up next row names the next event above the earlier days | 1225x800 | stable | [dark](./dark/02b-meetings-today-quiet-day.png) |
| 02c-meetings-today-folder | A folder holding a meeting from today: its meetings grouped This week and by month, without calendar events | 1225x800 | stable | [dark](./dark/02c-meetings-today-folder.png) |
| 02d-meetings-today-capture-mode | All meetings with the capture mode set per event: the Up next row and the live meeting row | 1225x800 | stable | [dark](./dark/02d-meetings-today-capture-mode.png) |
| 02e-meetings-today-finished | All meetings with two finished meetings today among the recording and processing rows | 1225x800 | stable | [dark](./dark/02e-meetings-today-finished.png) |
| 02f-meetings-today-finished-expanded | All meetings with a finished meeting from today selected: its row on the selection plate in the Today group and its notes in the preview pane | 1225x800 | stable | [dark](./dark/02f-meetings-today-finished-expanded.png) |
| 02g-meetings-today-finished-only | All meetings on a day with two finished meetings and no event coming up: no Up next row, the Today group first | 1225x800 | stable | [dark](./dark/02g-meetings-today-finished-only.png) |
| 02h-meetings-today-finished-many | All meetings on a long day: seven finished meetings in the Today group above the earlier days | 1225x800 | stable | [dark](./dark/02h-meetings-today-finished-many.png) |
| 02i-meetings-today-finished-narrow | All meetings in a narrow window on a day with two finished meetings: List resolved, rows keeping their trailing time and length while long titles truncate | 860x760 | stable | [dark](./dark/02i-meetings-today-finished-narrow.png) |
| 02j-meetings-today-live-actions | Meetings with the live meeting selected and the action panel filtered by "stop": Stop recording in Recording and Stop and discard in the Delete group | 1225x800 | stable | [dark](./dark/02j-meetings-today-live-actions.png) |
| 03-meetings-empty | Meetings with an empty library: the folder column with All meetings, Unfiled and Folders beside one merged empty pane reading No meetings yet with New meeting Command-N and Import audio, and the footer with 0 meetings, Ask and Actions | 1225x800 | stable | [dark](./dark/03-meetings-empty.png) |
| 04-meeting-notes | A finished meeting open on its notes: the meetings column, the slim header, the Notes and Transcript tabs over the document and the action bar | 1225x800 | stable | [dark](./dark/04-meeting-notes.png) |
| 04b-meeting-action-panel | A finished meeting with the action panel open on every former header action | 1225x800 | stable | [dark](./dark/04b-meeting-action-panel.png) |
| 04c-meeting-chat-panel | A finished meeting with the floating Ask panel open over the action bar | 1225x800 | stable | [dark](./dark/04c-meeting-chat-panel.png) |
| 04d-meeting-narrow-no-column | A finished meeting in a narrow window: the meetings column steps aside for the document | 860x760 | stable | [dark](./dark/04d-meeting-narrow-no-column.png) |
| 04e-meeting-column-resized | A finished meeting with the meetings column dragged wider, its width remembered | 1225x800 | stable | [dark](./dark/04e-meeting-column-resized.png) |
| 04f-meeting-column-failed | The meetings column with a live, a processing and a failed meeting: a coral dot, an amber dot and an open coral ring | 1225x800 | stable | [dark](./dark/04f-meeting-column-failed.png) |
| 04g-meeting-narrow-search | A meeting in a narrow window with its action panel filtered by "search": Search meetings opens the app's search where the column has no room | 860x760 | stable | [dark](./dark/04g-meeting-narrow-search.png) |
| 04h-meeting-action-panel-view | A meeting's action panel filtered by "meeting": the View rows that show, hide and search the meetings column and step through meetings | 1225x800 | stable | [dark](./dark/04h-meeting-action-panel-view.png) |
| 04i-meeting-notes-reading-markdown | Notes with every markdown block in the reading type, as quick notes and imported manual notes draw them off the page edge | 640x2278 | stable | [dark](./dark/04i-meeting-notes-reading-markdown.png) |
| 04j-meeting-markdown | A finished meeting whose notes use every markdown block: headings of all six levels, rules, nested lists, checkboxes, a table and code | 1225x1500 | stable | [dark](./dark/04j-meeting-markdown.png) |
| 04k-meeting-capture-mode-stored | A finished meeting that switched once: the header line names Live meeting, then In person | 1225x800 | stable | [dark](./dark/04k-meeting-capture-mode-stored.png) |
| 05-meeting-transcript | A finished meeting with no notes, open on its transcript | 1225x800 | stable | [dark](./dark/05-meeting-transcript.png) |
| 06-meeting-player | A finished meeting with a saved recording and its player | 1225x800 | stable | [dark](./dark/06-meeting-player.png) |
| 06b-meeting-player-scrub | The player waveform part way through, with the pointer scrubbing ahead and its time | 640x112 | stable | [dark](./dark/06b-meeting-player-scrub.png) |
| 07-meeting-recording-side-by-side | A meeting recording live, notes and live transcript side by side | 1225x800 | stable | [dark](./dark/07-meeting-recording-side-by-side.png) |
| 07b-meeting-recording-capture-mode | A meeting recording In person: the capture mode control beside Stop and the mode on the recording tag | 1225x800 | stable | [dark](./dark/07b-meeting-recording-capture-mode.png) |
| 07c-meeting-recording-capture-refused | A switch to Live meeting the engine refused: the control reads back In person and the header names the refusal | 1225x800 | stable | [dark](./dark/07c-meeting-recording-capture-refused.png) |
| 07d-meeting-recording-action-panel | A live meeting's action panel filtered by "stop": Stop recording with Command-period in Recording, and Stop and discard with Option-Command-period in its own Delete group, apart from Stop | 1225x800 | stable | [dark](./dark/07d-meeting-recording-action-panel.png) |
| 08-meeting-recording-narrow | A meeting recording live in a narrow window, one pane with the Notes and Live switch | 860x760 | stable | [dark](./dark/08-meeting-recording-narrow.png) |
| 09-meeting-recording-paused | A meeting recording, paused | 1225x800 | stable | [dark](./dark/09-meeting-recording-paused.png) |
| 10-meeting-processing | A meeting that stopped recording and is being processed, with the Notes and Transcript tabs over its notes | 1225x800 | stable | [dark](./dark/10-meeting-processing.png) |
| 10b-meeting-processing-transcript | The Transcript tab of a meeting being processed: the tabs and the waiting state, with no placeholder lines | 760x404 | stable | [dark](./dark/10b-meeting-processing-transcript.png) |
| 10c-meeting-processing-discard | A meeting still processing after a plain Stop: filtering actions by stop shows Discard and stop processing in the slot Stop and discard held | 1225x800 | stable | [dark](./dark/10c-meeting-processing-discard.png) |
| 11-search-results | Search typed in the main window, the meetings and dictations that match | 1225x800 | stable | [dark](./dark/11-search-results.png) |
| 12-people | People as a Finder list: the scope and sort chips, the sortable header, the unnamed voice pinned in its amber group above the people, a Contacts name with its lock beside a calendar name with its email, and the action bar with Play on Space and Edit name on Return | 1225x800 | stable | [dark](./dark/12-people.png) |
| 12b-people-action-panel | People with the action panel open for the selected person: edit name, play, show meetings, merge, meetings, samples and forget | 1225x800 | stable | [dark](./dark/12b-people-action-panel.png) |
| 12c-people-editing | People with a name being edited in place and the first person's meetings folded out under the row: the field well with the caret, the bar offering Save on Return | 1225x800 | stable | [dark](./dark/12c-people-editing.png) |
| 12d-people-200 | People at 200 percent zoom: Source, Email and Last met give way in that order, and Name, Meetings and Voice stay | 1225x800 | stable | [dark](./dark/12d-people-200.png) |
| 12e-people-min | People at the 520 point minimum window: Source, Email, Last met and Meetings give way, and the name that edits and the voice that plays stay | 520x760 | stable | [dark](./dark/12e-people-min.png) |
| 13-people-empty | People page with nobody yet: the People header, the shared borderless empty state with New meeting Command-N and Import audio, and the footer with the local voice sample note, Ask and Actions | 1225x800 | stable | [dark](./dark/13-people-empty.png) |
| 14-meetings-activity | Meetings on All activity: the scope chip, the figures with Privacy and the date menu in one gray line, one-line rows of every kind by day and the action bar | 1225x800 | stable | [dark](./dark/14-meetings-activity.png) |
| 14b-meetings-activity-action-panel | Meetings on All activity with the action panel open: the selected activity's actions, then Ask about activity, Show activity, Date range, Open insights and iCloud sync | 1225x800 | stable | [dark](./dark/14b-meetings-activity-action-panel.png) |
| 14c-meetings-privacy-on | Meetings with Privacy on: the switch lit in the gray line and the note under it | 1225x800 | stable | [dark](./dark/14c-meetings-privacy-on.png) |
| 15-dictations | Dictations: eight one-line dictations under the search field, Return to copy | 1225x800 | stable | [dark](./dark/15-dictations.png) |
| 15b-dictations-action-panel | Dictations with the action panel open: copy, paste to the front app, details and delete | 1225x800 | stable | [dark](./dark/15b-dictations-action-panel.png) |
| 15c-dictations-sync-notice | Dictations once app formatting is skipped: the iPhone sync notice in the action bar | 1225x800 | stable | [dark](./dark/15c-dictations-sync-notice.png) |
| 15d-dictations-search-counts | Dictations searched for "the": the shared search bar with its total, and each dictation's match count | 1225x800 | stable | [dark](./dark/15d-dictations-search-counts.png) |
| 16-dictations-empty | Dictations at 740 by 900 with none yet: the 68 point rail, the Dictations header, the Dictate into any text field state with the hold and release gesture row reading the configured prompt key cap, Change shortcut, and the footer with No dictations yet, Ask and Actions | 740x900 | stable | [dark](./dark/16-dictations-empty.png) |
| 17-dictionary | Dictionary as an editable table: the search bar with its filter and sort chips, the suggestions switch, the sortable column header, the new word row and one row per word with every field shown, and the action bar | 1225x800 | stable | [dark](./dark/17-dictionary.png) |
| 17b-dictionary-editing | Dictionary with one cell being edited in place: the Write as cell of a word in its field well, the bar naming the word and the column, Save on Return | 1225x800 | stable | [dark](./dark/17b-dictionary-editing.png) |
| 17c-dictionary-action-panel | Dictionary with the action panel open for the selected word: edit, threshold, tags, duplicate, select and delete | 1225x800 | stable | [dark](./dark/17c-dictionary-action-panel.png) |
| 17d-dictionary-bulk | Dictionary with three words marked and the bulk bar: threshold, tag and delete for all of them | 1225x800 | stable | [dark](./dark/17d-dictionary-bulk.png) |
| 17e-dictionary-search | Dictionary searched for "en": the shared search bar with its clear button, and the match tinted in each word and replacement cell | 1225x800 | stable | [dark](./dark/17e-dictionary-search.png) |
| 17f-dictionary-200 | Dictionary at 200 percent zoom: Added gives way first, the sort chip shows only its column and arrow, and the editable cells stay | 1225x800 | stable | [dark](./dark/17f-dictionary-200.png) |
| 17g-dictionary-min | Dictionary at the 520 point minimum window: Added and Tags give way and Heard as, Write as and Match stay, while the shared action bar runs past the right edge as it does on every list page at this width | 520x760 | stable | [dark](./dark/17g-dictionary-min.png) |
| 18-dictionary-empty | Dictionary with no words: the suggestions row with its short description and switch, and the empty state centered below it with Add word Command-N and Import dictionary Shift-Command-I | 1225x800 | stable | [dark](./dark/18-dictionary-empty.png) |
| 19-chat-window | The separate chat window: one frame, the 44 point header over the history sidebar and the composer | 720x202 | stable | [dark](./dark/19-chat-window.png) |
| 19b-chat-window-conversation | The separate chat window in a saved conversation: gray question pill, plain answer and the sidebar | 720x472 | stable | [dark](./dark/19b-chat-window-conversation.png) |
| 19c-chat-window-sidebar | The separate chat window with three saved chats in its sidebar | 720x313 | stable | [dark](./dark/19c-chat-window-sidebar.png) |
| 19d-chat-window-answering | The separate chat window while an answer streams: the square Stop in place of Send | 720x298 | moving | [dark](./dark/19d-chat-window-answering.png) |
| 19e-chat-model-picker | The chat window with the model picker open under the header's model chip: models grouped by provider with capability badges, the check on this chat's model and the key line | 720x620 | stable | [dark](./dark/19e-chat-model-picker.png) |
| 19f-chat-settings-docked | A wide chat window with the chat settings panel docked at its trailing edge: model, thinking, creativity, instructions, meeting context and tools | 1040x760 | stable | [dark](./dark/19f-chat-settings-docked.png) |
| 19g-chat-settings-overlay | The chat window at its default width with the chat settings panel over the conversation | 720x760 | stable | [dark](./dark/19g-chat-settings-overlay.png) |
| 19h-chat-answer-markdown | A chat answer that uses every markdown block, drawn by the shared block parser | 640x1751 | stable | [dark](./dark/19h-chat-answer-markdown.png) |
| 19i-chat-skills-menu | The chat window with the skills menu open under the header's sparkle: the first-run tip, skills grouped as From your history, Meeting templates and Yours with a description line each, and the preview of the highlighted skill | 720x760 | stable | [dark](./dark/19i-chat-skills-menu.png) |
| 19j-chat-skills-slash | The chat window with /sum typed in the composer: the same groups filtered on title and description, the hidden Hiring template found by the search and marked Hidden | 720x620 | stable | [dark](./dark/19j-chat-skills-slash.png) |
| 19k-chat-skills-manager | The Manage skills sheet: every skill grouped by source with its Show in menu box and drag handle, and the 1 to 1 template's detail with what it reads, where else it is used, its instructions and the actions a built-in allows | 760x600 | stable | [dark](./dark/19k-chat-skills-manager.png) |
| 19l-chat-window-terminal | The chat window in Terminal mode: the agent folder setup under the permanent notice about where an agent's content goes | 720x760 | stable | [dark](./dark/19l-chat-window-terminal.png) |
| 19m-chat-window-terminal-private | The chat window in Terminal mode with private mode on: the disabled message naming private mode first, under the same permanent notice | 720x760 | stable | [dark](./dark/19m-chat-window-terminal-private.png) |
| 21-insights | Insights page | 1225x800 | stable | [dark](./dark/21-insights.png) |
| 21-insights-full | Insights page, the whole page | 1225x1790 | stable | [dark](./dark/21-insights-full.png) |
| 22-shortcuts | Shortcuts: search on top, every shortcut in one table grouped by area, the global ones with key-cap recorders and switches, the rest fixed | 940x640 | stable | [dark](./dark/22-shortcuts.png) |
| 22-shortcuts-full | Shortcuts: search on top, every shortcut in one table grouped by area, the global ones with key-cap recorders and switches, the rest fixed, the whole page | 940x3000 | stable | [dark](./dark/22-shortcuts-full.png) |
| 22b-shortcuts-recording | Shortcuts with the dictation shortcut recording, Control and Option held | 940x640 | stable | [dark](./dark/22b-shortcuts-recording.png) |
| 22c-shortcuts-conflict | Shortcuts with Vidshot on Command-J: the amber conflict note and the count in the search bar | 940x640 | stable | [dark](./dark/22c-shortcuts-conflict.png) |
| 22d-shortcuts-search | Shortcuts filtered by a search for "meeting" | 940x640 | stable | [dark](./dark/22d-shortcuts-search.png) |
| 23-about | Settings window, About tab | 940x640 | stable | [dark](./dark/23-about.png) |
| 23-about-full | Settings window, About tab, the whole page | 940x3960 | stable | [dark](./dark/23-about-full.png) |
| 23b-about-notices | All notices sheet from View notices: the app license and the upstream MIT license at the top, then the third-party notices | 620x520 | stable | [dark](./dark/23b-about-notices.png) |
| 23c-about-notices-license-open | All notices sheet scrolled to the Inter entry with its full license text open | 620x520 | stable | [dark](./dark/23c-about-notices-license-open.png) |
| 23d-about-notices-model-terms | All notices sheet from View terms, opened at the model terms | 620x520 | stable | [dark](./dark/23d-about-notices-model-terms.png) |
| 23e-sidebar-settings-update | Sidebar with an app update waiting: the Settings row keeps its icon and whole label on one line with the compact Update capsule beside it, which drops to its indicator before the label could truncate | 1225x800 | stable | [dark](./dark/23e-sidebar-settings-update.png) |
| 23f-settings-window-about-update | Settings window opened from the Settings row's Update badge: the About tab open, its dot in the toolbar, the update notice on the page | 940x640 | stable | [dark](./dark/23f-settings-window-about-update.png) |
| 24-time-turner | Time Turner with capture off and no history: the 55 point header with the Screen history off chip, the centered 564 point setup card explaining focused-window capture, local storage and exclusions before confirmation, and the footer with the privacy note, Ask and Actions | 1225x800 | stable | [dark](./dark/24-time-turner.png) |
| 25-vidshots | Vidshots with recording off: the centered Record a Vidshot title and subtitle above the 472 point blocker card with Open settings, and the footer with the privacy note, Ask and Actions | 1225x800 | stable | [dark](./dark/25-vidshots.png) |
| 26-settings-general | Settings window, General tab | 940x640 | stable | [dark](./dark/26-settings-general.png) |
| 26-settings-general-full | Settings window, General tab, the whole page | 940x830 | stable | [dark](./dark/26-settings-general-full.png) |
| 26d-settings-search-floating | Settings window searched for "floating": the hit count on the Appearance tab, the other tabs dimmed, the matching rows under their heading with the word tinted | 940x640 | stable | [dark](./dark/26d-settings-search-floating.png) |
| 26e-settings-window-zoom | Settings window at 125 percent zoom, the window and its tabs grown with the main window's zoom | 1175x800 | stable | [dark](./dark/26e-settings-window-zoom.png) |
| 26f-settings-search-shortcuts | Settings window searched for "quill": the matching settings, then the matching shortcuts with the Shortcuts table's key caps, and the counts on their tabs | 940x640 | stable | [dark](./dark/26f-settings-search-shortcuts.png) |
| 27-settings-dictation | Settings window, Dictations tab | 940x640 | stable | [dark](./dark/27-settings-dictation.png) |
| 27-settings-dictation-full | Settings window, Dictations tab, the whole page | 940x980 | stable | [dark](./dark/27-settings-dictation-full.png) |
| 27b-settings-dictation-provider-menu | Settings window, Dictations tab, with the Provider pop-up button opened as the app's own Menu panel: the chosen row over the trigger with its title lined up, the mark column on the chosen row, and the pop-ups of the column sharing one width | 940x640 | stable | [dark](./dark/27b-settings-dictation-provider-menu.png) |
| 28-settings-meetings | Settings window, Meetings tab | 940x640 | stable | [dark](./dark/28-settings-meetings.png) |
| 28-settings-meetings-full | Settings window, Meetings tab, the whole page | 940x2640 | stable | [dark](./dark/28-settings-meetings-full.png) |
| 29-settings-appearance | Settings window, Appearance tab | 940x640 | stable | [dark](./dark/29-settings-appearance.png) |
| 29-settings-appearance-full | Settings window, Appearance tab, the whole page | 940x800 | stable | [dark](./dark/29-settings-appearance-full.png) |
| 30-settings-experimental | Settings window, Experimental tab | 940x640 | stable | [dark](./dark/30-settings-experimental.png) |
| 30-settings-experimental-full | Settings window, Experimental tab, the whole page | 940x1000 | stable | [dark](./dark/30-settings-experimental-full.png) |
| 31-models-dictation | Models: every model in one list by category, the first Dictation model in the pane | 940x640 | stable | [dark](./dark/31-models-dictation.png) |
| 31b-models-downloading | Models with the live caption model downloading: the percent in its row, the bar in the pane, "Downloading 1 model" and Pause on the action bar | 940x640 | stable | [dark](./dark/31b-models-downloading.png) |
| 31c-models-update | Models with a cleanup model one build behind: Update in blue, the notice in the pane, Update on Return | 940x640 | stable | [dark](./dark/31c-models-update.png) |
| 31e-models-action-panel | Models with the action panel open for the selected model | 940x640 | stable | [dark](./dark/31e-models-action-panel.png) |
| 31g-models-status-column | Models list with the fixed status column before the glyph: status, logo and name on one line in every section, each name whole, setting values as borderless chips and the size at the right | 940x640 | stable | [dark](./dark/31g-models-status-column.png) |
| 31h-models-language-chip-menu | Models row with the Language chip opened as the app's own Menu panel anchored under it: one radio list of the languages with the current value checked in the mark column | 940x640 | stable | [dark](./dark/31h-models-language-chip-menu.png) |
| 31i-models-precision-download-pane | Models detail pane for Bodhan Flex: Language, Precision and Output each on their own line in one label column, the Language picker showing its value | 940x640 | stable | [dark](./dark/31i-models-precision-download-pane.png) |
| 31k-models-chip-disabled | Models row for Bodhan Core while its variant downloads: the percent in the status column and the Precision chip disabled in tertiary ink | 940x640 | stable | [dark](./dark/31k-models-chip-disabled.png) |
| 32-models-streaming | Models: every model in one list by category, the first Live meetings model in the pane | 940x640 | stable | [dark](./dark/32-models-streaming.png) |
| 33-models-postprocessing | Models: every model in one list by category, the first Cleanup model in the pane | 940x640 | stable | [dark](./dark/33-models-postprocessing.png) |
| 34-models-quill | Models: every model in one list by category, the first Quill model in the pane | 940x640 | stable | [dark](./dark/34-models-quill.png) |
| 35-models-cotypist | Models: every model in one list by category, the first Cotypist model in the pane | 940x640 | stable | [dark](./dark/35-models-cotypist.png) |
| 36-onboarding-welcome | Onboarding, step 1 of 7 (welcome), for dictation and meetings, with the shared tagline and the four use-case cards whose short subtitles stay inside their borders | 640x520 | stable | [dark](./dark/36-onboarding-welcome.png) |
| 37-onboarding-model | Onboarding, step 2 of 7 (model), for dictation and meetings | 640x520 | stable | [dark](./dark/37-onboarding-model.png) |
| 38-onboarding-hotkey | Onboarding, step 3 of 7 (hotkey), for dictation and meetings | 640x520 | stable | [dark](./dark/38-onboarding-hotkey.png) |
| 39-onboarding-permissions | Onboarding, step 4 of 7 (permissions), for dictation and meetings | 640x520 | stable | [dark](./dark/39-onboarding-permissions.png) |
| 40-sheet-meeting-templates | Meeting templates sheet, no custom template yet | 760x520 | stable | [dark](./dark/40-sheet-meeting-templates.png) |
| 41-sheet-cleanup-prompts | Cleanup presets sheet, the built-in preset | 1060x560 | stable | [dark](./dark/41-sheet-cleanup-prompts.png) |
| 42-sheet-new-contact | New contact sheet, empty | 430x276 | stable | [dark](./dark/42-sheet-new-contact.png) |
| 43-sheet-speaker-assignment | Name a speaker sheet, three people to pick from | 300x300 | stable | [dark](./dark/43-sheet-speaker-assignment.png) |
| 44-sheet-granola-import | Granola import sheet, the export guide | 620x360 | stable | [dark](./dark/44-sheet-granola-import.png) |
| 45-sheet-iphone-pairing | iPhone pairing sheet with an invented code, waiting for the device | 430x353 | stable | [dark](./dark/45-sheet-iphone-pairing.png) |
| 46-panel-global-search | Global search panel, nothing typed | 620x229 | stable | [dark](./dark/46-panel-global-search.png) |
| 46b-panel-global-search-results | Global search panel, one-line results for a typed word | 620x256 | stable | [dark](./dark/46b-panel-global-search-results.png) |
| 46c-panel-global-search-actions | Global search panel, results with the action panel open | 620x283 | stable | [dark](./dark/46c-panel-global-search-actions.png) |
| 46d-panel-global-search-counts | Global search panel: each result's match count and the sentence that holds the match | 620x409 | stable | [dark](./dark/46d-panel-global-search-counts.png) |
| 46e-panel-global-search-sort-matches | Global search panel sorted by matches from the scope chip, the most matches first | 620x409 | stable | [dark](./dark/46e-panel-global-search-sort-matches.png) |
| 46f-panel-global-search-no-matches | Global search panel, a word nothing holds | 620x229 | stable | [dark](./dark/46f-panel-global-search-no-matches.png) |
| 46g-panel-global-search-overlay | Global search floating over the dimmed Meetings list with "beta" typed, as it shows after its fade in | 1225x800 | stable | [dark](./dark/46g-panel-global-search-overlay.png) |
| 47-sheet-speaker-backfill | Review older meetings sheet, one meeting to review | 748x156 | stable | [dark](./dark/47-sheet-speaker-backfill.png) |
| 48-notch-quill-listening | Notch instruction preview from Settings, Quill listening | 732x559 | stable | [dark](./dark/48-notch-quill-listening.png) |
| 49-notch-live-instruction | Notch, a spoken instruction in progress | 420x133 | stable | [dark](./dark/49-notch-live-instruction.png) |
| 50-notch-live-instruction-review | Notch, an instruction done and waiting for review: the short attention line over the Review in app button | 420x184 | stable | [dark](./dark/50-notch-live-instruction-review.png) |
| 51-recording-indicator-styles | Recording indicator style picker, Classic selected | 560x638 | stable | [dark](./dark/51-recording-indicator-styles.png) |
| 52-quill-answer | Quill answer panel | 460x242 | stable | [dark](./dark/52-quill-answer.png) |
| 53-feedback-pill-recording | Feedback capture pill, recording | 420x74 | stable | [dark](./dark/53-feedback-pill-recording.png) |
| 54-feedback-pill-ready | Feedback capture pill, ready to copy | 420x67 | stable | [dark](./dark/54-feedback-pill-ready.png) |
| 55-feedback-pill-failed | Feedback capture pill, failed | 420x67 | stable | [dark](./dark/55-feedback-pill-failed.png) |
| 56-meeting-now-before-start | Meeting now overlay before the start: an opaque field so only the meeting shows, title, time with the Google Meet platform, countdown, people, then one row with the split action, the labelled capture switch, Snooze and Dismiss with Escape | 1120x790 | stable | [dark](./dark/56-meeting-now-before-start.png) |
| 56b-meeting-now-started | Meeting now overlay after the start: the countdown reads Started 2 min ago with the same actions | 1120x790 | stable | [dark](./dark/56b-meeting-now-started.png) |
| 56c-meeting-now-no-link | Meeting now overlay for an event without a link: the primary action reads Transcribe only, there is no dropdown and no platform | 1120x790 | stable | [dark](./dark/56c-meeting-now-no-link.png) |
| 56d-meeting-now-narrow | Meeting now overlay at the 520 point minimum width: the split action on its own row, the capture switch, Snooze and Dismiss under it, and the card inside the window | 520x600 | stable | [dark](./dark/56d-meeting-now-narrow.png) |
| 57-templates-structured | Templates page with two invented custom templates above the starters, the structured one selected in the guided editor: icon button, status line, Use for new meetings switch, Instructions, Output layout with the placeholder chips | 1225x800 | stable | [dark](./dark/57-templates-structured.png) |
| 57b-templates-validation-error | Templates page editing the structured template with an unknown placeholder: the output layout validation error blocks saving and disables Save | 1225x800 | stable | [dark](./dark/57b-templates-validation-error.png) |
| 57c-templates-preview | Templates page with the structured template selected and its preview open on Fixture Customer Call with What is sent to the model expanded | 1225x1800 | stable | [dark](./dark/57c-templates-preview.png) |
| 57d-templates-empty | Templates page with no custom templates: the empty Custom state above the starters, with Auto preselected and its fallback and read-only callouts in the detail pane | 1225x800 | stable | [dark](./dark/57d-templates-empty.png) |
| 57e-templates-narrow | Templates page in a narrow window: one column, the selected structured template detail with its Back control above the action bar | 860x760 | stable | [dark](./dark/57e-templates-narrow.png) |
| 57f-templates-starter | Templates page with the first built-in starter selected: the read-only detail with the starter callout, Duplicate to edit and Set as default, and its instructions and output layout under the editor's block headers, in the editor's text area and type | 1225x800 | stable | [dark](./dark/57f-templates-starter.png) |
| 57g-templates-instructions-only | Templates page editing the instruction-only template whose instructions hold level-two and level-three headings: the empty Output layout, the heading helper callout with its section count and the preview listing the sections | 1225x1300 | stable | [dark](./dark/57g-templates-instructions-only.png) |
| 58-notice-call-end-countdown | Call-end countdown notice while counting: 10 seconds left, Keep recording and Stop now, no close button | 460x140 | stable | [dark](./dark/58-notice-call-end-countdown.png) |
| 58b-notice-call-end-countdown-final | Call-end countdown notice in its final seconds: 1 second left, the title and progress bar in warning amber, no close button | 460x140 | stable | [dark](./dark/58b-notice-call-end-countdown-final.png) |
| 58c-notice-call-end-undo | Post-stop Undo notice: Meeting stopped with Undo, the call source icon and its close button | 460x140 | stable | [dark](./dark/58c-notice-call-end-undo.png) |
| 58d-notice-call-end-signal-lost | Both notices side by side: the call-end countdown and the existing Meeting signal lost notice | 880x140 | stable | [dark](./dark/58d-notice-call-end-signal-lost.png) |
| context-menu-chat | The chat window with a saved chat's anchored item menu open below its history row | 720x600 | stable | [dark](./dark/context-menu-chat.png) |
| context-menu-dictionary | Dictionary with a word row's anchored item menu on its threshold page | 1225x800 | stable | [dark](./dark/context-menu-dictionary.png) |
| context-menu-flipped | The lowest meeting row at the 520 point minimum window size, its anchored item menu flipped above it | 520x600 | stable | [dark](./dark/context-menu-flipped.png) |
| context-menu-meetings | Meetings list with the third row's anchored item menu open below it, showing only the meeting actions | 1225x800 | stable | [dark](./dark/context-menu-meetings.png) |
| context-menu-people | People list with a person row's anchored item menu on its merge page | 1225x800 | stable | [dark](./dark/context-menu-people.png) |
| context-menu-today | The browser's Up next row with its anchored item menu open below it: the join, capture mode and calendar actions for the next event | 1225x800 | stable | [dark](./dark/context-menu-today.png) |

## Not captured

| Surface | Reason |
|---|---|
| Status bar menu and every AppKit menu (sort, filter, template, speaker label menus) | A menu draws only while AppKit tracks it open in a live menu session, which a hosted view cannot start |
| Onboarding steps 5 to 7 (dictation test, meeting summary, calendar access) | The view sends a later step back to Permissions while the test process lacks microphone access, which is real macOS state, not fixture data |
| The notch status bar while recording and dictating (`NotchStatusView`, `NotchIndicatorView`) | Both are private to `notch-indicator-controller.swift`, so the test target cannot build them |
| The floating meeting transcript panel (`FloatingMeetingTranscriptPanelView`) | Private to its file; the live transcript it hosts is drawn in screens 07 to 09 |
| Hover, pressed and keyboard focus looks of buttons and rows | Each control keeps them in its own `@State` or the focus system, which a still render cannot set |
| Native alerts other than the Stop recording warning, open and save panels, System Settings permission guides | AppKit draws them in their own windows outside the view tree; the warning is shown in the component reference as a snapshot of the real alert view |
| A live chat answer and a running agent terminal | Both need a model or a shell process, which the fixture does not start |
