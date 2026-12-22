---
title: "Implementation Plan: Phase 2: dictionary-threshold-import-diagnostics"
description: "Make the model's threshold range the single source and point the view at it."
trigger_phrases:
  - "dictionary threshold import diagnostics plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 2: dictionary-threshold-import-diagnostics

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6 toolchain on macOS, SwiftPM package `transcriber-app/native/TranscriberNative`, bash for `scripts/fork.sh` |
| **Framework** | SwiftUI for the popover, Foundation `JSONDecoder` for the codec |
| **Storage** | None beyond the existing `custom_words` array in the app config |
| **Testing** | Swift Testing suites in `TranscriberTests`, run with `swift test --filter 'CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests'` |

### Overview
Make the model's threshold range the single source and point the view at it. Give the codec error cases that name the cause and let it count the thresholds it adjusted. Prove each with a unit test and one import in the installed app.

### Patch
- **File**: `transcriber-app/fork/patches/0004-dictionary-threshold-and-import-diagnostics.patch`
- **Size estimate**: S to M, about 50 source lines and 60 test lines in 4 source files
- **Applies after**: every patch with a lower number. It is saved in the authoring clone on top of them.
- **Patch 0001**: Not applicable. This phase touches neither `TranscriberController.swift` nor `Models.swift`. `DictionaryFileOperations.swift` holds an extension of `TranscriberController` in its own file.

### Unknowns
- None.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] `ls transcriber-app/fork/patches | wc -l` prints 3, so every earlier patch is saved
- [ ] The anchor checks in `tasks.md` Phase 1 print the lines this plan quotes
- [ ] `git status --short -- transcriber-app scripts/fork.sh` shows only changes that earlier phases of this packet made

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `gate 'CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests'` exits 0 and its last lines say `passed`
- [ ] `bash scripts/fork.sh build` ends with a line that starts with `ok` and names `fork settings`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Single source constant

### Key Components
- **`CustomWord.thresholdRange`**: The one range. Without it the view and the model each write their own numbers, which is today's bug.
- **`CustomWordDictionaryCodec`**: Decodes with specific errors and reports the adjusted count.
- **`TranscriberController.importDictionary`**: Builds the message the user reads.

### Data Flow
The view reads the range from the model. An import reads the file, the codec decodes it and counts raw thresholds outside the range, the merge runs as today and the message adds the count.
### Design Contract

Added by the final review of 2026-12-05, so the implementation needs no guesswork. The names and the wording below are binding.

- **Range.** `public static let thresholdRange: ClosedRange<Double> = 0.70...0.95` on `CustomWord`. `clampedThreshold` reads its bounds from it. The view declares `private static let bounds = CustomWord.thresholdRange` and builds the end label from `CustomWord.thresholdRange.upperBound`, so no `0.99` and no `99%` stays in `DictionaryView.swift`.
- **Why a raw read is needed.** `CustomWord.init(from:)` clamps at `CustomWordMatcher.swift:30`, so after a normal decode the raw threshold is gone. The count is therefore taken from the raw JSON before the words are decoded.
- **Result type.** `public struct DecodeResult: Equatable, Sendable` inside `CustomWordDictionaryCodec`, with `public let words: [CustomWord]`, `public let adjustedThresholdCount: Int` and a public memberwise initializer.
- **Entry point.** `public static func decodeReportingAdjustments(_ data: Data) throws -> DecodeResult`. `decode(_:)` keeps its signature and returns `try decodeReportingAdjustments(data).words`, so `TranscribeCommand.swift:451` is untouched.
- **Algorithm.**
  1. Parse with `JSONSerialization.jsonObject(with:options:)` and `.fragmentsAllowed`. A failure throws `Error.notJSON`.
  2. The entries are the top-level array, or the array under the key `custom_words` of a top-level object. Anything else throws `Error.invalidFormat`.
  3. For each entry at zero-based index i: it must be an object, else `invalidEntry(index: i, field: "entry")`. `word` must be a string, else `invalidEntry(index: i, field: "word")`. `replacement`, when present and not null, must be a string, else field `replacement`. `matching_threshold`, when present, must be a number, else field `matching_threshold`. A number outside `CustomWord.thresholdRange` adds 1 to the count. The bounds 0.70 and 0.95 are inside the range.
  4. Decode the words with the two existing `JSONDecoder` paths. If both fail, throw `Error.invalidFormat`.
- **Error text.** `notJSON` reads `The file is not valid JSON.` `invalidFormat` keeps `The file is not a valid Skilled Transcriber dictionary.` `invalidEntry` reads `Entry <i + 1> has a missing or invalid <field>.` The number in the text is one-based.
- **Import message.** The `read` parameter of `importDictionary` becomes `@escaping @Sendable (URL) throws -> CustomWordDictionaryCodec.DecodeResult`, with the default `{ try CustomWordDictionaryCodec.decodeReportingAdjustments(Data(contentsOf: $0)) }`. When `adjustedThresholdCount` is above 0, append ` Adjusted <n> thresholds to the 70% to 95% range.` to whichever of the three success messages is set. One count, never one line per entry.
- **Tests.**
  - `thresholdRangeIsSeventyToNinetyFive` in `CustomWordMatcherTests.swift`: the bounds are 0.70 and 0.95, and `CustomWord(word: "x", replacement: nil, matchingThreshold: 0.99).matchingThreshold` is 0.95.
  - `decodeReportsNotJSON`: the bytes of `not json` throw `.notJSON`.
  - `decodeReportsWrongShape`: `{"a":1}` throws `.invalidFormat`.
  - `decodeReportsEntryIndex`: `[{"word":"a"},{"replacement":"b"}]` throws `.invalidEntry(index: 1, field: "word")` and the error text holds `Entry 2`.
  - `decodeCountsOnlyThresholdsOutsideRange`: four entries with the thresholds 0.70, 0.95, 0.99 and 0.5 give `adjustedThresholdCount == 2` and the stored thresholds 0.70, 0.95, 0.95 and 0.70.
  - `importReportsAdjustedThresholds` in `DictionaryFileOperationsTests.swift`: an injected `read` that returns one new word with a count of 1 ends in a message that holds `Adjusted 1`.

<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `CustomWord.clampedThreshold` | Producer of the stored value | update to use the range | Test `thresholdRangeIsSeventyToNinetyFive` |
| `ThresholdEditor` in `DictionaryView.swift` | Consumer that shows the range | update | `grep -c '0.99' $S/TranscriberApp/DictionaryView.swift` prints 0 |
| `TranscribeCommand.swift:451` | Consumer of `decode` | unchanged | The build compiles it |
| `DictionaryFileOperationsTests` | Consumer of the `read` closure | update | The suite passes |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup rebuilds the authoring clone and re-reads `DictionaryView.swift:518` and `CustomWordMatcher.swift:45`. Implementation edits the model, the view, the codec and the import operation, then saves patch 0004. Verification runs the three dictionary suites and `bash scripts/fork.sh build`, then install point A.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The one command is `gate 'CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests'`. It must exit 0 and end with a `passed` line. `gate` is defined in the `tasks.md` notation block and runs the same sync and `swift test` call as `run_tests` in `scripts/fork.sh`.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Range, error cases and adjusted count in `CustomWordMatcherTests` and `CustomWordDictionaryTests` | Swift Testing |
| Integration | Import message in `DictionaryFileOperationsTests` | Swift Testing |
| Manual | Threshold popover and two imports after install point A | Skilled Transcriber |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Swift toolchain and `swift test` | External | Green | No test can run and the phase stops |
| Network access to `github.com/the upstream project` for the authoring clone | External | Green | The patch cannot be saved with upstream blob ids |
| "Apple Development" signing identity for `fork.sh build` | Internal | Green | The build refuses with exit 2 |
| Skilled Transcriber closed for `fork.sh install` | Internal | Operator step | The install refuses with exit 2 and the user-visible check waits |

<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: An import of a file that worked before now fails, or the slider cannot reach a value the operator used.
- **Procedure**: Run `git apply --directory=transcriber-app --reverse transcriber-app/fork/patches/0004-dictionary-threshold-and-import-diagnostics.patch`, delete that patch file, remove this phase's entries from the test filter list in `scripts/fork.sh` and its row in `transcriber-app/fork/README.md`. Then run `bash scripts/fork.sh build`. If the patch was already installed, the operator quits Skilled Transcriber and the session runs the undo line that `fork.sh install` printed, which restores the dated app backup from `~/Library/Application Support/transcriber-fork/backups/` and the dated config backup. A fresh `bash scripts/fork.sh install` of the rebuilt app is the other route. No later phase touches these files.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Phase 001 | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Install point A and phase 003 |
<!-- /ANCHOR:phase-deps -->

---
