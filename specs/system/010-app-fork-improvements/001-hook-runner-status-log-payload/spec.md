---
title: "Feature Specification: Phase 1: hook-runner-status-log-payload"
description: "The meeting hook runner passes the exit status through a variable shared across threads, never rotates its log and sends a payload with only an id and a timestamp."
trigger_phrases:
  - "hook runner status log payload"
  - "phase 1 hook runner status log payload"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 1: hook-runner-status-log-payload

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the fixA lane, the install and the manual checks in the running app deferred to the operator |
| **Created** | 2026-12-05 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 1 of 10 |
| **Predecessor** | None |
| **Successor** | 002-dictionary-threshold-import-diagnostics |
| **Handoff Criteria** | `transcriber-app/fork/patches/0003-harden-meeting-hook-runner.patch` is saved and applied to the tree, the gate filter `MeetingHookRunnerTests|MeetingHookIntegrationTests` passes and `bash scripts/fork.sh build` ends with its `ok` line. Superseded in part: the patch deliverable was retired by 014-fork-model-switch, which deleted the patch folder and made the tree the source (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38-40`, `app/fork/README.md:18-20`) |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 1** of the Skilled Transcriber app fork improvements specification. It covers research items 1, 5 (hook log half) and 6 and ships as one fork patch.

**Scope Boundary**: `MeetingHookRunner.swift`, its two dispatch call sites in `TranscriberController.swift`, the hook tests and the gate filter list in `scripts/fork.sh`. The auto-export log has the same unbounded growth and is fixed in phase 007, because it lives in another file and another patch.

**Dependencies**:
- Patches 0001 and 0002 are saved, which is true today
- No other phase. This is the first phase and it introduces the test filter list every later phase extends

**Deliverables**:
- Patch file `transcriber-app/fork/patches/0003-harden-meeting-hook-runner.patch`, saved with `git diff --full-index` on top of every earlier patch
- Test filter `MeetingHookRunnerTests|MeetingHookIntegrationTests` added to the gate in `scripts/fork.sh`
- Patch row in `transcriber-app/fork/README.md` section 2

**Patch decision for files shared with patch 0001**: This phase adds a new patch and does not amend 0001. It touches `TranscriberController.swift` at lines 8779-8783 and 10058-10062. Patch 0001 touches lines 950, 1383, 1419, 4826 and 11356-11414, so no hunk overlaps. `Models.swift` is untouched.

**Upstream overlap**: None of #638, #642, #644, #648, #611, #413 or #526 covers the hook runner. The research found no upstream issue for items 1, 5 or 6.

**Repin conflict risk**: Low for `MeetingHookRunner.swift`, which is absent from the file lists of #642, #644 and #648 as read on 2026-12-05. Medium for the two call-site hunks in `TranscriberController.swift`, because all three PRs change that file.

**User-visible check after install**: End a short test recording. The newest lines of the hook log read `started` and then `completed` with `exit=0`, and the filing hook still files the meeting. The operator reads the log. No agent reads it.

**Worth patching**: Yes for the log rotation and the payload. The exit status change is hardening only: the source does not confirm that a failed hook can be logged as a success. See Research Claims Checked.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The hook runner copies the child's exit status into a local variable from a termination handler on another thread and reads it later (`MeetingHookRunner.swift:129-131,169`). The hook log `meeting-hook.log` is appended forever (`MeetingHookRunner.swift:214-232`). The payload a hook script receives holds only the meeting id and the completion time (`MeetingHookRunner.swift:8-14`), so every script needs a second lookup before it can act.

### Purpose
A hook run logs the exit status the process reports, keeps its log under a fixed size and hands the script the title, start time, duration and source of the meeting.

### Research Claims Checked
- Item 1, NOT CONFIRMED as stated. The research says a failed hook can be logged as success. The read at line 169 happens only after `terminationSemaphore.wait` returned without a timeout at line 158, and the handler writes the status at line 131 before it signals at line 132. The timeout path returns at line 163 and never reads the variable. The initial value is -1, so even a stale read would log `failed`. What remains is a mutable variable captured and written from another thread, which Swift strict concurrency rejects. The plan replaces it with a read of `process.terminationStatus` after the wait. A test that proves a wrong status would confirm the research claim, and none is known.
- Item 5, confirmed. `writeLog` at lines 214-232 only appends. `grep -c rotat` prints 0 for the file. The helper the research names is `rotateIfNeeded` in `TranscriptCleanupDebugLogger.swift:122-129`, which is private and deletes the log.
- Item 6, confirmed. `MeetingHookEvent` at lines 8-14 holds `schemaVersion`, `event`, `kind`, `id` and `completedAt`.
- New fact the research did not carry: `scripts/file_new_meeting.py:194` rejects every payload whose `schemaVersion` is not 1. The payload change therefore adds optional fields and keeps the version at 1.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ sed -n -e 129p -e 131p -e 158p -e 169p transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingHookRunner.swift
        var terminationStatus: Int32 = -1
            terminationStatus = terminatedProcess.terminationStatus
        if terminationSemaphore.wait(timeout: .now() + .seconds(timeoutSeconds)) == .timedOut {
        if terminationStatus == 0 {
$ grep -c rotat transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingHookRunner.swift
0
$ sed -n 194p scripts/file_new_meeting.py
    if event.get("schemaVersion") != 1 or event.get("event") != "meeting.completed" or event.get("kind") != "meeting":
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Read the exit status from `process.terminationStatus` after the wait and log `terminationReason` when a signal ended the hook
- Rotate `meeting-hook.log` to `meeting-hook.log.1` when it passes 1,048,576 bytes
- Add optional `title`, `startedAt`, `durationSeconds` and `source` fields to the hook payload while `schemaVersion` stays 1
- Pass those details from both dispatch call sites
- Turn the single gate filter in `scripts/fork.sh` into a filter list and add the hook suites

### Out of Scope
- A webhook or network delivery of the payload - the research eliminated it because it puts meeting content on the network
- Moving the wait to a dedicated queue - the research found it does not change stop latency
- The auto-export log - it is the same defect in another file and phase 007 fixes it
- A new hook event type - only `meeting.completed` exists and nothing asks for a second one

### Files to Change

Source paths are relative to the system folder. `$S` is `transcriber-app/native/TranscriberNative/Sources` and `$T` is `transcriber-app/native/TranscriberNative/Tests/TranscriberTests`. Line ranges are those of the pinned tree at `v0.8.6` with patches 0001 and 0002 applied.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `$S/TranscriberApp/MeetingHookRunner.swift` | Modify | Lines 4-14 payload and protocol, 66-78 dispatch, 128-133 and 158-173 exit status, 214-232 log rotation |
| `$S/TranscriberApp/TranscriberController.swift` | Modify | Lines 8779-8783 and 10058-10062 pass the meeting details to the dispatcher |
| `$T/MeetingHookRunnerTests.swift` | Modify | New tests for exit status, signal reason, rotation and payload fields |
| `$T/MeetingHookIntegrationTests.swift` | Modify | Update the dispatcher test double to the new signature |
| `scripts/fork.sh` | Modify | Lines 103-108, a `TEST_FILTERS` array and a `run_tests` that joins it |
| `transcriber-app/fork/README.md` | Modify | Lines 33-36, 59 and 67, patch row, patch count and gate wording |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The runner reads the exit status from `process.terminationStatus` after the wait returned. No mutable variable is captured by the termination handler. `grep -c 'var terminationStatus' $S/TranscriberApp/MeetingHookRunner.swift` prints 0. |
| REQ-002 | The five existing tests in `MeetingHookRunnerTests.swift` still pass unchanged in meaning: disabled, empty path, stdin payload, timeout and non-zero exit. |
| REQ-003 | Before a log write, a `meeting-hook.log` larger than 1,048,576 bytes is moved to `meeting-hook.log.1`, replacing an older one, and the write goes to a fresh file. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-004 | The payload carries optional `title`, `startedAt`, `durationSeconds` and `source`. `schemaVersion` stays 1 and the five existing keys keep their names and types. |
| REQ-005 | Both dispatch call sites pass the details: the audio import path at `TranscriberController.swift:8779-8783` and the recording path at `TranscriberController.swift:10058-10062`. |
| REQ-006 | The hook log never contains the meeting title. Log lines keep the id and the path only. |
| REQ-007 | `run_tests` in `scripts/fork.sh` runs a filter list that holds `AppConfigTests`, `MeetingHookRunnerTests` and `MeetingHookIntegrationTests`. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `gate 'MeetingHookRunnerTests|MeetingHookIntegrationTests'` exits 0 and ends with a `passed` line.
- **SC-002**: After install point A, one test recording produces a `completed` line with `exit=0` in the hook log and the meeting is filed.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | `scripts/file_new_meeting.py` reads the payload | A version bump stops the filing hook | Keep `schemaVersion` 1 and add optional keys only. The script ignores unknown keys |
| Risk | Rotation runs while a hook writes | Low | Rotation and the write share `logQueue`, which is serial |
| Risk | A test double that implements `MeetingHookDispatching` stops compiling | Low | `rg -n 'dispatchCompletedMeetingHook' $T` lists every double before the signature changes |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: The rotation check is one `attributesOfItem` call per log line. No timing budget is needed for a path that runs a few times per meeting.

### Security
- **NFR-S01**: The payload reaches only the local executable on stdin. The title is never written to the hook log or to stderr.

### Reliability
- **NFR-R01**: A failed rotation is logged to stderr and the write continues to the existing file.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: No log file yet: the first write creates it and no rotation runs.
- Maximum input: A log of exactly 1,048,576 bytes is not rotated. One byte more is.
- Failure path: A hook killed by a signal logs `failed` with the signal reason and never `completed`.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 8/25 | 3 source files, about 130 lines with tests |
| Risk | 6/25 | A payload the operator's own script reads |
| Research | 4/20 | One claim refuted by reading the wait path |
| **Total** | **18/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- None blocks the phase. The exit status change is planned as hardening, although the claimed bug is not confirmed.
<!-- /ANCHOR:questions -->

---
