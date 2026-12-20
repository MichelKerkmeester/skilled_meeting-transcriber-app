---
title: "Onboarding"
description: "The approved first-run onboarding window at 800 by 560: seven steps in six views with the Setup rail, selectable use-case cards, speech model compare cards with background download progress, the shortcut keyboard preview, the shared Permissions and Meetings view, a live practice dictation and a Finish view with workflow shortcuts."
trigger_phrases:
  - "onboarding"
  - "welcome to Skilled Transcriber"
  - "first run setup"
  - "setup window"
  - "setup steps"
  - "speech model download"
  - "dictation shortcut preview"
  - "permissions and meetings"
  - "mobbin onboarding patterns"
version: 1.1.0.0
---

# Onboarding

## 1. OVERVIEW

The first-run onboarding window opens at 800 by 560 in the one Dark appearance. A 195 point Setup rail with a 1 point right hairline holds the coral diamond waveform mark, the Transcriber wordmark, the Setup count and the active steps, and ends in the persistent On this Mac privacy block. A 604 point content column holds the active view above a 71 point setup action bar.

The approved flow shows seven steps in six views: Welcome, Speech model, Shortcut, the shared Permissions and Meetings view, Try it and Finish. The Welcome heading reads "Welcome to Skilled Transcriber" with "Turn conversations into notes and dictate into any app on your Mac." and the Setup rail counts the active steps with `1 of 7` through `7 of 7` and `4–5 of 7` while Permissions and Meetings share one view.

A new user meets this window on the first launch. A user meets it again whenever a dashboard window is requested while setup is unfinished.

---

## 2. HOW IT WORKS

While `config.hasCompletedOnboarding` is false the app opens the onboarding window instead of the dashboard. `OnboardingFlow.orderedSteps` derives the active steps from the chosen use case, and `OnboardingFlow.setupStepsModel` drives the shared `MuesliSetupSteps` rail with completed, current, shared-current and upcoming states and a count that matches the active steps.

Welcome shows the `Your name` field through `MuesliFieldStyle` with a leading person glyph and native input, then `What will you use it for?` with `Select all that apply` and four equal cards: `Voice notes`, `Dictation`, `Meetings` and `Everything`. The cards keep multi-select semantics, `Everything` toggles all three workflows and restores the prior selection when turned off, and Continue stays disabled until the trimmed name is non-empty.

Speech model compares `Parakeet Unified` (recommended, English, Instant dictation, ~565 MB) and `Parakeet v3` (25 languages, Fast dictation, For multilingual meetings, ~450 MB) as two selectable cards. The download block reads the real download snapshot for the title, percentage, 6 point progress track, byte line, time left and pause or resume control, with the line "The download will continue while you finish setup.", an already-ready state and a failed state with Retry. The download continues in the background through later steps and after Finish.

Shortcut shows the recorder panel with the coral live dot, `Recording shortcut` and `Esc to cancel`, the enlarged `MuesliKeyCap` keyboard preview whose caps fill as supported modifiers are pressed, the left or right key name such as `Right Option`, the line `Release to set this key` and the `Supported keys` chips. Releasing sets the shortcut, Escape cancels and restores the previous shortcut, and `HotkeyConfig` validation and combination shortcuts stay intact.

Permissions and Meetings is one shared view titled `Set up access on your Mac` with `You can change these permissions later in System Settings.`. Its permissions card uses `MuesliListRow` rows from `OnboardingPermissionGate` with a purpose line, an `Allowed` or `Off` status, an `Allow access` action, native prompts or the System Settings guides, waiting states and one-second polling that flips a row to `Allowed` on its own. The `Meeting setup` card writes `When a call starts` and `Choose when to start taking notes.` with the compact `MuesliSegmentedControl` `Ask me` and `Manual`, the choice persists to the existing meeting prompt preference and never starts a recording automatically. Continue advances when the required permissions are granted, and the quiet `Set up later` link skips ungranted permissions without starting a recording and continues to the next active step or Finish.

Try it shows `Try dictation` with the chosen shortcut in the subtitle and a practice card with the live dot, `Listening`, elapsed timer, microphone device name, a live coral waveform driven by microphone level, a divider, the provisional or final transcript, the held shortcut cap with `Held` and `Esc to cancel`. A `MuesliNotice` line says "This practice recording and transcript won’t be saved." and the practice audio and transcript are never written to the library. Idle, listening, processing, success, unavailable and error states cover Retry or Skip and Finish test.

Finish shows `You’re ready, <name>` with the trimmed name, `Open Meetings to take notes, or switch to another app and start dictating.`, the `Quick reference` card of `MuesliListRow` rows with shortcut caps for the selected workflows, the ready model line and `Open Meetings`. A ready download snapshot makes the Finish model row read ready instead of a pending download. `Open Meetings` completes onboarding through `completeOnboarding` and opens the destination from `OnboardingFlow.completionTab`, Meetings when the use case includes meetings and Dictations otherwise. The default summary backend stays on today's default after the old meeting summary and calendar steps move to Settings. A model still downloading continues through `continueModelPreparationAfterOnboarding`.

The flow adopts the approved Mobbin patterns per step and avoids accounts, upsells, trials, team invites, pre-ticked data-sharing toggles and anonymous dot rows. The three original design gaps are the speech model download block, the shortcut recording field with filling key caps and the macOS Accessibility and Screen Recording permission rows with waiting states and recovery.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/onboarding-view.swift` | Handler | line 11: OnboardingView composes the Setup rail, the six views and the setup action bar, and line 435: finishOnboarding completes setup |
| `muesli-native/sources/muesli-native-app/onboarding-setup-state.swift` | Shared | line 267: OnboardingSetupState holds the pure welcome, model, shortcut, permission, practice and finish view state |
| `muesli-native/sources/muesli-native-app/onboarding-flow.swift` | Shared | line 7: OnboardingFlow orders the seven steps in six views, the shared access pair, counts and the Finish destination |
| `muesli-native/sources/muesli-native-app/onboarding-progress.swift` | Shared | line 90: OnboardingProgress stores the schema five resume file and line 176: migratedStep maps old saved steps |
| `muesli-native/sources/muesli-native-app/onboarding-window-controller.swift` | Handler | line 28: OnboardingWindowController builds the 800 by 560 window and hands the view the saved progress |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | line 6446: completeOnboarding saves the choices, meeting start choice and completion tab and opens the dashboard |
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-setup-steps.swift` | Shared | line 103: MuesliSetupSteps draws the Setup rail and line 56: MuesliSetupStepsLogic resolves its states and count |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/onboarding-flow-tests.swift` | Automated test | Step order per use case, six-view mapping, counts, Back, Set up later, resume and completion tab |
| `muesli-native/tests/muesli-tests/onboarding-progress-tests.swift` | Automated test | Progress schema five, step migration, meeting choice persistence and permission gate resume |
| `muesli-native/tests/muesli-tests/onboarding-redesign-tests.swift` | Automated test | Pure welcome cards, model comparison and download formatting, shortcut key mapping, permission rows, practice phases, finish quick reference and window metrics |
| `muesli-native/tests/muesli-tests/design-system-components-tests.swift` | Automated test | Setup steps model and rail state cases |
| `muesli-native/tests/muesli-tests/design-system-atom-tests.swift` | Automated test | Key cap preview and chip metrics and shortcut hint cases |
| `muesli-native/tests/muesli-tests/design-system-molecule-tests.swift` | Automated test | List row setup accessories and pane header setup metrics |
| `muesli-native/tests/muesli-tests/design-system-organism-tests.swift` | Automated test | Action bar setup footer metrics |
| `muesli-native/tests/muesli-tests/design-system-manifest-tests.swift` | Automated test | Manifest entries and axes for the changed components |
| `muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` | Automated render | Six onboarding renders at 800 by 560 and the changed component galleries |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/onboarding.md`
- Origin: upstream

Related references:
- [onboarding-permissions.md](onboarding-permissions.md) - The shared permission and meeting setup view inside the window
- [permissions.md](permissions.md) - The same permissions later in Settings
