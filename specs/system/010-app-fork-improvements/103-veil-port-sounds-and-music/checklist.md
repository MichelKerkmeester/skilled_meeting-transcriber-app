---
title: "Checklist: veil-port-sounds-and-music"
description: "The working checklist for phase 103: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "veil port sounds and music checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: veil-port-sounds-and-music

One line per thing that has to be true before this phase is called done. Planning lines are ticked from the r086 lane on 2026-12-18. Build lines stay unticked until the build lane runs and reads its own evidence.

## Planning

- [x] CHK-001 Packet docs authored (spec.md, plan.md, tasks.md, checklist.md, description.json, graph-metadata.json, scripts/done-check.sh).
- [x] CHK-002 Registered in the parent phase map and the parent graph metadata children_ids.
- [x] CHK-003 Named in the 086 research phase plan at `../086-veil-feature-port/research/research.md` section Q5.

## Build

- [x] CHK-101 The chime synth presets render audio in tests. Evidence: `OverlaySoundsTests.chimePresetsRenderAudio` passes in `scratch/focused.log`, `scratch/gate1.log` and `scratch/gate2.log`, checking all fourteen presets and every theme start preset render non-silent 16-bit mono 44.1 kHz WAV data with valid RIFF and data headers.
- [x] CHK-102 The sound choices persist and play. Evidence: `OverlaySoundsTests.defaultsAndRelaunchPersistence`, `chimeSelectionPlaysAndNoneIsSilent`, `themeSoundUsesThemePreset`, `customSoundCopiesAndPlays` and `spotifyChoicePlaysOrFallsBack` pass in the focused run and both gates, proving the stored choice survives a relaunch, chimes play rendered audio at the stored volume, custom files copy into app support and play, the theme sound resolves per designed theme and missing files, invalid links or a missing Spotify app fall back to Glass.
- [x] CHK-103 The pause flag defaults off and pause-resume works when on. Evidence: `OverlaySoundSettings.pauseMusic` is false when absent and `OverlaySoundsTests.pauseFlagDefaultsOffAndPausesWithFlagOn`, `MusicControlTests.pauseFlagDefaultsOffAndFakeControllerSeesPauseAndResume` and `pauseResumeStateMachine` pass, showing no pause and no resume with the flag off and pause on open and resume on close through the fake controller and fake script runner with the flag on.
- [x] CHK-190 The focused suites pass and the full gate runs twice at normal priority, ending `gate exit=0`. Evidence: `scratch/focused.log` at head `2e0a0a52` shows 44 tests in 6 suites passed with `gate exit=0`. Gate run 1 and gate run 2 each show 3324 tests in 314 suites passed with zero failures, equal counts and `gate exit=0`, each with 3 `MUSIC-RENDER` lines.
- [x] CHK-191 `fork.sh build` ends with `ok`. Evidence: `scratch/build.log` starts `head=2e0a0a52ad68d319dc1cc9cc53021ad2000a1416`, passes the README image check (`readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, `RESULT: PASS`) and ends with the signed staging `ok` line and `build exit=0`.
- [x] CHK-192 `validate.sh --strict` on this packet prints `RESULT: PASSED`. Evidence: validator output recorded in `implementation-summary.md`.
- [ ] CHK-193 Operator rows, deferred to the operator.
