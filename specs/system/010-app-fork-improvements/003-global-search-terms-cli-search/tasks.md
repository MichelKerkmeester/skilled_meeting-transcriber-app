---
title: "Tasks: Phase 3: global-search-terms-cli-search"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "global search terms cli search tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 3: global-search-terms-cli-search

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
- [x] T003 Confirm both literal phrase binds (`$S/TranscriberCore/GlobalSearchIndex.swift:226,285`). Verify: `grep -c 'replacingOccurrences(of: "\\"", with: "\\"\\"")' $S/TranscriberCore/GlobalSearchIndex.swift` prints 2. Line 226 belongs to `historyIDs` and stays as it is. Line 285 belongs to `searchSnapshot` and is the one this phase changes.
- [x] T004 Confirm the read-write open and all three schema installs (`$S/TranscriberCore/GlobalSearchIndex.swift:47,52,215,260`). Verify: `grep -n 'SQLITE_OPEN_READWRITE' $S/TranscriberCore/GlobalSearchIndex.swift | cut -d: -f1` prints 47 and `grep -c 'try installAvailableSources()' $S/TranscriberCore/GlobalSearchIndex.swift` prints 3.
- [x] T005 Confirm the meetings subcommand list (`$S/TranscriberCLI/TranscriberCLI.swift:463`). Verify: `grep -c 'subcommands: \[MeetingsListCommand.self, MeetingsGetCommand.self, MeetingsUpdateNotesCommand.self\]' $S/TranscriberCLI/TranscriberCLI.swift` prints 1.
- [x] T006 Rerun the folder query plan on an in-memory schema (`$S/TranscriberCore/DictationStore.swift:414-417`). Verify: the third command of `spec.md` Measured Behavior prints a line that holds `USING INDEX idx_meetings_folder_chronological`.
- [x] T007 Record the baseline of the suites this phase touches (`$T`). Verify: `gate 'GlobalSearchTests|GlobalSearchWorkerTests|TranscriberCLITests'` prints `Test run with 81 tests in 3 suites passed` and then `gate exit=0`. Write the count into `scratch/baseline.txt`. 81 is the count measured at this pin on 2026-12-05.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T008 Add `package static func searchTerms(for query: String) -> [String]` and `package static func matchExpression(for query: String) -> String` as the Design Contract states, and use `matchExpression` at the `searchSnapshot` bind only. Leave the `historyIDs` bind at line 226 untouched (`$S/TranscriberCore/GlobalSearchIndex.swift:285`). Verify: `grep -c 'matchExpression' "$A/native/TranscriberNative/Sources/TranscriberCore/GlobalSearchIndex.swift"` prints 2 or more and `grep -c 'bind("\\"" + phrase' "$A/native/TranscriberNative/Sources/TranscriberCore/GlobalSearchIndex.swift"` prints 1.
- [x] T009 Add a `readOnly: Bool = false` initializer argument that opens with `SQLITE_OPEN_READONLY` and keeps the flag, and skip `installAvailableSources()` at all three call sites when the flag is set. Add no argument to `search` (`$S/TranscriberCore/GlobalSearchIndex.swift:46-53,215,260`). Verify: `grep -c 'SQLITE_OPEN_READONLY' "$A/native/TranscriberNative/Sources/TranscriberCore/GlobalSearchIndex.swift"` prints 1 and `grep -c 'readOnly' "$A/native/TranscriberNative/Sources/TranscriberCore/GlobalSearchIndex.swift"` prints 5 or more.
- [x] T010 Rank the title tier by all terms of `GlobalSearchIndex.searchTerms(for:)`. Leave the service initializer, the index creation at line 74 and `excerpt` at lines 120 to 125 untouched (`$S/TranscriberCore/GlobalSearchService.swift:112-117`). Verify: `grep -c 'searchTerms' "$A/native/TranscriberNative/Sources/TranscriberCore/GlobalSearchService.swift"` prints 1 or more and `gate 'GlobalSearchTests' "$A"` prints a result line that ends in `passed` and then `gate exit=0`.
- [x] T011 Add `MeetingSearchRow` and `MeetingsSearchCommand` with `--limit`, `--from` and `--until` and the static function `rows` after the closing brace of `MeetingsGetCommand` at line 502, register the command in the subcommand list at line 463 and add its `specPayload` row after the `meetings get` row at line 412, all as the Design Contract states (`$S/TranscriberCLI/TranscriberCLI.swift:412,463,502`). Verify: `grep -c 'MeetingsSearchCommand' "$A/native/TranscriberNative/Sources/TranscriberCLI/TranscriberCLI.swift"` prints 2 or more and `grep -c 'withMigration' "$A/native/TranscriberNative/Sources/TranscriberCLI/TranscriberCLI.swift"` prints the same count as `grep -c 'withMigration' $S/TranscriberCLI/TranscriberCLI.swift`.
- [x] T012 Add the tests `multiWordQueryMatchesNonAdjacentTerms`, `quotedQueryKeepsPhraseMatch`, `operatorCharactersAreEscaped`, `titleTierUsesAllTerms` and `historyIDsKeepLiteralPhrase` as the Design Contract describes them (`$T/GlobalSearchTests.swift`). Verify: `grep -c 'multiWordQueryMatchesNonAdjacentTerms\|quotedQueryKeepsPhraseMatch\|operatorCharactersAreEscaped\|titleTierUsesAllTerms\|historyIDsKeepLiteralPhrase' "$A/native/TranscriberNative/Tests/TranscriberTests/GlobalSearchTests.swift"` prints 5.
- [x] T013 Add the tests `meetingsSearchReturnsBoundedRows`, `meetingsSearchLeavesDatabaseUntouched`, `meetingsSearchWithoutIndexReportsFix` and `specListsMeetingsSearch` as the Design Contract describes them. Each test passes its own temp `CLIContext` and never the default one (`$T/TranscriberCLITests.swift`). Verify: `grep -c 'meetingsSearch\|specListsMeetingsSearch' "$A/native/TranscriberNative/Tests/TranscriberTests/TranscriberCLITests.swift"` prints 4 or more.
- [x] T014 Create the query plan guard with the test `folderListUsesChronologicalIndex`, on a schema the real migration creates in a temp folder (`$T/ForkQueryPlanTests.swift`). Verify: `gate 'ForkQueryPlanTests' "$A"` prints `Test run with 1 test in 1 suite passed` and then `gate exit=0`.
- [x] T015 Document `meetings search` with its options, its read-only behavior and the missing-index error (`references/cli-capabilities.md`). Verify: `grep -c 'meetings search' references/cli-capabilities.md` prints 1 or more.
- [x] T016 Run the phase suites against the clone until green (`$A`). Verify: `gate 'GlobalSearchTests|GlobalSearchWorkerTests|TranscriberCLITests|ForkQueryPlanTests' "$A"` prints `Test run with 93 tests in 4 suites passed` and then `gate exit=0`. 93 is the baseline plus the 12 tests this phase adds.
- [x] T017 Save the patch and apply it to the tree (`transcriber-app/fork/patches/0005-global-search-terms-and-cli-search.patch`). Verify: `save_patch 0005-global-search-terms-and-cli-search.patch && git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0005-global-search-terms-and-cli-search.patch && echo applied` prints `applied`.
- [x] T018 Add `GlobalSearchTests`, `GlobalSearchWorkerTests`, `TranscriberCLITests` and `ForkQueryPlanTests` to the `TEST_FILTERS` array that phase 001 introduced, one suite name per line before the closing `)` (`scripts/fork.sh`). Verify: `grep -c 'GlobalSearchTests' scripts/fork.sh` prints 1 and `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing.
- [x] T019 Add the patch row to the key files table and raise the patch count in the status example (`transcriber-app/fork/README.md:33-36,59`). Verify: `grep -c '0005-global-search-terms-and-cli-search.patch' transcriber-app/fork/README.md` prints 1.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T020 Run the phase suites from the tree (`$T`). Verify: `gate 'GlobalSearchTests|GlobalSearchWorkerTests|TranscriberCLITests|ForkQueryPlanTests'` prints `Test run with 93 tests in 4 suites passed` and then `gate exit=0`. Then run the suites outside the gate list that use the changed code: `gate 'FeedbackCaptureStoreTests|MeetingParticipantStoreTests|MeetingChatClientTests|MeetingChatReviewTests'` prints `Test run with 131 tests in 4 suites passed` and then `gate exit=0`, the same count as at the pin.
- [x] T021 Run the whole gate list from the tree, read from `scripts/fork.sh` so a missing suite shows (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints a result line that ends in `passed` and then `gate exit=0`. The planned count is 198 tests in 11 suites and the measured count is 202, because the earlier six suites hold 109 tests and this phase adds 93. A lower count means a suite is missing from `TEST_FILTERS`.
- [x] T022 Build and check the staged app, which needs no quit of Skilled Transcriber (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok` and names `fork settings`. The build log is long, so never print it whole.
- [x] T023 Confirm the staged CLI knows the command (`$C/stage/Skilled Transcriber.app`). Verify: `grep -rlaF 'meetings search' "$C/stage/Skilled Transcriber.app/Contents" | wc -l` prints 1 or more.
- [ ] T024 Wait for install point B, which phase 007 performs after the operator has quit Skilled Transcriber (`/Applications/Skilled Transcriber.app`). Verify: `bash scripts/fork.sh status` prints an `installed` line that holds `fork build`, and `specs/system/010-app-fork-improvements/007-auto-export-overwrite-log-rotation/scratch/install-B.txt` holds the undo line.
- [ ] T025 Operator step: run the user-visible check in the installed app (`/Applications/Skilled Transcriber.app`). Verify: In the app's global search, the operator types two words that occur apart in one meeting: the meeting is listed. The operator runs `transcriber-cli meetings search "<two words>" --limit 3` in a terminal and gets `ok` true with that meeting. No agent runs the CLI against the real library. The operator reports what was seen and the session that closes the phase writes it into `scratch/user-check.txt`.
- [x] T026 Add a dated line for this patch to the timeline (`references/history-and-open-items.md`). Verify: `grep -c '0005' references/history-and-open-items.md` prints 1 or more.
- [x] T027 Validate this folder (`specs/system/010-app-fork-improvements/003-global-search-terms-cli-search`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/003-global-search-terms-cli-search --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. The validator may print a derived metadata repair line first. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link.
- [ ] T028 Commit and push this phase, only on the operator's go-ahead for this phase (`transcriber-app/`, `scripts/fork.sh`, `references/`). Report the gate and build results first and wait. After the go-ahead, stage only what this phase changed: `transcriber-app/fork/patches/0005-global-search-terms-and-cli-search.patch`, the files that patch changed under `transcriber-app/native`, `transcriber-app/fork/README.md`, `scripts/fork.sh`, `references/history-and-open-items.md` and `references/cli-capabilities.md`. The packet docs under `specs/personal/` are git-ignored and stay out. Stop if the staged diff holds a name, an email address or meeting content. Commit by the repository's commit rules and push. Verify: `git status --short -- transcriber-app scripts/fork.sh | wc -l` prints 0, `git log -1 --name-only --format=%s | grep -c '0005-global-search-terms-and-cli-search.patch'` prints 1 and `git status -sb | head -n 1 | grep -c ahead` prints 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

Every task above is `[x]` or parked with `Deferred to the operator`, and every row of `acceptance-criteria.md` is `Met`. Closed in the fixA lane on 2026-12-18. T024 (install point B), T025 and CHK-023 (the user-visible check in the running app) and T028 (the commit and push go-ahead) are deferred to the operator and stay unticked. The patch-existence check this section used to list is superseded: 014-fork-model-switch deleted the patch folder on purpose and made the tree the source (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38-40`, `app/fork/README.md:18-20`). The manual verification in the running app remains the operator's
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

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/003-global-search-terms-cli-search/spec.md` prints 8
- [x] CHK-002 [P0] Approach defined: `grep -c '^## ' specs/system/010-app-fork-improvements/003-global-search-terms-cli-search/plan.md` prints 9 or more
- [x] CHK-003 [P1] Every earlier patch is saved: `ls transcriber-app/fork/patches | wc -l` prints 4 before this phase starts
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] The package builds with no new warning in the changed files: after the first clone gate that follows the last source edit, `warn_count <File.swift>` prints at most the count of the pin for each changed source file, which is 9 for `TranscriberController.swift`, 6 for `MeetingSession.swift`, 1 for `MeetingNotificationController.swift` and 0 for every other file this packet changes
- [x] CHK-011 [P0] `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing
- [x] CHK-012 [P1] The patch applies cleanly in reverse: `git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0005-global-search-terms-and-cli-search.patch` exits 0
- [x] CHK-013 [P1] No code comment names a spec path, a phase number or a requirement id: `grep -c 'REQ-\|specs/personal' transcriber-app/fork/patches/0005-global-search-terms-and-cli-search.patch` prints 0
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence
- [x] CHK-021 [P0] `gate 'GlobalSearchTests|GlobalSearchWorkerTests|TranscriberCLITests|ForkQueryPlanTests'` prints a result line that ends in `passed` and then `gate exit=0`
- [x] CHK-022 [P1] The edge cases of `spec.md` each have a test or a recorded manual check in `scratch/user-check.txt`
- [ ] CHK-023 [P1] The user-visible check after install point B is recorded in `scratch/user-check.txt`
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] The CLI search writes nothing: test `meetingsSearchLeavesDatabaseUntouched` passes
- [x] CHK-031 [P0] Query text cannot inject FTS syntax: test `operatorCharactersAreEscaped` passes
- [x] CHK-032 [P1] N/A for auth: the phase adds no network call and no credential
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md`, `plan.md` and `tasks.md` name the same patch file: `grep -l '0005-global-search-terms-and-cli-search.patch' specs/system/010-app-fork-improvements/003-global-search-terms-cli-search/spec.md specs/system/010-app-fork-improvements/003-global-search-terms-cli-search/plan.md specs/system/010-app-fork-improvements/003-global-search-terms-cli-search/tasks.md | wc -l` prints 3
- [x] CHK-041 [P1] `transcriber-app/fork/README.md` lists the patch: `grep -c '0005-global-search-terms-and-cli-search.patch' transcriber-app/fork/README.md` prints 1
- [x] CHK-042 [P2] `references/history-and-open-items.md` holds the dated timeline line
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes live in `specs/system/010-app-fork-improvements/003-global-search-terms-cli-search/scratch/` only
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

**Verification Date**: 2026-12-18. Open: CHK-023 (P1, the user-visible check after install point B) is the operator's
<!-- /ANCHOR:summary -->

---
