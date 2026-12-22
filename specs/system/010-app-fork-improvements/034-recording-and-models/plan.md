---
title: "Implementation Plan: Phase 34: recording-and-models"
description: "Build the two-channel WAV recording, the explicit AAC bitrate, the automatic full pass and the model backends in a clone, test first, through DeepSeek workers reviewed stage by stage, and hand back one patch."
trigger_phrases:
  - "recording and models plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 34: recording-and-models

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6, SwiftUI, AVFoundation, macOS app |
| **Storage** | Saved recordings under the app's `meeting-recordings` folder; the meeting row's `savedRecordingPath` |
| **Testing** | Swift Testing through `swift test` with the filters of `scripts/fork.sh`, run by `W/gate.sh` against the clone cache |

`W` is `~/transcriber-recovery/034-work`: `gate.sh`, `logs/`, `briefs/`, `models/` (scratch weights for the smoke test) and `smoke/` (the MLX smoke package). `C` is the clone `~/transcriber-recovery/034`.

### Overview
Every change lands in `C` as a small stage: a worker writes the failing test, then the code, and reports the red and green runs. The orchestrator reviews the diff, reruns the suite, plants one mutant per test, and writes `scratch/034-<stage>.patch` before the next stage starts.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Baseline gate in the clone cache: 1785 tests in 140 suites passed
- [x] Readers of saved recordings listed (section 3)
- [x] AAC rate limits at 16 kHz measured

### Definition of Done
- [ ] The gate passes twice, with every baseline test name present
- [ ] `fork.sh build` ends with its `ok` line, staged to the clone cache
- [ ] Catalog and playbook checkers print `violations=0`
- [ ] `scratch/034.patch` passes `git apply --check` on the main tree
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Key Components
- **`WavWriter.header(dataSize:channels:)`** and **`repairIncrementalWAV`**: the header and the crash repair read the channel count, so a repaired two-channel file keeps whole frames.
- **`MeetingRecordingWriter(channels:)`**: two channels for a meeting, interleaving microphone then system per frame; one channel for feedback narration, which keeps the old average.
- **AAC bitrate**: the export asks for 64 kbps per channel and takes the highest rate the encoder lists for the format at or below it. At 16 kHz that is 48 kbps per channel, because `kAudioConverterApplicableEncodeBitRates` tops out at 48000 mono and 96000 stereo.
- **Replay readers**: `RecordingAudioWindowReader` writes mono chunks, either one channel or the average, so no backend receives a two-channel chunk. `DiarizationPCMWindowReader` can read one channel.
- **Per-channel full pass**: for a two-channel recording, channel 0 and channel 1 are transcribed apart, channel 1 is diarized with prints for the system route, channel 0 when microphone diarization is on, and `TranscriptFormatter.merge` builds the lines as the live transcript does.
- **Automatic pass**: after a meeting is saved with a recording, the controller starts the re-transcription once when `auto_retranscribe_after_meeting` is on. The save is a compare-and-swap on the transcript and notes the meeting held when it ended, so a user edit made meanwhile wins.

### Readers of saved recordings

| Reader | Two channels today |
|--------|--------------------|
| `RecordingAudioWindowReader` (retranscription chunks) | Writes two-channel chunks; changed to mono |
| `DiarizationPCMWindowReader` | Downmixes through FluidAudio's converter |
| `WavReader.readFloatMonoWAV` | Averages channels |
| Waveform in `meeting-recording-player-view.swift` | Takes the peak across channels |
| App import and CLI prepare | A non-mono WAV goes through the asset reader, which downmixes to mono |
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

| Stage | Content |
|-------|---------|
| S1 | WAV channel-aware header and repair |
| S2 | Two-channel meeting writer |
| S3 | Explicit AAC bitrate |
| S4 | WAV default and fork setting |
| S5 | Mono replay chunks and channel selection |
| S6 | Per-channel full pass |
| S7 | Automatic pass after a meeting, with the edit guard |
| S8 | Models: smoke test, then backends or blockers |
| S9 | Docs, bookkeeping, gate twice, build, patch |
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | One suite per stage, red before the code, plus one mutant per test | `W/gate.sh '<suite>'` |
| Gate | Whole `TEST_FILTERS` list, twice | `W/gate.sh` |
| Build | Whole app | `TRANSCRIBER_FORK_CACHE=~/Library/Caches/transcriber-fork-034 bash scripts/fork.sh build` in `C` |
| Smoke | Granite and Voxtral on real weights, CPU and GPU | `W/smoke` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:rollback -->
## 6. ROLLBACK PLAN

- **Trigger**: the operator rejects a stage, or the gate fails after applying the patch to the main tree.
- **Procedure**: `git apply -R scratch/034.patch` from the repository root. Stage patches in `scratch/` allow a partial rollback.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:dependencies -->
## 7. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| mlx-audio-swift 0.1.7 at `6fd9386`, MIT | External | Green: resolved from the local SwiftPM cache, adds only its own pin to `Package.resolved` | No Granite or Voxtral backend |
| MLX shader library (`default.metallib` or `mlx.metallib`) | External | Red on this Mac: no Metal Toolchain, so `fork.sh build` ships none | Both MLX models refuse with the shader message until a library is placed in `~/.cache/transcriber/models/mlx-speech/` or the app is rebuilt with the toolchain |
| A Swift or Core ML port of Canary-Qwen 2.5B | External | Red: none exists | Canary-Qwen stays blocked, recorded in `scratch/models-research.md` |
| OpenScale DeepSeek workers, two slots | Internal | Green during the build | Workers would move to opencode-go or vibe |
| Clone `~/transcriber-recovery/034` and cache `~/Library/Caches/transcriber-fork-034` | Internal | Green | No gate or build outside the main tree |
<!-- /ANCHOR:dependencies -->
