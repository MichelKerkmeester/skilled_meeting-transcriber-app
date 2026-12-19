---
title: "Tasks: Phase 006: floating surfaces"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "floating surfaces tasks"
  - "call notice tasks"
  - "meeting now overlay tasks"
  - "vidshot pill tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 006: floating surfaces

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed, with evidence named on the line |
| `[P]` | Parallelizable |
| `[O]` | The operator's, in the installed app |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`A` is `app/muesli-native/sources/muesli-native-app`, `T` is `app/muesli-native/tests/muesli-tests` and `DS` is `app/design-system`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [ ] T001 Read the six approved boards, `AUDIT.md`, `DESIGN-NOTES.md`, the 16 current renders and the parent 115 ledger, and confirm child 011 landed the shared foundation including `DS/DESIGN.md` (`specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/spec.md`). Verify: `test -s app/design-system/DESIGN.md && test -s /Users/michelkerkmeester/muesli-recovery/builds/audit-floating/AUDIT.md` exits 0.
- [ ] T002 Capture the pre-change gate count, checker outputs and screenshot head in `scratch/baseline.log` with `head=`, `gate_tests=` and `gate_suites=`, `catalog_violations=`, `playbook_violations=`, `convention_violations=` and `readme_images=` lines, expecting the recorded 3210 tests in 295 suites and the catalog 40 baseline when the tree is unchanged (`specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/scratch/baseline.log`). Verify: `rg -c '^(head=[0-9a-f]{40}|gate_tests=[0-9]+ gate_suites=[0-9]+|catalog_violations=[0-9]+)$' specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/scratch/baseline.log` prints 3.
- [ ] T003 Create `FloatingSurfacesTests` with the pure copy, focus, sizing and no-highlight tests named in `plan.md`, and register it with `NotchIndicatorTests`, `FeedbackCapturePillTests`, `RecordingIndicatorStyleTests` and `QuillAssistantTests` in `scripts/fork.sh` (`T/floating-surfaces-tests.swift`, `scripts/fork.sh`). Verify: `rg -n 'FloatingSurfacesTests|NotchIndicatorTests|FeedbackCapturePillTests|RecordingIndicatorStyleTests|QuillAssistantTests' scripts/fork.sh` prints 5 lines.
- [ ] T004 Add the failing tests for the approved board copy and layout constants in the new suite and the existing floating suites before changing the views (`T/floating-surfaces-tests.swift`, `T/meeting-notification-controller-tests.swift`, `T/meeting-now-overlay-tests.swift`, `T/recording-indicator-style-tests.swift`, `T/feedback-capture-pill-tests.swift`, `T/quill-assistant-tests.swift`). Verify: `swift test --package-path app/muesli-native --filter FloatingSurfacesTests` runs the new suite and reports the expected initial failures.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

### Call notices

- [ ] T005 Add the shared `MuesliCallNotice` view and `MuesliCallNoticeLogic` model with the approved Signal card anatomy, countdown strip, remaining-time label, close rules and existing role colours (`A/design-system/organisms/muesli-call-notice.swift`). Verify: `rg -n 'struct MuesliCallNotice|enum MuesliCallNoticeLogic' app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-call-notice.swift` prints 2 lines.
- [ ] T006 Rework the countdown, undo and signal-lost state and copy: "Recording stops in 10 seconds", "The call ended. Keep recording to continue.", "1 second" singular with reserved width, amber final state, "Meeting signal lost", "Recording continues even if this notice closes.", "Stop recording", remaining Undo time and announcement wording, and update the old "Stop transcribing" comment in the builder (`A/meeting-notification-controller.swift`, `A/muesli-controller.swift`). Verify: `rg -n 'Recording stops in|The call ended\. Keep recording to continue\.|Meeting signal lost|Recording continues even if this notice closes\.|Stop recording' app/muesli-native/sources/muesli-native-app/meeting-notification-controller.swift app/muesli-native/sources/muesli-native-app/muesli-controller.swift` finds every required string.
- [ ] T007 Present the countdown, undo and advisory notices through `MuesliCallNotice` inside the `MeetingNotificationController` panel host, keeping frame clamping, hover pause, auto-dismiss, close only on advisory notices, hit space outside the clamped card, focus return on retirement and Escape-free behaviour (`A/meeting-notification-controller.swift`). Verify: `rg -n 'MuesliCallNotice' app/muesli-native/sources/muesli-native-app/meeting-notification-controller.swift` prints the card builder use and `swift test --package-path app/muesli-native --filter MeetingNotificationControllerTests` passes.
- [ ] T008 Update the notice tests for the new copy, singular second, final amber style, signal-lost action and close rules, undo remaining label, focus return and clamped hit space (`T/meeting-notification-controller-tests.swift`, `T/floating-surfaces-tests.swift`). Verify: `swift test --package-path app/muesli-native --filter 'MeetingNotificationControllerTests|FloatingSurfacesTests'` passes with zero failures.

### Meeting now overlay

- [ ] T009 Add `MeetingCaptureModeSwitch.Style` with `icon` and `named`, the named live and in-person segments at 132 and 112 points wide and 26 points high, and the source explanation helpers "Records call audio and your microphone.", "Records your microphone only." and "Microphone only." (`A/meeting-capture-mode-control.swift`, `A/meeting-now-overlay-logic.swift`). Verify: `swift test --package-path app/muesli-native --filter MeetingCaptureModeControlTests` passes and lists the named style cases.
- [ ] T010 Rebuild the Meeting now card to the approved board: 472 point width, 28 point inset, 24 point clearance, one stable status line with time range on the right, title, platform or no-link line, avatar stack with names, divider, Capture block with the named switch and explanation above the actions, then Join & transcribe split, Snooze 1 min and Dismiss esc with the title-only VoiceOver entry and no automatic focus on a recording action (`A/meeting-now-overlay-view.swift`, `A/meeting-now-overlay-logic.swift`). Verify: `swift test --package-path app/muesli-native --filter 'MeetingNowOverlayLogicTests|MeetingNowOverlayLifecycleTests|MeetingNowOverlayTimerTests'` passes.
- [ ] T011 Add the no-link variant: "No meeting link" beside the time, explicit "In person" and "Microphone only.", single "Transcribe only" action, no platform row, no chevron menu and no Live meeting segment (`A/meeting-now-overlay-view.swift`, `A/meeting-now-overlay-logic.swift`). Verify: `swift test --package-path app/muesli-native --filter FloatingSurfacesTests` passes the `meetingNowNoLinkVariant` test.
- [ ] T012 Implement measured action wrapping and stable action positions across the start boundary, placing the named capture block before the join decision at narrow width and preserving the 24 point clearance and full title and attendee names at 520 points wide (`A/meeting-now-overlay-view.swift`). Verify: `swift test --package-path app/muesli-native --filter FloatingSurfacesTests` passes the `meetingNowNarrowOrder` and `meetingNowStatusLineAndSources` tests.
- [ ] T013 Keep Escape local to the overlay window and close an open `MuesliActionPanel` before dismissing the overlay, and suppress repeated accessibility announcements on countdown ticks (`A/meeting-now-overlay-view.swift`, `A/meeting-now-overlay-logic.swift`). Verify: `swift test --package-path app/muesli-native --filter 'MeetingNowOverlayLifecycleTests|FloatingSurfacesTests'` passes the Escape and announcement tests.
- [ ] T014 Extend Meeting now tests for status line, capture labels and sources, no-link copy, narrow order, action fit and start transition (`T/meeting-now-overlay-tests.swift`, `T/meeting-capture-mode-control-tests.swift`, `T/floating-surfaces-tests.swift`). Verify: `swift test --package-path app/muesli-native --filter 'MeetingNowOverlayLogicTests|MeetingNowOverlayLifecycleTests|MeetingNowOverlayTimerTests|MeetingCaptureModeControlTests|FloatingSurfacesTests'` passes.

### Notch instruction and preview

- [ ] T015 Add `NotchInstructionLogic` for the working and review copy, state transition and focus rules, then rework `NotchLiveInstructionView` to lead with "Review needed", give Review in app the sole primary action, group Dismiss and Review in app on one baseline, raise the spinner to textSecondary, show the latest safe operation summary, pin Cancel through updates and use a quiet collapse button with a visible focus ring (`A/notch-instruction-logic.swift`, `A/notch-indicator-controller.swift`). Verify: `swift test --package-path app/muesli-native --filter 'NotchIndicatorTests|FloatingSurfacesTests'` passes the review and working tests.
- [ ] T016 Guard the Working to review transition so a pending Space press at the former Cancel position cannot dismiss the result, and move focus to Review in app, keep the instruction through collapse and return focus to the collapse trigger (`A/notch-indicator-controller.swift`, `A/notch-instruction-logic.swift`). Verify: `swift test --package-path app/muesli-native --filter FloatingSurfacesTests` passes `reviewStateGroupsActionsAndGuardsFocus`.
- [ ] T017 Update `NotchInstructionPreview` to label the trigger "Preview state", open the four states in `MuesliActionPanel` with the current state checked, keep the sample-only explanation visible, preserve the top anchor and the Selected text stage and let the stage shrink on a short display before the caption or Done is lost (`A/notch-instruction-preview.swift`). Verify: `swift test --package-path app/muesli-native --filter FloatingSurfacesTests` passes `previewStateTriggerLabel` and the stage sizing test.
- [ ] T018 Update the branding marker and notch tests for the new review copy, focus handoff, collapse focus return, spinner role and preview trigger (`T/fork-branding-tests.swift`, `T/notch-indicator-tests.swift`, `T/floating-surfaces-tests.swift`). Verify: `rg -n 'Your attention is needed' app/muesli-native/sources app/muesli-native/tests` prints nothing and the notch suites pass.

### Recording indicator style picker

- [ ] T019 Add `RecordingIndicatorStyleLogic` for the three row models, descriptions and preview pairs, and rebuild `RecordingIndicatorStylePicker` as three full-width radio rows with one shared Style, At rest and Recording header row, dark token-only preview fields, crisp white and recording controls, the 2 point selected border and a separate keyboard focus ring (`A/recording-indicator-style-picker.swift`). Verify: `rg -n 'LazyVGrid' app/muesli-native/sources/muesli-native-app/recording-indicator-style-picker.swift` prints nothing and `swift test --package-path app/muesli-native --filter RecordingIndicatorStyleTests` passes.
- [ ] T020 Extend the style picker tests for the row labels and descriptions, shared headers, both previews kept for Classic and Minimal while recording, row radio selection and distinct focus and selection (`T/recording-indicator-style-tests.swift`, `T/floating-surfaces-tests.swift`). Verify: `swift test --package-path app/muesli-native --filter 'RecordingIndicatorStyleTests|FloatingSurfacesTests'` passes.

### Quill answer panel

- [ ] T021 Rework the Quill answer footer and spacing: visible "New conversation" label with the pencil glyph grouped apart from Follow up, Copy left with inline Copied, 10 point question gap, 12 point footer gap, 16 point inset and 96 to 420 point content bounds with long answers scrolling and the footer staying reachable (`A/quill-assistant-view.swift`, `A/notch-indicator-controller.swift`). Verify: `swift test --package-path app/muesli-native --filter 'QuillAssistantTests|FloatingSurfacesTests'` passes `quillAnswerFooterAndSizing`.
- [ ] T022 Update the Quill answer render fixture to a content-fitted two-line answer with the board copy and measured height, without an imposed empty height (`T/screenshot-reference-render-tests.swift`). Verify: the 52 render fixture uses `QuillAssistantLayout.height` and the Quill sizing test prints heights within 96 and 420.

### Vidshot pill

- [ ] T023 Add `FeedbackCapturePillLogic` and extend `FeedbackCapturePillState` presentation for failure headline and detail, retained versus lost media actions, ready actions and the dead-microphone cue (`A/feedback-capture-pill-logic.swift`, `A/feedback-capture-pill-state.swift`). Verify: `rg -n 'Vidshot saved without transcript|Transcription model isn|Open Vidshot|No microphone signal' app/muesli-native/sources/muesli-native-app/feedback-capture-pill-logic.swift app/muesli-native/sources/muesli-native-app/feedback-capture-pill-state.swift` finds the approved copy.
- [ ] T024 Rebuild `FeedbackCapturePillView` to the approved failure capsule and state layouts: 26 point capsule radius, 18 point amber warning glyph, 13 semibold title, 12 detail, reserved action width, 10 point action gap, visible "Discard" label with "Discard Vidshot and delete this recording" help and accessibility text replacing "Cancel Vidshot", enabled Copy primary with Open secondary, status and action separation, shared focus ring and the confirmed microphone cue (`A/feedback-capture-pill-view.swift`). Verify: `swift test --package-path app/muesli-native --filter 'FeedbackCapturePillTests|FloatingSurfacesTests'` passes the failure, ready, discard and microphone tests.
- [ ] T025 Verify and test that hiding or dismissing the transient pill preserves the capture and only the explicit Discard control marks it for discard, and wire the ready fixture with an enabled copy callback (`A/feedback-capture-controller.swift`, `T/feedback-capture-pill-tests.swift`, `T/screenshot-reference-render-tests.swift`). Verify: `swift test --package-path app/muesli-native --filter FeedbackCapturePillTests` passes `readyCopyCallback` for both anchors and the dismissal test.
- [ ] T026 Extend the pill tests for failure copy retained and lost, ready copy enabled and disabled, focus ring, status spacing, discard labels and quiet versus dead microphone (`T/feedback-capture-pill-tests.swift`, `T/floating-surfaces-tests.swift`). Verify: `swift test --package-path app/muesli-native --filter 'FeedbackCapturePillTests|FloatingSurfacesTests'` passes.

### Design system and docs

- [ ] T027 Register Call notice, Capture mode switch, Meeting now overlay, Notch instruction, Quill answer panel, Recording indicator style picker and Vidshot pill in `components.json`, with their tiers, Swift types, axes, slots, models, README anchors and HTML ids, and point Notice at Call notice for floating call notices (`DS/components.json`). Verify: `rg -c '"name": "(Call notice|Capture mode switch|Meeting now overlay|Notch instruction|Quill answer panel|Recording indicator style picker|Vidshot pill)"' app/design-system/components.json` prints 7.
- [ ] T028 Write the five-heading pages for the seven components and update Notice, then add their README headings and HTML anchors and specimens with open-source reference links: Untitled UI alerts, buttons, modals, toggles and tabs, React Aria ToggleButtonGroup and Dialog, Radix alert dialog, Ark UI segment group and shadcn/ui button (`DS/components/call-notice.md`, `DS/components/capture-mode-switch.md`, `DS/components/meeting-now-overlay.md`, `DS/components/notch-instruction.md`, `DS/components/quill-answer-panel.md`, `DS/components/recording-indicator-style-picker.md`, `DS/components/vidshot-pill.md`, `DS/README.md`, `DS/muesli-design-system.html`). Verify: `swift test --package-path app/muesli-native --filter 'DesignSystemManifestTests|DesignSystemCatalogTests'` passes with zero parity and unlisted findings.
- [ ] T029 Update the `app/design-system/DESIGN.md` sections for tokens, type scale, spacing, radii, motion, component tiers and floating surfaces with the six-board role map and the seven component names, and record that no new colour role was required or add any missing role with its mapping and token export (`DS/DESIGN.md`, `DS/styles/mapping.md`, `DS/tokens/tokens.json`). Verify: `rg -n 'Floating surfaces|Call notice|Vidshot pill|Recording indicator style picker' app/design-system/DESIGN.md` finds the new sections and `DesignTokenExportTests` passes.
- [ ] T030 Keep the convention ratchet at or below baseline: no raw colour, radius, spacing, type or motion literal in changed files, component metrics in named `Metrics` enums and any moved file baseline updated (`app/muesli-native/tests/muesli-tests/design-system-baseline.tsv`, `app/muesli-native/tests/muesli-tests/design-system-convention-tests.swift`). Verify: `python3 -I app/fork/conversion/convention_check.py app` prints `violations=0` and `DesignSystemConventionTests` passes.
- [ ] T031 Update the feature catalog entries and anchors, manual testing playbook scenarios, the "Floating Surfaces" section of the pending changelog and its index, `app/ARCHITECTURE.md` and the test README for the floating surfaces, and re-point any catalog anchor whose symbol line this child moved (`app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md`). Verify: `python3 -I app/fork/conversion/check_catalog_anchors.py --catalog app/feature-catalog --root app --features app/fork/features.tsv` reports violations at or below the recorded 40 baseline, `check_playbook_scenarios.py` prints `violations=0`, `convention_check.py` prints `violations=0` and `check_readme_images.py --root .` prints `RESULT: PASS`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [ ] T032 Re-take the 16 affected renders with the screenshot harness into `app/assets/screenshots/screens/dark/`, refresh `index.md` and `contact-sheet.html`, and check the set (`T/screenshot-reference-render-tests.swift`, `app/assets/screenshots/`). Verify: `python3 specs/system/010-app-fork-improvements/112-merged-meetings-browser/scripts/check_set.py app/assets/screenshots` prints `RESULT: PASS` and the render log records `SCREENSHOT-RENDER wrote` with exit 0.
- [ ] T033 Record the side-by-side comparison of each approved board against its re-rendered screen, naming the render paths and the result for Signal, Meeting, Review, Vidshot, Answer and Indicator plus the findings without a board (`specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/scratch/board-comparison.md`). Verify: `rg -n 'Signal|Meeting|Review|Vidshot|Answer|Indicator' specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/scratch/board-comparison.md` lists all six boards each with a render path and result.
- [ ] T034 Run the Mistral review of the child's component architecture, code style and inline comments, record the scope, verdict and every finding with its resolution, and fix every finding before closing (`specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/scratch/review.md`). Verify: `rg -n 'Architecture|Code style|Comments|Verdict' specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/scratch/review.md` prints the four headings and no unresolved finding line.
- [ ] T035 Build with the shared cache (`scripts/fork.sh build`). Verify: `scratch/build.log` has `head=` bound to the code head, prints the fork `ok` line and `build exit=0`.
- [ ] T036 Run the gate twice from the final tree with `gate.sh`. Verify: `scratch/gate1.log` and `scratch/gate2.log` each end `gate exit=0`, print zero failures, equal counts at or above the recorded baseline and the floating suites passed.
- [ ] T037 Run the four checkers and strict validation on the final tree (`specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/`). Verify: the four checkers keep the baselines in T031 and `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces --strict --no-recursive` prints `RESULT: PASSED`.
- [ ] T038 Run `scripts/done-check.sh` and record its output. Verify: `bash specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/scripts/done-check.sh` prints OK for every automated leg and FAIL only on Manual and VoiceOver rows in `scratch/manual.md`.
- [ ] T039 Write `implementation-summary.md` and reconcile completion metadata across the packet when the work lands, with status, evidence, decisions and the operator rows (`specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/implementation-summary.md`). Verify: `test -s specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/implementation-summary.md` exits 0 and it names the changed files and the verification evidence.
- [ ] T040 [O] Tick the Manual and VoiceOver rows in `scratch/manual.md` in the installed app when nothing is recording: review focus handoff, overlay keyboard Escape and action order, undo focus return, discard and copy states, picker focus ring, preview state panel and VoiceOver labels (`specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/scratch/manual.md`). Verify: `rg -n '^- \[ \] (Manual|VoiceOver):' specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/scratch/manual.md` lists the operator rows until ticked.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every `[x]` line names its evidence.
- No `[B]` blocked task remains.
- T040 is the operator's.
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

- [ ] CHK-101 [P0] Requirements documented in `spec.md` and mapped to the six boards and 30 findings
- [ ] CHK-102 [P0] Approach defined in `plan.md` and the 011 foundation confirmed
- [ ] CHK-103 [P1] Baseline gate count and screenshot head recorded in `scratch/baseline.log`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-110 [P0] Convention checker reports 0 violations while the design-system convention ratchet stays at or below baseline
- [ ] CHK-111 [P1] Theme roles and component `Metrics` enums only, no raw colour, radius, spacing, type or motion literal
- [ ] CHK-112 [P1] Code comments keep the durable why and name no packet, task or requirement id
- [ ] CHK-113 [P0] No native dropdown, menu, picker or context menu is added and every menu goes through `MuesliActionPanel`
- [ ] CHK-114 [P1] New shared logic lives in the named pure models and React-free SwiftUI views with no page-local duplicate components
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-120 [P0] `FloatingSurfacesTests` passes and is in `TEST_FILTERS` with the existing floating suites
- [ ] CHK-121 [P0] `DesignSystemManifestTests`, `DesignSystemComponentsTests`, `DesignSystemConventionTests`, `DesignSystemCatalogTests` and `DesignTokenExportTests` pass
- [ ] CHK-122 [P0] Two gate runs pass with zero failures and equal counts at or above the recorded baseline
- [ ] CHK-123 [P1] `check_set.py` passes on the re-taken screenshot set with plain `python3`
- [ ] CHK-124 [P1] Side-by-side board comparison recorded for all six approved boards
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:review -->
## Mistral Review

- [ ] CHK-125 [P0] Mistral component architecture review recorded with every finding resolved
- [ ] CHK-126 [P0] Mistral code style review recorded with every finding resolved
- [ ] CHK-127 [P0] Mistral inline comments review recorded with every finding resolved
<!-- /ANCHOR:review -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-130 [P1] No colleague name, private meeting title or email address in a tracked file
- [ ] CHK-131 [P1] No third-party image or board PNG is tracked under the packet
- [ ] CHK-132 [P1] Everything stays local and Dark only, with no cloud, account or sync flow
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-140 [P0] Catalog, playbook, changelog and ARCHITECTURE aligned and the four checkers at baseline
- [ ] CHK-141 [P0] Design-system manifest, seven component pages, README entries, HTML anchors and `DESIGN.md` sections aligned
- [ ] CHK-142 [P0] Spec validator prints `RESULT: PASSED` on this packet
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-150 [P1] New shared components live under `app/muesli-native/sources/muesli-native-app/design-system/` or their existing shared file
- [ ] CHK-151 [P1] Packet docs, scripts and scratch logs live in the packet folder
- [ ] CHK-152 [P1] Only child 006 files are written, with no edit to another child folder or the parent map
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

Planned packet. Verification rows open until the build lane fills them with evidence.
<!-- /ANCHOR:summary -->
