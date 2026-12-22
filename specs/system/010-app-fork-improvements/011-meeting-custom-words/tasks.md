---
title: "Tasks: Phase 11: meeting-custom-words"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "meeting custom words tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 11: meeting-custom-words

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
- **Line numbers were read at the pin with patches 0001 and 0002.** An earlier phase of this packet can shift them by a few lines in a file it also changes: patches 0003 and 0007 move the `TranscriberController.swift` anchors and patch 0010 moves the `MeetingSession.swift` anchor. The Setup tasks confirm each anchor by its text, so trust the text.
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
- [x] T003 Confirm that the patches of phases 002 and 009 are in the tree, because two tests read the constant of 0004 and the replacement relies on the whole words of 0011 (`$S/TranscriberCore/CustomWordMatcher.swift`, `$S/TranscriberApp/StreamingVadController.swift`). Verify: `grep -c 'thresholdRange' $S/TranscriberCore/CustomWordMatcher.swift` prints 1 or more, `grep -c 'rotationPending' $S/TranscriberApp/StreamingVadController.swift` prints 1 or more and `ls transcriber-app/fork/patches | wc -l` prints 12. When one of the three prints something else, mark the task `[B]` and stop.
- [x] T004 Confirm that dictation applies the dictionary and that both meeting functions say they skip it (`$S/TranscriberApp/TranscriptionRuntime.swift:1539,1567,1626`). Verify: `grep -c 'applyCustomWords(result, customWords: customWords)' $S/TranscriberApp/TranscriptionRuntime.swift` prints 1, `grep -c 'intentionally skip Qwen/custom-word post-processing' $S/TranscriberApp/TranscriptionRuntime.swift` prints 2 and `grep -c 'cleanMeetingTranscript(try await route(' $S/TranscriberApp/TranscriptionRuntime.swift` prints 2.
- [x] T005 Confirm the point where a live meeting's transcript is formatted after reconciliation (`$S/TranscriberApp/MeetingSession.swift:1012-1031`). Verify: `grep -c 'let protectedTranscriptInputs = reconciledTranscriptInputs' $S/TranscriberApp/MeetingSession.swift` prints 1, `grep -c 'let rawTranscript = TranscriptFormatter.merge(' $S/TranscriberApp/MeetingSession.swift` prints 1 and `grep -c 'CustomWordMatcher\|customWords' $S/TranscriberApp/MeetingSession.swift` prints 0. Write the line number of the second pattern into `scratch/baseline.txt`.
- [x] T006 Confirm the four controller anchors: the re-transcription transcript, its prompt setter, the meeting start and the live caption line (`$S/TranscriberApp/TranscriberController.swift:7149,7193,9000,9072`). Verify: `grep -c 'rawTranscript = diarization.transcript' $S/TranscriberApp/TranscriberController.swift` prints 1, `grep -c 'setNemotron35PromptId(snapshot.resolvedNemotron35Language.promptId)' $S/TranscriberApp/TranscriberController.swift` prints 1, `grep -c 'meetingHelperTrigger: .meetingStart' $S/TranscriberApp/TranscriberController.swift` prints 1 and `grep -c 'let lines = entries.map' $S/TranscriberApp/TranscriberController.swift` prints 1.
- [x] T007 Confirm the two import anchors (`$S/TranscriberApp/AudioFileImportController.swift:171,195-217`). Verify: `grep -c 'setNemotron35PromptId(config.resolvedNemotron35Language.promptId)' $S/TranscriberApp/AudioFileImportController.swift` prints 1 and `grep -c 'var diarizedTranscript = rawTranscript' $S/TranscriberApp/AudioFileImportController.swift` prints 1.
- [x] T008 Confirm that the Whisper decode call builds its options once and passes no prompt (`$S/TranscriberApp/WhisperCppBackend.swift:131`). Verify: `grep -c 'let decodeOptions = Self.makeDecodeOptions' $S/TranscriberApp/WhisperCppBackend.swift` prints 1 and `grep -c 'promptTokens' $S/TranscriberApp/WhisperCppBackend.swift` prints 0.
- [x] T009 Read the two engine facts from the package checkout that the first gate of phase 001 fetched and write both counts into `scratch/baseline.txt` (`$C/spm/test/checkouts`). Verify: `grep -c 'public var promptTokens' "$C/spm/test/checkouts/WhisperKit/Sources/WhisperKit/Core/Configurations.swift"` prints 1 and `grep -c 'public func rescore' "$C/spm/test/checkouts/FluidAudio/Sources/FluidAudio/ASR/Parakeet/SlidingWindow/CustomVocabulary/VocabularyBoostingSession.swift"` prints 1. The first is the option the Whisper hint sets. The second is the Parakeet boosting API that `decision-record.md` ADR-003 records and this patch does not call. When the first prints 0, mark the task `[B]` and stop.
- [x] T010 Check that upstream has not shipped the dictionary in meetings (`github.com/the upstream project`). Verify: `gh api repos/the upstream project/issues/414 --jq .state` prints `open`. If it prints `closed`, stop and ask whether this phase is still wanted.
- [x] T011 Record the baseline of the suites that guard the code this phase calls or changes (`$T`). Verify: `gate 'CustomWordMatcherTests|TranscriptFormatterTests|TranscriptReconcilerTests|MeetingRecordingTranscriberTests|TranscriptionRuntimeTests'` prints `Test run with 146 tests in 13 suites passed` and then `gate exit=0`. Write the count into `scratch/baseline.txt`. 146 is 26 plus 32 plus 16 plus 16 plus 56. The 26 is the 25 of the pin plus the one test phase 002 adds. The final review of 2026-12-05 confirmed all five counts against the test list of the built test bundle. A filter matches a file name as well as a suite name, so `CustomWordMatcherTests` selects the 2 suites of that file and `TranscriptionRuntimeTests` the 8 suites of that file. When the run passes with another count, write the measured count and the difference into `scratch/baseline.txt` and move the counts of T022, T027 and T028 by that difference. A run that does not pass is a `[B]`.
- [x] T012 Add the test file with the helper `HintTrace`, the suite `MeetingVocabularyTests` and the eleven tests of the Design Contract, before any source change (`$T/MeetingVocabularyTests.swift`). The file holds no comment. Test 11 is copied from the code block of the Design Contract. Verify: `grep -c '@Test' "$A/native/TranscriberNative/Tests/TranscriberTests/MeetingVocabularyTests.swift"` prints 11, `grep -c 'private actor HintTrace' "$A/native/TranscriberNative/Tests/TranscriberTests/MeetingVocabularyTests.swift"` prints 1 and `gate 'MeetingVocabularyTests' "$A"` prints an `error:` line that names `MeetingVocabulary` and then `gate exit=1`. The tests cannot compile before the change, which is the failing state.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T013 Create the file with `enum MeetingVocabulary`, the `Replacement` type and the functions `splitSpeakerPrefix`, `apply`, `applyOffMain` and `liveLine`, as the Design Contract states (`$S/TranscriberApp/MeetingVocabulary.swift`). Verify: `grep -c 'static func' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingVocabulary.swift"` prints 4, `grep -c 'CustomWordMatcher.apply' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingVocabulary.swift"` prints 1 and `grep -c 'Task.detached' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingVocabulary.swift"` prints 1.
- [x] T014 Add the two constants, the task-local `activeHintTerms` and the functions `hintTerms` and `promptTokens` to the same file, as the Design Contract states (`$S/TranscriberApp/MeetingVocabulary.swift`). Copy the two attribution comment lines of the Design Contract directly above `promptTokens`. They are the only comment in the file. Verify: `grep -c 'static func' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingVocabulary.swift"` prints 6, `grep -c '@TaskLocal static var activeHintTerms' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingVocabulary.swift"` prints 1, `grep -c '//' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingVocabulary.swift"` prints 2 and `grep -c 'MIT License, Copyright (c) 2025 pasrom' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingVocabulary.swift"` prints 1.
- [x] T015 Pass the formatted transcript of a live meeting through the replacement and write the count line, as the live meeting hook of the Design Contract states (`$S/TranscriberApp/MeetingSession.swift:1025-1031`). Verify: `grep -c 'let stitchedTranscript = TranscriptFormatter.merge(' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingSession.swift"` prints 1, `grep -c 'MeetingVocabulary.apply(to: stitchedTranscript' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingSession.swift"` prints 1 and `git -C "$A" diff --numstat -- native/TranscriberNative/Sources/TranscriberApp/MeetingSession.swift | cut -f1,2` prints `4` and `1` separated by a tab, which is four added lines and one removed.
- [x] T016 Replace after re-transcription, off the main actor, and set the hint terms beside the prompt setter there (`$S/TranscriberApp/TranscriberController.swift:7149,7193`). The replacement line uses `await` and `applyOffMain`, as the re-transcription hook of the Design Contract states. Verify: `grep -c 'rawTranscript = await MeetingVocabulary.applyOffMain(to: diarization.transcript, customWords: snapshot.customWords).text' "$A/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift"` prints 1 and `grep -c 'setMeetingVocabularyTerms(MeetingVocabulary.hintTerms(from: snapshot.customWords))' "$A/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift"` prints 1.
- [x] T017 Build the live caption line with `MeetingVocabulary.liveLine` and set the hint terms before the preload of the meeting start (`$S/TranscriberApp/TranscriberController.swift:9000,9072`). The setter line goes directly above the `try await transcriptionCoordinator.preloadRequired(` line whose arguments hold `meetingHelperTrigger: .meetingStart`. Verify: `grep -c 'MeetingVocabulary.liveLine(' "$A/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift"` prints 1, `grep -c 'setMeetingVocabularyTerms' "$A/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift"` prints 2 and `git -C "$A" diff -U0 -- native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift | grep -c 'CheckpointEntry\|appendLiveTranscriptCheckpoints\|liveMeetingPartial'` prints 0, so the stored checkpoints and the partial lines are untouched.
- [x] T018 Replace after audio import and set the hint terms beside the prompt setter there (`$S/TranscriberApp/AudioFileImportController.swift:171,215-217`). Verify: `grep -c 'MeetingVocabulary.apply(to: diarizedTranscript, customWords: config.customWords)' "$A/native/TranscriberNative/Sources/TranscriberApp/AudioFileImportController.swift"` prints 1 and `grep -c 'setMeetingVocabularyTerms' "$A/native/TranscriberNative/Sources/TranscriberApp/AudioFileImportController.swift"` prints 1.
- [x] T019 Add the hint state and its setter to the coordinator and bind the task-local around the route call of both meeting functions, as the code block of the hint binding in the Design Contract shows (`$S/TranscriberApp/TranscriptionRuntime.swift:478-483,1568,1640`). Verify: `grep -c 'func setMeetingVocabularyTerms' "$A/native/TranscriberNative/Sources/TranscriberApp/TranscriptionRuntime.swift"` prints 1, `grep -c 'activeHintTerms.withValue(meetingVocabularyTerms)' "$A/native/TranscriberNative/Sources/TranscriberApp/TranscriptionRuntime.swift"` prints 2 and `grep -c 'intentionally skip Qwen/custom-word post-processing' "$A/native/TranscriberNative/Sources/TranscriberApp/TranscriptionRuntime.swift"` prints 2.
- [x] T020 Set the prompt tokens on the Whisper decode options when a hint is bound, with the four lines of the code block in the Design Contract (`$S/TranscriberApp/WhisperCppBackend.swift:131`). Verify: `grep -c 'var decodeOptions = Self.makeDecodeOptions' "$A/native/TranscriberNative/Sources/TranscriberApp/WhisperCppBackend.swift"` prints 1, `grep -c 'MeetingVocabulary.promptTokens' "$A/native/TranscriberNative/Sources/TranscriberApp/WhisperCppBackend.swift"` prints 1 and `grep -rlF 'MeetingVocabulary.activeHintTerms' "$A/native/TranscriberNative/Sources" | wc -l` prints 1, so the Whisper backend is the only reader of the hint.
- [x] T021 Run the new suite against the clone until green (`$A`). Verify: `gate 'MeetingVocabularyTests' "$A"` prints `Test run with 11 tests in 1 suite passed` and then `gate exit=0`. These are the eleven tests that could not compile in T012.
- [x] T022 Run the guard suites against the clone, to show that the matcher, the formatter, the stitching and the coordinator behave as before (`$A`). Verify: `gate 'CustomWordMatcherTests|TranscriptFormatterTests|TranscriptReconcilerTests|MeetingRecordingTranscriberTests|TranscriptionRuntimeTests' "$A"` prints `Test run with 146 tests in 13 suites passed` and then `gate exit=0`, the same count as the baseline of T011.
- [x] T023 Save the patch and apply it to the tree (`transcriber-app/fork/patches/0013-meeting-custom-words.patch`). Verify: `save_patch 0013-meeting-custom-words.patch && git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0013-meeting-custom-words.patch && echo applied` prints `applied`.
- [x] T024 Add `MeetingVocabularyTests`, `TranscriptReconcilerTests` and `MeetingRecordingTranscriberTests` to the `TEST_FILTERS` array that phase 001 introduced, one suite name per line before the closing `)` (`scripts/fork.sh`). Verify: `grep -c 'MeetingVocabularyTests' scripts/fork.sh` prints 1 and `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing.
- [x] T025 Add the patch row to the key files table and raise the patch count in the status example (`transcriber-app/fork/README.md:33-36,59`). The row says what the patch does in one sentence each for the saved transcript, the live captions and the Whisper prompt, that Parakeet boosting is not built and that the prompt budget follows `WhisperVocabularyPrompt.swift` of Meeting Transcriber, `github.com/pasrom/meeting-transcriber`, under its MIT licence. The row carries the licence's copyright line word for word: `Copyright (c) 2025 pasrom`. Verify: `grep -c '0013-meeting-custom-words.patch' transcriber-app/fork/README.md` prints 1, `grep '0013-meeting-custom-words.patch' transcriber-app/fork/README.md | grep -c 'MIT'` prints 1 and `grep '0013-meeting-custom-words.patch' transcriber-app/fork/README.md | grep -c 'Copyright (c) 2025 pasrom'` prints 1.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T026 Confirm that the saved patch touches the seven planned files and no other (`transcriber-app/fork/patches/0013-meeting-custom-words.patch`). Verify: `grep -c '^diff --git' transcriber-app/fork/patches/0013-meeting-custom-words.patch` prints 7 and `grep '^diff --git' transcriber-app/fork/patches/0013-meeting-custom-words.patch | grep -c 'CustomWordMatcher\|TranscriptReconciler\|TranscriptFormatter\|MeetingRecordingTranscriber\|FluidAudioBackend'` prints 0.
- [x] T027 Run the phase suites from the tree (`$T`). Verify: `gate 'MeetingVocabularyTests|TranscriptReconcilerTests|MeetingRecordingTranscriberTests'` prints `Test run with 43 tests in 3 suites passed` and then `gate exit=0`. Then run the suite outside the gate list that uses the changed coordinator: `gate 'TranscriptionRuntimeTests'` prints `Test run with 56 tests in 8 suites passed` and then `gate exit=0`.
- [x] T028 Run the whole gate list from the tree, read from `scripts/fork.sh` so a missing suite shows (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints a result line that ends in `passed` and then `gate exit=0`. The planned count is 633 tests in 28 suites, which is the 590 tests in 25 suites of phase 010 plus the 43 tests in 3 suites of this phase. A lower count means a suite is missing from `TEST_FILTERS`.
- [x] T029 Build and check the staged app, which needs no quit of Skilled Transcriber (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok` and names `fork settings`. The build log is long, so never print it whole.
- [ ] T030 Operator step: install at install point D (`/Applications/Skilled Transcriber.app`). The operator quits Skilled Transcriber and runs `bash scripts/fork.sh install`. No agent runs it. Verify: the command prints `Installed. Backups:` and a `To undo:` line. The operator hands over the undo line and the session that closes the phase writes it into `scratch/install-D.txt`.
- [ ] T031 Operator step: run the user-visible check in the installed app (`/Applications/Skilled Transcriber.app`). Verify: Add or pick a dictionary entry for a name that meetings get wrong. Record a short meeting and say the name a few times. The live transcript shows the corrected spelling in its committed lines. The saved transcript shows it too, with every timestamp and speaker label intact. Re-transcribe the meeting: the spelling stays corrected. The operator reports what was seen and quotes no meeting content. The session that closes the phase writes it into `scratch/user-check.txt`.
- [x] T032 Add a dated line for this patch to the timeline (`references/history-and-open-items.md`). Verify: `grep -c '0013' references/history-and-open-items.md` prints 1 or more.
- [x] T033 Validate this folder (`specs/system/010-app-fork-improvements/011-meeting-custom-words`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/011-meeting-custom-words --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. The validator may print a derived metadata repair line first. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link.
- [ ] T034 Commit and push this phase, only on the operator's go-ahead for this phase (`transcriber-app/`, `scripts/fork.sh`, `references/`). Report the gate and build results first and wait. After the go-ahead, stage only what this phase changed: `transcriber-app/fork/patches/0013-meeting-custom-words.patch`, the files that patch changed under `transcriber-app/native`, `transcriber-app/fork/README.md`, `scripts/fork.sh` and `references/history-and-open-items.md`. The packet docs under `specs/personal/` are git-ignored and stay out. Stop if the staged diff holds a name, an email address or meeting content. Commit by the repository's commit rules and push. Verify: `git status --short -- transcriber-app scripts/fork.sh | wc -l` prints 0, `git log -1 --name-only --format=%s | grep -c '0013-meeting-custom-words.patch'` prints 1 and `git status -sb | head -n 1 | grep -c ahead` prints 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

Every task above is `[x]` or parked with `Deferred to the operator`, and every row of `acceptance-criteria.md` is `Met`. Closed in the fixA lane on 2026-12-18. T030 (install point D), T031 and CHK-023 (the user-visible check in the running app) and T034 (the commit and push go-ahead) are deferred to the operator and stay unticked. The patch-existence check this section used to list is superseded: 014-fork-model-switch deleted the patch folder on purpose and made the tree the source (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38-40`, `app/fork/README.md:18-20`). The manual verification in the running app remains the operator's
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Acceptance criteria**: See `acceptance-criteria.md`
- **Decisions**: See `decision-record.md`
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

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/011-meeting-custom-words/spec.md` prints 9
- [x] CHK-002 [P0] Approach defined: `grep -c '^## ' specs/system/010-app-fork-improvements/011-meeting-custom-words/plan.md` prints 9 or more
- [x] CHK-003 [P1] Every earlier patch is saved: `ls transcriber-app/fork/patches | wc -l` prints 12 before this phase starts
- [x] CHK-004 [P1] The patches of phases 002 and 009 are in the tree: T003 printed its three expected values
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] The package builds with no new warning in the changed files: after the first clone gate that follows the last source edit, `warn_count <File.swift>` prints at most the count of the pin for each changed source file, which is 9 for `TranscriberController.swift`, 6 for `MeetingSession.swift`, 1 for `MeetingNotificationController.swift` and 0 for every other file this packet changes
- [x] CHK-011 [P0] `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing
- [x] CHK-012 [P1] The patch applies cleanly in reverse: `git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0013-meeting-custom-words.patch` exits 0
- [x] CHK-013 [P1] No code comment names a spec path, a phase number or a requirement id: `grep -c 'REQ-\|specs/personal\|ADR-' transcriber-app/fork/patches/0013-meeting-custom-words.patch` prints 0
- [x] CHK-014 [P1] No line of Biscotti is in the patch and the ported budget carries its attribution in the source and in the README: `grep -ci 'biscotti' transcriber-app/fork/patches/0013-meeting-custom-words.patch` prints 0, `grep -c '^+.*MIT License, Copyright (c) 2025 pasrom' transcriber-app/fork/patches/0013-meeting-custom-words.patch` prints 1 and `grep '0013-meeting-custom-words.patch' transcriber-app/fork/README.md | grep -c 'Copyright (c) 2025 pasrom'` prints 1
- [x] CHK-015 [P1] The patch adds no comment besides the two attribution lines: `grep -c '^+.*//' transcriber-app/fork/patches/0013-meeting-custom-words.patch` prints 2
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence
- [x] CHK-021 [P0] `gate 'MeetingVocabularyTests|TranscriptReconcilerTests|MeetingRecordingTranscriberTests'` prints a result line that names 43 tests and ends in `passed`, and then `gate exit=0`
- [x] CHK-022 [P1] The edge cases of `spec.md` each have a test or a recorded manual check in `scratch/user-check.txt`
- [ ] CHK-023 [P1] The user-visible check after install point D is recorded in `scratch/user-check.txt`
- [x] CHK-024 [P1] The tests failed before the change: T012 printed a compile error that names `MeetingVocabulary` and `gate exit=1`
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No transcript text reaches a log: `grep -c '^+.*fputs' transcriber-app/fork/patches/0013-meeting-custom-words.patch` prints 1 and that added line holds `changedLineCount` and no other interpolation
- [x] CHK-031 [P0] The stored checkpoints keep the engine's text: the T017 check printed 0
- [x] CHK-032 [P1] N/A for auth: the phase adds no network call, no model download and no credential. `grep -c 'downloadAndLoad\|VocabularyBoostingSession' transcriber-app/fork/patches/0013-meeting-custom-words.patch` prints 0
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md`, `plan.md` and `tasks.md` name the same patch file: `grep -l '0013-meeting-custom-words.patch' specs/system/010-app-fork-improvements/011-meeting-custom-words/spec.md specs/system/010-app-fork-improvements/011-meeting-custom-words/plan.md specs/system/010-app-fork-improvements/011-meeting-custom-words/tasks.md | wc -l` prints 3
- [x] CHK-041 [P1] `transcriber-app/fork/README.md` lists the patch: `grep -c '0013-meeting-custom-words.patch' transcriber-app/fork/README.md` prints 1
- [x] CHK-042 [P2] `references/history-and-open-items.md` holds the dated timeline line
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes live in `specs/system/010-app-fork-improvements/011-meeting-custom-words/scratch/` only
- [x] CHK-051 [P1] The authoring clone and the rehearsal stay under `~/Library/Caches/transcriber-fork/`: `git status --short | grep -c author` prints 0
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 14 | 13/14 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-18. Open: CHK-023 (P1, the user-visible check after install point D) is the operator's. CHK-022 holds with the fixA fix of 2026-12-18: a replacement with an inner line break no longer adds a line, proven by `replacementWithInnerLineBreakKeepsTheLineCount` and the corpus row `line-break-inside-replacement`
<!-- /ANCHOR:summary -->

---
