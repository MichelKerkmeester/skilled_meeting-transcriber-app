---
title: "Tasks: Phase 3: onboarding"
description: "Ordered task list for the approved onboarding redesign: shared design-system components first, the six approved views and flow, tests, docs, renders, build, two gates, validation, done-check and the Mistral review of component architecture, code style and comments."
trigger_phrases:
  - "onboarding redesign tasks"
  - "setup steps implementation tasks"
  - "onboarding renders tasks"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 3: onboarding

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Open, planned for the build lane |
| `[x]` | Done, with the evidence named on the line |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`A` is `app/muesli-native/sources/muesli-native-app`, `T` is `app/muesli-native/tests/muesli-tests`, `DS` is `app/design-system` and `PKT` is `specs/system/010-app-fork-improvements/115-design-review-wave/003-onboarding`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup and shared design-system components

- [x] T001 Read the six approved boards, `DESIGN-NOTES.md`, `mobbin-onboarding-research.md`, child 011's landed design-system foundation and `DESIGN.md`, and the current onboarding sources and tests, then record the build base head, gate baseline and four checker outputs in `PKT/scratch/baseline.md` (`specs/system/010-app-fork-improvements/115-design-review-wave/003-onboarding/scratch/baseline.md`). Verify: `test -s specs/system/010-app-fork-improvements/115-design-review-wave/003-onboarding/scratch/baseline.md` exits 0 and the file names the six boards, the base head and the gate baseline count. Evidence: scratch/baseline.md names the six boards, base head c15b6179 and the 3234 test floor.
- [x] T002 Add the shared Setup rail component `MuesliSetupSteps` with its pure step model `MuesliSetupStepsLogic`, brand mark and `Transcriber` wordmark, `Setup` header and count, seven named rows with completed, current, shared-current and upcoming states, and the pinned `On this Mac` privacy block, and write the Setup steps model and rail state cases in `DesignSystemComponentsTests` (`A/design-system/molecules/muesli-setup-steps.swift`, `T/design-system-components-tests.swift`). Verify: `swift test --filter DesignSystemComponentsTests` passes the Setup steps model and rail state cases and `rg -n 'struct MuesliSetupSteps' A/design-system/molecules/muesli-setup-steps.swift` prints one line. Evidence: muesli-setup-steps.swift:103 and :56 with DesignSystemComponentsTests cases passing in both gate logs.
- [x] T003 Extend `MuesliKeyCap` and `MuesliShortcutHint` with the enlarged keyboard preview variant, the pressed selected cap state and the modifier glyph and name slots, keeping the existing inline cap unchanged, and write the key cap preview and shortcut hint cases in `DesignSystemAtomTests` (`A/design-system/atoms/muesli-key-cap.swift`, `T/design-system-atom-tests.swift`). Verify: `swift test --filter DesignSystemAtomTests` passes the key cap preview and shortcut hint cases and the manifest parity output names zero findings. Evidence: muesli-key-cap.swift previewBody and chipBody with DesignSystemAtomTests cases passing.
- [x] T004 Extend `MuesliListRow` with the trailing status and action accessory and the setup row variant used by the permission and quick-reference rows, keeping the existing 36 point list row unchanged, and write the list row accessory cases in `DesignSystemMoleculeTests` (`A/design-system/molecules/muesli-list-row.swift`, `T/design-system-molecule-tests.swift`). Verify: `swift test --filter DesignSystemMoleculeTests` passes the list row accessory cases and `rg -n 'MuesliListRow' A/onboarding-view.swift` shows the permission and quick-reference call sites. Evidence: muesli-list-row.swift setup layout at :111 and :292 with onboarding-view permission and quick-reference call sites.
- [x] T005 Add the setup header and footer variants to `MuesliPaneHeader` and `MuesliActionBar` only where their current sizes cannot express the approved 24 over 14 heading and 71 point action bar, leaving the list-screen metrics unchanged, and write the setup metric cases in `DesignSystemMoleculeTests` for the pane header and `DesignSystemOrganismTests` for the action bar (`A/design-system/molecules/muesli-pane-header.swift`, `A/design-system/organisms/muesli-action-bar.swift`, `T/design-system-molecule-tests.swift`, `T/design-system-organism-tests.swift`). Verify: `swift test --filter DesignSystemOrganismTests` and `swift test --filter DesignSystemMoleculeTests` pass and the setup metric cases assert the 24 point title, 14 point subtitle and 71 point bar. Evidence: muesli-pane-header.swift:18 and muesli-action-bar.swift:17 with setup metric cases passing.
- [x] T006 Add `Setup steps` and the updated Key cap, Shortcut hint, List row, Pane header and Action bar entries to the manifest and docs following the 011 A1 component layout: create the component folder `DS/components/setup-steps/` holding `README.md` with the five headings and relative symlinks with Git mode 120000 to `A/design-system/molecules/muesli-setup-steps.swift` and its dedicated gallery PNG `app/assets/screenshots/components/dark/setup-steps.png`, set the manifest `page` to `components/setup-steps/README.md` and `gallery` to `setup-steps`, update the existing component folders for the changed components, add the dedicated Setup steps gallery render to the render suite and update the component index and contact sheet, write the five-heading README entries and HTML catalogue sections, update the `DESIGN.md` sections this surface touches, keep the token export golden passing without regenerating `tokens.json` unless a new theme role is added, and write the manifest parity cases for the new and changed entries, axes, slots and page paths in `T/design-system-manifest-tests.swift` (`DS/components.json`, `DS/README.md`, `DS/muesli-design-system.html`, `DS/DESIGN.md`, `DS/components/`, `DS/tokens/tokens.json`, `T/screenshot-reference-render-tests.swift`, `app/assets/screenshots/components/dark/`, `app/assets/screenshots/components/index.md`, `app/assets/screenshots/components/contact-sheet.html`, `T/design-system-manifest-tests.swift`). Verify: `swift test --filter 'DesignSystemManifestTests|DesignSystemCatalogTests|DesignTokenExportTests|DesignSystemConventionTests'` passes with zero parity, unlisted and manifest findings, `test -s DS/components/setup-steps/README.md` exits 0 and `find DS/components/setup-steps -maxdepth 1 -type l | wc -l` prints 2. Evidence: components.json has 61 components, setup-steps folder has README and Git mode 120000 symlinks, setup-steps.png gallery rendered, catalog and manifest tests pass.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Flow, progress, window and the six approved views

- [x] T007 Rewrite `OnboardingFlow` for the seven new steps, ordered steps per use case, the shared Permissions and Meetings pair and its `4–5 of 7` count, Back, `Set up later`, model-gated and permission-gated resume and the Finish destination, and update `OnboardingFlowTests` for the new flow (`A/onboarding-flow.swift`, `T/onboarding-flow-tests.swift`). Verify: `swift test --filter OnboardingFlowTests` passes with cases for every use case, the shared view count, Back and finish destination. Evidence: onboarding-flow.swift:151 orderedSteps, :179 view, :208 setupStepsModel, :242 completionTab with OnboardingFlowTests passing.
- [x] T008 Bump the onboarding progress schema, add the migration from old saved step raw values to the new equivalents with preserved grants and model download fields, persist the `Ask me` or `Manual` meeting start choice through the existing preference, and update `OnboardingProgressTests` (`A/onboarding-progress.swift`, `T/onboarding-progress-tests.swift`). Verify: `swift test --filter OnboardingProgressTests` passes and a legacy saved step decodes to the equivalent new step with its grants intact. Evidence: onboarding-progress.swift:91 schema five, :106 meetingStartChoiceRawValue, :176 migratedStep with OnboardingProgressTests passing.
- [x] T009 Set the onboarding window base content size to 800 by 560, keep the zoom clamping and scroll behavior with the new step list, and add deterministic fixture initializers for the six view states (`A/onboarding-window-controller.swift`, `A/onboarding-view.swift`). Verify: `rg -n 'width: 800, height: 560' A/onboarding-window-controller.swift` prints one line and the scroll test passes for all new steps at 100 percent and 200 percent. Evidence: onboarding-window-controller.swift:30 baseContentSize 800 by 560 and OnboardingRenderFixture with scroll test passing.
- [x] T010 Add the pure `OnboardingSetupState` view-state model for the six boards and its `OnboardingRedesignTests` suite, covering welcome card selection and Everything toggle, model cards and download snapshot formatting and states, keyboard preview modifier mapping and Esc cancel, permission row status and action label, meeting start choice, practice phases and discard, finish quick-reference rows per workflow, and rail and window metrics (`A/onboarding-setup-state.swift`, `T/onboarding-redesign-tests.swift`). Verify: `swift test --filter OnboardingRedesignTests` passes the state cases with no running window or microphone. Evidence: onboarding-setup-state.swift:286 OnboardingSetupState with OnboardingRedesignTests passing.
- [x] T011 Build the Setup rail host and footer action bar in `OnboardingView` through `MuesliSetupSteps` and the setup action bar variant, keep every footer action a visible native button with no shortcut-only or menu-only path, and remove the old bottom pagination dot row and per-permission counter and the old `stepArea` dot layout (`A/onboarding-view.swift`). Verify: `swift test --filter OnboardingRedesignTests` passes the rail state cases and the footer action cases and `rg -n 'PERMISSION|Permission \\(displayIndex|ForEach\\(Array\\(orderedSteps' A/onboarding-view.swift` prints no old counter or dot row. Evidence: onboarding-view.swift:101 composes MuesliSetupSteps and setup action bar with retired strings absent.
- [x] T012 Build Board 1 Welcome: the approved heading and subtitle, the full-width `Your name` field through `MuesliFieldStyle` with its leading person glyph and native input, the `What will you use it for?` header with `Select all that apply`, the four equal use-case cards with their glyphs, check boxes, selected surface and copy, and the Continue enablement (`A/onboarding-view.swift`, `A/onboarding-setup-state.swift`, `T/onboarding-redesign-tests.swift`). Verify: `swift test --filter OnboardingRedesignTests` passes the welcome copy, selection, Everything toggle and Continue state cases. Evidence: onboarding-view.swift:582 welcomeView cards through MuesliCard and welcome cases in OnboardingRedesignTests with render 36-onboarding-welcome.
- [x] T013 Build Board 2 Speech model: the two compare cards `Parakeet Unified` and `Parakeet v3` with their sizes, language, speed, recommended badge and multilingual note, single-choice selection mapped to `BackendOption`, and the real download block with percentage, pause, byte progress, time left, ready state, failure with Retry and background continuation wired to the existing download callbacks (`A/onboarding-view.swift`, `A/onboarding-setup-state.swift`, `T/onboarding-redesign-tests.swift`). Verify: `swift test --filter OnboardingRedesignTests` passes the model card comparison, download format, pause, ready, retry and continuation cases. Evidence: onboarding-view.swift:739 modelView with download snapshot, byte line, pause, resume, retry and continuation tests with render 37-onboarding-model.
- [x] T014 Build Board 3 Shortcut: the recorder panel with live dot, `Recording shortcut` and `Esc to cancel`, the enlarged `MuesliKeyCap` keyboard preview that fills as supported modifier keys are pressed, left and right modifier distinction, release-to-set, Escape restore, the selected key name and `Release to set this key`, and the `Supported keys` chips, reusing `HotkeyConfig` and the existing local key monitor (`A/onboarding-view.swift`, `A/onboarding-setup-state.swift`, `T/onboarding-redesign-tests.swift`). Verify: `swift test --filter OnboardingRedesignTests` passes the key mapping, pressed cap, left and right modifier, release, cancel and held shortcut cases. Evidence: onboarding-view.swift:1289 shortcutView with key preview tests and render 38-onboarding-shortcut.
- [x] T015 Build the shared Board 4 Permissions and Meetings view: the permissions card rows through `MuesliListRow` with purpose, status `Allowed` or `Off` and `Allow access` action, the real `OnboardingPermissionGate` rows for the chosen use case, native prompt and System Settings guide requests, waiting state, one-second polling flipping a row to `Allowed` on its own and restart handling, plus the `Meeting setup` card with `When a call starts`, `Choose when to start taking notes.` and the `MuesliSegmentedControl` `Ask me` and `Manual` choice persisted without auto-starting a recording, and the `Set up later` and `Continue` footer (`A/onboarding-view.swift`, `A/onboarding-setup-state.swift`, `T/onboarding-redesign-tests.swift`). Verify: `swift test --filter OnboardingRedesignTests` passes the permission row, meeting choice and shared view cases and `swift test --filter OnboardingProgressTests` still passes the permission gate cases. Evidence: onboarding-view.swift:1483 accessView shared rows and Meeting setup with tests and render 39-onboarding-access.
- [x] T016 Build Board 5 Try it: the `Try dictation` heading with the chosen shortcut in the subtitle, the practice card with `Listening`, timer, device name, live waveform driven by real microphone level in `recording`, divider, provisional and final transcript, held shortcut cap with `Held` and `Esc to cancel`, the discard `MuesliNotice` line, idle, listening, processing, success, unavailable and error states with Retry or Skip, and the `Back` and `Finish test` footer, reusing the existing dictation test lifecycle callbacks and never saving the practice audio or transcript (`A/onboarding-view.swift`, `A/onboarding-setup-state.swift`, `T/onboarding-redesign-tests.swift`). Verify: `swift test --filter OnboardingRedesignTests` passes the practice phase, waveform scaling, discard and Finish test cases and the existing dictation lifecycle tests pass. Evidence: onboarding-view.swift:1822 tryItView practice phases and discard tests with render 39b-onboarding-try.
- [x] T017 Build Board 6 Finish and wire completion: `You’re ready, <name>`, the `Quick reference` card rows for the selected workflows through `MuesliListRow` and `MuesliShortcutHint`, the chosen shortcut cap and model-ready line, `Back` and `Open Meetings`, and completion through `completeOnboarding` with the summary default preserved after the old meeting summary and calendar steps move to Settings (`A/onboarding-view.swift`, `A/onboarding-setup-state.swift`, `A/muesli-controller.swift`, `T/onboarding-redesign-tests.swift`). Verify: `swift test --filter OnboardingRedesignTests` passes the finish rows per use case and `swift test --filter OnboardingFlowTests` passes the completion destination cases. Evidence: onboarding-view.swift:2140 finishView and :2212 finishOnboarding with tests and render 39c-onboarding-done.
- [x] T018 Remove the retired old step views and copy, the old meeting summary and calendar access onboarding wiring, the old one-at-a-time permission UI and dead state, while keeping model preparation continuation and completion defaults covered by tests (`A/onboarding-view.swift`, `A/onboarding-flow.swift`, `A/onboarding-progress.swift`, `A/muesli-controller.swift`). Verify: `rg -n 'Meeting Summaries|Bring your meetings into|PERMISSION|Permission \\(displayIndex|Change Shortcut|Other models' A/onboarding-view.swift A/onboarding-flow.swift` prints no matches and `swift test --filter 'OnboardingFlowTests|OnboardingProgressTests|OnboardingRedesignTests'` passes. Evidence: retired old step strings scan returned no matches and the three onboarding suites pass.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Tests, docs, renders, build, gates, validation and review

- [x] T019 Register `OnboardingFlowTests`, `OnboardingProgressTests` and `OnboardingRedesignTests` in `scripts/fork.sh` `TEST_FILTERS` and extend `ScreenshotReferenceRenderTests` with six deterministic onboarding fixtures at 800 by 560 for Welcome, Speech model, Shortcut, Access, Try it and Finish (`scripts/fork.sh`, `T/screenshot-reference-render-tests.swift`). Verify: `rg -n '  Onboarding(Flow|Progress|Redesign)Tests' scripts/fork.sh` prints three lines inside `TEST_FILTERS` and both `PKT/scratch/gate1.log` and `PKT/scratch/gate2.log` list `Suite "OnboardingFlow" passed`, `Suite "OnboardingProgress" passed` and `Suite "OnboardingRedesign" passed`. Evidence: scripts/fork.sh TEST_FILTERS lists the three onboarding suites and screenshot fixture renders six deterministic 800 by 560 states.
- [x] T020 Update the feature catalog onboarding and onboarding-permissions entries, the MUE-210 manual testing playbook scenario, the pending changelog and changelog index, `app/ARCHITECTURE.md`, the app READMEs and the design-system docs for the new flow, copy, sources and tests, re-point moved catalog anchors and run the four checkers (`app/feature-catalog/app-shell/onboarding.md`, `app/feature-catalog/app-shell/onboarding-permissions.md`, `app/manual-testing-playbook/app-shell/onboarding.md`, `app/changelog/v0.1.1.0.md`, `app/changelog/README.md`, `app/ARCHITECTURE.md`, `app/README.md`, `DS/README.md`, `DS/DESIGN.md`). Verify: the catalog, playbook, convention and README image checkers print their baselines with no new violations and the onboarding catalog entries name the new window size, steps and copy. Evidence: scratch/checkers.log shows catalog 1 known violation, playbook 0, convention 0 and README images PASS.
- [x] T021 Re-take the six onboarding renders at 800 by 560 (`36-onboarding-welcome`, `37-onboarding-model`, `38-onboarding-shortcut`, `39-onboarding-access`, `39b-onboarding-try`, `39c-onboarding-done`) from the deterministic fixtures, retire the `38-onboarding-hotkey` and `39-onboarding-permissions` pictures and rows, update `index.md` and `contact-sheet.html`, and record a side-by-side check of each render against its approved board with render paths and result in `PKT/scratch/board-check.md` (`app/assets/screenshots/screens/dark/`, `app/assets/screenshots/screens/index.md`, `app/assets/screenshots/screens/contact-sheet.html`, `specs/system/010-app-fork-improvements/115-design-review-wave/003-onboarding/scratch/board-check.md`). Verify: `python3 specs/system/010-app-fork-improvements/112-merged-meetings-browser/scripts/check_set.py app/assets/screenshots` prints `RESULT: PASS`, all six files exist and `board-check.md` names six board comparisons with results. Evidence: scratch/render.log wrote 14 pictures with exit 0, scratch/check-set.log RESULT: PASS, old onboarding pictures and rows removed, scratch/board-check.md has six rows.
- [x] T022 Build the app with the shared cache (`scripts/fork.sh build`) and capture the bound log in `PKT/scratch/build.log`. Verify: the fork `ok` line and `build exit=0` print under `head=<sha>`. Evidence: scratch/build.log carries head=89abfcf669364a9a6e74d642bcf7384a35dcd393, the fork ok line and build exit=0.
- [x] T023 Run the full gate twice from the final tree with the bound head and capture `PKT/scratch/gate1.log` and `PKT/scratch/gate2.log`. Verify: both logs end `gate exit=0`, report zero failures and equal test counts at or above 3234 tests, and list the `OnboardingFlow`, `OnboardingProgress` and `OnboardingRedesign` suites passed. Evidence: scratch/gate1.log and scratch/gate2.log both end gate exit=0 with `Test run with 3307 tests in 302 suites passed` and the three onboarding suites passed.
- [x] T024 Update `tasks.md` evidence, `checklist.md` proofs, `acceptance-criteria.md` statuses and `implementation-summary.md` with the files changed and verification, run `validate.sh <folder> --strict --no-recursive` and run `scripts/done-check.sh` capturing `PKT/scratch/done-check.log`. Verify: the validator prints exactly one `RESULT: PASSED` and the done-check prints no automated `FAIL`, with only operator manual and VoiceOver rows open. Evidence: packet records updated, strict validator prints RESULT: PASSED and scratch/done-check.log prints no automated FAIL.
- [x] T025 Run the Mistral review of the component architecture, code style and comments, record its findings and fixes in `PKT/scratch/mistral-review.md`, apply every P0 and P1 fix, and re-run the build, both gates, the renders, the checkers, strict validation and the done-check after the last fix (`PKT/scratch/mistral-review.md`, the changed `A/`, `T/`, `DS/` and `specs/` files). Verify: `PKT/scratch/mistral-review.md` records the component architecture review, the code style review and the comments review with no open P0 or P1 finding and the final logs after the last fix carry the passing build, two equal gate counts at or above 3234 tests, six renders, checker baselines, `RESULT: PASSED` and no automated done-check `FAIL`. Evidence: scratch/mistral-review.md records architecture, style and comments reviews with all P0 and P1 findings fixed and no open finding.
- [x] T026 Write this child's six board rows into the wave board ledger at `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`, set equal to the six approved source boards in `proposals/astra-2026-12-19/onboarding` (Welcome, Model, Shortcut, Access, Try and Done) and keeping the other children's rows intact. Each row records `child` as `003-onboarding`, `sourceId` (Welcome, Model, Shortcut, Access, Try or Done), `sourceHash` (the SHA-256 of `proposals/astra-2026-12-19/onboarding/project/<Name>.dc.html`), `viewport` 800x560, `proposedRegion`, `fixture`, `state`, `productionRoute`, `owner`, `test`, `render` (the render path `app/assets/screenshots/screens/dark/<shot>.png` where Welcome is `36-onboarding-welcome`, Model is `37-onboarding-model`, Shortcut is `38-onboarding-shortcut`, Access is `39-onboarding-access`, Try is `39b-onboarding-try` and Done is `39c-onboarding-done`), `renderHash` (the SHA-256 of that PNG), `codeSha` (the 40 hex build head), `sideBySideDecision` (`Pass` with any difference and its fix named in `fixes`) and `fixes` (a list, empty when none) (`specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`). Verify: `bash PKT/scripts/done-check.sh 2>&1 | grep -c '^OK board ledger'` prints 1 and `python3 -m json.tool specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` exits 0. Evidence: board-ledger.json holds six complete rows for 003-onboarding and done-check leg 9 reports OK.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] Every P0 and P1 task line is ticked with evidence and no `[B]` blocked task remains.
- [x] `acceptance-criteria.md` has every criterion Met except the operator manual and VoiceOver row, and `checklist.md` lines carry their proof.
- [x] The build, both gates, six re-taken renders with side-by-side checks, checkers, strict validation, done-check and Mistral review are recorded on the final tree.
- [x] Operator manual and VoiceOver checks stay open for the operator after an install when nothing is recording.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Working checklist**: `checklist.md`
- **Closure gate**: `acceptance-criteria.md`
- **Done check**: `scripts/done-check.sh`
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

- [x] CHK-101 [P0] Requirements documented in `spec.md` with all six approved boards, the Mobbin research, the board ledger and CC-14 mapped
- [x] CHK-102 [P0] Approach defined in `plan.md` and the approved boards and `DESIGN-NOTES.md` read
- [x] CHK-103 [P1] Child 011 shared foundation and `DESIGN.md` read and the build baseline recorded at the branch head
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] Sources and tests compile and the convention checker reports its baseline
- [x] CHK-111 [P0] No raw colour, radius, spacing, type or motion literal is added above the `design-system-baseline.tsv` ratchet, and any new shared value lives in a component metric or theme role
- [x] CHK-112 [P0] No native `NSMenu`, `NSPopUpButton`, SwiftUI `Menu`, `.pickerStyle(.menu)`, `.contextMenu` or `.popover` menu is added
- [x] CHK-113 [P1] Code comments explain the durable why only and name no packet, task, requirement or acceptance id
- [x] CHK-114 [P1] No search highlight call site or private search tinting is added to onboarding sources, and the parent 115 ledger's call sites stay untouched
- [x] CHK-115 [P0] Common actions stay always visible and clickable, Command-K remains the power path, no onboarding action is reachable only through a shortcut menu, Return stays reserved for typing and no native dropdown or shortcut menu is added
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] `OnboardingFlowTests`, `OnboardingProgressTests` and `OnboardingRedesignTests` are registered in `scripts/fork.sh` `TEST_FILTERS` and pass in both gates
- [x] CHK-121 [P0] `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignSystemComponentsTests`, `DesignSystemAtomTests`, `DesignSystemMoleculeTests`, `DesignSystemOrganismTests`, `DesignTokenExportTests`, `DesignSystemConventionTests` and `MuesliModeStyleTests` pass
- [x] CHK-122 [P0] Both gate runs pass with zero failures and equal counts at or above 3234 tests
- [x] CHK-123 [P0] Six onboarding renders at 800 by 560 are committed, the old 640 by 520 shots are retired, and `check_set.py` passes with plain `python3`
- [x] CHK-124 [P0] A side-by-side check of each render against its approved board is recorded with render paths and result
- [x] CHK-125 [P1] The three original design gaps and the adopted Mobbin patterns per step are proven by tests and the recorded board check
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No real name, email address, meeting title, private content or third-party image is tracked in the packet, fixtures or renders
- [x] CHK-131 [P0] No cloud, account, sharing, sync, install, push or live library access is added
- [x] CHK-132 [P1] Dark only, with no light appearance branch and no preference that changes appearance
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P0] Design system `components.json`, A1 component folders with README pages, relative Swift and gallery symlinks and dedicated gallery renders, README five-heading entries, HTML catalogue, `DESIGN.md` sections and token export are updated and aligned
- [x] CHK-141 [P0] Feature catalog, MUE-210 playbook scenario, pending changelog, changelog index, ARCHITECTURE and app READMEs name the new flow and copy, with anchors re-pointed
- [x] CHK-142 [P0] Catalog, playbook, convention and README image checkers keep their baselines
- [x] CHK-143 [P0] `validate.sh <folder> --strict --no-recursive` prints `RESULT: PASSED` and `scripts/done-check.sh` prints no automated `FAIL`
- [x] CHK-144 [P1] Open questions and defaults from `spec.md` section 8 are restated in `implementation-summary.md`
- [x] CHK-145 [P0] The six board ledger rows for Welcome, Model, Shortcut, Access, Try and Done are complete in `../board-ledger.json`, set equal to the six approved source boards, with source id and source hash, 800 by 560 viewport, render path and render hash, code SHA and side-by-side decision
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:review -->
## Review

- [x] CHK-150 [P1] The Mistral review of component architecture is recorded, checks the atom, molecule and organism tiers, one shared component per pattern, no page-local copies and resolves its P0 and P1 findings
- [x] CHK-151 [P1] The Mistral review of code style is recorded, checks sk-code style and the app's Swift and SwiftUI conventions, and resolves its P0 and P1 findings
- [x] CHK-152 [P1] The Mistral review of comments is recorded, checks that comments explain the durable why and name no packet or task id, and resolves its P0 and P1 findings
<!-- /ANCHOR:review -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-160 [P1] New shared components live under `app/muesli-native/sources/muesli-native-app/design-system/` and their A1 component folders with `README.md`, relative Swift and gallery symlinks and dedicated gallery renders live under `app/design-system/components/<name>/`
- [x] CHK-161 [P1] Packet docs, scripts and logs live in the packet folder and its ignored `scratch/` folder, and no file outside the planned paths changed
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 18 | 18/18 |
| P1 Items | 11 | 11/11 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-19
<!-- /ANCHOR:summary -->
