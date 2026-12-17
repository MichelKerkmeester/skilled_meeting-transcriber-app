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

Run every command from the system folder. Paste this block into the shell first. Every source edit is made in the authoring clone `$A` at the same relative path as the `$S` or `$T` path a task names. The tree under `muesli-app/` changes only when `save_patch` applies the saved patch. Run one fork command at a time, because they share one cache.

Rules for the implementing agent, added by the final review of 2026-12-05:

- **Work in number order.** Paste the block again in every new shell. Read the Design Contract in `plan.md` before the first Implementation task. Its names and wording are binding.
- **`scratch/` means the `scratch/` folder of this phase folder**, never a folder in the system root.
- **Line numbers were read in the tree of 2026-12-05, which held patches 0001 to 0005.** The final review read them again with patch 0006 in the tree and they held. Patches 0007 to 0013 change none of the three dictionary files, so their numbers hold. Patch 0007 moves the one `MuesliController.swift` anchor by a few lines. The Setup tasks confirm each anchor by its text, so trust the text.
- **`gate` is quiet.** It writes the whole output to `$C/gate-last.log` and prints only failure lines, the result line and `gate exit=<code>`. Never print that log whole, because one build writes about 5,000 warning lines. The first gate on this Mac builds for about 150 seconds, and a switch between the clone and the tree builds again.
- **A passing gate has three marks**: the result line reads `Test run with <N> tests in <M> suites passed`, the next line reads `gate exit=0` and N is the count the task names. A filter that selects nothing also exits 0, with `0 tests`, so a lower N is a failure. When you add another number of tests than planned, N moves by that number and you write the reason into `scratch/baseline.txt`.
- **A failing test is named by its display string**, the text inside `@Test("...")`, not by its function name. Find it by its `recorded an issue at <file>` line.
- **Copy the code blocks of the Design Contract as they stand** and write no code comment. The final review built every block in a scratch copy of the tree and ran all 24 tests. A compile error therefore points at a copy mistake or at a tree that differs from the plan. Compare your file with its block before you change anything. When the block itself is at fault, mark the task `[B]` with the error and stop.
- **`save_patch` runs once per patch.** It refuses an empty change and an existing patch file. To change a patch that is already saved, edit the clone, run the clone gate and then run `resave_patch <file>`. If `save_patch` or `resave_patch` prints an error, mark the task `[B]` with the output and stop.
- **Operator steps are not yours.** A task that starts with `Operator step` or `Wait for install point` stays unchecked. Never run `bash scripts/fork.sh install`. Never read `~/Library/Application Support/Muesli`, `meeting-notes/` or `local-settings.json`. Never run `muesli-cli` or `scripts/file_new_meeting.py` against the real library, and run `scripts/vocabulary.py` only with `--config` on the fixture of T031. A test that needs a database builds a throwaway one in a temp folder. Do every other task, the timeline task and the validate task included, then stop and report which tasks are left for the operator.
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

A path under `$A` in a Verify is the clone copy of the `$S` or `$T` file the task names.

- [x] T001 Rebuild the authoring clone with every saved patch applied (`$A`). Verify: `author_clone && test "$(git -C "$A" rev-list --count HEAD)" -eq "$(( $(ls muesli-app/fork/patches/*.patch | wc -l) + 1 ))" && echo clone-ok` prints `clone-ok`.
- [x] T002 Confirm the tree equals the clone before any edit (`muesli-app/native/MuesliNative`). Verify: `diff -rq "$A/native/MuesliNative/Sources" $S && diff -rq "$A/native/MuesliNative/Tests" muesli-app/native/MuesliNative/Tests && echo tree-ok` prints `tree-ok` and nothing else.
- [x] T003 Confirm that the patches of phases 002 and 011 are in the tree and that every earlier patch is saved (`$S/MuesliCore/CustomWordMatcher.swift`, `$S/MuesliNativeApp/MeetingVocabulary.swift`). Verify: `grep -c 'thresholdRange' $S/MuesliCore/CustomWordMatcher.swift` prints 1 or more, `ls $S/MuesliNativeApp/MeetingVocabulary.swift` prints that path and `ls muesli-app/fork/patches | wc -l` prints 13. When one of the three prints something else, mark the task `[B]` and stop.
- [x] T004 Confirm the entry type as the plan read it: four stored fields, fixed coding keys and no own encoder (`$S/MuesliCore/CustomWordMatcher.swift:5-31`). Verify: `grep -c 'public var matchingThreshold: Double = 0.85' $S/MuesliCore/CustomWordMatcher.swift` prints 1, `grep -c 'case matchingThreshold = "matching_threshold"' $S/MuesliCore/CustomWordMatcher.swift` prints 1, `grep -c 'func encode(to' $S/MuesliCore/CustomWordMatcher.swift` prints 0 and `grep -c 'addedAt\|added_at\|tags' $S/MuesliCore/CustomWordMatcher.swift` prints 0.
- [x] T005 Confirm the four codec anchors: the merge signature, the three entry constructions and the export shape (`$S/MuesliCore/CustomWordDictionary.swift:121,142-175,196-212`). Verify: `grep -cF 'public static func merge(_ imported: [CustomWord], into existing: [CustomWord]) -> MergeResult {' $S/MuesliCore/CustomWordDictionary.swift` prints 1, `grep -c 'matchingThreshold: importedWord.matchingThreshold' $S/MuesliCore/CustomWordDictionary.swift` prints 1, `grep -c 'matchingThreshold: normalizedWord.matchingThreshold' $S/MuesliCore/CustomWordDictionary.swift` prints 2 and `grep -c 'private struct PortableCustomWord: Encodable' $S/MuesliCore/CustomWordDictionary.swift` prints 1.
- [x] T006 Confirm the six view anchors (`$S/MuesliNativeApp/DictionaryView.swift:23,62,287,317,348-363,482-495`). Verify: each of these prints 1: `grep -cF '@State private var suggestionPage = 0' $S/MuesliNativeApp/DictionaryView.swift`, `grep -cF 'ForEach(appState.config.customWords) { word in' $S/MuesliNativeApp/DictionaryView.swift`, `grep -cF 'private var columnHeader: some View' $S/MuesliNativeApp/DictionaryView.swift`, `grep -cF 'ThresholdEditor(value: $newThreshold)' $S/MuesliNativeApp/DictionaryView.swift`, `grep -cF 'ThresholdEditor(value: $draftThreshold)' $S/MuesliNativeApp/DictionaryView.swift`, `grep -cF 'matchingThreshold: newThreshold' $S/MuesliNativeApp/DictionaryView.swift` and `grep -cF 'matchingThreshold: draftThreshold' $S/MuesliNativeApp/DictionaryView.swift`. Write the line number of the second pattern into `scratch/baseline.txt`.
- [x] T007 Confirm the controller line and that no name of this phase exists yet (`$S/MuesliNativeApp/MuesliController.swift:5289`, `$S`). Verify: `grep -cF 'config.customWords.append(suggestion.customWord)' $S/MuesliNativeApp/MuesliController.swift` prints 1 and `grep -rl 'DictionaryBrowser\|DictionaryEdits\|DictionaryQuery\|func removeCustomWords\|func addTag\|func removeTag\|DictionaryTagsCell\|DictionarySelectionToggle\|func stamped' $S | wc -l` prints 0. Write the line number of the first pattern into `scratch/baseline.txt`.
- [x] T008 Check that upstream has no open pull request on a dictionary file and no newer release (`github.com/Muesli-HQ/muesli`). Verify: `gh pr list --repo Muesli-HQ/muesli --state open --limit 100 --json number,files --jq '[.[] | select([.files[].path] | any(test("DictionaryView|CustomWordMatcher|CustomWordDictionary")))] | length'` prints 0 and `gh api repos/Muesli-HQ/muesli/releases/latest --jq .tag_name` prints `v0.8.6`. When the first prints another number, write the pull request numbers into `scratch/baseline.txt`, mark the task `[B]` and ask whether this phase is still wanted as planned. When the second prints a newer tag, write it into `scratch/baseline.txt` and go on, because a repin is the operator's step and this phase builds on the pin.
- [x] T009 Record the baseline of the suites that guard the code this phase changes (`$T`). Verify: `gate 'CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests|MeetingVocabularyTests'` prints `Test run with 52 tests in 5 suites passed` and then `gate exit=0`. 52 is the 41 tests in 4 suites that phase 002 recorded from the tree plus the 11 tests of phase 011. Then run the guard suites outside the phase filter: `gate 'AppConfigTests|MuesliCLITests|DictionarySuggestionPromptControllerTests|DictionaryCorrectionDetectorTests'` prints a result line that ends in `passed` and then `gate exit=0`. Write both result lines into `scratch/baseline.txt`. The second count is not planned here, because phases 003 and 006 add tests to two of those suites. It is the guard count that T029 must print again. When the first run passes with another count than 52, write the measured count and the difference into `scratch/baseline.txt` and move the counts of T015, T023, T029 and T030 by that difference. A run that does not pass is a `[B]`.
- [x] T010 Add the first test file with the suite `CustomWordMetadataTests` and the twelve tests of the Design Contract, before any source change (`$T/CustomWordMetadataTests.swift`). The file holds no comment. Verify: `grep -c '@Test' "$A/native/MuesliNative/Tests/MuesliTests/CustomWordMetadataTests.swift"` prints 12 and `gate 'CustomWordMetadataTests' "$A"` prints an `error:` line that names `CustomWordMetadataTests.swift` and then `gate exit=1`. The tests cannot compile before the change, which is the failing state.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T011 Change the entry type at the five places the Design Contract names: two stored fields, two coding keys, two initializer parameters with their two body lines, two decoder lines and the `encode(to:)` block (`$S/MuesliCore/CustomWordMatcher.swift:5-31`). Copy the two code blocks as they stand. Nothing below `targetWord` changes. Verify: `grep -c 'public var addedAt: Date?' "$A/native/MuesliNative/Sources/MuesliCore/CustomWordMatcher.swift"` prints 1, `grep -c 'public func encode(to encoder: Encoder) throws' "$A/native/MuesliNative/Sources/MuesliCore/CustomWordMatcher.swift"` prints 1, `grep -c 'thresholdRange: ClosedRange<Double> = 0.70...0.95' "$A/native/MuesliNative/Sources/MuesliCore/CustomWordMatcher.swift"` prints 1 and `git -C "$A" diff --numstat -- native/MuesliNative/Sources/MuesliCore/CustomWordMatcher.swift | cut -f1,2` prints `19` and `1` separated by a tab, which is nineteen added lines and one removed.
- [x] T012 Create the core file from the code block of the Design Contract (`$S/MuesliCore/CustomWordMetadata.swift`). Verify: `grep -c 'func ' "$A/native/MuesliNative/Sources/MuesliCore/CustomWordMetadata.swift"` prints 5, `grep -c 'public extension CustomWord' "$A/native/MuesliNative/Sources/MuesliCore/CustomWordMetadata.swift"` prints 1 and `grep -c '//' "$A/native/MuesliNative/Sources/MuesliCore/CustomWordMetadata.swift"` prints 0.
- [x] T013 Carry date and tags through the merge and the export shape, at the five places the Design Contract names (`$S/MuesliCore/CustomWordDictionary.swift:121,142-175,196-212`). `decodeReportingAdjustments` and the error cases stay as patch 0004 left them. Verify: `grep -c 'now: Date = Date()' "$A/native/MuesliNative/Sources/MuesliCore/CustomWordDictionary.swift"` prints 1, `grep -cF 'addedAt: existingWord.addedAt ?? normalizedWord.addedAt' "$A/native/MuesliNative/Sources/MuesliCore/CustomWordDictionary.swift"` prints 1, `grep -cF 'addedAt: normalizedWord.addedAt ?? now' "$A/native/MuesliNative/Sources/MuesliCore/CustomWordDictionary.swift"` prints 1, `grep -cF 'self.tags = word.tags.isEmpty ? nil : word.tags' "$A/native/MuesliNative/Sources/MuesliCore/CustomWordDictionary.swift"` prints 1 and `git -C "$A" diff --numstat -- native/MuesliNative/Sources/MuesliCore/CustomWordDictionary.swift | cut -f1,2` prints `16` and `4` separated by a tab.
- [x] T014 Run the first new suite against the clone until green (`$A`). Verify: `gate 'CustomWordMetadataTests' "$A"` prints `Test run with 12 tests in 1 suite passed` and then `gate exit=0`. These are the twelve tests that could not compile in T010.
- [x] T015 Run the guard suites against the clone, to show that the codec of phase 002, the matcher and the meeting vocabulary of phase 011 behave as before (`$A`). Verify: `gate 'CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests|MeetingVocabularyTests' "$A"` prints `Test run with 52 tests in 5 suites passed` and then `gate exit=0`, the same count as the baseline of T009.
- [x] T016 Add the second test file with the suite `DictionaryBrowserTests`, its five members and the twelve tests of the Design Contract, before the app sources (`$T/DictionaryBrowserTests.swift`). The file holds no comment. Tests 11 and 12 are copied from the code block. Verify: `grep -c '@Test' "$A/native/MuesliNative/Tests/MuesliTests/DictionaryBrowserTests.swift"` prints 12, `grep -c 'makeTestConfigStore(supportDirectory: root)' "$A/native/MuesliNative/Tests/MuesliTests/DictionaryBrowserTests.swift"` prints 1 and `gate 'DictionaryBrowserTests' "$A"` prints an `error:` line that names `DictionaryBrowserTests.swift` and then `gate exit=1`.
- [x] T017 Create the logic file from the code block of the Design Contract (`$S/MuesliNativeApp/DictionaryBrowser.swift`). Copy it as it stands. Verify: `grep -c 'static func' "$A/native/MuesliNative/Sources/MuesliNativeApp/DictionaryBrowser.swift"` prints 13, `grep -c '^enum \|^struct ' "$A/native/MuesliNative/Sources/MuesliNativeApp/DictionaryBrowser.swift"` prints 8, `grep -c 'import SwiftUI' "$A/native/MuesliNative/Sources/MuesliNativeApp/DictionaryBrowser.swift"` prints 0 and `grep -c '//' "$A/native/MuesliNative/Sources/MuesliNativeApp/DictionaryBrowser.swift"` prints 0.
- [x] T018 Create the view file from the code block of the Design Contract: the metrics, the session state object, the three controller functions and the five views (`$S/MuesliNativeApp/DictionaryBrowserViews.swift`). Copy it as it stands. Verify: `grep -c '^struct Dictionary.*: View' "$A/native/MuesliNative/Sources/MuesliNativeApp/DictionaryBrowserViews.swift"` prints 5, `grep -c 'static let shared = DictionaryBrowserState()' "$A/native/MuesliNative/Sources/MuesliNativeApp/DictionaryBrowserViews.swift"` prints 1, `grep -c 'func removeCustomWords\|func addTag\|func removeTag' "$A/native/MuesliNative/Sources/MuesliNativeApp/DictionaryBrowserViews.swift"` prints 3, `grep -c '"Search words and replacements"\|"No words match"\|"Clear filters"\|"Existing tags"\|"New tag"' "$A/native/MuesliNative/Sources/MuesliNativeApp/DictionaryBrowserViews.swift"` prints 6, `grep -c 'UserDefaults\|AppStorage\|SceneStorage\|fputs\|print(' "$A/native/MuesliNative/Sources/MuesliNativeApp/DictionaryBrowserViews.swift"` prints 0 and `grep -c '//' "$A/native/MuesliNative/Sources/MuesliNativeApp/DictionaryBrowserViews.swift"` prints 0. The 6 is one line each for the five wordings, with `Clear filters` on two lines: the bar and the empty state.
- [x] T019 Add view hunks 1 to 3 of the Design Contract: the three state lines, the confirmation with its two computed properties and `toggleSelection`, and the new `wordList` body (`$S/MuesliNativeApp/DictionaryView.swift:23,62-63,274-299`). Copy the code blocks as they stand. Verify: `grep -cF '@ObservedObject private var browser = DictionaryBrowserState.shared' "$A/native/MuesliNative/Sources/MuesliNativeApp/DictionaryView.swift"` prints 1, `grep -cF 'controller.removeCustomWords(ids: shownSelection)' "$A/native/MuesliNative/Sources/MuesliNativeApp/DictionaryView.swift"` prints 1, `grep -cF 'ForEach(shown) { word in' "$A/native/MuesliNative/Sources/MuesliNativeApp/DictionaryView.swift"` prints 1, `grep -cF 'controller.addTag($0, toCustomWords: chosen)' "$A/native/MuesliNative/Sources/MuesliNativeApp/DictionaryView.swift"` prints 1, `grep -cF 'guard !selection.isEmpty else { return [] }' "$A/native/MuesliNative/Sources/MuesliNativeApp/DictionaryView.swift"` prints 1 and `grep -cF 'ForEach(appState.config.customWords)' "$A/native/MuesliNative/Sources/MuesliNativeApp/DictionaryView.swift"` prints 0.
- [x] T020 Add view hunks 4 to 6 of the Design Contract: the header with the select-all toggle and the `Tags` column, the add row with its two spacers, its date and the filter reset, and the word row with its three properties, its initializer, its toggle, its tag cell and the kept date and tags (`$S/MuesliNativeApp/DictionaryView.swift:317-335,336-384,440-510`). Copy the code blocks as they stand. The initializer's closure parameter is `@escaping`. Verify: `grep -cF 'private func columnHeader(shown: [CustomWord], chosen: Set<UUID>) -> some View' "$A/native/MuesliNative/Sources/MuesliNativeApp/DictionaryView.swift"` prints 1, `grep -cF 'addedAt: Date()' "$A/native/MuesliNative/Sources/MuesliNativeApp/DictionaryView.swift"` prints 1, `grep -cF 'addedAt: word.addedAt' "$A/native/MuesliNative/Sources/MuesliNativeApp/DictionaryView.swift"` prints 1, `grep -cF 'tags: word.tags' "$A/native/MuesliNative/Sources/MuesliNativeApp/DictionaryView.swift"` prints 2, `grep -cF 'browser.query.clearFilters()' "$A/native/MuesliNative/Sources/MuesliNativeApp/DictionaryView.swift"` prints 2, `grep -cF 'onToggleSelection: @escaping () -> Void' "$A/native/MuesliNative/Sources/MuesliNativeApp/DictionaryView.swift"` prints 1, `grep -cF '.disabled(shown.isEmpty)' "$A/native/MuesliNative/Sources/MuesliNativeApp/DictionaryView.swift"` prints 1 and `git -C "$A" diff -U0 -- native/MuesliNative/Sources/MuesliNativeApp/DictionaryView.swift | grep -c 'ThresholdEditor\|ThresholdSlider\|thresholdRange\|importDictionary\|exportDictionary'` prints 0, so the threshold control of patch 0004 and the file buttons are untouched. Then `git -C "$A" diff --numstat -- native/MuesliNative/Sources/MuesliNativeApp/DictionaryView.swift | cut -f1,2` prints `95` and `9` separated by a tab, the count of the review's scratch build for all six hunks. Another count means a hunk differs from its block: compare before going on.
- [x] T021 Stamp an accepted suggestion with its added date (`$S/MuesliNativeApp/MuesliController.swift:5289`). One line changes and no other. Verify: `grep -cF 'config.customWords.append(suggestion.customWord.stamped(at: Date()))' "$A/native/MuesliNative/Sources/MuesliNativeApp/MuesliController.swift"` prints 1 and `git -C "$A" diff --numstat -- native/MuesliNative/Sources/MuesliNativeApp/MuesliController.swift | cut -f1,2` prints `1` and `1` separated by a tab.
- [x] T022 Run the second new suite against the clone until green (`$A`). Verify: `gate 'DictionaryBrowserTests' "$A"` prints `Test run with 12 tests in 1 suite passed` and then `gate exit=0`. The final review got this result from the code blocks as they stand. When the gate prints an `error:` line in a source file of this phase, compare that file with its code block, repair the copy and run again. When a test of tests 1 to 10 fails, the test differs from its description in the Design Contract: repair the test and keep the values the contract gives.
- [x] T023 Run the phase filter and the guard of phase 011 against the clone and count the warnings (`$A`). Verify: `gate 'CustomWordMetadataTests|DictionaryBrowserTests|CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests|MeetingVocabularyTests' "$A"` prints `Test run with 76 tests in 7 suites passed` and then `gate exit=0`. 76 is the 52 of the baseline plus 24. Then `warn_count MuesliController.swift` prints at most 9 and `warn_count` prints 0 for each of `CustomWordMatcher.swift`, `CustomWordMetadata.swift`, `CustomWordDictionary.swift`, `DictionaryBrowser.swift`, `DictionaryBrowserViews.swift` and `DictionaryView.swift`.
- [x] T024 Save the patch and apply it to the tree (`muesli-app/fork/patches/0014-dictionary-sort-filter-tags.patch`). Verify: `save_patch 0014-dictionary-sort-filter-tags.patch && git apply --directory=muesli-app --reverse --check muesli-app/fork/patches/0014-dictionary-sort-filter-tags.patch && echo applied` prints `applied`.
- [x] T025 Add `CustomWordMetadataTests` and `DictionaryBrowserTests` to the `TEST_FILTERS` array that phase 001 introduced, one suite name per line before the closing `)` (`scripts/fork.sh`). Verify: `grep -c 'CustomWordMetadataTests\|DictionaryBrowserTests' scripts/fork.sh` prints 2 and `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing.
- [x] T026 Add the patch row to the key files table and raise the patch count in the status example (`muesli-app/fork/README.md:33-38,62`). The row says in one sentence each: what the Dictionary screen gains, that an entry may now carry `added_at` and `tags` and that both are optional, that matching is unchanged, and that upstream Muesli and a build without this patch read such an entry and write it back without the two fields. It names the seven source files and the two test files. Verify: `grep -c '0014-dictionary-sort-filter-tags.patch' muesli-app/fork/README.md` prints 1, `grep '0014-dictionary-sort-filter-tags.patch' muesli-app/fork/README.md | grep -c 'added_at'` prints 1 and `grep -c '14 patch(es)' muesli-app/fork/README.md` prints 1.
- [x] T027 Add one sentence to each of two references (`references/cli-capabilities.md:107`, `references/templates-and-vocabulary.md:70`). In the Dictionary part of section 4 of the first: a dictionary file from the app's export can also carry `added_at` and `tags`, and the CLI ignores both. In the paragraph on adding an entry in the second: an entry may carry `added_at`, an ISO 8601 UTC time such as `2026-12-05T16:00:00Z`, and `tags`, a list of labels, and Muesli's Dictionary screen sets both. Verify: `grep -c 'added_at' references/cli-capabilities.md` prints 1 and `grep -c 'added_at' references/templates-and-vocabulary.md` prints 1.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T028 Confirm that the saved patch touches the nine planned files and no other (`muesli-app/fork/patches/0014-dictionary-sort-filter-tags.patch`). Verify: `grep -c '^diff --git' muesli-app/fork/patches/0014-dictionary-sort-filter-tags.patch` prints 9 and `grep '^diff --git' muesli-app/fork/patches/0014-dictionary-sort-filter-tags.patch | grep -c 'Models.swift\|AppState.swift\|DictionaryFileOperations\|TranscribeCommand\|CustomWordDictionaryTests\|CustomWordMatcherTests\|MeetingVocabulary'` prints 0.
- [x] T029 Run the phase suites and the guard suites from the tree (`$T`). Verify: `gate 'CustomWordMetadataTests|DictionaryBrowserTests|CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests'` prints `Test run with 65 tests in 6 suites passed` and then `gate exit=0`. Then `gate 'AppConfigTests|MuesliCLITests|DictionarySuggestionPromptControllerTests|DictionaryCorrectionDetectorTests'` prints the guard result line that T009 wrote into `scratch/baseline.txt`, with the same test count, and then `gate exit=0`.
- [x] T030 Run the whole gate list from the tree, read from `scripts/fork.sh` so a missing suite shows (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints a result line that ends in `passed` and then `gate exit=0`. The planned count is 657 tests in 30 suites, which is the 633 tests in 28 suites that phase 011 plans plus the 24 tests in 2 suites of this phase. A lower count means a suite is missing from `TEST_FILTERS`.
- [x] T031 Prove on a fixture that the skill's export script ignores the new fields, in a temp folder and never on the real config (`scripts/vocabulary.py`). Run `mkdir -p "$TMPDIR/muesli-0014"`, then write the fixture with `printf '%s\n' '{"custom_words":[{"word":"a","replacement":"b","matching_threshold":0.85,"added_at":"2027-01-15T08:00:00Z","tags":["Client"]},{"word":"plain"}]}' > "$TMPDIR/muesli-0014/config.json"`. Verify: `python3 -I scripts/vocabulary.py export --config "$TMPDIR/muesli-0014/config.json" --output "$TMPDIR/muesli-0014/out.json"` prints a line that starts with `wrote 2 entries` and `grep -c 'added_at\|tags' "$TMPDIR/muesli-0014/out.json"` prints 0. Then remove the folder with `rm -r "$TMPDIR/muesli-0014"`. Never pass the script a path under the Muesli support folder and never run it without `--config`.
- [x] T032 Build and check the staged app, which needs no quit of Muesli (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok` and names `fork settings`. The build log is long, so never print it whole.
- [ ] T033 Operator step: install at install point D, which carries patches 0013 and 0014 (`/Applications/Muesli.app`). The operator quits Muesli and runs `bash scripts/fork.sh install`. No agent runs it. Verify: the command prints `Installed. Backups:` and a `To undo:` line. The operator hands over the undo line and the session that closes the phase writes it into `scratch/install-D.txt`. This one install is also the install of phase 011's task T030, so the same line goes into `scratch/install-D.txt` of the phase 011 folder.
- [ ] T034 Operator step: run the user-visible check in the installed app (`/Applications/Muesli.app`). Verify: Open Dictionary. The list shows a search box, a sort menu, three filter menus and a count. The count equals the number of words from before the install. Add a word: it appears at the top under Recently added. Type part of a word in the search box: the list narrows and the count reads `N of M words`. With the whole dictionary shown, type and delete a few letters in the search box and say whether typing stays fluid. Search for a text no word holds: the list shows `No words match` and a `Clear filters` button that brings the list back. Give two words one tag in their rows, pick that tag in the tag menu and see those two words. Select two words, choose Add tag and pick a tag: the popover closes and both rows show the tag. Select two test words, choose Delete and confirm: the question names the count, both are gone and no other word is. Make the window as narrow as it goes and say whether the word and replacement fields stay readable and the filter row stays inside the card. Export the dictionary and see `added_at` and `tags` on the new word in the file. Dictate one sentence with a dictionary word: it is corrected as before. The operator reports what was seen and quotes no dictionary content. The session that closes the phase writes it into `scratch/user-check.txt`.
- [x] T035 Add a dated line for this patch to the timeline (`references/history-and-open-items.md`). Verify: `grep -c '0014' references/history-and-open-items.md` prints 1 or more.
- [x] T036 Validate this folder (`specs/system/010-app-fork-improvements/012-dictionary-ui-sort-filter-tags`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/012-dictionary-ui-sort-filter-tags --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. The validator may print a derived metadata repair line first. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link.
- [ ] T037 Commit and push this phase, only on the operator's go-ahead for this phase (`muesli-app/`, `scripts/fork.sh`, `references/`). Report the gate and build results first and wait. After the go-ahead, stage only what this phase changed: `muesli-app/fork/patches/0014-dictionary-sort-filter-tags.patch`, the files that patch changed under `muesli-app/native`, `muesli-app/fork/README.md`, `scripts/fork.sh`, `references/cli-capabilities.md`, `references/templates-and-vocabulary.md` and `references/history-and-open-items.md`. The packet docs under `specs/personal/` are git-ignored and stay out. Stop if the staged diff holds a name, an email address, a dictionary word of the operator or meeting content. Commit by the repository's commit rules and push. Verify: `git status --short -- muesli-app scripts/fork.sh | wc -l` prints 0, `git log -1 --name-only --format=%s | grep -c '0014-dictionary-sort-filter-tags.patch'` prints 1 and `git status -sb | head -n 1 | grep -c ahead` prints 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`. The implementing agent stops with only the `Operator step` tasks and the commit task open. The commit task closes on the operator's go-ahead for this phase, and the phase closes at install point D
- [ ] No `[B]` blocked tasks remaining
- [ ] Manual verification passed
- [ ] `muesli-app/fork/patches/0014-dictionary-sort-filter-tags.patch` exists and `git apply --directory=muesli-app --reverse --check muesli-app/fork/patches/0014-dictionary-sort-filter-tags.patch` exits 0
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
- [x] CHK-003 [P1] Every earlier patch is saved: `ls muesli-app/fork/patches | wc -l` prints 13 before this phase starts Evidence: 13 patches saved before the phase, ls printed 13.
- [x] CHK-004 [P1] The patches of phases 002 and 011 are in the tree: T003 printed its three expected values Evidence: T003 printed its three expected values.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] The package builds with no new warning in the changed files: after the clone gate of T023, `warn_count <File.swift>` prints at most the count of the pin for each changed source file, which is 9 for `MuesliController.swift` and 0 for every other file this phase changes or creates Evidence: warn_count printed 9 for MuesliController.swift and 0 for each of the six other files.
- [x] CHK-011 [P0] `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing Evidence: bash -n and shellcheck printed nothing, shellcheck exit 0.
- [x] CHK-012 [P1] The patch applies cleanly in reverse: `git apply --directory=muesli-app --reverse --check muesli-app/fork/patches/0014-dictionary-sort-filter-tags.patch` exits 0 Evidence: git apply --reverse --check exited 0.
- [x] CHK-013 [P1] No code comment names a spec path, a phase number or a requirement id, and the patch adds no comment at all: `grep -c 'REQ-\|specs/personal\|ADR-' muesli-app/fork/patches/0014-dictionary-sort-filter-tags.patch` prints 0 and `grep -c '^+.*//' muesli-app/fork/patches/0014-dictionary-sort-filter-tags.patch` prints 0 Evidence: both greps printed 0.
- [x] CHK-014 [P1] The matching code is untouched: `git apply --numstat muesli-app/fork/patches/0014-dictionary-sort-filter-tags.patch | grep -c 'CustomWordMatcher.swift'` prints 1 and that line reads 19 added and 1 removed, all above the matcher Evidence: numstat read 19 and 1.
- [x] CHK-015 [P1] The controller has one changed line: `git apply --numstat muesli-app/fork/patches/0014-dictionary-sort-filter-tags.patch | grep 'MuesliController.swift' | cut -f1,2` prints `1` and `1` separated by a tab Evidence: numstat read 1 and 1.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence
- [x] CHK-021 [P0] `gate 'CustomWordMetadataTests|DictionaryBrowserTests|CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests'` prints a result line that names 65 tests and ends in `passed`, and then `gate exit=0` Evidence: the filter printed 67 tests in 6 suites passed, gate exit=0. The plan said 65 because the suites of patches 0004 held 43 tests where it counted 41, see scratch/baseline.txt. The 24 new tests are included.
- [ ] CHK-022 [P1] The edge cases of `spec.md` each have a test or a recorded manual check in `scratch/user-check.txt`
- [ ] CHK-023 [P1] The user-visible check after install point D is recorded in `scratch/user-check.txt`
- [x] CHK-024 [P1] The tests failed before the change: T010 and T016 each printed a compile error that names their test file and `gate exit=1` Evidence: T010 and T016 printed compile errors that name both test files and gate exit=1.
- [x] CHK-025 [P1] No existing test changed: `grep '^diff --git' muesli-app/fork/patches/0014-dictionary-sort-filter-tags.patch | grep -c 'Tests/MuesliTests'` prints 2 and both are new files, `CustomWordMetadataTests.swift` and `DictionaryBrowserTests.swift` Evidence: printed 2, both new files.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No dictionary word, replacement or tag reaches a log: `grep -c '^+.*\(fputs\|print(\|Logger\|NSLog\)' muesli-app/fork/patches/0014-dictionary-sort-filter-tags.patch` prints 0 Evidence: printed 0.
- [x] CHK-031 [P0] No setting is added besides the two entry fields: `grep -c '^+.*\(UserDefaults\|AppStorage\|SceneStorage\)' muesli-app/fork/patches/0014-dictionary-sort-filter-tags.patch` prints 0 and `grep -c 'Models.swift' muesli-app/fork/patches/0014-dictionary-sort-filter-tags.patch` prints 0 Evidence: printed 0 and 0.
- [x] CHK-032 [P0] No test reads the Muesli support folder: `grep -c '^+.*\(Application Support\|supportDirectoryURL\|NSHomeDirectory\)' muesli-app/fork/patches/0014-dictionary-sort-filter-tags.patch` prints 0 Evidence: printed 0.
- [x] CHK-033 [P1] N/A for auth: the phase adds no network call and no credential. `grep -c '^+.*\(URLSession\|URLRequest\)' muesli-app/fork/patches/0014-dictionary-sort-filter-tags.patch` prints 0 Evidence: printed 0.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md`, `plan.md` and `tasks.md` name the same patch file: `grep -l '0014-dictionary-sort-filter-tags.patch' specs/system/010-app-fork-improvements/012-dictionary-ui-sort-filter-tags/spec.md specs/system/010-app-fork-improvements/012-dictionary-ui-sort-filter-tags/plan.md specs/system/010-app-fork-improvements/012-dictionary-ui-sort-filter-tags/tasks.md | wc -l` prints 3 Evidence: printed 3.
- [x] CHK-041 [P1] `muesli-app/fork/README.md` lists the patch and says that upstream drops the two fields: `grep '0014-dictionary-sort-filter-tags.patch' muesli-app/fork/README.md | grep -c 'added_at'` prints 1 Evidence: printed 1.
- [x] CHK-042 [P1] The two references carry their sentence: `grep -c 'added_at' references/cli-capabilities.md` prints 1 and `grep -c 'added_at' references/templates-and-vocabulary.md` prints 1 Evidence: printed 1 and 1.
- [x] CHK-043 [P2] `references/history-and-open-items.md` holds the dated timeline line Evidence: the 2026-12-06 row names patch 0014.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes live in `specs/system/010-app-fork-improvements/012-dictionary-ui-sort-filter-tags/scratch/` only Evidence: notes live in scratch/ of this folder.
- [x] CHK-051 [P1] The authoring clone and the fixture of T031 stay outside the repository: `git status --short | grep -c 'author\|muesli-0014'` prints 0 Evidence: printed 0.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 9 | 0/9 |
| P1 Items | 16 | 0/16 |
| P2 Items | 1 | 0/1 |

**Verification Date**: 2026-12-05
<!-- /ANCHOR:summary -->

---
