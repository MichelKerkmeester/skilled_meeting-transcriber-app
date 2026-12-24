---
title: "Tasks: Phase 103: veil-port-sounds-and-music"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "veil port sounds and music tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 103: veil-port-sounds-and-music

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`S` is `app/native/sources/native-app/`. `C` is `app/native/sources/transcriber-cli/`. `T` is `app/native/tests/transcriber-tests/`. `D` is `app/design-system/`. `R` is `specs/system/010-app-fork-improvements/086-veil-feature-port/research/research.md`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Confirm every path and line named in `spec.md` and `R` with `rg` before editing (`S/`, `T/`). Verify: each cited file and line resolves in this tree and in the Veil tree. Verified `Sounds.swift:6-124` (OverlaySounds), `Sounds.swift:127-239` (MusicControl), `Sounds.swift:242-376` (ChimeSynth), `Theme.swift:154` and `:429` (theme sound field and presets), `AppDelegate.swift:48-53` (defaults), `Widgets.swift:114-224` (now-playing reads), `meeting-now-overlay-view.swift:102`, `overlay-theme.swift:337` and `widget-data.swift:14`. The provenance lines name the ported ranges. `R` Q5 row 7 names this phase.
- [x] T002 Confirm the apple-events entitlement covers music control. Verify: `rg` prints the entitlement in the app entitlements file. `app/scripts/App.entitlements:13` and `app/scripts/LocalOnly.entitlements:13` carry `com.apple.security.automation.apple-events` true.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Add the chime synth at `S/chime-synth.swift` with preset tests. Verify: each preset renders audio in the test. `ChimeSynth` at `chime-synth.swift:9` carries the fourteen presets and the theme start presets onto 16-bit mono 44.1 kHz WAV data. `OverlaySoundsTests.chimePresetsRenderAudio` checks the RIFF, WAVE, fmt and data headers, 44.1 kHz, mono, 16 bits, non-silent peaks and distinct preset data for all fourteen presets and every start preset.
- [x] T004 Add the sound choices at `S/overlay-sounds.swift` with tests at `T/overlay-sounds-tests.swift`. Verify: `swift test --filter OverlaySoundsTests` passes and the choice survives relaunch. `OverlaySoundChoice` at `overlay-sounds.swift:12`, `OverlaySoundSettings` at line 28, `OverlaySounds` at line 88, `OverlaySoundPlayer` at line 235 and `OverlaySoundSession` at line 390 cover None, the theme sound, fourteen chimes, nine Mac sounds, a custom audio file and a Spotify song. `OverlaySoundsTests.defaultsAndRelaunchPersistence` stores Bells at volume 0.3 with pause on, reads them through a fresh player and plays the chime. `customSoundCopiesAndPlays` copies a picked file into app support, keeps its name, replaces the old copy and falls back to Glass when missing. `spotifyChoicePlaysOrFallsBack` covers links, playback and fallback.
- [x] T005 Add music control at `S/music-control.swift` behind a controller seam with tests at `T/music-control-tests.swift`. Verify: now-playing renders with a fake controller. `MusicControl` at `music-control.swift:160` implements `MusicControlling` over `MusicScriptRunning`, with `AppleScriptMusicRunner`, `NowPlaying` at line 33, `NowPlayingModel` at line 386 and `NowPlayingView` at line 406. `MusicControlTests.nowPlayingReadsSpotifyFixture`, `nowPlayingFallsBackToMusic` and `nowPlayingRendersThroughFakeController` pass and print 3 `MUSIC-RENDER` lines per gate log covering Spotify, Music and empty states.
- [x] T006 Add the pause flag off by default with pause-resume tests. Verify: with the flag off nothing pauses and with it on the fake controller sees pause and resume. `OverlaySoundSettings.pauseMusic` is false when absent, `OverlaySoundPlayer.playForOverlay` pauses only when it is on and `endOverlay` resumes only then, and `MusicControl.pauseForOverlay` and `resumeAfterOverlay` pause only playing players and resume only what the overlay paused. `OverlaySoundsTests.pauseFlagDefaultsOffAndPausesWithFlagOn`, `MusicControlTests.pauseFlagDefaultsOffAndFakeControllerSeesPauseAndResume` and `pauseResumeStateMachine` pass.
- [x] T007 Catalogue the new choices in `app/feature-catalog/app-shell/sound-effects.md`. Verify: the catalog checker passes. The entry describes the overlay choices, theme sound, custom file, Spotify and Music now-playing and the pause flag, adds source and test rows, changes the origin to `fork-changed (veil-sounds)` and adds the `veil-sounds` row in `app/fork/features.tsv`. The sound entry in `app/feature-catalog/feature-catalog.md`, the MUE-216 playbook scenario and the changelog are updated. The catalog checker prints `entries=282 anchors=1140 violations=40` against the pre-existing lane baseline of 40, the playbook checker prints `scenarios=282 entries=282 violations=0`, the convention checker prints `files=1164 skipped=12 violations=0` and the README image checker prints `readme_images=15 missing=0 unlisted=0 moving=0 stale=0` with `RESULT: PASS`.
- [x] T008 Register the new suites in TEST_FILTERS in `scripts/fork.sh` per D3. Verify: `rg` prints both suite names inside the filter list. `OverlaySoundsTests` and `MusicControlTests` sit in `scripts/fork.sh` `TEST_FILTERS` after `BoardLayoutTests`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T009 Run the focused suites, then the full gate twice at normal priority. Verify: both logs end `gate exit=0`. `scratch/focused.log` at feature head `2e0a0a52` shows 44 tests in 6 suites passed with `gate exit=0`. Gate run 1 `scratch/gate1.log` and gate run 2 `scratch/gate2.log` each show 3324 tests in 314 suites passed after 52.439 and 51.324 seconds with zero failures and `gate exit=0`, up 16 tests in 2 suites from the 3308 tests in 312 suites of phase 102, with 3 `MUSIC-RENDER` lines each.
- [x] T010 Run `bash scripts/fork.sh build`. Verify: the last line reads `ok`. `scratch/build.log` starts `head=2e0a0a52ad68d319dc1cc9cc53021ad2000a1416`, passes the README image check (`readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, `RESULT: PASS`), reaches the signed staging `ok` line covering signature, `com.skilled.transcriber`, no update feed, LocalVQE, fork settings, fork markers and Shortcuts metadata, and ends `build exit=0`.
- [x] T011 Record the result in `implementation-summary.md` and run `validate.sh --strict` on this packet. Verify: it prints `RESULT: PASSED`. The validator output is recorded in `implementation-summary.md`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] Manual verification passed, or its deferral recorded with the operator
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Research**: See `R`, the 086 Veil port research this phase plans
<!-- /ANCHOR:cross-refs -->

---
