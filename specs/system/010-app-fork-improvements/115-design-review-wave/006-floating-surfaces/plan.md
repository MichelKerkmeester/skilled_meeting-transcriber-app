---
title: "Implementation Plan: Phase 006: floating surfaces"
description: "How the floating surfaces child lands: the shared call notice and notice copy, the Meeting now overlay with named capture modes and responsive wrapping, the notch review and preview, the recording indicator rows, the Quill answer footer and sizing, the Vidshot pill states, the seven design-system components and pages, docs, renders, build, two gates, Mistral review and done-check."
trigger_phrases:
  - "floating surfaces plan"
  - "call notice plan"
  - "meeting now overlay plan"
  - "vidshot pill plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 006: floating surfaces

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 6, SwiftUI and AppKit, Swift Testing |
| **Package** | `app/native`, targets `TranscriberCore` and `TranscriberApp` |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`, run twice by `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` with the shared build cache |
| **Clone** | This clone on branch `design-006`, from the design wave base `bb70798c` |
| **Build order** | Child 011 lands first as a tested foundation commit, then children 001 to 010 build in parallel from that commit. Child 006 consumes that commit, the shared design-system foundation and the A1 component folder layout, and does not duplicate them |
| **Baseline** | The last recorded tree gate is 3210 tests in 295 suites. The build lane records its own baseline line in `scratch/baseline.log` before the first edit |

### Overview

The audit finds six floating surfaces share too little: three call notices draw their own AppKit cards, the Meeting now overlay encodes capture in icon-only segments, the notch instruction review copy hides the decision, the style picker lays cards in a grid, the Quill footer hides a destructive context reset behind a pencil glyph and the Vidshot pill hides a destructive discard behind a cross. The plan moves each surface onto one shared component built from the existing design-system atoms and molecules, adds the missing pure behaviour models for the copy, state, sizing and focus rules, updates the seven manifest entries, A1 component folders, relative Swift and gallery symlinks and dedicated gallery renders, re-takes the 16 affected renders, checks them side by side against the six approved boards, writes its six board rows into `../board-ledger.json`, keeps common actions always visible and clickable with Command-K as the power path and closes through the two gates and the done-check.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- Parent 115 validates with `RESULT: PASSED`, and the six approved boards, `AUDIT.md` and `DESIGN-NOTES.md` are read.
- Child 011 has landed the shared design-system foundation, including `app/design-system/DESIGN.md`, the A1 component folder layout and the extended `DesignSystemCatalogTests`, or the build lane rebases on the 011 landing commit before the first edit.
- The baseline gate output and screenshot head are captured in `scratch/baseline.log`.
- The affected source files and tests are read before the first edit.

### Definition of Done

- Build log with the fork `ok` line and `build exit=0` under a bound head.
- Two gate runs with zero failures, equal counts and a count at or above the recorded baseline, with the new and changed floating suites passing.
- All 16 affected screens and the seven dedicated component gallery renders are re-taken, `check_set.py` passes with plain `python3`, and a side-by-side comparison against each of the six approved boards is recorded in `scratch/board-comparison.md`.
- The seven components have A1 component folders `app/design-system/components/<name>/README.md` with relative symlinks with Git mode 120000 to their implementing Swift files and dedicated gallery PNGs, and `components.json` pages point at those folders.
- This child's six board rows for Signal, Meeting, Review, Vidshot, Answer and Indicator are complete in `../board-ledger.json`, set equal to the approved boards in `builds/audit-floating`, with source and render hashes, exact viewports, bound code SHA, Pass side-by-side decisions and fixes covering R1 to R36.
- Common actions are always visible and clickable on every floating surface, Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing.
- The four checkers keep their baselines, `validate.sh --strict --no-recursive` prints `RESULT: PASSED`, and `scripts/done-check.sh` fails only on Manual and VoiceOver rows tied to the installed app.
- The Mistral review of component architecture, code style and comments is recorded in `scratch/review.md` with every finding resolved.
- All commits are local on `design-006`, at least four across code, docs and renders, each with a body and the child Spec trailer `Spec: system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces`, with no attribution lines, no `--no-verify` and no push.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Shared models and views

- **Call notice.** New `TranscriberCallNotice` and `TranscriberCallNoticeLogic` in `design-system/organisms/call-notice.swift` own the countdown, undo and advisory notice copy, strip state, close visibility, remaining-time label and action placement. `MeetingNotificationController` keeps its panel host, frame clamping, hover pause, auto-dismiss deadline, announcements and Escape-free behaviour, and renders the card content through the shared view. `MeetingCountdownNoticeState` and `MeetingPostStopUndoNotice` keep their tested pure rules and gain the board copy, singular second, remaining-time label and notice kind. `controller.swift` passes the signal-lost and scheduled-end copy and returns focus after the undo notice retires.
- **Meeting now overlay.** `MeetingNowOverlay` composes one ordered card: status line, title, platform or no-link line, avatar stack and names, divider, capture block and action group. `MeetingNowLogic` gains the status line, source explanation, no-link presentation and action fit rules. `MeetingCaptureModeSwitch` gains a `style` axis with `icon` and `named`. The `named` style draws visible Live meeting and In person labels at 132 and 112 points wide and 26 points high. The narrow layout places the capture block before the join action. Escape first closes an open `TranscriberActionPanel` and otherwise dismisses only the overlay window.
- **Notch instruction.** New `NotchInstructionLogic` owns the working and review copy, state transition and focus handoff rules. `NotchLiveInstructionView` draws the approved Review board layout, the textSecondary spinner, the latest operation summary and the quiet collapse control. `NotchInstructionPreview` moves the state trigger to `TranscriberActionPanel` with the "Preview state" label, keeps the sample-only caption and lets the stage shrink before losing the caption or Done.
- **Recording indicator style picker.** `RecordingIndicatorStylePicker` becomes three radio rows with shared column headers. New `RecordingIndicatorStyleLogic` owns the row labels, descriptions and preview pairs. `RecordingIndicatorPreview` draws token-only dark preview fields and keeps the Classic and Minimal recording previews even where they match.
- **Quill answer panel.** `QuillAssistantView` and `QuillAssistantLayout` keep their measured content sizing and gain the visible New conversation label, the footer grouping and the board gaps. Long answers stay in the scroll view while the footer remains fixed and reachable.
- **Vidshot pill.** New `FeedbackCapturePillLogic` presents each `FeedbackCapturePillState` as status, detail, action list and tone. `FeedbackCapturePillView` draws the approved failure capsule, the enabled Copy primary action, the visually separated ready actions, the confirmed dead-microphone text cue and the labelled discard control.
- **Design system.** `components.json` registers Call notice, Capture mode switch, Meeting now overlay, Notch instruction, Quill answer panel, Recording indicator style picker and Vidshot pill with their tiers, Swift types, target-relative `file`, axes, slots, models, README anchors, HTML ids, extensionless dedicated gallery stems and `page` set to `components/<name>/README.md`. Each component gets an A1 folder `app/design-system/components/<name>/` holding its five-heading `README.md`, relative symlinks with Git mode 120000 to its implementing Swift files and its dedicated gallery PNG under `app/assets/screenshots/components/dark/`, a dedicated gallery render and PNG, a README entry, an HTML anchor and specimen, and named open-source references. `app/design-system/DESIGN.md` receives the floating surface sections and the existing token role map for all six boards. The `Notice` page `components/notice/README.md` gains a usage pointer to Call notice. No page-local copy duplicates a shared component.
- **Board ledger.** The build writes this child's six board rows for Signal, Meeting, Review, Vidshot, Answer and Indicator into `../board-ledger.json` in the `boards` list with `child` `006-floating-surfaces`, source id and SHA-256 hash, exact viewports, region, fixture, state, route, owner, test, render path under `app/assets/screenshots/screens/dark/` and render hash, bound `code_sha`, Pass `side_by_side` decision and `fixes` covering R1 to R36, preserving the other children's rows.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. Setup: read the 011 landing and the six boards, capture the baseline in `scratch/baseline.log`, add `FloatingSurfacesTests` and its failing pure tests, and update the existing test registrations in `scripts/fork.sh`.
2. Implementation: build the shared call notice and notice copy, the Meeting now overlay and named capture switch, the notch review and preview, the recording indicator rows, the Quill footer and sizing, the Vidshot pill states, the seven design-system entries, A1 component folders, relative symlinks and dedicated gallery renders, `DESIGN.md` sections and the product docs, keeping common actions visible and clickable with Command-K as the power path.
3. Verification: re-render the 16 screens and seven dedicated component gallery pictures, record the side-by-side board comparison, write the six board rows into `../board-ledger.json`, run the build, two gates, four checkers and strict validator, complete the Mistral review of component architecture, code style and comments, run `scripts/done-check.sh` and leave only operator manual and VoiceOver rows open.

The ordered work and the verify clause for each task live in `tasks.md`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

New `FloatingSurfacesTests` in `app/native/tests/transcriber-tests/floating-surfaces-tests.swift` covers the cross-surface copy, state, sizing, focus and boundary rules through pure models and fixture hosts:

- Call notices: `countdownNoticeCopyAndSingularSecond`, `signalLostNoticeCopyAndStopRecording`, `undoNoticeRemainingTime`, final amber state, close visibility and hit space outside the clamped card.
- Meeting now: `meetingNowStatusLineAndSources`, `meetingNowNoLinkVariant`, `meetingNowNarrowOrder`, before and started action position stability, announcement suppression per tick and Escape panel-first layering.
- Notch instruction: `reviewStateLeadsWithReviewNeeded`, `reviewStateGroupsActionsAndGuardsFocus`, working spinner role and latest summary, collapse retention and focus return, `previewStateTriggerLabel` and stage shrink rules.
- Recording indicator: `recordingIndicatorRows` covering column headers, row copy, both previews and selection and focus separation.
- Quill: `quillAnswerFooterAndSizing` covering the visible New conversation label, footer grouping, the 96 to 420 bounds, 16 inset, 10 question gap and 12 footer gap.
- Vidshot: `vidshotFailureCopyAndActions` for retained and lost media, `vidshotReadyCopyEnabled` for fixture and controller wiring, `vidshotDiscardLabelAndPreserveMedia`, `vidshotMicDeadCue` for quiet and dead microphones.
- Cross-cutting: `noSearchHighlightInFloatingSources`, token-only role use and no native dropdown.

Existing suites are extended and registered: `MeetingNotificationControllerTests`, `MeetingNowOverlayLogicTests`, `MeetingNowOverlayLifecycleTests`, `MeetingNowOverlayTimerTests`, `MeetingCaptureModeControlTests`, `NotchIndicatorTests`, `FeedbackCapturePillTests`, `RecordingIndicatorStyleTests` and `QuillAssistantTests`. `FloatingSurfacesTests` and the four existing floating suites that are missing from `TEST_FILTERS` are added to `scripts/fork.sh`, so every changed behaviour runs in both gates. `DesignSystemManifestTests`, `DesignSystemComponentsTests`, `DesignSystemConventionTests`, `DesignSystemCatalogTests` and `DesignTokenExportTests` cover the manifest, the A1 component folders, relative symlinks with Git mode 120000, exact manifest, folder, source and render sets, the convention ratchet and token export. `fork-branding-tests.swift` moves its review copy marker to "Review needed". The screenshot harness renders the 16 floating shots, the six approved board states and one dedicated gallery picture per new or changed component, and `scripts/done-check.sh` binds the render, build and gate logs to the code head and verifies the A1 folders, dedicated galleries, common actions and the six board ledger rows.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- Child 011: `app/design-system/DESIGN.md` and the shared design-system token and component conventions. Child 006 updates only the sections it touches.
- Parent 115: the phase map, call-site ledger, cross-cutting rules including CC-13 board ledger and CC-14 common actions, and the wave `board-ledger.json`.
- Existing shared components: `TranscriberButtonStyle`, `TranscriberIcon`, `TranscriberIconButtonStyle`, `TranscriberDivider`, `TranscriberCard`, `TranscriberKeyCap`, `TranscriberAvatarStack`, `TranscriberSegmentedControl`, `TranscriberMenuTrigger`, `TranscriberActionPanel` and the `TranscriberNotice` surface roles.
- Existing controllers: `MeetingNotificationController`, `MeetingNowOverlay` hosting in `controller.swift`, `NotchIndicatorController`, `FloatingIndicatorController` and `FeedbackCaptureController`.
- Existing render harness: `ScreenshotReferenceRenderTests`, `NoticeCatalog`, the screenshot indexes and `build_index.py`.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is pushed or installed. Every change is a local commit on branch `design-006` with the packet Spec trailer. Reverting the child commits restores the prior notice, overlay, notch, picker, Quill and pill code and the prior docs, removes the seven A1 component folders and dedicated component gallery renders and removes this child's six rows from `../board-ledger.json` while leaving other children's rows intact. No database schema or stored preference migrates, so a revert keeps user settings and recordings intact. Re-taken screenshots revert with their commit, and the screenshot index and contact sheet can be rebuilt from the reverted render manifest.
<!-- /ANCHOR:rollback -->
