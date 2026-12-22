---
title: "Tasks: Phase 12: dictionary-ui-sort-filter-tags"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "dictionary ui sort filter tags tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 12: dictionary-ui-sort-filter-tags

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
- **Line numbers were read in the tree of 2026-12-05, which held patches 0001 to 0005.** The final review read them again with patch 0006 in the tree and they held. Patches 0007 to 0013 change none of the three dictionary files, so their numbers hold. Patch 0007 moves the one `TranscriberController.swift` anchor by a few lines. The Setup tasks confirm each anchor by its text, so trust the text.
- **`gate` is quiet.** It writes the whole output to `$C/gate-last.log` and prints only failure lines, the result line and `gate exit=<code>`. Never print that log whole, because one build writes about 5,000 warning lines. The first gate on this Mac builds for about 150 seconds, and a switch between the clone and the tree builds again.
- **A passing gate has three marks**: the result line reads `Test run with <N> tests in <M> suites passed`, the next line reads `gate exit=0` and N is the count the task names. A filter that selects nothing also exits 0, with `0 tests`, so a lower N is a failure. When you add another number of tests than planned, N moves by that number and you write the reason into `scratch/baseline.txt`.
- **A failing test is named by its display string**, the text inside `@Test("...")`, not by its function name. Find it by its `recorded an issue at <file>` line.
- **Copy the code blocks of the Design Contract as they stand** and write no code comment. The final review built every block in a scratch copy of the tree and ran all 24 tests. A compile error therefore points at a copy mistake or at a tree that differs from the plan. Compare your file with its block before you change anything. When the block itself is at fault, mark the task `[B]` with the error and stop.
- **`save_patch` runs once per patch.** It refuses an empty change and an existing patch file. To change a patch that is already saved, edit the clone, run the clone gate and then run `resave_patch <file>`. If `save_patch` or `resave_patch` prints an error, mark the task `[B]` with the output and stop.
- **Operator steps are not yours.** A task that starts with `Operator step` or `Wait for install point` stays unchecked. Never run `bash scripts/fork.sh install`. Never read `~/Library/Application Support/Skilled Transcriber`, `meeting-notes/` or `local-settings.json`. Never run `transcriber-cli` or `scripts/file_new_meeting.py` against the real library, and run `scripts/vocabulary.py` only with `--config` on the fixture of T031. A test that needs a database builds a throwaway one in a temp folder. Do every other task, the timeline task and the validate task included, then stop and report which tasks are left for the operator.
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

A path under `$A` in a Verify is the clone copy of the `$S` or `$T` file the task names.

- [x] T001 Rebuild the authoring clone with every saved patch applied (`$A`). Verify: `author_clone && test "$(git -C "$A" rev-list --count HEAD)" -eq "$(( $(ls transcriber-app/fork/patches/*.patch | wc -l) + 1 ))" && echo clone-ok` prints `clone-ok`.
- [x] T002 Confirm the tree equals the clone before any edit (`transcriber-app/native/TranscriberNative`). Verify: `diff -rq "$A/native/TranscriberNative/Sources" $S && diff -rq "$A/native/TranscriberNative/Tests" transcriber-app/native/TranscriberNative/Tests && echo tree-ok` prints `tree-ok` and nothing else.
- [x] T003 Confirm that the patches of phases 002 and 011 are in the tree and that every earlier patch is saved (`$S/TranscriberCore/CustomWordMatcher.swift`, `$S/TranscriberApp/MeetingVocabulary.swift`). Verify: `grep -c 'thresholdRange' $S/TranscriberCore/CustomWordMatcher.swift` prints 1 or more, `ls $S/TranscriberApp/MeetingVocabulary.swift` prints that path and `ls transcriber-app/fork/patches | wc -l` prints 13. When one of the three prints something else, mark the task `[B]` and stop.
- [x] T004 Confirm the entry type as the plan read it: four stored fields, fixed coding keys and no own encoder (`$S/TranscriberCore/CustomWordMatcher.swift:5-31`). Verify: `grep -c 'public var matchingThreshold: Double = 0.85' $S/TranscriberCore/CustomWordMatcher.swift` prints 1, `grep -c 'case matchingThreshold = "matching_threshold"' $S/TranscriberCore/CustomWordMatcher.swift` prints 1, `grep -c 'func encode(to' $S/TranscriberCore/CustomWordMatcher.swift` prints 0 and `grep -c 'addedAt\|added_at\|tags' $S/TranscriberCore/CustomWordMatcher.swift` prints 0.
- [x] T005 Confirm the four codec anchors: the merge signature, the three entry constructions and the export shape (`$S/TranscriberCore/CustomWordDictionary.swift:121,142-175,196-212`). Verify: `grep -cF 'public static func merge(_ imported: [CustomWord], into existing: [CustomWord]) -> MergeResult {' $S/TranscriberCore/CustomWordDictionary.swift` prints 1, `grep -c 'matchingThreshold: importedWord.matchingThreshold' $S/TranscriberCore/CustomWordDictionary.swift` prints 1, `grep -c 'matchingThreshold: normalizedWord.matchingThreshold' $S/TranscriberCore/CustomWordDictionary.swift` prints 2 and `grep -c 'private struct PortableCustomWord: Encodable' $S/TranscriberCore/CustomWordDictionary.swift` prints 1.
- [x] T006 Confirm the six view anchors (`$S/TranscriberApp/DictionaryView.swift:23,62,287,317,348-363,482-495`). Verify: each of these prints 1: `grep -cF '@State private var suggestionPage = 0' $S/TranscriberApp/DictionaryView.swift`, `grep -cF 'ForEach(appState.config.customWords) { word in' $S/TranscriberApp/DictionaryView.swift`, `grep -cF 'private var columnHeader: some View' $S/TranscriberApp/DictionaryView.swift`, `grep -cF 'ThresholdEditor(value: $newThreshold)' $S/TranscriberApp/DictionaryView.swift`, `grep -cF 'ThresholdEditor(value: $draftThreshold)' $S/TranscriberApp/DictionaryView.swift`, `grep -cF 'matchingThreshold: newThreshold' $S/TranscriberApp/DictionaryView.swift` and `grep -cF 'matchingThreshold: draftThreshold' $S/TranscriberApp/DictionaryView.swift`. Write the line number of the second pattern into `scratch/baseline.txt`.
- [x] T007 Confirm the controller line and that no name of this phase exists yet (`$S/TranscriberApp/TranscriberController.swift:5289`, `$S`). Verify: `grep -cF 'config.customWords.append(suggestion.customWord)' $S/TranscriberApp/TranscriberController.swift` prints 1 and `grep -rl 'DictionaryBrowser\|DictionaryEdits\|DictionaryQuery\|func removeCustomWords\|func addTag\|func removeTag\|DictionaryTagsCell\|DictionarySelectionToggle\|func stamped' $S | wc -l` prints 0. Write the line number of the first pattern into `scratch/baseline.txt`.
- [x] T008 Check that upstream has no open pull request on a dictionary file and no newer release (`github.com/the upstream project`). Verify: `gh pr list --repo the upstream project --state open --limit 100 --json number,files --jq '[.[] | select([.files[].path] | any(test("DictionaryView|CustomWordMatcher|CustomWordDictionary")))] | length'` prints 0 and `gh api repos/the upstream project/releases/latest --jq .tag_name` prints `v0.8.6`. When the first prints another number, write the pull request numbers into `scratch/baseline.txt`, mark the task `[B]` and ask whether this phase is still wanted as planned. When the second prints a newer tag, write it into `scratch/baseline.txt` and go on, because a repin is the operator's step and this phase builds on the pin.
- [x] T009 Record the baseline of the suites that guard the code this phase changes (`$T`). Verify: `gate 'CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests|MeetingVocabularyTests'` prints `Test run with 52 tests in 5 suites passed` and then `gate exit=0`. 52 is the 41 tests in 4 suites that phase 002 recorded from the tree plus the 11 tests of phase 011. Then run the guard suites outside the phase filter: `gate 'AppConfigTests|TranscriberCLITests|DictionarySuggestionPromptControllerTests|DictionaryCorrectionDetectorTests'` prints a result line that ends in `passed` and then `gate exit=0`. Write both result lines into `scratch/baseline.txt`. The second count is not planned here, because phases 003 and 006 add tests to two of those suites. It is the guard count that T029 must print again. When the first run passes with another count than 52, write the measured count and the difference into `scratch/baseline.txt` and move the counts of T015, T023, T029 and T030 by that difference. A run that does not pass is a `[B]`.
- [x] T010 Add the first test file with the suite `CustomWordMetadataTests` and the twelve tests of the Design Contract, before any source change (`$T/CustomWordMetadataTests.swift`). The file holds no comment. Verify: `grep -c '@Test' "$A/native/TranscriberNative/Tests/TranscriberTests/CustomWordMetadataTests.swift"` prints 12 and `gate 'CustomWordMetadataTests' "$A"` prints an `error:` line that names `CustomWordMetadataTests.swift` and then `gate exit=1`. The tests cannot compile before the change, which is the failing state.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T011 Change the entry type at the five places the Design Contract names: two stored fields, two coding keys, two initializer parameters with their two body lines, two decoder lines and the `encode(to:)` block (`$S/TranscriberCore/CustomWordMatcher.swift:5-31`). Copy the two code blocks as they stand. Nothing below `targetWord` changes. Verify: `grep -c 'public var addedAt: Date?' "$A/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift"` prints 1, `grep -c 'public func encode(to encoder: Encoder) throws' "$A/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift"` prints 1, `grep -c 'thresholdRange: ClosedRange<Double> = 0.70...0.95' "$A/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift"` prints 1 and `git -C "$A" diff --numstat -- native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift | cut -f1,2` prints `19` and `1` separated by a tab, which is nineteen added lines and one removed.
- [x] T012 Create the core file from the code block of the Design Contract (`$S/TranscriberCore/CustomWordMetadata.swift`). Verify: `grep -c 'func ' "$A/native/TranscriberNative/Sources/TranscriberCore/CustomWordMetadata.swift"` prints 5, `grep -c 'public extension CustomWord' "$A/native/TranscriberNative/Sources/TranscriberCore/CustomWordMetadata.swift"` prints 1 and `grep -c '//' "$A/native/TranscriberNative/Sources/TranscriberCore/CustomWordMetadata.swift"` prints 0.
- [x] T013 Carry date and tags through the merge and the export shape, at the five places the Design Contract names (`$S/TranscriberCore/CustomWordDictionary.swift:121,142-175,196-212`). `decodeReportingAdjustments` and the error cases stay as patch 0004 left them. Verify: `grep -c 'now: Date = Date()' "$A/native/TranscriberNative/Sources/TranscriberCore/CustomWordDictionary.swift"` prints 1, `grep -cF 'addedAt: existingWord.addedAt ?? normalizedWord.addedAt' "$A/native/TranscriberNative/Sources/TranscriberCore/CustomWordDictionary.swift"` prints 1, `grep -cF 'addedAt: normalizedWord.addedAt ?? now' "$A/native/TranscriberNative/Sources/TranscriberCore/CustomWordDictionary.swift"` prints 1, `grep -cF 'self.tags = word.tags.isEmpty ? nil : word.tags' "$A/native/TranscriberNative/Sources/TranscriberCore/CustomWordDictionary.swift"` prints 1 and `git -C "$A" diff --numstat -- native/TranscriberNative/Sources/TranscriberCore/CustomWordDictionary.swift | cut -f1,2` prints `16` and `4` separated by a tab.
- [x] T014 Run the first new suite against the clone until green (`$A`). Verify: `gate 'CustomWordMetadataTests' "$A"` prints `Test run with 12 tests in 1 suite passed` and then `gate exit=0`. These are the twelve tests that could not compile in T010.
- [x] T015 Run the guard suites against the clone, to show that the codec of phase 002, the matcher and the meeting vocabulary of phase 011 behave as before (`$A`). Verify: `gate 'CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests|MeetingVocabularyTests' "$A"` prints `Test run with 52 tests in 5 suites passed` and then `gate exit=0`, the same count as the baseline of T009.
- [x] T016 Add the second test file with the suite `DictionaryBrowserTests`, its five members and the twelve tests of the Design Contract, before the app sources (`$T/DictionaryBrowserTests.swift`). The file holds no comment. Tests 11 and 12 are copied from the code block. Verify: `grep -c '@Test' "$A/native/TranscriberNative/Tests/TranscriberTests/DictionaryBrowserTests.swift"` prints 12, `grep -c 'makeTestConfigStore(supportDirectory: root)' "$A/native/TranscriberNative/Tests/TranscriberTests/DictionaryBrowserTests.swift"` prints 1 and `gate 'DictionaryBrowserTests' "$A"` prints an `error:` line that names `DictionaryBrowserTests.swift` and then `gate exit=1`.
- [x] T017 Create the logic file from the code block of the Design Contract (`$S/TranscriberApp/DictionaryBrowser.swift`). Copy it as it stands. Verify: `grep -c 'static func' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryBrowser.swift"` prints 13, `grep -c '^enum \|^struct ' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryBrowser.swift"` prints 8, `grep -c 'import SwiftUI' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryBrowser.swift"` prints 0 and `grep -c '//' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryBrowser.swift"` prints 0.
- [x] T018 Create the view file from the code block of the Design Contract: the metrics, the session state object, the three controller functions and the five views (`$S/TranscriberApp/DictionaryBrowserViews.swift`). Copy it as it stands. Verify: `grep -c '^struct Dictionary.*: View' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryBrowserViews.swift"` prints 5, `grep -c 'static let shared = DictionaryBrowserState()' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryBrowserViews.swift"` prints 1, `grep -c 'func removeCustomWords\|func addTag\|func removeTag' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryBrowserViews.swift"` prints 3, `grep -c '"Search words and replacements"\|"No words match"\|"Clear filters"\|"Existing tags"\|"New tag"' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryBrowserViews.swift"` prints 6, `grep -c 'UserDefaults\|AppStorage\|SceneStorage\|fputs\|print(' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryBrowserViews.swift"` prints 0 and `grep -c '//' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryBrowserViews.swift"` prints 0. The 6 is one line each for the five wordings, with `Clear filters` on two lines: the bar and the empty state.
- [x] T019 Add view hunks 1 to 3 of the Design Contract: the three state lines, the confirmation with its two computed properties and `toggleSelection`, and the new `wordList` body (`$S/TranscriberApp/DictionaryView.swift:23,62-63,274-299`). Copy the code blocks as they stand. Verify: `grep -cF '@ObservedObject private var browser = DictionaryBrowserState.shared' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryView.swift"` prints 1, `grep -cF 'controller.removeCustomWords(ids: shownSelection)' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryView.swift"` prints 1, `grep -cF 'ForEach(shown) { word in' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryView.swift"` prints 1, `grep -cF 'controller.addTag($0, toCustomWords: chosen)' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryView.swift"` prints 1, `grep -cF 'guard !selection.isEmpty else { return [] }' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryView.swift"` prints 1 and `grep -cF 'ForEach(appState.config.customWords)' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryView.swift"` prints 0.
- [x] T020 Add view hunks 4 to 6 of the Design Contract: the header with the select-all toggle and the `Tags` column, the add row with its two spacers, its date and the filter reset, and the word row with its three properties, its initializer, its toggle, its tag cell and the kept date and tags (`$S/TranscriberApp/DictionaryView.swift:317-335,336-384,440-510`). Copy the code blocks as they stand. The initializer's closure parameter is `@escaping`. Verify: `grep -cF 'private func columnHeader(shown: [CustomWord], chosen: Set<UUID>) -> some View' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryView.swift"` prints 1, `grep -cF 'addedAt: Date()' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryView.swift"` prints 1, `grep -cF 'addedAt: word.addedAt' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryView.swift"` prints 1, `grep -cF 'tags: word.tags' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryView.swift"` prints 2, `grep -cF 'browser.query.clearFilters()' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryView.swift"` prints 2, `grep -cF 'onToggleSelection: @escaping () -> Void' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryView.swift"` prints 1, `grep -cF '.disabled(shown.isEmpty)' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryView.swift"` prints 1 and `git -C "$A" diff -U0 -- native/TranscriberNative/Sources/TranscriberApp/DictionaryView.swift | grep -c 'ThresholdEditor\|ThresholdSlider\|thresholdRange\|importDictionary\|exportDictionary'` prints 0, so the threshold control of patch 0004 and the file buttons are untouched. Then `git -C "$A" diff --numstat -- native/TranscriberNative/Sources/TranscriberApp/DictionaryView.swift | cut -f1,2` prints `95` and `9` separated by a tab, the count of the review's scratch build for all six hunks. Another count means a hunk differs from its block: compare before going on.
- [x] T021 Stamp an accepted suggestion with its added date (`$S/TranscriberApp/TranscriberController.swift:5289`). One line changes and no other. Verify: `grep -cF 'config.customWords.append(suggestion.customWord.stamped(at: Date()))' "$A/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift"` prints 1 and `git -C "$A" diff --numstat -- native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift | cut -f1,2` prints `1` and `1` separated by a tab.
- [x] T022 Run the second new suite against the clone until green (`$A`). Verify: `gate 'DictionaryBrowserTests' "$A"` prints `Test run with 12 tests in 1 suite passed` and then `gate exit=0`. The final review got this result from the code blocks as they stand. When the gate prints an `error:` line in a source file of this phase, compare that file with its code block, repair the copy and run again. When a test of tests 1 to 10 fails, the test differs from its description in the Design Contract: repair the test and keep the values the contract gives.
- [x] T023 Run the phase filter and the guard of phase 011 against the clone and count the warnings (`$A`). Verify: `gate 'CustomWordMetadataTests|DictionaryBrowserTests|CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests|MeetingVocabularyTests' "$A"` prints `Test run with 76 tests in 7 suites passed` and then `gate exit=0`. 76 is the 52 of the baseline plus 24. Then `warn_count TranscriberController.swift` prints at most 9 and `warn_count` prints 0 for each of `CustomWordMatcher.swift`, `CustomWordMetadata.swift`, `CustomWordDictionary.swift`, `DictionaryBrowser.swift`, `DictionaryBrowserViews.swift` and `DictionaryView.swift`.
- [x] T024 Save the patch and apply it to the tree (`transcriber-app/fork/patches/0014-dictionary-sort-filter-tags.patch`). Verify: `save_patch 0014-dictionary-sort-filter-tags.patch && git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0014-dictionary-sort-filter-tags.patch && echo applied` prints `applied`.
- [x] T025 Add `CustomWordMetadataTests` and `DictionaryBrowserTests` to the `TEST_FILTERS` array that phase 001 introduced, one suite name per line before the closing `)` (`scripts/fork.sh`). Verify: `grep -c 'CustomWordMetadataTests\|DictionaryBrowserTests' scripts/fork.sh` prints 2 and `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing.
- [x] T026 Add the patch row to the key files table and raise the patch count in the status example (`transcriber-app/fork/README.md:33-38,62`). The row says in one sentence each: what the Dictionary screen gains, that an entry may now carry `added_at` and `tags` and that both are optional, that matching is unchanged, and that the upstream project and a build without this patch read such an entry and write it back without the two fields. It names the seven source files and the two test files. Verify: `grep -c '0014-dictionary-sort-filter-tags.patch' transcriber-app/fork/README.md` prints 1, `grep '0014-dictionary-sort-filter-tags.patch' transcriber-app/fork/README.md | grep -c 'added_at'` prints 1 and `grep -c '14 patch(es)' transcriber-app/fork/README.md` prints 1.
- [x] T027 Add one sentence to each of two references (`references/cli-capabilities.md:107`, `references/templates-and-vocabulary.md:70`). In the Dictionary part of section 4 of the first: a dictionary file from the app's export can also carry `added_at` and `tags`, and the CLI ignores both. In the paragraph on adding an entry in the second: an entry may carry `added_at`, an ISO 8601 UTC time such as `2026-12-05T16:00:00Z`, and `tags`, a list of labels, and Skilled Transcriber's Dictionary screen sets both. Verify: `grep -c 'added_at' references/cli-capabilities.md` prints 1 and `grep -c 'added_at' references/templates-and-vocabulary.md` prints 1.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T028 Confirm that the saved patch touches the nine planned files and no other (`transcriber-app/fork/patches/0014-dictionary-sort-filter-tags.patch`). Verify: `grep -c '^diff --git' transcriber-app/fork/patches/0014-dictionary-sort-filter-tags.patch` prints 9 and `grep '^diff --git' transcriber-app/fork/patches/0014-dictionary-sort-filter-tags.patch | grep -c 'Models.swift\|AppState.swift\|DictionaryFileOperations\|TranscribeCommand\|CustomWordDictionaryTests\|CustomWordMatcherTests\|MeetingVocabulary'` prints 0.
- [x] T029 Run the phase suites and the guard suites from the tree (`$T`). Verify: `gate 'CustomWordMetadataTests|DictionaryBrowserTests|CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests'` prints `Test run with 65 tests in 6 suites passed` and then `gate exit=0`. Then `gate 'AppConfigTests|TranscriberCLITests|DictionarySuggestionPromptControllerTests|DictionaryCorrectionDetectorTests'` prints the guard result line that T009 wrote into `scratch/baseline.txt`, with the same test count, and then `gate exit=0`.
- [x] T030 Run the whole gate list from the tree, read from `scripts/fork.sh` so a missing suite shows (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints a result line that ends in `passed` and then `gate exit=0`. The planned count is 657 tests in 30 suites, which is the 633 tests in 28 suites that phase 011 plans plus the 24 tests in 2 suites of this phase. A lower count means a suite is missing from `TEST_FILTERS`.
- [x] T031 Prove on a fixture that the skill's export script ignores the new fields, in a temp folder and never on the real config (`scripts/vocabulary.py`). Run `mkdir -p "$TMPDIR/Skilled Transcriber-0014"`, then write the fixture with `printf '%s\n' '{"custom_words":[{"word":"a","replacement":"b","matching_threshold":0.85,"added_at":"2027-01-15T08:00:00Z","tags":["Client"]},{"word":"plain"}]}' > "$TMPDIR/Skilled Transcriber-0014/config.json"`. Verify: `python3 -I scripts/vocabulary.py export --config "$TMPDIR/Skilled Transcriber-0014/config.json" --output "$TMPDIR/Skilled Transcriber-0014/out.json"` prints a line that starts with `wrote 2 entries` and `grep -c 'added_at\|tags' "$TMPDIR/Skilled Transcriber-0014/out.json"` prints 0. Then remove the folder with `rm -r "$TMPDIR/Skilled Transcriber-0014"`. Never pass the script a path under the Skilled Transcriber support folder and never run it without `--config`.
- [x] T032 Build and check the staged app, which needs no quit of Skilled Transcriber (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok` and names `fork settings`. The build log is long, so never print it whole.
- [ ] T033 Operator item: install point D was retired on purpose by packet 014, so this task no longer runs. The operator confirms the installed Skilled Transcriber app carries the feature. Deferred to the operator on 2026-12-18
- [ ] T034 Operator step: run the user-visible check in the installed app. Verify: the Dictionary screen shows the search, sort, filters, tags, count, bulk edit and empty state described in `spec.md`. Deferred to the operator on 2026-12-18: manual checks in the running app are never ticked in this packet.
- [x] T035 Add a dated line for this patch to the timeline (`references/history-and-open-items.md`). Verify: `grep -c '0014' references/history-and-open-items.md` prints 1 or more.
- [x] T036 Validate this folder (`specs/system/010-app-fork-improvements/012-dictionary-ui-sort-filter-tags`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/012-dictionary-ui-sort-filter-tags --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. The validator may print a derived metadata repair line first. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link.
- [ ] T037 Operator item: the feature landed in the fresh history published by packet 108, and the push stays with the operator. The patch file named here was retired by packet 014. Deferred to the operator on 2026-12-18
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All code and record tasks are marked `[x]`. T033, T034 and T037 stay unticked as operator items
- [x] No `[B]` blocked tasks remaining
- [ ] Manual verification in the running app is deferred to the operator
- [x] Superseded on purpose by packet 014: the patch file no longer exists, and the feature is verified in the tree at `app/native/sources/transcriber-core/custom-word-matcher.swift:14` and `app/native/sources/native-app/dictionary-browser.swift:60`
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

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/012-dictionary-ui-sort-filter-tags/spec.md` prints 12 Evidence: 12 requirement rows.
- [x] CHK-002 [P0] Approach defined: `grep -c '^## ' specs/system/010-app-fork-improvements/012-dictionary-ui-sort-filter-tags/plan.md` prints 9 or more Evidence: 9 sections in plan.md.
- [x] CHK-003 [P1] Every earlier patch is saved: `ls transcriber-app/fork/patches | wc -l` prints 13 before this phase starts Evidence: 13 patches saved before the phase, ls printed 13.
- [x] CHK-004 [P1] The patches of phases 002 and 011 are in the tree: T003 printed its three expected values Evidence: T003 printed its three expected values.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] The package builds with no new warning in the changed files: after the clone gate of T023, `warn_count <File.swift>` prints at most the count of the pin for each changed source file, which is 9 for `TranscriberController.swift` and 0 for every other file this phase changes or creates Evidence: warn_count printed 9 for TranscriberController.swift and 0 for each of the six other files.
- [x] CHK-011 [P0] `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing Evidence: bash -n and shellcheck printed nothing, shellcheck exit 0.
- [x] CHK-012 [P1] The patch applies cleanly in reverse: `git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0014-dictionary-sort-filter-tags.patch` exits 0 Evidence: git apply --reverse --check exited 0.
- [x] CHK-013 [P1] No code comment names a spec path, a phase number or a requirement id, and the patch adds no comment at all: `grep -c 'REQ-\|specs/personal\|ADR-' transcriber-app/fork/patches/0014-dictionary-sort-filter-tags.patch` prints 0 and `grep -c '^+.*//' transcriber-app/fork/patches/0014-dictionary-sort-filter-tags.patch` prints 0 Evidence: both greps printed 0.
- [x] CHK-014 [P1] The matching code is untouched: `git apply --numstat transcriber-app/fork/patches/0014-dictionary-sort-filter-tags.patch | grep -c 'CustomWordMatcher.swift'` prints 1 and that line reads 19 added and 1 removed, all above the matcher Evidence: numstat read 19 and 1.
- [x] CHK-015 [P1] The controller has one changed line: `git apply --numstat transcriber-app/fork/patches/0014-dictionary-sort-filter-tags.patch | grep 'TranscriberController.swift' | cut -f1,2` prints `1` and `1` separated by a tab Evidence: numstat read 1 and 1.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence. Re-verified at HEAD on 2026-12-18: all 12 rows are Met
- [x] CHK-021 [P0] `gate 'CustomWordMetadataTests|DictionaryBrowserTests|CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests'` prints a result line that names 65 tests and ends in `passed`, and then `gate exit=0` Evidence: the filter printed 67 tests in 6 suites passed, gate exit=0. The plan said 65 because the suites of patches 0004 held 43 tests where it counted 41, see scratch/baseline.txt. The 24 new tests are included.
- [x] CHK-022 [P1] The edge cases of `spec.md` have tests in `CustomWordMetadataTests` and `DictionaryBrowserTests`. The manual check in the running app is deferred to the operator
- [ ] CHK-023 [P1] Operator item: the user-visible check after install point D stays with the operator. Deferred to the operator on 2026-12-18
- [x] CHK-024 [P1] The tests failed before the change: T010 and T016 each printed a compile error that names their test file and `gate exit=1` Evidence: T010 and T016 printed compile errors that name both test files and gate exit=1.
- [x] CHK-025 [P1] No existing test changed: `grep '^diff --git' transcriber-app/fork/patches/0014-dictionary-sort-filter-tags.patch | grep -c 'Tests/TranscriberTests'` prints 2 and both are new files, `CustomWordMetadataTests.swift` and `DictionaryBrowserTests.swift` Evidence: printed 2, both new files.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No dictionary word, replacement or tag reaches a log: `grep -c '^+.*\(fputs\|print(\|Logger\|NSLog\)' transcriber-app/fork/patches/0014-dictionary-sort-filter-tags.patch` prints 0 Evidence: printed 0.
- [x] CHK-031 [P0] No setting is added besides the two entry fields: `grep -c '^+.*\(UserDefaults\|AppStorage\|SceneStorage\)' transcriber-app/fork/patches/0014-dictionary-sort-filter-tags.patch` prints 0 and `grep -c 'Models.swift' transcriber-app/fork/patches/0014-dictionary-sort-filter-tags.patch` prints 0 Evidence: printed 0 and 0.
- [x] CHK-032 [P0] No test reads the Skilled Transcriber support folder: `grep -c '^+.*\(Application Support\|supportDirectoryURL\|NSHomeDirectory\)' transcriber-app/fork/patches/0014-dictionary-sort-filter-tags.patch` prints 0 Evidence: printed 0.
- [x] CHK-033 [P1] N/A for auth: the phase adds no network call and no credential. `grep -c '^+.*\(URLSession\|URLRequest\)' transcriber-app/fork/patches/0014-dictionary-sort-filter-tags.patch` prints 0 Evidence: printed 0.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md`, `plan.md` and `tasks.md` name the same patch file: `grep -l '0014-dictionary-sort-filter-tags.patch' specs/system/010-app-fork-improvements/012-dictionary-ui-sort-filter-tags/spec.md specs/system/010-app-fork-improvements/012-dictionary-ui-sort-filter-tags/plan.md specs/system/010-app-fork-improvements/012-dictionary-ui-sort-filter-tags/tasks.md | wc -l` prints 3 Evidence: printed 3.
- [x] CHK-041 [P1] `transcriber-app/fork/README.md` lists the patch and says that upstream drops the two fields: `grep '0014-dictionary-sort-filter-tags.patch' transcriber-app/fork/README.md | grep -c 'added_at'` prints 1 Evidence: printed 1.
- [x] CHK-042 [P1] The two references carry their sentence: `grep -c 'added_at' references/cli-capabilities.md` prints 1 and `grep -c 'added_at' references/templates-and-vocabulary.md` prints 1 Evidence: printed 1 and 1.
- [x] CHK-043 [P2] `references/history-and-open-items.md` holds the dated timeline line Evidence: the 2026-12-06 row names patch 0014.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes live in `specs/system/010-app-fork-improvements/012-dictionary-ui-sort-filter-tags/scratch/` only Evidence: notes live in scratch/ of this folder.
- [x] CHK-051 [P1] The authoring clone and the fixture of T031 stay outside the repository: `git status --short | grep -c 'author\|Skilled Transcriber-0014'` prints 0 Evidence: printed 0.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 9 | 9/9 |
| P1 Items | 16 | 15/16 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-18
<!-- /ANCHOR:summary -->

---
