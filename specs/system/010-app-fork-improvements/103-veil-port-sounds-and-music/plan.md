---
title: "Implementation Plan: Phase 103: veil-port-sounds-and-music"
description: "Port the overlay sound system on Veil's shape: a chime synthesizer, system and custom sound choices, now-playing through a controller seam, and a music pause on overlay open that defaults off."
trigger_phrases:
  - "veil port sounds and music plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 103: veil-port-sounds-and-music

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 5.9, SwiftUI, AppKit |
| **Storage** | The sound choice and the pause flag in UserDefaults, custom sound files under the app support directory |
| **Testing** | Swift Testing via `swift test` and the fork gate |

### Overview
This phase ports Veil's sound system. The chime synthesizer follows `Veil/Sources/Veil/Sounds.swift:242`, the sound choices follow `Sounds.swift:6-124` and music control follows `Sounds.swift:127-239` behind controller and script seams so tests use a fake. The theme sound name sits on `ThemeStyle.sound` like Veil's theme style. The pause flag follows the Veil default at `Veil/Sources/Veil/AppDelegate.swift:48-53`, where pauseMusic is false, and stays off until the operator turns it on. Nothing plays at launch. The overlay view opens and closes the sound session, and no settings screen changes, so no screenshot is re-taken.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [x] All acceptance criteria met
- [x] The focused suites pass and the full gate runs twice at normal priority, ending `gate exit=0`
- [x] `fork.sh build` ends with `ok`
- [x] Docs updated (spec/plan/tasks and `implementation-summary.md`) and `validate.sh --strict` prints `RESULT: PASSED`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Sound choices behind a player seam and music control behind a controller seam, with defaults that stay quiet

### Key Components
- **Sound player**: `S/overlay-sounds.swift`, new, on `Veil/Sources/Veil/Sounds.swift:6-124`, with `OverlaySounds`, `OverlaySoundSettings`, `OverlaySoundChoice`, `OverlaySoundPlayer`, `OverlaySoundSession` and the `OverlaySoundOutput` seam with `NSSoundOutput`.
- **Chime synth**: `S/chime-synth.swift`, new, on `Veil/Sources/Veil/Sounds.swift:242-376`, with `ChimeSynth`, its fourteen presets, the theme start sounds and `wav(for:)`.
- **Music control**: `S/music-control.swift`, new, on `Veil/Sources/Veil/Sounds.swift:127-239`, with `MusicControl`, `NowPlaying`, the `MusicControlling` and `MusicScriptRunning` seams, `AppleScriptMusicRunner`, `NowPlayingModel` and `NowPlayingView`.
- **Theme sound**: `S/overlay-theme.swift` gains `ThemeStyle.sound` and the designed preset sounds, sanitised through `OverlaySounds.isKnown`.
- **Overlay hook**: `S/meeting-now-overlay-view.swift` opens the shared `OverlaySoundSession` when the overlay appears and closes it when the overlay leaves, skipped in frozen render states.
- **Widget hooks**: `S/widgets/widget-editor.swift` installs `MusicControl.installWidgetHooks` on the shared `WidgetData` so live music widgets read now-playing.
- **Catalog**: `app/feature-catalog/app-shell/sound-effects.md`, extended with the new choices, origin and source rows, with the `veil-sounds` feature row in `app/fork/features.tsv`.
- **Sound tests**: `T/overlay-sounds-tests.swift` and `T/music-control-tests.swift`, new, with a recording output and fake music controllers.

### Data Flow
The meeting overlay open event asks `OverlaySoundSession` for the chosen sound. The player resolves the choice through the theme sound lookup, the chime synth or the system and custom fallbacks, then plays it through `OverlaySoundOutput`. With pause music on, `MusicControl.pauseForOverlay` pauses running players that are playing and records them, and `resumeAfterOverlay` resumes only those on close. With the flag off, nothing pauses and nothing resumes. Music control reads now-playing from Spotify and Music through the controller seam and feeds the music widget and the now-playing view.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Sound choice tests, pause-resume tests with a fake music controller, then the full gate twice at normal priority. No screen changed, so no screenshot re-take. The focused run `scratch/focused.log` passes 44 tests in 6 suites with `gate exit=0`: `OverlaySoundsTests` (9 tests), `MusicControlTests` (7 tests), `VeilProvenanceTests`, `DesignSystemConventionTests`, `UIPolishConventionTests` and `NativeDropdownGuardTests`. Both full gates pass 3324 tests in 314 suites with zero failures and print 3 `MUSIC-RENDER` lines each.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- The overlay from 064 and the artwork from 100, whose open event the pause hooks
- The apple-events entitlement already on, for music control
- D3 of `goal.md`: any new suite gets its filter in `scripts/fork.sh`
- The widget feed's `trackLoader` and `musicCommand` hooks from 101
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: a sound that plays at launch or a music pause that never resumes. Revert the packet commit. Sounds are additive and the pause flag defaults off.
<!-- /ANCHOR:rollback -->

---
