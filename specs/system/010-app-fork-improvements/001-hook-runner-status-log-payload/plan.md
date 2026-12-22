---
title: "Implementation Plan: Phase 1: hook-runner-status-log-payload"
description: "Change the hook runner in three small ways and prove each with a test."
trigger_phrases:
  - "hook runner status log payload plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 1: hook-runner-status-log-payload

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6 toolchain on macOS, SwiftPM package `transcriber-app/native/TranscriberNative`, bash for `scripts/fork.sh` |
| **Framework** | Foundation `Process`, `Pipe` and `DispatchSemaphore`. No SwiftUI |
| **Storage** | Two log files in the Skilled Transcriber support directory: `meeting-hook.log` and `meeting-hook.log.1` |
| **Testing** | Swift Testing suites in `TranscriberTests`, run with `swift test --filter 'MeetingHookRunnerTests|MeetingHookIntegrationTests'` |

### Overview
Change the hook runner in three small ways and prove each with a test. The exit status is read from the process after the wait, the log rotates at one megabyte and the payload gains four optional fields. The gate becomes a filter list that later phases extend.

### Patch
- **File**: `transcriber-app/fork/patches/0003-harden-meeting-hook-runner.patch`
- **Size estimate**: S to M, about 60 source lines and 70 test lines in 3 source files
- **Applies after**: every patch with a lower number. It is saved in the authoring clone on top of them.
- **Patch 0001**: This phase adds a new patch and does not amend 0001. It touches `TranscriberController.swift` at lines 8779-8783 and 10058-10062. Patch 0001 touches lines 950, 1383, 1419, 4826 and 11356-11414, so no hunk overlaps. `Models.swift` is untouched.

### Unknowns
- None. Each anchor was read on 2026-12-05.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] `ls transcriber-app/fork/patches | wc -l` prints 2, so every earlier patch is saved
- [ ] The anchor checks in `tasks.md` Phase 1 print the lines this plan quotes
- [ ] `git status --short -- transcriber-app scripts/fork.sh` shows only changes that earlier phases of this packet made

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `gate 'MeetingHookRunnerTests|MeetingHookIntegrationTests'` exits 0 and its last lines say `passed`
- [ ] `bash scripts/fork.sh build` ends with a line that starts with `ok` and names `fork settings`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Single class hardening

### Key Components
- **`MeetingHookRunner`**: Owns the process launch, the wait, the log and the payload. It is the only type that changes behavior.
- **`MeetingHookEvent`**: Gains four optional fields. Without them a hook script needs a second lookup for the title and the times.
- **`MeetingHookDispatching`**: Its one method gains a details argument, so both call sites and each test double change.

### Data Flow
`TranscriberController` persists a meeting and calls the dispatcher with the id, the end time and the details. The runner encodes the event, writes it to the hook's stdin, waits up to the timeout, reads the status from the process and writes one log line.
### Design Contract

Added by the final review of 2026-12-05, so the implementation needs no guesswork. The names and the wording below are binding.

- **Exit status.** Delete `var terminationStatus` and the assignment inside `process.terminationHandler`. Keep the handler, because it signals the semaphore. After the wait and the stderr drain, branch on `process.terminationReason`:
  - `.exit` with status 0 logs `completed: id=<id> path=<path> exit=0`, as today.
  - `.exit` with another status logs `failed: id=<id> path=<path> exit=<status>` plus the stderr suffix, as today.
  - `.uncaughtSignal` logs `failed: id=<id> path=<path> signal=<status>` plus the stderr suffix. This is the one new log wording.
- **Log rotation.** `private func rotateLogIfNeeded()` is called inside the `do` of the `logQueue.sync` block in `writeLog`, before the file is created or opened. It reads the size of `logURL` with `fileManager.attributesOfItem`. Above 1,048,576 bytes it removes `meeting-hook.log.1` when present and moves `meeting-hook.log` to `meeting-hook.log.1`. It never throws. On any error it returns and the append goes on.
- **Payload.** `MeetingHookEvent` gains four stored properties after `completedAt`. Each is a `var` with a default of nil, so the memberwise initializer keeps accepting the five existing arguments: `var title: String? = nil`, `var startedAt: String? = nil`, `var durationSeconds: Double? = nil` and `var source: String? = nil`. The synthesized encoder leaves a nil key out, so a hook without details receives today's JSON.
- **Details type.** `struct MeetingHookDetails: Equatable, Sendable` in `MeetingHookRunner.swift`, with `let title: String`, `let startedAt: Date`, `let durationSeconds: Double` and `let source: String`.
- **Signature.** `func dispatchCompletedMeetingHook(meetingID: Int64, completedAt: Date, details: MeetingHookDetails?, config: AppConfig)` on the protocol, on the runner and on `MeetingHookDispatcherSpy`. The runner formats `startedAt` with the same `iso8601Formatter` it uses for `completedAt`.
- **Audio import call site (`TranscriberController.swift:8779`).** Pass `details: MeetingHookDetails(title: title, startedAt: startTime, durationSeconds: endTime.timeIntervalSince(startTime), source: MeetingSource.audioImport.rawValue)`. The three values are parameters of the enclosing function.
- **Recording call site (`TranscriberController.swift:10058`).** The stored title can differ from `result.title`, so read the row first: `let persisted = try? dictationStore.meeting(id: persistenceResult.meetingID)`. Then pass `details: MeetingHookDetails(title: persisted?.title ?? result.title, startedAt: result.startTime, durationSeconds: result.durationSeconds, source: (persisted?.source ?? .meeting).rawValue)`.
- **Privacy.** No `writeLog` call interpolates the title or any other detail. The log keeps the id and the path. The hook's own stderr is still appended as today, so a hook that prints its input would put it there. The filing hook does not.
- **Tests.** All five go into `MeetingHookRunnerTests.swift`, written like `nonZeroExitLogsFailure`, with a temp folder as `supportDirectory`:
  - `nonZeroExitLogsReportedStatus`: a script that runs `exit 3`. The log holds `failed: id=` and `exit=3`. This test also passes before the change. It guards the refactor.
  - `signalKilledHookLogsReason`: a script that runs `kill -9 $$`. The log holds `signal=9` and no `exit=`. Fails before the change.
  - `logRotatesPastOneMegabyte`: write 1,048,577 bytes to `runner.logURL`, then call `executeIfConfigured` with the hook enabled and an empty path, which logs one `skipped` line and starts no process. `meeting-hook.log.1` then holds 1,048,577 bytes and `meeting-hook.log` holds exactly one line. Fails before the change.
  - `payloadCarriesMeetingDetails`: build the event with the four new values, capture stdin as `validExecutableReceivesPayload` does, decode the capture into `MeetingHookEvent` with `JSONDecoder` and compare it with the event. Assert `schemaVersion == 1`. It does not compile before the change, which counts as failing.
  - `logOmitsMeetingTitle`: an event titled `Secret plan`, run once with a script that exits 0 and once with a script that prints `boom` to stderr and exits 1. The log holds no `Secret plan`.
- **`scripts/fork.sh`.** Lines 103 to 108 become exactly the block below. Every later phase adds its suites as new lines inside the array.

```bash
# Suites the gate runs, one name per line. A patch that adds tests adds its suites here.
readonly TEST_FILTERS=(
  AppConfigTests
  MeetingHookRunnerTests
  MeetingHookIntegrationTests
)

run_tests() {
  local filter
  filter="$(printf '%s|' "${TEST_FILTERS[@]}")"
  filter="${filter%|}"
  sync_build_src
  echo "== tests: ${filter}"
  swift test --package-path "${BUILD_SRC}/native/TranscriberNative" \
    --scratch-path "${CACHE}/spm/test" --filter "${filter}"
}
```

- **Payload check without the library.** The filing hook's parser is checked in isolation. This command opens no database and prints 7:

```bash
echo '{"schemaVersion":1,"event":"meeting.completed","kind":"meeting","id":7,"completedAt":"2026-01-01T00:00:00Z","title":"t","startedAt":"2026-01-01T00:00:00Z","durationSeconds":1.5,"source":"meeting"}' | PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=scripts python3 -c 'print(__import__("file_new_meeting").read_event(input()))'
```

<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `MeetingHookRunner.writeLog` | Producer of the hook log | update | Test `logRotatesPastOneMegabyte` |
| `MeetingHookEvent` | Producer of the stdin payload | update | Test `payloadCarriesMeetingDetails` |
| `scripts/file_new_meeting.py` | Consumer of the payload | unchanged | `sed -n 194p scripts/file_new_meeting.py` still accepts version 1 |
| `MeetingMarkdownAutoExporter.writeLog` | Same-class producer of an unbounded log | not in this patch | Fixed in phase 007 |
| Test doubles for `MeetingHookDispatching` | Consumers of the protocol | update | `rg -n 'dispatchCompletedMeetingHook' $T` |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup rebuilds the authoring clone and re-reads the anchors in `MeetingHookRunner.swift`. Implementation edits `MeetingHookRunner.swift`, the two call sites in `TranscriberController.swift` and the hook tests, then saves patch 0003. Verification runs `gate 'MeetingHookRunnerTests|MeetingHookIntegrationTests'` and `bash scripts/fork.sh build`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The one command is `gate 'MeetingHookRunnerTests|MeetingHookIntegrationTests'`. It must exit 0 and end with a `passed` line. `gate` is defined in the `tasks.md` notation block and runs the same sync and `swift test` call as `run_tests` in `scripts/fork.sh`.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Exit status, signal reason, rotation boundary, payload fields and title absence in `MeetingHookRunnerTests` | Swift Testing |
| Integration | Dispatcher wiring in `MeetingHookIntegrationTests` | Swift Testing |
| Manual | One test recording after install point A, then the hook log | Skilled Transcriber and the hook log |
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
| `scripts/file_new_meeting.py` | Internal | Green | A payload it rejects stops the filing hook |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: The filing hook logs `unsupported event` or a hook run logs a status that differs from the script's real exit status.
- **Procedure**: Run `git apply --directory=transcriber-app --reverse transcriber-app/fork/patches/0003-harden-meeting-hook-runner.patch`, delete that patch file, remove this phase's entries from the test filter list in `scripts/fork.sh` and its row in `transcriber-app/fork/README.md`. Then run `bash scripts/fork.sh build`. If the patch was already installed, the operator quits Skilled Transcriber and the session runs the undo line that `fork.sh install` printed, which restores the dated app backup from `~/Library/Application Support/transcriber-fork/backups/` and the dated config backup. A fresh `bash scripts/fork.sh install` of the rebuilt app is the other route. Phase 005 also changes `TranscriberController.swift`. Its hunks do not overlap this patch, so it applies without this one, but save it again in the authoring clone so its blob ids stay current.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Patches 0001 and 0002 | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Phase 002 and install point A |
<!-- /ANCHOR:phase-deps -->

---
