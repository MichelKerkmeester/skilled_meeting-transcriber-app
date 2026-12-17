---
title: "Tasks: Phase 8: speaker-labels-diarization-signal"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "speaker labels diarization signal tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 8: speaker-labels-diarization-signal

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

Run every command from the system folder. Paste this block into the shell first. Every source edit is made in the authoring clone `$A` at the same relative path as the `$S` or `$T` path a task names. The tree under `muesli-app/` changes only when `save_patch` applies the saved patch. Run one fork command at a time, because they share one cache.

Rules for the implementing agent, added by the final review of 2026-12-05:

- **Work in number order.** Paste the block again in every new shell. Read the Design Contract in `plan.md` before the first Implementation task. Its names and wording are binding.
- **`scratch/` means the `scratch/` folder of this phase folder**, never a folder in the system root.
- **Line numbers were read at the pin with patches 0001 and 0002.** An earlier phase of this packet can shift them by a few lines in a file it also changes. The Setup tasks confirm each anchor by its text, so trust the text.
- **`gate` is quiet.** It writes the whole output to `$C/gate-last.log` and prints only failure lines, the result line and `gate exit=<code>`. Never print that log whole, because one build writes about 5,000 warning lines. The first gate on this Mac builds for about 150 seconds, and a switch between the clone and the tree builds again.
- **A passing gate has three marks**: the result line reads `Test run with <N> tests in <M> suites passed`, the next line reads `gate exit=0` and N is the count the task names. A filter that selects nothing also exits 0, with `0 tests`, so a lower N is a failure. When you add another number of tests than planned, N moves by that number and you write the reason into `scratch/baseline.txt`.
- **A failing test is named by its display string**, the text inside `@Test("...")`, not by its function name. Find it by its `recorded an issue at <file>` line.
- **`save_patch` runs once per patch.** It refuses an empty change and an existing patch file. To change a patch that is already saved, edit the clone, run the clone gate and then run `resave_patch <file>`. If `save_patch` or `resave_patch` prints an error, mark the task `[B]` with the output and stop.
- **Operator steps are not yours.** A task that starts with `Operator step` or `Wait for install point` stays unchecked. Never run `bash scripts/fork.sh install`. Never read `~/Library/Application Support/Muesli`, `meeting-notes/` or `local-settings.json`. Never run `muesli-cli` or `scripts/file_new_meeting.py` against the real library. A test that needs a database builds a throwaway one in a temp folder. Do every other task, the timeline task and the validate task included, then stop and report which tasks are left for the operator.
- **The commit task waits for a go-ahead.** The last task of this phase commits and pushes it. Do every other task that is yours first, then report and stop. Run the commit task only after the operator gives the go-ahead for this phase. A go-ahead for another phase does not count. The next phase starts after this commit, so the shared tree never holds more than one uncommitted patch.
- **Stop instead of guessing.** When a Setup task prints something else than its Verify states, mark it `[B]` with the output and stop.

```bash
S=muesli-app/native/MuesliNative/Sources
T=muesli-app/native/MuesliNative/Tests/MuesliTests
C="$HOME/Library/Caches/muesli-fork"
A="$C/author/src"

author_clone() {
  rm -rf "$C/author"
  git clone -q --depth 1 --branch "$(sed -n 's/.*"tag": "\(.*\)".*/\1/p' muesli-app/fork/UPSTREAM.json)" https://github.com/Muesli-HQ/muesli.git "$A"
  for p in muesli-app/fork/patches/*.patch
  do
    git -C "$A" apply --3way "$PWD/$p" && git -C "$A" add -A && git -C "$A" -c user.name=muesli-fork -c user.email=muesli-fork@localhost commit -qm "$(basename "$p" .patch)"
  done
}

gate() {
  mkdir -p "$C/src"
  rsync -a --delete --filter='P native/MuesliNative/LocalVQE/lib/' --exclude=/fork/ --exclude=/.git/ "${2:-muesli-app}/" "$C/src/" || return 1
  swift test --package-path "$C/src/native/MuesliNative" --scratch-path "$C/spm/test" --filter "$1" > "$C/gate-last.log" 2>&1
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
  if [ -e "muesli-app/fork/patches/$1" ]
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
  git -C "$A" diff --cached --full-index HEAD > "muesli-app/fork/patches/$1" &&
    git -C "$A" -c user.name=muesli-fork -c user.email=muesli-fork@localhost commit -qm "${1%.patch}" &&
    git apply --directory=muesli-app "muesli-app/fork/patches/$1"
}

resave_patch() {
  if [ "$(git -C "$A" log -1 --format=%s)" != "${1%.patch}" ]
  then
    echo "resave_patch: the last commit of the clone is not $1" >&2
    return 1
  fi
  git apply --directory=muesli-app --reverse "muesli-app/fork/patches/$1" &&
    git -C "$A" add -A &&
    git -C "$A" -c user.name=muesli-fork -c user.email=muesli-fork@localhost commit -q --amend --no-edit &&
    git -C "$A" diff --full-index HEAD~1 HEAD > "muesli-app/fork/patches/$1" &&
    git apply --directory=muesli-app "muesli-app/fork/patches/$1"
}
```
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

**Decision of 2026-12-05, gate cleared.** The operator builds this phase and reuses from upstream what the pinned tree holds. The review's finding is fixed in the Design Contract: the reason goes to `meeting-diarization-failures.log` in the Muesli support folder, which needs no diagnostics flag, and the tests cover that writer. No task of this phase waits for an answer.

- [x] T001 Rebuild the authoring clone with every saved patch applied (`$A`). Verify: `author_clone && test "$(git -C "$A" rev-list --count HEAD)" -eq "$(( $(ls muesli-app/fork/patches/*.patch | wc -l) + 1 ))" && echo clone-ok` prints `clone-ok`.
- [x] T002 Confirm the tree equals the clone before any edit (`muesli-app/native/MuesliNative`). Verify: `diff -rq "$A/native/MuesliNative/Sources" $S && diff -rq "$A/native/MuesliNative/Tests" muesli-app/native/MuesliNative/Tests && echo tree-ok` prints `tree-ok` and nothing else.
- [x] T003 Confirm the swallowed error (`$S/MuesliNativeApp/MeetingSession.swift:934-940`). Verify: `grep -n 'try? await transcriptionCoordinator.diarizeSystemAudio' $S/MuesliNativeApp/MeetingSession.swift | cut -d: -f1` prints 937.
- [x] T004 Confirm the upstream microphone branch whose shape this patch follows (`$S/MuesliNativeApp/MeetingSession.swift:948-956`). Verify: `grep -n 'mic diarization failed, keeping single mic speaker' $S/MuesliNativeApp/MeetingSession.swift | cut -d: -f1` prints 955.
- [x] T005 Confirm the upstream log append whose shape the writer follows, and that the diagnostics type is a plain class an extension can reach (`$S/MuesliNativeApp/MeetingHookRunner.swift`, `$S/MuesliNativeApp/MeetingSessionDiagnostics.swift:158`). Verify: `grep -c 'private func writeLog' $S/MuesliNativeApp/MeetingHookRunner.swift` prints 1 and `grep -c '^final class MeetingSessionDiagnostics' $S/MuesliNativeApp/MeetingSessionDiagnostics.swift` prints 1. Write both counts into `scratch/baseline.txt`.
- [x] T006 Check the open state of the upstream speaker stack before writing (`github.com/Muesli-HQ/muesli`). Verify: `gh api repos/Muesli-HQ/muesli/pulls/648 --jq .state` prints `open`. If it prints `closed`, stop and ask whether this phase is still wanted, because commit `83163f7158` of that PR replaces the lines this patch changes.
- [x] T007 Record the baseline of the suites this phase touches (`$T`). Verify: `gate 'MeetingSessionDiagnosticsTests|TranscriptFormatterTests'` prints `Test run with 33 tests in 2 suites passed` and then `gate exit=0`. Write the count into `scratch/baseline.txt`. 33 is the count measured at this pin on 2026-12-05.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T008 Replace the `try?` with the `do` and `catch` of the Design Contract: the `catch` writes one stderr line through `ContentPrivacy.shared.logDescription` and calls `MeetingSessionDiagnostics.recordSystemDiarizationFailure(error)` (`$S/MuesliNativeApp/MeetingSession.swift:934-940`). Verify: `grep -c 'try? await transcriptionCoordinator.diarizeSystemAudio' "$A/native/MuesliNative/Sources/MuesliNativeApp/MeetingSession.swift"` prints 0 and `grep -c 'recordSystemDiarizationFailure' "$A/native/MuesliNative/Sources/MuesliNativeApp/MeetingSession.swift"` prints 1.
- [x] T009 Create the writer file with the extension, the log name and `recordSystemDiarizationFailure(_:directory:now:)`, as the Writer and Append bullets of the Design Contract state (`$S/MuesliNativeApp/SystemDiarizationFailureLog.swift`). Verify: `grep -c 'func recordSystemDiarizationFailure' "$A/native/MuesliNative/Sources/MuesliNativeApp/SystemDiarizationFailureLog.swift"` prints 1 and `grep -c 'MeetingDiagnostics.enabled\|isEnabled' "$A/native/MuesliNative/Sources/MuesliNativeApp/SystemDiarizationFailureLog.swift"` prints 0.
- [x] T010 Confirm that the flag-gated report writer is untouched (`$S/MuesliNativeApp/MeetingSessionDiagnostics.swift`). Verify: `git -C "$A" status --short -- native/MuesliNative/Sources/MuesliNativeApp/MeetingSessionDiagnostics.swift | wc -l` prints 0.
- [x] T011 Add the tests `systemDiarizationFailureIsRecordedWithoutDiagnosticsFlag`, `systemDiarizationFailuresAppend` and `systemDiarizationFailureRecordNeverThrows` inside the suite, after the existing test, as the Design Contract describes them (`$T/MeetingSessionDiagnosticsTests.swift`). Verify: `grep -c 'systemDiarizationFailureIsRecordedWithoutDiagnosticsFlag\|systemDiarizationFailuresAppend\|systemDiarizationFailureRecordNeverThrows' "$A/native/MuesliNative/Tests/MuesliTests/MeetingSessionDiagnosticsTests.swift"` prints 3.
- [x] T012 Run the phase suites against the clone until green (`$A`). Verify: `gate 'MeetingSessionDiagnosticsTests|TranscriptFormatterTests' "$A"` prints `Test run with 36 tests in 2 suites passed` and then `gate exit=0`. 36 is the baseline plus the 3 tests this phase adds.
- [x] T013 Save the patch and apply it to the tree (`muesli-app/fork/patches/0010-system-diarization-failure-signal.patch`). Verify: `save_patch 0010-system-diarization-failure-signal.patch && git apply --directory=muesli-app --reverse --check muesli-app/fork/patches/0010-system-diarization-failure-signal.patch && echo applied` prints `applied`.
- [x] T014 Add `MeetingSessionDiagnosticsTests` and `TranscriptFormatterTests` to the `TEST_FILTERS` array that phase 001 introduced, one suite name per line before the closing `)` (`scripts/fork.sh`). Verify: `grep -c 'MeetingSessionDiagnosticsTests' scripts/fork.sh` prints 1 and `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing.
- [x] T015 Add the patch row to the key files table and raise the patch count in the status example (`muesli-app/fork/README.md:33-36,59`). The row carries the attribution of the Design Contract: both upstream shapes with PR and commit, the MIT licence and the note that the failure log has no rotation. Verify: `grep -c '0010-system-diarization-failure-signal.patch' muesli-app/fork/README.md` prints 1 and `grep '0010-system-diarization-failure-signal.patch' muesli-app/fork/README.md | grep -c 'MIT'` prints 1.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T016 Run the phase suites from the tree (`$T`). Verify: `gate 'MeetingSessionDiagnosticsTests|TranscriptFormatterTests'` prints `Test run with 36 tests in 2 suites passed` and then `gate exit=0`.
- [x] T017 Run the whole gate list from the tree, read from `scripts/fork.sh` so a missing suite shows (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints a result line that ends in `passed` and then `gate exit=0`. The planned count is 496 tests in 21 suites. A lower count means a suite is missing from `TEST_FILTERS`.
- [x] T018 Build and check the staged app, which needs no quit of Muesli (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok` and names `fork settings`. The build log is long, so never print it whole.
- [ ] T019 Wait for install point C, which phase 010 performs after the operator has quit Muesli (`/Applications/Muesli.app`). Verify: `bash scripts/fork.sh status` prints an `installed` line that holds `fork build`, and `specs/system/010-app-fork-improvements/010-meeting-chat-cap-stop-words/scratch/install-C.txt` holds the undo line.
- [ ] T020 Operator step: run the user-visible check in the installed app (`/Applications/Muesli.app`). Verify: A call with two remote speakers still shows `Speaker 1` and `Speaker 2` in the transcript, and a one-to-one call still shows `Speaker 1` for the other side. Nothing new is visible on success. After a failure the Muesli support folder holds `meeting-diarization-failures.log` with one line for it, and the operator reads that file. No agent reads the support folder. The operator reports what was seen and the session that closes the phase writes it into `scratch/user-check.txt`.
- [x] T021 Add a dated line for this patch to the timeline (`references/history-and-open-items.md`). Verify: `grep -c '0010' references/history-and-open-items.md` prints 1 or more.
- [x] T022 Validate this folder (`specs/system/010-app-fork-improvements/008-speaker-labels-diarization-signal`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/008-speaker-labels-diarization-signal --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. The validator may print a derived metadata repair line first. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link.
- [ ] T023 Commit and push this phase, only on the operator's go-ahead for this phase (`muesli-app/`, `scripts/fork.sh`, `references/`). Report the gate and build results first and wait. After the go-ahead, stage only what this phase changed: `muesli-app/fork/patches/0010-system-diarization-failure-signal.patch`, the files that patch changed under `muesli-app/native`, `muesli-app/fork/README.md`, `scripts/fork.sh` and `references/history-and-open-items.md`. The packet docs under `specs/personal/` are git-ignored and stay out. Stop if the staged diff holds a name, an email address or meeting content. Commit by the repository's commit rules and push. Verify: `git status --short -- muesli-app scripts/fork.sh | wc -l` prints 0, `git log -1 --name-only --format=%s | grep -c '0010-system-diarization-failure-signal.patch'` prints 1 and `git status -sb | head -n 1 | grep -c ahead` prints 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`. The implementing agent stops with only the `Wait for install point`, `Operator step` and commit tasks open. The commit task closes on the operator's go-ahead for this phase, and the phase closes at its install point
- [ ] No `[B]` blocked tasks remaining
- [ ] Manual verification passed
- [ ] `muesli-app/fork/patches/0010-system-diarization-failure-signal.patch` exists and `git apply --directory=muesli-app --reverse --check muesli-app/fork/patches/0010-system-diarization-failure-signal.patch` exits 0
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

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/008-speaker-labels-diarization-signal/spec.md` prints 8
- [x] CHK-002 [P0] Approach defined: `grep -c '^## ' specs/system/010-app-fork-improvements/008-speaker-labels-diarization-signal/plan.md` prints 9 or more
- [x] CHK-003 [P1] Every earlier patch is saved: `ls muesli-app/fork/patches | wc -l` prints 9 before this phase starts
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] The package builds with no new warning in the changed files: after the first clone gate that follows the last source edit, `warn_count <File.swift>` prints at most the count of the pin for each changed source file, which is 9 for `MuesliController.swift`, 6 for `MeetingSession.swift`, 1 for `MeetingNotificationController.swift` and 0 for every other file this packet changes
- [x] CHK-011 [P0] `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing
- [x] CHK-012 [P1] The patch applies cleanly in reverse: `git apply --directory=muesli-app --reverse --check muesli-app/fork/patches/0010-system-diarization-failure-signal.patch` exits 0
- [x] CHK-013 [P1] No code comment names a spec path, a phase number or a requirement id: `grep -c 'REQ-\|specs/personal' muesli-app/fork/patches/0010-system-diarization-failure-signal.patch` prints 0
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence
- [x] CHK-021 [P0] `gate 'MeetingSessionDiagnosticsTests|TranscriptFormatterTests'` prints a result line that ends in `passed` and then `gate exit=0`
- [ ] CHK-022 [P1] The edge cases of `spec.md` each have a test or a recorded manual check in `scratch/user-check.txt`
- [ ] CHK-023 [P1] The user-visible check after install point C is recorded in `scratch/user-check.txt`
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] The new log line holds no transcript text: it prints `ContentPrivacy.shared.logDescription(error)` only
- [x] CHK-031 [P0] N/A for input validation: the phase reads no user input
- [x] CHK-032 [P1] N/A for auth: the phase adds no network call and no credential
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md`, `plan.md` and `tasks.md` name the same patch file: `grep -l '0010-system-diarization-failure-signal.patch' specs/system/010-app-fork-improvements/008-speaker-labels-diarization-signal/spec.md specs/system/010-app-fork-improvements/008-speaker-labels-diarization-signal/plan.md specs/system/010-app-fork-improvements/008-speaker-labels-diarization-signal/tasks.md | wc -l` prints 3
- [x] CHK-041 [P1] `muesli-app/fork/README.md` lists the patch: `grep -c '0010-system-diarization-failure-signal.patch' muesli-app/fork/README.md` prints 1
- [x] CHK-042 [P2] `references/history-and-open-items.md` holds the dated timeline line
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes live in `specs/system/010-app-fork-improvements/008-speaker-labels-diarization-signal/scratch/` only
- [x] CHK-051 [P1] The authoring clone and the rehearsal stay under `~/Library/Caches/muesli-fork/`: `git status --short | grep -c author` prints 0
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 0/8 |
| P1 Items | 10 | 0/10 |
| P2 Items | 1 | 0/1 |

**Verification Date**: 2026-12-05
<!-- /ANCHOR:summary -->

---
