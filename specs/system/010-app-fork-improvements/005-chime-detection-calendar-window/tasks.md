---
title: "Tasks: Phase 5: chime-detection-calendar-window"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "chime detection calendar window tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 5: chime-detection-calendar-window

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
- **The commit task waits for a go-ahead.** The last task of this phase commits and pushes it. Do every other task that is yours first, then report and stop. Run the commit task only after the operator gives the go-ahead for this phase. A go-ahead for another phase does not count. The next phase starts after this commit, so the shared tree never holds more than one uncommitted patch.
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

- [x] T001 Rebuild the authoring clone with every saved patch applied (`$A`). Verify: `author_clone && test "$(git -C "$A" rev-list --count HEAD)" -eq "$(( $(ls transcriber-app/fork/patches/*.patch | wc -l) + 1 ))" && echo clone-ok` prints `clone-ok`. Evidence: `clone-ok` printed, 8 commits in the clone for 6 patches.
- [x] T002 Confirm the tree equals the clone before any edit (`transcriber-app/native/TranscriberNative`). Verify: `diff -rq "$A/native/TranscriberNative/Sources" $S && diff -rq "$A/native/TranscriberNative/Tests" transcriber-app/native/TranscriberNative/Tests && echo tree-ok` prints `tree-ok` and nothing else. Evidence: `tree-ok` printed.
- [x] T003 Confirm that the platform detector holds no Chime code. The operator dropped the Chime half on 2026-12-05, so this must also hold after the phase (`$S/TranscriberApp/MeetingCandidateResolver.swift`). Verify: `grep -c 'chime' $S/TranscriberApp/MeetingCandidateResolver.swift` prints 0. Evidence: printed 0.
- [x] T004 Confirm the grace constant and both controller sites (`$S/TranscriberApp/ScheduledMeetingNotificationPolicy.swift:22`, `$S/TranscriberApp/TranscriberController.swift:4876,4897`). Verify: `grep -n 'autoRecordCandidates(\|shouldShowStartTimePrompt(' $S/TranscriberApp/TranscriberController.swift | cut -d: -f1` prints 4876, 4897 and 5066. Evidence: printed 4876, 4897 and 5066.
- [x] T005 Confirm the dedup set outlives the window (`$S/TranscriberApp/TranscriberController.swift:4863`). Verify: `sed -n 4863p $S/TranscriberApp/TranscriberController.swift` prints `        let cutoff = now.addingTimeInterval(-3600)`. Evidence: printed the `cutoff` line.
- [x] T006 Record the baseline of the suites this phase gates (`$T`). Verify: `gate 'MeetingCandidateResolverTests|MeetingNotificationControllerTests|GoogleCalendarTests'` prints `Test run with 125 tests in 3 suites passed` and then `gate exit=0`. Write the count into `scratch/baseline.txt`. 125 is the count measured at this pin on 2026-12-05. Evidence: `Test run with 125 tests in 3 suites passed`, `gate exit=0`, written to `scratch/baseline.txt`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T007 Add `static let autoRecordGracePeriod: TimeInterval = 600` and a `gracePeriod` parameter on `autoRecordCandidates` that defaults to `startPromptGracePeriod`, with the end-date bound of the Design Contract (`$S/TranscriberApp/ScheduledMeetingNotificationPolicy.swift:21-22,55-71`). Verify: `grep -c 'autoRecordGracePeriod' "$A/native/TranscriberNative/Sources/TranscriberApp/ScheduledMeetingNotificationPolicy.swift"` prints 1 or more and `grep -c 'event.endDate' "$A/native/TranscriberNative/Sources/TranscriberApp/ScheduledMeetingNotificationPolicy.swift"` prints 1 or more. Evidence: both greps printed 1.
- [x] T008 Pass `gracePeriod: ScheduledMeetingNotificationPolicy.autoRecordGracePeriod` at the candidate filter and at the second check, and leave line 5066 alone (`$S/TranscriberApp/TranscriberController.swift:4876-4880,4897-4899`). Verify: `grep -c 'autoRecordGracePeriod' "$A/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift"` prints 2. Evidence: printed 2, line 5066 unchanged.
- [x] T009 Add the tests `autoRecordCandidatesAcceptLateStart`, `autoRecordCandidatesStopAtEventEnd` and `startPromptKeepsNinetySecondWindow` as the Design Contract describes them (`$T/MeetingNotificationControllerTests.swift`, after the closing brace at line 331 and before the `@Test` at line 333). Verify: `grep -c 'autoRecordCandidatesAcceptLateStart\|autoRecordCandidatesStopAtEventEnd\|startPromptKeepsNinetySecondWindow' "$A/native/TranscriberNative/Tests/TranscriberTests/MeetingNotificationControllerTests.swift"` prints 3. Evidence: printed 3. Five tests were added, the three named plus `autoRecordCandidatesEndBoundaryIsExclusive` and `autoRecordWindowBoundaryIsExclusive` for the two edge inputs of `spec.md`.
- [x] T010 Run the phase suites against the clone until green (`$A`). Verify: `gate 'MeetingCandidateResolverTests|MeetingNotificationControllerTests|GoogleCalendarTests' "$A"` prints `Test run with 128 tests in 3 suites passed` and then `gate exit=0`. 128 is the baseline plus the 3 tests this phase adds. Evidence: `Test run with 130 tests in 3 suites passed`, `gate exit=0`. 130 was 125 plus 5, the plan said 128 for 3 tests. After the amendment of 2026-12-05 it is 134, see T026.
- [x] T011 Save the patch and apply it to the tree (`transcriber-app/fork/patches/0007-late-calendar-auto-record.patch`). Verify: `save_patch 0007-late-calendar-auto-record.patch && git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0007-late-calendar-auto-record.patch && echo applied` prints `applied`, and `grep -ci chime transcriber-app/fork/patches/0007-late-calendar-auto-record.patch` prints 0. Evidence: printed `applied`, the chime count printed 0, patch was 10,659 bytes, 16,081 after the amendment of 2026-12-05.
- [x] T012 Add `MeetingCandidateResolverTests`, `MeetingNotificationControllerTests` and `GoogleCalendarTests` to the `TEST_FILTERS` array that phase 001 introduced, one suite name per line before the closing `)` (`scripts/fork.sh`). Verify: `grep -c 'MeetingCandidateResolverTests' scripts/fork.sh` prints 1 and `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing. Evidence: count printed 1, `bash -n` and `shellcheck` printed nothing and exited 0.
- [x] T013 Add the patch row to the key files table and raise the patch count in the status example (`transcriber-app/fork/README.md:33-36,59`). Verify: `grep -c '0007-late-calendar-auto-record.patch' transcriber-app/fork/README.md` prints 1. Evidence: count printed 1, status example reads `7 patch(es)`.
- [x] T023 Added on 2026-12-05 by ADR-002 with the operator's approval. Add the policy helper `lateAutoRecordEvents` and one statement in the `if isMeetingRecording()` branch of `checkUpcomingCalendarNotifications` (`$S/TranscriberApp/ScheduledMeetingNotificationPolicy.swift`, `$S/TranscriberApp/TranscriberController.swift:4852`). Verify: `grep -c 'lateAutoRecordEvents' "$A/native/TranscriberNative/Sources/TranscriberApp/ScheduledMeetingNotificationPolicy.swift" "$A/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift"` prints 1 for each and `grep -c 'autoRecordGracePeriod'` on the controller still prints 2. Evidence: both printed 1 and the controller printed 2.
- [x] T024 Add the tests `lateAutoRecordEventsIncludeLateStart`, `lateAutoRecordEventsBoundaries`, `lateAutoRecordEventsSkipEndedEvent` and `lateAutoRecordEventsRequireJoinableEvent` after `startPromptKeepsNinetySecondWindow` (`$T/MeetingNotificationControllerTests.swift`). Verify: `grep -c 'func lateAutoRecordEvents' "$A/native/TranscriberNative/Tests/TranscriberTests/MeetingNotificationControllerTests.swift"` prints 4. Evidence: printed 4.
- [x] T025 Prove the new tests with scratch mutants in the clone, each restored byte for byte (`$A`). Verify: each mutant makes `gate` exit 1 with a named failing test. Evidence: no late filter, 90 second edge exclusive, helper on the 90 second window, helper threshold 60 seconds, join link ignored and no end bound each failed at least one `lateAutoRecordEvents` test. A mutant that removed the controller statement passed all 134 tests, because the statement has no unit seam.
- [x] T026 Run the phase suites against the clone and save the patch again (`$A`). Verify: `gate 'MeetingCandidateResolverTests|MeetingNotificationControllerTests|GoogleCalendarTests' "$A"` prints `Test run with 134 tests in 3 suites passed` and `gate exit=0`, then `resave_patch 0007-late-calendar-auto-record.patch` exits 0. Evidence: 134 tests passed, resave exit 0, patch 16,081 bytes, reverse check exit 0, chime count 0.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T014 Run the phase suites from the tree (`$T`). Verify: `gate 'MeetingCandidateResolverTests|MeetingNotificationControllerTests|GoogleCalendarTests'` prints `Test run with 128 tests in 3 suites passed` and then `gate exit=0`. Evidence: `Test run with 134 tests in 3 suites passed`, `gate exit=0`.
- [x] T015 Run the whole gate list from the tree, read from `scripts/fork.sh` so a missing suite shows (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints a result line that ends in `passed` and then `gate exit=0`. The planned count is 342 tests in 17 suites. A lower count means a suite is missing from `TEST_FILTERS`. Evidence: `Test run with 356 tests in 17 suites passed`, `gate exit=0` after the amendment of 2026-12-05. The plan said 342, the difference is explained in `scratch/baseline.txt`.
- [x] T016 Build and check the staged app, which needs no quit of Skilled Transcriber (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok` and names `fork settings`. The build log is long, so never print it whole. Evidence: exit 0, last line `ok    .../stage/Skilled Transcriber.app: signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings`.
- [x] T017 Confirm the fork setting from patch 0001 is still in the staged binary (`$C/stage/Skilled Transcriber.app`). Verify: `grep -caF auto_record_detected_meeting_platforms "$C/stage/Skilled Transcriber.app/Contents/MacOS/Transcriber"` prints 1 or more. Evidence: printed 1.
- [ ] T018 Wait for install point B, which phase 007 performs after the operator has quit Skilled Transcriber (`/Applications/Skilled Transcriber.app`). Verify: `bash scripts/fork.sh status` prints an `installed` line that holds `fork build`, and `specs/system/010-app-fork-improvements/007-auto-export-overwrite-log-rotation/scratch/install-B.txt` holds the undo line. Operator item: the install point and its git-ignored record are the operator's and the box stays unticked.
- [ ] T019 Operator step: run the user-visible check in the installed app (`/Applications/Skilled Transcriber.app`). Verify: With calendar auto-record on, open Skilled Transcriber three minutes after a calendar meeting with a join link began: the confirmation prompt appears or the recording starts. A Slack huddle still starts recording at once, which proves patch 0001 still works. The operator reports what was seen and the session that closes the phase writes it into `scratch/user-check.txt`. Operator item: the running-app check stays unticked in `scratch/user-check.txt` and is listed in `implementation-summary.md`.
- [x] T020 Add a dated line for this patch to the timeline (`references/history-and-open-items.md`). Verify: `grep -c '0007' references/history-and-open-items.md` prints 1 or more. Evidence: the grep printed 1.
- [x] T021 Validate this folder (`specs/system/010-app-fork-improvements/005-chime-detection-calendar-window`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/005-chime-detection-calendar-window --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. The validator may print a derived metadata repair line first. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link. Evidence: `repair-derived.cjs --folder --apply` repaired 1, `validate.sh --strict` printed `RESULT: PASSED` with Errors 0 and Warnings 0.
- [ ] T022 Operator item: the commit and push of this phase, only on the operator's go-ahead for this phase (`transcriber-app/`, `scripts/fork.sh`, `references/`). The code is in the fresh public history (parent phase map `spec.md:234`, Done a475be8) and this lane does not push, so the box stays unticked. Report the gate and build results first and wait. After the go-ahead, stage only what this phase changed: `transcriber-app/fork/patches/0007-late-calendar-auto-record.patch`, the files that patch changed under `transcriber-app/native`, `transcriber-app/fork/README.md`, `scripts/fork.sh` and `references/history-and-open-items.md`. The packet docs under `specs/personal/` are git-ignored and stay out. Stop if the staged diff holds a name, an email address or meeting content. Commit by the repository's commit rules and push. Verify: `git status --short -- transcriber-app scripts/fork.sh | wc -l` prints 0, `git log -1 --name-only --format=%s | grep -c '0007-late-calendar-auto-record.patch'` prints 1 and `git status -sb | head -n 1 | grep -c ahead` prints 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`. The implementing agent stops with only the `Wait for install point`, `Operator step` and commit tasks open. The commit task closes on the operator's go-ahead for this phase, and the phase closes at its install point. Left open at recC closure on 2026-12-18: T018, T019 and T022 remain operator items and are listed in `implementation-summary.md`
- [x] No `[B]` blocked tasks remaining
- [ ] Manual verification passed. Operator item: the running-app check stays unticked in `scratch/user-check.txt`
- [x] `transcriber-app/fork/patches/0007-late-calendar-auto-record.patch` exists and `git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0007-late-calendar-auto-record.patch` exits 0. Historical evidence at the phase hand-back. Note: `014-fork-model-switch` retired the patch folder on purpose (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38,40`) and the feature lives at `app/fork/features.tsv:8`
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

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/005-chime-detection-calendar-window/spec.md` prints 9 after REQ-009 Evidence: printed 9.
- [x] CHK-002 [P0] Approach defined: `grep -c '^## ' specs/system/010-app-fork-improvements/005-chime-detection-calendar-window/plan.md` prints 9 or more Evidence: printed 9.
- [x] CHK-003 [P1] Every earlier patch is saved: `ls transcriber-app/fork/patches | wc -l` prints 6 before this phase starts Evidence: printed 6 before this phase started.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] The package builds with no new warning in the changed files: after the first clone gate that follows the last source edit, `warn_count <File.swift>` prints at most the count of the pin for each changed source file, which is 9 for `TranscriberController.swift`, 6 for `MeetingSession.swift`, 1 for `MeetingNotificationController.swift` and 0 for every other file this packet changes Evidence: `warn_count` printed 0 for `ScheduledMeetingNotificationPolicy.swift` and 9 for `TranscriberController.swift`, the pin count.
- [x] CHK-011 [P0] `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing Evidence: printed nothing, exit 0.
- [x] CHK-012 [P1] The patch applies cleanly in reverse: `git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0007-late-calendar-auto-record.patch` exits 0 Evidence: exit 0.
- [x] CHK-013 [P1] No code comment names a spec path, a phase number or a requirement id: `grep -c 'REQ-\|specs/personal' transcriber-app/fork/patches/0007-late-calendar-auto-record.patch` prints 0 Evidence: printed 0.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence. Left open at recC closure on 2026-12-18: AC-006 is Deferred to the operator (manual Slack huddle check in the installed app), and the other rows are Met or Superseded by ADR-001
- [x] CHK-021 [P0] `gate 'MeetingCandidateResolverTests|MeetingNotificationControllerTests|GoogleCalendarTests'` prints a result line that ends in `passed` and then `gate exit=0` Evidence: `Test run with 134 tests in 3 suites passed`, `gate exit=0`.
- [x] CHK-024 [P1] REQ-009 is covered: the four `lateAutoRecordEvents` tests pass and each fails under a scratch mutant. Evidence: `gate` printed `Test run with 134 tests in 3 suites passed`, six mutants each failed a named test. The controller statement has no unit seam.
- [ ] CHK-022 [P1] The edge cases of `spec.md` each have a test or a recorded manual check in `scratch/user-check.txt`. Operator item: the recorded manual check stays unticked
- [ ] CHK-023 [P1] The user-visible check after install point B is recorded in `scratch/user-check.txt`. Operator item: the running-app check stays unticked and is listed in `implementation-summary.md`
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] N/A for secrets: the phase reads no credential Evidence: N/A, no credential read.
- [x] CHK-031 [P0] A recording never starts for an event that has ended: test `autoRecordCandidatesStopAtEventEnd` passes Evidence: test `autoRecordCandidatesStopAtEventEnd` passes and a mutant without the end bound failed it.
- [x] CHK-032 [P1] N/A for auth: the phase adds no network call and no credential Evidence: N/A, no network call.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md`, `plan.md` and `tasks.md` name the same patch file: `grep -l '0007-late-calendar-auto-record.patch' specs/system/010-app-fork-improvements/005-chime-detection-calendar-window/spec.md specs/system/010-app-fork-improvements/005-chime-detection-calendar-window/plan.md specs/system/010-app-fork-improvements/005-chime-detection-calendar-window/tasks.md | wc -l` prints 3 Evidence: printed 3.
- [x] CHK-041 [P1] `transcriber-app/fork/README.md` lists the patch: `grep -c '0007-late-calendar-auto-record.patch' transcriber-app/fork/README.md` prints 1 Evidence: printed 1.
- [x] CHK-042 [P2] `references/history-and-open-items.md` holds the dated timeline line Evidence: the timeline row exists.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes live in `specs/system/010-app-fork-improvements/005-chime-detection-calendar-window/scratch/` only Evidence: only `scratch/baseline.txt`.
- [x] CHK-051 [P1] The authoring clone and the rehearsal stay under `~/Library/Caches/transcriber-fork/`: `git status --short | grep -c author` prints 0 Evidence: printed 0.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 7/8 |
| P1 Items | 11 | 9/11 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-05
<!-- /ANCHOR:summary -->

---
