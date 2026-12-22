---
title: "Tasks: Phase 1: hook-runner-status-log-payload"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "hook runner status log payload tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 1: hook-runner-status-log-payload

<!-- SPECKIT_LEVEL: 2 -->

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

Run every command from the system folder. Paste this block into the shell first. Every source edit is made in the authoring clone `$A` at the same relative path as the `$S` or `$T` path a task names. The tree under `transcriber-app/` changes only when `save_patch` applies the saved patch. Run one fork command at a time, because they share one cache.

Rules for the implementing agent, added by the final review of 2026-12-05:

- **Work in number order.** Paste the block again in every new shell. Read the Design Contract in `plan.md` before the first Implementation task. Its names and wording are binding.
- **`scratch/` means the `scratch/` folder of this phase folder**, never a folder in the system root.
- **Line numbers were read at the pin with patches 0001 and 0002.** An earlier phase of this packet can shift them by a few lines in a file it also changes. The Setup tasks confirm each anchor by its text, so trust the text.
- **`gate` is quiet.** It writes the whole output to `$C/gate-last.log` and prints only failure lines, the result line and `gate exit=<code>`. Never print that log whole, because one build writes about 5,000 warning lines. The first gate on this Mac builds for about 150 seconds, and a switch between the clone and the tree builds again.
- **A passing gate has three marks**: the result line reads `Test run with <N> tests in <M> suites passed`, the next line reads `gate exit=0` and N is the count the task names. A filter that selects nothing also exits 0, with `0 tests`, so a lower N is a failure. When you add another number of tests than planned, N moves by that number and you write the reason into `scratch/baseline.txt`.
- **A failing test is named by its display string**, the text inside `@Test("...")`, not by its function name. Find it by its `recorded an issue at <file>` line.
- **`save_patch` runs once per patch.** It refuses an empty change and an existing patch file. To change a patch that is already saved, edit the clone, run the clone gate and then run `resave_patch <file>`. If `save_patch` or `resave_patch` prints an error, mark the task `[B]` with the output and stop.
- **Operator steps are not yours.** A task that starts with `Operator step` or `Wait for install point` stays unchecked. Never run `bash scripts/fork.sh install`. Never read `~/Library/Application Support/Skilled Transcriber`, `meeting-notes/` or `local-settings.json`. Never run `transcriber-cli` or `scripts/file_new_meeting.py` against the real library. A test that needs a database builds a throwaway one in a temp folder. Do every other task, the timeline task and the validate task included, then stop and report which tasks are left for the operator.
- **Stop instead of guessing.** When a Setup task prints something else than its Verify states, mark it `[B]` with the output and stop.

```bash
S=transcriber-app/native/TranscriberNative/Sources
T=transcriber-app/native/TranscriberNative/Tests/TranscriberTests
C="$HOME/Library/Caches/transcriber-fork"
A="$C/author/src"

author_clone() {
  rm -rf "$C/author"
  git clone -q --depth 1 --branch "$(sed -n 's/.*"tag": "\(.*\)".*/\1/p' transcriber-app/fork/UPSTREAM.json)" https://github.com/the upstream project.git "$A"
  for p in transcriber-app/fork/patches/*.patch
  do
    git -C "$A" apply --3way "$PWD/$p" && git -C "$A" add -A && git -C "$A" -c user.name=transcriber-fork -c user.email=transcriber-fork@localhost commit -qm "$(basename "$p" .patch)"
  done
}

gate() {
  mkdir -p "$C/src"
  rsync -a --delete --filter='P native/TranscriberNative/LocalVQE/lib/' --exclude=/fork/ --exclude=/.git/ "${2:-transcriber-app}/" "$C/src/" || return 1
  swift test --package-path "$C/src/native/TranscriberNative" --scratch-path "$C/spm/test" --filter "$1" > "$C/gate-last.log" 2>&1
  gate_rc=$?
  grep -E ': error:|recorded an issue|Test .* failed after' "$C/gate-last.log" | sort -u | head -n 40
  tail -n 1 "$C/gate-last.log"
  echo "gate exit=$gate_rc"
  return "$gate_rc"
}

gate_list() {
  sed -n '/^readonly TEST_FILTERS=(/,/^)/p' scripts/fork.sh | grep -v '[()]' | tr -d ' ' | paste -sd'|' -
}

warn_count() {
  grep 'warning:' "$C/gate-last.log" | grep "/$1:" | sort -u | wc -l | tr -d ' '
}

save_patch() {
  if [ -e "transcriber-app/fork/patches/$1" ]
  then
    echo "save_patch: $1 exists, use resave_patch" >&2
    return 1
  fi
  git -C "$A" add -A || return 1
  if git -C "$A" diff --cached --quiet HEAD
  then
    echo "save_patch: the clone holds no change" >&2
    return 1
  fi
  git -C "$A" diff --cached --full-index HEAD > "transcriber-app/fork/patches/$1" &&
    git -C "$A" -c user.name=transcriber-fork -c user.email=transcriber-fork@localhost commit -qm "${1%.patch}" &&
    git apply --directory=transcriber-app "transcriber-app/fork/patches/$1"
}

resave_patch() {
  if [ "$(git -C "$A" log -1 --format=%s)" != "${1%.patch}" ]
  then
    echo "resave_patch: the last commit of the clone is not $1" >&2
    return 1
  fi
  git apply --directory=transcriber-app --reverse "transcriber-app/fork/patches/$1" &&
    git -C "$A" add -A &&
    git -C "$A" -c user.name=transcriber-fork -c user.email=transcriber-fork@localhost commit -q --amend --no-edit &&
    git -C "$A" diff --full-index HEAD~1 HEAD > "transcriber-app/fork/patches/$1" &&
    git apply --directory=transcriber-app "transcriber-app/fork/patches/$1"
}
```
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Rebuild the authoring clone with every saved patch applied (`$A`). Verify: `author_clone && test "$(git -C "$A" rev-list --count HEAD)" -eq "$(( $(ls transcriber-app/fork/patches/*.patch | wc -l) + 1 ))" && echo clone-ok` prints `clone-ok`.
- [x] T002 Confirm the tree equals the clone before any edit (`transcriber-app/native/TranscriberNative`). Verify: `diff -rq "$A/native/TranscriberNative/Sources" $S && diff -rq "$A/native/TranscriberNative/Tests" transcriber-app/native/TranscriberNative/Tests && echo tree-ok` prints `tree-ok` and nothing else.
- [x] T003 Confirm the exit status anchors still read as planned (`$S/TranscriberApp/MeetingHookRunner.swift:129-131,169`). Verify: `sed -n -e 129p -e 169p $S/TranscriberApp/MeetingHookRunner.swift` prints `        var terminationStatus: Int32 = -1` and `        if terminationStatus == 0 {`.
- [x] T004 Confirm both dispatch call sites (`$S/TranscriberApp/TranscriberController.swift:8779,10058`). Verify: `grep -n 'meetingHookDispatcher.dispatchCompletedMeetingHook' $S/TranscriberApp/TranscriberController.swift | cut -d: -f1` prints 8779 and 10058.
- [x] T005 List every test double of the dispatcher (`$T`). Verify: `rg -ln 'dispatchCompletedMeetingHook' $T` prints at least `MeetingHookIntegrationTests.swift`. Write the list and `grep -c 'details:' $S/TranscriberApp/TranscriberController.swift` into `scratch/baseline.txt`.
- [x] T006 Record the baseline of the suites this phase touches (`$T`). Verify: `gate 'MeetingHookRunnerTests|MeetingHookIntegrationTests'` prints `Test run with 11 tests in 2 suites passed` and then `gate exit=0`. Write the count into `scratch/baseline.txt`. 11 is the count measured at this pin on 2026-12-05.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T007 Remove the captured `terminationStatus` variable and its assignment inside `process.terminationHandler` and keep the handler's `terminationSemaphore.signal()`. After the wait, branch on `process.terminationReason` and `process.terminationStatus` as the Design Contract states (`$S/TranscriberApp/MeetingHookRunner.swift:128-133,166-173`). Verify: `grep -c 'var terminationStatus' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingHookRunner.swift"` prints 0 and `grep -c 'signal=' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingHookRunner.swift"` prints 1.
- [x] T008 Add a private `rotateLogIfNeeded` call inside the `logQueue.sync` block before the append, with a 1,048,576 byte limit and one `.log.1` generation (`$S/TranscriberApp/MeetingHookRunner.swift:214-232`). Verify: `grep -c 'rotateLogIfNeeded' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingHookRunner.swift"` prints 2.
- [x] T009 Add the four optional payload properties to `MeetingHookEvent`, add `struct MeetingHookDetails` and add a `details: MeetingHookDetails?` argument between `completedAt` and `config` on the protocol method and on `dispatchCompletedMeetingHook`, all as the Design Contract states (`$S/TranscriberApp/MeetingHookRunner.swift:4-14,66-78`). Verify: `grep -c 'schemaVersion: 1' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingHookRunner.swift"` prints 1 and `grep -c 'struct MeetingHookDetails' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingHookRunner.swift"` prints 1.
- [x] T010 Pass the details at the audio import call site and the recording call site, with the values the Design Contract names for each site (`$S/TranscriberApp/TranscriberController.swift:8779-8783,10058-10062`). Verify: `grep -c 'details:' "$A/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift"` prints the baseline count plus 2.
- [x] T011 Add `details: MeetingHookDetails?` to the method of `MeetingHookDispatcherSpy` and to its `Invocation` struct, and add no test there (`$T/MeetingHookIntegrationTests.swift:221`). Verify: `rg -c 'details' "$A/native/TranscriberNative/Tests/TranscriberTests/MeetingHookIntegrationTests.swift"` prints 1 or more.
- [x] T012 Add the tests `nonZeroExitLogsReportedStatus`, `signalKilledHookLogsReason`, `logRotatesPastOneMegabyte`, `payloadCarriesMeetingDetails` and `logOmitsMeetingTitle` as the Design Contract describes them (`$T/MeetingHookRunnerTests.swift`, after the closing brace of `nonZeroExitLogsFailure` at line 115 and before `private func makeEvent` at line 117). Verify: `grep -c '@Test' "$A/native/TranscriberNative/Tests/TranscriberTests/MeetingHookRunnerTests.swift"` prints 10.
- [x] T013 Run the phase suites against the clone until green (`$A`). Verify: `gate 'MeetingHookRunnerTests|MeetingHookIntegrationTests' "$A"` prints `Test run with 16 tests in 2 suites passed` and then `gate exit=0`. 16 is the baseline plus the 5 tests this phase adds.
- [x] T014 Save the patch and apply it to the tree (`transcriber-app/fork/patches/0003-harden-meeting-hook-runner.patch`). Verify: `save_patch 0003-harden-meeting-hook-runner.patch && git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0003-harden-meeting-hook-runner.patch && echo applied` prints `applied`.
- [x] T015 Replace `run_tests` with the `TEST_FILTERS` array and the function body the Design Contract gives, character for character (`scripts/fork.sh:103-108`). Verify: `grep -c 'MeetingHookRunnerTests' scripts/fork.sh` prints 1, `gate_list` prints `AppConfigTests|MeetingHookRunnerTests|MeetingHookIntegrationTests` and `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing.
- [x] T016 Make five README edits. Add the patch row to the key files table. Change `2 patch(es)` in the status example to `3 patch(es)`. Reword the sentence that names `AppConfigTests` so it names the filter list in `TEST_FILTERS`. Reword the byte for byte sentence so it names patches 0003 and later as further differences. Add one sentence to the issue 801 paragraph that patches 0003 and later need their own decision in that case (`transcriber-app/fork/README.md:33-36,40,59,67,159`). Verify: `grep -c '0003-harden-meeting-hook-runner.patch' transcriber-app/fork/README.md` prints 1 and `grep -c '3 patch(es)' transcriber-app/fork/README.md` prints 1.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T017 Run the phase suites from the tree (`$T`). Verify: `gate 'MeetingHookRunnerTests|MeetingHookIntegrationTests'` prints `Test run with 16 tests in 2 suites passed` and then `gate exit=0`.
- [x] T018 Run the whole gate list from the tree, read from `scripts/fork.sh` so a missing suite shows (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints a result line that ends in `passed` and then `gate exit=0`. The planned count is 68 tests in 3 suites. A lower count means a suite is missing from `TEST_FILTERS`.
- [x] T019 Build and check the staged app, which needs no quit of Skilled Transcriber (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok` and names `fork settings`. The build log is long, so never print it whole.
- [ ] T020 Wait for install point A, which phase 002 performs after the operator has quit Skilled Transcriber (`/Applications/Skilled Transcriber.app`). Verify: `bash scripts/fork.sh status` prints an `installed` line that holds `fork build`, and `specs/system/010-app-fork-improvements/002-dictionary-threshold-import-diagnostics/scratch/install-A.txt` holds the undo line.
- [ ] T021 Operator step: run the user-visible check in the installed app (`/Applications/Skilled Transcriber.app`). Verify: The operator ends a short test recording, opens the hook log in the Skilled Transcriber support folder and reads its newest lines: `started` and then `completed` with `exit=0`. The filing hook still files the meeting. No agent reads that log. The operator reports what was seen and the session that closes the phase writes it into `scratch/user-check.txt`.
- [x] T022 Add a dated line for this patch to the timeline (`references/history-and-open-items.md`). Verify: `grep -c '0003' references/history-and-open-items.md` prints 1 or more.
- [x] T023 Validate this folder (`specs/system/010-app-fork-improvements/001-hook-runner-status-log-payload`). Was `[B]`: this clone had no `.skilled` link and the derived metadata was stale, so the strict run printed `RESULT: FAILED` with `GENERATED_METADATA_INTEGRITY` and `GENERATED_METADATA_DRIFT`. Cleared in the fixA lane on 2026-12-18: the gitignored `.skilled` link was restored, `node .skilled/skills/system-spec-kit/runtime/cli/spec/repair-derived.cjs --folder specs/system/010-app-fork-improvements/001-hook-runner-status-log-payload --apply` refreshed the derived metadata, and `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/001-hook-runner-status-log-payload --strict` printed `RESULT: PASSED` with Errors 0 and Warnings 0
- [ ] T024 Operator step: commit and push `transcriber-app/` with the patch and the fork changes once the operator gives the go-ahead (`transcriber-app/fork/patches/0003-harden-meeting-hook-runner.patch`). Verify: `git log -1 --format=%H` names the commit and `git status --short -- transcriber-app scripts/fork.sh references` prints nothing. Never run by the implementing agent.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

Every task above is `[x]` or parked with `Deferred to the operator`, and every row of `acceptance-criteria.md` is `Met`. Closed in the fixA lane on 2026-12-18. T020 (install point A), T021 and CHK-023 (the user-visible check in the running app) and T024 (the commit and push go-ahead) are deferred to the operator and stay unticked. The patch-existence check this section used to list is superseded: 014-fork-model-switch deleted the patch folder on purpose and made the tree the source (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38-40`, `app/fork/README.md:18-20`). The manual verification in the running app remains the operator's
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Acceptance criteria**: See `acceptance-criteria.md`
- **Build and install order**: See `../spec.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |

A blocked task is marked `[B]` with the failing command and its output on the next line. The phase stays open until it is cleared.
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/001-hook-runner-status-log-payload/spec.md` prints 7
- [x] CHK-002 [P0] Approach defined: `grep -c '^## ' specs/system/010-app-fork-improvements/001-hook-runner-status-log-payload/plan.md` prints 9 or more
- [x] CHK-003 [P1] Every earlier patch is saved: `ls transcriber-app/fork/patches | wc -l` prints 2 before this phase starts
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] The package builds with no new warning in the changed files: after the first clone gate that follows the last source edit, `warn_count <File.swift>` prints at most the count of the pin for each changed source file, which is 9 for `TranscriberController.swift`, 6 for `MeetingSession.swift`, 1 for `MeetingNotificationController.swift` and 0 for every other file this packet changes
- [x] CHK-011 [P0] `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing
- [x] CHK-012 [P1] The patch applies cleanly in reverse: `git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0003-harden-meeting-hook-runner.patch` exits 0
- [x] CHK-013 [P1] No code comment names a spec path, a phase number or a requirement id: `grep -c 'REQ-\|specs/personal' transcriber-app/fork/patches/0003-harden-meeting-hook-runner.patch` prints 0
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence
- [x] CHK-021 [P0] `gate 'MeetingHookRunnerTests|MeetingHookIntegrationTests'` prints a result line that ends in `passed` and then `gate exit=0`
- [x] CHK-022 [P1] The edge cases of `spec.md` each have a test or a recorded manual check in `scratch/user-check.txt` Observed 2026-12-18 in the fixA lane: the maximum-input edge case has `logAtExactLimitIsNotRotated` (a log of exactly 1,048,576 bytes is not rotated) beside `logRotatesPastOneMegabyte` (1,048,577 bytes rotates), the failure-path edge case has `signalKilledHookLogsReason`, and the empty-input edge case is exercised by every test that writes into a fresh support folder, where the first write creates the log and `rotateLogIfNeeded` returns on `NSFileNoSuchFileError` (`app/native/sources/native-app/meeting-hook-runner.swift:282`). The boundary test passed in the fixA gate run of 2026-12-18
- [ ] CHK-023 [P1] The user-visible check after install point A is recorded in `scratch/user-check.txt`
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] The hook log holds no meeting title: test `logOmitsMeetingTitle` passes
- [x] CHK-031 [P0] The payload goes to stdin of the configured local executable only: `grep -c 'URLSession' $S/TranscriberApp/MeetingHookRunner.swift` prints 0
- [x] CHK-032 [P1] N/A for auth: the phase adds no network call and no credential
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md`, `plan.md` and `tasks.md` name the same patch file: `grep -l '0003-harden-meeting-hook-runner.patch' specs/system/010-app-fork-improvements/001-hook-runner-status-log-payload/spec.md specs/system/010-app-fork-improvements/001-hook-runner-status-log-payload/plan.md specs/system/010-app-fork-improvements/001-hook-runner-status-log-payload/tasks.md | wc -l` prints 3
- [x] CHK-041 [P1] `transcriber-app/fork/README.md` lists the patch: `grep -c '0003-harden-meeting-hook-runner.patch' transcriber-app/fork/README.md` prints 1
- [x] CHK-042 [P2] `references/history-and-open-items.md` holds the dated timeline line
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes live in `specs/system/010-app-fork-improvements/001-hook-runner-status-log-payload/scratch/` only
- [x] CHK-051 [P1] The authoring clone and the rehearsal stay under `~/Library/Caches/transcriber-fork/`: `git status --short | grep -c author` prints 0
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 10 | 9/10 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-18. Open: CHK-023 (P1, the user-visible check after install point A) is the operator's. CHK-022 was verified in the fixA lane on 2026-12-18 with the new boundary test `logAtExactLimitIsNotRotated`
<!-- /ANCHOR:summary -->

---
