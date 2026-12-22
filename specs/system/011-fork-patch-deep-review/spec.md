---
title: "Feature Specification: Deep review of the shipped Skilled Transcriber fork patches 0003 to 0008"
description: "Six Skilled Transcriber fork patches shipped without an independent audit. A read-only deep review reported their defects. A fix phase now repairs the one P1 and the verified P2 findings inside those six patches."
trigger_phrases:
  - "fork patch deep review"
  - "deep review of the shipped Skilled Transcriber fork patches"
  - "fork patch review fix phase"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Deep review of the shipped Skilled Transcriber fork patches 0003 to 0008

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Draft |
| **Created** | 2026-12-05 |
| **Branch** | `main` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Six fork patches, `0003` to `0008`, are committed and applied to the Skilled Transcriber app that holds the operator's settings, custom dictionary and meeting files. The review run of this packet read them together and reported one P1 and 32 P2 findings in `review/review-report.md`. The P1 is F-001: a hook that leaves a child process running keeps the stderr pipe open, so the hook runner never writes its outcome line and parks a worker task. Thirteen P2 findings were read against the committed code and confirmed. Nothing is fixed yet.

### Purpose
The review run produced one ranked, evidence-backed list of defects without changing a reviewed file. The fix phase repairs F-001 and the verified P2 findings inside the six patches that own the code, each with a failing test first. It records every other finding as a note.

The operator chose on 2026-12-05 to run one fix phase after phase 007 of packet `010-app-fork-improvements`. That phase lives in this packet.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ git diff --shortstat 9d2a4aa^ 99562c2 -- transcriber-app/native
 30 files changed, 1915 insertions(+), 37 deletions(-)

$ ./probe    (Foundation Process running /bin/sh, compiled with swiftc on this Mac, 2026-12-05)
self pgid 60250 child pid 60274 child pgid 60274
setpgid after exec rc -1 errno 13 pgid now 60274

$ ./probe    (final review, same Mac, 2026-12-05: sh hook whose backgrounded child holds stderr, lines picked from the output)
[single-pid] self pid 30460 self pgid 27376 child pid 30586 child pgid 30586 leader=true
[single-pid] stderr EOF within 3s: false after 3.01s
[group] kill(-32689, SIGTERM) rc 0 errno 0
[group] stderr EOF within 3s: true after 0.00s
[group]   after: pid 32690 alive false
[group-ignores-term] kill(-35714, SIGKILL) after leader exit rc 0 errno 0
[group-ignores-term]   after: pid 35727 alive false
[group-job-control]   recorded pid 39867 pgid 39867 alive true
[group-job-control] stderr EOF within 3s: false after 3.01s

$ ./stdinprobe    (final review: 300,000 bytes written from a background queue, output joined to one line per run)
nosigpipe never-reads:   [2.00s] group SIGTERM rc 0   [2.00s] write failed: NSCocoaErrorDomain 512   exit=0
nosigpipe closes-stdin:  [0.00s] write failed: NSCocoaErrorDomain 512   [1.01s] hook exited, status 3   exit=0
plain closes-stdin:      exit=141
```

The probe shows that a child started through Foundation `Process` already leads its own process group on this Mac. A kill of the negative pid therefore reaches the hook and its children without a change to how the hook is started.

The final review repeated the probe and went one step further. A kill of the negative pid reached a backgrounded child and stderr ended at once. A child that ignores `SIGTERM` died from the `SIGKILL` the group got after its leader had gone. A child that left the group through job control lived on and kept stderr open, which is the case the bounded read covers. With `F_SETNOSIGPIPE` on the write end a failed payload write came back as an error. Without it the process died of signal 13.

The review report measured the stall itself: with the direct child dead, the read of stderr to its end took 5.2 seconds, the lifetime of the backgrounded child.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

Review run, done:

- Review patches `0003` to `0008` (commits 9d2a4aa, 676216e, 894d601, c19495c, a475be8, 99562c2) and the files they change under `transcriber-app/native/TranscriberNative/`.
- Run four lineages, two on LLM Gateway and two on Mistral Vibe, five iterations each, then merge, deduplicate and verify the findings.
- Write `review/review-report.md` with each finding at P0, P1 or P2, with file:line evidence and a fix proposal.

Fix phase, planned:

- Fix F-001 in `MeetingHookRunner.swift`: kill the hook's process group on a timeout, write the `timed out` line before the stderr drain and bound every stderr read.
- Fix the verified P2 findings F-002, F-008, F-009, F-010, F-015, F-016, F-019, F-022, F-024, F-027 and F-028 in the files their patches own. F-027 and F-028 wait for goal amendment D, because decision D3 of phase 006 freezes the cap arithmetic.
- Close the four verified `scripts/fork.sh` gaps of F-032 without a new command.
- Save every fix into the patch that owns the changed lines and write patches `0003` to `0009` again from one authoring clone, so the stack keeps its count.
- Rename the 0007 patch file (F-026) once the goal of phase 005 is amended.
- Record F-025 and every unverified finding as a note in `plan.md`.

### Finding Map

| Finding | Patch | Fix in this phase |
|---------|-------|-------------------|
| F-001 | 0003 | Process group kill, outcome line before the drain, bounded stderr read |
| F-002 | 0003 | Payload written on its own queue after the timeout is armed, no SIGPIPE, a failed write no longer ends the dispatch |
| F-008 | 0003 | The new group test asserts that the hook and its child are gone and how long the dispatch took. The upstream timeout test stays unchanged. The integration spy's `details` are asserted |
| F-009 | 0004 | A merge keeps the existing replacement when the import has none. An explicit empty replacement still replaces it, as the upstream test `preservesExplicitEmptyReplacement` requires |
| F-010 | 0004, 0006 | `updateConfig` returns the save result and both imports report a failed save |
| F-015 | 0006 | Confirmed in the code. The import message names the templates it replaced |
| F-016 | 0006 | `importTemplates` refuses a second import while one runs |
| F-019 | 0005 | A missing database file is an error, not an empty result |
| F-022 | 0005 | The query plan guard fails when the store's own query text changes |
| F-024 | 0007 | The marking of late events gets a controller test. Behavior stays as it is |
| F-026 | 0007 | The patch file is renamed, gated on a goal amendment |
| F-027 | 0008 | The marker counts inside the cap and the omitted count is computed once, gated on goal amendment D |
| F-028 | 0008 | Notes made from a capped transcript end with one line that says so, gated on goal amendment D |
| F-032 | stack | Repin refuses a patch folder that differs from the committed set, the gate list covers `ModelsTests.swift`, the build checks a marker per patch and the repin swap keeps the old tree until the new one is in place |

### Out of Scope
- A new patch file - the fixes land in patches `0003` to `0008`, see the landing decision in `plan.md`.
- A new `fork.sh` command, a change to the pin or a change to meeting content, the database or operator settings - frozen by decision D2 of packet 010.
- Patch `0009` and the files of phase 007 - the restack writes `0009` again and it must come out byte for byte the same.
- F-025 as a code change - persisting the handled events would stop auto-record from resuming after a crash in the first ten minutes of a meeting. It becomes a note and one README sentence.
- Every finding the report does not mark verified - each is listed as a note in `plan.md`.
- An install - the first install after this phase's commit carries the fixes. That is install point C of packet 010 unless the operator installs earlier.

### Files to Change

`$S` is `transcriber-app/native/TranscriberNative/Sources` and `$T` is `transcriber-app/native/TranscriberNative/Tests/TranscriberTests`.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `$S/TranscriberApp/MeetingHookRunner.swift` | Modify | F-001 and F-002 |
| `$T/MeetingHookRunnerTests.swift`, `$T/MeetingHookIntegrationTests.swift` | Modify | F-001, F-002 and F-008 tests |
| `$S/TranscriberCore/CustomWordDictionary.swift`, `$T/CustomWordDictionaryTests.swift` | Modify | F-009 |
| `$S/TranscriberApp/DictionaryFileOperations.swift`, `$T/DictionaryFileOperationsTests.swift` | Modify | F-010 |
| `$S/TranscriberApp/TranscriberController.swift` | Modify | `updateConfig` returns the save result (F-010), one method for the late marking (F-024) |
| `$S/TranscriberCLI/TranscriberCLI.swift`, `$T/TranscriberCLITests.swift`, `$T/ForkQueryPlanTests.swift` | Modify | F-019 and F-022 |
| `$S/TranscriberCore/CustomMeetingTemplateCodec.swift`, `$S/TranscriberApp/MeetingTemplateFileOperations.swift` and their two test files | Modify | F-015, F-016 and F-010 |
| `$T/MeetingNotificationControllerTests.swift` | Modify | F-024 test |
| `$S/TranscriberApp/MeetingSummaryClient.swift`, `$T/MeetingSummaryClientTests.swift` | Modify | F-027 and F-028 |
| `transcriber-app/fork/patches/0003-*` to `0008-*` | Modify | Written again by the restack. `0007` is renamed |
| `scripts/fork.sh` | Modify | F-032, four gaps |
| `transcriber-app/fork/markers.json` | Create | One marker string per covered patch |
| `transcriber-app/fork/README.md`, `references/cli-capabilities.md`, `references/history-and-open-items.md` | Modify | Patch rows, the search error and the timeline line |
| `../010-app-fork-improvements/spec.md` | Modify | Step 6 of the patch authoring procedure, the source of goal amendment B. With amendment C also the 0007 file name |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | The review run never modified a reviewed file, a patch or the fork cache. | `git status --short` before and after the review run differed only by the packet folder. |
| REQ-004 | A hook that leaves a child running cannot block the hook runner. The dispatch returns and logs within the timeout plus 4 seconds, and after a timeout no process of the hook's group is left. | Tests `backgroundChildDoesNotBlockTheOutcomeLine` and `timeoutKillsTheHookProcessGroup` pass in `MeetingHookRunnerTests`. |
| REQ-005 | The group kill never targets a group the hook does not lead. | Test `groupKillTargetsOnlyAGroupTheHookLeads` passes, and the mutant that always returns the negative pid fails it. |
| REQ-006 | The fix phase adds no patch file and changes no behavior beyond the findings in the Finding Map. | `ls transcriber-app/fork/patches \| wc -l` prints the count of before, and `0001`, `0002` and `0009` are byte for byte unchanged. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-002 | Every reported finding carries severity, patch, file:line, the defect and a fix proposal. | Each row of the Active Finding Registry in `review/review-report.md` has all five. |
| REQ-003 | Both executor groups ran their iterations, and a failed or empty iteration was rerun. | `review/orchestration-summary.json` lists all four lineages with five iterations each. |
| REQ-007 | A hook that never reads stdin or closes it early still gets its timeout and its outcome line. | Tests `hookThatNeverReadsStdinStillTimesOut` and `hookThatClosesStdinStillLogsItsExitStatus` pass. |
| REQ-008 | A dictionary import keeps an existing replacement when the file has none, and an import whose save fails says so. | Tests `mergeKeepsTheExistingReplacement` and `importReportsAFailedSave` pass, and the upstream test `preservesExplicitEmptyReplacement` passes with no edit. |
| REQ-009 | `transcriber-cli meetings search` reports a missing database file as an error with a fix line. | Test `meetingsSearchReportsAMissingDatabase` passes. |
| REQ-010 | The query plan guard fails when the folder list query in `DictationStore.swift` changes. | The mutant that edits the store's `ORDER BY` fails `folderListUsesChronologicalIndex`. |
| REQ-011 | A template import names the templates it replaced, refuses a second import while one runs and reports a failed save. | Tests `mergeReportsTheNamesItReplaced`, `importNamesTheReplacedTemplates`, `secondImportWhileOneRunsIsRefused` and `templateImportReportsAFailedSave` pass. |
| REQ-012 | The marking of late calendar events during a recording is covered by a test. | Test `runningRecordingMarksLateEventsHandled` passes and the mutant that empties the method fails it. |
| REQ-013 | A capped transcript never holds more characters than the cap, and notes made from one end with a line that states the omitted count. Built only with goal amendment D. | Tests `cappedTranscriptNeverExceedsTheCap`, `markerNamesTheCharactersNotSent` and `cappedSummaryEndsWithANotice` pass. |
| REQ-014 | `fork.sh repin` refuses a patch folder that differs from the committed set, the gate list runs the suites of `ModelsTests.swift` the patches reach, `fork.sh build` checks every marker in `markers.json` and the repin swap never deletes the tree before the new one is in place. | The three harness checks in `scratch/forksh-harness.sh` print `ok`, the gate list holds the suites T014 decided on and `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing. |
| REQ-015 | The whole gate list passes from the tree and the staged build verifies. | `gate "$(gate_list)"` ends in `passed` with `gate exit=0`, and `bash scripts/fork.sh build` ends with its `ok` line. |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `review/review-report.md` exists with a verdict and a merged, deduplicated finding list.
- **SC-002**: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/011-fork-patch-deep-review --strict` prints `RESULT: PASSED`.
- **SC-003**: Every row of `acceptance-criteria.md` is `Met` with observed evidence.
- **SC-004**: A short deep review of the restacked patches, one gateway lineage and one vibe lineage with three iterations each, reports no P0 and no P1.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Phase 007 of packet 010 is committed, patch `0009` included | High: the restack needs a clean tree and a committed stack | Setup task T009 stops when `git status --short -- transcriber-app scripts/fork.sh` prints a path |
| Dependency | Four goal amendments, written out in `plan.md` | High: the goals of this packet, of packet 010 and of its phases 005 and 006 forbid parts of this phase as written today | Task T010 puts them to the operator in one question and applies them before any edit |
| Risk | A fix collides with a frozen line of a closed child goal or with an upstream test | High: the final review found four such collisions in the first plan | `plan.md` lists the child criteria that stay true, T015 confirms that the upstream test `preservesExplicitEmptyReplacement` exists and the gate of T032 must pass with no upstream test edited |
| Risk | A group kill that hits the wrong group would end Skilled Transcriber itself | High | The kill goes to the negative pid only when `getpgid(pid)` equals the pid and the pid is above 1. A pure function decides it and a test and a mutant cover it |
| Risk | The restack changes a patch it should not | Med | `0001`, `0002` and `0009` are compared byte for byte, the clone tree must equal the tree of before the restack and a fresh `author_clone` must apply the whole stack |
| Risk | Two executors run `swift test` in the one shared cache | Med | Executors only write files. The main session runs every gate, one at a time |
| Risk | LLM Gateway credit for the `cli-pi` work | Med | Move the workstream to `cli-mistral-vibe` and record it |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: A hook that exits cleanly with no child left costs no extra wait. A hook that leaves a child holding stderr costs at most 1 second before its outcome line.

### Security
- **NFR-S01**: No new log line carries meeting content. The capped summary notice and the stderr line state a character count only.

### Reliability
- **NFR-R01**: With default config keys and a hook that leaves no child, every log line and every prompt equals the one of before the fix phase.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: A hook that writes nothing to stderr logs its outcome with no `stderr=` part, as before.
- Maximum input: A payload larger than the pipe buffer goes to a hook that never reads it. The timeout still fires.
- Failure path: A hook that leaves its process group keeps running after a timeout. The bounded read still lets the runner log and return, and the README states this limit.
- Failure path: A hook that exits cleanly and leaves a background child is not killed. Only a timeout kills the group.
- Failure path: A child that a hook leaves behind loses stderr 1 second after the hook ends and gets a broken pipe on its next write to it. The operator's filing hook starts its export child with a log file as stderr, so it is not affected.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 16/25 | About 20 source and test files, about 700 lines with tests, one script |
| Risk | 15/25 | Process signals, six committed patches written again |
| Research | 6/20 | Every fix was read at its cited line. One probe measured the process group |
| **Total** | **37/70** | **Level 2**, matching `recommend-level.sh --loc 700 --files 30` |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- F-024: should a running recording mark late events as handled without a notice? The fix phase tests the current behavior and changes nothing. The answer is the operator's.
- F-025: should the handled events survive a relaunch? Not built, because it would also stop auto-record from resuming after a crash. The answer is the operator's.
- F-026: the rename waits for the amendment of decision D3 in the goal of phase 005. Without it the file keeps its name and F-026 stays a note.
- F-027 and F-028: both wait for the amendment of decision D3 in the goal of phase 006, which freezes the 60 and 40 percent split of the cap and names stderr as the place that states the omitted count. Without it both stay notes.
- Install timing: F-001 reaches the installed app with the next install, which is install point C after phase 010 as planned today. Whether to install earlier is the operator's call. The operator's own filing hook does not trigger the stall.
<!-- /ANCHOR:questions -->

---
