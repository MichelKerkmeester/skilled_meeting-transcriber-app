---
title: "Tasks: Phase 9: chunk-rotation-word-splits"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "chunk rotation word splits tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 9: chunk-rotation-word-splits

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

- [x] T001 Rebuild the authoring clone with every saved patch applied (`$A`). Verify: `author_clone && test "$(git -C "$A" rev-list --count HEAD)" -eq "$(( $(ls transcriber-app/fork/patches/*.patch | wc -l) + 1 ))" && echo clone-ok` prints `clone-ok`.
- [x] T002 Confirm the tree equals the clone before any edit (`transcriber-app/native/TranscriberNative`). Verify: `diff -rq "$A/native/TranscriberNative/Sources" $S && diff -rq "$A/native/TranscriberNative/Tests" transcriber-app/native/TranscriberNative/Tests && echo tree-ok` prints `tree-ok` and nothing else.
- [x] T003 Confirm the chunk durations and the forced rotation (`$S/TranscriberApp/StreamingVadController.swift:38-47,139-153`). Verify: `sed -n -e 40p -e 42p $S/TranscriberApp/StreamingVadController.swift` prints `            minChunkDuration: 3.0,` and `            maxChunkDuration: 5.0,`.
- [x] T004 Read the VAD event kinds from the checked-out FluidAudio package, which the first gate of phase 001 fetched (`$C/spm/test/checkouts/FluidAudio/Sources/FluidAudio/VAD/VadTypes.swift`). Verify: `rg -n 'case speechStart|case speechEnd' "$C/spm/test/checkouts" | wc -l` prints 2 or more. Write the exact case names into `scratch/baseline.txt`. The review found both cases in FluidAudio 0.17.3. When only the end case exists, mark the task `[B]` and stop.
- [x] T005 Record the baseline of the suites this phase touches (`$T`). Verify: `gate 'StreamingVadControllerTests'` prints `Test run with 5 tests in 1 suite passed` and then `gate exit=0`. Write the count into `scratch/baseline.txt`. 5 is the count measured at this pin on 2026-12-05.
- [x] T006 Add the failing test `forcedRotationWaitsForSpeechEnd` at the end of the suite, written against today's four-argument initializer as the Design Contract describes (`$T/StreamingVadControllerTests.swift`). Verify: `gate 'StreamingVadControllerTests' "$A"` prints a `recorded an issue at StreamingVadControllerTests.swift` line, a result line with 6 tests that ends in `failed` and then `gate exit=1`, which shows today's mid-speech cut.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T007 Add `isSpeechActive` and `rotationPending` to `State`, a stored `hardLimitExtension` and a `hardLimitExtension: TimeInterval = 3.0` parameter after `maxChunkDuration` on the internal initializer (`$S/TranscriberApp/StreamingVadController.swift:17-25,49-60`). Verify: `grep -c 'rotationPending' "$A/native/TranscriberNative/Sources/TranscriberApp/StreamingVadController.swift"` prints 1 or more and `grep -c 'hardLimitExtension' "$A/native/TranscriberNative/Sources/TranscriberApp/StreamingVadController.swift"` prints 3 or more.
- [x] T008 Set and clear `isSpeechActive` from the VAD events and emit a pending cut at the end of speech, as the Design Contract states (`$S/TranscriberApp/StreamingVadController.swift:196-218`). Verify: `grep -c 'isSpeechActive' "$A/native/TranscriberNative/Sources/TranscriberApp/StreamingVadController.swift"` prints 3 or more.
- [x] T009 Make `handleMaxDurationTimer` mark a pending cut during speech, move the timer's fire date to the hard limit and force the cut when it fires again, as the Design Contract states (`$S/TranscriberApp/StreamingVadController.swift:139-153`). Verify: `gate 'StreamingVadControllerTests' "$A"` prints `Test run with 6 tests in 1 suite passed` and then `gate exit=0`.
- [x] T010 Reset both flags in `start` and `stop` and clear a pending cut in `notifyRotation` (`$S/TranscriberApp/StreamingVadController.swift:62-72,98-104,128-137`). Verify: `grep -c 'rotationPending = false' "$A/native/TranscriberNative/Sources/TranscriberApp/StreamingVadController.swift"` prints 3 or more.
- [x] T011 Add the tests `pendingRotationIsForcedAtHardLimit`, `forcedRotationDuringSilenceIsImmediate` and `pendingRotationDoesNotSurviveRestart` at the end of the suite, before its closing brace, as the Design Contract describes them (`$T/StreamingVadControllerTests.swift`). Verify: `grep -c '@Test' "$A/native/TranscriberNative/Tests/TranscriberTests/StreamingVadControllerTests.swift"` prints 9.
- [x] T012 Run the phase suites against the clone until green (`$A`). Verify: `gate 'StreamingVadControllerTests' "$A"` prints `Test run with 11 tests in 1 suite passed` and then `gate exit=0`. 9 is the baseline plus the 4 tests this phase adds.
- [x] T013 Save the patch and apply it to the tree (`transcriber-app/fork/patches/0011-defer-forced-chunk-rotation-to-speech-end.patch`). Verify: `save_patch 0011-defer-forced-chunk-rotation-to-speech-end.patch && git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0011-defer-forced-chunk-rotation-to-speech-end.patch && echo applied` prints `applied`.
- [x] T014 Add `StreamingVadControllerTests` to the `TEST_FILTERS` array that phase 001 introduced, one suite name per line before the closing `)` (`scripts/fork.sh`). Verify: `grep -c 'StreamingVadControllerTests' scripts/fork.sh` prints 1 and `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing.
- [x] T015 Add the patch row to the key files table and raise the patch count in the status example (`transcriber-app/fork/README.md:33-36,59`). Verify: `grep -c '0011-defer-forced-chunk-rotation-to-speech-end.patch' transcriber-app/fork/README.md` prints 1.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T016 Run the phase suites from the tree (`$T`). Verify: `gate 'StreamingVadControllerTests'` prints `Test run with 11 tests in 1 suite passed` and then `gate exit=0`.
- [x] T017 Run the whole gate list from the tree, read from `scripts/fork.sh` so a missing suite shows (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints a result line that ends in `passed` and then `gate exit=0`. The planned count is 505 tests in 22 suites. A lower count means a suite is missing from `TEST_FILTERS`.
- [x] T018 Build and check the staged app, which needs no quit of Skilled Transcriber (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok` and names `fork settings`. The build log is long, so never print it whole.
- [ ] T019 Wait for install point C, which phase 010 performs after the operator has quit Skilled Transcriber (`/Applications/Skilled Transcriber.app`). Verify: `bash scripts/fork.sh status` prints an `installed` line that holds `fork build`, and `specs/system/010-app-fork-improvements/010-meeting-chat-cap-stop-words/scratch/install-C.txt` holds the undo line. Operator item: phase 010 recorded install point C reached (parent decision record Q101, "Install now") and the undo line lives in git-ignored scratch, so the box stays unticked.
- [ ] T020 Operator step: run the user-visible check in the installed app (`/Applications/Skilled Transcriber.app`). Verify: Record a meeting of five minutes or more with long stretches of continuous speech. Read the transcript for words broken by a space, such as a long word split in two. None should appear at chunk boundaries. The live transcript may lag up to three seconds more than before. The operator reports what was seen and the session that closes the phase writes it into `scratch/user-check.txt`. Operator item: the running-app check stays unticked in `scratch/user-check.txt` and is listed in `implementation-summary.md`.
- [x] T021 Add a dated line for this patch to the timeline (`references/history-and-open-items.md`). Verify: `grep -c '0011' references/history-and-open-items.md` prints 1 or more.
- [x] T022 Validate this folder (`specs/system/010-app-fork-improvements/009-chunk-rotation-word-splits`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/009-chunk-rotation-word-splits --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. The validator may print a derived metadata repair line first. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link.
- [ ] T023 Operator item: the commit and push of this phase, only on the operator's go-ahead for this phase (`transcriber-app/`, `scripts/fork.sh`, `references/`). The code is in the fresh public history (parent phase map `spec.md:238`, Done 8888d38, ac95720) and this lane does not push, so the box stays unticked. Report the gate and build results first and wait. After the go-ahead, stage only what this phase changed: `transcriber-app/fork/patches/0011-defer-forced-chunk-rotation-to-speech-end.patch`, the files that patch changed under `transcriber-app/native`, `transcriber-app/fork/README.md`, `scripts/fork.sh` and `references/history-and-open-items.md`. The packet docs under `specs/personal/` are git-ignored and stay out. Stop if the staged diff holds a name, an email address or meeting content. Commit by the repository's commit rules and push. Verify: `git status --short -- transcriber-app scripts/fork.sh | wc -l` prints 0, `git log -1 --name-only --format=%s | grep -c '0011-defer-forced-chunk-rotation-to-speech-end.patch'` prints 1 and `git status -sb | head -n 1 | grep -c ahead` prints 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`. The implementing agent stops with only the `Wait for install point`, `Operator step` and commit tasks open. The commit task closes on the operator's go-ahead for this phase, and the phase closes at its install point. Left open at recC closure on 2026-12-18: T019, T020 and T023 remain operator items and are listed in `implementation-summary.md`
- [x] No `[B]` blocked tasks remaining Evidence: no task in this file carries `[B]`.
- [ ] Manual verification passed. Operator item: the running-app check stays unticked in `scratch/user-check.txt`
- [x] `transcriber-app/fork/patches/0011-defer-forced-chunk-rotation-to-speech-end.patch` exists and `git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0011-defer-forced-chunk-rotation-to-speech-end.patch` exits 0. Historical evidence at the phase hand-back. Note: `014-fork-model-switch` retired the patch folder on purpose (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38,40`) and the feature lives at `app/fork/features.tsv:12`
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

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/009-chunk-rotation-word-splits/spec.md` prints 6
- [x] CHK-002 [P0] Approach defined: `grep -c '^## ' specs/system/010-app-fork-improvements/009-chunk-rotation-word-splits/plan.md` prints 9 or more
- [x] CHK-003 [P1] Every earlier patch is saved: `ls transcriber-app/fork/patches | wc -l` prints 10 before this phase starts
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] The package builds with no new warning in the changed files: after the first clone gate that follows the last source edit, `warn_count <File.swift>` prints at most the count of the pin for each changed source file, which is 9 for `TranscriberController.swift`, 6 for `MeetingSession.swift`, 1 for `MeetingNotificationController.swift` and 0 for every other file this packet changes
- [x] CHK-011 [P0] `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing
- [x] CHK-012 [P1] The patch applies cleanly in reverse: `git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0011-defer-forced-chunk-rotation-to-speech-end.patch` exits 0
- [x] CHK-013 [P1] No code comment names a spec path, a phase number or a requirement id: `grep -c 'REQ-\|specs/personal' transcriber-app/fork/patches/0011-defer-forced-chunk-rotation-to-speech-end.patch` prints 0
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence
- [x] CHK-021 [P0] `gate 'StreamingVadControllerTests'` prints a result line that ends in `passed` and then `gate exit=0`
- [x] CHK-022 [P1] The edge cases of `spec.md` each have a test or a recorded manual check in `scratch/user-check.txt` Evidence: no audio and silence rotate at once (`forcedRotationDuringSilenceIsImmediate`, `streaming-vad-controller-tests.swift:451`), speech that never ends forces one cut at the hard limit (`pendingRotationIsForcedAtHardLimit`, `:405`), and a stop during a pending cut clears it (`pendingRotationDoesNotSurviveRestart`, `:482`).
- [ ] CHK-023 [P1] The user-visible check after install point C is recorded in `scratch/user-check.txt`. Operator item: the running-app check stays unticked and is listed in `implementation-summary.md`
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] N/A for secrets: the controller holds audio samples in memory only
- [x] CHK-031 [P0] Chunk length stays bounded: test `pendingRotationIsForcedAtHardLimit` passes
- [x] CHK-032 [P1] N/A for auth: the phase adds no network call and no credential
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md`, `plan.md` and `tasks.md` name the same patch file: `grep -l '0011-defer-forced-chunk-rotation-to-speech-end.patch' specs/system/010-app-fork-improvements/009-chunk-rotation-word-splits/spec.md specs/system/010-app-fork-improvements/009-chunk-rotation-word-splits/plan.md specs/system/010-app-fork-improvements/009-chunk-rotation-word-splits/tasks.md | wc -l` prints 3
- [x] CHK-041 [P1] `transcriber-app/fork/README.md` lists the patch: `grep -c '0011-defer-forced-chunk-rotation-to-speech-end.patch' transcriber-app/fork/README.md` prints 1
- [x] CHK-042 [P2] `references/history-and-open-items.md` holds the dated timeline line
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes live in `specs/system/010-app-fork-improvements/009-chunk-rotation-word-splits/scratch/` only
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

**Verification Date**: 2026-12-18. CHK-023 is the one open P1 box and is an operator item.
<!-- /ANCHOR:summary -->

---
