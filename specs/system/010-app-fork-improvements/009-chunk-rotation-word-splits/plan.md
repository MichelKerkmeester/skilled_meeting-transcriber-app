---
title: "Implementation Plan: Phase 9: chunk-rotation-word-splits"
description: "Teach the VAD controller whether speech is active and let a forced cut wait for the end of speech."
trigger_phrases:
  - "chunk rotation word splits plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 9: chunk-rotation-word-splits

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6 toolchain on macOS, SwiftPM package `transcriber-app/native/TranscriberNative`, bash for `scripts/fork.sh` |
| **Framework** | FluidAudio streaming VAD, `OSAllocatedUnfairLock` state and a main-queue `Timer`, as today |
| **Storage** | None |
| **Testing** | Swift Testing suites in `TranscriberTests`, run with `swift test --filter 'StreamingVadControllerTests'` |

### Overview
Teach the VAD controller whether speech is active and let a forced cut wait for the end of speech. A hard limit of three more seconds keeps chunks bounded. One file changes, and the tests drive it with small durations through the existing internal initializer.

### Patch
- **File**: `transcriber-app/fork/patches/0011-defer-forced-chunk-rotation-to-speech-end.patch`
- **Size estimate**: M, about 45 source lines and 65 test lines in 1 source file
- **Applies after**: every patch with a lower number. It is saved in the authoring clone on top of them.
- **Patch 0001**: Not applicable. This phase touches neither `TranscriberController.swift` nor `Models.swift`.

### Unknowns
- The VAD speech start event name. UNKNOWN. Expected `speechStart` beside the `speechEnd` the code uses at line 200.
- Whether the forced cut is the cause of the split words. INFERRED.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] `ls transcriber-app/fork/patches | wc -l` prints 10, so every earlier patch is saved
- [ ] The anchor checks in `tasks.md` Phase 1 print the lines this plan quotes
- [ ] `git status --short -- transcriber-app scripts/fork.sh` shows only changes that earlier phases of this packet made

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `gate 'StreamingVadControllerTests'` exits 0 and its last lines say `passed`
- [ ] `bash scripts/fork.sh build` ends with a line that starts with `ok` and names `fork settings`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Deferred boundary

### Key Components
- **`State.isSpeechActive` and `State.rotationPending`**: Without them the timer cannot know it is cutting a word.
- **`handleMaxDurationTimer`**: Marks a pending cut during speech and arms the hard limit.
- **`drainQueue` event handling**: Tracks start and end of speech and fires a pending cut at the end.

### Data Flow
Audio samples enter `processAudio` and drain one at a time through the VAD. A start event sets speech active. An end event clears it and emits a boundary when the minimum duration has passed or a cut is pending. The timer emits at once in silence and marks a pending cut during speech, which the hard limit forces.
### Design Contract

Added by the final review of 2026-12-05, so the implementation needs no guesswork. The names and the wording below are binding.

- **Events.** FluidAudio 0.17.3 has `VadStreamEvent.Kind.speechStart` and `.speechEnd`. Inside the lock of the drain loop, after `state.streamState = result.state`, a `.speechStart` sets `state.isSpeechActive = true` and a `.speechEnd` sets it to false.
- **Cut at the end of speech.** On `.speechEnd` with `state.rotationPending` set, the controller clears the flag, sets `lastRotationTime` and rotates without the minimum duration check, because the maximum has already passed. Without a pending cut the existing rule stays.
- **Timer.** In `handleMaxDurationTimer`, after the existing `isActive` and minimum duration guards:
  - speech active and no pending cut: set `rotationPending`, do not rotate and move the timer with `maxDurationTimer?.fireDate = Date().addingTimeInterval(hardLimitExtension)`.
  - a pending cut already set: clear it and rotate. This is the forced cut at the hard limit. Set the fire date back to `maxChunkDuration` from now.
  - no speech: rotate at once, as today.
- **Hard limit as a parameter.** `hardLimitExtension` is an initializer parameter with the default 3.0, so the shipped chunk is at most 8 seconds and a test can pass 0.3 instead of waiting 3 seconds. The convenience initializer does not pass it.
- **Reset.** `start` and `stop` set both flags to false inside their lock. `notifyRotation` clears `rotationPending`, because an outside rotation already cut the chunk.
- **Tests.** All four feed events through the `processStreamChunk` closure, as the existing tests do, and count boundaries with the probe. The max duration timer does fire under `swift test`: a probe measured 4 boundaries in 0.9 seconds at a maximum of 0.2.
  - `forcedRotationWaitsForSpeechEnd`: `minChunkDuration: 0`, `maxChunkDuration: 0.2` and no `hardLimitExtension`, so it compiles before the change. Feed one `.speechStart`. After 0.5 seconds the boundary count is 0. Then feed one `.speechEnd` and within 1 second the count is 1. Today the count is 2 at 0.5 seconds, so it fails first.
  - `pendingRotationIsForcedAtHardLimit`: minimum 0, maximum 0.2 and `hardLimitExtension: 0.3`. Feed one `.speechStart` and no end. The count is 0 at 0.35 seconds and 1 or more at 0.9 seconds.
  - `forcedRotationDuringSilenceIsImmediate`: minimum 0, maximum 0.2 and no events. The count is 1 or more at 0.35 seconds.
  - `pendingRotationDoesNotSurviveRestart`: `minChunkDuration: 0.15`, maximum 0.2 and `hardLimitExtension: 5`. Feed `.speechStart` and wait 0.3 seconds, so a cut is pending. Call `stop()` and `start()`, feed one `.speechEnd` at once and read the count 0.1 seconds later. It is 0, because the minimum has not passed. A flag that survived the restart would cut there.

<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `StreamingVadController.handleMaxDurationTimer` | Producer of forced cuts | update | Test `forcedRotationWaitsForSpeechEnd` |
| `MeetingSession.swift:1357-1377` | Consumer that rotates chunks on a boundary | unchanged | It only receives the callback |
| `TranscriptFormatter.joinText`, `TranscriptReconciler.joinText`, `MicTurnNormalizer.joinText` | Same-class sites where the split becomes visible | unchanged | `gate 'TranscriptFormatterTests'` in the baseline |
| Fallback path without VAD at `MeetingSession.swift:459` | Max-duration rotation without a controller | unchanged | No VAD means no speech signal to wait for |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup rebuilds the authoring clone, reads the VAD event type and adds a failing test that shows the mid-speech cut in `StreamingVadController.swift`. Implementation edits `StreamingVadController.swift` and saves patch 0011. Verification runs `StreamingVadControllerTests` and `bash scripts/fork.sh build`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The one command is `gate 'StreamingVadControllerTests'`. It must exit 0 and end with a `passed` line. `gate` is defined in the `tasks.md` notation block and runs the same sync and `swift test` call as `run_tests` in `scripts/fork.sh`.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Deferred cut, hard limit, silent case, restart and the five existing cases in `StreamingVadControllerTests` | Swift Testing with injected VAD closures and small durations |
| Regression | `TranscriptFormatterTests` in the baseline, to show the join is untouched | Swift Testing |
| Manual | A five minute recording with continuous speech after install point C | Skilled Transcriber |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Swift toolchain and `swift test` | External | Green | No test can run and the phase stops |
| Network access to `github.com/the upstream project` for the authoring clone | External | Green | The patch cannot be saved with upstream blob ids |
| "Apple Development" signing identity for `fork.sh build` | Internal | Green | The build refuses with exit 2 |
| Skilled Transcriber closed for `fork.sh install` | Internal | Operator step | The install refuses with exit 2 and the user-visible check waits |
| FluidAudio `VadStreamEvent` | External | Yellow until its start event is read | The speech tracking needs another signal |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: Live transcript lags by more than 8 seconds, chunks stop rotating, or split words are as frequent as before.
- **Procedure**: Run `git apply --directory=transcriber-app --reverse transcriber-app/fork/patches/0011-defer-forced-chunk-rotation-to-speech-end.patch`, delete that patch file, remove this phase's entries from the test filter list in `scripts/fork.sh` and its row in `transcriber-app/fork/README.md`. Then run `bash scripts/fork.sh build`. If the patch was already installed, the operator quits Skilled Transcriber and the session runs the undo line that `fork.sh install` printed, which restores the dated app backup from `~/Library/Application Support/transcriber-fork/backups/` and the dated config backup. A fresh `bash scripts/fork.sh install` of the rebuilt app is the other route. No other patch touches this file.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Phase 008 for patch order | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Phase 010 |
<!-- /ANCHOR:phase-deps -->

---
