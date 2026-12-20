---
title: "Implementation Summary: Phase 115/003-onboarding"
description: "The approved onboarding redesign landed in the design lane: seven steps in six views at 800 by 560 with the Setup rail, four use-case cards, model compare cards with background download progress, live shortcut keyboard preview, shared permissions and meetings view, live practice dictation and Finish quick reference, with design-system components, tests, re-taken renders, board ledger rows and packet records."
trigger_phrases:
  - "onboarding redesign implementation summary"
  - "phase 115 003 onboarding implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/115-design-review-wave/003-onboarding"
    last_updated_at: "2026-12-19T17:20:00Z"
    last_updated_by: "design-003"
    recent_action: "Implemented the approved onboarding redesign, rendered the six boards and recorded verification"
    next_safe_action: "Operator runs the manual checks in the installed app after the integrator lands the branch"
    blockers: []
    key_files:
      - "scratch/build.log"
      - "scratch/gate1.log"
      - "scratch/gate2.log"
      - "scratch/render.log"
      - "scratch/board-check.md"
      - "scratch/manual.md"
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "Model choices in first run: Parakeet Unified and Parakeet v3 only, other models stay on the Models page"
      - "Old meeting summary and calendar steps: leave onboarding and live in Settings, Finish opens Meetings or Dictations"
      - "Set up later: skips ungranted permissions and continues to the next active step or Finish"
      - "Use-case-specific steps: active steps derive from the chosen capabilities with matching counts"
      - "Permission rows: real OnboardingPermissionGate requirements in the shared row anatomy"
      - "Practice result: discarded and never saved"
      - "Progress schema: schema five migration maps old raw steps to the six-view flow"
      - "Render names: six 800 by 560 pictures replace the four old renders and retire the two old rows"
      - "Operator checks: deferred to the operator after an install"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary: Phase 115/003-onboarding

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 003-onboarding |
| **Completed** | 2026-12-19 |
| **Level** | 2 |
| **Status** | Done: closed on 2026-12-19 in the design lane, manual checks in the running app and VoiceOver deferred to the operator |
| **Code commit** | `b39d27e7815fdf65b65b78097cbd16578bc48732` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

### Flow, schema and window

- `app/muesli-native/sources/muesli-native-app/onboarding-flow.swift:7` holds `OnboardingFlow` with the seven `Step` raw values at line 34, `orderedSteps` at line 139, six view mapping at line 167, shared setup steps model at line 196, next and previous step navigation at lines 204 and 213 and completion destination at line 227. Dictation and voice notes order `[0,1,2,3,5,6]`, meetings only orders `[0,1,3,4,6]` and the full use cases order `[0,1,2,3,4,5,6]`. The shared Permissions and Meetings pair counts `4–5 of 7` and `3–4 of 5`.
- `app/muesli-native/sources/muesli-native-app/onboarding-progress.swift:90` stores `OnboardingProgress` with schema five at line 91, `meetingStartChoiceRawValue` at line 106 and old raw step migration at line 176 (`0->0`, `1->1`, `2->2`, `3->3`, `4->5`, `5->6`, `6->6`).
- `app/muesli-native/sources/muesli-native-app/onboarding-window-controller.swift:30` opens the window at 800 by 560, passes the saved meeting start choice at line 175 and reads the prompt preference for a fresh setup at line 185.
- `app/muesli-native/sources/muesli-native-app/muesli-controller.swift:6444` extends `completeOnboarding` with the meeting start choice, writes `showMeetingDetectionNotification` at line 6468 and opens the completion tab at line 6520. `dictationAudioSessionManager` at line 498 stays private, and `onboardingDictationTestPowerLevel()` at line 16732 reads its live power for the practice waveform.

### Six views and live state

- `app/muesli-native/sources/muesli-native-app/onboarding-view.swift:243` composes the 196 point Setup rail and the six views. The view builders are Welcome at line 492, Speech model at line 648, Shortcut at line 1198, the shared access view at line 1376, Try it at line 1712 and Finish at line 2034. Completion is at line 2105 and the shared access view always scrolls at line 237 so four permission rows stay reachable.
- `app/muesli-native/sources/muesli-native-app/onboarding-setup-state.swift:12` holds `OnboardingMeetingStartChoice`. `OnboardingRenderFixture` is at line 237, `OnboardingSetupState` at line 270, the shared-unit download byte line at line 481, the shortcut preview selection and reconciliation helpers at lines 522 and 529 and the finish quick reference rows at line 801.
- Welcome and Speech model cards use the shared `MuesliCard` with selected fill and border roles. The Speech model view uses the real `controller.downloadModelForOnboarding` lifecycle with snapshot percentage, byte line, time left, pause that cancels the backend transfer, resume, failure Retry and background continuation after Finish.
- Shortcut uses the existing `HotkeyConfig` and local key monitor with the enlarged `MuesliKeyCap` preview, pressed cap fill, left and right modifier distinction, Escape restore and release-to-set.
- Permissions and Meetings share one view. Rows come from `OnboardingSetupState.permissionRows` and `OnboardingPermissionGate`, render through `MuesliListRow` setup rows with `Allowed` or `Off` and `Allow access`, poll every second, use the existing native prompts and guides, and persist the `Ask me` or `Manual` choice through the compact `MuesliSegmentedControl`.
- Try it uses the existing dictation test lifecycle callbacks, live microphone power through `MuesliController.onboardingDictationTestPowerLevel()`, a static envelope under Reduce Motion, provisional transcript, held shortcut cap, `Finish test` and the discard `MuesliNotice`. It never writes practice audio or transcript to the library.
- Finish shows the trimmed name, the quick reference rows through `MuesliListRow` and `MuesliShortcutHint` for the chosen workflows, the ready model line and `Open Meetings`.

### Design system components and docs

- `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-setup-steps.swift:8` adds `MuesliSetupStep`, `MuesliSetupStepsModel` at line 37, `MuesliSetupStepsLogic` at line 56 and `MuesliSetupSteps` at line 103. Its manifest entry is tier 2 with the model names, all slots, its A1 folder `app/design-system/components/setup-steps/README.md`, relative symlinks and dedicated gallery.
- `design-system/atoms/muesli-key-cap.swift:12` adds preview and chip styles with the glyph, name, width and pressed slots. `muesli-list-row.swift:64` adds setup accessories, layout at line 111 and setup row rendering at line 292.
- `muesli-pane-header.swift:18` adds the setup heading metrics and style at line 28. `muesli-action-bar.swift:17` adds the setup footer metrics, style at line 13 and setup bar at line 88. `muesli-segmented-control.swift:46` adds the setup size. `muesli-field-style.swift:106` adds optional setup field sizing.
- Updated `app/design-system/components.json` to 61 components, the component index and contact sheet generator, the README entries, HTML catalogue, `DESIGN.md` onboarding section and component pages. Updated the feature catalog onboarding and permissions entries, calendar access, the MUE-210 playbook scenario, the pending changelog and its index, `app/ARCHITECTURE.md`, the app READMEs and the test README. Repointed moved catalog anchors and fixed the checker baseline to one known agent-terminal violation.

### Tests, renders and records

- Extended `OnboardingFlowTests`, `OnboardingProgressTests`, the design-system component, atom, molecule, organism and manifest tests, the screenshot fixtures and the new `OnboardingRedesignTests`. Registered all three onboarding suites in `scripts/fork.sh` `TEST_FILTERS`.
- Retook the six onboarding renders at 800 by 560, retired `38-onboarding-hotkey.png` and `39-onboarding-permissions.png`, added the `setup-steps.png` gallery and refreshed the changed component galleries, both indexes and both contact sheets.
- Wrote the six board rows for child `003-onboarding` into `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` and recorded the six side-by-side results in `scratch/board-check.md`.
- Updated `spec.md`, `tasks.md`, `checklist.md`, `acceptance-criteria.md`, `description.json` and `graph-metadata.json`.

### Review

`scratch/mistral-review.md` records the component architecture, code style and comments review. P1 fixes moved welcome and model card chrome onto shared `MuesliCard`, removed a recursive accessory dispatch in `MuesliListRow`, restored the theme NSColor role in the window controller and made the shared access view scroll. No P0 or P1 finding remains open.

### Review round 1 fixes

- Restored the shared boxed focus ring on the Welcome name field by removing the ring suppression from `muesliField` (`app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-field-style.swift:111`) and moving the field sizing into `MuesliFieldStyle.SetupMetrics` at line 20.
- Removed the page-local `OnboardingType`, `OnboardingLayout` and `OnboardingSetupMetrics` tables. The view reads `MuesliTheme` type, spacing, radius and glyph roles, the onboarding type roles and setup length roles are exported in `tokens.json` through `muesli-theme.swift:31` and `:104`, and shared components own their metrics (`MuesliFieldStyle.SetupMetrics`, `MuesliListMetrics.setupControlRowHeight` at `muesli-list-row.swift:46`, `MuesliListMetrics.setupRowHeight`, `MuesliSetupStepsLogic`, `MuesliActionBar.SetupMetrics` and `MuesliPaneHeaderSetupMetrics`).
- The meeting setup card now composes `MuesliListRow` with the `setup` layout and its `trailing` slot (`onboarding-view.swift:1456`). `MuesliSetupSteps.Metrics` drops its two unread constants. The dead `shouldSchedulePermissionAdvance`, `canGoBack`, `completionButtonTitle(for:)` and unused onboarding metrics are deleted. The shortcut preview derives cap indices, key names and cap labels from `HotkeyConfig` (`onboarding-setup-state.swift:533` and `:551`), the modifier helpers live beside the recorder (`hotkey-shortcut-recorder.swift:87`) and the Finish label follows `OnboardingFlow.completionTab` (`onboarding-view.swift:2028`).

### Review round 2 fixes

- Reconciled the tracked modifier key codes with the current event flags through `HotkeyConfig.reconciledModifierKeyCodes` (`app/muesli-native/sources/muesli-native-app/hotkey-shortcut-recorder.swift:107`) and kept the shown preview key through a combination key press in `OnboardingSetupState.reconciledShortcutPreview` (`app/muesli-native/sources/muesli-native-app/onboarding-setup-state.swift:521`). The right-side canonical `previewModifierKeyCodes` mapping is removed, so a held left Command, Option or Shift keeps its side, name and cap while the chord records. `OnboardingRedesignTests` covers a held left modifier while a second key is pressed, stale modifier codes dropping and no right-side key being invented.
- `OnboardingFlow.previousStep` now collapses steps that map to the same view (`app/muesli-native/sources/muesli-native-app/onboarding-flow.swift:213`), so Back from the shared Permissions and Meetings view lands on the preceding distinct view. `OnboardingFlowTests.backSkipsDuplicateAccessStep` covers both shared-pair use cases and the Finish and Welcome edges.
- Reworded the byte progress comment to state the durable unit constraint without naming a design board (`app/muesli-native/sources/muesli-native-app/onboarding-setup-state.swift:472`). The moved feature catalog anchors point at the new lines in `app/feature-catalog/app-shell/onboarding.md:55` and `onboarding-permissions.md:42` and `:43`.

### Review round 3 fixes

- Deleted the unused `OnboardingSetupState.shortcutName(for:)` pass-through, which had no call sites and only returned `hotkey.label` (`app/muesli-native/sources/muesli-native-app/onboarding-setup-state.swift:562` now holds `practiceSubtitle`). The shortcut preview reads `HotkeyConfig.label` through the remaining key name and cap label helpers at lines 546 and 551.
- Reworded the done-check base comment to name the scratch base-sha file instead of a task id (`specs/system/010-app-fork-improvements/115-design-review-wave/003-onboarding/scripts/done-check.sh:25`), and confirmed `check-comment-hygiene.sh` exits 0 on the touched files.
- Repointed the permissions catalog anchor from line 581 to the `permissionRows` declaration at line 577 (`app/feature-catalog/app-shell/onboarding-permissions.md:43`) and kept the catalog baseline at one known violation.

### Review round 4 fixes

- Scaled the preview `MuesliKeyCap` width with `rem(width ?? Metrics.previewDefaultWidth)` (`app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-key-cap.swift:103`) while the height already uses `rem()`. The onboarding shortcut preview passes raw points at `app/muesli-native/sources/muesli-native-app/onboarding-view.swift:1253`, the atom documents the unzoomed width at line 36, and the design-system README and component page describe the internal scaling, and `DesignSystemAtomTests` asserts the expression.
- Reworded the plain-button allowlist reason for `onboarding-view.swift` to name the selectable card buttons that draw their own chrome (`app/muesli-native/tests/muesli-tests/design-system-convention-tests.swift:161`).
- Kept `dictationAudioSessionManager` private (`app/muesli-native/sources/muesli-native-app/muesli-controller.swift:498`) and moved the power reading to the internal `onboardingDictationTestPowerLevel()` controller method at line 16732. The onboarding view extension is removed and the practice waveform call is unchanged.

### Review round 5 fixes

- On 2026-12-20 the Shortcut monitor began passing other windows and uncaptured keyboard events back to AppKit. The onboarding window sets its delegate at `app/muesli-native/sources/muesli-native-app/onboarding-window-controller.swift:146`. The monitor checks it at `app/muesli-native/sources/muesli-native-app/onboarding-view.swift:1300` and consumes Escape and captured keys. The recorder tracks the accepted key through repeats and release at `app/muesli-native/sources/muesli-native-app/hotkey-shortcut-recorder.swift:29`. Regression coverage at `app/muesli-native/tests/muesli-tests/onboarding-redesign-tests.swift:202` includes Space, Return, Tab, Command-Q and overlapping keys.
- Setup symbols and swatches use the glyph token directly at `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift:282` and line 289. The token already applies zoom at `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift:149`.

### Review round 6 fix

On 2026-12-20 the Speech model step began showing the supplied pause status or “Download paused” when no status is available. Only active downloads promise to continue during setup. See `onboarding-setup-state.swift:127`, `:369` and `:447`. The view falls back to the phase title at `onboarding-view.swift:810`. The assertions at `onboarding-redesign-tests.swift:156` and `:167` cover a paused snapshot without a message and a pause with a custom status before a snapshot arrives.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:verification -->
## Verification Evidence

- Build: `scratch/build.log` carries `head=b39d27e7815fdf65b65b78097cbd16578bc48732`, the fork `ok` line with signature, `com.muesli.app`, no update feed, LocalVQE, fork settings, fork markers and Shortcuts metadata, and `build exit=0`.
- Gates: `scratch/gate1.log` and `scratch/gate2.log` carry `head=b39d27e7815fdf65b65b78097cbd16578bc48732` and both end with `gate exit=0`, `Test run with 3310 tests in 302 suites passed` in both runs, zero failures and the `OnboardingFlow`, `OnboardingProgress` and `OnboardingRedesign` suites passed.
- The Speech model render in `scratch/render.log` matches the active download PNG byte for byte. The paused state is covered by the download presentation tests. The screenshot check in `scratch/check-set.log` passed for all 274 images with no blank images, missing links or missing contact sheet entries.
- Checkers: `scratch/checkers.log` records catalog entries=280 anchors=1123 violations=1 (known agent-terminal row), playbook scenarios=280 entries=280 violations=0, convention violations=0 and README images `RESULT: PASS`.
- The Model row in `115-design-review-wave/board-ledger.json` points to the verified revision. Its render hash is unchanged. The other five boards retain their previous render revision.
- Done-check and validation: `scratch/done-check.log` reports OK for all automated legs with only the operator Manual and VoiceOver rows open. The strict validator log prints `RESULT: PASSED`.
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

- Seven steps run in six views at 800 by 560, with Permissions and Meetings sharing the access view and the count labels `4–5 of 7` and `3–4 of 5`.
- Onboarding progress uses schema five, maps old raw steps to the six-view flow and persists the meeting start choice.
- The shared Permissions and Meetings view always scrolls so four permission rows keep the Meeting setup card and footer reachable.
- The window completion signature opens Meetings when the chosen use case includes meetings and Dictations otherwise.
- Design-system setup pieces stay shared: `MuesliSetupSteps`, `MuesliKeyCap` preview and chip styles, `MuesliListRow` setup layout, `MuesliPaneHeader` setup style, `MuesliActionBar` setup footer, `MuesliSegmentedControl` setup size and configurable `MuesliFieldStyle`.
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The implementation landed on branch `bd-003` from design base `c15b6179ad05baff023bf8b5a7064246c2f98e87` in code commit `b39d27e7815fdf65b65b78097cbd16578bc48732`, after review round 1 fixed the focus ring, metric tokens, shared meeting row and dead helpers, review round 2 fixed the shortcut preview side tracking, the shared Back step and the byte progress comment, review round 3 deleted the dead shortcut name helper, reworded the done-check base comment and repointed the permissions catalog anchor and review round 4 scaled the key cap preview width inside the atom, reworded the plain-button allowlist reason and kept the dictation audio session private. Round 5 restored keyboard navigation during shortcut recording and corrected setup icon scaling. Round 6 corrected paused download messages and refreshed the Speech model render. Renders, board ledger rows and packet records landed in follow-up commits with the same child Spec trailer. The fork build ran with the dedicated bd-003 cache, the render used the dedicated render cache and both gate runs used the recovery cache pool, and the lane never pushed or installed.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

- Manual checks in the running app and VoiceOver checks stay deferred to the operator after an install.
- The render harness draws deterministic fixtures instead of the live permissions, microphone or model download of the machine.
- The lane does not install, push or drive the live application.
<!-- /ANCHOR:limitations -->

---

<!-- ANCHOR:gaps -->
## Recorded Defaults and Gaps

The defaults from `spec.md` section 8 are restated in the frontmatter above and were implemented as planned. There is no recorded blocking gap. Manual checks in the running app and VoiceOver checks are the only open items and belong to the operator after an install.
<!-- /ANCHOR:gaps -->

---

<!-- ANCHOR:operator -->
## Operator-Only Manual Checks

The operator rows stay unticked in `scratch/manual.md`: confirm the window at 800 by 560 and its six views, native name field input, card multi-select and Everything restore, real model download and pause and retry, live shortcut preview and Escape, real permission prompts and polling and meeting choice persistence, live practice and discard behavior, Finish quick reference and completion destination, Reduce Motion behavior and VoiceOver reading of the rail, access rows, cards, key caps, segmented control and quick reference. The lane never installed, pushed or drove the live app.
<!-- /ANCHOR:operator -->

---

<!-- ANCHOR:integrator -->
## Integrator Requests

- The wave board ledger now holds six rows for `003-onboarding` alongside the existing `011-component-library-and-search-highlight` rows. Keep both sets when the parent ledger is merged.
- Update the parent 115 phase map row for `003-onboarding` from Planned to Done at the code commit when the phase parent records are aligned.
- The parent and sibling docs that still mention the old four onboarding render names should point at the six new render names and the 800 by 560 window.
- The packet `scripts/done-check.sh` leg 1 now starts its commit count from the design branch head recorded in `scratch/base-sha` or the `origin/design` merge base, so sibling planning commits are not counted as this child's build commits.
<!-- /ANCHOR:integrator -->
