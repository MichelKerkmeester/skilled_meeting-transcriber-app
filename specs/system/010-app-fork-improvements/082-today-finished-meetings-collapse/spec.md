---
title: "Feature Specification: Phase 82: today-finished-meetings-collapse"
description: "Collapse the finished meetings of the Today band into one quiet Finished (N) disclosure with compact single-line rows when expanded, so the live and upcoming meetings keep full card size and visual priority. Covers state, persistence, keyboard and VoiceOver access, zero-upcoming and many-finished days, a meeting that just ended, and compatibility with the 059 next-meeting patch and 068 card click actions."
trigger_phrases:
  - "today finished meetings collapse"
  - "phase 82 today finished"
  - "collapse finished meetings"
  - "minimize completed meetings today"
  - "finished meetings disclosure today"
  - "upcoming meeting stand out today"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 82: today-finished-meetings-collapse

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, the operator's UX follow-up to the screenshot of five equal Today cards |
| **Status** | Done, landed as 41b688d2. Hidden install deferred to the operator. Manual checks are the operator's and stay unticked in scratch/manual.md. Closing alignment waived by the overnight directive default, 2026-12-17 |
| **Created** | 2026-12-16 |
| **Branch** | main, landed as 41b688d2 |
| **Parent Spec** | ../spec.md |
| **Phase** | 82 of 82 |
| **Predecessor** | 081-public-readme-and-docs-marketing, by packet numbering |
| **Successor** | None |
| **Owner** | DeepSeek for logic, state, selection, accessibility wiring, tests and records; Opus medium for visual UI design and fixture render pages only |
| **Handoff Criteria** | This packet validates with `RESULT: PASSED`, the operator answers Q1 to Q8 or accepts the recommended defaults, 059's next-meeting patch has landed or is rebased first, and the build plan names every file, line, suite, render and record it will touch. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the Today band's grouping and layout of finished recorded meetings, its collapsed Finished (N) disclosure and compact expanded rows, the local expansion state and its effect on the Meetings list selection order and Command-T after the 059 next-meeting patch, the VoiceOver and keyboard model of the disclosure and finished rows, and the tests, fixture renders, catalog, playbook, screenshot library and changelog line the change needs.

It does **not** change the Meetings list rows below the band, the detail pane, the day line's time window, the count line wording, the card action rows and Stop warning owned by 068, the capture mode switch owned by 062, the Meeting Now overlay owned by 064, the meeting notification panel, the calendar monitor or the meeting store. It adds no permission, network call, stored field or setting. It leaves `transcriber-app/design-system/` untouched, including `styles/raycast/DESIGN.md` and `styles/mapping.md`.

**Dependencies**:

- `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scratch/next-meeting.patch`: the ready, unlanded patch that changes Command-T from the first Today card to the next meeting target (live, else next not-ended card, else last card) and renames the hint from "jump to today" to "next meeting". It sits on base `db2ba09` and is queued to rebase onto current main after capture mode `412486d` (`scratch/takeover-state.md:171`, `:183`, `:190`; `wednesday-queue.md` item 3). 082 builds on that target rule, not on the current `firstTodayItem` behavior, and must land after or rebase with it.
- `068-today-card-click-actions`: owns the live and upcoming footer buttons, hover and pressed feedback, Stop warning, hit routing and accessibility actions on the full cards (`068-today-card-click-actions/spec.md:198-213`, `:236-254`). 082 keeps those full cards and their action rows intact, gives finished rows no action row, and sequences after or cleanly rebases with 068.
- `062-capture-mode-switch`: owns the capture mode control on the live and upcoming cards (`meetings-today-overview.swift:466-484`; `meeting-capture-mode-control.swift:158-226`). Read only here.
- `064-meeting-now-overlay`: owns the full-window overlay for the imminent or running meeting and explicitly excludes the Today band from its scope (`064-meeting-now-overlay/spec.md:42`, `:135`). 082 does not touch the overlay.
- The screenshot reference harness `ScreenshotReferenceRenderTests` with a synthetic `CFFIXED_USER_HOME` and `TRANSCRIBER_SCREENSHOT_RENDER=1` (`transcriber-app/assets/screenshots/screens/index.md:25-34`).
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Overview

Finished meetings stop competing as full-size Today cards: they fold into one quiet Finished (N) disclosure with compact single-line rows when expanded, while the live and upcoming meetings keep full card size and visual priority.

### Operator Request (verbatim, 2026-12-15)

> "We should minimize or collapse the meetings that are finished, so the one coming up stand out more"

The operator's screenshot, described in the dispatch and not available to this planner, shows the Today strip with five equal-size cards, all labelled "Notes ready", so the upcoming meeting does not stand out. The screenshot is not copied into this packet or any tracked file.

### Problem Statement

Every meeting of the local day renders in one `LazyVGrid` of identically shaped cards, whether it is upcoming, live or finished (`meetings-today-overview.swift:345-369`, `:418-447`). `TodayOverviewLogic.overview` turns each meeting of the day into a `TodayCard` with kind `.recorded(MeetingStatus)`, `.live` or `.upcoming` (`:16-21`, `:75-107`) and then sorts all of them by start time alone (`:109-112`). The grid columns are computed from the band width, with a minimum of five columns and a maximum of eight, and at a normal window width five cards fill the row edge to edge (`:347-348`, `:371-387`). A recorded card keeps the same padding, title weight, border and card surface as an upcoming card; only its footer badge, its muted 0.75 opacity and the absence of a capture switch differ (`:418-447`, `:521-524`, `:550-559`). Completed meetings draw the neutral badge "Notes ready" (`:143-151`, `:521-524`), so a morning of finished meetings reads as a row of equal "Notes ready" tiles and the one upcoming card competes with all of them for attention.

### Purpose

Give the rest of the day the visual weight. Finished meetings (defined in Q1 as `.completed` and `.noteOnly`) collapse into one quiet disclosure line below the full cards, expanded on demand into compact single-line rows. Live, upcoming and still-working or failed meetings keep the full card, the existing brighter edge for the next upcoming meeting stays, and the keyboard, VoiceOver, selection order and Command-T remain complete and predictable.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Read statically on 2026-12-16 from the current tree, planning only. No app command was run, no Skilled Transcriber library or database was read, and the operator's screenshot was not available as a file. The findings are citations to the cited lines.

| Fact | Evidence |
|------|----------|
| A card's kinds are recorded(status), live and upcoming | `transcriber-app/native/sources/native-app/meetings-today-overview.swift:16-21` |
| Recorded statuses are recording, processing, completed, noteOnly and failed | `transcriber-app/native/sources/transcriber-core/storage-models.swift:15-21` |
| Status labels are "Notes ready", "Processing", "Recording", "Note", "Failed" | `meetings-today-overview.swift:143-151` |
| The current tree still has Command-T jump to the first Today card | `transcriber-app/native/sources/native-app/meetings-list-layout.swift:46-48`; `meetings-view.swift:1403-1407`; `meetings-today-overview.swift:331-337` |
| The 059 next-meeting patch is not applied in the current tree | `git` working tree read plus `scratch/takeover-state.md:183`, `:190` |
| The Today band fixture pages are 01, 01d, 02, 02b, 02c and 02d | `transcriber-app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift:1034`, `:1047`, `:1060-1077` |
| Existing screenshot index describes 121 states in Dark only | `transcriber-app/assets/screenshots/screens/index.md:23` |

N/A: no app command was run. This packet plans only; the running app, its library and the operator's screenshot file are out of bounds, and the static reads above are the whole evidence.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:findings -->
## 3. RESEARCH, AS FOUND IN THE CODE

### 3.1 How the Today band is built

| Part | Source | What it is |
|------|--------|------------|
| Band placement | `meetings-view.swift:624-660` | `listView` builds the overview, scope and selection order, then places `todayBand` above the list and detail pane, with a hairline under it (`:655-660`) |
| One-minute refresh | `meetings-view.swift:978-1009` | `todayBand` wraps `TodayOverviewBand` in `TimelineView(.everyMinute)`, recomputing `TodayOverviewLogic.overview` with `fixedNow ?? timeline.date` (`:981-988`) |
| Fixing the moment for renders | `meetings-today-overview.swift:244-255`; `screenshot-reference-render-tests.swift:787-801` | `meetingsTodayNow` environment key lets the render suite pin the drawn day |
| Model | `meetings-today-overview.swift:11-68` | `TodayCardID` (meeting id or event id), `TodayCard.Kind`, `TodayOverview` with cards, counts, window, nowFraction, spans and nextLine |
| Meeting cards | `meetings-today-overview.swift:85-99` | Recording meetings count while live up to the 24 hour horizon (`:87-94`); other meetings count when their start is on the same local day (`:95-98`), with card end = start + duration |
| Upcoming event cards | `meetings-today-overview.swift:101-107`, `:182-188` | Non-all-day events starting today and ending after now, minus events already represented by a meeting of today |
| Order | `meetings-today-overview.swift:109-112`, `:190-195` | Sort by start ascending, ties meeting before event |
| Counts and next line | `meetings-today-overview.swift:114-141`, `:169-180` | recordedCount counts every recorded card; countLine joins non-zero parts with a middle dot; nextLine names the first later-day event when no upcoming card remains today |
| Header | `meetings-today-overview.swift:307-341` | "Today", date, count line, optional next line, and the Command-T hint with its label |
| Empty day | `meetings-today-overview.swift:67`, `:281-293` | "Nothing today yet" plus nextLine when there is one |
| Day line | `meetings-today-overview.swift:155-166`, `:596-630` | Working day 8:00 to 18:00 widened to whole hours; one span per card across the window; coral tick at now; hidden from VoiceOver (`:620`) |

### 3.2 How cards are ordered and sized

| Property | Value | Source |
|----------|-------|--------|
| Layout | `LazyVGrid` with flexible columns, spacing `rem(8)` | `meetings-today-overview.swift:345-369` |
| Column count | `max(1, min(columns, maximumColumns, max(overview.cards.count, minimumColumns)))` | `:347-348` |
| Maximum columns | 8 | `:371` |
| Card minimum width | 132 points | `:372` |
| Minimum columns | 5, so a quiet day does not stretch one card edge to edge | `:374` |
| Width-derived columns | inner width = width - 2 * 16; fit = floor((inner + 8) / (132 + 8)); clamp 1 to 8 | `:383-387` |
| Column source | `TodayOverviewBand.columns(forWidth:)` from the list width divided by zoom factor | `meetings-view.swift:656` |
| Card body | `VStack` spacing 3: time line, title (12 medium, 1 line), footer | `meetings-today-overview.swift:418-428` |
| Card padding and frame | horizontal 10, vertical 8, maxWidth infinity, topLeading | `:429-431` |
| Card surface | RoundedRectangle radius 10, white 0.05 under fill with a lip, optional hover fill | `:432-440` |
| Card border and opacity | 1 point border; recorded cards opacity 0.75 unless selected | `:441-446` |
| Next card edge | First `.upcoming` card gets `borderStrong`; live gets coral; selected gets `textTertiary`; otherwise `listBorder` | `:376-379`, `:555-559` |
| Selection | One click selects (simultaneous tap), double click activates | `:447-450` |
| Accessibility | One combined element with label "title, time, status", default action activates, capture mode action when present | `:451-461`, `:495-499` |

At the normal window size a day with five or more cards therefore fills one row of five equal-width tiles, and a finished morning card is visually the same size and shape as the one card that is coming up.

### 3.3 The states that exist today

| Card state | Footer label | What draws now | Controls | Source |
|------------|--------------|----------------|----------|--------|
| Upcoming event | "Coming up" | Full card, time range "start to end", title, primary action label with Return key cap; first upcoming gets the brighter edge; VoiceOver also reads the countdown | Capture mode switch at end of time line; body selects; double click or Return runs armed join or Add to meetings | `meetings-today-overview.swift:101-107`, `:213-241`, `:466-484`, `:512-520`, `:555-559`, `:589-593`; `meetings-view.swift:1085-1105` |
| Live recording | "Recording" | Full card, coral border and faint coral fill, coral time line with "live Nm", coral "● Recording" badge, Stop control | Capture mode switch; Stop row becomes a real quiet button with warning in 068; body selects, Return opens notes | `meetings-today-overview.swift:31-37`, `:87-94`, `:466-484`, `:504-511`, `:527-548`, `:550-559`; `068/spec.md:236-254` |
| Recorded, completed | "Notes ready" | Full recorded card at 0.75 opacity unless selected, neutral badge, time "start · duration" | No action row, no capture switch; body selects, double click or Return opens meeting | `meetings-today-overview.swift:95-98`, `:143-151`, `:446`, `:521-524`; `meetings-view.swift:1090-1093` |
| Recorded, processing | "Processing" | Same full recorded card with warning badge | Same as completed | `meetings-today-overview.swift:146`, `:521-524` |
| Recorded, note only | "Note" | Same full recorded card with neutral badge | Same as completed | `meetings-today-overview.swift:148`, `:521-524` |
| Recorded, failed | "Failed" | Same full recorded card with destructive badge | Same as completed | `meetings-today-overview.swift:149`, `:521-524` |
| Empty day | "Nothing today yet" | One quiet line with optional next event line | None | `meetings-today-overview.swift:67`, `:125`, `:281-293` |

Ended calendar events disappear from the band on the next minute refresh because `event.endDate > now` is required (`meetings-today-overview.swift:101-107`). A meeting that has just stopped recording stays `.recording` until the controller updates its status, then becomes `.processing`, then `.completed` or `.failed`.

### 3.4 Selection, keyboard and the 059 next-meeting patch

Today cards are the first section of the Meetings list keyboard order: `MeetingsListLogic.order` maps `today.cards` to `.today(id)` items before the day-group rows (`meetings-list-layout.swift:30-38`). Effective selection keeps a stored item when it is still in order, otherwise picks the first meeting row, otherwise the first Today card (`:40-43`). Command-T currently selects `firstTodayItem` (`meetings-list-layout.swift:46-48`; `meetings-view.swift:1403-1407`), and the band header says "jump to today" next to the Command-T key cap (`meetings-today-overview.swift:331-337`). Return runs the selected item's primary action (`meetings-view.swift:1391-1394`), which is "Open meeting" for a completed meeting (`:1090-1093`).

The ready patch `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scratch/next-meeting.patch` has not landed. In the patch:

- `nextMeetingItem(in:today:now:)` replaces `firstTodayItem`: it chooses the card of the meeting that is live now, else the next card whose `end > now`, else the last card of the band, returning nil when the band is hidden (`next-meeting.patch:62828-62839`).
- The header hint becomes "next meeting" (`next-meeting.patch:62856-62863`) and the Shortcuts row becomes "Next meeting" (`:62902-62909`).
- Command-T calls `nextMeetingItem` (`:62890-62895`) and tests cover live, next upcoming and ended day fallback (`:62925-62951`).
- The patch also updates the today-overview and keyboard catalog entries and the pending changelog line (`:62771-62815`).

The operator chose "Command-T select next meeting" on 2026-12-14 (`scratch/takeover-state.md:171`), and the patch is landing queue item 1 then Wednesday item 3, after a rebase onto current main (`scratch/takeover-state.md:183`, `:190`). 082 builds on this patch rather than replacing it: live and upcoming cards stay the Command-T targets, the "next meeting" hint stays, and only the fallback when no active card remains must account for the collapsed finished group (Q7). 082 must not duplicate the patch's Command-T rename or its docs edits; it rebases after the patch lands.

### 3.5 Relationship with 068 click actions and 064 overlay

- **068 today-card-click-actions** makes the live footer Stop row and the upcoming footer join row real quiet buttons with hover, pressed, disabled and focus feedback, keeps the card body select-only, keeps the capture mode control's hit area separate, and adds a Stop warning sheet (`068/spec.md:198-213`, `:236-254`). Its files are `meetings-today-overview.swift`, `meetings-view.swift`, a new `today-card-action.swift`, tests, renders, catalogs, playbook and changelog (`068/spec.md:215-228`). 082 changes only the band's presentation and selection of finished meetings, so those full-card action rows stay untouched. Finished rows are new compact rows with no action row, so a finished meeting never gains Stop or join, and a click on it selects and a double click or Return opens the meeting as today. 082 must rebase after 068 lands or coordinate if 068's files are still in flight.
- **064 meeting-now-overlay** is a full-window overlay inside Skilled Transcriber for the meeting starting in a minute or already running, built from `TodayEventPrimary` and the capture switch, and it explicitly leaves the Today band out of scope (`064/spec.md:42`, `:135`, `:148-150`). 082 does not touch the overlay, its settings or its scheduler. Both changes make the imminent meeting louder in different surfaces; they share only read-only rules such as `TodayEventPrimary`.
- **069-item-context-menus** and **062-capture-mode-switch** are out of scope. The capture mode control on full cards must stay as it is (`meeting-capture-mode-control.swift:158-226`).

### 3.6 Design system rules this must follow

| Reference | Rule | How it lands here |
|-----------|------|-------------------|
| `transcriber-app/design-system/README.md:275-279` | Status labels use `TranscriberBadge(text:tone:)` and a card takes `transcriberCard(inset:)` with `backgroundRaised`, `cornerMedium` and a `surfaceBorder` hairline | Finished rows use the shared `TranscriberListRow` with the list's waveform, import or note icon, title and trailing time and short duration, no status badge, the note icon marking note-only meetings, and drop the card surface, while the disclosure line uses existing quiet control treatment (revised by the UI review fixes, 2026-12-17) |
| `transcriber-app/design-system/README.md:582-587` | The Today band spans the page under the search bar, one row of cards when the day fits; meetings list rows are one line at 36pt | Compact finished rows follow the one-line list rhythm at or below the 36pt `TranscriberListMetrics.rowHeight` (`list-components.swift:159`), not a new visual language |
| `transcriber-app/design-system/styles/mapping.md:134-138`, `:186`, `:236`, `:240` | The interface is achromatic; coral marks live state and destructive actions only; badges are 6 point rounded tags; selection uses the neutral plate, not coral | No new hue, no coral on finished rows or disclosure; selection uses `TranscriberSelectionPlate` or the existing hover and selection colors (`list-components.swift:189-209`) |
| `transcriber-app/design-system/README.md:86`, `:541`, `:636`; `time-turner-todos-view.swift:12`, `:33` | Optional detail sits in disclosures; Time Turner already hides completed to-dos behind `DisclosureGroup("Completed (N)", isExpanded:)` with local state | The Finished (N) disclosure follows the same local expansion pattern and shared helper styles |
| `transcriber-app/design-system/styles/raycast/DESIGN.md:153-161` | Ghost actions are quiet at rest and change on hover; key caps are tactile | The disclosure row is quiet at rest with hover and focus feedback from shared styles; no new token, no `mapping.md` or `DESIGN.md` edit |

`DESIGN.md` and `mapping.md` under `transcriber-app/design-system/styles/` are read only. The visual work uses `TranscriberTheme`, `rem`, `TranscriberBadge`, `TranscriberSelectionPlate`, `TranscriberButtonStyle` and `TranscriberMotion`, and adds no color role.
<!-- /ANCHOR:findings -->

---

<!-- ANCHOR:design-options -->
## 4. DESIGN OPTIONS AND RECOMMENDATION

### 4.1 Option A: Collapsed Finished (N) disclosure with compact expanded rows (recommended)

**Shape**: full-size active cards (live, upcoming, and per Q1 processing and failed) stay in their existing grid at the top of the band, time ordered. Below them sits one quiet single-line disclosure, "Finished (N)" with a chevron. Collapsed is the default. Activating it expands N compact single-line rows, one per finished meeting, in a plain full-width stack in the shared meetings list row layout with the list icon, title, trailing time and short duration and no status badge, using the list's 36pt rhythm or slightly tighter (`list-components.swift:159`), with hover and a selection plate but no card surface, no border and no action row (revised by the UI review fixes, 2026-12-17).

**Trade-offs**: strongest visual priority for the upcoming and live meetings because they are the only card-sized surfaces left; one extra click to see finished titles, though every finished meeting is still in the list below; needs clear keyboard, VoiceOver, selection and Command-T handling and an overflow cap for busy days; expansion state can be local and transient.

### 4.2 Option B: Always-visible compact single-line finished row group

**Shape**: no disclosure; finished meetings always render as compact single-line rows under the active cards. Each row is a keyboard stop.

**Trade-offs**: no hidden information and no expand or collapse state to manage. However, many finished meetings still take substantial vertical space and gather into the same visual block the operator asked to minimize; on a zero-upcoming day with many finished meetings the band fills with rows again; there is no single collapsed summary line that immediately tells the eye "the rest is done".

### 4.3 Option C: Reduced-height de-emphasized finished card in the same grid

**Shape**: keep every card in the existing grid and time order, but give recorded cards a shallower height, lighter padding, smaller type or less chrome so they read quieter than upcoming cards.

**Trade-offs**: smallest change to the click and hit-routing model from 068 and no new disclosure state. However, five equally wide tiles still compete spatially, the upcoming card is still the same width as its finished neighbours, and reducing a three-line card (time, title, badge) enough to matter risks truncation or illegible metadata. It softens the problem rather than collapsing it, so it does not meet the request as strongly as Option A.

### 4.4 Comparison

| Concern | Option A: disclosure plus compact rows | Option B: always-visible compact rows | Option C: reduced cards |
|---------|----------------------------------------|----------------------------------------|--------------------------|
| Priority for upcoming and live | Strongest: only they keep full card size and the top row | Good: active cards are on top, but finished rows remain visible bulk | Weak: finished tiles keep equal width and share the grid row |
| Hidden information | Titles behind one disclosure, one click or Return; list below still shows all | None | None |
| State and persistence | One local expanded flag, collapsed by default (Q2) | None | None |
| Keyboard and VoiceOver | Disclosure is one stop plus rows only when expanded | Each row is a stop; no toggle | Existing card model almost unchanged |
| Zero upcoming | Header, next line, one Finished (N) line and day line stay compact | Row stack occupies the band | Five muted cards still fill the band |
| Many finished | Collapsed stays one line; expanded capped with overflow line (Q5) | Long band always | Long grid of muted cards always |
| Just ended | Folds in once finished; selection reconciles (Q6) | Row appears at once; selection reconciles | Card shrinks in place |
| Interaction with 068 | None on finished rows; live and upcoming action rows untouched | Same | Same model, but recorded card body must stay unchanged |
| Effort and risk | Medium: new pure grouping, state, selection, render pages | Low to medium: grouping plus rows | Low: visual tweaks only |

### 4.5 Recommendation

Adopt **Option A**, reusing Option B's compact single-line row as the expanded content. It matches the operator's words "minimize or collapse" directly, leaves the live and upcoming cards as the only full card surfaces, and keeps every finished title one click, Return or VoiceOver action away with the full meetings list still below the band. Option B is the fallback if the operator rejects a disclosure; Option C is rejected as the primary answer because it does not clearly separate the upcoming card from finished neighbours.

### 4.6 Behavior contract for the recommended option

- **Active versus finished**: finished means `.recorded` with status `.completed` or `.noteOnly` (Q1). `.live`, `.upcoming`, `.recorded(.processing)` and `.recorded(.failed)` stay full cards with the current `TodayCardView`. If no finished meeting exists, no disclosure renders and the band looks as it does today.
- **Order and priority**: the active cards render first in time order, even when an earlier finished meeting precedes a later upcoming one. The disclosure sits below the active grid and above the day line. The first upcoming card keeps its brighter edge (`isNext`, `meetings-today-overview.swift:376-379`, `:555-559`); active cards keep their existing grid size, padding and typography (Q8). The header count line ("N recorded · N live · N coming up") and the optional "Next: ..." line keep their wording and placement; the disclosure count is separate and names only finished meetings.
- **Expand and collapse state**: collapsed by default. Expansion is local view state in the Meetings view, not persisted: a fresh launch and a new local day start collapsed, and it resets when the window or view is recreated (Q2). Toggling is one click on the disclosure row, Return or Space while it is the selected stop, or its VoiceOver default action. Space also toggles while the empty search field holds the focus, the disclosure is the selected stop and the action panel is closed (revised by the UI review fixes, 2026-12-17). Animating the reveal follows `TranscriberMotion` and Reduce Motion, and no timer or polling loop is added.
- **Keyboard and VoiceOver**: the Today band's selection order becomes active cards, the disclosure stop, then finished rows only while expanded, then the list rows below. The disclosure is one combined element with the label "Finished, N meetings" ("Finished, 1 meeting" for one, revised by the UI review fixes, 2026-12-17) and the value "collapsed" or "expanded" (or an equivalent label that names the count and state), a hint that says "Show finished meetings" or "Hide finished meetings", and a default action that toggles. Its selected trait follows the keyboard selection rather than expansion, as revised by the UI review fixes, 2026-12-17. Hidden rows are not in the accessibility tree. Each expanded row is its own element drawn by the shared `TranscriberListRow` in the meetings list layout with the list icon, title, trailing time and short duration and no status badge (revised by the UI review fixes, 2026-12-17), reading title, time, duration and state in that order, and it selects on one click, opens on double click or Return ("Open meeting"), and has no action row. If the focused or selected finished row disappears when the group collapses, focus returns to the disclosure and selection reconciles through the existing effective-selection rule (`meetings-list-layout.swift:40-43`).
- **Zero upcoming meetings**: with only finished meetings today, the band still shows the header, count line, "Next: ..." when a later event exists, the collapsed Finished (N) disclosure and the day line. The empty "Nothing today yet" line stays only for a day with no cards at all. Finished meetings stay collapsed by default; expansion is the person's choice (Q4).
- **Many finished meetings**: the collapsed disclosure count covers every finished meeting. Expanded shows at most five most recent finished rows in time order, followed by one quiet line naming the rest, for example "2 earlier in the meetings list below" (revised by the UI review fixes, 2026-12-17). The list below still holds every meeting. The cap is one constant so Q5 can change it without layout rework.
- **A meeting that just ended**: a live recording moves to a full `.processing` card when it stops, and joins the finished group only when its status becomes `.completed` or `.noteOnly`; there is no grace timer or separate just-ended state (Q6). Selection reconciles through the existing order-change path (`meetings-view.swift:684-686`) and the Command-T target recomputes on the updated overview.
- **Interaction with 068 click actions**: live and upcoming cards keep the exact 068 action rows, warning sheet, hover and pressed feedback, body selection and capture mode hit area. Finished rows and the disclosure are separate views outside `TodayCardView`: the disclosure toggles only, a finished row selects and opens only, and no finished row ever shows Stop, a join label or a capture mode control. 068's resolver and hit-routing tests stay green. 068 lands first or 082 rebases after it.
- **Command-T with 059 next-meeting**: after 059's patch lands, Command-T keeps its live, then next-not-ended target and its "next meeting" hint. When neither exists but finished meetings do, Command-T expands the finished group and selects the latest finished row (Q7). 082 rewrites only 059's last-card fallback for the collapsed group, not the other targets.
- **Day line**: the day line still draws every meeting's span across the working day so the day's shape stays truthful. Default taken under the review-fix pass, 2026-12-17: finished spans render in `listIron` so they stay visible on the track, and the coral now tick stays. It remains hidden from VoiceOver (Q8), revised by the UI review fixes, 2026-12-17.
<!-- /ANCHOR:design-options -->

---

<!-- ANCHOR:scope -->
## 5. SCOPE

### In Scope
- A pure grouping rule that splits Today cards into active and finished groups and names the disclosure count, the capped expanded rows and the Command-T target.
- The Finished (N) disclosure, its local expansion state and compact single-line finished rows in the Today band, visually designed by Opus medium within the existing design system.
- Ordering, selection, keyboard and VoiceOver integration, including the collapsed and expanded selection stops and focus restore.
- Command-T fallback adaptation on top of the 059 next-meeting patch.
- Tests in the existing gated suites, fixture-only screenshot renders with a synthetic `CFFIXED_USER_HOME`, the catalog and keyboard docs, the playbook scenario, the screenshot library index and contact sheet, and one app changelog line.
- A closing `/local-skilled-alignment` report-only run after landing (CHK-092 style in `tasks.md`).

### Out of Scope
- The Meetings list rows, day groups, detail pane and the action bar.
- The Today card's action rows, hover and pressed states, Stop warning, hit routing, or accessibility actions owned by 068 (except keeping them intact).
- The capture mode switch owned by 062; the Meeting Now overlay owned by 064; the meeting notification panel.
- The calendar monitor, the meeting store, the controller, transcription or summary behavior.
- A new stored field, setting, preference or keyboard shortcut.
- Any edit to `transcriber-app/design-system/`, including `styles/raycast/DESIGN.md` and `styles/mapping.md`.
- The 059 next-meeting patch itself; 082 builds on it after it lands or rebases with it.
- Any real meeting, person, email, calendar or local screenshot.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `transcriber-app/native/sources/native-app/meetings-today-overview.swift` | Modify | Add the Finished disclosure and compact finished row views; band takes finished expansion state and renders active cards first, then disclosure and expanded rows, then day line; active `TodayCardView` and its action rows stay unchanged |
| `transcriber-app/native/sources/native-app/today-finished-group.swift` | Create | Pure grouping rule: finished status classification, active and finished arrays, disclosure label, capped expanded rows, overflow count, Command-T target with expand flag |
| `transcriber-app/native/sources/native-app/meetings-list-layout.swift` | Modify | Selection order gains the disclosure stop and expanded finished row stops; pending 059 `nextMeetingItem` fallback adapted for the collapsed group |
| `transcriber-app/native/sources/native-app/meetings-view.swift` | Modify | Local expanded state keyed to the day, passed to the band and order; selection reconciliation and Command-T expansion flow; no controller change |
| `transcriber-app/native/tests/transcriber-tests/meetings-list-layout-tests.swift` | Modify | Grouping, edge cases, selection order and Command-T tests in `TodayOverviewTests` and `TranscriberListSelectionTests` |
| `transcriber-app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift` | Modify | Fixture-only pages for collapsed, expanded, zero upcoming, many finished and narrow states; existing Today pages re-rendered where their fixtures contain finished meetings |
| `transcriber-app/feature-catalog/meetings-library/today-overview.md` | Modify | Describe finished collapse, expansion state, zero-upcoming and many-finished behavior, day line and source table |
| `transcriber-app/feature-catalog/meetings-library/meetings-list-keyboard.md` | Modify | Selection stops with the disclosure and expanded rows; Command-T fallback after 059 |
| `transcriber-app/feature-catalog/feature-catalog.md` | Modify | Only if the Today overview row's one-line description needs the finished group |
| `transcriber-app/manual-testing-playbook/meetings-library/today-overview.md` | Modify | Extend MUE-268 with finished collapse, expand, zero-upcoming, many-finished and Command-T checks |
| `transcriber-app/assets/screenshots/screens/dark/02e-meetings-today-finished.png` | Create | Fixture render: collapsed Finished (N) with a live card and an upcoming card, rendered by the suite |
| `transcriber-app/assets/screenshots/screens/dark/02f-meetings-today-finished-expanded.png` | Create | Fixture render: Finished (N) expanded to compact single-line rows |
| `transcriber-app/assets/screenshots/screens/dark/02g-meetings-today-finished-only.png` | Create | Fixture render: zero upcoming meetings, only finished meetings, collapsed |
| `transcriber-app/assets/screenshots/screens/dark/02h-meetings-today-finished-many.png` | Create | Fixture render: more than five finished meetings, capped rows with overflow line |
| `transcriber-app/assets/screenshots/screens/dark/02i-meetings-today-finished-narrow.png` | Create | Fixture render: narrow window, collapsed disclosure and truncated single-line row rules |
| `transcriber-app/assets/screenshots/screens/index.md` | Modify | New Today rows, counts and states written from the render manifest by `build_index.py` |
| `transcriber-app/assets/screenshots/screens/contact-sheet.html` | Modify | Regenerated from the same manifest by `build_index.py` so the new pages appear beside their neighbours |
| `app/changelog/v0.1.1.0.md` | Create | One pending changelog line for the finished-meeting collapse, unless the next pending version file moved |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 6. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | A finished meeting, meaning `.recorded` with status `.completed` or `.noteOnly` (Q1), never renders as a full-size Today card; finished meetings render behind one Finished (N) disclosure that is collapsed by default. Live, upcoming, processing and failed cards keep the current full `TodayCardView`, including the 068 action rows and the 062 capture mode control unchanged. |
| REQ-002 | Live and upcoming meetings get visual priority: active full cards render first in time order, the upcoming card keeps its brighter edge and full size, the finished disclosure sits below the active grid as one quiet line with no card surface, and finished meetings when expanded are compact single-line rows with no card chrome. |
| REQ-003 | The disclosure toggles open and closed by click, by Return or Space while selected, and by its VoiceOver default action; its label names the finished count and its state, and it has a visible focus and hover treatment from shared styles. Expanded finished rows are separate selection stops that select on click and open on double click or Return ("Open meeting"), with no action row and no capture control. |
| REQ-004 | Keyboard, selection and Command-T stay complete: Today order is active cards, disclosure, expanded finished rows only while open, then the list rows; a finished card that collapses while selected or focused reconciles selection through the existing rule and returns focus to the disclosure. After 059 next-meeting lands, Command-T chooses live, else the next card that has not ended, else expands the finished group and selects its latest finished row (Q7). |
| REQ-005 | Zero upcoming meetings: with only finished meetings today, the band still shows the header, the count line, the "Next: ..." line when a later event exists, the collapsed Finished (N) disclosure and the day line; it never falls back to "Nothing today yet" while any card exists. The empty day line stays for a day with no cards at all (Q4). |
| REQ-006 | Many finished meetings: the collapsed count covers every finished meeting, expanded shows at most five most recent finished rows in time order (Q5) plus one quiet overflow line naming the rest, such as "2 earlier in the meetings list below" (revised by the UI review fixes, 2026-12-17), and the meetings list below still holds every meeting and the band does not grow without bound. |
| REQ-007 | A meeting that just ended follows the status path: while `.recording` it is a live card, while `.processing` it is a full recorded card, and when it becomes `.completed` or `.noteOnly` it joins the finished group without a timer or special just-ended grace state; selection and the Command-T target stay valid through the transition (Q6). |
| REQ-008 | Interaction with 068 click actions: live and upcoming action-row buttons, Stop warning, hover and pressed feedback, body selection and hit routing are unchanged; the disclosure toggles only; finished rows select and open only and never show Stop, join or capture controls; 068's resolver and hit-routing tests stay green. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-009 | VoiceOver reads the band in order: active cards as today, the disclosure as one button that names "Finished, N meetings" with collapsed or expanded state, and only when expanded each finished row as title, time, duration and state; hidden rows are not read; focus returns to the disclosure when a focused finished row collapses. |
| REQ-010 | Pure tests in the already filtered `TodayOverviewTests` and `TranscriberListSelectionTests` cover finished classification for every status, active-first order, no disclosure when nothing is finished, zero upcoming, the five-row cap with overflow, the just-ended transition, collapsed and expanded selection order, focus and selection reconciliation, Command-T with the 059 rule, and unchanged 068 action routing. |
| REQ-011 | Fixture-only renders through `ScreenshotReferenceRenderTests` with a synthetic `CFFIXED_USER_HOME` draw the new pages (collapsed with upcoming and live, expanded, zero upcoming, many finished, narrow) from invented meetings only, and the existing Today pages whose fixtures contain finished meetings are regenerated with the new behavior explained. No real title, person or email appears. |
| REQ-012 | The Today overview catalog, meetings list keyboard catalog, playbook scenario MUE-268, screenshot library `index.md` and `contact-sheet.html` and one pending app changelog line follow the change; the catalog anchor, playbook and convention checkers hold their baseline. |
| REQ-013 | The gate passes twice from the final tree, `scripts/fork.sh build` prints its `ok` line, and the packet's own strict validation prints `RESULT: PASSED`; after landing, `/local-skilled-alignment` report-only runs on the landed commits (CHK-092 style) and every P0 and P1 finding is fixed or recorded with the report path in `implementation-summary.md`. |

### P2 - Optional (defer with a documented reason)

| ID | Requirement |
|----|-------------|
| REQ-014 | If the operator asks later, remember the expanded preference across launches in a stored preference and a setting definition; not built by this packet because the default collapsed state is the point of the change and no new setting is needed now (Q2). |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 7. SUCCESS CRITERIA

- **SC-001**: A fixture render with finished, live and upcoming meetings shows the live and upcoming full cards at the top, one quiet Finished (N) line below them, and no full-size finished card.
- **SC-002**: An expanded render shows compact single-line rows in the meetings list layout with the shared list icon, title, trailing time and duration, a visible selection plate on one row, and no status badge, card chrome or action row on any finished row (revised by the UI review fixes, 2026-12-17).
- **SC-003**: The grouping tests return finished only for completed and note-only statuses, active before finished, zero disclosure when nothing is finished, at most five expanded rows plus the overflow line, and the expected Command-T target for live, upcoming and only-finished days.
- **SC-004**: A zero-upcoming render with finished meetings keeps the header, next line when present, Finished (N) disclosure and day line, and never shows "Nothing today yet".
- **SC-005**: The gate passes twice, `scripts/fork.sh build` prints `ok`, the three checkers equal the baseline, the new screenshot pages and index rows exist, and the closing alignment report is recorded.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:context -->
## 8. CONTEXT

No screenshot file was supplied to this planning session. The operator's screenshot of 2026-12-15 is described only: five equal-size Today cards labelled "Notes ready" and no upcoming card visually separated from them. The description is quoted in section 2 and no pixel or local path is stored in this packet.

The existing fixture-only screenshots that show the before state live in `transcriber-app/assets/screenshots/screens/dark/`: `02-meetings-today.png` (two recorded meetings, one live, three coming up), `02b-meetings-today-quiet-day.png`, `02c-meetings-today-folder.png` and `02d-meetings-today-capture-mode.png` (`index.md:53-56`). They are drawn from invented fixtures by `ScreenshotReferenceRenderTests` (`index.md:25-34`, `screenshot-reference-render-tests.swift:805-826`, `:1060-1077`). This packet changes no image; the build regenerates the affected pages and adds the new ones.
<!-- /ANCHOR:context -->

---

<!-- ANCHOR:risks -->
## 9. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Hidden finished titles are missed | The person cannot see which meetings finished without clicking | Disclosure names the count, is a real button with hover and focus, keyboard Return or Space opens it, VoiceOver reads it, and the meetings list below still lists every meeting |
| Risk | 059 next-meeting lands after 082 or conflicts in the header and layout file | Command-T keeps jumping to the first card or the patch does not apply | Treat 059 as a prerequisite: land or rebase it first, keep its "next meeting" hint and live/upcoming targets, and adapt only its last-card fallback |
| Risk | 068 action rows and 082 collide in `TodayCardView` or hit routing | Stop or join rows break or finished rows gain actions | Keep active `TodayCardView` and its props intact, build a separate compact finished row with no action row, sequence 068 first or clean rebase, and keep 068 tests green |
| Risk | A selected or focused finished card disappears when it collapses | Keyboard focus is lost or selection points at a missing item | Reconcile through `MeetingsListLogic.effectiveSelection` (`meetings-list-layout.swift:40-43`), return focus to the disclosure, and test the transition |
| Risk | Expanded many-finished list pushes the meetings list off screen | The pinned Today band crowds the page | Cap expanded rows at five most recent with a quiet overflow line; the complete list stays below; Q5 confirms the cap |
| Risk | The just-ended meeting snaps away while the person watches it | Surprise when a recording stops and processing finishes | Processing remains a full card; only completed or note-only folds in; no timer; selection reconciled; Q6 confirms |
| Risk | Existing screenshots drift because fixture days include recorded meetings | Render checkers or reviewers see unexpected diffs | Regenerate through the documented synthetic home command, review each changed page, name every intentional delta, and update the index and contact sheet from the manifest |
| Risk | Pixel work strays into new tokens or hue | `TranscriberModeStyleTests` or `mapping.md` parity fails | Use only `TranscriberTheme`, `rem`, `TranscriberBadge`, `TranscriberSelectionPlate`, `TranscriberButtonStyle` and `TranscriberMotion`; leave design-system files untouched |
| Risk | Overflow cap rarely hit in normal fixtures hides a bug | A day with many meetings breaks layout | Add a dedicated many-finished fixture page and grouping test; test a day with zero finished too |
| Dependency | 059 next-meeting patch | Command-T semantics and header hint | Land after a rebase onto current main; adapt fallback; keep its tests passing |
| Dependency | 068 today-card-click-actions | Full-card action rows and hit routing | Keep untouched; finished rows have no action row; coordinate file order |
| Dependency | `ScreenshotReferenceRenderTests` and synthetic `CFFIXED_USER_HOME` | Fixture-only proof and screenshot library | Use the documented command in `index.md:27-34`; never point the suite at the real home or library |
| Dependency | `scripts/fork.sh` `TEST_FILTERS` (`:309`, `:312`, `:308`) | Test suites run in the gate | Reuse existing suites; add a suite only if none covers the file |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

| ID | Question | Why it matters | Proposed default |
|----|----------|----------------|------------------|
| Q1 | Which recorded statuses count as finished and collapse? | `.processing` is still working and `.failed` may need attention, while `.completed` ("Notes ready") and `.noteOnly` ("Note") are settled | Collapse `.completed` and `.noteOnly` only; keep `.processing`, `.failed`, `.live` and `.upcoming` as full cards |
| Q2 | Is the group collapsed by default, and does expansion persist? | A persistent expanded state defeats the emphasis on every later launch; a disclosure that forgets can feel jumpy | Collapsed by default; expansion is local to the view and day, not persisted across launches or day changes; no new setting or stored field |
| Q3 | Where does the group sit and what do expanded rows look like? | It decides the visual hierarchy and how much the band changes | Active full cards first in time order, one Finished (N) disclosure row below them, expanded as compact full-width single-line rows in the shared meetings list row layout with the list icon, title, trailing time and short duration and no status badge (revised by the UI review fixes, 2026-12-17), active grid size unchanged |
| Q4 | What shows on a day with zero upcoming meetings? | Collapsing everything must not make the band look empty or hide the next event | Keep header, count line, "Next: ..." line when a later event exists, collapsed Finished (N) disclosure and day line; never show "Nothing today yet" when cards exist; finished stay collapsed |
| Q5 | How many finished meetings may expand inline? | Many finished meetings could push the list off screen | Cap expanded rows at the five most recent finished meetings in time order, then one quiet line naming the rest, such as "2 earlier in the meetings list below" (revised by the UI review fixes, 2026-12-17), collapsed count always covers all |
| Q6 | What happens when a meeting just ended? | The card transitions from live to processing to finished, and the person may be watching it | No grace timer: processing stays a full card, then the meeting joins the finished group when it becomes completed or note only; selection reconciles and focus returns to the disclosure if a finished row disappears |
| Q7 | How does Command-T behave after 059 next-meeting with finished meetings collapsed? | 059 chooses live, else next not-ended card, else the last card; collapsed finished cards are not all in the selection order | Keep 059's live and next-not-ended targets and its "next meeting" hint; when neither exists and finished meetings do, expand the finished group and select the latest finished row |
| Q8 | Should active cards resize or the day line change, and does the header count line change wording? | The request says the upcoming meeting should stand out; too much change risks layout churn and test/doc churn | Keep active card size, grid rules and header count wording as today; keep all day-line spans but draw finished spans quieter than active spans; only finished meetings collapse; disclosure label "Finished (N)" |

### Recorded answers (2026-12-17)

Each question takes its proposed default under the overnight directive, 2026-12-17. The implementation lands in 41b688d2. The UI review fixes landed in 25cb3fdf.

| ID | Answer | Decision |
|----|--------|----------|
| Q1 | Finished means `.recorded` with status `.completed` ("Notes ready") or `.noteOnly` ("Note") only. `.live`, `.upcoming`, `.recorded(.processing)` and `.recorded(.failed)` keep full `TodayCardView` cards. | default taken under the overnight directive, 2026-12-17 |
| Q2 | Collapsed by default. Expansion is local `MeetingsView` state keyed to the local day (`@State private var finishedExpandedDay: Date?`), not persisted across launches or day changes, with no new setting or stored field. | default taken under the overnight directive, 2026-12-17 |
| Q3 | Active full cards first in time order, one quiet full-width Finished (N) disclosure below them, expanded as compact full-width single-line rows in the shared meetings list row layout with the list's waveform, audio import or note icon, the title, then trailing time and short duration, no status badge, the note icon marking note-only meetings and the Finished label, row titles and overflow line starting at one left edge, active grid size unchanged (revised by the UI review fixes, 2026-12-17). | default taken under the overnight directive, 2026-12-17 |
| Q4 | Zero-upcoming day keeps the header, count line, "Next: ..." line when a later event exists, collapsed Finished (N) disclosure and day line. Never "Nothing today yet" when cards exist. Finished stay collapsed. | default taken under the overnight directive, 2026-12-17 |
| Q5 | Cap expanded rows at the five most recent finished meetings in time order, then one quiet line "N earlier in the meetings list below". The collapsed count covers all finished meetings. The copy is revised by the UI review fixes, 2026-12-17. Default taken under the review-fix pass, 2026-12-17: the overflow line names the earlier meetings. | default taken under the overnight directive, 2026-12-17 |
| Q6 | No grace timer. Processing stays a full card, then the meeting joins the finished group when completed or note only. Selection reconciles and focus returns to the disclosure when a finished row disappears. | default taken under the overnight directive, 2026-12-17 |
| Q7 | Keep 059's live and next-not-ended targets and the "next meeting" hint. When neither exists and finished meetings do, expand the finished group and select the latest finished row. With nothing finished, keep the last-card fallback. | default taken under the overnight directive, 2026-12-17 |
| Q8 | Keep active card size, grid rules and header count wording as today. Keep all day-line spans and draw finished spans in `listIron` so they stay visible on the track, while active spans keep their colors and live and upcoming stay brighter. Only finished meetings collapse. Disclosure label "Finished (N)". The answer is revised by the UI review fixes, 2026-12-17. Default taken under the review-fix pass, 2026-12-17: finished spans use Iron as the review suggested. Open for the operator: processing and failed spans already use `onAccent`, which is the same Iron, so finished spans are now as bright as those two and quieter only than upcoming and live. The operator decides whether finished must stay strictly below processing, reversible in one line. | default taken under the overnight directive, 2026-12-17 |

Open for the operator: whether the expanded finished group earns its place next to the list's Today section is an operator call from a look at `02f`, and nothing in code decides it.
<!-- /ANCHOR:questions -->
