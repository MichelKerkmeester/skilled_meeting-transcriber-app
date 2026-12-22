---
title: "Implementation Plan: Phase 8: speaker-labels-diarization-signal"
description: "Replace one `try?` with a `do` and `catch`, and append the reason to a log file the app always writes."
trigger_phrases:
  - "speaker labels diarization signal plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 8: speaker-labels-diarization-signal

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6 toolchain on macOS, SwiftPM package `transcriber-app/native/TranscriberNative`, bash for `scripts/fork.sh` |
| **Framework** | Swift concurrency in `MeetingSession`, FluidAudio diarization behind `TranscriptionRuntime` |
| **Storage** | `meeting-diarization-failures.log` in the Skilled Transcriber support folder, one line per failure |
| **Testing** | Swift Testing suites in `TranscriberTests`, run with `swift test --filter 'MeetingSessionDiagnosticsTests|TranscriptFormatterTests'` |

### Overview
Replace one `try?` with a `do` and `catch`, shaped like upstream's microphone branch a few lines below it. On a failure, log one stderr line and append the reason to a log file in the support folder, through a small writer in a new fork file that follows upstream's hook log append. Change no label rule and no line of `MeetingSessionDiagnostics.swift`. The existing formatter tests prove the labels did not move.

### Patch
- **File**: `transcriber-app/fork/patches/0010-system-diarization-failure-signal.patch`
- **Size estimate**: S in lines, about 35 source lines and 50 test lines. One hunk in a file the upstream speaker stack rewrites and one new fork file
- **Applies after**: every patch with a lower number. It is saved in the authoring clone on top of them.
- **Patch 0001**: Not applicable. This phase touches neither `TranscriberController.swift` nor `Models.swift`.

### Unknowns
- None. The flag gate of `diagnostics.json` was read at `MeetingSessionDiagnostics.swift:229-240,300`, and upstream PRs #642, #644 and #648 were read on 2026-12-05.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] `ls transcriber-app/fork/patches | wc -l` prints 9, so every earlier patch is saved
- [ ] The anchor checks in `tasks.md` Phase 1 print the lines this plan quotes
- [ ] `git status --short -- transcriber-app scripts/fork.sh` shows only changes that earlier phases of this packet made

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `gate 'MeetingSessionDiagnosticsTests|TranscriptFormatterTests'` exits 0 and its last lines say `passed`
- [ ] `bash scripts/fork.sh build` ends with a line that starts with `ok` and names `fork settings`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Error capture parity

### Key Components
- **`MeetingSession` stop path**: Keeps the error. Without it a failed labeling leaves no trace.
- **`MeetingSessionDiagnostics.recordSystemDiarizationFailure`**: A static writer in the new file `SystemDiarizationFailureLog.swift`. It appends without reading the diagnostics flag.
- **`TranscriptFormatter`**: Unchanged. Its tests are the proof that labels did not move.

### Data Flow
At stop, the session asks the coordinator to diarize the system audio file. On success the segments flow to the formatter as today. On failure the session logs one stderr line and calls the writer, which appends one line to the failure log. The meeting then completes as today.
### Design Contract

Added by the final review of 2026-12-05 and amended the same day for the operator's decision to build this phase with upstream reuse. The names and the wording below are binding.

- **Session.** At `MeetingSession.swift:934-940`, replace the `try?` with a `do` and `catch`, shaped like the microphone branch below it at lines 948 to 956. The `do` assigns `diarizationSegments = try await transcriptionCoordinator.diarizeSystemAudio(at: systemAudioURL)`. The `catch` writes `[meeting] system diarization failed: <description>` to stderr, with the description from `ContentPrivacy.shared.logDescription(error)`, and then calls `MeetingSessionDiagnostics.recordSystemDiarizationFailure(error)`. It adds no stored property, and the file gets no second hunk.
- **Writer.** New file `$S/TranscriberApp/SystemDiarizationFailureLog.swift` with an `extension MeetingSessionDiagnostics`. It holds `static let systemDiarizationFailureLogName = "meeting-diarization-failures.log"` and `static func recordSystemDiarizationFailure(_ error: Error, directory: URL = AppIdentity.supportDirectoryURL, now: Date = Date())`. The function builds the line `[<ISO 8601 time of now>] system diarization failed: <description>`, with the description from `ContentPrivacy.shared.logDescription(error)`, and appends it with a newline to the log in `directory`.
- **Append.** The writer follows upstream's `MeetingHookRunner.writeLog`: create the folder, create the file when it is missing, open a `FileHandle` for writing, seek to the end and write. When a step fails it writes one stderr line that starts with `[meeting] diarization failure log write failed:` and returns. It never throws and never reads `MeetingDiagnostics.enabled`. The log has no rotation, because a failure is rare and a line is about 150 bytes.
- **No diagnostics field.** `MeetingSessionDiagnostics.swift` has no hunk. `diagnostics.json` is written only with the flag file, so a field there would stay invisible by default.
- **What is visible.** The stderr line and the log line are written on every failure, with or without the flag file.
- **Attribution.** The fork README row for patch 0010 says that the catch follows upstream's microphone branch (the upstream project PR #636, commits `4070432da3` and `8206adba74`) and that the append follows upstream's `MeetingHookRunner.writeLog` (PR #67, commit `50a4963120`), both under upstream's MIT licence. The new source file opens with a one-line comment that names `MeetingHookRunner.writeLog` as the shape it follows.
- **Tests.** Three tests in `MeetingSessionDiagnosticsTests.swift`, added inside the suite after the existing test. Each makes its own temp folder and removes it.
  - `systemDiarizationFailureIsRecordedWithoutDiagnosticsFlag`: the temp folder holds no `MeetingDiagnostics.enabled`. After `recordSystemDiarizationFailure(NSError(domain: "DiarizationTest", code: 7), directory: folder, now: Date(timeIntervalSince1970: 0))` the file `meeting-diarization-failures.log` holds exactly one line, and that line equals `[1970-01-01T00:00:00Z] system diarization failed: ` followed by `ContentPrivacy.shared.logDescription` of the same error.
  - `systemDiarizationFailuresAppend`: two calls, with the codes 7 and 8, leave two lines in call order.
  - `systemDiarizationFailureRecordNeverThrows`: `directory` is a path below a regular file. The call returns and no log exists.
  - What they cannot prove: that a failed diarization reaches the writer, because the stop path of `MeetingSession` needs live audio. The two grep checks on `MeetingSession.swift` and the build cover that wiring.

<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `MeetingSession.swift:934-940` | Producer that drops the error | update | `grep -c 'try? await transcriptionCoordinator.diarizeSystemAudio'` prints 0 |
| `MeetingSession.swift:948-955` | Same-class producer for the microphone | unchanged, already keeps its error | Read |
| `MeetingSessionDiagnostics.swift` | Flag-gated report writer | unchanged, no hunk | `grep -c 'MeetingSessionDiagnostics.swift'` on the patch prints 0 |
| `SystemDiarizationFailureLog.swift` | New producer of the failure log | create | Test `systemDiarizationFailureIsRecordedWithoutDiagnosticsFlag` |
| `TranscriptFormatter.merge` | Consumer of the segments | unchanged | `gate 'TranscriptFormatterTests'` |
| `MeetingRecordingTranscriber.validateSpeakerCount` | Producer of the cap error | unchanged | The error reaches the failure log |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup rebuilds the authoring clone, re-reads `MeetingSession.swift:934-957` and checks the upstream state. Implementation edits `MeetingSession.swift`, adds `SystemDiarizationFailureLog.swift` and saves patch 0010. Verification runs `MeetingSessionDiagnosticsTests` with `TranscriptFormatterTests` and `bash scripts/fork.sh build`. The phase ends with a commit and push on the operator's go-ahead.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The one command is `gate 'MeetingSessionDiagnosticsTests|TranscriptFormatterTests'`. It must exit 0 and end with a `passed` line. `gate` is defined in the `tasks.md` notation block and runs the same sync and `swift test` call as `run_tests` in `scripts/fork.sh`.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | The failure log is written without the flag, appends and never throws, in `MeetingSessionDiagnosticsTests` | Swift Testing with a temporary folder |
| Regression | Every label rule in `TranscriptFormatterTests`, unchanged | Swift Testing |
| Manual | One call with two remote speakers after install point C | Skilled Transcriber |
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
| Upstream PRs #642, #644 and #648 | External | Open | If #648 lands first, drop this phase, because its commit `83163f7158` replaces the lines this patch changes |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: A meeting stops without a transcript, or remote speakers lose their `Speaker N` labels.
- **Procedure**: Run `git apply --directory=transcriber-app --reverse transcriber-app/fork/patches/0010-system-diarization-failure-signal.patch`, delete that patch file, remove this phase's entries from the test filter list in `scripts/fork.sh` and its row in `transcriber-app/fork/README.md`. Then run `bash scripts/fork.sh build`. If the patch was already installed, the operator quits Skilled Transcriber and the session runs the undo line that `fork.sh install` printed, which restores the dated app backup from `~/Library/Application Support/transcriber-fork/backups/` and the dated config backup. A fresh `bash scripts/fork.sh install` of the rebuilt app is the other route. No later phase touches these files. After the rollback the operator may delete `meeting-diarization-failures.log` from the support folder. Leaving it is harmless.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Phase 007 for patch order | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Phase 009 |
<!-- /ANCHOR:phase-deps -->

---
