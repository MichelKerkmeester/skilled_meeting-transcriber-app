---
title: "Tasks: Phase 6: summary-language-length-guard"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "summary language length guard tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 6: summary-language-length-guard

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

- [x] T001 Rebuild the authoring clone with every saved patch applied (`$A`). Verify: `author_clone && test "$(git -C "$A" rev-list --count HEAD)" -eq "$(( $(ls transcriber-app/fork/patches/*.patch | wc -l) + 1 ))" && echo clone-ok` prints `clone-ok`. Evidence: printed `clone-ok`.
- [x] T002 Confirm the tree equals the clone before any edit (`transcriber-app/native/TranscriberNative`). Verify: `diff -rq "$A/native/TranscriberNative/Sources" $S && diff -rq "$A/native/TranscriberNative/Tests" transcriber-app/native/TranscriberNative/Tests && echo tree-ok` prints `tree-ok` and nothing else. Evidence: printed `tree-ok`.
- [x] T003 Confirm the entry point and the backend dispatcher (`$S/TranscriberApp/MeetingSummaryClient.swift:230,305`). Verify: `grep -n 'static func summarize(\|static func summarizeOnce(' $S/TranscriberApp/MeetingSummaryClient.swift | cut -d: -f1` prints 230 and 305. Evidence: printed 230 and 305.
- [x] T004 Confirm no other caller reaches the backends (`$S`). Verify: `rg -n 'summarizeOnce\(' $S | wc -l` prints 2, the definition and the call inside `summarize`. Evidence: printed 2.
- [x] T005 Confirm the anchor lines in the config model (`$S/TranscriberApp/Models.swift:2386,2583,2865`). Verify: `grep -n 'customMeetingTemplates' $S/TranscriberApp/Models.swift | cut -d: -f1` prints 2386, 2583 and 2865. Evidence: printed 2386, 2583 and 2865.
- [x] T006 Record the baseline of the suites this phase touches (`$T`). Verify: `gate 'MeetingSummaryClientTests|AppConfigTests'` prints `Test run with 146 tests in 2 suites passed` and then `gate exit=0`. Write the count into `scratch/baseline.txt`. 146 is the count measured at this pin on 2026-12-05. Evidence: printed `Test run with 146 tests in 2 suites passed` and `gate exit=0`. `scratch/baseline.txt` holds the count.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T007 Add `meetingSummaryOutputLanguage` and `meetingSummaryMaxTranscriptCharacters` with their coding keys and tolerant decode lines beside `customMeetingTemplates` (`$S/TranscriberApp/Models.swift:2386,2583,2865`). Verify: `grep -c 'meeting_summary_output_language\|meeting_summary_max_transcript_characters' "$A/native/TranscriberNative/Sources/TranscriberApp/Models.swift"` prints 2. Evidence: printed 2. Written by vibe dispatch 1, the diff matched the brief.
- [x] T008 Add the static functions `templateSnapshot(_:outputLanguage:)` and `cappedTranscript(_:maxCharacters:)` and call both in `summarize` after the `hasNothingToSummarize` guard, as the Design Contract states (`$S/TranscriberApp/MeetingSummaryClient.swift:230-262`). Verify: `grep -c 'Write the notes in' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingSummaryClient.swift"` prints 1 and `grep -c 'func templateSnapshot\|func cappedTranscript' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingSummaryClient.swift"` prints 2. Evidence: printed 1 and 2. Written by vibe dispatch 2. The stderr line is written when the capped text differs from the original, not when it is shorter, see the implementation summary.
- [x] T009 Add the tests `defaultConfigLeavesPromptsUnchanged`, `outputLanguageAppendsOneSentence`, `outputLanguageIsTrimmedAndCutToForty`, `transcriptCapKeepsHeadAndTail`, `transcriptAtCapIsUnchanged` and `transcriptCapBelowTwoHundredIsRaised` as the Design Contract describes them (`$T/MeetingSummaryClientTests.swift`). Verify: `grep -c 'defaultConfigLeavesPromptsUnchanged\|outputLanguageAppendsOneSentence\|outputLanguageIsTrimmedAndCutToForty\|transcriptCapKeepsHeadAndTail\|transcriptAtCapIsUnchanged\|transcriptCapBelowTwoHundredIsRaised' "$A/native/TranscriberNative/Tests/TranscriberTests/MeetingSummaryClientTests.swift"` prints 6. Evidence: printed 6. Written by vibe dispatch 3. One review fix added three snapshot asserts to `outputLanguageAppendsOneSentence` (vibe dispatch 6).
- [x] T010 Add default, round trip and JSON key asserts for both keys inside the existing tests of `AppConfigTests`, beside the asserts patch 0001 added, and add no `@Test` (`$T/ModelsTests.swift:1178-1740`). Verify: `grep -c 'meetingSummaryOutputLanguage\|meeting_summary_output_language' "$A/native/TranscriberNative/Tests/TranscriberTests/ModelsTests.swift"` prints 3 or more and `grep -c '@Test' "$A/native/TranscriberNative/Tests/TranscriberTests/ModelsTests.swift"` prints the same count as `grep -c '@Test' $T/ModelsTests.swift`. Evidence: the first grep printed 5 and the `@Test` count is 248 in the clone and in the tree. Written by vibe dispatch 1.
- [x] T011 Run the phase suites against the clone until green (`$A`). Verify: `gate 'MeetingSummaryClientTests|AppConfigTests' "$A"` prints `Test run with 152 tests in 2 suites passed` and then `gate exit=0`. 152 is the baseline plus the 6 tests this phase adds. Evidence: the clone gate printed `Test run with 152 tests in 2 suites passed` and `gate exit=0`, again after the review fix. 17 scratch mutants each failed a named test except the two wiring mutants, see the implementation summary. `warn_count` printed 0 for the four changed files.
- [x] T012 Save the patch and apply it to the tree (`transcriber-app/fork/patches/0008-summary-output-language-and-length-guard.patch`). Verify: `save_patch 0008-summary-output-language-and-length-guard.patch && git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0008-summary-output-language-and-length-guard.patch && echo applied` prints `applied`. Evidence: printed `applied`. The patch is 14,123 bytes. `save_patch` wrote 13,980 bytes first and `resave_patch` wrote the final file after the review fix.
- [x] T013 Add `MeetingSummaryClientTests` to the `TEST_FILTERS` array that phase 001 introduced, one suite name per line before the closing `)` (`scripts/fork.sh`). Verify: `grep -c 'MeetingSummaryClientTests' scripts/fork.sh` prints 1 and `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing. Evidence: the grep printed 1 and `bash -n` plus `shellcheck` printed nothing, exit 0. Written by vibe dispatch 4.
- [x] T014 Add the patch row to the key files table and raise the patch count in the status example (`transcriber-app/fork/README.md:33-36,59`). Verify: `grep -c '0008-summary-output-language-and-length-guard.patch' transcriber-app/fork/README.md` prints 1. Evidence: the grep printed 1. Written by vibe dispatch 4. The README row also states both keys.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T015 Run the phase suites from the tree (`$T`). Verify: `gate 'MeetingSummaryClientTests|AppConfigTests'` prints `Test run with 152 tests in 2 suites passed` and then `gate exit=0`. Then run the suites outside the gate list that use the changed code: `gate 'ClaudeCodeSummarizerTests|CustomLLMAPIKeyCommandTests|CustomLLMHeaderPropagationTests'` prints `Test run with 41 tests in 3 suites passed` and then `gate exit=0`, the same count as at the pin. Evidence: `Test run with 152 tests in 2 suites passed` and `gate exit=0`, then `Test run with 41 tests in 3 suites passed` and `gate exit=0`.
- [x] T016 Run the whole gate list from the tree, read from `scripts/fork.sh` so a missing suite shows (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints a result line that ends in `passed` and then `gate exit=0`. The planned count is 442 tests in 18 suites. A lower count means a suite is missing from `TEST_FILTERS`. Evidence: `Test run with 456 tests in 18 suites passed` and `gate exit=0`. The plan said 442. The whole list held 356 tests in 17 suites after phase 005 and this phase adds the 94 tests of `MeetingSummaryClientTests` plus its 6 new ones, so 456 is the sum. 18 suites as planned, none missing.
- [x] T017 Build and check the staged app, which needs no quit of Skilled Transcriber (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok` and names `fork settings`. The build log is long, so never print it whole. Evidence: build exit 0 and the last line was `ok    ~/Library/Caches/transcriber-fork/stage/Skilled Transcriber.app: signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings`.
- [x] T018 Confirm the staged binary knows both keys (`$C/stage/Skilled Transcriber.app`). Verify: `grep -caF meeting_summary_output_language "$C/stage/Skilled Transcriber.app/Contents/MacOS/Transcriber"` prints 1 or more and `grep -caF meeting_summary_max_transcript_characters "$C/stage/Skilled Transcriber.app/Contents/MacOS/Transcriber"` prints 1 or more. Evidence: the first grep printed 1 and the second printed 1.
- [ ] T019 Wait for install point B, which phase 007 performs after the operator has quit Skilled Transcriber (`/Applications/Skilled Transcriber.app`). Verify: `bash scripts/fork.sh status` prints an `installed` line that holds `fork build`, and `specs/system/010-app-fork-improvements/007-auto-export-overwrite-log-rotation/scratch/install-B.txt` holds the undo line. Operator item: the install point and its git-ignored record are the operator's and the box stays unticked.
- [ ] T020 Operator step: run the user-visible check in the installed app (`/Applications/Skilled Transcriber.app`). Verify: The operator closes Skilled Transcriber, backs up `config.json`, sets `meeting_summary_output_language` to the language of choice and reopens the app. A re-summarize of one meeting returns notes in that language. With the key empty, notes come out as before. The operator reports what was seen and the session that closes the phase writes it into `scratch/user-check.txt`. Operator item: the running-app check stays unticked in `scratch/user-check.txt` and is listed in `implementation-summary.md`.
- [x] T021 Add a dated line for this patch to the timeline (`references/history-and-open-items.md`). Verify: `grep -c '0008' references/history-and-open-items.md` prints 1 or more. Evidence: the grep printed 2. One hit is an older line that holds `0008` in a backup file name, the other is the new row.
- [x] T022 Validate this folder (`specs/system/010-app-fork-improvements/006-summary-language-length-guard`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/006-summary-language-length-guard --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. The validator may print a derived metadata repair line first. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link. Evidence: after `repair-derived.cjs --folder <phase> --apply` (repaired=1 failed=0) the strict validation printed `Summary: Errors: 0  Warnings: 0` and `RESULT: PASSED`.
- [ ] T023 Operator item: the commit and push of this phase, only on the operator's go-ahead for this phase (`transcriber-app/`, `scripts/fork.sh`, `references/`). The code is in the fresh public history (parent phase map `spec.md:235`, Done 99562c2) and this lane does not push, so the box stays unticked. Report the gate and build results first and wait. After the go-ahead, stage only what this phase changed: `transcriber-app/fork/patches/0008-summary-output-language-and-length-guard.patch`, the files that patch changed under `transcriber-app/native`, `transcriber-app/fork/README.md`, `scripts/fork.sh` and `references/history-and-open-items.md`. The packet docs under `specs/personal/` are git-ignored and stay out. Stop if the staged diff holds a name, an email address or meeting content. Commit by the repository's commit rules and push. Verify: `git status --short -- transcriber-app scripts/fork.sh | wc -l` prints 0, `git log -1 --name-only --format=%s | grep -c '0008-summary-output-language-and-length-guard.patch'` prints 1 and `git status -sb | head -n 1 | grep -c ahead` prints 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`. The implementing agent stops with only the `Wait for install point`, `Operator step` and commit tasks open. The commit task closes on the operator's go-ahead for this phase, and the phase closes at its install point. Left open at recC closure on 2026-12-18: T019, T020 and T023 remain operator items and are listed in `implementation-summary.md`
- [x] No `[B]` blocked tasks remaining
- [ ] Manual verification passed. Operator item: the running-app check stays unticked in `scratch/user-check.txt`
- [x] `transcriber-app/fork/patches/0008-summary-output-language-and-length-guard.patch` exists and `git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0008-summary-output-language-and-length-guard.patch` exits 0. Historical evidence at the phase hand-back. Note: `014-fork-model-switch` retired the patch folder on purpose (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38,40`) and the feature lives at `app/fork/features.tsv:9`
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

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/006-summary-language-length-guard/spec.md` prints 6 Evidence: printed 6.
- [x] CHK-002 [P0] Approach defined: `grep -c '^## ' specs/system/010-app-fork-improvements/006-summary-language-length-guard/plan.md` prints 9 or more Evidence: printed 9.
- [x] CHK-003 [P1] Every earlier patch is saved: `ls transcriber-app/fork/patches | wc -l` prints 7 before this phase starts Evidence: printed 7 before this phase and 8 after the save.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] The package builds with no new warning in the changed files: after the first clone gate that follows the last source edit, `warn_count <File.swift>` prints at most the count of the pin for each changed source file, which is 9 for `TranscriberController.swift`, 6 for `MeetingSession.swift`, 1 for `MeetingNotificationController.swift` and 0 for every other file this packet changes Evidence: `warn_count` printed 0 for `MeetingSummaryClient.swift`, `Models.swift`, `MeetingSummaryClientTests.swift` and `ModelsTests.swift`.
- [x] CHK-011 [P0] `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing Evidence: no output, exit 0.
- [x] CHK-012 [P1] The patch applies cleanly in reverse: `git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0008-summary-output-language-and-length-guard.patch` exits 0 Evidence: exit 0.
- [x] CHK-013 [P1] No code comment names a spec path, a phase number or a requirement id: `grep -c 'REQ-\|specs/personal' transcriber-app/fork/patches/0008-summary-output-language-and-length-guard.patch` prints 0 Evidence: printed 0.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence Evidence: AC-001 to AC-007 are Met in `acceptance-criteria.md`, AC-004 follows the amended cap wording of operator approval D, 2026-12-06.
- [x] CHK-021 [P0] `gate 'MeetingSummaryClientTests'` prints a result line that ends in `passed` and then `gate exit=0` Evidence: `gate 'MeetingSummaryClientTests'` on the tree printed `Test run with 100 tests in 1 suite passed` and `gate exit=0`.
- [x] CHK-022 [P1] The edge cases of `spec.md` each have a test or a recorded manual check in `scratch/user-check.txt` Evidence: the 40 character cut, the 200 character minimum, the whitespace only value, the zero and negative cap and the at-cap boundary each have an assert in the six tests.
- [ ] CHK-023 [P1] The user-visible check after install point B is recorded in `scratch/user-check.txt`. Operator item: the running-app check stays unticked and is listed in `implementation-summary.md`
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No key value or transcript text is logged: `grep -c 'fputs' $S/TranscriberApp/MeetingSummaryClient.swift` rises by 1 and the new line prints a count only Evidence: the `fputs` count was 22 in the tree before and 23 after. The new line prints a number only.
- [x] CHK-031 [P0] The language value is trimmed and cut to 40 characters: test `outputLanguageAppendsOneSentence` covers a long value Evidence: the 40 character cut is covered by `outputLanguageIsTrimmedAndCutToForty`, which has the 60 letter case. Mutant M5 (cut at 50) failed it.
- [x] CHK-032 [P1] N/A for auth: the phase adds no network call and no credential Evidence: the phase adds no network call and no credential.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md`, `plan.md` and `tasks.md` name the same patch file: `grep -l '0008-summary-output-language-and-length-guard.patch' specs/system/010-app-fork-improvements/006-summary-language-length-guard/spec.md specs/system/010-app-fork-improvements/006-summary-language-length-guard/plan.md specs/system/010-app-fork-improvements/006-summary-language-length-guard/tasks.md | wc -l` prints 3 Evidence: printed 3.
- [x] CHK-041 [P1] `transcriber-app/fork/README.md` lists the patch: `grep -c '0008-summary-output-language-and-length-guard.patch' transcriber-app/fork/README.md` prints 1 Evidence: printed 1.
- [x] CHK-042 [P2] `references/history-and-open-items.md` holds the dated timeline line Evidence: the new row is on line 112.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes live in `specs/system/010-app-fork-improvements/006-summary-language-length-guard/scratch/` only Evidence: working notes sit in `scratch/baseline.txt` only.
- [x] CHK-051 [P1] The authoring clone and the rehearsal stay under `~/Library/Caches/transcriber-fork/`: `git status --short | grep -c author` prints 0 Evidence: printed 0.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 10 | 9/10 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-05
<!-- /ANCHOR:summary -->

---
