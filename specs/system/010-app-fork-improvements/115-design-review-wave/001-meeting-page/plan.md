---
title: "Implementation Plan: Phase 001: meeting page"
description: "How the approved meeting page lands: consume 011's shared highlight and components, add the meeting page's shared design-system pieces, rebuild Notes, Transcript, Recording, Processing and Narrow, remove the old meetings column, update design-system and product docs, re-render the five boards at their authored sizes and close on two gates and the done-check."
trigger_phrases:
  - "meeting page redesign plan"
  - "meeting page components plan"
  - "meeting transcript gutter plan"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 001: meeting page

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 6, SwiftUI and AppKit, Swift Testing |
| **Package** | `app/native`, targets `TranscriberCore` and `TranscriberApp` |
| **Design system** | `app/design-system`, `app/native/sources/native-app/design-system` and `app/design-system/DESIGN.md` created by 011 |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`, run twice through `gate.sh` with the shared cache |
| **Branch** | `design-001`, built in its own lane after 011-component-library-and-search-highlight lands |
| **Sources** | `mockups/project/*.dc.html`, `mockups/DESIGN-NOTES.md` and the five approved board PNGs under `/Users/michelkerkmeester/transcriber-recovery/proposals/astra-2026-12-19/meeting/png/` |

### Overview

Build the five approved meeting boards as one page. First read 011's landed shared search highlight, match count style, tokens and `DESIGN.md`, then add the meeting page's shared design-system components (`TranscriberTimeLink`, `TranscriberDecisionRow`, `TranscriberActionItemRow`, `TranscriberTranscriptTurn`, `TranscriberRecordingBar`, `TranscriberContextRail` and the `TranscriberNotice` progress banner) and `MeetingPageMetrics`. Then rebuild `MeetingDetailView` and `MeetingNotesView`, adopt the shared highlight, remove this page's private tinting and the old date meetings column, and update the docs. Finally re-render the five boards at 1440 by 900 and 740 by 900, record the side-by-side check, build, run the gate twice, run the checkers and close every automated done-check leg before the Mistral review closes the task list.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- [ ] `mockups/project/*.dc.html`, `mockups/canvas.json` and `mockups/DESIGN-NOTES.md` match the five approved boards
- [ ] 011 has landed `app/design-system/DESIGN.md`, the shared search highlight component and token, `TranscriberMatchCount`, chart roles and its tests, and its names are recorded in `scratch/011-api.md`
- [ ] Gate baseline tests and the four checker outputs are recorded before the first edit
- [ ] The five board PNGs are readable for the side-by-side check

### Definition of Done

- [ ] Every mockup requirement R-001 to R-028 and cross-cutting requirement X-001 to X-017 is met and proven
- [ ] The approved-size renders at 1440 by 900 and 740 by 900 exist and `scratch/side-by-side.md` records each board comparison with the render path and result
- [ ] The five board ledger rows for Notes, Transcript, Recording, Processing and Narrow are complete in `../board-ledger.json`, set equal to the five approved source boards, with source id and source hash, viewport, render path and render hash, code SHA and side-by-side decision
- [ ] Common actions stay always visible and clickable, Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing
- [ ] Build prints its ok line and `build exit=0` under a bound head
- [ ] Two gate runs print zero failures, equal counts at or above the recorded baseline (never below 3125 tests) and include `MeetingPageTests`
- [ ] `check_set.py` prints `RESULT: PASS` with plain `python3` and the four checkers hold their baselines
- [ ] `bash specs/system/010-app-fork-improvements/115-design-review-wave/001-meeting-page/scripts/done-check.sh` prints no automated FAIL, and only operator manual and VoiceOver rows stay open
- [ ] `validate.sh` with `--strict --no-recursive` prints `RESULT: PASSED`
- [ ] The Mistral reviews of component architecture, code style and comments are recorded and their findings are closed
- [ ] Operator manual and VoiceOver rows stay unticked for the operator
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

Tiered design-system components over pure presentation models, composed by `MeetingDetailView` and `MeetingNotesView`. Every shared visual pattern is one component in the design system. Views hold no raw literals, and the shared search highlight is consumed from 011 rather than reimplemented.

### Key Components

- **Page frame and header**: `MeetingDetailView` composes `TranscriberPathBar`, the 104 point meeting header with title, metadata, folder chip and `TranscriberAvatarStack` with `TranscriberPersonCard`, the inset `TranscriberCard` player with `TranscriberPlayerControls`, `TranscriberUnderlineTabs`, the body and `TranscriberActionBar`. `MeetingDetailView` stops drawing the old meetings column and `meetings-view.swift` stops composing `MeetingsColumn`.
- **Notes surface**: `MeetingNotesView` reads stored markdown and draws the 720 point reading column, `TranscriberDecisionRow` for decisions and `TranscriberActionItemRow` for action items, with `TranscriberTimeLink` for every source time and the 011 shared highlight for the notes search target.
- **Transcript**: `TranscriberTranscriptTurn` draws one speaker gutter turn, shared by the finished transcript, the live transcript and the search match state. Pure helpers compute find matches, visible speaker filter, match count wording, time offsets and the following playback state.
- **Context rail**: `TranscriberContextRail` is the tier 2 Root and `ContextRailModel` computes the sorted talk-time rows with scaled meters, active chapter by playback time, and the In folder related meetings list.
- **Recording**: `TranscriberRecordingBar` draws the live state row, `TranscriberSegmentedControl` chooses the layout, `TranscriberPaneHeader` labels the My notes and Live transcript panes, and the notes editor keeps its caret while live turns stream.
- **Processing**: `TranscriberNotice` in its progress banner presentation draws the title, detail, Back to meetings action and three status rows. A pure progress model turns the local engine's reported processed audio seconds into a determinate fraction or an indeterminate state, and never fabricates a count.
- **Search highlight**: 011's shared component and theme token own match colour, weight, background, case and diacritic rules and match count style. This child deletes `SearchExcerptHighlight.attributed` from `meeting-detail-view.swift` and the whole-block search tint in `meeting-notes-view.swift`, while citation, playback and selection states keep their own roles.

### Data Flow

`MeetingRecord` supplies title, start time, duration, folder and people to the header and rail. Stored notes markdown flows into the notes parser, which feeds prose blocks, `TranscriberDecisionRow` with parsed source times, and `TranscriberActionItemRow` with checkbox state and owner or due metadata when present. Source-time activation asks the page to switch to Transcript, locate the turn by clock time and seek `MeetingPlaybackModel`. Transcript find uses 011's matching rules and `TranscriberMatchCount` wording, while playback time drives the active turn, active chapter and following scroll. Recording state and local transcription progress drive the recording bar, live turns and processing banner from reported engine values only.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`, which owns every Setup, Implementation and Verification checkbox and task state.

1. **Setup and shared foundation**: read the five boards and 011's landed API, record the baseline gate count and checker outputs, then build `TranscriberTimeLink`, `TranscriberDecisionRow`, `TranscriberActionItemRow`, `TranscriberTranscriptTurn`, `TranscriberRecordingBar`, `TranscriberContextRail`, the `TranscriberNotice` progress banner and `MeetingPageMetrics` with tests and tokens.
2. **Implementation**: rebuild the meeting page frame, header, player card, tabs, reading notes, context rail, speaker gutter transcript, find bar, following playback, recording chooser and split panes, processing progress banner and narrow layout. Adopt 011's highlight, delete private tinting and remove the old meetings column and its tests.
3. **Design system, docs and renders**: update the manifest, README entries, HTML specimens, one A1 component folder per new component with its README, relative Swift and gallery symlinks and dedicated gallery render, `DESIGN.md`, tokens export, role map, feature catalog, playbook, changelog, architecture and READMEs. Add the approved-size render shots, record the side-by-side check and write the five board ledger rows, then build, gate twice, run the checkers, run the done-check, validate and complete the Mistral review tasks.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Gutter layout, talk-time order and scale, chapter selection, related meeting fallback, action item parse and toggle, find match and count, following state, recording layout fallback, honest processing progress and narrow breakpoints in `MeetingPageTests` and existing transcript and notes suites | Swift Testing in the filtered gate |
| Design system | Manifest parity, catalog pictures, token export, manifest enforcement, raw-literal ratchet and the new component models | `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignTokenExportTests`, `DesignSystemConventionTests`, `DesignSystemComponentsTests` |
| Visual | Approved-size renders at 1440 by 900 for Notes, Transcript, Recording and Processing and 740 by 900 for Narrow, plus updated standard-size shots, `check_set.py` and the side-by-side record against the five board PNGs | `ScreenshotReferenceRenderTests` with `TRANSCRIBER_SCREENSHOT_RENDER=1` and a synthetic `CFFIXED_USER_HOME` |
| Build and gate | Fork build with the ok line, then two full filtered gate runs at equal counts and zero failures | `scripts/fork.sh build` and `gate.sh` |
| Docs | Catalog anchors, playbook scenarios, convention checker and README image checker at baseline, plus packet validation | The four checkers under `app/fork/conversion/` and `validate.sh --strict --no-recursive` |
| Manual | Running app checks in the installed build | Operator only, recorded in `scratch/manual.md`, never ticked by this worker |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| 011-component-library-and-search-highlight | Internal, build order | Yellow until built | The page waits for the shared search highlight, `TranscriberMatchCount`, chart roles and `DESIGN.md`, and uses their landed names |
| 112 shared components and `TranscriberListRow`, `TranscriberPathBar`, `TranscriberAvatarStack`, `TranscriberPersonCard` | Internal, landed | Green at parent head | The page consumes their API and updates docs only where usage or slots change |
| `app/design-system` manifest, catalog and token tests | Internal, enforced | Green | New components and tokens must land with manifest entries, pages and exported tokens or the gate fails |
| Screenshot harness and `scripts/check_set.py` with Pillow in user site | Local, present | Green | Approved-size renders and the set check depend on it |
| SwiftPM package cache and `gate.sh` queue | Local | Green | Build and the two gate runs share the cache and queue and never run beside a render |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: the approved meeting page is rejected, or a later child needs the old meetings column route restored, or the review finds a regression the build cannot fix inside the packet.
- **Procedure**: this work is local to the build lane and never pushed or installed. Revert the packet's code and docs commits on the lane branch with `git revert`, restore `meetings-column.swift` and its tests from the revert, and keep no data schema or user data migration because the packet adds none. The only stored values are existing notes, meeting, speaker and folder records, which are untouched.
<!-- /ANCHOR:rollback -->
