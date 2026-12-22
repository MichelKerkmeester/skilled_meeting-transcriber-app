---
title: "Implementation Plan: Phase 11: meeting-custom-words"
description: "Apply the personal dictionary to the formatted meeting transcript and to live caption lines after all stitching, and give a Whisper meeting model a small vocabulary prompt."
trigger_phrases:
  - "meeting custom words plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 11: meeting-custom-words

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6 toolchain on macOS, SwiftPM package `transcriber-app/native/TranscriberNative`, bash for `scripts/fork.sh` |
| **Framework** | `CustomWordMatcher` from `TranscriberCore`, a Swift task-local, WhisperKit `DecodingOptions` at the pinned revision |
| **Storage** | None new. The saved transcript column holds the replaced text. Checkpoints keep the engine's text |
| **Testing** | Swift Testing suites in `TranscriberTests`, run with `swift test --filter 'MeetingVocabularyTests\|TranscriptReconcilerTests\|MeetingRecordingTranscriberTests'` |

### Overview
One new fork file holds all logic as pure functions. The three places that save a meeting transcript call it once each on their final string, after stitching and speaker formatting. The live caption callback builds its display line with it and leaves the stored checkpoints alone. The transcription coordinator binds the dictionary's spellings to a task-local around its two meeting routes, and the Whisper backend turns them into at most 32 prompt tokens. Parakeet boosting is recorded and not built.

### Patch
- **File**: `transcriber-app/fork/patches/0013-meeting-custom-words.patch`
- **Size estimate**: L by the parent's scale, about 100 source lines and 170 test lines in 5 changed source files, 1 new source file and 1 new test file
- **Applies after**: every patch with a lower number. It is saved in the authoring clone on top of them.
- **Patch 0001**: `TranscriberController.swift` is shared with patches 0001, 0003 and 0007. The four hunks of this phase sit near lines 7149, 7193, 9000 and 9072, away from every hunk of those patches. `Models.swift` gets no hunk.

### Unknowns
- Whether the Whisper prompt improves the operator's terms. INFERRED from the reference app and not measured.
- Whether the task-local reaches `WhisperKitTranscriber.transcribe` through the model gate. Confirmed by reading in the final review of 2026-12-05: `InferenceGate.withReservation` awaits its operation in the caller's task (`Qwen3PostProcessor.swift:237-253`), and `route`, `routePrepared` and `transcribeWithWhisperKit` start no new task before the backend call (`TranscriptionRuntime.swift:2008-2040,2057-2062,2125-2132`). The test at the route level confirms the binding. The backend read needs a loaded model and is not run.
- The test counts of the guard suites. Resolved by the final review of 2026-12-05, which listed the tests of the built test bundle: 16 in each stitching suite, 32 in the formatter suite, 25 in `CustomWordMatcherTests.swift` before patch 0004 and 56 in `TranscriptionRuntimeTests.swift`. A gate filter matches a file name as well as a suite name, which is how `CustomWordMatcherTests` and `TranscriptionRuntimeTests` select their 2 and 8 suites.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] `ls transcriber-app/fork/patches | wc -l` prints 12, so every earlier patch is saved
- [ ] `grep -c 'thresholdRange' transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift` prints 1 or more, so patch 0004 of phase 002 is in the tree
- [ ] `grep -c 'rotationPending' transcriber-app/native/TranscriberNative/Sources/TranscriberApp/StreamingVadController.swift` prints 1 or more, so patch 0011 of phase 009 is in the tree
- [ ] The anchor checks in `tasks.md` Phase 1 print the lines this plan quotes
- [ ] `git status --short -- transcriber-app scripts/fork.sh` prints nothing, because every earlier phase is committed

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `gate 'MeetingVocabularyTests|TranscriptReconcilerTests|MeetingRecordingTranscriberTests'` exits 0 and its result line names 43 tests and says `passed`
- [ ] `bash scripts/fork.sh build` ends with a line that starts with `ok` and names `fork settings`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Post-processing at the last string, with a task-local for the decoder hint

### Key Components
- **`MeetingVocabulary.apply`**: Without it the matcher would run on the whole transcript and eat line breaks, timestamps and speaker labels.
- **`MeetingVocabulary.applyOffMain`**: Without it the re-transcription task, which runs on the main actor, would hold the interface still while a long transcript is replaced.
- **`MeetingVocabulary.liveLine`**: Without it the live captions keep the engine's spelling while the saved transcript shows the corrected one.
- **`MeetingVocabulary.activeHintTerms`**: Without it the hint would need a parameter through three function signatures that upstream rewrites, or dictation would get it too.
- **`MeetingVocabulary.promptTokens`**: Without it a long dictionary would fill the decoder context or cut a term in half.

### Data Flow
Audio chunks are transcribed without the dictionary, as today. Reconciliation and the overlap match read that text. The formatter writes one line per speaker turn. `apply` then replaces inside each line's text and the result is what the summary reads and the store keeps. During the meeting each transcribed chunk is checkpointed as the engine wrote it and shown through `liveLine`. When the meeting model is a Whisper model, each meeting decode also carries the hint tokens.

### Design Contract

Written with the plan on 2026-12-05 by the rules of the final review, so the implementation needs no guesswork. The names and the wording below are binding. Every expected value in the tests was produced by a scratch run of the pinned `CustomWordMatcher.swift` with a prototype of these functions, outside the repository. Test 3 and test 11 are the exceptions: they need the app module and were checked by reading.

The final review of 2026-12-05 built this contract once more in a scratch folder outside the repository. A scratch program ran the pure functions against the pinned matcher and got every value of tests 1, 2 and 4 to 10. A scratch copy of the app sources with every hook below passed a full type check of the app module with the build's own compiler flags, with no warning in the new file and the pin's 9 and 6 warnings in `TranscriberController.swift` and `MeetingSession.swift`. The eleven tests passed a type check against that module. Tests 3 and 11 were not run, because that needs a link of the whole test bundle.

- **Comments.** The patch adds no code comment except the two attribution lines above `promptTokens`. Several acceptance checks count words in the patch, and a comment would move those counts.
- **New file.** `$S/TranscriberApp/MeetingVocabulary.swift` with `import Foundation` and `import TranscriberCore`. It declares `enum MeetingVocabulary`, internal, with the members below and nothing else.
- **Result type.** `struct Replacement: Equatable, Sendable` with `let text: String` and `let changedLineCount: Int`.
- **Constants.** `static let hintTokenBudget = 32` and `static let hintTermLimit = 256`.
- **Task-local.** `@TaskLocal static var activeHintTerms: [String] = []`.
- **Prefix.** `static func splitSpeakerPrefix(_ line: Substring) -> (prefix: Substring, body: Substring)`. The prefix is the match of the regular expression `^\[[0-9]{2}:[0-9]{2}(:[0-9]{2})?\] [^:]{1,40}: ` at the start of the line, found with `line.range(of: #"^\[[0-9]{2}:[0-9]{2}(:[0-9]{2})?\] [^:]{1,40}: "#, options: .regularExpression)`. With a match `range` the function returns `(line[range], line[range.upperBound...])`. Without a match it returns `(line.prefix(0), line)`, so the prefix is empty and the body is the whole line. The `^` binds to the start of the `Substring`, also when it is a slice of a longer string, which the review's scratch run confirmed. The pattern covers `You`, `Others`, `Speaker 1`, `Local speaker 2`, `Multiple speakers` and `Unknown speaker`, which are the labels `TranscriptFormatter.swift:28-55` and `AudioFileImportController.swift:449` know.
- **Replacement.** `static func apply(to text: String, customWords: [CustomWord]) -> Replacement`.
  1. When `text` or `customWords` is empty, return `Replacement(text: text, changedLineCount: 0)`.
  2. Split with `text.split(separator: "\n", omittingEmptySubsequences: false)`.
  3. For each line take `splitSpeakerPrefix`, run `CustomWordMatcher.apply(text: String(body), customWords: customWords)` and count the line when the result differs from the body. The new line is the prefix plus the result.
  4. Join with `"\n"`.
- **Replacement off the main actor.** `static func applyOffMain(to text: String, customWords: [CustomWord]) async -> Replacement` returns `await Task.detached(priority: .userInitiated) { apply(to: text, customWords: customWords) }.value`. The re-transcription hook uses it, because that task is `@MainActor` (`TranscriberController.swift:7104`). The live meeting hook and the import hook call `apply` directly: `MeetingSession.stop` and `AudioFileImportController.importAudioFile` are nonisolated `async` functions and already run off the main actor. The cost is about 0.5 microseconds per word and dictionary entry in an optimized build, so 37,500 words against 101 entries took 2.0 seconds in the review's scratch run.
- **Live line.** `static func liveLine(timestampLabel: String, speaker: String, text: String, customWords: [CustomWord]) -> String` returns `"[\(timestampLabel)] \(speaker): "` followed by `apply(to: text, customWords: customWords).text`.
- **Hint terms.** `static func hintTerms(from customWords: [CustomWord]) -> [String]`. For each entry in order take `targetWord`, trim whitespace and newlines, skip an empty result and skip a term whose lowercased form was seen before. Stop at `hintTermLimit` terms.
- **Prompt tokens.** `static func promptTokens(for terms: [String], specialTokenBegin: Int, budget: Int = hintTokenBudget, encode: (String) -> [Int]) -> [Int]`. A budget of 0 or less returns an empty array. For each of the first `hintTermLimit` terms: stop when the count equals the budget, encode a space plus the term, drop every token at or above `specialTokenBegin`, skip the term when nothing is left or when it does not fit in the rest of the budget, else append its tokens. A term is never cut. This follows the function `tokens(for:tokenize:specialTokenBegin:tokenBudget:)` of Meeting Transcriber, MIT licence, Copyright (c) 2025 pasrom. The MIT licence asks that its copyright line travels with the code, so exactly these two comment lines stand directly above the function, and they are the only comment in the file:

  ```swift
      // Follows tokens(for:tokenize:specialTokenBegin:tokenBudget:) in WhisperVocabularyPrompt.swift of
      // Meeting Transcriber, github.com/pasrom/meeting-transcriber. MIT License, Copyright (c) 2025 pasrom.
  ```
- **Hook, live meeting.** In `MeetingSession.swift:1025` the constant `rawTranscript` of the `TranscriptFormatter.merge` call is renamed to `stitchedTranscript`. Right after the call's closing parenthesis at line 1031 come three lines: `let vocabulary = MeetingVocabulary.apply(to: stitchedTranscript, customWords: config.customWords)`, `let rawTranscript = vocabulary.text` and `fputs("[meeting] custom words changed \(vocabulary.changedLineCount) transcript lines\n", stderr)`. Nothing above line 1025 changes, so `TranscriptReconciler.reconcile` and the formatter get the segments they get today. Every later use of `rawTranscript` reads the replaced text.
- **Hook, re-transcription.** `TranscriberController.swift:7193` becomes `rawTranscript = await MeetingVocabulary.applyOffMain(to: diarization.transcript, customWords: snapshot.customWords).text`. The line stands inside `Task { @MainActor`, so the `await` is what keeps the replacement off the main actor.
- **Hook, import.** In `AudioFileImportController.swift`, after the closing brace of the diarization block at line 215 and before the cancellation check at line 217: `diarizedTranscript = MeetingVocabulary.apply(to: diarizedTranscript, customWords: config.customWords).text`.
- **Hook, live captions.** `TranscriberController.swift:9072` becomes `let lines = entries.map { MeetingVocabulary.liveLine(timestampLabel: $0.timestampLabel, speaker: $0.speaker, text: $0.text, customWords: self.config.customWords) }`. The checkpoint entries at lines 9045-9062 and the store call at line 9066 get no change, so the store keeps the engine's text. The partial lines at 9082-9105 get no change. This line runs on the main actor, inside the `Task { @MainActor` of the callback, and it stays there because it appends to interface state in arrival order. One chunk is one short text: the review's scratch run took 0.7 milliseconds for 15 words, 2.8 for 60 and 7.1 for 150 against 101 entries, which is under one frame.
- **Hint state.** In `TranscriptionRuntime.swift`, after the closing brace of `setNemotron35PromptId` at line 483: `private var meetingVocabularyTerms: [String] = []` and `func setMeetingVocabularyTerms(_ terms: [String]) { meetingVocabularyTerms = terms }`.
- **Hint binding.** In `transcribeMeeting` at line 1568 and in `transcribeMeetingChunk` at line 1640 the expression `try await route(` and its arguments are wrapped: `try await MeetingVocabulary.$activeHintTerms.withValue(meetingVocabularyTerms) { try await route(` with the same arguments and a closing brace after the call. `cleanMeetingTranscript` stays the outer call. The inner argument lines keep their text. The two comments at lines 1567 and 1626 stay word for word. Both closures need no `self.`, and the value is written `meetingVocabularyTerms` without `self.`, because a task checks that spelling. In `transcribeMeeting` the result is the shape below. `transcribeMeetingChunk` gets the same two changed lines behind its `return`:

  ```swift
          cleanMeetingTranscript(try await MeetingVocabulary.$activeHintTerms.withValue(meetingVocabularyTerms) { try await route(
              url: url,
              backend: backend,
              cohereLanguage: cohereLanguage,
              bodhanLanguage: bodhanLanguage,
              bodhanOutputMode: bodhanOutputMode,
              whisperLanguage: whisperLanguage,
              qwen3AsrLanguage: qwen3AsrLanguage,
              parakeetLanguage: parakeetLanguage,
              appleSpeechLanguage: appleSpeechLanguage
          ) })
  ```
- **Hint setters.** One line each. In `startMeetingCapture`, directly above the line `try await transcriptionCoordinator.preloadRequired(` whose arguments hold `meetingHelperTrigger: .meetingStart`, near `TranscriberController.swift:9000`: `await transcriptionCoordinator.setMeetingVocabularyTerms(MeetingVocabulary.hintTerms(from: config.customWords))`. Every live meeting and every resumed meeting starts through this function (`TranscriberController.swift:8397,8553`). After `TranscriberController.swift:7149`, the same call with `self.transcriptionCoordinator` and `snapshot.customWords`. After `AudioFileImportController.swift:171`, the same call with `config.customWords`.
- **Whisper backend.** In `WhisperCppBackend.swift:131` the `let decodeOptions` becomes `var decodeOptions`. Directly below it come these four lines, before the `whisperKit.transcribe` call:

  ```swift
          if let tokenizer = whisperKit.tokenizer {
              let hint = MeetingVocabulary.promptTokens(for: MeetingVocabulary.activeHintTerms, specialTokenBegin: tokenizer.specialTokens.specialTokenBegin, encode: { tokenizer.encode(text: $0) })
              if !hint.isEmpty { decodeOptions.promptTokens = hint }
          }
  ```

  `WhisperKit.tokenizer` is an optional `WhisperTokenizer` (`WhisperKit.swift:28` of the package), and `specialTokens.specialTokenBegin` and `encode(text:)` are members of that protocol (`Models.swift:1116,1153`). `makeDecodeOptions`, `transcribePreview` and every other backend get no change. This is the only read of `MeetingVocabulary.activeHintTerms` in the sources, which is the engine gate.
- **Not built.** No call into FluidAudio's `VocabularyBoostingSession`. `decision-record.md` ADR-003 holds the verdict.
- **Tests.** One new file `$T/MeetingVocabularyTests.swift` with `import Testing`, `import Foundation`, `import TranscriberCore` and `@testable import TranscriberApp`. It holds one suite, `@Suite("Meeting vocabulary") struct MeetingVocabularyTests`. `caivex` below is `[CustomWord(word: "Caivex", replacement: "Caivex")]`. `labels` is `[CustomWord(word: "Speaker", replacement: "Spreker"), CustomWord(word: "You", replacement: "Jij")]`. Both are `let` properties of the suite. The result type is written `MeetingVocabulary.Replacement` in the tests. Above the suite the file declares the helper that test 11 uses:

  ```swift
  private actor HintTrace {
      private(set) var seen: [String: [String]] = [:]
      func record(_ name: String, _ terms: [String]) { seen[name] = terms }
  }
  ```
  1. `lineBreakAndTimestampSurviveLineEndMatch`: `apply` on `"[10:00:05] Speaker 1: we talked to caivex\n[10:00:09] You: yes"` with `caivex` equals `Replacement(text: "[10:00:05] Speaker 1: we talked to Caivex\n[10:00:09] You: yes", changedLineCount: 1)`. The plain matcher on the same string returns `[10:00:05] Speaker 1: we talked to Caivex] You: yes`, which is why the function works line by line.
  2. `speakerLabelIsNeverReplaced`: `apply` on `"[10:00:05] Speaker 1: the speaker said you\n[10:00:09] You: fine"` with `labels` gives the text `"[10:00:05] Speaker 1: the Spreker said Jij\n[10:00:09] You: fine"` and a count of 1. Then for each of the lines `[10:00:05] Local speaker 2: hi`, `[10:00] Others: hi`, `[10:00:05] Multiple speakers: hi` and `[10:00:05] Unknown speaker: x`, `splitSpeakerPrefix` returns the body `hi` or `x`. For `plain you text` it returns an empty prefix. The function takes a `Substring`, so a test passes `Substring(line)` and compares `String(result.body)`.
  3. `phraseAcrossConsolidatedSegmentsMatches`: `TranscriptFormatter.merge(micSegments: [], systemSegments: [SpeechSegment(start: 0, end: 1, text: "we use Skilled Transcriber"), SpeechSegment(start: 1.5, end: 2.5, text: "native every day")], meetingStart: Date(timeIntervalSince1970: 0))` gives one line. `apply` on it with `[CustomWord(word: "Skilled Transcriber native", replacement: "Skilled Transcriber Native")]` gives a text that ends in `Others: we use Skilled Transcriber Native every day` and a count of 1. `apply` on `"we use Skilled Transcriber"` alone and on `"native every day"` alone gives a count of 0, which is why the replacement runs after the formatter.
  4. `plainTextWithoutPrefixIsReplaced`, an `async` test: `apply` on `"we talked to caivex"` with `caivex` equals `Replacement(text: "we talked to Caivex", changedLineCount: 1)`, and `await MeetingVocabulary.applyOffMain(to:customWords:)` with the same arguments equals the same value.
  5. `noMatchLeavesTextByteIdentical`: with `caivex`, the string `"[10:00:05] You: a  b \n\n[10:00:09] Others: c\n"` comes back equal with a count of 0. The string of test 1 with an empty dictionary comes back equal with a count of 0. An empty string with `caivex` comes back empty with a count of 0.
  6. `entryThresholdDecidesFuzzyMatches`: on `"[10:00:05] You: talk to Kvex tomorrow"`, the entry `CustomWord(word: "Caivex", replacement: "Caivex", matchingThreshold: CustomWord.thresholdRange.lowerBound)` gives `"[10:00:05] You: talk to Caivex tomorrow"`, and the same entry with `CustomWord.thresholdRange.upperBound` gives a count of 0. The similarity of the pair is 0.75. This test reads the constant that patch 0004 adds.
  7. `splitWordIsNotJoined`: on `"[10:00:05] You: we use mues li daily"`, the entry `CustomWord(word: "Skilled Transcriber", replacement: "Skilled Transcriber", matchingThreshold: CustomWord.thresholdRange.upperBound)` gives the same text and a count of 0. Joining a split word is not this phase's job. Patch 0011 keeps words whole at chunk cuts.
  8. `liveLineKeepsLabelAndReplacesText`: `liveLine(timestampLabel: "10:00:05", speaker: "You", text: "you said caivex", customWords: labels + caivex)` equals `"[10:00:05] You: Jij said Caivex"`.
  9. `hintTermsUseTargetSpellingOnceInOrder`: the entries `("caivecks", "Caivex")`, `("Caivex", nil)`, `(" ", nil)` and `("Skilled Transcriber", " Skilled Transcriber ")` give `["Caivex", "Skilled Transcriber"]`.
  10. `promptTokensKeepWholeTermsWithinBudget`: the encoder `{ [50258] + $0.unicodeScalars.map { Int($0.value) } + [50257] }` with `specialTokenBegin: 50257`. The terms `["ab", "cdefg", "hi"]` with a budget of 6 give `[32, 97, 98, 32, 104, 105]`. A budget of 0 gives an empty array. The default budget gives 12 tokens.
  11. `meetingChunksCarryTheHintAndDictationDoesNot`: the hint terms set on the coordinator are seen inside the route of both meeting functions and not inside the route of dictation. The `infer` closure of the coordinator's test hook runs inside `route`, behind the model gate, which is where the Whisper backend is called. The test body is the block below. It follows `selfPreparingFileRouting` in `TranscriptionRuntimeTests.swift:87-96`.

  ```swift
      @Test("meeting routes carry the hint and dictation does not")
      func meetingChunksCarryTheHintAndDictationDoesNot() async throws {
          let coordinator = TranscriptionCoordinator(), trace = HintTrace()
          await coordinator.testingInstallASR(prepare: { _ in }, infer: { _, url in
              await trace.record(url.lastPathComponent, MeetingVocabulary.activeHintTerms)
              return .init(text: "ok", segments: [])
          })
          await coordinator.setMeetingVocabularyTerms(["Caivex"])
          _ = try await coordinator.transcribeMeetingChunk(at: URL(fileURLWithPath: "/chunk.wav"), backend: .whisperSmall)
          _ = try await coordinator.transcribeMeeting(at: URL(fileURLWithPath: "/meeting.wav"), backend: .whisperSmall)
          _ = try await coordinator.transcribeDictation(at: URL(fileURLWithPath: "/dictation.wav"), backend: .whisperSmall)
          let seen = await trace.seen
          #expect(seen["chunk.wav"] == ["Caivex"])
          #expect(seen["meeting.wav"] == ["Caivex"])
          #expect(seen["dictation.wav"] == [])
      }
  ```
- **What the tests do not prove.** That `WhisperKitTranscriber.transcribe` sets the tokens with a real model, that Whisper spells a term better with the prompt and that the three hooks pass the right string. The hooks are one line each and are checked by `grep` in the tasks and by the operator's check after install. The review's type check shows that the hooks compile as written here. It does not show what they do with a real meeting.

<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `MeetingSession.swift:1025-1031` | Producer of the saved transcript of a live meeting | update | `grep` in the task and the operator's check |
| `TranscriberController.swift:7193` | Producer of the saved transcript of a re-transcription, on the main actor | update, through `applyOffMain` | `grep` in the task and test `plainTextWithoutPrefixIsReplaced` |
| `AudioFileImportController.swift:195-215` | Producer of the saved transcript of an audio import | update | `grep` in the task |
| `TranscriberController.swift:9072` | Producer of the live caption lines, on the main actor | update, one short text per chunk | Test `liveLineKeepsLabelAndReplacesText` |
| `TranscriberController.swift:9045-9066` | Producer of the stored checkpoints | unchanged | The task checks that the hunk holds no checkpoint line |
| `TranscriptionRuntime.swift:1556-1579,1615-1651` | The two meeting routes | update, binding only | Test `meetingChunksCarryTheHintAndDictationDoesNot` and `TranscriptionRuntimeTests` |
| `TranscriptionRuntime.swift:1504-1554` | Dictation finalizer that already applies the dictionary | unchanged | `TranscriptionRuntimeTests` |
| `WhisperCppBackend.swift:117-139` | Whisper file decode for dictation and meetings | update | Read in review. No model in the tests |
| `WhisperCppBackend.swift:148-165` | Whisper preview decode for buffered live captions | unchanged | The preview text is replaced by the chunk text |
| `TranscriptReconciler.reconcile` and `MeetingRecordingTranscriber.removingOverlap` | Consumers that compare chunk texts | unchanged | `TranscriptReconcilerTests` and `MeetingRecordingTranscriberTests` in the gate list |
| `MeetingResumePolicy.combinedResumeTranscript` at `TranscriberController.swift:10097` | Consumer that joins a prior transcript with a new one | unchanged | Both parts are already replaced when they meet |
| `TranscriberCLI/TranscribeCommand.swift:338-339` | Same-class site, the CLI applies the dictionary to a plain transcript | unchanged | It has its own flag and no speaker lines |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup rebuilds the authoring clone, confirms patches 0004 and 0011, reads each anchor and adds the test file `MeetingVocabularyTests.swift`, which does not compile yet. Implementation creates `MeetingVocabulary.swift`, adds the hooks and saves patch 0013. Verification runs `MeetingVocabularyTests` with the two stitching suites and `bash scripts/fork.sh build`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The one command is `gate 'MeetingVocabularyTests|TranscriptReconcilerTests|MeetingRecordingTranscriberTests'`. It must exit 0 and end with a `passed` line that names 43 tests. `gate` is defined in the `tasks.md` notation block and runs the same sync and `swift test` call as `run_tests` in `scripts/fork.sh`.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | The eleven tests of the Design Contract in `MeetingVocabularyTests` | Swift Testing with plain strings, a fake encoder and the coordinator's test hook |
| Fail first | The test file is added before the source file, so the clone gate ends in a compile error that names `MeetingVocabulary` | `gate` on the clone |
| Regression | `TranscriptReconcilerTests` and `MeetingRecordingTranscriberTests` in the gate list, to show stitching is untouched. `CustomWordMatcherTests`, `TranscriptFormatterTests` and `TranscriptionRuntimeTests` in the baseline and the clone gate | Swift Testing |
| Manual | One recorded meeting with a dictionary term after install point D | Skilled Transcriber |

**How the tests account for phases 002 and 009.** Tests 6 and 7 read `CustomWord.thresholdRange`, which exists only with patch 0004, so the suite cannot compile on a tree without phase 002. Test 7 fixes what happens to a word split in two, the case patch 0011 makes rare: at the top of the range the halves stay as they are. The baseline counts already include the test phase 002 adds to `CustomWordMatcherTests.swift`.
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
| Patch 0004 of phase 002 | Internal | Planned | Tests 6 and 7 do not compile |
| Patch 0011 of phase 009 | Internal | Planned | Split words stay frequent and the replacement misses them |
| WhisperKit `DecodingOptions.promptTokens` at the pinned revision | External | Green, read on 2026-12-05 | The Whisper half has no way to pass a prompt |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: A transcript loses a timestamp, a speaker label or a line. Ordinary words are replaced in many lines. Live captions stop updating. A Whisper meeting model writes dictionary terms into silence.
- **Procedure**: The quick stop needs no rebuild: raise the threshold of the entry that misfires or remove it in the Dictionary view. To remove the feature, run `git apply --directory=transcriber-app --reverse transcriber-app/fork/patches/0013-meeting-custom-words.patch`, delete that patch file, remove this phase's entries from the test filter list in `scripts/fork.sh` and its row in `transcriber-app/fork/README.md`. Then run `bash scripts/fork.sh build`. If the patch was already installed, the operator quits Skilled Transcriber and runs the undo line that `fork.sh install` printed at install point D, which restores the dated app backup from `~/Library/Application Support/transcriber-fork/backups/` and the dated config backup, and so returns to the state of install point C. No later patch depends on this one. A transcript saved while the patch was installed keeps its replaced text. The operator re-transcribes it from the retained recording to get the engine's text back.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Phases 002 and 009 for their patches, phase 010 for patch order | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Phase 012, whose patch 0014 is saved on top of patch 0013 |
<!-- /ANCHOR:phase-deps -->

---
