---
title: "Feature Specification: Phase 34: recording-and-models"
description: "Meeting recordings are a mono average of both sides, saved as low-bitrate M4A by default, and the cleaner full-recording pass runs only by hand. This phase keeps the two sides apart in a lossless WAV by default, raises the M4A bitrate, runs the full pass after every meeting, and adds the transcription models that can run on this Mac."
trigger_phrases:
  - "recording and models"
  - "phase 34 recording"
  - "stereo meeting recording"
  - "wav default recording"
  - "post meeting transcription pass"
  - "granite speech voxtral canary qwen"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 34: recording-and-models

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Complete |
| **Created** | 2026-12-10 |
| **Branch** | none; built in the clone `~/muesli-recovery/034`, handed back as `scratch/034.patch` |
| **Parent Spec** | ../spec.md |
| **Phase** | 34 |
| **Predecessor** | 033-ui-references |
| **Successor** | None |
| **Handoff Criteria** | The gate passes twice in the clone cache, `fork.sh build` prints its `ok` line, the catalog and playbook checkers print `violations=0`, and `scratch/034.patch` applies to the main tree with `git apply --check` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the recording writer and its readers, the meeting stop and retranscription flow in the controller, the settings default and the fork settings file, the model catalog, backends and CLI model list for any model that can run here, their tests, `scripts/fork.sh` test filters, and the catalog, playbook, history and fork bookkeeping files those changes make stale. Nothing is installed, committed or pushed, and the main tree is not touched until the operator applies the patch.

**Dependencies**:
- The clone `~/muesli-recovery/034` at `a46e415`, gated with its own cache `~/Library/Caches/muesli-fork-034`
- DeepSeek V4.1 Flash workers through cli-pi on OpenScale, two at a time
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
`MeetingRecordingWriter.mix(mic:system:)` averages the microphone and the system audio into one mono 16 kHz track, so a saved recording cannot tell the local side from the remote side. The default format is M4A through `AVAssetExportPresetAppleM4A`, which gives 11 to 24 kbps files. The full pass over the saved recording, which gave clearly cleaner text than the live transcript on one meeting re-run with `parakeet-unified`, exists only as the manual "Re-transcribe" action.

### Purpose
A new meeting is saved as a lossless two-channel WAV, microphone left and system right, unless the user chose M4A, and M4A uses an explicit encoder bitrate. When the meeting ends, the full pass runs on its own and replaces the live transcript, labelling each line local or remote, without losing a speaker name or a manual edit. IBM Granite Speech 4.1 2B, NVIDIA Canary-Qwen 2.5B and Mistral Voxtral Mini are added where they can run on this Mac, and blocked with evidence where they cannot.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ gate.sh   (clone cache, before any change)
Test run with 1785 tests in 140 suites passed after 44.473 seconds.
gate exit=0
$ aac2   (AudioConverter applicable AAC bitrates at 16 kHz)
ch=1 applicable: 12000 ... 48000
ch=2 applicable: 24000 ... 96000
$ xcrun metal --version
error: cannot execute tool 'metal' due to missing Metal Toolchain
```
The installed app's `mlx-swift_Cmlx.bundle` holds no `default.metallib`, which the history row of 2026-12-09 records as a choice of `fork.sh build`.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- WAV (lossless) as the default of `MeetingRecordingFileFormat` and of `AppConfig`, plus `"meeting_recording_file_format": "wav"` in `muesli-app/fork/settings.json`, which `fork.sh install` adds only where the key is absent
- A two-channel meeting writer: microphone in channel 0, system in channel 1, the missing side padded with silence; the narration writer of feedback capture stays mono
- `WavWriter` headers and the incremental repair that know the channel count
- M4A written with an explicit AAC bitrate: 64 kbps per channel, lowered to the highest rate the encoder accepts for the format
- Readers of saved recordings that handle two channels: the replay window reader writes mono chunks, so every backend sees mono
- A full pass after each meeting, on by default behind a setting, built on the existing re-transcription: for a two-channel recording each channel is transcribed alone, the system channel is diarized, and the lines are merged as the live transcript is, so they read "You" or "Speaker N"; old mono recordings keep the existing path
- The pass never overwrites a transcript or notes the user changed after the meeting ended, and speaker names go through the existing re-transcription naming
- The three models: research, then a backend for each that runs on this Mac, or a recorded blocker

### Out of Scope
- Raising the capture sample rate above 16 kHz - the live pipeline, VAD and every backend expect 16 kHz, and it was not asked
- Rewriting stored M4A or mono recordings - old files stay as they are and keep working
- Installing the Metal Toolchain, the app or any model into the real library - the operator decides installs
- Committing, pushing, or touching the main tree

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `muesli-app/native/muesli-native/sources/muesli-native-app/wav-writer.swift` | Modify | Channel-aware header and repair |
| `muesli-app/native/muesli-native/sources/muesli-native-app/meeting-recording-writer.swift` | Modify | Two-channel writer, WAV default, explicit AAC bitrate |
| `muesli-app/native/muesli-native/sources/muesli-native-app/meeting-session.swift` | Modify | The meeting writer is two-channel |
| `muesli-app/native/muesli-native/sources/muesli-native-app/meeting-recording-transcriber.swift` | Modify | Mono chunks and channel selection |
| `muesli-app/native/muesli-native/sources/muesli-native-app/muesli-controller.swift` | Modify | Per-channel full pass and the automatic pass after a meeting |
| `muesli-app/native/muesli-native/sources/muesli-native-app/models.swift`, `muesli-settings-definitions.swift` | Modify | Defaults and the new setting |
| `muesli-app/native/muesli-native/tests/muesli-tests/` | Create/Modify | One suite per behavior |
| `scripts/fork.sh` | Modify | New suites join `TEST_FILTERS` |
| `muesli-app/fork/settings.json`, `features.tsv`, `markers.json`, `conversion/fork-delta.txt` | Modify | Fork bookkeeping |
| `muesli-app/feature-catalog/`, `muesli-app/manual-testing-playbook/`, `references/history-and-open-items.md` | Modify | Docs for every behavior change |

`scratch/034.files` holds the exact list at handback.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | A config with no `meeting_recording_file_format` key resolves to WAV; a config holding `m4a` keeps M4A |
| REQ-002 | A meeting recording is two-channel: channel 0 holds the microphone samples and channel 1 the system samples, in order, with silence where one side has none |
| REQ-003 | Old mono recordings still play, import, retranscribe and diarize, and the waveform and CLI read both kinds |
| REQ-004 | M4A export sets an explicit AAC bitrate of 64 kbps per channel, or the highest rate the encoder accepts below it, and keeps the channel count |
| REQ-005 | After a meeting with a saved recording, the full pass runs once on its own when the setting is on, and leaves the meeting as it was when the user edited the transcript or notes after the meeting ended |
| REQ-006 | A two-channel full pass labels microphone lines "You" (or local speakers) and system lines by diarized speaker, as the live transcript does |
| REQ-007 | The gate passes twice with the baseline 1785 tests still present, and `fork.sh build` ends with its `ok` line |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-008 | Each of the three models is either selectable and transcribes on this Mac, or recorded as blocked with evidence |
| REQ-009 | The catalog, playbook, history and fork bookkeeping describe every behavior change, and their checkers pass |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: Each behavior change has a test that failed before the change and a mutant that test catches.
- **SC-002**: `scratch/034.patch` applies to the main tree at `a46e415` with `git apply --check`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | The operator's config already stores `m4a`, because the config encoder writes every key | The default change does not reach the operator's own install | Reported as an open question; a choice cannot be told from a stored default |
| Risk | A two-channel file plays microphone left and system right in headphones | Playback sounds split | Reported as an open question |
| Dependency | MLX models need a Metal shader library the fork build leaves out | MLX backends cannot run on the GPU in the built app | Proved or blocked with a smoke test |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- Should configs that store `m4a` move to WAV once? The stored value cannot show whether it was chosen.
- Should playback mix the two channels to the center?
<!-- /ANCHOR:questions -->
