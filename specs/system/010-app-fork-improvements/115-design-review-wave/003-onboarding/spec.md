---
title: "Feature Specification: Phase 3: onboarding"
description: "The approved first-run onboarding redesign: seven steps in six views at 800 by 560, with the coral diamond Setup rail, a full-width welcome with four use-case cards, two side-by-side speech model cards with background download progress, a live dictation shortcut keyboard preview, one shared permissions and meeting setup view, a live practice dictation and a finish view that lists the shortcuts for the chosen workflows. Requirements come from the six approved proposal boards and the Mobbin onboarding research, with original design for the three gaps those sources do not cover."
trigger_phrases:
  - "onboarding redesign"
  - "first run setup"
  - "speech model download"
  - "dictation shortcut preview"
  - "mobbin onboarding patterns"
  - "permissions and meetings setup"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core + level2-verify | v2.4 -->
# Feature Specification: Phase 3: onboarding

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator approved all 69 design review boards to build on 2026-12-19 |
| **Status** | Done: closed on 2026-12-19 in the design lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-19 |
| **Branch** | `bd-003` build branch from the design base `c15b6179ad05baff023bf8b5a7064246c2f98e87` |
| **Parent Spec** | `../spec.md` |
| **Phase** | 3 of 12 |
| **Predecessor** | `../002-insights-bklit-charts/spec.md` |
| **Successor** | `../004-library-pages/spec.md` |
| **Design** | `proposals/astra-2026-12-19/onboarding/` with six approved boards in `png/`, exact HTML sources in `project/*.dc.html`, `project/canvas.json` and `DESIGN-NOTES.md`, plus `proposals/astra-2026-12-19/mobbin-onboarding-research.md` |
| **Handoff Criteria** | 011-component-library-and-search-highlight has landed the shared foundation this child consumes. This child builds the approved first-run flow, updates the design system manifest, A1 component folders with README pages, relative Swift and gallery symlinks and dedicated gallery renders, the README index, HTML catalogue and DESIGN.md sections, re-renders its six screens and records a side-by-side check against each approved board with its six board ledger rows in `../board-ledger.json`, passes the fork build and two full gates at or above the baseline with zero failures, and its `scripts/done-check.sh` passes every automated leg with only operator manual and VoiceOver rows open |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 3** of the design review wave phase parent 115 in the app fork improvements track. It plans and later builds the onboarding redesign from the six approved proposal boards (`Welcome`, `Model`, `Shortcut`, `Access`, `Try` and `Done`) and the Mobbin onboarding research the operator directed on 2026-12-19.

**Scope Boundary**: the onboarding window and its six views, the onboarding flow and progress records behind them, the shared design-system components and tokens they consume, the onboarding tests, the re-taken onboarding renders, and the feature catalog, playbook, changelog, architecture and design-system docs that name the setup flow.

It does **not** change any other screen, the shared search highlight or any search surface (onboarding has none), the bklit charts, any settings page behavior, the installed app or anything outside this Mac.

**Dependencies**:
- `../spec.md` section 5 cross-cutting requirements CC-1 to CC-15, including CC-13 the board ledger, CC-14 common actions always visible and clickable and CC-15 design system first, and especially the build order that lands `011-component-library-and-search-highlight` first.
- `app/design-system/DESIGN.md` created by child 011, the design system tokens in `app/design-system/tokens`, `app/design-system/components.json`, the A1 component folders with their README pages, relative Swift and gallery symlinks and dedicated gallery renders, the README index and `muesli-design-system.html`.
- The approved onboarding boards and `proposals/astra-2026-12-19/onboarding/DESIGN-NOTES.md`, plus `proposals/astra-2026-12-19/mobbin-onboarding-research.md`.
- The current onboarding lifecycle: `OnboardingView`, `OnboardingFlow`, `OnboardingProgress`, `OnboardingWindowController`, `OnboardingPermissionGate`, model download and preparation, the dictation test lifecycle, the accessibility permission guide and the shared components named in section 7.

**Deliverables**:
- Six approved onboarding views in the 800 by 560 window with the 196 point Setup rail and 71 point action bar.
- The seven-step flow in six views, with the shared Permissions and Meetings view and the Finish view.
- New and updated shared design-system components, manifest entries, A1 component folders with README pages, relative Swift and gallery symlinks and dedicated gallery renders, README and HTML catalogue entries, DESIGN.md sections and tests.
- Updated onboarding tests registered in the fork gate, six re-taken renders at 800 by 560 with a side-by-side board check recorded, the six onboarding board rows written to `../board-ledger.json`, aligned docs, build, two gates and a passing strict validation with the done-check's automated legs green.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement

The current first-run setup opens a 640 by 520 window with no setup rail, no brand mark from the app's own coral diamond and a row of equal pagination dots that carries no meaning. The welcome cards are cramped into two 132 point columns, the model step hides the language and speed tradeoff behind one collapsed card and an `Other models` disclosure, the shortcut step shows a text label and a Change Shortcut button instead of the keys being pressed, the permission step asks one permission at a time with a `Permission N of 4` counter and hides the rest of the access picture, and the later meeting summary and calendar access steps are separate asks of their own. There is no live practice screen with the chosen shortcut, microphone level and provisional transcript, and there is no finish view that tells the person what to do next and which shortcuts matter for the workflows they chose.

The operator approved all six onboarding boards to build on 2026-12-19 and asked that onboarding draw on Mobbin patterns while keeping the app's own style. The approved boards replace the cramped welcome, the single model card, the static shortcut label, the one-at-a-time permission counter and the separate finish into one calm seven-label Setup rail with six views: Welcome, Speech model, Shortcut, Permissions and Meetings shared, Try it and Finish. The Mobbin research covers welcome, use-case cards, practice dictation and finish patterns, and leaves three gaps that need original design: the model download screen, the shortcut recording field with key caps that fill as keys are pressed, and the macOS Accessibility and Screen Recording permission screens.

### Purpose

Build the approved first-run flow at 800 by 560 with the design system first: one shared `MuesliSetupSteps` component for the Setup rail, an extended `MuesliKeyCap` for the enlarged selected keyboard preview, the shared card, field, list row, segmented control, notice and action bar pieces, and the exact approved copy, sizes and structure from the six boards. Preserve the app's local-only, dark-only, single-user character, its real permission gate and model preparation lifecycle, its keyboard and accessibility behavior and Reduce Motion, and finish with a Finish view that opens Meetings and lists the shortcuts for the chosen workflows.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Command run at base head `bb70798c` in the design-003 lane on 2026-12-19:

```text
$ rg -n "baseContentSize = CGSize" app/muesli-native/sources/muesli-native-app/onboarding-window-controller.swift
30:    private static let baseContentSize = CGSize(width: 640, height: 520)
$ rg -n "case (welcome|model|hotkey|permissions|dictationTest|meetingSummary|calendarAccess) = " app/muesli-native/sources/muesli-native-app/onboarding-flow.swift
26:        case welcome = 0
27:        case model = 1
28:        case hotkey = 2
29:        case permissions = 3
30:        case dictationTest = 4
31:        case meetingSummary = 5
32:        case calendarAccess = 6
$ rg -c "private var (welcomeStep|modelStep|hotkeyStep|permissionsStep|dictationTestStep|meetingSummaryStep|calendarAccessStep): some View" app/muesli-native/sources/muesli-native-app/onboarding-view.swift
7
$ rg -n "let steps: \[" app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift
1823:        let steps: [(Int, String)] = [(0, "welcome"), (1, "model"), (2, "hotkey"), (3, "permissions")]
```

The current window opens at 640 by 520, the flow keeps seven old-order steps with a separate meeting summary and calendar access step, the view has seven step view builders, and the screenshot render suite draws only four onboarding steps because the later steps need the microphone.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- The onboarding window at 800 by 560 at 100 percent with the 196 point Setup rail and the shared footer action bar, while keeping the existing zoom and scroll behavior.
- The new shared `MuesliSetupSteps` design-system component for the Setup rail: coral diamond waveform app mark, `Transcriber` wordmark, `Setup` header, `N of M` count, seven named steps with completion marks and current states including the shared Permissions and Meetings current pair, and the persistent `On this Mac` privacy block.
- Board 1 Welcome: the heading, subtitle, full-width `Your name` field through `MuesliFieldStyle`, `What will you use it for?` with `Select all that apply` and the four selectable use-case cards `Voice notes`, `Dictation`, `Meetings` and `Everything`, preserving the existing multi-select and Everything semantics.
- Board 2 Speech model: the two side-by-side cards for `Parakeet Unified` (recommended, English, Instant dictation, ~565 MB) and `Parakeet v3` (25 languages, Fast dictation, For multilingual meetings, ~450 MB) with the selected card style, plus the download row, progress bar, `350 of 565 MB`, `About 18 seconds left`, pause control and `The download will continue while you finish setup.` line, and the download states needed for real use.
- Board 3 Shortcut: the recording panel with `Recording shortcut` and `Esc to cancel`, the enlarged keyboard preview built from `MuesliKeyCap` values (`command`, space, `command`, `option` selected, `control`) that fill as keys are pressed and distinguish left and right modifiers, the selected key name `Right Option`, the line `Release to set this key`, and the `Supported keys` chips `fn`, `⌃ Control`, `⌥ Option`, `⇧ Shift`, `⌘ Command`.
- Board 4 Permissions and Meetings shared view: the `Set up access on your Mac` heading, `You can change these permissions later in System Settings.`, the permissions card with `MuesliListRow` rows for purpose, status (`Allowed` or `Off`) and action (`Allow access`), the real `OnboardingPermissionGate` requirements for the chosen use case, and the `Meeting setup` card with `When a call starts`, `Choose when to start taking notes.` and the `MuesliSegmentedControl` choice `Ask me` and `Manual`.
- Board 5 Try it: the `Try dictation` heading, live `Listening` state with timer, microphone device label, waveform bars driven by the live microphone level in the recording token, provisional transcript, the held shortcut key cap with `Held` and `Esc to cancel`, the discard `MuesliNotice` (`This practice recording and transcript won’t be saved.`), the unavailable or skip path, and the states needed to practice and finish.
- Board 6 Finish: `You’re ready, <name>`, the next-action copy, the `Quick reference` card with one row per chosen workflow action and its shortcut caps, the model-ready line, `Open Meetings` and `Back`.
- The seven-step flow in six views: Welcome, Speech model, Shortcut, Permissions and Meetings shared, Try it and Finish, with use-case-driven active steps, shared current group `4–5 of 7`, Back preserving choices, resume and migration from saved progress, and Finish opening Meetings or Dictations per the chosen use case.
- Mobbin pattern adoption per step, the three avoided patterns, and the three original design gaps named in section 7.
- Design-system updates: `Setup steps` manifest entry, A1 component folder `app/design-system/components/setup-steps/README.md` with relative symlinks to its Swift file and dedicated gallery PNG, README entry and HTML catalogue section, `MuesliSetupStepsModel`, changes to Key cap, Shortcut hint, List row, Pane header and Action bar entries, folders and dedicated galleries as needed, DESIGN.md sections the surface touches, tokens only, and the manifest, token export and convention tests staying green.
- Tests for OnboardingFlow, OnboardingProgress and the new view and component logic, registered in `scripts/fork.sh` `TEST_FILTERS`, updated screenshot fixtures, six re-taken renders at 800 by 560, the side-by-side board check record, the six onboarding board rows in `../board-ledger.json`, the feature catalog, manual testing playbook, changelog, architecture, README and design-system docs, the fork build, two full gates, strict validation and the packet records.

### Out of Scope

- Any redesign of another surface or any change to the bklit charts in 002.
- Any search surface or search highlight call site. Onboarding shows no search results, the parent section 5.1 ledger lists no onboarding call site, and this child adds none. The shared search highlight from 011 is not duplicated here.
- Any account, sign-in, upsell, trial, team invite or mobile pairing flow. The app is local and single-user.
- Any cloud, sync, sharing or remote service. Everything stays on this Mac.
- Any native `NSMenu`, `NSPopUpButton`, SwiftUI `Menu`, `.pickerStyle(.menu)`, `.contextMenu` or `.popover` used as a menu. Any menu goes through `MuesliActionPanel` or the existing `MuesliPopUpButton` where a language choice is genuinely needed.
- A new speech model, a new download transport or a new permission type. The flow uses the existing model catalog, download and preparation lifecycle and `OnboardingPermissionSnapshot`.
- Building or installing the app in this planning run. The build lane owns implementation, renders, gates and closure. No push to a remote, install or release.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/muesli-native/sources/muesli-native-app/onboarding-view.swift` | Modify | Replace the step views with the six approved boards, Setup rail host, footer action bar, live practice and Finish view, remove pagination dots and one-at-a-time permission counters |
| `app/muesli-native/sources/muesli-native-app/onboarding-flow.swift` | Modify | New step model, ordered steps per use case, shared Permissions and Meetings step handling, count labels, Back and Set up later rules, Finish destination |
| `app/muesli-native/sources/muesli-native-app/onboarding-progress.swift` | Modify | Schema migration for saved step values, persisted meeting start choice and model preparation resume fields the new flow needs |
| `app/muesli-native/sources/muesli-native-app/onboarding-window-controller.swift` | Modify | Base content size 800 by 560, zoom clamping and initial state for the six views |
| `app/muesli-native/sources/muesli-native-app/muesli-controller.swift` | Modify | Finish and complete-onboarding defaults after the old summary and calendar steps move out of setup, model preparation continuation |
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-setup-steps.swift` | Create | `MuesliSetupSteps` Setup rail component and its pure step model `MuesliSetupStepsLogic` |
| `app/muesli-native/sources/muesli-native-app/onboarding-setup-state.swift` | Create | Pure `OnboardingSetupState` view-state model behind the six boards and their tests |
| `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-key-cap.swift` | Modify | Enlarged and selected key cap preview with modifier label, `MuesliShortcutHint` use for finish quick reference |
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift` | Modify | Trailing status and action accessory needed by permission rows and quick-reference rows |
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-pane-header.swift`, `design-system/organisms/muesli-action-bar.swift` | Modify | Setup header and footer variants if their current sizes cannot express the approved 24 over 14 heading and 71 point action bar |
| `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-card.swift` | Modify | Selectable card styling only if the selected fill and border need a shared parameter instead of a caller pair |
| `app/muesli-native/sources/muesli-native-app/models.swift` | Modify | Only if the `Ask me` and `Manual` choice needs a named config value |
| `app/muesli-native/tests/muesli-tests/onboarding-flow-tests.swift`, `onboarding-progress-tests.swift` | Modify | New step order, shared view, advance, migration, permission gate and download resume tests |
| `app/muesli-native/tests/muesli-tests/onboarding-redesign-tests.swift` | Create | Pure view state tests for the six boards, component model tests and Keyboard preview states |
| `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` | Modify | Six onboarding board fixtures at 800 by 560 with deterministic permission, microphone, download and model-ready states |
| `app/muesli-native/tests/muesli-tests/design-system-components-tests.swift`, `design-system-atom-tests.swift`, `design-system-molecule-tests.swift`, `design-system-organism-tests.swift`, `design-system-manifest-tests.swift` | Modify | `MuesliSetupSteps` model and rail cases, key cap preview and shortcut hint cases, list row accessory cases, pane header and action bar setup metric cases, and manifest parity for new and changed axes, slots and page paths |
| `scripts/fork.sh` | Modify | Register `OnboardingFlowTests`, `OnboardingProgressTests` and `OnboardingRedesignTests` in `TEST_FILTERS` |
| `app/design-system/components.json`, `README.md`, `muesli-design-system.html`, `DESIGN.md`, `components/<name>/README.md` with relative Swift and gallery symlinks, `app/assets/screenshots/components/dark/*`, `app/assets/screenshots/components/index.md`, `app/assets/screenshots/components/contact-sheet.html` | Modify/Create | New `Setup steps` A1 component folder `components/setup-steps/README.md` with relative symlinks to its Swift file and dedicated gallery PNG and its dedicated gallery render, updated Key cap, Shortcut hint, List row, Pane header and Action bar entries, folders, manifest axes and slots, README index, HTML catalogue and DESIGN.md sections, tokens export only if a new theme role lands |
| `app/design-system/tokens/tokens.json`, `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift` | Modify only if needed | Export a new theme role through `DesignTokenExportTests`, otherwise unchanged and the golden stays passing |
| `app/feature-catalog/app-shell/onboarding.md`, `onboarding-permissions.md` | Modify | New flow, copy, steps, sources, tests and re-pointed anchors |
| `app/manual-testing-playbook/app-shell/onboarding.md` | Modify | MUE-210 scenario updated to the seven-step flow, 800 by 560 window and new button copy |
| `app/changelog/v0.1.1.0.md`, `app/changelog/README.md`, `app/ARCHITECTURE.md`, `app/README.md` | Modify | Onboarding change record, file map and architecture notes |
| `app/assets/screenshots/screens/dark/36-onboarding-welcome.png` through `39c-onboarding-done.png`, `index.md`, `contact-sheet.html` | Modify/Create | Six re-taken onboarding renders at 800 by 560, retired 640 by 520 pictures and updated indexes |
| `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` | Modify | Add the six onboarding board rows Welcome, Model, Shortcut, Access, Try and Done, set equal to the approved boards and preserving the other children's rows |
| `specs/system/010-app-fork-improvements/115-design-review-wave/003-onboarding/` | Modify | Packet records updated by the build lane with evidence, implementation summary, logs and done-check results |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

Source counts for this child: 6 approved proposal boards, 0 audit High findings, 0 audit Medium findings and 0 audit Low findings because children 001 to 003 come from proposal boards only. The Mobbin onboarding research adds patterns and three original design gaps. Section 7 carries the exact board copy, sizes and structure and the pattern mapping each requirement refers to.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The onboarding window opens at 800 by 560 at 100 percent zoom with a 196 point Setup rail on the left and a 604 point content column holding a 540 point inner column, and every view ends in a 71 point action bar with 32 point side padding. The window still follows zoom and clamps to the screen with scrolling when capped. The rail follows section 7.1: coral diamond waveform mark with `Transcriber`, `Setup` and the `N of 7` or `4–5 of 7` count, the seven named steps `Welcome`, `Speech model`, `Shortcut`, `Permissions`, `Meetings`, `Try it` and `Finish` with completion check, current light numbered circle and selected plate, upcoming dim circle, and the persistent `On this Mac` privacy block with lock glyph and `Your audio and text stay on this device.`. The rail is one shared `MuesliSetupSteps` component. |
| REQ-002 | Board 1 Welcome shows the `Welcome to Skilled Transcriber` heading, the `Turn conversations into notes and dictate into any app on your Mac.` subtitle, the `Your name` label and a full-width name field with leading person glyph and the typed value through `MuesliFieldStyle`, with the existing focus, typing, IME, undo, paste and submit behavior. The welcome content uses the full 540 point column rather than the old cramped 132 point card grid. |
| REQ-003 | Board 1 Welcome shows `What will you use it for?` with `Select all that apply` and four equal cards in two columns with a 12 point gap: `Voice notes` with `Record a thought in the app`, `Dictation` with `Speak into any text field`, `Meetings` with `Get transcripts and summaries`, and `Everything` with `Set up all three workflows`, each with its Phosphor glyph and check box. A selected card uses the board's selected fill and border and a white filled check box, and keyboard focus and VoiceOver selected traits stay intact. The existing multi-select semantics stay: capability toggles union, `Everything` toggles all three choices and restores the prior selection when turned off, and Continue is disabled until the trimmed name is non-empty. |
| REQ-004 | Board 2 Speech model shows the `Choose a speech model` heading, the `The same model transcribes your meetings and dictation on this Mac.` subtitle and two equal cards side by side with a 12 point gap: `Parakeet Unified` with `~565 MB`, `English`, `Instant dictation` and the `Recommended` badge selected by default, and `Parakeet v3` with `~450 MB`, `25 languages`, `Fast dictation` and `For multilingual meetings`. Selection is single-choice, the selected card uses the board's selected fill and border with the filled radio dot, and passing the model choices to the existing backend selection keeps compatibility checks and incompatibility copy available. |
| REQ-005 | Board 2 Speech model shows the download block for the selected model: download glyph, `Downloading <model name>`, percentage, pause control, 6 point progress track with fill, the byte progress line `350 of 565 MB`, the time-left line `About 18 seconds left`, and `The download will continue while you finish setup.`. A model already on disk shows its ready state instead of a download. Starting setup or changing model begins the existing model preparation lifecycle, Continue advances while the download runs in the background, pause and resume work, failures show an error with Retry, and the download continues through later steps and after Finish through the existing preparation continuation. Percent, byte progress and time left come from the real download snapshot, not fixed values. |
| REQ-006 | Board 3 Shortcut shows the `Set your dictation shortcut` heading, the `Hold a key to dictate. Release it to insert the text at your cursor.` subtitle, the recorder panel with the coral live dot, `Recording shortcut`, `Esc to cancel`, and the enlarged keyboard preview built from `MuesliKeyCap` values and the `MuesliKeyCap` preview style: the caps `⌘ command`, space, `⌘ command`, `⌥ option` and `⌃ control` at the board widths and 56 point height, with the pressed cap in the light selected style, the selected key name `Right Option` and the line `Release to set this key`. The caps fill as keys are pressed, right and left modifiers are distinguished, releasing a supported modifier sets the shortcut, Escape cancels and restores the previous shortcut, and the existing hold and combination shortcut behavior and `HotkeyConfig` validation stay intact. The `Supported keys` row shows the chips `fn`, `⌃ Control`, `⌥ Option`, `⇧ Shift` and `⌘ Command`. |
| REQ-007 | Board 4 Permissions and Meetings shows the shared `Set up access on your Mac` heading, the `You can change these permissions later in System Settings.` subtitle, and one permissions card whose rows use `MuesliListRow` anatomy with a leading glyph, title, purpose line and trailing status or action. The rows cover the real permissions the chosen use case requires through `OnboardingPermissionGate`: `Microphone` (`Hear your voice for dictation and meetings.`), `Accessibility` (`Insert dictated text into other apps.`), `Screen Recording` (`Capture other speakers’ audio in calls.`) or the `System Audio` equivalent depending on the capture path, `Input Monitoring` with its own purpose when push-to-talk needs it, and only rows that apply to the chosen use case. A granted permission shows a success check and `Allowed`. A missing permission shows its status and an `Allow access` action. Pressing the action requests the existing native prompt or opens the existing System Settings guide, shows a waiting state while macOS asks, and polling flips the row to `Allowed` on its own. The existing permission snapshot, resume gate and restart requirement stay authoritative. |
| REQ-008 | Board 4 Permissions and Meetings shows the `Meeting setup` heading and card with the people glyph, `When a call starts`, `Choose when to start taking notes.` and a `MuesliSegmentedControl` with `Ask me` and `Manual`, `Ask me` selected by default. The choice persists to the existing meeting prompt preference and neither choice ever starts a recording automatically. The card and control appear only when the chosen use case includes meetings. |
| REQ-009 | The onboarding flow runs the seven steps named on the rail in six views: Welcome, Speech model, Shortcut, the shared Permissions and Meetings view, Try it and Finish. The approved dictation-and-meetings fixture shows all seven steps with `1 of 7` through `7 of 7` and `4–5 of 7` while Permissions and Meetings share one view. Active steps follow the chosen use case as the current flow does, the rail shows the active steps for that use case, and the shared view shows whichever of Permissions and Meetings apply. Back preserves every choice, the footer shows the board's primary and secondary buttons (`Back`, `Continue`, `Finish test`, `Open Meetings`) plus the Access `Set up later` quiet link, `Set up later` skips ungranted permissions without starting any recording and continues to the next active step or Finish, resuming a saved progress file lands on the equivalent new step without skipping known grants, and Finish opens Meetings or Dictations through `OnboardingFlow.completionTab`. |
| REQ-010 | Board 5 Try it shows the `Try dictation` heading, the `Hold Right Option and say a sentence. Release the key to finish.` subtitle with the chosen shortcut name substituted, and the practice card with the coral live dot and `Listening` label, elapsed timer, microphone device name and glyph, the live waveform of rounded coral bars driven by the live microphone input level, a divider, the provisional or final transcript in primary ink, the held shortcut key cap with `Held` and `Esc to cancel`. The card shows the states the flow needs: idle before the key is held, listening while held, processing and transcription settling, success with the text, and the unavailable or error state offering Retry or Skip. The discard `MuesliNotice` line `This practice recording and transcript won’t be saved.` sits below the card, the practice audio and transcript are never saved to the library, and Try it can be skipped when the model or microphone is unavailable. Finish test advances to Finish. |
| REQ-011 | Board 6 Finish shows `You’re ready, <name>` with the trimmed name, the `Open Meetings to take notes, or switch to another app and start dictating.` subtitle, the `Quick reference` heading with `Shortcuts` trailing, one card of `MuesliListRow` rows with glyphs, title, detail and trailing shortcut caps for the selected workflows, a status line `Parakeet Unified is ready on this Mac.` with the selected model name, and the buttons `Back` and `Open Meetings`. With dictation and meetings selected the quick reference lists `Dictate into any app` (`Hold to speak, then release to paste.`, `Hold` and the chosen shortcut cap such as `⌥ Right Option`), `Join and transcribe` (`Start your next scheduled meeting.`, `⌘ T`), `Ask about a meeting` (`Find answers in the transcript.`, `⌘ J`) and `Open actions` (`See what you can do on the current page.`, `⌘ K`). Rows follow the selected workflows, the shortcut caps use `MuesliShortcutHint` or the shared key cap so shown and handled keys stay one value, and `Open Meetings` completes onboarding on the destination from `completionTab`. |
| REQ-012 | The Mobbin research directs the flow as section 7.6 records: every adopted pattern named per step is visibly used, the three avoided patterns are absent (no account, upsell, trial or team step, no pre-ticked data-sharing toggle, and no equal-weight anonymous dot row or per-permission counter), and the three original design gaps (the model download screen, the shortcut recording field with filling key caps, and the macOS Accessibility and Screen Recording permission screens with waiting states) are built as approved. |
| REQ-013 | The design system is updated first and every shared piece lives once. `Setup steps` is added to `app/design-system/components.json` with Swift type `MuesliSetupSteps`, its file, model, slots and README and HTML anchors, following the 011 A1 layout: one component folder `app/design-system/components/setup-steps/` holding `README.md` with the five headings, relative symlinks with Git mode 120000 to its implementing Swift file under `app/muesli-native/sources/muesli-native-app/design-system/<tier>/` and to its dedicated gallery PNG under `app/assets/screenshots/components/dark/`, manifest `page` set to `components/setup-steps/README.md`, manifest `gallery` set to the extensionless `setup-steps`, and a dedicated gallery render in the component index and contact sheet. Key cap, Shortcut hint, List row, Pane header and Action bar entries, component folders, dedicated gallery renders and axes are updated for the changes this surface makes, and the flat `components/<name>.md` pages are not used. `app/design-system/DESIGN.md` sections this surface touches (tokens in use, layout, type, motion, component tiers and onboarding surfaces) are updated. The manifest parity, unlisted view, catalog folder and symlink, token export and convention tests pass with zero findings, and any new shared metric or theme role lives in the component metrics or theme and exports to `tokens.json`, never as a raw value. |
| REQ-014 | No native dropdown, menu or picker is added. Tokens only: no raw colour, radius, spacing, type or motion literal is added above the `design-system-baseline.tsv` ratchet, and the convention and mode style checks keep their baselines. Dark only, local only: no cloud, account, sharing, sync or network flow is added and no light appearance branch exists. |
| REQ-015 | No real name, email address, meeting title or private content appears in tracked code, tests, packet docs, fixtures or renders. The renders use invented names such as Avery and `Halvik` fixture text. No em dash and no semicolon appears in prose, docs, notes, copy or commit messages. New code comments explain the durable why only and never name a packet, task, requirement or acceptance id. The onboarding sources add no search highlight call site and delete none of the parent ledger's call sites, since none live here. |
| REQ-016 | The app keeps its accessibility, keyboard, focus, IME, undo and Reduce Motion behavior: every new control has a VoiceOver label, value where stateful, and hint where an action needs one, the selected and completed states read in words and not by colour alone, focus order follows the visual order, the name field keeps native text input, and transitions, the live waveform and any press or hover feedback honour `accessibilityReduceMotion`. |
| REQ-017 | Tests cover the new flow and views: `OnboardingFlowTests` and `OnboardingProgressTests` are updated for the seven new steps, the shared Permissions and Meetings view, `4–5 of 7` grouping, Back and Set up later, Finish destination, schema migration and permission gate resume, and a new `OnboardingRedesignTests` suite covers the pure state of the six boards (welcome card selection and Everything toggle, model cards and download formatting and states, keyboard preview key mapping and Esc cancel, permission row status and action, meeting `Ask me` and `Manual`, practice states and discard, finish quick-reference rows per workflow, window and rail metrics). The suites are registered in `scripts/fork.sh` `TEST_FILTERS` and run in both gates. |
| REQ-018 | The feature catalog (`app/feature-catalog/app-shell/onboarding.md` and `onboarding-permissions.md`), the manual testing playbook (`app/manual-testing-playbook/app-shell/onboarding.md` MUE-210), the pending changelog and changelog index, `app/ARCHITECTURE.md` and the app READMEs name the new flow and copy, moved anchors are re-pointed, and the catalog, playbook, convention and README image checkers keep their baselines. |
| REQ-019 | Six onboarding renders at 800 by 560 replace the four 640 by 520 onboarding pictures: `36-onboarding-welcome`, `37-onboarding-model`, `38-onboarding-shortcut`, `39-onboarding-access`, `39b-onboarding-try` and `39c-onboarding-done`. They are drawn from deterministic fixture states so the Permissions, Try it and Finish views render in the test host without a real microphone or prior grant. The screenshots `index.md` and `contact-sheet.html` are updated, the retired `38-onboarding-hotkey` and `39-onboarding-permissions` rows are gone, `check_set.py` passes with plain `python3`, and `implementation-summary.md` records a side-by-side check of each render against its approved board with render paths and result. |
| REQ-020 | The fork build prints its `ok` line with `build exit=0`. Two full gate runs pass with zero failures, equal test counts at or above 3234 tests and the onboarding suites passing. `validate.sh <folder> --strict --no-recursive` prints `RESULT: PASSED`. `scripts/done-check.sh` passes every automated leg. The build lane completes a Mistral review of the component architecture, code style and comments, fixes every P0 and P1 finding and records the review and its outcome. |
| REQ-022 | Common actions are always visible and clickable. Every onboarding action (`Back`, `Continue`, `Set up later`, `Finish test`, `Open Meetings`, `Allow access`, download pause and retry and every view action) is a visible native button in the view or the 71 point footer action bar, never reachable only through a shortcut menu, and the child adds no native dropdown, context menu or shortcut-only action. Command-K remains the app's power path and onboarding adds no Command-K action of its own. Return stays reserved for typing, so the `Your name` field keeps its native text input and Return does not submit the step. |
| REQ-023 | Board ledger: this child's six rows for `Welcome`, `Model`, `Shortcut`, `Access`, `Try` and `Done` are written into the machine-readable board ledger at `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` and are set equal to its six approved source boards in `proposals/astra-2026-12-19/onboarding`. Each row records its unique source id and source hash, exact 800 by 560 viewport, proposed region for comparisons, fixture and state, production route, owner, test, actual render path (`36-onboarding-welcome` through `39c-onboarding-done` under `app/assets/screenshots/screens/dark/`) and render hash, code SHA, side-by-side decision and fixes. The build lane preserves the other children's rows, reviews in Dark at board size with the board's states, keyboard, accessibility and reduced motion, and a collage, screenshot viewer, repeated render or deferred board cannot close this child. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-021 | Manual and VoiceOver checks that need the installed app stay deferred to the operator and are the only open items in the child done-check. No install, push or remote write happens in this lane. |

### Open Questions and Defaults

The defaults taken in this non-interactive planning run are listed in section 8 and repeated in the summary. The operator may amend any of them before the build lane starts.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The six approved onboarding boards are built at 800 by 560 with exact copy, structure, sizes and states from section 7, each render passes a side-by-side check against its board, and the six board ledger rows in `../board-ledger.json` are complete and set equal to the six approved boards.
- **SC-002**: The seven steps run in six views, the shared Permissions and Meetings view counts as `4–5 of 7`, Back preserves choices, resume maps saved progress, and Finish opens Meetings or Dictations with the workflow shortcuts and the selected model message.
- **SC-003**: The Mobbin patterns named per step are used, the three avoided patterns are absent, and the three original design gaps are built and tested.
- **SC-004**: `MuesliSetupSteps` and the changed shared components are in the manifest in A1 component folders with README pages, relative Swift and gallery symlinks and dedicated gallery renders, in the README index, HTML catalogue and DESIGN.md, the manifest, catalog and convention tests pass, and no raw value or native menu is added.
- **SC-005**: The onboarding tests run in both gates, the fork build prints `ok`, two gate runs pass with zero failures and equal counts at or above 3234 tests, the six renders pass `check_set.py`, the docs and checkers keep their baselines, the Mistral review is recorded and `validate.sh --strict` prints `RESULT: PASSED`.
- **SC-006**: Every onboarding action is a visible native button in the view or footer action bar, no action is reachable only through a shortcut menu, no native dropdown or shortcut menu is added, Command-K stays the power path and Return stays reserved for typing.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Risk | Mitigation |
|------|------------|
| Storing new step raw values changes the meaning of an in-progress `onboarding-progress.json` | Bump the progress schema and test migration from every old step value and capability, keeping known grants and model metadata |
| The permission view shows fewer or more rows than the board's three exemplar rows | Keep `OnboardingPermissionGate` authoritative and render the rows the chosen use case needs in the board's row anatomy, with the approved fixture rendering the board's rows |
| The download screen would block progress or show fake numbers | Continue the existing background preparation lifecycle, read every value from the real snapshot, and keep pause, retry and already-downloaded states |
| Dropping the old meeting summary and calendar access steps changes existing setup behavior | Move those choices to Settings after setup, default the summary backend as today, record the decision in section 8 and prove completion in tests |
| The shortcut preview could misread left and right modifiers or steal keys | Reuse `HotkeyConfig` labels, key codes and the existing local event monitor, and test left and right modifiers, Esc cancel and release-to-set |
| The live practice view is hard to render in the test host because the microphone is unavailable | Give the view and flow pure state models and deterministic fixture states so all six renders are drawn without a real microphone or permission |
| Renumbering steps could break `OnboardingView.stepContentScrolls` and resume behavior | Update the scroll rule and tests with the new step list, call `resumeStep` and model-gated resume in the same flow and cover both in tests |
| The design system could grow page-local copies | Build `MuesliSetupSteps` as the shared rail, extend Key cap, List row, Pane header and Action bar in their shared files, and let the manifest and convention tests enforce the entries |
| The new flow touches strings and sources the catalog anchors point at | Re-point anchors, update the MUE-210 playbook scenario and keep the four checkers at their baselines |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

### 7.1 Common frame for all six boards

The approved HTML sources are 800 by 560 point boards with the one Dark appearance. Map their colours to existing theme roles and never to raw hex in code: page background `backgroundBase`, raised panel and action bar fill `backgroundRaised`, selected card and current step fill `surfaceSelected`, control fill `surfacePrimary`, hairline dividers and action bar top edge `listHairline`, borders `surfaceBorder` and `borderStrong`, primary fill and focus edge `accent`, ink on accent `onAccent`, primary ink `textPrimary`, secondary ink `textSecondary`, quiet ink `textTertiary` or `listAsh`, live recording dot and waveform `recording`, granted state `success` or `successText`, and destructive ink `destructiveText`.

- **Left setup rail, 195 points plus its 1 point right hairline**: top brand row at 24 point top and 16 point side margin with the 28 point coral diamond waveform mark and the 15 point semibold `Transcriber` wordmark in `textPrimary`. After 48 points comes the `Setup` label in 12 point semibold `textSecondary` on the left and the count `N of 7` (or `4–5 of 7` while Permissions and Meetings share a view) in 12 point medium `listAsh` on the right, with 20 point side margin and 12 point bottom gap. Seven rows follow at 40 point height, 2 point vertical margin, 8 point side margin, 12 point inner horizontal padding, 12 point icon-to-label gap, 6 point corner radius. Each row has a 20 point circular indicator with an 11 point semibold number or a 14 point check mark, and a 13 point label. A completed row uses a light indicator disk (`accent` fill and `onAccent` check), secondary text `textSecondary` at medium weight, and no row plate. The current row uses the selected plate `surfaceSelected`, a light `accent` numbered disk with `onAccent` ink, and white semibold label. When two adjacent steps share a view (Permissions and Meetings), both rows draw the current state and the count reads `4–5 of 7`. An upcoming row uses a transparent plate, a 1 point `listBorder` or `textTertiary` ring at 20 points, `listAsh` number, and `listAsh` medium label. The footer of the rail is pinned to the bottom above the action bar: a top hairline, 20 point side margins, 16 point top padding, a 16 point lock glyph with the 12 point semibold `On this Mac` title in `textPrimary`, and the 12 point regular line `Your audio and text stay on this device.` in `textSecondary` with 6 point gap.
- **Right content column, 604 points**: 32 point horizontal padding giving a 540 point inner column, 40 point top padding. Each view opens with a 24 point semibold title in `textPrimary` at 30 point line height with -0.6 point tracking, 8 point gap to a 14 point regular subtitle in `textSecondary` at 20 point line height, then a 32 point gap to the view content.
- **Footer action bar, 71 points**: fill `backgroundRaised`, 1 point `listHairline` top edge, 32 point horizontal padding, 12 point gap. Primary action sits at the trailing edge: 32 point height, 12 point horizontal padding, 8 point corner radius, `accent` fill, `onAccent` 600 label with a 16 point arrow glyph. Secondary `Back` sits at the leading edge on views two to six: 32 point height, 12 point horizontal padding, 8 point corner radius, `surfacePrimary` fill, 1 point `surfaceBorder`, `textPrimary` 600 label with a 15 point left arrow in `textSecondary`. On the shared Access view a quiet `Set up later` label in 13 point medium `textSecondary` sits 8 points left of the primary button.
- **Focus and VoiceOver**: every interactive card is a native button with its label and selected trait, the rail rows are reading-order text with state read in words (`Completed`, `Current`, `Upcoming`), the decorative marks are hidden, and the footer buttons are native buttons. No text is heavier than semibold, and nothing relies on hue alone.

### 7.2 Board 1: Welcome

- Title `Welcome to Skilled Transcriber`, subtitle `Turn conversations into notes and dictate into any app on your Mac.`.
- 32 point gap to the `Your name` label in 12 point semibold `textSecondary` at 18 point line height, 8 point gap to the full-width field. The field is 36 points tall, 8 point radius, `backgroundRaised` fill, focused `borderStrong` edge, 12 point horizontal padding, 8 point gap, an 18 point person glyph in `textSecondary` and the 14 point medium `textPrimary` value, through `MuesliFieldStyle`.
- 24 point gap to the header row: `What will you use it for?` in 14 point semibold `textPrimary`, spacer, `Select all that apply` in 12 point medium `listAsh`. 12 point gap to the two-column card grid with 12 point gap and equal widths across the 540 point inner column.
- Four cards, each 14 point vertical and 16 point horizontal padding, 8 point corner radius, with a top row holding the 20 point Phosphor glyph at the leading edge and a 15 point square check box at the trailing edge, then 12 point gap, then the 14 point semibold title in `textPrimary` and the 12 point regular subtitle in `textSecondary` at 18 point line height. Unselected: `backgroundRaised` fill, 1 point `surfaceBorder` edge, `textSecondary` glyph and an empty 15 point check box with 5 point corner radius, `listBorder` or `borderStrong` edge and `backgroundBase` fill. Selected: `surfaceSelected` fill, 1 point `accent` edge, `textPrimary` glyph and a filled `accent` check box with an `onAccent` check mark.
- Card copy in reading order: waveform glyph with `Voice notes` and `Record a thought in the app`, keyboard glyph with `Dictation` and `Speak into any text field`, people glyph with `Meetings` and `Get transcripts and summaries`, four-square grid glyph with `Everything` and `Set up all three workflows`. The selected fixture for the board has `Dictation` and `Meetings` selected and the name `Avery`.
- Footer: primary `Continue` with right arrow only. Continue is disabled while the trimmed name is empty.

### 7.3 Board 2: Speech model

- Title `Choose a speech model`, subtitle `The same model transcribes your meetings and dictation on this Mac.`.
- 32 point gap to two equal cards side by side with a 12 point gap, each 16 point padding, 8 point corner radius. Selected card: `surfaceSelected` fill, 1 point `accent` edge. Unselected card: `backgroundRaised` fill, 1 point `surfaceBorder` edge. Card header row: 14 point radio circle with an 8 point filled dot when selected (edge and dot `accent`, empty ring `textTertiary` otherwise), 14 point semibold model name in `textPrimary`, spacer, 12 point medium size label in `textSecondary`. 20 point gap to the feature rows: 16 point glyph in `textSecondary` with 8 point gap to 13 point medium `textPrimary` text, 8 point gap between rows. 16 point gap to the bottom slot: the selected card carries the `Recommended` badge in 11 point semibold on the raised badge surface, and the unselected card carries the 12 point regular `For multilingual meetings` line in `textSecondary`.
- Card copy: `Parakeet Unified` / `~565 MB` with globe glyph `English`, lightning glyph `Instant dictation` and the `Recommended` badge. `Parakeet v3` / `~450 MB` with globe glyph `25 languages`, lightning glyph `Fast dictation` and `For multilingual meetings`.
- 32 point gap to the download block: row with 18 point download glyph in `textSecondary`, 14 point semibold `Downloading <model name>` in `textPrimary`, spacer, 14 point semibold percentage in `textPrimary`, and a 28 point pause button at 12 point horizontal padding, 8 point radius, `surfacePrimary` fill, `surfaceBorder` edge, white ink and a 14 point pause glyph in `textSecondary`. 12 point gap to a 6 point tall track with 6 point radius in `listBorder` or the secondary track role, filled to the real percentage with `accent` and 6 point radius. 8 point gap to the progress line: 12 point medium `350 of 565 MB` on the leading edge and `About 18 seconds left` on the trailing edge in `textSecondary`. 20 point gap to the 13 point regular `The download will continue while you finish setup.` line in `textSecondary` at 19 point line height. All values come from the real download snapshot. A ready model shows its ready state instead, and a failed download shows the error and a Retry action.
- Footer: `Back` secondary leading, `Continue` primary trailing.

### 7.4 Board 3: Shortcut

- Title `Set your dictation shortcut`, subtitle `Hold a key to dictate. Release it to insert the text at your cursor.`.
- 32 point gap to the recorder panel: `backgroundRaised` fill, 1 point `surfaceBorder` edge, 8 point radius, 20 point padding. Top row: 7 point coral `recording` dot, 8 point gap, `Recording shortcut` in 12 point semibold `textPrimary`, spacer, `Esc to cancel` in 12 point medium `textSecondary`. 32 point gap to the keyboard preview row, centered, 6 point gap: five enlarged key caps from `MuesliKeyCap` with widths 76, 188 (the space bar), 76, 64 and 60 points and 56 point height, 8 point radius, 5 point vertical and 8 point horizontal padding, bottom content aligned trailing. A resting cap uses `surfacePrimary` fill, 1 point `surfaceBorder` edge, a 3 point bottom lip in `listBorder`, a 18 point medium `textSecondary` glyph and an 11 point medium `textSecondary` name. The pressed cap uses `accent` fill and edge, a 3 point `listAsh` bottom lip, the 18 point medium glyph and 11 point medium name in `onAccent`. The cap contents in order are `⌘` and `command`, an empty space bar, `⌘` and `command`, `⌥` and `option` (pressed in the board), `⌃` and `control`. 24 point gap to the 20 point semibold centered key name `Right Option` in `textPrimary`, 6 point gap to the 13 point regular centered `Release to set this key` in `textSecondary`.
- 24 point gap to `Supported keys` in 12 point semibold `textSecondary`, 10 point gap to a row of key cap chips with 8 point gap: `fn`, `⌃ Control`, `⌥ Option`, `⇧ Shift`, `⌘ Command`. Each chip has 3 point vertical and 6 point horizontal padding, 6 point corner radius, `surfacePrimary` fill, 1 point `surfaceBorder` edge, 12 point `textPrimary` text.
- Behavior: the step opens recording key presses for the shortcut. A supported modifier press fills its cap in the pressed style and names the side (for example `Right Option` or `Left Shift`) so left and right modifiers are distinct. Releasing sets the chosen key and keeps the rest of the existing shortcut semantics, including supported modifier keys `Left Cmd`, `Right Cmd`, `Fn`, `Left Ctrl`, `Right Ctrl`, `Left Option`, `Right Option`, `Left Shift`, `Right Shift` and any existing combination shortcut recording. Escape cancels recording and restores the previous shortcut. The keyboard preview is visible and driven by the real key press state, never fake animation.
- Footer: `Back` secondary, `Continue` primary.

### 7.5 Board 4: Permissions and Meetings shared view

- Title `Set up access on your Mac`, subtitle `You can change these permissions later in System Settings.`.
- 32 point gap to the permissions card: `backgroundRaised` fill, 1 point `surfaceBorder` edge, 8 point radius. Rows are 64 points tall with 16 point side margin and a 1 point `listHairline` divider between rows. Each row uses `MuesliListRow` with a 20 point Phosphor glyph in `textSecondary`, a 13 point semibold `textPrimary` title, a 12 point regular `textSecondary` purpose line at 18 point line height with 2 point gap, and a trailing status and action slot. A granted row shows a 15 point success check glyph and `Allowed` in 12 point semibold `successText`. A missing row shows its quiet status or `Off` in 12 point medium `listAsh` and an `Allow access` button at 28 point height, 12 point horizontal padding, 8 point radius, `surfacePrimary` fill, 1 point `surfaceBorder` edge, white semibold label. A waiting row shows a waiting state while macOS requests access. The rows cover the real permissions the chosen use case requires through `OnboardingPermissionGate`: `Microphone` with `Hear your voice for dictation and meetings.`, `Accessibility` with `Insert dictated text into other apps.`, `Screen Recording` with `Capture other speakers’ audio in calls.` (or the `System Audio` row when the Core Audio tap is the capture path), and `Input Monitoring` when push-to-talk needs it. The approved dictation-and-meetings board shows the `Microphone` and `Accessibility` rows `Allowed` and the `Screen Recording` row `Off` with `Allow access`. Requesting access keeps the existing native prompts, `AccessibilityPermissionGuideController` and System Settings guide behavior, the one-second status polling flips a row to `Allowed` on its own, and resuming or restarting after a macOS prompt keeps `OnboardingPermissionGate` authoritative.
- 24 point gap to the `Meeting setup` heading in 14 point semibold `textPrimary` at 20 point line height, 12 point gap to the meeting card: `backgroundRaised` fill, 1 point `surfaceBorder` edge, 8 point radius, 16 point side margin, 68 point row height. The row has the 20 point people glyph in `textSecondary`, 13 point semibold `When a call starts` in `textPrimary`, 12 point regular `Choose when to start taking notes.` in `textSecondary`, spacer, and a `MuesliSegmentedControl` with compact switch style and two segments `Ask me` (selected) and `Manual`. The control track uses `surfacePrimary` at 8 point radius and 3 point padding, the selected segment uses `accent` fill and `onAccent` label at 28 point height and 8 point radius, and the unselected segment uses `textSecondary`. The choice persists to the existing meeting start prompt preference and neither option starts a recording automatically.
- Footer: `Back` secondary leading, `Set up later` quiet label and `Continue` primary trailing. Continue advances when the required permissions for the chosen use case are granted, while `Set up later` skips ungranted permissions without starting a recording and continues to the next active step or Finish.

### 7.6 Board 5: Test dictation (Try it)

- Title `Try dictation`, subtitle `Hold Right Option and say a sentence. Release the key to finish.` with the chosen shortcut label substituted.
- 32 point gap to the practice card: `backgroundRaised` fill, 1 point `surfaceBorder` edge, 8 point radius, 24 point padding. Top row: 7 point `recording` dot, `Listening` in 13 point semibold `recording`, the elapsed timer such as `00:04` in 12 point medium `textSecondary` at 18 point line height, spacer, a 16 point microphone glyph in `textSecondary` and the device name such as `MacBook Pro Microphone` in 12 point medium `textSecondary`. 24 point gap to the live waveform of rounded 3 point wide `recording` bars on a 5 point pitch across the card width, centered vertically. 20 point gap to a 1 point `surfaceBorder` divider, 20 point gap to the 20 point medium `textPrimary` transcript line at 26 point line height, such as `Let’s move the Halvik design review to Friday`. 24 point gap to the bottom row: a key cap chip with 6 point radius, 3 point vertical and 6 point horizontal padding, `surfacePrimary` fill, 1 point `surfaceBorder` edge and the chosen shortcut label (`⌥ Right Option`), `Held` in 12 point medium `textSecondary`, spacer, `Esc to cancel` in 12 point medium `textSecondary`.
- 16 point gap below the card to the discard `MuesliNotice` line with a 16 point lock glyph in `textSecondary` and `This practice recording and transcript won’t be saved.` in 12 point regular `textSecondary` at 18 point line height. The practice recording and transcript are never written to the library.
- States: before holding the shortcut the card shows the idle prompt, while held it shows `Listening`, the timer, device name and live waveform driven by real microphone level, after release it shows a processing state until the transcription settles, then the text in primary ink and a success confirmation, and if the model or microphone is unavailable or the test fails it shows the existing error or retry copy with a Skip action. The timer and waveform update only while listening and honor Reduce Motion. The practice screen keeps the held shortcut behavior and Esc cancel from the existing dictation test lifecycle.
- Footer: `Back` secondary, `Finish test` primary with right arrow.

### 7.7 Board 6: Finish (Done)

- Title `You’re ready, Avery` built from the trimmed name, subtitle `Open Meetings to take notes, or switch to another app and start dictating.`.
- 32 point gap to the header row: `Quick reference` in 12 point semibold `textSecondary` and `Shortcuts` trailing in 12 point medium `listAsh`. 12 point gap to the quick-reference card: `backgroundRaised` fill, 1 point `surfaceBorder` edge, 8 point radius. Rows are 64 points tall with 16 point side margin and a 1 point `listHairline` divider between rows, using `MuesliListRow` anatomy: 20 point glyph in `textSecondary`, 13 point semibold `textPrimary` title, 12 point regular `textSecondary` detail with 2 point gap, spacer, trailing hint and shortcut cap in 12 point (`listAsh` hint, 6 point radius cap with 3 point vertical and 6 point horizontal padding, `surfacePrimary` fill, 1 point `surfaceBorder` edge, `textPrimary` text).
- Board copy with dictation and meetings selected: `Dictate into any app` / `Hold to speak, then release to paste.` / `Hold` and the chosen shortcut cap such as `⌥ Right Option`, with a keyboard glyph. `Join and transcribe` / `Start your next scheduled meeting.` / `⌘ T`, with a people glyph. `Ask about a meeting` / `Find answers in the transcript.` / `⌘ J`, with a chat bubble glyph. `Open actions` / `See what you can do on the current page.` / `⌘ K`, with a dots glyph. Rows follow the selected workflows, so a dictation-only setup does not list meeting shortcuts and a meetings-only setup does not list dictation shortcuts. Shortcut caps use `MuesliShortcutHint` or the shared key cap so the shown key and the handled key stay one value, and the dictation row repeats the shortcut chosen on the Shortcut step.
- 20 point gap below the card to the status line: 16 point success check glyph and `Parakeet Unified is ready on this Mac.` with the selected model name in 12 point medium `textSecondary`.
- Footer: `Back` secondary leading, `Open Meetings` primary trailing without the arrow glyph. `Open Meetings` completes onboarding and opens the destination from `OnboardingFlow.completionTab`, which is Meetings when the use case includes meetings and Dictations otherwise.

### 7.8 Mobbin pattern adoption, avoided patterns and original design gaps

Adopted patterns by step (names from `mobbin-onboarding-research.md`):

| Step | Adopted pattern | Source flow | How the approved board uses it |
|------|-----------------|-------------|--------------------------------|
| 1 Welcome | Big selectable cards with an icon, label, description and explicit check, and a primary action disabled until the choice is valid. One primary button and quiet secondary actions. | Granola and Descript for cards, Linear for one primary button and quiet skip | Four large use-case cards fill the 540 point column, selection uses a check box and selected surface, Continue stays disabled while the name is empty, and the brand mark sits in the rail |
| 2 Speech model | Calm loading and waiting copy from the loading-screen pattern only. This step is otherwise original design. | Superhuman "Getting ready" and Wispr Flow "this only takes a moment" for the calm wait | The two compare cards and the background download block are original designs for gap 1 |
| 3 Shortcut | Key caps as the main teaching object on an otherwise empty screen, and a line saying what to do. The live recording field is original design. | Linear key caps screen | Five enlarged caps fill the center, the line says `Release to set this key`, and the caps fill as keys are pressed for gap 2 |
| 4 Permissions and Meetings | Prime every permission with its reason and the privacy promise beside the ask, one primary action per view, and a quiet `Not now` or `Set up later` where the app can work without it. Write settings as a phrase with an inline control. | Wispr Flow microphone and Full Access priming, Granola `Not now`, Otter inline sentence settings | Every permission row states its purpose and status beside its action, the `On this Mac` privacy block stays persistent in the rail, and `Set up later` sits quiet in the footer. The `When a call starts` meeting control is written as a short sentence with an inline segmented control |
| 5 Try it | Practice is a real field with live feedback: waveform, input device name, `Listening`, a processing state and a success confirmation. A second ghost prompt is optional. | Wispr Flow live practice and Things "the tutorial is the product" | The live waveform, device name, timer, provisional text and held shortcut make the real dictation test the practice. The board keeps the practice discarded rather than saving it as a note |
| 6 Finish | A "you are ready" screen with two or three next actions as small cards and one button, plus the chosen shortcut kept handy | Linear "You're good to go", Wispr Flow "You're ready", Granola "You're all set up" | `You’re ready, Avery` opens with `Quick reference` rows for the selected workflows, repeats the chosen shortcut and model ready line, and one `Open Meetings` button |

Avoided patterns:

1. Account creation, upsell, trial, team invite or QR-to-mobile steps. None appears. The flow has no sign-in, pricing, trial, invite or pairing screen.
2. Pre-ticked data-sharing toggles. None appears. The privacy block is a statement with no toggle, and no data leaves this Mac.
3. Long equal-weight progress with anonymous dots or many segments and nested counters. The rail names the seven steps once with completion marks, the shared Permissions and Meetings view removes the per-permission counter and dot row, and no second progress widget sits inside a view.

Original design gaps:

1. **Model download screen**: no reviewed Mobbin flow shows a model download. Build the two compare cards (language, speed, size, recommended badge), the background download row with percentage, byte progress, time left and pause, the continue-while-downloading promise, the already-ready state and the retry state as the approved board and REQ-004 and REQ-005 describe.
2. **Shortcut recording field**: only Linear shows a static key caps screen. Build the enlarged key caps that fill as keys are pressed, tell left and right modifiers apart, show the selected key name and `Release to set this key`, set on release, cancel on Escape and list supported keys as the approved board and REQ-006 describe.
3. **macOS Accessibility and Screen Recording permission screens**: no Mobbin flow shows these system permissions. Build the shared permissions card with purpose, status and action rows, the `Allow access` request that opens the existing native prompt or System Settings guide, a waiting state that flips to `Allowed` by itself when macOS grants access, and recovery after a macOS restart as the approved board and REQ-007 describe.

### 7.9 Design-system component inventory

Components used from the shared library, and the changes this surface makes:

- **Setup steps (new)**: `MuesliSetupSteps` in `design-system/molecules/muesli-setup-steps.swift`, manifest entry `Setup steps`, tier 2 with model `MuesliSetupStepsLogic` and named slots for brand mark, brand title, section label, count label, step row, step indicator, step label and privacy block. Its A1 component folder `app/design-system/components/setup-steps/` holds `README.md` with the five headings, relative symlinks with Git mode 120000 to `muesli-setup-steps.swift` and its dedicated gallery PNG `app/assets/screenshots/components/dark/setup-steps.png`, manifest `page` `components/setup-steps/README.md` and `gallery` `setup-steps`. Follows Untitled UI React vertical progress steps for anatomy, and Raycast and Untitled UI for the rest of the app's styling. Reads the active steps from `OnboardingFlow` and the current state from the model, draws the `4–5 of 7` shared current pair, and owns the 195 point rail metrics.
- **Key cap and Shortcut hint (extend)**: `MuesliKeyCap` gains the enlarged preview variant used by the Shortcut board (size and pressed state, glyph and modifier name slot, board metrics), while the existing inline cap stays unchanged. `MuesliShortcutHint` keeps the shortcut text read once by VoiceOver and is used for finish quick-reference caps. Manifest axes, A1 component folders, dedicated gallery renders, README and HTML entries are updated for both.
- **Card (use)**: `MuesliCard(style: .inset)` for use-case cards, model cards, the recorder panel, the permissions card, the meeting card, the practice card and the quick-reference card. Selected states pass the selected fill and border roles as the existing card API allows.
- **Field (use)**: `MuesliFieldStyle` for the `Your name` field with the leading person glyph and native text input.
- **List row (extend)**: `MuesliListRow` for permission rows and quick-reference rows. Add the trailing status and action accessory this surface needs to the shared row enum or documented custom-row path, update the manifest axes, A1 component folder, dedicated gallery render, README and HTML entries.
- **Segmented control (use)**: `MuesliSegmentedControl` compact switch style for the `Ask me` and `Manual` meeting start choice.
- **Notice (use)**: `MuesliNotice` for the practice discard line, download failure and retry, and any inline status or warning, including the inaccessible practice state.
- **Pane header and Action bar (use or extend)**: `MuesliPaneHeader` and `MuesliActionBar` anchor each view as DESIGN-NOTES states. If their current title scale or bar height cannot express the approved 24 over 14 heading and 71 point action bar, add the setup variant to the shared component and document it rather than building page-local copies.
- **Button and Icon (use)**: `MuesliButtonStyle` primary, secondary and quiet kinds for footer and inline actions, and Phosphor icons through `MuesliIcon` for waveform, keyboard, people, grid, globe, lightning, microphone, accessibility, screen, lock, download, pause, check, arrows and the finish glyphs.
- **No chart roles**: onboarding has no bklit chart. The Try it waveform is a live microphone level indicator in `recording`, not a chart, so it uses no chart tokens and no bklit motion.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken in this non-interactive planning run, all pending the operator:

1. **Model choices in first run**: the approved board compares `Parakeet Unified` and `Parakeet v3` only. The remaining compatible models stay available on the Models page after setup and are not offered in onboarding.
2. **Old meeting summary and calendar steps**: the new six-view flow ends on Finish. The meeting summary provider choice and calendar access move to Settings after first run, and completion keeps today's default summary backend when no summary key was entered.
3. **`Set up later` meaning**: on the shared Access view it skips ungranted permissions without starting any recording and continues to the next active step or Finish, instead of ending onboarding immediately as the old permission step did.
4. **Use-case-specific steps**: the approved seven-step dictation-and-meetings fixture is the full flow. Other use cases keep the existing conditional behavior, so active steps are derived from the chosen capabilities and the rail shows the active steps with a matching count.
5. **Permission rows**: the approved board shows the `Microphone`, `Accessibility` and `Screen Recording` rows for the fixture. The real rows for the chosen use case come from `OnboardingPermissionGate`, including `Input Monitoring` and the `System Audio` equivalent when required, all in the same row anatomy.
6. **Practice result**: the approved board says the practice recording and transcript are not saved, so the practice is discarded rather than kept as a first note.
7. **Progress schema**: saved onboarding progress from the current schema migrates to the new step values without skipping known permission grants, and old step values map to the equivalent new step.
8. **Render names**: the six approved renders replace the four current onboarding pictures as `36-onboarding-welcome`, `37-onboarding-model`, `38-onboarding-shortcut`, `39-onboarding-access`, `39b-onboarding-try` and `39c-onboarding-done`, all 800 by 560, with the old `38-onboarding-hotkey` and `39-onboarding-permissions` rows retired.
9. **Gate baseline**: the build lane reads its own gate baseline at its branch head. The planning head records 3234 tests in 298 suites from the newest closed component-library evidence, so the floor is at or above 3234 tests with equal counts.
10. **Operator checks**: manual and VoiceOver checks in the installed app stay deferred to the operator. The lane never installs, pushes or drives the live app.

Open question for the operator: none blocks the plan. The defaults above may be amended before the build lane starts.
<!-- /ANCHOR:questions -->

---

## RELATED DOCUMENTS

- **Parent Spec**: `../spec.md` (phase map, cross-cutting requirements CC-1 to CC-15, search highlight ledger with no onboarding call site)
- **Board ledger**: `../board-ledger.json` (six onboarding rows Welcome, Model, Shortcut, Access, Try and Done, set equal to the approved boards)
- **Parent Packet**: `specs/system/010-app-fork-improvements`
- **Approved boards**: `proposals/astra-2026-12-19/onboarding/png/` (`Welcome.png`, `Model.png`, `Shortcut.png`, `Access.png`, `Try.png`, `Done.png`) and `project/*.dc.html`
- **Proposal notes**: `proposals/astra-2026-12-19/onboarding/DESIGN-NOTES.md` and `project/canvas.json`
- **Mobbin research**: `proposals/astra-2026-12-19/mobbin-onboarding-research.md`
- **Operator picks**: `proposals/astra-2026-12-19/operator-picks.md`
- **Current renders**: `app/assets/screenshots/screens/dark/` and `app/assets/screenshots/screens/index.md`
- **Design system**: `app/design-system/README.md`, `app/design-system/DESIGN.md`, `app/design-system/tokens/tokens.json`, `app/design-system/components.json` and `app/design-system/components/`
- **Model packets**: `specs/system/010-app-fork-improvements/112-merged-meetings-browser/` and `specs/system/010-app-fork-improvements/110-design-system-conformance/`
- **Implementation Plan**: `plan.md`
- **Tasks**: `tasks.md`
- **Checklist**: `checklist.md`
- **Acceptance Criteria**: `acceptance-criteria.md`
- **Done Check**: `scripts/done-check.sh`
