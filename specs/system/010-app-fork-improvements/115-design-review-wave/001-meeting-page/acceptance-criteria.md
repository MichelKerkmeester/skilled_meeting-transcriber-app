---
title: "Acceptance Criteria: Meeting page"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, waived or superseded."
trigger_phrases:
  - "meeting page acceptance criteria"
  - "meeting page redesign acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Meeting page

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/115-design-review-wave/001-meeting-page` |
| **Level** | 2 |
| **Status** | Done: closed on 2026-12-19 in the build lane at commit ce7a84bb, manual checks in the running app deferred to the operator |
| **Evidence** | `scripts/done-check.sh` legs 1 to 9 pass, `scratch/` build, gate, render and checker logs, 3253 tests in both gates, strict validation passed |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R-001 | Given a finished meeting opened from the browser, When the page draws, Then it sits beside the 196 point sidebar with `TranscriberPathBar` back, forward and full trail, a 104 point header, the body and the 37 point action bar, back returns to the same folder and selection, and the old meetings column, handle, reveal button and column actions are gone | Render `04m-meeting-notes-1440`, `MeetingPageTests.pageFrame`, done-check leg 4 | Met | - |
| AC-002 | R-002 | Given the meeting header, When it draws, Then the title has its own 24 point medium line, the metadata line holds date, duration and folder chip, the folder chip opens its move menu through `TranscriberActionPanel`, and title editing still works | Render `04m-meeting-notes-1440`, `MeetingPageTests.headerAndPersonCard` | Met | - |
| AC-003 | R-003 | Given the trailing header control on a meeting with four people, When the avatar stack is clicked or hovered, Then three avatars, `+1` and `4 people` show and the 306 point `TranscriberPersonCard` opens over the People rail with all three actions and no reflow | Render `04m-meeting-notes-1440`, `MeetingPageTests.headerAndPersonCard` | Met | - |
| AC-004 | R-004 | Given a finished meeting with a recording, When it opens and the Notes and Transcript tabs switch, Then the inset 58 point player card shows controls, waveform, `08:27 / 32:00`, speed menu and space key cap and keeps its position and playback state across tabs | Renders `04m-meeting-notes-1440`, `05m-meeting-transcript-1440`, `MeetingPageTests.playerCardPersistsAcrossTabs` | Met | - |
| AC-005 | R-005 | Given the tab row, When Notes or Transcript is active, Then `TranscriberUnderlineTabs` shows both labels and key caps, the active indicator, the trailing Edit notes action and working keys | Render `04m-meeting-notes-1440`, `MeetingPageTests.pageFrame` | Met | - |
| AC-006 | R-006 | Given stored notes, When they draw, Then headings are 15 point semibold, body is 16 by 25, prose caps at 720 points, and Summary, Decisions and Action items sections render with existing source switch and edit behaviour | Render `04m-meeting-notes-1440`, `MeetingPageTests.notesReadingSurface` | Met | - |
| AC-007 | R-007 | Given a Decisions section with source times, When it draws, Then each decision is a 42 point `TranscriberDecisionRow` with its number, text and `TranscriberTimeLink` pill, and activating the time seeks the source turn | `MeetingPageTests.decisionTimeLinksSeek` | Met | - |
| AC-008 | R-008 | Given an Action items section with owner and due metadata, When it draws, Then 42 point `TranscriberActionItemRow` rows align fixed 110 point owner chips and 68 point due cells, show `1 of 4 complete` with its meter, style completed rows, and persist checkbox toggles | `MeetingPageTests.actionItemTogglePersists`, render `04m-meeting-notes-1440` | Met | - |
| AC-009 | R-009 | Given a finished meeting at 760 points or wider, When Notes or Transcript draws, Then the 344 point context rail shows People, Chapters and In folder sections, and below 760 points or on recording and processing it is hidden | Render `04m-meeting-notes-1440`, `04n-meeting-narrow-740`, `MeetingPageTests.contextRailSections`, `contextRailHiddenStates` | Met | - |
| AC-010 | R-010 | Given speaker duration data, When the People section draws, Then 44 point rows sort by talk time descending with 24 point avatars, 68 by 4 point meters scaled to the longest speaker and right aligned times, and the meter hides when no durations exist | `MeetingPageTests.contextRailSections` | Met | - |
| AC-011 | R-011 | Given timed notes headings, When the Chapters section draws, Then 36 point chapter rows show name and time, the active chapter follows playback on the raised fill, activating seeks the source turn, and the section hides when no chapters exist | `MeetingPageTests.contextRailSections`, `MeetingPageTests.decisionTimeLinksSeek` | Met | - |
| AC-012 | R-012 | Given a meeting in a folder, When the In folder section draws, Then up to two other meetings appear as 44 point `TranscriberListRow` rows with waveform, title, folder-relative date and duration, unfiled meetings fall back to shared people, the chevron opens the folder and selecting a row opens that meeting | `MeetingPageTests.contextRailSections`, render `04m-meeting-notes-1440` | Met | - |
| AC-013 | R-013 | Given any meeting page state, When the bottom bar draws, Then `TranscriberActionBar` names the current tab or mode and keeps Copy, Ask and Actions with their keys and existing panel actions | Renders `04m-meeting-notes-1440`, `07m-meeting-recording-1440`, `10m-meeting-processing-1440`, `MeetingPageTests.pageFrame` | Met | - |
| AC-014 | R-014 | Given a finished transcript, When it draws, Then every turn has the same left starting edge with time link gutter, fixed 118 point speaker column, message text, hairline rows and a distinct playing row treatment | Render `05m-meeting-transcript-1440`, `MeetingPageTests.transcriptGutter` | Met | - |
| AC-015 | R-015 | Given a transcript with turns, When the find bar opens, Then the 260 by 28 search field shows, the shared count style and wording updates, arrows step and wrap, `All speakers` opens through `TranscriberActionPanel` and filters and recounts, the following indicator shows, and `⌘F` and Escape work | Render `05m-meeting-transcript-1440`, `MeetingPageTests.transcriptFindBar`, `TranscriptFindTests` | Met | - |
| AC-016 | R-016, X-001 | Given a transcript query and a notes search target, When matches draw, Then they use 011's one shared highlight component and token with its case and diacritic rules, no private `SearchExcerptHighlight.attributed` call remains in the meeting page, and playing, citation and selection states stay distinct | `MeetingPageTests.transcriptFindSharedHighlight`, `MeetingPageTests.notesSearchUsesSharedHighlight`, done-check leg 4 | Met | - |
| AC-017 | R-017 | Given a time link on a transcript time, decision, chapter or note, When it is activated by pointer, Return or Space, Then a transcript time seeks in place, a decision, chapter or note time seeks its source turn, no playback keeps a transcript time plain, and labels read Play or Seek from the time | `MeetingPageTests.transcriptTimeSeeksInPlace`, `MeetingPageTests.decisionTimeLinksSeek` | Met | - |
| AC-018 | R-018 | Given a saved recording playing in the transcript, When it plays and the reader manually scrolls, Then the gutter follows the active turn until manual scroll, shows `Resume following`, resumes on activation, and under Reduce Motion jumps without animation | `MeetingPageTests.followingPlaybackSuspends`, `MeetingPageTests.reducedMotionJumps` | Met | - |
| AC-019 | R-019 | Given a live recording on a wide window, When it opens, Then the path bar shows the three-segment `TranscriberSegmentedControl` with accessible labels, Side by side is selected, and the other segments switch to one pane | Render `07m-meeting-recording-1440`, `MeetingPageTests.recordingLayoutChooser` | Met | - |
| AC-020 | R-020 | Given a live recording, When the recording bar draws, Then it shows the coral dot, `Recording`, tabular elapsed timer, capture mode, Pause and Stop in their states, with capture mode switch, mark moment, screen record and discard still reachable through `TranscriberActionPanel` and keys | Render `07m-meeting-recording-1440`, `MeetingPageTests.recordingBarStates` | Met | - |
| AC-021 | R-021, R-022 | Given a live recording in Side by side, When words stream, Then two equal panes with `TranscriberPaneHeader` show My notes and Live transcript, the live turn partial ends in coral `•••`, both panes scroll independently, and the notes caret, selection, IME and undo do not move | Render `07m-meeting-recording-1440`, `MeetingPageTests.recordingPanesKeepNotesCaret` | Met | - |
| AC-022 | R-023 | Given a live recording, When the sidebar and action bar draw, Then the Meetings row shows its recording dot and the bar reads `Live notes` with Copy notes, Ask and Actions | Render `07m-meeting-recording-1440` | Met | - |
| AC-023 | R-024 | Given a meeting being processed, When the page draws, Then a `TranscriberNotice` progress banner at most 960 points shows the approved title, detail, Back to meetings action and the Recording saved, Transcription and Summary rows with approved copy | Render `10m-meeting-processing-1440`, `MeetingPageTests.processingProgressHonest` | Met | - |
| AC-024 | R-025 | Given a meeting being processed, When the local engine reports processed audio seconds, Then the Transcription row shows the amber bar and fraction equal to processed over total, when it reports none the row shows an indeterminate indicator with no fabricated count, Summary reads its real waiting or queued state, and the old `Processing` badge is gone | `MeetingPageTests.processingProgressHonest`, `MeetingPageTests.processingSummaryQueued`, done-check leg 4 | Met | - |
| AC-025 | R-026 | Given a meeting being processed, When notes are edited or Back to meetings is used, Then the 760 point My notes pane saves edits, the header keeps title, date, `32 min`, folder chip and avatar stack with no player or tabs, the bar reads `My notes`, and Back returns while processing continues | Render `10m-meeting-processing-1440`, `MeetingPageTests.processingNotesRemainEditable` | Met | - |
| AC-026 | R-027, R-028 | Given a 740 by 900 window and a recording or processing state at narrow width, When the page draws, Then the 68 point rail, 24 point header padding, 624 point player card, one pane and hidden context rail show, people, playback and decision access stay reachable, controls wrap without clipping, and no horizontal scroll appears down to 520 points | Render `04n-meeting-narrow-740`, `MeetingPageTests.narrowLayoutHidesContextRail`, `MeetingPageTests.narrowControlsFit` | Met | - |
| AC-027 | X-002, X-003, X-004 | Given the landed 011 API and the changed page, When the code is read, Then only 011's shared highlight and count names are used, every menu uses `TranscriberActionPanel`, no native menu or picker is added, and raw literals sit only in theme roles and design-system metrics with the ratchet held or lowered | done-check leg 5, `DesignSystemConventionTests` in both gates | Met | - |
| AC-028 | X-005 | Given the design system, When manifest, catalog and token tests run, Then Time link, Decision row, Action item row, Transcript turn, Recording bar, Context rail and the Notice progress banner are registered with five-heading README entries, HTML anchors, one A1 component folder per new component holding `README.md`, relative symlinks with Git mode 120000 to its Swift file and dedicated gallery PNG, a dedicated gallery render, `DESIGN.md` sections, tokens and role map, and every affected existing component folder is updated | done-check leg 6, `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignTokenExportTests` | Met | - |
| AC-029 | X-006, X-007, X-008, X-009, X-010 | Given the final diff and docs, When checked, Then the page is Dark only and local only, fixtures are invented with no real names or email addresses, no em dash or semicolon appears in prose, docs, notes or copy, comments state only the durable why without ids, and accessibility, keyboard, focus, IME, undo and Reduce Motion behaviour is preserved | done-check legs 5 and 7, `MeetingPageTests.reducedMotionJumps`, operator rows for VoiceOver | Met | - |
| AC-030 | X-011 | Given the product docs, When the four checkers run, Then feature catalog, playbook, changelog, architecture and READMEs name the change, catalog anchor violations are at most 40, playbook and convention report zero violations, and README images pass | done-check leg 7, `scratch/checkers.log` | Met | - |
| AC-031 | X-012 | Given the finished build, When the Mistral reviews run, Then component architecture, code style and comments each have a recorded verdict PASS in `scratch/mistral-review-*.md` with every finding closed | `scratch/mistral-review-architecture.md`, `scratch/mistral-review-code-style.md`, `scratch/mistral-review-comments.md` | Met | - |
| AC-032 | X-013, X-014, X-015 | Given the final tree, When renders, build, two gates, checkers, done-check and validation run, Then the five approved-size renders match their boards with a recorded side-by-side check, the build prints its ok line, both gates pass with zero failures and equal counts at or above the recorded baseline, `check_set.py` passes with plain python3, `scripts/done-check.sh` has no automated FAIL, `validate.sh` prints `RESULT: PASSED`, no chart is added and only 001-owned paths changed | done-check legs 1 to 9, `scratch/side-by-side.md`, `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`, validator output | Met | - |
| AC-033 | R-003, R-015, R-017, R-020 | Given an installed build, When the operator checks the person card, speaker filter, time links and recording controls by hand and with VoiceOver, Then the manual rows pass | Operator rows in `scratch/manual.md` | Deferred to the operator | Needs the installed app when nothing is recording |
| AC-034 | X-016 | Given any meeting page state, When the page draws, Then common actions stay always visible and clickable without a shortcut menu, `Copy notes` or `Copy transcript`, `Ask` with `⌘J` and `Actions` with `⌘K` stay visible on the action bar, Command-K remains the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing | done-check leg 5, `MeetingPageTests.pageFrame`, renders `04m-meeting-notes-1440`, `07m-meeting-recording-1440` and `10m-meeting-processing-1440` | Met | - |
| AC-035 | X-017 | Given the board ledger, When the child closes, Then the five rows for 001 in `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` are complete and set equal to the five approved source boards Notes, Transcript, Recording, Processing and Narrow, each with its unique source id and source hash, exact viewport, proposed region, fixture and state, production route, owner, test, render path and render hash, code SHA, side-by-side decision Pass and fixes, with real interactive flows and two passing gate runs | done-check leg 9, `scratch/side-by-side.md` | Met | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Closeable: Yes. Every build criterion is Met, strict validation passed and scripts/done-check.sh has no automated FAIL. AC-033 is deferred to the operator after an install.
<!-- /ANCHOR:closure -->
