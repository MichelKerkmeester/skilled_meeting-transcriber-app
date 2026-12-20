---
title: "Implementation Summary: Phase 006 floating surfaces"
description: "The floating surfaces child rebuilt the call notices, the Meeting now overlay, the notch instruction review and preview, the recording indicator style picker, the Quill answer panel and the Vidshot feedback pill on seven shared design-system components, with approved copy, focus rules, dedicated galleries, re-rendered screens, board ledger rows and two passing gate runs."
trigger_phrases:
  - "floating surfaces implementation summary"
  - "phase 006 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces"
    last_updated_at: "2026-12-19T23:40:00Z"
    last_updated_by: "design-006"
    recent_action: "Resolved the round three review findings and re-verified the build, renders, gates and records"
    next_safe_action: "Run the ten operator manual and VoiceOver rows in an installed build when nothing is recording"
    blockers:
      - "Manual checks in the running app and VoiceOver checks deferred to the operator"
    key_files:
      - "scratch/build.log"
      - "scratch/gate1.log"
      - "scratch/gate2.log"
      - "scratch/render.log"
      - "scratch/manual.md"
      - "scripts/done-check.sh"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "design-006-build-2026-12-19"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions:
      - "Countdown and signal-lost copy follow the approved Signal board with singular 1 second and Stop recording"
      - "Meeting now places the named Capture block with its source explanation above the actions and keeps the no-link variant explicit"
      - "Notch review leads with Review needed, moves focus to Review in app and guards the Space key path"
      - "Recording indicator style picker is three radio rows with shared Style, At rest and Recording headers and dark preview fields"
      - "Quill answer panel labels New conversation apart from Follow up and keeps the 16 inset, 10 question gap, 12 footer gap and 96 to 420 bounds"
      - "Vidshot pill shows Discard explicitly, keeps Open Vidshot only for retained media and shows the disconnected microphone cue"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary: Phase 006 floating surfaces

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 006-floating-surfaces |
| **Completed** | 2026-12-19 |
| **Level** | 2 |
| **Status** | Done: closed on 2026-12-19 in the design lane, manual checks in the running app deferred to the operator |

Done: closed on 2026-12-19 in the design lane at code head `276b96e0e341cfbaebc3573c0b6751aae2e4d5f5` and gate head `276b96e0e341cfbaebc3573c0b6751aae2e4d5f5`. Manual checks in the running app and VoiceOver checks are deferred to the operator and stay open in `scratch/manual.md`. The six approved boards and the 30 findings are built, the seven design-system components carry component folders, relative symlinks and dedicated gallery renders, the six board ledger rows are in `../board-ledger.json`, and the packet closes on two passing gate runs, the strict validator and the done-check.
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

### Call notices

- `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-call-notice.swift:45` defines `MuesliCallNoticeLogic`, `:157` defines `MuesliCallNoticeMetrics` and `:174` defines `MuesliCallNotice` with the approved Signal board anatomy: a raised 12 point card, 14 semibold title, 12 regular message, 28 point actions, a 3 point timed strip only on the countdown and the close control only on the advisory and Undo notices.
- `app/muesli-native/sources/muesli-native-app/meeting-notification-controller.swift:318` hosts the countdown, `:380` hosts the post-stop Undo notice with the remaining label ticker and `:353` updates the countdown title and strip. `MeetingCountdownNoticeState` reads the approved `Recording stops in N seconds` copy with the singular `1 second` and `MeetingPostStopUndoNotice` computes the remaining label and focuses return on retirement.
- `app/muesli-native/sources/muesli-native-app/muesli-controller.swift` passes `Meeting signal lost` over `Recording continues even if this notice closes.` with `Stop recording` on its own row and the same action on the transcript-inactivity and scheduled-end notices.

### Meeting now overlay

- `app/muesli-native/sources/muesli-native-app/design-system/organisms/meeting-now-overlay.swift:665` defines `MeetingNowOverlay` with the 472 point card, 28 point inset, 20 point corner radius and 24 point clearance, one stable status line with the time range on the right, the 24 point title, platform row, attendee stack with names, divider, the named Capture block with its source explanation above the actions and the no-link variant with `No meeting link`, `In person`, `Microphone only.` and `Transcribe only` alone.
- `app/muesli-native/sources/muesli-native-app/design-system/organisms/meeting-now-overlay.swift:96` defines `MeetingNowLogic` with the source explanation at `:320`, the status line at `:337`, the capture-before-actions block order at `:363`, the measured action wrapping at `:369`, the Escape panel-first layering at `:399` and announcement suppression at `:408`. The same file holds `MeetingNowMetrics` at `:415` and the overlay support views at `:434`.
- `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-capture-mode-switch.swift:150` defines `MeetingCaptureModeSwitch` with the `icon` and `named` styles and the 132 and 112 point named segments. The same file holds `MeetingCaptureModeControl` at `:17` with the mode labels and source explanations at `:109` and `:114` and `MeetingCaptureModeSegmentButton` at `:256`. `meeting-capture-mode-control.swift:16` keeps the live switch state.

### Notch instruction and preview

- `app/muesli-native/sources/muesli-native-app/design-system/organisms/notch-instruction.swift:311` defines `NotchInstructionLogic` with the Review needed copy at `:319`, the review handoff and Space guard at `:336` to `:348`, the working summary at `:354`, collapse retention and the preview stage sizing at `:363`.
- `app/muesli-native/sources/muesli-native-app/design-system/organisms/notch-instruction.swift:15` defines `NotchLiveInstructionView` with the approved review block, the textSecondary spinner, the pinned Cancel and the quiet collapse control. `NotchInstructionMetrics` lives at `:374`.
- `app/muesli-native/sources/muesli-native-app/notch-instruction-preview.swift:64` replaces the state pop-up with the `Preview state` trigger opening the app action panel with the current state checked, keeps the sample-only caption and measures the outer preview container at `:127` so the stage shrinks on a short display before the caption or Done is lost.

### Recording indicator style picker

- `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-recording-indicator-picker.swift:88` defines `RecordingIndicatorStylePicker` with the shared Style, At rest and Recording header row. The same file holds `RecordingIndicatorStyleLogic` at `:11` with the three rows, descriptions and preview pairs, `RecordingIndicatorStyleMetrics` at `:60`, the selectable radio row at `:135` and the dark token preview field at `:211`. `recording-indicator-style-picker.swift:10` keeps only the saved preference mapping on `AppConfig`.

### Quill answer panel

- `app/muesli-native/sources/muesli-native-app/design-system/organisms/quill-answer-panel.swift:14` defines `QuillAssistantView`. The same file holds `QuillAssistantContent` at `:41`, `QuillAssistantLayout` at `:63` with the 16 point inset, 10 point question gap, 12 point footer gap, the single 96 to 420 point bound pair and the `maximumHeight` height parameter at `:85`, and `QuillAssistantFooter` at `:94` with the labelled New conversation control, Copy with inline Copied and the bordered Follow up capsule.

### Vidshot pill

- `app/muesli-native/sources/muesli-native-app/design-system/molecules/vidshot-pill.swift:224` defines `FeedbackCapturePillView` with the approved failure capsule and states directly. The same file holds `FeedbackCapturePillState` at `:11`, `FeedbackCapturePillLogic` at `:60` with the retained and lost failure copy, the Open Vidshot action, the ready Copy and Open order, the Discard label and the disconnected microphone cue, and `FeedbackCapturePillMetrics` at `:208`.

### Round one review fixes

- `app/muesli-native/sources/muesli-native-app/design-system/organisms/notch-instruction.swift:77` branches the body on `showsOutcomeRow`, `:161` draws the outcome glyph, status and Dismiss for a finished outcome that needs no review, and `:236` syncs focus through `focusTarget(requiresReview:)`. The view maps its text and panel colours to `MuesliTheme` roles and hoists its sizes into `NotchInstructionMetrics` at `notch-instruction-logic.swift:74`.
- `app/muesli-native/sources/muesli-native-app/design-system/organisms/notch-instruction.swift:223` wires Dismiss to `NotchInstructionLogic.dismissActivationAllowed(heldSpaceFromCancel:)`, and `:261` tracks the real Space key down and up events instead of a fixed timer. `notch-instruction-logic.swift:36` returns `.reviewInApp` only for a review and `.cancel` for the working and outcome Dismiss controls.
- `app/muesli-native/sources/muesli-native-app/notch-indicator-controller.swift:905` pairs every outcome fill with the dark ink role, and `notch-indicator-tests.swift:929` restores the 4.5 contrast assertion for the failure fill.
- `app/muesli-native/sources/muesli-native-app/meeting-now-overlay-logic.swift:357` exposes one `blockOrder` without ignored parameters. The round two fixes removed the unreferenced `actionSlotOriginY` and wired the card layout to the block order.
- `app/muesli-native/sources/muesli-native-app/feedback-capture-pill-logic.swift:71` and the other models drop the tautological `dismissingPreservesMedia`, `keepsBothPreviews`, `collapseRetainsInstruction` and unused `failureHeadline` parameters. `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-call-notice.swift:110` returns the `FocusReturnTarget` enum and the controller switches on its cases.
- `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-capture-mode-switch.swift:14`, `recording-indicator-style-picker.swift:67` and `meeting-now-overlay-logic.swift:433` hoist the remaining inline geometry into their Metrics enums. `quill-answer-panel.swift:27` maps its text and background to theme roles, `vidshot-pill.swift:38` keeps the pure black notch cutout field as the named literal exception in `DESIGN.md:176`, and `DESIGN.md:184` corrects the notch request type to 13 medium.
- The render-level tests in `meeting-notification-controller-tests.swift` read the hosted `MuesliCallNotice` buttons by OCR at 2x in `["Stop now", "Keep recording"]` order, and `recording-indicator-style-tests.swift` renders at 3x with only the y/v and g/a confusions allowed up to two per phrase. `floating-surfaces-tests.swift` asserts the preview uses `MuesliMenuTrigger` with `.radio` sections and checks the discard wiring in the controller and view sources.

### Round two review fixes

- `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-call-notice.swift:125` gives `advisoryModel` a `message` parameter defaulting to the signal-lost copy, and `app/muesli-native/sources/muesli-native-app/meeting-notification-controller.swift:241` passes the caller subtitle through so the scheduled-end and transcript-inactivity notices keep their own copy. `meeting-notification-controller-tests.swift` adds `advisoryNoticeKeepsCallerSubtitle` and the floating tests cover the custom and default messages.
- `app/muesli-native/sources/muesli-native-app/notch-instruction-preview.swift:127` measures the outer preview container through a `GeometryReader` around the whole stack instead of the fixed stage, passing `proxy.size.height` directly to `resizeStage(available:)` at `:131`, so a short display shrinks the stage before the caption or Done is lost. The floating preview test asserts the outer measurement wiring.
- `app/muesli-native/sources/muesli-native-app/design-system/organisms/meeting-now-overlay.swift:77` draws the card from `MeetingNowLogic.blockOrder` through the `cardBlock` switch at `:103`, and `:70` routes Escape through `MeetingNowLogic.escapeOutcome` to close an open panel first or dismiss only the overlay window. `meeting-now-overlay-view.swift:36` drives the Escape monitor from the same outcome model and `:180` lays the action buttons out in rows by measured width through `MeetingNowLogic.actionRows`. The dead `MeetingNowCountdownText` view, `actionSlotOriginY` and `voiceOverEntry` are deleted, and the floating tests assert the wiring and the new Escape boundary cases.
- `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-call-notice.swift:157` moves the call notice sizes into `MuesliCallNoticeMetrics`, `quill-assistant-view.swift:58` keeps one height bound pair and one `ceiling` parameter, `feedback-capture-pill-logic.swift:104` carries the discard and hide rule as the `presentation(for:)` doc comment, and `DESIGN.md` plus each component README name the real model files and carry the `## Gallery` heading. The 56 and 56d render descriptions and the screenshot index rows describe the shipped Capture-above-actions layout.

### Round three review fixes

The round three fix folded the page-local files cited in the earlier round sections into the design-system tier files listed here, so the earlier citations record the files as they stood when those rounds closed.

- The design-system tier now owns every floating component implementation. `FeedbackCapturePillState`, `FeedbackCapturePillLogic`, `FeedbackCapturePillMetrics` and `FeedbackCapturePillView` live together in `design-system/molecules/vidshot-pill.swift`, and the page-local `feedback-capture-pill-state.swift`, `feedback-capture-pill-logic.swift` and `feedback-capture-pill-view.swift` files are deleted. `NotchInstructionLogic` and `NotchInstructionMetrics` moved into `design-system/organisms/notch-instruction.swift` and `notch-instruction-logic.swift` is deleted. `QuillAssistantLayout`, `QuillAssistantContent` and `QuillAssistantFooter` moved into `design-system/organisms/quill-answer-panel.swift` and `quill-assistant-view.swift` is deleted. `MeetingNowLogic`, `MeetingNowMetrics`, the Escape monitor, the action group and the measured wrapping layout moved into `design-system/organisms/meeting-now-overlay.swift` and `meeting-now-overlay-logic.swift` and `meeting-now-overlay-view.swift` are deleted.
- `MeetingCaptureModeControl`, the `MeetingCaptureMode` toggle helper and `MeetingCaptureModeSegmentButton` moved into `design-system/molecules/muesli-capture-mode-switch.swift`; `meeting-capture-mode-control.swift` keeps only the live switch state and presentation. `RecordingIndicatorStyleLogic`, `RecordingIndicatorStyle`, `RecordingIndicatorStyleMetrics`, the row and the previews moved into `design-system/organisms/muesli-recording-indicator-picker.swift`; `recording-indicator-style-picker.swift` keeps only the `AppConfig` preference mapping. Each of the six component READMEs now names the single tier file that implements it and every A1 folder links that file with a relative Git mode 120000 symlink.
- `app/muesli-native/sources/muesli-native-app/meeting-notification-controller.swift:175` rejects a countdown or Undo notice without its model before touching the panel, so the advisory fallback can never draw `Stop recording` on a notice of another kind. `MeetingNotificationControllerTests.kindWithoutModelIsRejected` proves the rejection.
- `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-capture-mode-switch.swift:229` uses `m.glyphSmall` in both named and icon branches and removes the unused `symbolSize` property and its two constants. `design-system/organisms/meeting-now-overlay.swift` drops the unused `hasLink` property and `MeetingNowMetrics.captureHeight`, and its status row comment keeps only the current-behaviour description.
- `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-call-notice.swift:141` drops the unused `undoWindow` parameter from `undoModel` and all call sites. `app/muesli-native/sources/muesli-native-app/notch-indicator-controller.swift:718` reads `NotchInstructionLogic.reviewLead` instead of repeating the copy, and `fork-branding-tests.swift` checks the controller for the shared constant and the notch instruction component for the words.
- `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-recording-indicator-picker.swift:60` owns the row geometry and the 14 and 12 point row font sizes in `RecordingIndicatorStyleMetrics`, and the row uses those metrics instead of inline sizes. `app/muesli-native/sources/muesli-native-app/design-system/organisms/quill-answer-panel.swift:85` restores the `maximumHeight` height parameter and updates the controller and notch indicator tests.
- `app/muesli-native/tests/muesli-tests/floating-surfaces-tests.swift` replaces the source-containment assertions with behavior checks on the shared models, metrics and actions; only the required no-search-highlight and native-menu boundary scan still reads the floating source files. `app/muesli-native/tests/muesli-tests/recording-indicator-style-tests.swift:54` records the two-glyph OCR confusion as an accepted `ceiling:` limit on the question phrase only and checks every other phrase exactly.
- `app/design-system/DESIGN.md`, `app/ARCHITECTURE.md`, the seven component pages, the feature catalog and its anchors now cite the consolidated tier files. The convention baseline and allowlist moved the two remaining plain-button entries to the tier files and keep the ratchet at baseline.

### Design system, docs and renders

- `app/design-system/components.json` registers Call notice, Capture mode switch, Meeting now overlay, Notch instruction, Quill answer panel, Recording indicator style picker and Vidshot pill with component folders, relative Swift and gallery symlinks and dedicated gallery stems. `app/design-system/README.md`, `muesli-design-system.html`, `DESIGN.md` and `components/notice/README.md` carry the entries, anchors, reference links and floating surface sections.
- The feature catalog, manual testing playbook, pending changelog under `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md` and the catalog anchor line numbers are aligned. The four checkers print catalog `violations=1` (known agent-terminal row), playbook `violations=0`, convention `violations=0` and README images `RESULT: PASS`.
- `app/muesli-native/tests/muesli-tests/floating-surfaces-tests.swift:13` defines `FloatingSurfacesTests` with the approved copy, sizing, focus, wrapping and no-highlight tests. `scripts/fork.sh` registers the new and existing floating suites.
- The 16 floating screen renders and the 7 dedicated component galleries are re-taken into `app/assets/screenshots/screens/dark/` and `app/assets/screenshots/components/dark/`. `scratch/check-set.log` prints `pngs=278 linked=278 missing_links=0 unlinked=0`, `contact_sheet_images=278 contact_sheet_missing=0` and `RESULT: PASS`.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

| Stage | What happened |
|-------|---------------|
| Implementation | Branch `bd-006` from the design wave base `bb70798c` builds the six floating surfaces on seven shared design-system components across commits `227d4321`, `920cb304`, `100a4364`, `f0f446eb`, `98f90b19`, `390ce518`, `545ecf0f`, `7cbcb15b`, `90accbf0`, `36093ff7`, the round one fix `18251528`, the round two fix `a19e277b`, the round three fix `dde6a6ac` and its branding-scan follow-up `276b96e0` |
| Renders | The screenshot harness re-took the 16 floating screens and 7 dedicated component galleries into `app/assets/screenshots/`, committed as `a02b32a6` and refreshed in `609eff81` and `cf35294e` against the round two and round three code heads, refreshed the indexes and contact sheets to head `dde6a6acdcfad08f15fe89337c5b3b78ec304827`, and `check_set.py` passes with plain python3 |
| Build and gates | `scripts/fork.sh build` ran in the bd-006 cache and the two recovery app gate runs ran in the shared slot from the final tree at `276b96e0e341cfbaebc3573c0b6751aae2e4d5f5` |
| Records | This records commit closes the tasks, checklist and acceptance criteria, binds the six board ledger rows in `../board-ledger.json` to the round three code head, and records the Mistral review and board comparison in `scratch/` |
| Deferred steps | Manual checks in the running app and VoiceOver checks are deferred to the operator and listed unticked in `scratch/manual.md` |
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Recorded answer |
|----------|-----------------|
| Countdown copy | `Recording stops in 10 seconds` over `The call ended. Keep recording to continue.` with singular `1 second` and reserved width for the longest value |
| Signal-lost copy | `Meeting signal lost` over `Recording continues even if this notice closes.` with `Stop recording` on its own row and the close control |
| Undo remaining time | The Undo notice shows the remaining value beside Undo, updates once per second and returns focus on retirement |
| Review focus handoff | Working to review moves focus to `Review in app` and guards a pending Space press from the former Cancel position |
| Working operation summary | The working row shows the latest safe operation summary on one truncated line beside the textSecondary spinner |
| Preview trigger | The trigger reads `Preview state`, opens the four states in `MuesliActionPanel` with the current state checked and keeps the sample-only caption |
| Overlay source copy | Live meeting explains `Records call audio and your microphone.` and In person explains `Records your microphone only.` |
| Overlay action order | The Capture block sits above the actions, actions wrap by measured width and Escape closes an open action panel first |
| Vidshot discard | The recording pill shows a visible `Discard` label, and hiding the transient panel keeps the recording |
| Vidshot failure copy | The missing-model retained branch reads `Vidshot saved without transcript` over `Transcription model isn't loaded.` with `Open Vidshot` |
| Vidshot ready wiring | When a copy callback exists, Copy is the primary action and Open is secondary |
| Disconnected microphone cue | A confirmed disconnected microphone shows `No microphone signal` beside a quiet waveform |
| Picker focus ring | The selected row uses the 2 point `defaultAccent` inset border and keyboard focus uses a separate 2 point `accentText` ring with a 2 point offset |
| Quill footer grouping | Copy stays left, and New conversation sits in the right group with a 12 point gap before Follow up |
| Review panel width | The approved 388 point panel and 420x184 surface drive the rendered review state while the live notch keeps its hardware-centered geometry |
| Component names | The seven manifest names, Swift type names, A1 folder names and dedicated gallery stems follow the names in spec section 8 |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

- Build: `scratch/build.log` at `head=276b96e0e341cfbaebc3573c0b6751aae2e4d5f5`, fork ok line present, `build exit=0`.
- Gate 1: `scratch/gate1.log` at `head=276b96e0e341cfbaebc3573c0b6751aae2e4d5f5`, `3340 tests in 304 suites passed`, zero failures, gate exit 0.
- Gate 2: `scratch/gate2.log` at `head=276b96e0e341cfbaebc3573c0b6751aae2e4d5f5`, `3340 tests in 304 suites passed`, zero failures, gate exit 0. Both counts equal and above the recorded 3236 test floor.
- Render: `scratch/render.log` at `head=276b96e0e341cfbaebc3573c0b6751aae2e4d5f5` wrote 23 pictures, `render exit=0`, no recorded issue. The rendered pixels are unchanged, both screenshot indexes are refreshed to head `dde6a6acdcfad08f15fe89337c5b3b78ec304827`, and `check_set.py` passes on the screen and component sets with plain python3.
- Strict validator: `scratch/validate.log` prints `RESULT: PASSED`. Done-check: `scratch/done-check.log` reports OK for every automated leg and FAIL only for the 10 operator rows in `scratch/manual.md`.
- Board ledger: `../board-ledger.json` holds the six rows Signal, Meeting, Review, Vidshot, Answer and Indicator for `006-floating-surfaces` with source and render SHA-256 hashes, exact viewports, bound code SHA `276b96e0e341cfbaebc3573c0b6751aae2e4d5f5` and Pass side-by-side decisions, covering R1 to R38 and all 30 findings while preserving the other children's rows.
- Mistral review: `scratch/review.md` records the component architecture, code style and comment review with every finding resolved.
- Checkers: `check_catalog_anchors.py` prints `entries=280 anchors=1116 violations=1` (known agent-terminal row), `check_playbook_scenarios.py` prints `scenarios=280 entries=280 violations=0`, `convention_check.py` prints `violations=0` and `check_readme_images.py` prints `RESULT: PASS`.
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Manual checks in the running app deferred to the operator.** The 10 open rows in `scratch/manual.md` await an installed build when nothing is recording and are never ticked by the lane.
2. **Review panel live width pending the operator.** The approved 388 point panel and 420x184 review surface drive the rendered state while the live notch panel keeps its hardware-centered geometry.
3. **No third-party board images in the packet.** Approved board PNGs stay in the audit output outside the packet and the renders stay local and Dark only.
<!-- /ANCHOR:limitations -->

---

<!-- ANCHOR:operator -->
## Operator-only manual and VoiceOver checks

The 10 open rows in `scratch/manual.md` await an installed build when nothing is recording: call notice copy and final second, Undo focus return, Meeting now Escape and action order, the no-link variant, the review focus handoff, the preview panel, the picker focus ring, the Quill footer key path and the Vidshot discard and copy states, plus the VoiceOver reading checks.
<!-- /ANCHOR:operator -->

---

<!-- ANCHOR:integrator -->
## Integrator requests

- Merge the six 006 rows in `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` with the other children's rows without dropping them.
- Update the parent 115 phase map row for `006-floating-surfaces` from Planned to Done at code head `276b96e0e341cfbaebc3573c0b6751aae2e4d5f5`.
- The round three fix re-pointed the component README pages, `DESIGN.md`, `ARCHITECTURE.md` and the feature catalog anchors to the consolidated design-system tier files, so the integrator only needs to carry those doc changes with the lane merge.
- The A1 component folders keep one relative Swift symlink each to the design-system tier file and one gallery symlink, with no extra entries, so `DesignSystemCatalogTests` stays within its shared contract.
<!-- /ANCHOR:integrator -->
