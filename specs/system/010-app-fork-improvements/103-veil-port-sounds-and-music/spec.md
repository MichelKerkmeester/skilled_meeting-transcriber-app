---
title: "Feature Specification: Phase 103: veil-port-sounds-and-music"
description: "Veil's sounds and music: a chime synthesizer, system sounds, custom sound files, now-playing from Spotify and Music, and an optional music pause when the overlay opens."
trigger_phrases:
  - "veil port sounds and music"
  - "phase 103 veil port sounds and music"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 103: veil-port-sounds-and-music

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1, port phase 7 of the 086 Veil research |
| **Status** | Done: closed on 2026-12-20 in the veil lane, the written licence grant from the Veil owner before any push, the operator-held Spotify app registration and manual checks in the running app deferred to the operator |
| **Created** | 2026-12-18 |
| **Branch** | `veil` in the lane clone, no push |
| **Parent Spec** | ../spec.md |
| **Phase** | 103 |
| **Predecessor** | 102-veil-port-notes-board |
| **Successor** | 104-veil-port-cross-app-panel |
| **Handoff Criteria** | The phase builds on its own lane, the focused suites and two full gate runs pass at normal priority, `fork.sh build` prints `ok` and `validate.sh --strict` on this packet prints `RESULT: PASSED`. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 103** of the app fork improvements specification, port phase 7 of the Veil port planned in `../086-veil-feature-port/research/research.md` section Q5.

**Scope Boundary**: the new sound and music files under `S/`, their tests and the sound catalog entry. Recording sound effects and the overlay placement do not change.

**Dependencies**:
- The overlay from 064 and the artwork from 100, whose open event the pause hooks
- The apple-events entitlement already on, for music control
- D3 of `goal.md`: any new suite gets its filter in `scripts/fork.sh`

**Deliverables**:
- A chime synthesizer with presets
- System sounds and custom sound files as overlay sound choices
- Now-playing from Spotify and Music with pause and resume through a controller seam
- An optional music pause when the overlay opens, off by default
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Our app has sound effects for recording events but no overlay chime system and no music control. Veil synthesizes chimes, plays system sounds, takes custom sound files, shows now-playing from Spotify and Music and can pause music when the overlay opens. Porting it means sound choices stay ours and music control asks Automation permission only when used, never at launch.

### Purpose
Give the overlay Veil's sound depth with music control behind a seam and a pause flag that defaults off.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
Our sounds today: app/feature-catalog/app-shell/sound-effects.md catalogues the recording sounds, no overlay chime system (read 2026-12-18).
Veil sounds: OverlaySounds, MusicControl, ChimeSynth at Veil/Sources/Veil/Sounds.swift:6-242.
Veil defaults: sound themeSound, soundVolume 0.8, pauseMusic false at Veil/Sources/Veil/AppDelegate.swift:48-53.
Veil system sounds: Glass, Hero, Submarine, Ping, Purr, Funk, Blow, Pop, Tink at Veil/Sources/Veil/Sounds.swift:6.
No music control code exists under app/native/sources (rg verified 2026-12-18).
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
1. A chime synthesizer with presets
2. System sounds and custom sound files as overlay sound choices
3. Now-playing from Spotify and Music with pause and resume through a controller seam
4. An optional music pause when the overlay opens, off by default

### Out of Scope
- Spotify app registration. The operator holds that
- Any change to the recording sound effects catalogued in sound-effects.md
- Auto-playing music. Nothing plays without a user action

### Files to Change

Path note: `S` is `app/native/sources/native-app/`, `C` is `app/native/sources/transcriber-cli/`, `T` is `app/native/tests/transcriber-tests/` and `D` is `app/design-system/`.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `S/overlay-sounds.swift` | New | The sound choices and player, on `Veil/Sources/Veil/Sounds.swift:6-127` |
| `S/chime-synth.swift` | New | The synthesizer, on `Veil/Sources/Veil/Sounds.swift:242` |
| `S/music-control.swift` | New | Now-playing and pause, on `Veil/Sources/Veil/Sounds.swift:127` |
| `app/feature-catalog/app-shell/sound-effects.md` | Modify | The new choices catalogued |
| `T/overlay-sounds-tests.swift` | New | Sound choice tests |
| `T/music-control-tests.swift` | New | Pause-resume tests with a fake music controller |
| `S/overlay-theme.swift` | Modify | Theme sound name on the style and the designed presets, sanitised on read |
| `S/meeting-now-overlay-view.swift` | Modify | Opens the overlay sound session when the overlay appears and closes it when it leaves |
| `S/widgets/widget-editor.swift` | Modify | Installs the live now-playing hooks on the shared widget feed |

The port also adds `S/overlay-sounds.swift` with `OverlaySoundChoice`, `OverlaySoundSettings`, `OverlaySounds`, `OverlaySoundOutput` and `NSSoundOutput`, `OverlaySoundPlayer` and `OverlaySoundSession`, and `S/music-control.swift` with `MusicApp`, `NowPlaying`, the `MusicScriptRunning` and `MusicControlling` seams, `AppleScriptMusicRunner`, `MusicControl`, `NowPlayingModel` and `NowPlayingView`. It changes `S/overlay-theme.swift` to carry the theme sound name, `S/meeting-now-overlay-view.swift` to hook the overlay open and close edges, and `S/widgets/widget-editor.swift` to install the live track loader and play command on the shared widget feed. No settings screen is added, so no screen changes and no screenshot re-take is required. The sound choice, volume, pause flag, custom file path and Spotify link live in UserDefaults under the Veil keys `sound`, `soundVolume`, `pauseMusic`, `customSoundPath`, `customSoundName` and `spotifyLink`. Both suites sit in `scripts/fork.sh` `TEST_FILTERS`: `OverlaySoundsTests` and `MusicControlTests`. The catalog entry `app/feature-catalog/app-shell/sound-effects.md` gains the overlay sound and music rows and the `fork-changed (veil-sounds)` origin, with the `veil-sounds` row in `app/fork/features.tsv`.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | A chime synthesizer with presets exists | Preset tests pass and each preset renders audio |
| REQ-002 | System and custom sound choices persist and play | Choice tests pass and the selection survives relaunch |
| REQ-003 | Now-playing renders through a controller seam | Music and Spotify state render with a fake controller |
| REQ-004 | The music pause on overlay open defaults off | With the flag off nothing pauses, and the pause-resume tests pass with a fake controller |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The synth and sound choice tests pass.
- **SC-002**: The pause flag stays off by default and pause-resume works when on.
- **SC-003**: The full gate runs twice at normal priority, `fork.sh build` prints `ok` and `validate.sh --strict` on this packet prints `RESULT: PASSED`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Music control needs Automation permission | A prompt appears at first use | Ask only on first music use, the apple-events entitlement is already on |
| Risk | Spotify needs its own app registration | Spotify now-playing cannot work without it | Music first, Spotify behind the registration |
| Dependency | The overlay from 064 and the artwork from 100 | The pause hooks the overlay open event | Land after 100 |
| Dependency | The foundation tokens from 097 | Sound UI stays on our roles | Land 097 first |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- Answered: Spotify registration stays with the operator for account features. Overlay playback and now-playing ride AppleScript like Veil's MusicControl, so no Spotify client id or key is committed, and a missing app or an invalid link falls back to Glass. The music widget keeps its clear not-configured state until `spotifyClientID` is set.
- Answered: the default sound is the stored theme sound like Veil's default. Each designed theme names its own chime, the minimal Midnight, Ink and Dusk themes name none and fall back to Glass, and the pause flag defaults off.
<!-- /ANCHOR:questions -->

---
