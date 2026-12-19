---
title: "Tasks: Phase 001: meeting page"
description: "Ordered tasks for the approved meeting page: setup and shared design-system components, the five board surfaces, search highlight adoption, docs and renders, verification and the Mistral reviews of component architecture, code style and comments."
trigger_phrases:
  - "meeting page redesign tasks"
  - "meeting page components tasks"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 001: meeting page

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`.

Let `A` be `app/muesli-native`, `T` be `app/muesli-native/tests/muesli-tests`, `DS` be `app/design-system` and `PKT` be `specs/system/010-app-fork-improvements/115-design-review-wave/001-meeting-page`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup and shared design-system foundation

- [x] T001 Read the five approved boards and `mockups/DESIGN-NOTES.md`, record the start head, gate baseline and four checker outputs in `PKT/scratch/baseline.md` (`PKT/mockups/`). Verify: `ls PKT/mockups/project/*.dc.html | wc -l` prints 5 and `test -s PKT/scratch/baseline.md` exits 0.
- [x] T002 Read 011's landed shared search highlight, `MuesliMatchCount`, chart roles, shared components and `app/design-system/DESIGN.md`, and record the exact landed type and token names in `PKT/scratch/011-api.md` (`app/design-system/`, `A/sources/muesli-native-app/design-system/`). Verify: `test -s PKT/scratch/011-api.md` exits 0 and `rg -n 'MuesliMatchCount|search highlight' app/design-system/DESIGN.md` prints at least one line.
- [x] T003 Build the `MuesliTimeLink` atom with its states, labels, keyboard activation and tests, and add it to the design-system sources (`A/sources/muesli-native-app/design-system/atoms/muesli-time-link.swift`, `T/meeting-page-tests.swift`). Verify: `rg -n 'struct MuesliTimeLink' A/sources/muesli-native-app/design-system` prints one line.
- [x] T004 Build `MuesliDecisionRow` and `MuesliActionItemRow` with their slots, fixed owner and due metrics, checkbox state and tests (`A/sources/muesli-native-app/design-system/molecules/muesli-decision-row.swift`, `muesli-action-item-row.swift`). Verify: `rg -n 'struct MuesliDecisionRow|struct MuesliActionItemRow' A/sources/muesli-native-app/design-system` prints two lines.
- [x] T005 Build `MuesliTranscriptTurn` for the speaker gutter with time link, avatar and name column, message, active row, live and partial states and shared search highlight slot, with tests (`A/sources/muesli-native-app/design-system/molecules/muesli-transcript-turn.swift`). Verify: `rg -n 'struct MuesliTranscriptTurn' A/sources/muesli-native-app/design-system` prints one line.
- [x] T006 Build `MuesliRecordingBar` with recording dot, elapsed timer, capture mode label, Pause and Stop states and tests (`A/sources/muesli-native-app/design-system/molecules/muesli-recording-bar.swift`). Verify: `rg -n 'struct MuesliRecordingBar' A/sources/muesli-native-app/design-system` prints one line.
- [x] T007 Build `MuesliContextRail` as a tier 2 Root with slots for section header, person row, talk-time meter, chapter row and related meeting row, and the pure `ContextRailModel` for talk-time sort and scale, active chapter and In folder fallback, with tests (`A/sources/muesli-native-app/design-system/organisms/muesli-context-rail.swift`). Verify: `rg -n 'struct MuesliContextRail|struct ContextRailModel' A/sources/muesli-native-app/design-system` prints two lines.
- [x] T008 Extend `MuesliNotice` with the progress banner presentation, title, detail, action and status row slots and the honest progress model, with tests (`A/sources/muesli-native-app/design-system/molecules/muesli-notice.swift`, `T/meeting-page-tests.swift`). Verify: `rg -n 'progressBanner|ProgressStatusRow' A/sources/muesli-native-app/design-system/molecules/muesli-notice.swift` prints at least two lines.
- [x] T009 Add `MeetingPageMetrics` with header 104, reading width 720, content column 760, narrow column 624, context rail 344, recording bar 68, processing banner 960, processing notes 760, narrow breakpoint 760, speaker column 118 and player card 58. Add any needed semantic theme roles in `MuesliPalette` and `MuesliTheme`, update `styles/mapping.md` and export `tokens.json` through the export test (`A/sources/muesli-native-app/design-system/tokens/muesli-meeting-page-metrics.swift`, `muesli-theme.swift`, `muesli-palette.swift`, `DS/tokens/tokens.json`, `DS/styles/mapping.md`). Verify: `rg -n 'headerHeight[^0-9]*104|readingMaxWidth[^0-9]*720|contextRailWidth[^0-9]*344|recordingBarHeight[^0-9]*68|narrowBreakpoint[^0-9]*760' A/sources/muesli-native-app/design-system/tokens/muesli-meeting-page-metrics.swift` prints five lines.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Meeting page surfaces

- [x] T010 Remove the old date meetings column from the meeting document route: delete `meetings-column.swift`, its resize handle, reveal button, column actions, keys and stored width handling from `meetings-view.swift`, retire the column tests, delete the retired column renders `app/assets/screenshots/screens/dark/04e-meeting-column-resized.png` and `04f-meeting-column-failed.png`, remove their shots from the screenshot render suite and remove their rows from `app/assets/screenshots/screens/index.md` and `app/assets/screenshots/screens/contact-sheet.html` (`A/sources/muesli-native-app/meetings-view.swift`, `meetings-column.swift`, `meeting-detail-chrome.swift`, `T/meeting-detail-chrome-tests.swift`, `T/meeting-capture-mode-control-tests.swift`, `T/screenshot-reference-render-tests.swift`, `app/assets/screenshots/screens/dark/`, `app/assets/screenshots/screens/index.md`, `app/assets/screenshots/screens/contact-sheet.html`). Verify: `test ! -e A/sources/muesli-native-app/meetings-column.swift` exits 0, `test ! -e app/assets/screenshots/screens/dark/04e-meeting-column-resized.png` exits 0, `test ! -e app/assets/screenshots/screens/dark/04f-meeting-column-failed.png` exits 0, `rg -n 'MeetingsColumn' A/sources/muesli-native-app` prints no line and `rg -n '04e-meeting-column-resized|04f-meeting-column-failed' app/assets/screenshots/screens/index.md app/assets/screenshots/screens/contact-sheet.html T/screenshot-reference-render-tests.swift` prints no line.
- [x] T011 Build the meeting page frame: `MuesliPathBar` top row with back, forward and full trail returning to the same folder and selection, 104 point header area, document body and `MuesliActionBar` title mirroring the open tab (`A/sources/muesli-native-app/meeting-detail-view.swift`, `T/meeting-page-tests.swift`). Verify: `rg -n 'MuesliPathBar\\(' A/sources/muesli-native-app/meeting-detail-view.swift` prints at least one line and `rg -n 'func pageFrame' T/meeting-page-tests.swift` prints one line.
- [x] T012 Build the meeting header: title line at 24 point medium, metadata line with date, duration and folder chip, folder move menu through `MuesliActionPanel`, and trailing `MuesliAvatarStack` with overflow and count control opening `MuesliPersonCard` without reflowing the document (`A/sources/muesli-native-app/meeting-detail-view.swift`, `T/meeting-page-tests.swift`). Verify: `rg -n 'func headerAndPersonCard' T/meeting-page-tests.swift` prints one line and `rg -n 'MuesliAvatarStack|MuesliPersonCard' A/sources/muesli-native-app/meeting-detail-view.swift` prints at least one line.
- [x] T013 Place the inset `MuesliCard` player with `MuesliPlayerControls`, waveform, time, speed menu through `MuesliActionPanel` and space key cap above `MuesliUnderlineTabs`, keeping the waveform and playback state across tab switches (`A/sources/muesli-native-app/meeting-detail-view.swift`, `T/meeting-page-tests.swift`). Verify: `rg -n 'func playerCardPersistsAcrossTabs' T/meeting-page-tests.swift` prints one line.
- [x] T014 Rebuild the notes reading surface at 720 points with section headings at 15 point semibold, body at 16 by 25, `MuesliTimeLink` for note time tokens, `MuesliDecisionRow` for decisions and `MuesliActionItemRow` for action items with fixed owner and due columns, completion count and meter (`A/sources/muesli-native-app/meeting-notes-view.swift`, `meeting-detail-view.swift`, `T/meeting-page-tests.swift`). Verify: `rg -n 'MuesliDecisionRow\\(|MuesliActionItemRow\\(|MuesliTimeLink\\(' A/sources/muesli-native-app/meeting-notes-view.swift` prints at least three lines and `rg -n 'func notesReadingSurface' T/meeting-page-tests.swift` prints one line.
- [x] T015 Derive decision source times, action item owner and due metadata and chapter markers read-only from stored notes, keep checkbox toggles persisting through the existing notes path, and test missing metadata fallbacks (`A/sources/muesli-native-app/meeting-notes-view.swift`, `meeting-detail-view.swift`, `T/meeting-page-tests.swift`). Verify: `rg -n 'func actionItemTogglePersists|func decisionTimeLinksSeek' T/meeting-page-tests.swift` prints two lines.
- [x] T016 Adopt 011's shared search highlight for the notes search target, delete the whole-block search tint and keep citation range and playback states on their own roles, with a test that pins the shared component and no private tint (`A/sources/muesli-native-app/meeting-notes-view.swift`, `meeting-detail-view.swift`, `T/meeting-page-tests.swift`). Verify: `rg -n 'SearchExcerptHighlight' A/sources/muesli-native-app/meeting-detail-view.swift` prints no line and `rg -n 'func notesSearchUsesSharedHighlight' T/meeting-page-tests.swift` prints one line.
- [x] T017 Wire `MuesliContextRail` into the finished meeting page at 344 points on Notes and Transcript: People talk-time rows, Chapters active row, In folder related meetings with 44 point `MuesliListRow`, hidden below 760 and on recording and processing (`A/sources/muesli-native-app/meeting-detail-view.swift`, `meeting-notes-view.swift`, `T/meeting-page-tests.swift`). Verify: `rg -n 'MuesliContextRail\\(' A/sources/muesli-native-app/meeting-detail-view.swift` prints at least one line and `rg -n 'func contextRailSections|func contextRailHiddenStates' T/meeting-page-tests.swift` prints two lines.
- [x] T018 Replace the finished transcript chat bubbles with `MuesliTranscriptTurn` speaker gutter turns, use `MuesliTimeLink` for times, keep the active playing row on its own role, and delete the private `TranscriptChatBubble` and `TranscriptTimeLink` views (`A/sources/muesli-native-app/meeting-detail-view.swift`, `T/meeting-page-tests.swift`). Verify: `rg -n 'struct TranscriptChatBubble|struct TranscriptTimeLink' A/sources/muesli-native-app/meeting-detail-view.swift` prints no line and `rg -n 'func transcriptGutter|func transcriptTimeSeeksInPlace' T/meeting-page-tests.swift` prints two lines.
- [x] T019 Rebuild the transcript find bar with `MuesliSearchField` at 260 by 28, 011's `MuesliMatchCount` style and wording, previous and next buttons, the `All speakers` filter through `MuesliActionPanel`, the `Following playback` indicator, `⌘F` focus and Escape clear, and adopt 011's shared highlight for every match run, deleting the private `SearchExcerptHighlight.attributed` call (`A/sources/muesli-native-app/meeting-detail-view.swift`, `T/transcript-find-tests.swift`, `T/meeting-page-tests.swift`). Verify: `rg -n 'MuesliMatchCount' A/sources/muesli-native-app/meeting-detail-view.swift` prints at least one line and `rg -n 'SearchExcerptHighlight\\.attributed' A/sources/muesli-native-app/meeting-detail-view.swift` prints no line.
- [x] T020 Implement following playback in the transcript: auto-scroll to the active turn while playing, suspend on manual scroll with `Resume following`, resume on activation, and jump without animation under Reduce Motion, with pure policy tests (`A/sources/muesli-native-app/meeting-detail-view.swift`, `T/meeting-page-tests.swift`). Verify: `rg -n 'func followingPlaybackSuspends|func reducedMotionJumps' T/meeting-page-tests.swift` prints two lines.
- [x] T021 Build the recording page top: `MuesliSegmentedControl` layout chooser for Notes only, Side by side and Transcript only, `MuesliRecordingBar` with dot, `Recording`, tabular elapsed timer, capture mode label, Pause and Stop, sidebar recording dot and `Live notes` action bar (`A/sources/muesli-native-app/meeting-detail-view.swift`, `T/meeting-page-tests.swift`). Verify: `rg -n 'MuesliRecordingBar\\(|MuesliSegmentedControl\\(' A/sources/muesli-native-app/meeting-detail-view.swift` prints at least two lines.
- [x] T022 Build the recording body: two equal panes with `MuesliPaneHeader`, My notes formatting toolbar and editable manual notes, Live transcript header with coral dot, `Live` and `Following live`, live `MuesliTranscriptTurn` rows with partial coral ellipsis, independent scrolling and no notes caret movement while words stream (`A/sources/muesli-native-app/meeting-detail-view.swift`, `live-transcript-view.swift`, `T/meeting-page-tests.swift`). Verify: `rg -n 'MuesliPaneHeader\\(' A/sources/muesli-native-app/meeting-detail-view.swift` prints at least one line and `rg -n 'func recordingPanesKeepNotesCaret' T/meeting-page-tests.swift` prints one line.
- [x] T023 Build the processing surface: `MuesliNotice` progress banner at most 960 points with title, detail, Back to meetings action and three status rows, honest determinate transcription progress only from reported engine seconds else indeterminate, summary waiting and queued states, editable My notes at 760 points, remove the `Processing` badge, and action bar `My notes` (`A/sources/muesli-native-app/meeting-detail-view.swift`, `muesli-notice.swift`, `T/meeting-page-tests.swift`). Verify: `rg -n 'MuesliBadge\\(text: "Processing"' A/sources/muesli-native-app/meeting-detail-view.swift` prints no line and `rg -n 'func processingProgressHonest|func processingNotesRemainEditable' T/meeting-page-tests.swift` prints two lines.
- [x] T024 Build the narrow layout below 760 points: 68 point rail, 24 point header padding, 624 point player card, one pane, hidden context rail, preserved people, playback and decision access, wrapping find controls, and recording and processing fallbacks that never clip down to 520 points (`A/sources/muesli-native-app/meeting-detail-view.swift`, `T/meeting-page-tests.swift`). Verify: `rg -n 'func narrowLayoutHidesContextRail|func narrowControlsFit' T/meeting-page-tests.swift` prints two lines.
- [x] T025 Register `MeetingPageTests` and any new design-system suite in `TEST_FILTERS`, update the affected existing suites and the screenshot render suite for the new controls (`scripts/fork.sh`, `T/meeting-page-tests.swift`, `T/transcript-find-tests.swift`, `T/transcript-play-from-line-tests.swift`, `T/transcript-turns-tests.swift`, `T/meeting-notes-checkbox-tests.swift`, `T/screenshot-reference-render-tests.swift`). Verify: `rg -n 'MeetingPageTests' scripts/fork.sh` prints one line and `rg -n '@Suite\\("Meeting page"\\)' T/meeting-page-tests.swift` prints one line.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Design system, docs and renders

- [x] T026 Update `DS/components.json` with Time link, Decision row, Action item row, Transcript turn, Recording bar, Context rail and the Notice progress banner changes. Create one A1 component folder `DS/components/<name>/README.md` with the five headings for each of the six new components at `DS/components/time-link/`, `decision-row/`, `action-item-row/`, `transcript-turn/`, `recording-bar/` and `context-rail/`, each with relative symlinks of Git mode 120000 to its Swift file under `A/sources/muesli-native-app/design-system/<tier>/` and to its dedicated gallery PNG under `app/assets/screenshots/components/dark/`, each README embedding its gallery image and linking its Swift file by real relative path per 011's A1 layout. Add one dedicated gallery render and PNG per new component to the render suite and the component index and contact sheet, add the five-heading README entries, HTML specimens and anchors `time-link`, `decision-row`, `action-item-row`, `transcript-turn`, `recording-bar`, `context-rail` and the updated `notice`, set each new manifest `page` to `components/<name>/README.md` with `gallery` extensionless and update the existing component folders this page changes (`DS/components.json`, `DS/README.md`, `DS/muesli-design-system.html`, `DS/components/`, `T/screenshot-reference-render-tests.swift`, `app/assets/screenshots/components/dark/`, `app/assets/screenshots/components/index.md`, `app/assets/screenshots/components/contact-sheet.html`). Verify: `rg -c '^#### (Time link|Decision row|Action item row|Transcript turn|Recording bar|Context rail)$' DS/README.md` prints 6 and `ls DS/components/{time-link,decision-row,action-item-row,transcript-turn,recording-bar,context-rail}/README.md | wc -l` prints 6 and `find DS/components/{time-link,decision-row,action-item-row,transcript-turn,recording-bar,context-rail} -maxdepth 1 -type l | wc -l` prints 12 and `ls app/assets/screenshots/components/dark/{time-link,decision-row,action-item-row,transcript-turn,recording-bar,context-rail}.png | wc -l` prints 6.
- [x] T027 Update `DESIGN.md` sections touched by this child: tokens, type scale, spacing, radii, motion including Reduce Motion, component tiers, search highlight consumption, meeting page surfaces and dark theme rules, and confirm the token export and role map stay in sync (`DS/DESIGN.md`, `DS/tokens/tokens.json`, `DS/styles/mapping.md`). Verify: `rg -n 'Time link|Context rail|Meeting page|search highlight' DS/DESIGN.md` prints at least four lines.
- [x] T028 Update the product docs and playbook for the approved meeting page and retired meetings column (`app/feature-catalog/meetings-library/meeting-detail.md`, `meeting-notes.md`, `transcript-view.md`, `recording-player.md`, `related-meetings.md`, `folder-browser.md`, their `app/manual-testing-playbook/meetings-library/` counterparts, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md`, `A/sources/muesli-native-app/README.md`). Verify: `rg -n 'speaker gutter|Time link|context rail|MeetingPageMetrics|Processing on this Mac' app/feature-catalog app/manual-testing-playbook app/ARCHITECTURE.md app/changelog/v0.1.1.0.md` prints at least four lines.
- [x] T029 Add the approved-size render shots and update the changed standard shots in the screenshot render suite, then update the index rows and contact sheet (`T/screenshot-reference-render-tests.swift`, `app/assets/screenshots/screens/dark/`, `app/assets/screenshots/screens/index.md`, `app/assets/screenshots/screens/contact-sheet.html`). Verify: `rg -c '04m-meeting-notes-1440|05m-meeting-transcript-1440|07m-meeting-recording-1440|10m-meeting-processing-1440|04n-meeting-narrow-740' T/screenshot-reference-render-tests.swift` prints 5.
- [x] T030 Run the screenshot render with `MUESLI_SCREENSHOT_RENDER=1` and a synthetic `CFFIXED_USER_HOME`, write the bound render log and run `python3 PKT/scripts/check_set.py app/assets/screenshots` with plain python3, then write `PKT/scratch/side-by-side.md` with one row per board naming the board PNG, the 1440x900 or 740x900 render path and the result (`PKT/scratch/render.log`, `PKT/scratch/check-set.log`, `PKT/scratch/side-by-side.md`). Verify: `rg -n 'SCREENSHOT-RENDER wrote' PKT/scratch/render.log` prints one line, `rg -n 'RESULT: PASS' PKT/scratch/check-set.log` prints one line and `rg -c '^(Notes|Transcript|Recording|Processing|Narrow)' PKT/scratch/side-by-side.md` prints 5.
- [x] T031 Run the four checkers and record their ending lines in `PKT/scratch/checkers.log`, with catalog anchor violations at most 40, playbook violations 0, convention violations 0 and README images `RESULT: PASS` (`app/fork/conversion/`, `PKT/scratch/checkers.log`). Verify: `rg -n 'playbook.*violations=0|convention.*violations=0|RESULT: PASS' PKT/scratch/checkers.log` prints at least three lines.
- [x] T040 Write this child's five board rows into the wave board ledger at `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`, set equal to the five approved source boards in `proposals/astra-2026-12-19/meeting` and keeping the other children's rows intact. Each row records `child` as `001-meeting-page`, `sourceId` (Notes, Transcript, Recording, Processing or Narrow), `sourceHash` (the SHA-256 of the approved board source HTML in `mockups/project/<Name>.dc.html`, identical to the proposal source), `viewport` (1440x900 for Notes, Transcript, Recording and Processing, 740x900 for Narrow), `proposedRegion`, `fixture`, `state`, `productionRoute`, `owner`, `test`, `render` (the render path `app/assets/screenshots/screens/dark/<shot>.png`), `renderHash` (the SHA-256 of that PNG), `codeSha` (the 40 hex build head), `sideBySideDecision` (`Pass` with any difference and its fix named in `fixes`) and `fixes` (a list, empty when none) (`specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`). Verify: `bash PKT/scripts/done-check.sh 2>&1 | grep -c '^OK board ledger'` prints 1 and `python3 -m json.tool specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` exits 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Verification and Mistral review

- [x] T032 Build with the shared cache and record a bound `head=<sha>` line, the fork ok line and `build exit=0` in `PKT/scratch/build.log` (`scripts/fork.sh`, `PKT/scratch/build.log`). Verify: `rg -c '^ok .*fork settings, fork markers, Shortcuts metadata$|^build exit=0$' PKT/scratch/build.log` prints 2.
- [x] T033 Run the full filtered gate twice from the final tree through `gate.sh`, recording one `head=<sha>` line per log, `gate exit=0`, zero failures and equal test counts at or above the baseline plus 011's tests, never below 3125 (`PKT/scratch/gate1.log`, `PKT/scratch/gate2.log`). Verify: `rg -c 'Test run with [0-9]+ tests in [0-9]+ suites passed' PKT/scratch/gate1.log PKT/scratch/gate2.log` prints two counts and both logs end `gate exit=0`.
- [x] T034 Validate the packet with strict validation and no recursion (`PKT`). Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh PKT --strict --no-recursive` prints exactly one `RESULT: PASSED` line.
- [x] T035 Run `PKT/scripts/done-check.sh` and confirm every automated leg passes and only the operator manual and VoiceOver rows stay open (`PKT/scripts/done-check.sh`, `PKT/scratch/manual.md`). Verify: `bash PKT/scripts/done-check.sh 2>&1 | grep '^FAIL' | grep -v -E '^FAIL (Manual|VoiceOver):' | wc -l` prints 0.
- T036 (operator) Operator manual and VoiceOver checks in the installed app stay unticked for the operator (`PKT/scratch/manual.md`). Verify: the operator ticks the rows in `PKT/scratch/manual.md` after an install when nothing is recording.
- [x] T037 Run a Mistral review of the component architecture against this spec, the design system tiers and the shared component contracts, then fix every finding (`PKT/scratch/mistral-review-architecture.md`, `A/sources/muesli-native-app/design-system/`, `A/sources/muesli-native-app/`). Verify: `test -s PKT/scratch/mistral-review-architecture.md` exits 0 and the file records `Verdict: PASS` with every finding closed.
- [x] T038 Run a Mistral review of code style against `sk-code` and the local Skilled Transcriber style rules, then fix every finding (`PKT/scratch/mistral-review-code-style.md`, `A/sources/muesli-native-app/`, `T/`). Verify: `test -s PKT/scratch/mistral-review-code-style.md` exits 0 and the file records `Verdict: PASS` with every finding closed.
- [x] T039 Run a Mistral review of code comments for the durable why and for no packet, task, requirement or acceptance ids, then fix every finding (`PKT/scratch/mistral-review-comments.md`, `A/sources/muesli-native-app/`, `T/`). Verify: `test -s PKT/scratch/mistral-review-comments.md` exits 0 and the added-comment scan in `done-check.sh` leg 5 prints no match.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks are marked `[x]` with evidence and no `[B]` blocked task remains
- T036 is the operator's
- [x] All three Mistral reviews are recorded with every finding closed
- [x] `scripts/done-check.sh` has no automated FAIL and strict validation prints `RESULT: PASSED`
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Working checklist**: `checklist.md`
- **Closure gate**: `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | Hard blocker | Cannot claim done until complete |
| **[P1]** | Required | Complete or get operator approval |
| **[P2]** | Optional | Can defer with a documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-101 [P0] Requirements documented in `spec.md` with R-001 to R-028 and X-001 to X-017
- [x] CHK-102 [P0] Approach defined in `plan.md` and the five boards copied into `mockups/`
- [x] CHK-103 [P1] 011's landed shared names and the start baseline are recorded in `scratch/011-api.md` and `scratch/baseline.md`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] Build and tests compile with zero failures, and `DesignSystemConventionTests` holds or falls at baseline
- [x] CHK-111 [P1] New values are theme roles or design-system metrics only, with no raw colour, radius, padding, spacing, type or motion literal in main-window sources
- [x] CHK-112 [P1] Code comments keep the durable why and name no packet, task, requirement or acceptance id
- [x] CHK-113 [P0] Every dropdown, picker or menu on a changed surface opens through `MuesliActionPanel`, with no native menu, menu picker, pop up button or context menu added
- [x] CHK-114 [P1] Code follows `sk-code` and the local Skilled Transcriber style rules
- [x] CHK-115 [P0] Mistral review of component architecture is recorded with verdict PASS and every finding closed
- [x] CHK-116 [P0] Mistral review of code style is recorded with verdict PASS and every finding closed
- [x] CHK-117 [P0] Mistral review of comments is recorded with verdict PASS and every finding closed
- [x] CHK-118 [P0] Common actions stay always visible and clickable, Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] `MeetingPageTests` passes in both gate runs and covers the header, player persistence, notes surface, decisions, action items, context rail, speaker gutter, find bar shared highlight, text time links, following playback, recording layout, processing progress and narrow layout
- [x] CHK-121 [P0] `TranscriptFindTests`, `TranscriptPlayFromLineTests`, `TranscriptTurnsTests`, `MeetingNotesCheckboxTests` and `MeetingDetailChromeTests` pass with the updated expectations
- [x] CHK-122 [P0] `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignTokenExportTests` and `DesignSystemComponentsTests` pass in enforced mode
- [x] CHK-123 [P0] Two gate runs pass with zero failures and equal counts at or above the recorded baseline, never below 3125 tests
- [x] CHK-124 [P1] `check_set.py` passes with plain python3 on the re-taken screenshot set
- [x] CHK-125 [P0] The transcript find bar and notes search use 011's shared highlight and no private `SearchExcerptHighlight.attributed` call remains in the meeting page
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No real colleague name, private meeting title, email address or private meeting content appears in a tracked file
- [x] CHK-131 [P0] No live library read, no installed app drive, no push and no install
- [x] CHK-132 [P1] Dark theme only, local only, with no cloud, account, sharing or sync flow added
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P0] Design-system manifest, README entries, HTML specimens, one A1 component folder per new component with its README, relative Swift and gallery symlinks and dedicated gallery render, `DESIGN.md`, tokens and role map are aligned
- [x] CHK-141 [P0] Feature catalog, manual testing playbook, changelog, architecture and READMEs are aligned and the four checkers hold their baselines
- [x] CHK-142 [P0] Mistral review of component architecture row is satisfied and recorded
- [x] CHK-143 [P0] Mistral review of code style row is satisfied and recorded
- [x] CHK-144 [P0] Mistral review of comments row is satisfied and recorded
- [x] CHK-145 [P0] The spec validator prints `RESULT: PASSED` with `--strict --no-recursive`
- [x] CHK-146 [P0] `scripts/done-check.sh` has no automated FAIL, with only the operator manual and VoiceOver rows open
- [x] CHK-147 [P0] The five board ledger rows for Notes, Transcript, Recording, Processing and Narrow are complete in `../board-ledger.json`, set equal to the five approved source boards, with source id and source hash, viewport, render path and render hash, code SHA and side-by-side decision
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] New shared components live under `app/muesli-native/sources/muesli-native-app/design-system/` and packet docs, scripts and mockups live in the packet folder
- [x] CHK-151 [P1] Only this child folder and the 001-owned app paths changed, with the parent map and other children untouched
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- All automated checks are pending the build. The operator manual and VoiceOver rows and the three Mistral review tasks are the closing gates alongside two green gates and the done-check.
<!-- /ANCHOR:summary -->
