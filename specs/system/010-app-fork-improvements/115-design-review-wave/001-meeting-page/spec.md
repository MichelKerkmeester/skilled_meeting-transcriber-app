---
title: "Feature Specification: Phase 001: meeting page"
description: "Build the approved meeting page from the five meeting boards: the path bar and meeting header, the integrated player and tabs, the reading notes surface with decision time links and aligned action items, the right context rail, the speaker gutter transcript and shared search highlight, the live recording bar and split panes, honest processing progress and the narrow rail layout."
trigger_phrases:
  - "meeting page redesign"
  - "approved meeting page boards"
  - "meeting transcript speaker gutter"
  - "meeting context rail"
  - "meeting processing progress banner"
  - "meeting page narrow layout"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 001: meeting page

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, the operator marked all five meeting boards Build on 2026-12-19 |
| **Status** | Done: closed on 2026-12-19 in the build lane at commit ce7a84bb, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-19 |
| **Branch** | `design-001` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | `system/010-app-fork-improvements/115-design-review-wave` |
| **Phase** | 001 of 011, builds in parallel from the 011 foundation commit |
| **Predecessor** | 011-component-library-and-search-highlight (tested foundation commit) |
| **Successor** | 002-insights-bklit-charts (parallel consumer of the 011 foundation commit) |
| **Handoff Criteria** | 011 has landed the shared search highlight component and token, the `TranscriberMatchCount` style, the chart tokens and `app/design-system/DESIGN.md`, and this child closes on the five approved boards re-rendered at 1440x900 and 740x900 with a recorded side-by-side check and the five board ledger rows recorded in `../board-ledger.json`, two green gates, every automated done-check leg passing and strict validation passing |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

The meeting page today is a plain document: a slim breadcrumb header with one truncating metadata line, a Notes and Transcript switch, a player bar, and an old date meetings column that repeats the merged browser and cuts off titles. The transcript alternates chat bubbles, so readers cross the page to find the next timestamp. The recording split view hides live speech behind a static pane, processing shows an ambiguous `Processing` badge with no honest per-engine progress, and the page has no speaker talk time, chapter or related meeting rail. Five approved meeting boards replace these with one page for reading, listening, recording and processing, and the operator marked every board Build on 2026-12-19 with the instruction to make search highlight styling consistent across the app.

### Purpose

Build the five approved boards as the one meeting page across Notes, Transcript, Recording, Processing and Narrow, consume the one design-system search highlight and shared components that 011 lands first, delete this page's private search tinting and old meetings column, and prove the result through tests, approved-size re-renders, a side-by-side board check, two gate runs and the done-check.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At the design-001 parent head bb70798c
$ rg -n 'struct TranscriptChatBubble|private struct TranscriptTimeLink|SearchExcerptHighlight\.attributed|TranscriberBadge\(text: "Processing"|private func recordingStatus|private struct RelatedMeetingsSection' app/native/sources/native-app/meeting-detail-view.swift
1276:    private func recordingStatus(for meeting: MeetingRecord) -> some View {
2379:            TranscriberBadge(text: "Processing", tone: .warning)
3349:private struct RelatedMeetingsSection: View {
3729:struct TranscriptChatBubble: View {
3822:        return SearchExcerptHighlight.attributed(message.text, terms: [query])
3851:private struct TranscriptTimeLink: View {

$ rg -n 'MeetingsColumn\(groups:' app/native/sources/native-app/meetings-view.swift
461:                            MeetingsColumn(groups: groups, currentID: meeting.id, placeholder: searchPlaceholder,
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Build the five approved boards at their exact authored sizes: Notes, Transcript, Recording and Processing at 1440 by 900, and Narrow at 740 by 900. The copied `mockups/project/*.dc.html` files are the exact source for sizes, copy and structure, and `mockups/DESIGN-NOTES.md` is the approved design rationale. The rendered boards for the side-by-side check are `/Users/michelkerkmeester/transcriber-recovery/proposals/astra-2026-12-19/meeting/png/{Notes,Transcript,Recording,Processing,Narrow}.png`.
- Finished meeting Notes and Transcript: `TranscriberPathBar` top row, 104 point meeting header with title, metadata line, folder chip, avatar stack and person card, inset player card above `TranscriberUnderlineTabs`, reading notes surface with decisions and action items, right context rail with People, Chapters and In folder meetings, and the bottom action bar.
- Speaker gutter transcript: fixed left time gutter, fixed speaker column, message text, active playing turn treatment, search field and find bar, speaker filter, match counter and following playback state.
- New shared `TranscriberTimeLink` component used by decisions, chapters, notes time tokens and transcript times.
- Live recording: `TranscriberSegmentedControl` layout chooser in the path bar, `TranscriberRecordingBar`, side-by-side My notes and Live transcript panes with `TranscriberPaneHeader`, live streaming turns without moving the notes caret, recording dot in the sidebar, and the Live notes action bar.
- Processing: `TranscriberNotice` progress banner with recording saved, transcription and summary rows, honest determinate or indeterminate transcription progress from the local engine, editable My notes and the My notes action bar.
- Narrow layout below 760 points: 68 point sidebar rail, 24 point header padding, 624 point player card, one pane, hidden context rail, preserved people, playback and decision access, no clipped controls.
- Remove the old date meetings column from the meeting document route, including `meetings-column.swift`, its resize and toggle actions, keys and retired tests and renders.
- Delete this page's private transcript bubble, time link and related meetings views and its private search highlight call, adopting 011's shared highlight, count style and shared components.
- Design-system additions and updates owned by this child: Time link, Decision row, Action item row, Transcript turn, Recording bar, Context rail and the Notice progress banner, with tokens, manifest, README entries, HTML specimens, A1 component folders holding README pages, relative Swift and gallery symlinks and dedicated gallery renders, `app/design-system/DESIGN.md` sections, tests, docs, screenshots and packet records.

### Out of Scope

- Any edit to another child folder 002 to 011, the parent phase map in `../spec.md`, or the parent `description.json` and `graph-metadata.json`. This run writes only `001-meeting-page/`.
- Insights charts and bklit motion values, which 002 owns, and onboarding, which 003 owns. The meeting page adds no chart. The talk-time and completion meters are static meters.
- Library pages, sheets and global search, floating surfaces, sidebar empty states, meetings area, chat window, settings and component library findings, each owned by its own child.
- Removing `SearchExcerptHighlight` from `global-search-panel.swift`. 005 owns its call sites and 011 owns the shared replacement.
- New database schema, stored fields or network behaviour. Chapters, talk time, action-item owner and due metadata and folder-related meetings are derived read-only from existing meeting, notes and folder data.
- Native dropdowns, menus or context menus. Any light mode. Any cloud, account, sharing or sync flow. Any push or install.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/native/sources/native-app/design-system/atoms/time-link.swift` | Create | `TranscriberTimeLink` atom for decision, chapter, note and transcript source times |
| `app/native/sources/native-app/design-system/molecules/decision-row.swift` | Create | `TranscriberDecisionRow` numbered decision row with source time link |
| `app/native/sources/native-app/design-system/molecules/action-item-row.swift` | Create | `TranscriberActionItemRow` checkbox row with fixed owner and due columns |
| `app/native/sources/native-app/design-system/molecules/transcript-turn.swift` | Create | `TranscriberTranscriptTurn` speaker gutter turn shared by saved and live transcripts |
| `app/native/sources/native-app/design-system/molecules/recording-bar.swift` | Create | `TranscriberRecordingBar` recording state, timer, capture mode, Pause and Stop |
| `app/native/sources/native-app/design-system/organisms/context-rail.swift` | Create | `TranscriberContextRail` tier 2 Root and `ContextRailModel` for People, Chapters and In folder |
| `app/native/sources/native-app/design-system/molecules/notice.swift` | Modify | Add the progress banner presentation with title, detail, action and status rows |
| `app/native/sources/native-app/design-system/tokens/meeting-page-metrics.swift` | Create | `MeetingPageMetrics` shared sizes for the meeting page and its components |
| `app/native/sources/native-app/design-system/tokens/theme.swift`, `palette.swift` | Modify | New semantic roles needed by the approved boards, and token export |
| `app/native/sources/native-app/meeting-detail-view.swift` | Modify | New page frame, header, player card, tabs, context rail, transcript gutter, recording and processing surfaces |
| `app/native/sources/native-app/meeting-notes-view.swift` | Modify | 720 point reading surface, decision rows, action item rows, TranscriberTimeLink and shared search highlight |
| `app/native/sources/native-app/live-transcript-view.swift` | Modify | Live transcript turns through `TranscriberTranscriptTurn` with live and partial states |
| `app/native/sources/native-app/meetings-view.swift` | Modify | Remove the document-route meetings column, resize handle, reveal button and column actions |
| `app/native/sources/native-app/meetings-column.swift` | Delete | Old date meetings column replaced by the path bar and the In folder rail section |
| `app/native/sources/native-app/meeting-detail-chrome.swift`, `dashboard-root-view.swift` | Modify | Header and action wiring, column shortcut retirement, page composition |
| `app/native/tests/transcriber-tests/meeting-page-tests.swift` | Create | `MeetingPageTests` suite for the approved page logic and states |
| `app/native/tests/transcriber-tests/transcript-find-tests.swift`, `transcript-play-from-line-tests.swift`, `transcript-turns-tests.swift`, `meeting-detail-chrome-tests.swift`, `meeting-capture-mode-control-tests.swift`, `meeting-notes-checkbox-tests.swift`, `screenshot-reference-render-tests.swift` | Modify | Updated expectations, retired column tests, approved-size shots and shared highlight coverage |
| `app/native/tests/transcriber-tests/design-system-baseline.tsv`, `design-system-components-tests.swift`, `design-system-manifest-tests.swift` | Modify | Ratchet baseline after raw literals move into design-system metrics, new component and manifest tests |
| `scripts/fork.sh` | Modify | Add `MeetingPageTests` and any new design-system suite to `TEST_FILTERS` |
| `app/design-system/components.json`, `README.md`, `design-system.html`, `DESIGN.md`, `components/<name>/README.md` with relative Swift and gallery symlinks, `tokens/tokens.json`, `styles/mapping.md`, `app/assets/screenshots/components/dark/*`, `app/assets/screenshots/components/index.md`, `app/assets/screenshots/components/contact-sheet.html` | Modify/Create | Manifest entries with `page` at `components/<name>/README.md`, five-heading README entries, HTML specimens, one A1 component folder per new component with relative symlinks and a dedicated gallery render, meeting page sections of DESIGN.md, exported tokens and role map |
| `app/feature-catalog/meetings-library/*.md`, `app/manual-testing-playbook/meetings-library/*.md`, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md`, `app/native/sources/native-app/README.md` | Modify | Product docs, playbook scenarios, changelog, architecture and source README |
| `app/assets/screenshots/screens/dark/*`, `app/assets/screenshots/screens/index.md`, `app/assets/screenshots/screens/contact-sheet.html` | Modify | Re-rendered screens at approved sizes and the updated index and contact sheet, with the retired column renders deleted |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

The approved boards and `mockups/DESIGN-NOTES.md` are the source of every mockup requirement. The copied HTML in `mockups/project/` is the exact source for sizes, copy and structure. Cross-cutting requirements copy the rules from the phase parent that touch this child. Source counts are in section 4.5.

### 4.1 Mockup requirements

| ID | Requirement | Source | Priority |
|----|-------------|--------|----------|
| R-001 | The finished meeting page sits beside the 196 point sidebar with a `TranscriberPathBar` top row carrying back, forward and the full trail (Meetings, then the folder, then the meeting title), a 104 point meeting header, the document body and a 37 point `TranscriberActionBar` foot. Back returns to the same folder and selection in the merged browser. The old date meetings column, its resize handle, its reveal button and its column actions are removed from the meeting document route. | Board 1 Notes | P0 |
| R-002 | The meeting header gives the title its own line at 24 point medium with minus 0.6 tracking, and one 12 point metadata line holding the date and time (`9 Oct 2025 at 10:23`), the duration (`32 min`) when the meeting is not recording, and the folder chip (`Product launch`) with its folder glyph. The folder chip opens the move menu through `TranscriberActionPanel`. Header horizontal padding is 32 points wide and 24 points narrow. The title keeps its inline edit and rename behaviour. | Board 1 Notes | P0 |
| R-003 | The trailing header control is `TranscriberAvatarStack` with up to three 24 point initial avatars and a 24 point overflow circle (`+1`) beside a `4 people` control. Clicking or hovering the stack opens the existing `TranscriberPersonCard` over the People rail: 306 point card, 12 point corner, 36 point avatar, name at 15 point semibold, `28 meetings together` at 12 point, last meeting line, `Shared folders` list with `+2 more`, and the three actions `Open in People` with return key hint, `Meetings with Jordan Vale` and `Rename speaker…`. The card never reflows or narrows the document. All menus open through `TranscriberActionPanel`. | Board 1 Notes | P0 |
| R-004 | The inset player card sits above the tabs in the 760 point content column (624 points narrow): 58 point height, `TranscriberCard` surface, 8 point corner, 1 point border, 12 point inner padding, 20 point top and 16 point bottom margin. It holds `TranscriberPlayerControls` (back 15 seconds, 30 point play or pause circle, forward 15 seconds), the waveform scrubber, time `08:27 / 32:00`, a `1×` playback speed control through `TranscriberActionPanel`, and the `space` key cap. The player and waveform keep their position across Notes and Transcript tabs. | Board 1 Notes | P0 |
| R-005 | `TranscriberUnderlineTabs` carries `Notes` with the `⌥⌘1` key cap and `Transcript` with the `⌥⌘2` key cap on a 36 point row with 20 point gap, active tab in primary ink with its underline indicator and inactive tab in secondary ink. The trailing action reads `Edit notes` on Notes and the transcript edit label on Transcript. The keys switch tabs and preserve the player state. | Board 1 Notes | P0 |
| R-006 | The notes reading surface draws the stored markdown as the approved reading document: section headings at 15 point semibold, body at 16 point regular with 25 point line height, prose capped at `MeetingPageMetrics.readingMaxWidth` 720 points, readable in primary and secondary ink, with the Summary, Decisions and Action items sections present. The AI notes and My notes switch, edit mode and markdown blocks keep working. | Board 1 Notes | P0 |
| R-007 | Each decision under Decisions is a `TranscriberDecisionRow`: a 42 point minimum row with a 12 point medium tertiary index (`01`, `02`, `03`), 14 point regular text, and a trailing `TranscriberTimeLink` source-time pill with play glyph at 12 point medium secondary ink, 3 by 6 point padding and 6 point corner. Hairlines separate rows. Activating a decision time seeks to its source turn. | Board 1 Notes | P0 |
| R-008 | Each action item under Action items is a `TranscriberActionItemRow`: 42 point row with a checkbox, 14 point regular text, a fixed 110 point owner chip holding an 18 point avatar and 11 point semibold name (`Avery Quinn`, `Jordan Vale`, `Sam Ortega`, `Riley Park`), and a fixed 68 point due column (`Today`, `Fri 10 Oct`, `Fri 24 Oct`, `Done` in success green). The section header shows `1 of 4 complete` at 12 point medium and a 52 by 4 point completion meter with success fill. A completed row shows checked green, secondary text and strikethrough. Toggling a checkbox persists through the existing notes checkbox path. | Board 1 Notes | P0 |
| R-009 | The right context rail is 344 points wide with 16 by 12 point padding and `MeetingPageMetrics.contextRailWidth`, visible on a finished meeting in Notes and Transcript at 760 points and wider. It holds People, Chapters and In folder sections separated by 16 point vertical margins. It is hidden below 760 points and is not shown on Recording or Processing. | Board 1 Notes | P0 |
| R-010 | The People section shows the `People` heading at 15 point semibold with a `Talk time` trailing label at 12 point medium, and one 44 point row per speaker with 24 point avatar, name, a 68 by 4 point talk-time meter and the time right aligned at 12 point medium (`10:42`, `08:20`, `06:18`, `04:16`). Rows sort by talk time descending and the meter fill scales to the longest talk time. Talk time is derived read-only from existing speaker durations, and the meter hides when no durations exist. | Board 1 Notes | P0 |
| R-011 | The Chapters section shows the `Chapters` heading at 15 point semibold with a trailing count at 12 point medium and one 36 point row per chapter with padding 0 by 10, 6 point corner, a leading glyph, the chapter name and the time right aligned at 12 point medium. The active chapter uses the raised surface fill and primary ink. Chapters derive read-only from timed notes headings and source-time markers, sorted by time, and hide when none exist. Activating a chapter seeks to its source turn. | Board 1 Notes | P1 |
| R-012 | The related meetings section is titled `In Product launch` from the meeting folder, with a trailing chevron opening that folder in the merged browser, and lists up to two other meetings as the merged browser's 44 point `TranscriberListRow` with waveform glyph, title, folder-relative date and duration at 11 point tertiary ink (`Quillet partner check-in`, `Tue 7`, `24m`, and `Beta readiness review`, `Fri 3`, `41m`). Unfiled meetings fall back to meetings that share people. Selecting a row opens that meeting. | Board 1 Notes | P0 |
| R-013 | The bottom action bar uses `TranscriberActionBar` at 37 points high. Its title reads `Notes` or `Transcript` to mirror the open tab (and `Live notes` or `My notes` in the live and processing surfaces), and its right side keeps `Copy notes` or `Copy transcript` with the return key, `Ask` with `⌘J`, and `Actions` with `⌘K`, with the existing copy toast and panel actions. | Board 1 Notes | P0 |
| R-014 | The finished transcript replaces alternating chat bubbles with a speaker gutter. Every turn starts at the same left edge: a padded 12 point row, aligned top, with the `TranscriberTimeLink` time in the left gutter, a fixed 118 point speaker column holding a 24 point avatar and 12 point semibold name, and the message at 14 point regular with 22 point line height. Hairlines separate rows. The playing row uses its own raised surface fill with primary text and a highlighted time pill. Every turn repeats its own time and speaker so no reader crosses the page. | Board 2 Transcript | P0 |
| R-015 | The transcript find bar sits above the turns on a 62 point row: a `TranscriberSearchField` in search chrome at 260 by 28 points with the query, a trailing match counter using the 011 `TranscriberMatchCount` style and wording (`2 of 4`, `No matches`), 28 point previous and next match buttons, a 16 point gap, the speaker filter chip `All speakers` opening through `TranscriberActionPanel`, and the trailing `Following playback` indicator. `⌘F` opens and focuses the find bar, Escape clears the query, the arrows step and wrap, and the speaker filter narrows the turns and recounts. | Board 2 Transcript | P0 |
| R-016 | Transcript find matches and the notes search target render through 011's one shared search highlight component and theme token, with 011's case and diacritic rules and match count style. The old private transcript call `SearchExcerptHighlight.attributed(message.text, terms: [query])` and every private search tint in the meeting page are deleted. The playing row tint, citation highlight and selection plate stay separate states and never imitate a search match. A match stays readable on the active row. | Board 2 Transcript | P0 |
| R-017 | `TranscriberTimeLink` is the one shared source-time control, following the Untitled UI button reference named in the approved design notes. A transcript time seeks in place without leaving Transcript or moving the notes scroll. A decision or chapter time seeks to its source turn: it switches to Transcript when needed, scrolls that turn into view and seeks the player. With no saved playback the link still navigates to the source turn where one exists and a transcript time stays plain time. Labels read `Play from 08:24` or `Seek to 08:24` and it is keyboard operable with Return and Space. | Board 2 Transcript | P0 |
| R-018 | While a saved recording plays, the transcript follows the active turn. Manual scrolling suspends following and offers a resume control labelled `Resume following`. Activating it returns to the active turn and resumes following. With Reduce Motion on, following and seeking jump without scroll animation. | Board 2 Transcript | P0 |
| R-019 | The live recording path bar carries a `TranscriberSegmentedControl` with three icon segments for Notes only, Side by side and Transcript only (30 by 20 point segments, 6 point corner, selected fill, 8 point container corner, 1 point border, 1 point padding), each with an accessible label. On a wide window recording opens Side by side. Choosing Notes only or Transcript only shows that single pane. The control replaces the old split-view toggle. | Board 3 Recording | P0 |
| R-020 | The recording bar is a 68 point row with 24 point horizontal margins and 12 point gap: a 7 point recording coral dot, `Recording` at 14 point semibold in recording coral, the elapsed timer at 14 point semibold primary ink with tabular digits, a 16 point divider, a microphone glyph with the capture mode label (`Mic + system audio`) at 13 point medium secondary ink, then trailing `Pause` and `Stop` buttons at 28 point height. Pause uses the secondary bordered button at 0 by 12 padding and 8 point corner. Stop uses the recording coral fill with on-recording ink at 0 by 14 padding, 8 point corner and semibold. Paused state reads Paused and Pause becomes Resume. Capture mode switch, mark moment, screen record and discard stay available through `TranscriberActionPanel` and their existing keys. | Board 3 Recording | P0 |
| R-021 | The side-by-side recording body has two equal panes separated by a vertical hairline. Each pane has a 52 point `TranscriberPaneHeader`: `My notes` with its formatting toolbar glyphs (Aa, B, bullet and checklist) on the left, and `Live transcript` with a 7 point recording coral dot, `Live` at 12 point semibold recording coral, a 16 point divider and `Following live` at 12 point medium secondary ink on the right. Live turns use `TranscriberTranscriptTurn` with 24 point avatar, 13 point semibold name, 12 point time, 14 point by 21 point message text indented 32 points, the newest partial in primary ink ending with a recording coral `•••` indicator. The two panes scroll independently, and live words follow without moving the notes caret. | Board 3 Recording | P0 |
| R-022 | The My notes pane in recording is the editable manual notes editor with its formatting commands (heading, bold, bullet, checklist), saved status, checkboxes and `TranscriberTimeLink` source-time tokens. Headings use 15 point semibold and body 16 point regular with 25 point line height. Text entry, selection, IME composition and undo keep their existing behaviour while the live transcript streams. | Board 3 Recording | P0 |
| R-023 | While this meeting records, the sidebar Meetings row shows its recording dot, and the bottom action bar reads `Live notes` with `Copy notes`, `Ask` and `Actions` and their existing keys. | Board 3 Recording | P1 |
| R-024 | The processing surface replaces the old header badge and centered document with a `TranscriberNotice` progress banner at most 960 points wide and 16 point top margin: raised surface, 16 point corner, 1 point border, 16 by 24 point padding. The top row holds a progress indicator, `Processing on this Mac` at 15 point semibold, the detail `Keep editing your notes or return to Meetings. Processing continues in the background.` at 12 point medium secondary ink, and a trailing `Back to meetings` secondary button at 28 point height. A divider separates three 32 point status rows whose 140 point label column holds 13 point medium primary text: `Recording saved` with `32:00 of audio` right aligned at 12 point medium secondary ink, `Transcription` with a 4 point progress track and fill plus a right label at 12 point medium in transcribing amber, and `Summary` with `Waiting for transcript` right aligned at 12 point medium tertiary ink. | Board 4 Processing | P0 |
| R-025 | Processing progress is honest to the local engine. `Recording saved` shows the saved audio duration. `Transcription` shows a determinate 4 point bar with the transcribing amber fill and the label `04:12 of 32:00 transcribed` only when the local transcription engine reports processed audio seconds, with the fill fraction equal to processed over total. When the engine reports no processed audio, the row shows an indeterminate progress indicator and no fabricated fraction or count. `Summary` reads `Waiting for transcript` until a transcript exists, then reads the real queued or summarizing state, and a queued summary stays queued. The old ambiguous `Processing` badge is removed. | Board 4 Processing | P0 |
| R-026 | Below the processing banner the editable My notes pane is centered at 760 points wide with a 52 point `TranscriberPaneHeader` and the formatting toolbar. Handwritten notes stay editable and save while processing runs. The meeting header shows the title, date, `32 min` duration, folder chip and avatar stack, with no player card and no tabs. The action bar reads `My notes` with `Copy notes`, `Ask` and `Actions`. `Back to meetings` returns to the merged browser while processing continues in the background. | Board 4 Processing | P0 |
| R-027 | At 740 by 900 points the sidebar is the 68 point icon rail with 38 point targets, 10 by 14 point padding and the active Meetings fill. The page is 672 points wide with 24 point header padding, a 624 point player card, `TranscriberPathBar` and the meeting header kept, one document pane from the tabs, and the context rail hidden. People access stays through the avatar stack and its count control, playback through the player card, and decision links inline in the notes. The action bar keeps `Notes`, `Copy notes`, `Ask` and `Actions` and `Edit notes` stays in the tab row. Nothing clips or scrolls horizontally at 740 by 900. | Board 5 Narrow | P0 |
| R-028 | The same narrow rules cover every state of the page: the transcript gutter fits 624 points with readable message text, the find bar controls wrap onto a second row without clipping, the recording layout chooser becomes a single-pane fallback below 760 points with Pause and Stop always visible, and the processing banner and notes shrink to the content width without clipping down to the app's 520 point minimum. | Board 5 Narrow | P1 |

### 4.2 Cross-cutting requirements from parent 115

| ID | Requirement | Source |
|----|-------------|--------|
| X-001 | Search highlight consistency: this child adopts 011's one shared search highlight component and theme token on every search surface it owns (transcript find, live transcript if searchable, and the notes search target) and deletes its private tinting. It keeps citation highlight, playback row tint and selection plate as separate states that never imitate a search match, and uses the 011 match count style. | Parent CC-1 to CC-4, R-016 |
| X-002 | Build order: 011 lands first with the shared design-system search highlight, `TranscriberMatchCount`, chart roles, shared components and `app/design-system/DESIGN.md`. This child reads the landed names before building, consumes them and never duplicates them. A missing shared token or component is recorded for 011 or this child, never filled with a private raw value. | Parent 5.2 |
| X-003 | Menus: every dropdown, picker or menu on a changed surface goes through the app's `TranscriberActionPanel` through the shared triggers. Never a native `NSMenu`, `NSPopUpButton`, SwiftUI `Menu`, `.pickerStyle(.menu)`, `.contextMenu` or a menu `.popover`. | Parent CC-5 |
| X-004 | Tokens only: no raw colour, radius, spacing, type or motion literal in main-window sources. Every new value is a theme role or a component metric in a design-system tokens or metrics file, with its manifest, `styles/mapping.md` entry where a theme role changes and its `tokens.json` export. `DesignSystemConventionTests` and `design-system-baseline.tsv` hold or fall at baseline. | Parent CC-6 |
| X-005 | Design system first: every new or changed component follows the atom, molecule or organism tier with one shared component per pattern and no page-local copy. Each new component gets one component folder `app/design-system/components/<name>/` holding its `README.md` with the five headings, relative symlinks with Git mode 120000 to every implementing Swift file under `app/native/sources/native-app/design-system/<tier>/` and to its dedicated gallery PNG under `app/assets/screenshots/components/dark/`, and its own dedicated gallery render, following the 011 A1 layout. Update `app/design-system/components.json` with `page` at `components/<name>/README.md`, `gallery` extensionless and related source paths where needed, plus the `README.md` five-heading entries, `design-system.html` specimens, `app/design-system/tokens/`, `app/assets/screenshots/components/index.md`, `app/assets/screenshots/components/contact-sheet.html` and the sections of `app/design-system/DESIGN.md` this child touches. | Operator, 2026-12-19, operator amendment A1 |
| X-006 | Dark only and local only: the page uses the one Dark appearance and adds no cloud, account, sharing or sync flow. | Parent CC-7 |
| X-007 | Invented fixtures only: no real names, email addresses or private meeting content in tracked files. Use invented fixtures like the boards and renders. | Parent CC-8 |
| X-008 | Prose hygiene: no em dashes and no semicolons in prose, docs, notes and copy. | Parent CC-9 |
| X-009 | Comment hygiene: code comments explain the durable why only and never name a packet, task, requirement or acceptance id. | Parent CC-10 |
| X-010 | Accessibility: keep existing keyboard, focus, IME, undo and Reduce Motion behaviour. Any motion or scroll animation honours `accessibilityReduceMotion`, and every icon control carries an accessible label. | Parent CC-11 |
| X-011 | Docs and checkers: update the design-system manifest, README, HTML, DESIGN.md, feature catalog, manual testing playbook, changelog, architecture and source READMEs this change touches, and keep the catalog anchor, playbook scenario, convention and README image checkers at or under their baselines. | Parent CC-12 |
| X-012 | Code style and review: follow `sk-code` and the local Skilled Transcriber surface style with inline comments that explain the durable why. The tasks end with a Mistral review of component architecture, code style and comments, with a checklist row for each and every finding fixed before close. | Operator and parent brief |
| X-013 | Acceptance and proof: re-render the five approved boards at 1440 by 900 and 740 by 900, record a side-by-side check against each board PNG with render paths and result, print the fork ok line, pass two full gate runs with zero failures and equal counts at or above the baseline plus 011's landed tests (never below 3125), pass `check_set.py` with plain `python3`, pass every automated leg of `scripts/done-check.sh` with only operator manual and VoiceOver rows open, and print `RESULT: PASSED` from `validate.sh` with `--strict --no-recursive`. | Parent 5.4 |
| X-014 | Scope lock: write only this child folder and the 001-owned app paths. Do not edit the parent phase map or parent metadata, another child folder, an earlier closed packet, or push or install anything. | Parent 5.2 and brief |
| X-015 | No charts: this child adds no chart. The talk-time and action completion meters are static meters on theme roles. If any chart or animated data visual is added, it uses the 011 chart roles and 002's bklit motion tokens and honours `accessibilityReduceMotion`. | Parent bklit direction |
| X-016 | Common actions are always visible and clickable. Command-K stays as the power path, and no common action is reachable only through a shortcut menu. Return stays reserved for typing. | Parent CC-14, operator amendment A7 |
| X-017 | Board ledger: this child's rows in the machine-readable board ledger at `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` are complete and set equal to its five approved source boards in `proposals/astra-2026-12-19/meeting` (Notes, Transcript, Recording, Processing and Narrow). Each row records its unique source id and source hash, exact viewport, proposed region for comparisons, fixture and state, production route, owner, test, actual render and render hash, code SHA, side-by-side decision and fixes. The ledger requires set equality with the approved source folder and real interactive flows. A child closes only on two passing child gate runs plus its automated done-checks and complete ledger rows. A collage, screenshot viewer, repeated render or deferred board cannot close a child. Review is Dark at board size, narrow and wide, with empty, loading and error states, keyboard, accessibility and reduced motion. | Parent CC-13, parent 5.4 item 7 and 5.6 |

### 4.3 Search highlight call sites owned by this child

The parent ledger records the full scan at parent head `929d6237`. This child owns the `meeting-detail-view.swift` call sites and the notes target highlight. It deletes its private tinting and consumes 011. It does not touch `global-search-panel.swift`, dictionary, people or chat call sites owned by 004, 005 and 009.

| Call site | Today | Required change | Owner |
|-----------|-------|-----------------|-------|
| `meeting-detail-view.swift:251, 365, 897, 916, 925, 1044, 1048, 1052` | Transcript find bar stores `searchHighlight` and passes `highlightedRange` to `MeetingTranscriptView` | Use the 011 shared highlight for transcript find and notes search, keep citation range and playback row tint as separate states | 001 |
| `meeting-detail-view.swift:3469, 3488, 3496, 3532, 3555, 3558, 3716, 3717, 3737, 3743, 3822` | Bubble `attributedText` calls `SearchExcerptHighlight.attributed` for find words, and citation and playback states share the highlighted range | Replace the find-word tint at 3822 with the 011 shared component, delete the local helper dependency and the private bubble, keep citation and playback states distinct | 001 |
| `meeting-notes-view.swift` (search target from `applySearchTarget` and `MeetingSearchTarget.locate`) | Notes search highlights the whole block with `surfaceSelected`, sharing the citation highlight state | Render the shared highlight on the matching note text, keep the citation range on its own state, and keep playback rows separate | 001 |
| `global-search-panel.swift:10, 11, 14, 16, 20, 57, 59, 80, 546, 710` | Defines the local `SearchExcerptHighlight` enum and uses it for global search rows | 011 moves the one shared implementation and token into the design system, 005 deletes the local enum and call sites | 011 defines, 005 removes |
| `design-system/tokens/theme.swift:299, 302, 303` | `searchMatchOpacity` and `searchMatch` are the Mist hover tint | 011 replaces these with the one shared highlight theme token | 011 |
| `design-system/molecules/list-row.swift:92, 93, 170, 171` | `subtitleHighlights` calls the app-local `SearchExcerptHighlight.attributed` | 011 points the row at the shared design-system highlight | 011 |
| `design-system/molecules/search-bar.swift:47, 58, 65` | `TranscriberMatchCount` defines accessory label wording | 011 owns the one match count style and its test, 001 consumes it in the transcript find bar | 011 owns, 001 consumes |

Test surfaces this child updates or adds: a `MeetingPageTests` case proving the transcript find bar and notes search use the 011 shared highlight and that no private `SearchExcerptHighlight.attributed` call remains in `meeting-detail-view.swift`, plus the existing `transcript-find-tests.swift` expectations for the find bar wording and rules. `search-excerpt-highlight-tests.swift`, `search-bar-tests.swift` and the highlight assertions in `dictionary-list-layout-tests.swift` move or change with 011 as the parent records.

### 4.4 Design system deliverables

| Deliverable | Tier | Swift type | Action | Reference direction |
|-------------|------|------------|--------|---------------------|
| Time link | 1 | `TranscriberTimeLink` | New atom in an A1 component folder | Untitled UI Button, the reference named in the approved design notes |
| Decision row | 1 | `TranscriberDecisionRow` | New molecule in an A1 component folder | Untitled UI list item patterns and React Aria list keyboard rules |
| Action item row | 1 | `TranscriberActionItemRow` | New molecule in an A1 component folder | Untitled UI checkbox and tag patterns |
| Transcript turn | 1 | `TranscriberTranscriptTurn` | New molecule replacing the private `TranscriptChatBubble`, in an A1 component folder | Untitled UI avatar and list patterns with React Aria list semantics |
| Recording bar | 1 | `TranscriberRecordingBar` | New molecule in an A1 component folder | Untitled UI button and badge patterns |
| Context rail | 2 | `TranscriberContextRail` with `ContextRailModel` | New organism Root with named slots and a tested model, in an A1 component folder | React Aria list or grid semantics and Untitled UI list rows |
| Notice | 1 | `TranscriberNotice` | Updated with the progress banner presentation and new `progress` and `status row` slots alongside its existing title, message, action and dismiss slots, and the honest progress rule | Existing Notice entry and A1 component folder, extended with the progress bar reference |
| Meeting page metrics | token | `MeetingPageMetrics` | New design-system metrics file holding `headerHeight` 104, `readingMaxWidth` 720, `contentColumnWidth` 760, `narrowContentColumnWidth` 624, `contextRailWidth` 344, `recordingBarHeight` 68, `processingBannerMaxWidth` 960, `processingNotesMaxWidth` 760, `narrowBreakpoint` 760, `transcriptSpeakerColumnWidth` 118 and `playerCardHeight` 58 | Documented in `DESIGN.md` and the component folders |

Every new component gets one component folder `app/design-system/components/<name>/` following the 011 A1 layout: its `README.md` with the five headings, relative symlinks with Git mode 120000 to every implementing Swift file in `app/native/sources/native-app/design-system/<tier>/`, a relative symlink to its dedicated gallery PNG in `app/assets/screenshots/components/dark/`, and its own dedicated gallery render. Each README embeds its gallery image and links each Swift file by real relative path. `components.json` records tier, Swift type, `file`, axes, slots, model or parts where tier 2, README anchor, HTML anchor, `page` at `components/<name>/README.md`, `gallery` extensionless and related source paths where needed. The six new components use the folder slugs and gallery stems `time-link`, `decision-row`, `action-item-row`, `transcript-turn`, `recording-bar` and `context-rail`, and their HTML anchors are the same six slugs, with the existing `notice` anchor updated for the progress banner. Existing shared components this child changes or whose usage it adds (Notice, Path bar, Avatar stack, Person card, Card, Player controls, Underline tabs, Pane header, Segmented control, Action bar, List row) get their component folder `README.md`, README entry, specimen, `DESIGN.md` sections and dedicated gallery updated where behaviour, slots or usage change. New theme roles go in `TranscriberTheme` and `TranscriberPalette`, the role map in `styles/mapping.md`, and the exported `tokens.json`. The manifest, catalog and token export tests pass in enforced mode, including 011's extended `DesignSystemCatalogTests` for component folders, relative symlinks, image decode, embedded gallery and source links.

### 4.5 Source coverage counts

| Source | Count | Requirement IDs |
|--------|-------|-----------------|
| Mockup board 1 Notes | 13 | R-001 to R-013 |
| Mockup board 2 Transcript | 5 | R-014 to R-018 |
| Mockup board 3 Recording | 5 | R-019 to R-023 |
| Mockup board 4 Processing | 3 | R-024 to R-026 |
| Mockup board 5 Narrow | 2 | R-027 to R-028 |
| Mockup total | 28 | R-001 to R-028 |
| High findings | 0 | None, this child has proposal boards only |
| Medium findings | 0 | None, this child has proposal boards only |
| Low findings | 0 | None, this child has proposal boards only |
| Parent cross-cutting and operator rules | 17 | X-001 to X-017 |

Every approved board is covered. There are no audit findings for this child because its source folder is `proposals/astra-2026-12-19/meeting`.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: All five approved boards are built at their authored sizes and re-rendered at 1440 by 900 for Notes, Transcript, Recording and Processing and 740 by 900 for Narrow, with a recorded side-by-side check against each board PNG, the five board ledger rows complete and set equal to its approved boards, and no unexplained visual difference.
- **SC-002**: The finished meeting page reads through the approved Notes document, decision time links, aligned action items and context rail, and the old date meetings column and its code are gone.
- **SC-003**: Transcript find, the notes search target and the live transcript use 011's one shared highlight, count style and `TranscriberTimeLink`, with this page's private tinting deleted and playback and citation states kept separate.
- **SC-004**: Recording shows the chosen layout, recording bar, editable My notes and live speaker-gutter transcript without moving the caret, and processing shows a `TranscriberNotice` progress banner with honest determinate or indeterminate transcription progress and editable notes.
- **SC-005**: The narrow 740 point board hides the context rail, swaps the sidebar to the 68 point rail and keeps every control reachable without clipping.
- **SC-006**: The design-system manifest, README, HTML catalogue, A1 component folders with README pages, relative Swift and gallery symlinks and dedicated gallery renders, `DESIGN.md`, tokens and role map describe every new and changed component and token, and all four checkers keep their baselines.
- **SC-007**: Build prints its ok line, two full gate runs pass with zero failures and equal counts at or above the baseline plus 011's tests (never below 3125), `check_set.py` passes with plain `python3`, `scripts/done-check.sh` prints no automated FAIL, and `validate.sh` with `--strict --no-recursive` prints `RESULT: PASSED`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | 011 lands the shared search highlight, `TranscriberMatchCount`, chart roles, shared components and `DESIGN.md` first | High | Read 011's landed names and tests before building, consume them through the shared API, and record any missing shared piece against 011 instead of a private copy |
| Dependency | 112 shared components (`TranscriberPathBar`, `TranscriberAvatarStack`, `TranscriberPersonCard`, `TranscriberListRow`, `TranscriberSegmentedControl`, `TranscriberCard`, `TranscriberPlayerControls`, `TranscriberUnderlineTabs`, `TranscriberPaneHeader`, `TranscriberActionBar`) | Medium | Reuse their public API and update only the docs or slots this page needs, keeping their tests green |
| Risk | Chapters, talk time, owner and due metadata and folder-related meetings have no stored fields today | Medium | Derive them read-only from existing notes, speaker duration, folder and meeting data, hide a section when the data is absent, add no schema, and record the exact parse convention as a default pending operator |
| Risk | Removing the date meetings column touches shortcuts, stored width and tests | Medium | Delete the column view, logic, resize handle, reveal action, column shortcuts and obsolete tests and renders in one change, and update `meeting-detail-chrome-tests.swift` and `meeting-capture-mode-control-tests.swift` |
| Risk | New many raw literals could raise the design-system ratchet | High | Put every shared size in `MeetingPageMetrics` or the component metrics enums in design-system files, use theme roles only, and update `design-system-baseline.tsv` only to lower or hold counts |
| Risk | The approved board sizes differ from the standard 1225 by 800 render | Medium | Add dedicated approved-size shots at 1440 by 900 and 740 by 900, keep the standard shots updated too, and record the side-by-side check in `scratch/side-by-side.md` |
| Risk | Live transcription revising segments could bend source times | Medium | Keep source time seeks derived from the stored clock plus recording start, test decisions and chapters against revised fixtures, and never store a derived source time |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

### 7.1 Approved boards

| Board | File | Size | Key structure |
|-------|------|------|---------------|
| 1 Notes | `mockups/project/Notes.dc.html` | 1440x900 | Sidebar 196, path bar, 104 header with avatar stack and open 306 point person card over the 344 rail, 760 content column, 58 point player card, tabs, reading notes with decisions and action items, people, chapters and In Product launch rail, 37 point action bar |
| 2 Transcript | `mockups/project/Transcript.dc.html` | 1440x900 | Same frame, 62 point find bar with `exporter`, `2 of 4`, arrows, `All speakers` and `Following playback`, speaker gutter with fixed time and 118 speaker column, active 08:24 turn in raised surface, shared match highlight, same rail and action bar |
| 3 Recording | `mockups/project/Recording.dc.html` | 1440x900 | Path bar layout chooser with three icon segments, 104 header without duration, 68 recording bar with dot, `Recording`, `21:09`, `Mic + system audio`, Pause and Stop, two equal panes with My notes toolbar and Live transcript header with Live and Following live, live turns ending in coral `•••`, action bar `Live notes` |
| 4 Processing | `mockups/project/Processing.dc.html` | 1440x900 | Path bar, 104 header with `32 min`, 960 point `Processing on this Mac` progress banner with Recording saved, Transcription and Summary rows, 760 point editable My notes pane, action bar `My notes` |
| 5 Narrow | `mockups/project/Narrow.dc.html` | 740x900 | 68 point icon rail, path bar, 24 point header padding, 624 point player card, tabs with Edit notes, one Notes pane, hidden context rail, action bar `Notes` |

The exact copy in the boards is the acceptance copy for fixtures: title `Quillet beta review`, date `9 Oct 2025 at 10:23`, duration `32 min`, folder `Product launch`, people Avery Quinn, Jordan Vale, Riley Park and Sam Ortega, player `08:27 / 32:00` at `1×`, query `exporter` with `2 of 4`, recording `21:09` and `Mic + system audio`, processing `04:12 of 32:00 transcribed` and `Waiting for transcript`, and the Summary, Decisions and Action items text and times in the HTML. Tests and fixtures use invented content like this.

### 7.2 Layout and component ownership

`TranscriberPathBar` owns the top trail and back and forward. `MeetingDetailView` composes the page frame, `MeetingPageHeader` area, player card, tabs, document switch, context rail, recording body and processing body. `TranscriberContextRail` with `ContextRailModel` owns the People, Chapters and In folder sections. `TranscriberTranscriptTurn` owns one gutter turn in saved and live transcripts. `TranscriberTimeLink` owns every source-time control. `TranscriberNotice` owns the progress banner. `TranscriberRecordingBar` owns the recording state row. `MeetingNotesView` composes `TranscriberDecisionRow` and `TranscriberActionItemRow` and uses the 011 shared search highlight. Pure logic for the rail, talk-time scaling, implementation of the following policy, action item parsing and the layout breakpoints lives in testable value types with no views.

### 7.3 Search highlight state separation

Search match, citation range, active playback turn and selection plate are four distinct visual states. Search match comes only from 011's shared component and token. Playback turn uses a raised surface role and highlighted time pill. Citation keeps its own citation state. Selection plate stays the list selection role. No state borrows another state's colour.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive planning run:

1. Status starts `Planned: child planned in the design wave on 2026-12-19, build not started`. All tasks, checklist rows and acceptance criteria start open.
2. The build waits for 011. If 011's shared highlight type or token name differs from the wording in this spec, this child reads the landed name and updates its references rather than creating a duplicate.
3. Chapters derive read-only from timed notes headings and source-time markers, sorted by time, and hide when none exist. The exact marker syntax follows the notes markdown convention settled during build.
4. Action item owner chips and due labels render from action-item metadata already present in stored notes when present. Items without owner or due keep their text aligned in the same columns. The exact notes metadata convention is settled in the build fixtures.
5. Talk time derives from existing speaker duration data and scales to the longest speaker in the meeting. When no durations exist the meter hides.
6. The In folder rail lists up to two other meetings in the same folder. An unfiled meeting falls back to meetings that share people. This reuses `TranscriberListRow` at 44 points.
7. The suspended following label reads `Resume following`, and following and seeking jump without animation when Reduce Motion is on.
8. Below 760 points the recording layout chooser falls back to one pane at a time with the chosen pane, Pause and Stop always visible. The narrow transcript wraps the find controls onto a second row. Processing shrinks to content width without clipping down to 520 points.
9. The board person card, the `4 people` control and all other menus use `TranscriberActionPanel`. The person card keeps the 112 hover and click contract.
10. The baseline gate count is recorded at build time after 011 lands and is never below 3125 tests. The done-check floor is set to that recorded baseline and may only rise.
11. Approved-size renders are added as dedicated shots at 1440 by 900 (`04m-meeting-notes-1440`, `05m-meeting-transcript-1440`, `07m-meeting-recording-1440`, `10m-meeting-processing-1440`) and 740 by 900 (`04n-meeting-narrow-740`). Standard-size renders that show the changed page are updated too.
12. Manual and VoiceOver checks in the installed app stay deferred to the operator and are the only allowed open rows in the child done-check.
13. Existing capture, mark moment, discard, screen record, export, regenerate, move, people and delete actions stay reachable through the existing action panel and keys even where the boards show fewer buttons.

Open questions for the operator: none blocking. The defaults above are recorded as default, pending operator.
<!-- /ANCHOR:questions -->
