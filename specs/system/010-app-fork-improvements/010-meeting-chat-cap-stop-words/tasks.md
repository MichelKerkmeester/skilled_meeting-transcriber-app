---
title: "Tasks: Phase 10: meeting-chat-cap-stop-words"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "meeting chat cap stop words tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 10: meeting-chat-cap-stop-words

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

**Decision of 2026-12-05, gate cleared.** The operator keeps the stop words, because chat questions are asked in other languages, Dutch among them, and drops the excerpt cap half. The review's finding on English tokens is fixed in the Design Contract: English adds no list, and a test compares the tokens of 12 English questions with a copy of today's expression. No task of this phase waits for an answer.

- [x] T001 Rebuild the authoring clone with every saved patch applied (`$A`). Verify: `author_clone && test "$(git -C "$A" rev-list --count HEAD)" -eq "$(( $(ls muesli-app/fork/patches/*.patch | wc -l) + 1 ))" && echo clone-ok` prints `clone-ok`.
- [x] T002 Confirm the tree equals the clone before any edit (`muesli-app/native/MuesliNative`). Verify: `diff -rq "$A/native/MuesliNative/Sources" $S && diff -rq "$A/native/MuesliNative/Tests" muesli-app/native/MuesliNative/Tests && echo tree-ok` prints `tree-ok` and nothing else.
- [x] T003 Confirm the literal stop-word set and the limit (`$S/MuesliCore/MeetingChatRetrieval.swift:32,81`). Verify: `grep -n '12_000' $S/MuesliCore/MeetingChatRetrieval.swift | cut -d: -f1` prints 81 and `grep -c 'let stopWords: Set<String>' $S/MuesliCore/MeetingChatRetrieval.swift` prints 1.
- [x] T004 Confirm the coverage expression, which this phase must leave alone (`$S/MuesliCore/MeetingChatRetrieval.swift:93`). Verify: `grep -n 'isPartialRecap: (broadRecap || supplyingContext)' $S/MuesliCore/MeetingChatRetrieval.swift | cut -d: -f1` prints 93.
- [x] T005 Save the token expression that the English test copies as its reference (`$S/MuesliCore/MeetingChatRetrieval.swift:32-34`). Verify: `sed -n 32,34p $S/MuesliCore/MeetingChatRetrieval.swift > specs/system/010-app-fork-improvements/010-meeting-chat-cap-stop-words/scratch/baseline-tokens.txt && grep -c 'let stopWords: Set<String>' specs/system/010-app-fork-improvements/010-meeting-chat-cap-stop-words/scratch/baseline-tokens.txt` prints 1.
- [x] T006 Record the baseline of the suites this phase touches (`$T`). Verify: `gate 'MeetingChatRetrievalTests|MeetingChatContextBudgetTests|InsightsTests'` prints `Test run with 81 tests in 3 suites passed` and then `gate exit=0`. Write the count into `scratch/baseline.txt`. 81 is the count measured at this pin on 2026-12-05.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T007 Add a Dutch list to the stop-word table under `.dutch` (`$S/MuesliCore/InsightsWordAnalyzer.swift:5-13`). Verify: `grep -c '\.dutch' "$A/native/MuesliNative/Sources/MuesliCore/InsightsWordAnalyzer.swift"` prints 1.
- [x] T008 Replace the literal set with the static functions `questionStopWords(languageCode:)` and `questionTokens(question:priorQuestions:)` of the Design Contract. The literal set moves into `questionStopWords` unchanged, an English question gets no further list and both functions sit directly above `retrieve` (`$S/MuesliCore/MeetingChatRetrieval.swift:32-34`). Verify: `grep -c 'queryStopWords' "$A/native/MuesliNative/Sources/MuesliCore/MeetingChatRetrieval.swift"` prints 1 or more and `grep -c 'func questionStopWords\|func questionTokens' "$A/native/MuesliNative/Sources/MuesliCore/MeetingChatRetrieval.swift"` prints 2.
- [x] T009 Confirm that the cap half is not built: the selection loop, the coverage flag and the limit have no change in the clone (`$S/MuesliCore/MeetingChatRetrieval.swift:78-93`). Verify: `git -C "$A" diff HEAD -- native/MuesliNative/Sources/MuesliCore/MeetingChatRetrieval.swift | grep -c 'isPartialRecap\|12_000'` prints 0.
- [x] T010 Add the tests `englishQuestionTokensAreUnchanged`, `questionStopWordsFollowDetectedLanguage` and `dutchQuestionStopWordsAreRemoved` as the Design Contract describes them. The first one copies its reference expression from `scratch/baseline-tokens.txt` (`$T/MeetingChatRetrievalTests.swift`). Verify: `grep -c 'englishQuestionTokensAreUnchanged\|questionStopWordsFollowDetectedLanguage\|dutchQuestionStopWordsAreRemoved' "$A/native/MuesliNative/Tests/MuesliTests/MeetingChatRetrievalTests.swift"` prints 3.
- [x] T011 Add the test `dutchFunctionWordsAreLeftOutOfFrequencies` (`$T/InsightsTests.swift`). Verify: `grep -c 'dutchFunctionWordsAreLeftOutOfFrequencies' "$A/native/MuesliNative/Tests/MuesliTests/InsightsTests.swift"` prints 1.
- [x] T012 Run the phase suites against the clone until green (`$A`). Verify: `gate 'MeetingChatRetrievalTests|MeetingChatContextBudgetTests|InsightsTests' "$A"` prints `Test run with 85 tests in 3 suites passed` and then `gate exit=0`. 85 is the baseline plus the 4 tests this phase adds.
- [x] T013 Save the patch and apply it to the tree (`muesli-app/fork/patches/0012-meeting-chat-excerpt-cap-and-stop-words.patch`). Verify: `save_patch 0012-meeting-chat-excerpt-cap-and-stop-words.patch && git apply --directory=muesli-app --reverse --check muesli-app/fork/patches/0012-meeting-chat-excerpt-cap-and-stop-words.patch && echo applied` prints `applied`.
- [x] T014 Add `MeetingChatRetrievalTests`, `MeetingChatContextBudgetTests` and `InsightsTests` to the `TEST_FILTERS` array that phase 001 introduced, one suite name per line before the closing `)` (`scripts/fork.sh`). Verify: `grep -c 'MeetingChatRetrievalTests' scripts/fork.sh` prints 1 and `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing.
- [x] T015 Add the patch row to the key files table and raise the patch count in the status example (`muesli-app/fork/README.md:33-36,59`). Verify: `grep -c '0012-meeting-chat-excerpt-cap-and-stop-words.patch' muesli-app/fork/README.md` prints 1.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T016 Run the phase suites from the tree (`$T`). Verify: `gate 'MeetingChatRetrievalTests|MeetingChatContextBudgetTests|InsightsTests'` prints `Test run with 85 tests in 3 suites passed` and then `gate exit=0`. Then run the suites outside the gate list that use the changed code: `gate 'MeetingChatClientTests|MeetingChatReviewTests'` prints `Test run with 75 tests in 2 suites passed` and then `gate exit=0`, the same count as at the pin.
- [x] T017 Run the whole gate list from the tree, read from `scripts/fork.sh` so a missing suite shows (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints a result line that ends in `passed` and then `gate exit=0`. The planned count is 590 tests in 25 suites. A lower count means a suite is missing from `TEST_FILTERS`.
- [x] T018 Build and check the staged app, which needs no quit of Muesli (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok` and names `fork settings`. The build log is long, so never print it whole.
- [ ] T019 Operator step: install at install point C (`/Applications/Muesli.app`). The operator quits Muesli and runs `bash scripts/fork.sh install`. No agent runs it. Verify: the command prints `Installed. Backups:` and a `To undo:` line. The operator hands over the undo line and the session that closes the phase writes it into `scratch/install-C.txt`.
- [ ] T020 Operator step: run the user-visible check in the installed app (`/Applications/Muesli.app`). Verify: Ask meeting chat a question in Dutch, full of common function words: the answer cites the right meeting. Ask a question of the same kind in English: the answer is as good as before the install. The operator reports what was seen and the session that closes the phase writes it into `scratch/user-check.txt`.
- [x] T021 Add a dated line for this patch to the timeline (`references/history-and-open-items.md`). Verify: `grep -c '0012' references/history-and-open-items.md` prints 1 or more.
- [x] T022 Validate this folder (`specs/system/010-app-fork-improvements/010-meeting-chat-cap-stop-words`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/010-meeting-chat-cap-stop-words --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. The validator may print a derived metadata repair line first. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link.
- [ ] T023 Commit and push this phase, only on the operator's go-ahead for this phase (`muesli-app/`, `scripts/fork.sh`, `references/`). Report the gate and build results first and wait. After the go-ahead, stage only what this phase changed: `muesli-app/fork/patches/0012-meeting-chat-excerpt-cap-and-stop-words.patch`, the files that patch changed under `muesli-app/native`, `muesli-app/fork/README.md`, `scripts/fork.sh` and `references/history-and-open-items.md`. The packet docs under `specs/personal/` are git-ignored and stay out. Stop if the staged diff holds a name, an email address or meeting content. Commit by the repository's commit rules and push. Verify: `git status --short -- muesli-app scripts/fork.sh | wc -l` prints 0, `git log -1 --name-only --format=%s | grep -c '0012-meeting-chat-excerpt-cap-and-stop-words.patch'` prints 1 and `git status -sb | head -n 1 | grep -c ahead` prints 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`. The implementing agent stops with only the `Wait for install point`, `Operator step` and commit tasks open. The commit task closes on the operator's go-ahead for this phase, and the phase closes at its install point
- [ ] No `[B]` blocked tasks remaining
- [ ] Manual verification passed
- [ ] `muesli-app/fork/patches/0012-meeting-chat-excerpt-cap-and-stop-words.patch` exists and `git apply --directory=muesli-app --reverse --check muesli-app/fork/patches/0012-meeting-chat-excerpt-cap-and-stop-words.patch` exits 0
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

- [ ] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/010-meeting-chat-cap-stop-words/spec.md` prints 7
- [ ] CHK-002 [P0] Approach defined: `grep -c '^## ' specs/system/010-app-fork-improvements/010-meeting-chat-cap-stop-words/plan.md` prints 9 or more
- [ ] CHK-003 [P1] Every earlier patch is saved: `ls muesli-app/fork/patches | wc -l` prints 11 before this phase starts
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-010 [P0] The package builds with no new warning in the changed files: after the first clone gate that follows the last source edit, `warn_count <File.swift>` prints at most the count of the pin for each changed source file, which is 9 for `MuesliController.swift`, 6 for `MeetingSession.swift`, 1 for `MeetingNotificationController.swift` and 0 for every other file this packet changes
- [ ] CHK-011 [P0] `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing
- [ ] CHK-012 [P1] The patch applies cleanly in reverse: `git apply --directory=muesli-app --reverse --check muesli-app/fork/patches/0012-meeting-chat-excerpt-cap-and-stop-words.patch` exits 0
- [ ] CHK-013 [P1] No code comment names a spec path, a phase number or a requirement id: `grep -c 'REQ-\|specs/personal' muesli-app/fork/patches/0012-meeting-chat-excerpt-cap-and-stop-words.patch` prints 0
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence
- [ ] CHK-021 [P0] `gate 'MeetingChatRetrievalTests|MeetingChatContextBudgetTests|InsightsTests'` prints a result line that ends in `passed` and then `gate exit=0`
- [ ] CHK-022 [P1] The edge cases of `spec.md` each have a test or a recorded manual check in `scratch/user-check.txt`
- [ ] CHK-023 [P1] The user-visible check after install point C is recorded in `scratch/user-check.txt`
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-030 [P0] No question text is logged: `grep -c 'fputs\|logger' $S/MuesliCore/MeetingChatRetrieval.swift` is unchanged against the baseline
- [ ] CHK-031 [P0] Tokens still reach FTS quoted: line 44 keeps `tokens.map { "\"\($0)\"" }`
- [ ] CHK-032 [P1] N/A for auth: the phase adds no network call and no credential
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-040 [P1] `spec.md`, `plan.md` and `tasks.md` name the same patch file: `grep -l '0012-meeting-chat-excerpt-cap-and-stop-words.patch' specs/system/010-app-fork-improvements/010-meeting-chat-cap-stop-words/spec.md specs/system/010-app-fork-improvements/010-meeting-chat-cap-stop-words/plan.md specs/system/010-app-fork-improvements/010-meeting-chat-cap-stop-words/tasks.md | wc -l` prints 3
- [ ] CHK-041 [P1] `muesli-app/fork/README.md` lists the patch: `grep -c '0012-meeting-chat-excerpt-cap-and-stop-words.patch' muesli-app/fork/README.md` prints 1
- [ ] CHK-042 [P2] `references/history-and-open-items.md` holds the dated timeline line
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-050 [P1] Working notes live in `specs/system/010-app-fork-improvements/010-meeting-chat-cap-stop-words/scratch/` only
- [ ] CHK-051 [P1] The authoring clone and the rehearsal stay under `~/Library/Caches/muesli-fork/`: `git status --short | grep -c author` prints 0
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
