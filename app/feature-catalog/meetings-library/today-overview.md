---
title: "Today overview"
description: "The day overview behind the Meetings page's Up next line. Its Today band shows live, upcoming, processing and failed meetings of the current local day as cards in time order, with finished meetings behind one quiet Finished disclosure, a count line and a day line. Each card's action row is a button: Stop on a live card and the armed join or Add to meetings action on an upcoming card, with a warning before Stop finalizes the recording."
trigger_phrases:
  - "today overview"
  - "today band"
  - "meetings of today"
  - "join and transcribe card"
  - "finished meetings disclosure"
version: 1.0.0.0
---

# Today overview

## 1. OVERVIEW

The Today band at the top of the Meetings list shows the current local day: live, upcoming, processing and failed meetings as full cards in time order, and finished meetings behind one quiet full-width `Finished (N)` disclosure, with a count line and a day line. Each card's action row is a button: Stop on a live card and the armed join or Add to meetings action on an upcoming card, with a warning before Stop finalizes the recording.

The merged meetings browser, described in [folder-browser.md](folder-browser.md), no longer draws the full band. At All meetings, with no search and no person filter, it reads the same overview and draws one 56 point Up next line above the day groups: the next event's times and title, how many more are coming up today, and its armed Join or Add to meetings action with Command-T. Its context menu carries the event's capture mode and the rest of its actions. Live, processing and failed meetings show as ordinary rows with their status tags, and Stop, Stop and discard and the live capture mode stay in the selected row's actions with their keys. The band component and its rules below are kept for that line and for the reference renders of the band.

---

## 2. HOW IT WORKS

`TodayOverviewLogic.overview` builds the band from two sources the app already holds: the meeting rows of the store and the visible upcoming events of the calendar monitor. `MeetingsListLogic.todayBandScope` decides where it shows. The whole library shows it every day, with the calendar events. A folder shows it only when the folder holds a meeting of today, with that folder's meetings and no calendar events, since an event belongs to no folder. A typed search hides it, in either scope. A meeting counts when its start time falls on the current local day; the day ends at local midnight. A meeting that is recording counts while it is live, even when it started before midnight, unless it started more than 24 hours ago. An upcoming event counts when it starts today and has not ended, is not an all-day event, and no meeting of today already carries its calendar event or occurrence. The cards sort by start time.

`TodayFinishedGroupLogic` splits the day's sorted cards into active cards and finished meetings. Finished means a recorded meeting with status completed ("Notes ready") or note only ("Note"). Live, upcoming, processing and failed cards stay active and keep the full `TodayCardView` card, its action row and its capture mode control. Active cards render first in time order, even when a finished meeting started earlier, in the same grid size, padding, typography and next-upcoming brighter edge. Finished meetings fold behind one quiet full-width disclosure below the active grid, where `N` is every finished meeting. The disclosure has no card surface and no border. When nothing is finished, no disclosure draws and the band looks as before.

The disclosure is collapsed by default. Its expansion is local state in `MeetingsView` keyed to the local day, so a new day, a recreated view and a new launch start collapsed; it is not a setting or a stored field. One click, Return or Space while the disclosure is the selected stop, or the VoiceOver default action toggles it. Space works while the empty search field holds the focus, as it does after every action or menu; once the field holds text, Space types into the search. The reveal follows `MuesliMotion` and Reduce Motion. Expanded rows are at most the five most recent finished meetings in time order, each a compact single-line row drawn by the shared `MuesliListRow` in the meetings list's own layout: the list's waveform, import or note icon, the title, then the start time and short duration on the right, with no status badge, the shared selection plate and hover colors, no card surface, no border and no action row. The "Finished" label, the row titles and the overflow line start at one left edge. With more than five finished meetings, the expanded group adds one quiet line such as "2 earlier in the meetings list below"; the disclosure count covers every finished meeting and the meetings list below still holds them all.

The header reads "Today" with the weekday, day and month, and a count line such as "2 recorded · 1 live · 3 coming up" that leaves out the parts that are zero, with "next meeting" and its Command-T key cap on the right. The count line wording and the optional next line keep their place. When nothing more is coming up today, the line names the first event of a later day, as "Next: Title, tomorrow 9:30". A day with only finished meetings keeps the header, the count line, the next line when a later event exists, the collapsed disclosure and the day line, and never shows "Nothing today yet"; only a day with no cards at all shows the quiet empty line.

Every active card is three lines on the card surface with a Slate edge and a 10 point radius: a gray time line, the title and a footer. An active recorded card (processing or failed) reads "9:30 · 22m", its title and a status tag ("Processing" or "Failed"), and draws a little dimmer. The live card has a coral edge on a faint coral fill, a coral time line such as "14:10 · live 12m", a "● Recording" tag and an action row button that reads "Stop" with the Command-period key cap of the Meeting menu's Stop Recording item; a narrower card shortens the tag to "● Live" first and then keeps only the key cap, so the footer never wraps. An upcoming card reads "15:00 to 15:30", its title and its action row button that runs the primary action from `TodayEventPrimary` with the Return key cap on the selected card (or the next upcoming card when nothing is selected), and the first one still to come has a brighter edge. VoiceOver still reads the countdown ("in 45 min"). With a meeting link and nothing recording it is the join default action from Settings, such as "Join & transcribe". While a recording runs or starts no second one can begin, so the card keeps the part of the default that does not record: a "Join & transcribe" or "Join only" default offers "Join only", and a "Transcribe only" default offers "Add to meetings". An event without a link offers "Add to meetings". The action panel follows the same rule and lists no join action that would record while a recording runs.

Both action rows are real buttons on the shared quiet button style `.muesli(.quiet, shape: .rounded(MuesliTheme.cornerSmall))` with their leading inset cancelled so the label aligns with the card's text column and the hover plate bleeds into the card padding, with the label and its key cap inside the button. They draw no resting chrome and take the shared 6 percent hover fill, the 11 percent pressed fill and the 2 percent press compression; a Stop row dims to 45 percent and cannot be clicked when no recording is active. Hovering the row does not also light the whole card. No coral is added to either row. The row's tooltip reads "Stop recording (Command-period)" or the join label with "(Return)". A card combined VoiceOver element offers the row action as a named action with the shortcut in words, "Stop recording, Command-period" or "Join only, Return", and the visible row is hidden so it is not read twice. `TodayCardActionLogic.resolve` in `today-card-action.swift` chooses the action, label and shortcut from the card state, and `TodayCardHitRouting.resolve` keeps a click on the action row, the capture mode control and the card body apart.

Upcoming cards and the live card end their time line with the Live meeting or In person control, so the footer keeps its action and key cap alone. An upcoming card shows the mode its recording will start in and the live card the mode it records in now; a card too narrow for the whole time line drops the end time first ("15:00"), and the live card keeps "live 12m". A click on the other segment, Command-L on the selected card or "Switch to In person" in the action panel changes it. See [../meeting-recording/capture-mode.md](../meeting-recording/capture-mode.md).

A row holds as many active cards as stay at least 132 points wide (`TodayOverviewBand.columns`), never more than the day has and at least five columns, so a normal day is one row and a busy day wraps onto more. A thin 4 point day line under the band spans the hours from 8:00 to 18:00, widened to whole hours so every card and the current time fit, with one mark per meeting and the current time as a coral tick, and no hour labels. It still draws every card's span: a live span in coral, an upcoming span in `borderStrong`, and finished, processing and failed spans in Iron (`listIron`, and `onAccent` for processing and failed), which stays visible on the `listHairline` track, and stays hidden from VoiceOver. The band redraws every minute.

A click on the active card body selects the card and never stops or joins; the action row is its own button, which runs Stop on a live card or the armed join or Add to meetings action on an upcoming card. A second join activation of the same event inside the double-click interval is ignored so a double click opens the call once. A double click or Return runs the card's primary action: on a live card Return still opens its notes, on an upcoming card it runs the armed join or Add to meetings, and on a recorded card it opens the meeting. A meeting that just ended stays a full processing card, and joins the finished group only when its status becomes completed or note only, with no grace timer. The capture mode control keeps its own hit area, so a click on either segment switches the mode and never runs the row action, and a click on the row never switches the mode. Stop from the row, the action panels, the meeting page, the floating pill, Command-period and the menu bar all open one warning sheet that names the meeting and says the recording will be finalized; Cancel is the default button, Escape cancels, and Stop recording takes a click or Command-Delete; Confirm calls `stopMeetingRecording()` once, and Cancel or Escape changes nothing. Automatic stops stay unwarned. A join is not guarded. No key is added to `MeetingsBottomEdge.listShortcuts`; Stop's Command-period stays with the menu.

The band is the first section of the keyboard selection: active cards in time order, then the finished disclosure when meetings are finished, then its expanded finished rows only while open, then the list rows. The arrow keys reach the active cards and the disclosure before the rows, though the list opens on its first row. The disclosure is one combined accessibility element named "Finished, N meetings" ("Finished, 1 meeting" for one) with a "collapsed" or "expanded" value, and it reports selected only while it is the keyboard stop, a "Show finished meetings" or "Hide finished meetings" hint and a default toggle action. Each expanded finished row is its own element reading title, time, duration and state in order; one click selects it, a double click or Return opens the meeting ("Open meeting"), and it exposes no Stop, join or capture control. Hidden rows are not in the accessibility tree, and when a selected or focused finished row collapses, selection reconciles and focus returns to the disclosure. Command-T selects the next meeting: the card of the meeting that is live now, else the next active card that has not ended, else it opens the finished group and selects its latest finished row (or the last card of the band when nothing is finished). A day with nothing shows one quiet line, "Nothing today yet", with the next event after it when there is one.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/meetings-today-overview.swift` | Handler | line 74: TodayOverviewLogic groups the day into recorded, live and upcoming cards and builds the count line and the day line |
| `muesli-native/sources/muesli-native-app/meetings-today-overview.swift` | Handler | line 276: TodayOverviewBand draws the header, the active cards, the finished disclosure and rows, and the day line |
| `muesli-native/sources/muesli-native-app/today-card-action.swift` | Handler | line 60: TodayCardActionLogic resolves the footer row action and hit routing of a Today card |
| `muesli-native/sources/muesli-native-app/today-card-action.swift` | Handler | line 152: StopRecordingWarning names the meeting and says the recording will be finalized before a stop |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 2542: historyRows draws the Up next line from the same overview above the All meetings day groups |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 2014: folderJoinNext runs the armed join or Add to meetings for the next event on Command-T |
| `muesli-native/sources/muesli-native-app/today-finished-group.swift` | Handler | line 31: TodayFinishedGroupLogic splits active and finished cards, caps the expanded rows and resolves the Command-T target |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Handler | line 52: MeetingsListLogic orders active cards, the finished disclosure, expanded finished rows and the list rows and resolves Command-T |
| `muesli-native/sources/muesli-native-app/app-state.swift` | Shared | `visibleUpcomingCalendarEvents` holds the calendar events the band reads |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/meetings-list-layout-tests.swift` | Automated test | Checks the grouping, finished status classification, active-first order, zero upcoming and seven-finished days, just-ended transition, selection order, disclosure toggle, focus return, Command-T, accessibility labels, the count line, the empty day, the day boundary at local midnight, a live recording across midnight and a busy day, the row action for every card state, the hit routing and the stop warning presenter |
| `muesli-native/tests/muesli-tests/meeting-detail-chrome-tests.swift` | Automated test | Checks where the band shows: the library, a folder with a meeting today, and never during a search |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/today-overview.md`
- Origin: fork-added (raycast-layout-pilot)

Related references:
- [meetings-screen.md](meetings-screen.md) - The Meetings list the band sits on
- [meetings-list-keyboard.md](meetings-list-keyboard.md) - Keyboard selection, the action bar and the action panel
- [../meeting-detection/meeting-join-action.md](../meeting-detection/meeting-join-action.md) - The join default action an upcoming card runs
