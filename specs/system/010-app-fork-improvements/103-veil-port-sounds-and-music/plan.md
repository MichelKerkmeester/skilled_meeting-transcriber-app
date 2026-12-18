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
This phase ports Veil's sound system. The chime synthesizer follows `Veil/Sources/Veil/Sounds.swift:242`, the sound choices follow `Sounds.swift:6-127` and music control follows `Sounds.swift:127` behind a controller seam so tests use a fake. The pause flag follows the Veil default at `Veil/Sources/Veil/AppDelegate.swift:48-53`, where pauseMusic is false, and stays off until the operator turns it on. Nothing plays at launch.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [ ] All acceptance criteria met
- [ ] The focused suites pass and the full gate runs twice at normal priority, ending `gate exit=0`
- [ ] `fork.sh build` ends with `ok`
- [ ] Docs updated (spec/plan/tasks and `implementation-summary.md`) and `validate.sh --strict` prints `RESULT: PASSED`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Sound choices behind a player seam and music control behind a controller seam, with defaults that stay quiet

### Key Components
- **Sound player**: `S/overlay-sounds.swift`, new, on `Veil/Sources/Veil/Sounds.swift:6-127`.
- **Chime synth**: `S/chime-synth.swift`, new, on `Veil/Sources/Veil/Sounds.swift:242`.
- **Music control**: `S/music-control.swift`, new, on `Veil/Sources/Veil/Sounds.swift:127`, behind a controller seam.
- **Catalog**: `app/feature-catalog/app-shell/sound-effects.md`, extended with the new choices.
- **Sound tests**: `T/overlay-sounds-tests.swift` and `T/music-control-tests.swift`, new, with a fake music controller.

### Data Flow
The overlay open event asks the sound player for the chosen sound. Music control reads now-playing from Music and Spotify through the controller seam. The pause flag pauses music on overlay open and resumes on close. With the flag off, nothing pauses.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Sound choice tests, pause-resume tests with a fake music controller, then the full gate twice at normal priority. No screen change, so no screenshot re-take. No tests were run for this planning packet.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- The overlay from 064 and the artwork from 100, whose open event the pause hooks
- The apple-events entitlement already on, for music control
- D3 of `goal.md`: any new suite gets its filter in `scripts/fork.sh`
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: a sound that plays at launch or a music pause that never resumes. Revert the packet commit. Sounds are additive and the pause flag defaults off.
<!-- /ANCHOR:rollback -->

---
