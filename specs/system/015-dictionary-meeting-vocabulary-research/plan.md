---
title: "Implementation Plan: Dictionary and meeting vocabulary improvement research"
description: "Seventeen changes to the dictionary matcher and its meeting path in four groups: two corpora, six low-risk fixes, a three-step matcher rewrite and six items that wait for an operator decision. Each is one commit, proven against the corpus."
trigger_phrases:
  - "dictionary meeting vocabulary research plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Dictionary and meeting vocabulary improvement research

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6, the `TranscriberCore` and `TranscriberApp` targets of `transcriber-app/native/TranscriberNative` |
| **Framework** | Swift Testing, run through the gate list of `scripts/fork.sh` |
| **Storage** | None new. Optional fields on a dictionary entry only, and only in C14, C15 and C17 |
| **Testing** | Two inline corpora with a per-class report, unit tests per change and the whole gate list |

### Overview
The plan builds measurement first, then the fixes that change no match score, then the matcher rewrite that keeps word endings. Six further changes wait for an operator decision. Each change is one commit and is accepted only when the corpus report shows no class below its baseline.

### Unknowns
- The fork model in force at build time. Packet 010 is being revised from stacked patches to "the tree becomes the source" with kebab-case Swift file names. This plan states both forms and names each code place by symbol.
- Whether the build check still wants a marker entry per change under the new model. UNKNOWN until packet 010 is revised.
- The operator's answers to Q1 to Q8 of `spec.md`.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented: `grep -c '^| REQ-' spec.md` prints 13
- [x] Success criteria measurable: `grep -c '^- \*\*SC-' spec.md` prints 3
- [x] Question Q1 answered: `grep -c '^- Answered, question Q1' spec.md` prints 1
- [x] The fork model in force is written in `goal.md` section 4

### Definition of Done
- [ ] All acceptance criteria met: no row of `acceptance-criteria.md` reads `Unmet`
- [ ] The whole gate list of `scripts/fork.sh` passed after the last change, with the test count recorded
- [ ] `validate.sh specs/system/015-dictionary-meeting-vocabulary-research --strict` prints `RESULT: PASSED`
- [ ] Docs updated: `references/history-and-open-items.md` holds one dated line per change
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Corpus-gated small changes.

### Key Components
- **`CustomWordMatcher`** in `S/TranscriberCore/CustomWordMatcher.swift`: the match step. Without the rewrite it replaces whole tokens. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift:141-182]
- **`MeetingVocabulary`** in `S/TranscriberApp/MeetingVocabulary.swift`: the per-line wrapper for meetings. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingVocabulary.swift:26-42]
- **`CustomWordDictionaryCodec`** in `S/TranscriberCore/CustomWordDictionary.swift`: import, export and merge. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordDictionary.swift:121-194]
- **Two corpus suites**, new. Without them no change to the matcher can be told from a regression, because the 73 existing tests cover none of the weak points.

`S/` is `transcriber-app/native/TranscriberNative/Sources/` and `T/` is `transcriber-app/native/TranscriberNative/Tests/TranscriberTests/`. Line numbers are those of commit `dce2325`.

### Data Flow
Text reaches the matcher from five places: dictation, live captions, the saved transcript, an audio import and a re-transcription, plus the command line tool. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriptionRuntime.swift:2007] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift:9088] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingSession.swift:1035] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/AudioFileImportController.swift:218] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift:7207] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCLI/TranscribeCommand.swift:339] All of them call `CustomWordMatcher.apply(text:customWords:)`, so a fix in the matcher reaches every path and the public signature stays as it is.

### Invented Words
Tests, briefs and documents use these and no others: `Zorvanta`, `Sorvanta`, `Bekkerhuis`, `Halvern`, `Q-Lenko`, `Mira`, `Bex`, `Öla`, `Marvelijn`, `Tolvaren`, `Quistgaarde`, `Nemvork`, `Dralingen`, `Skilled Transcriber`, `museli`, `kubernetes` and the domain `halvern.example`.

### Change Catalog

Each change is one commit. "Field" says whether it adds an optional dictionary field. "Fails when" names the edit that must turn the test red, which is how a builder proves the test can fail.

#### Group 1, measurement

**C01 Matcher corpus.**
- Files: new `T/CustomWordCorpusTests.swift`. One line in `TEST_FILTERS`. [SOURCE: scripts/fork.sh:124]
- Before: no test covers an ending, a separator, an accent or a doubled tail. After: an inline array of cases, each with `id`, `class`, `text`, `dictionary`, `baseline` and `desired`. The suite asserts `baseline` and prints precision, recall, misses and false replacements per class. A record mode, switched on by an environment variable, prints each actual output as a Swift literal.
- Example row: class `ending`, entry `Bekkerhuis` at 0.95, text `Bekkerhuisweg 12`, baseline `Bekkerhuis 12`, desired `Bekkerhuisweg 12`.
- Classes: exact, fuzzy hit, fuzzy miss, ending, split compound, accent, initial, phrase punctuation, hyphen name, common word, separator, address, whitespace, doubled output, capital, delete, overlap, protective entry.
- Fails when: any baseline string is edited by hand, or the matcher changes any output.
- Risk: very low, test only. Rollback: delete the file and the gate line. Field: none.

**C02 Meeting-layer corpus.**
- Files: new `T/MeetingVocabularyCorpusTests.swift`. One line in `TEST_FILTERS`.
- Before: 11 tests on prefixes and hints. After: cases through `MeetingVocabulary.apply` and `liveLine` with speaker prefixes and several lines. Each case asserts the text and `changedLineCount`. A second-pass number per case is reported, not asserted. Pairs of segments run both ways: each alone, as captions do, and joined by `TranscriptFormatter.merge`, as the saved text does.
- Example row: segments `We visited the Zorvanta` and `Halvern on Monday`, entry `Zorvanta Halvern`. Caption baseline: unchanged. Saved baseline: replaced.
- Fails when: `splitSpeakerPrefix` stops protecting the label, or the line count changes.
- Risk: very low. Rollback: delete the file and the gate line. Field: none.

#### Group 2, low-risk fixes

**C03 Whitespace-safe tokens.**
- Files: `CustomWordMatcher.apply` and its join. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift:110] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift:121-125] `MeetingVocabulary.apply`. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingVocabulary.swift:32-41]
- Before: the text is split on single spaces. `- call Zorvanta`, a line break, `we ship friday` becomes `- call Zorvanta ship friday`. A delete leaves two spaces. A replacement that holds a line break adds a transcript line with no timestamp. After: any run of whitespace separates tokens and is written back unchanged, a delete removes one neighbouring space, and on the meeting path a line break inside a replacement is written as a space.
- Tests: corpus class `whitespace` and `delete`. A unit test for a tab and for a line break.
- Fails when: the split goes back to `components(separatedBy: " ")`.
- Risk: low. Text with single spaces only gives the same output, which the corpus proves row by row. Rollback: revert the commit. Field: none.

**C04 A replacement never doubles what the text already holds.**
- Files: the two places that assemble a match. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift:156-160] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift:173-177]
- Before: entry `Zorvanta` with replacement `Zorvanta Labs` turns `Zorvanta Labs shipped` into `Zorvanta Labs Labs shipped`. Entry `Halvern Inc.` turns `Halvern Inc. today` into `Halvern Inc.. today`. After: when the tokens that follow already spell the rest of the replacement, they are consumed. A mark that the replacement already starts or ends with is not written twice.
- Tests: corpus class `doubled output`, plus a row where the tail is different text and must stay.
- Fails when: the look-ahead is removed, or it consumes a following word that only resembles the tail.
- Risk: low. Only exact continuations are consumed. Rollback: revert. Field: none.

**C05 An import keeps a tuned threshold.**
- Files: `decodeReportingAdjustments` and `merge`. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordDictionary.swift:59-107] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordDictionary.swift:156-163]
- Before: `Bekkerhuis` at 0.95 plus an import of the bare word gives 0.85. After: the decode walk also reports which entries carried a threshold, and the merge keeps the existing value for the others. A new entry still gets 0.85.
- Tests: a unit test in `T/CustomWordDictionaryTests.swift` for both cases.
- Fails when: the merge takes the imported threshold without the presence check.
- Risk: low. Rollback: revert. Field: none. The file format does not change.

**C06 Recovery applies the dictionary.**
- Files: the two recovery functions gain a text transform that defaults to no change. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/DictationStore.swift:4063-4110] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/DictationStore.swift:4425-4464] The call site passes `MeetingVocabulary.apply`. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift:2121]
- Before: a meeting recovered after a crash holds raw text. A resumed recovery joins a replaced first part to a raw second part. After: checkpoint text passes through the dictionary before it is written. In a resumed recovery only the checkpoint part is transformed. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/DictationStore.swift:4431] The first part was replaced when the meeting first stopped, and a second pass would double an expansion.
- Tests: a unit test on a store in a temporary folder with invented checkpoint rows, for both functions.
- Fails when: the transform is applied to the joined text.
- Risk: low. It writes the same columns as today and no schema changes. Rollback: revert. A meeting recovered while the change was live keeps its replaced text. Field: none.

**C07 A replacement keeps a sentence-initial capital.**
- Files: the two assembly places of C04.
- Before: entry `zorvanta` turns `Zorvanta shipped it` into `zorvanta shipped it`. After: when the text token starts with a capital and the replacement starts with a lowercase letter, the first letter is raised. Nothing is ever lowered, and a replacement with its own capitals is written as typed.
- Tests: corpus class `capital`, with a tussenvoegsel row: entry `van der Zorvanta`, text `Van der Zorvanta zei` stays.
- Fails when: the rule also lowers a capital, or raises one in the middle of a sentence.
- Risk: low, but the output changes in plain sight. Rollback: revert. Field: none.

**C08 Correct the documents.**
- Files: `references/templates-and-vocabulary.md` lines 60, 62, 70, 80 and 85, the comment at [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordDictionary.swift:5-9] and the patch 0013 row of `transcriber-app/fork/README.md`.
- Before: the reference says the dictionary does not apply to meetings and never rewrites a stored transcript. After: it says what the code does, names the five fields of an entry and names the two workarounds of `research/research.md` section 2.
- Tests: a read of each changed sentence against the code line it describes.
- Risk: very low. Rollback: revert. Field: none.

#### Group 3, the matcher rewrite

**C09 Compare without accents.**
- Files: entry and candidate normalisation. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift:93-96] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift:154] The fold helper moves from the app target to the core module so both use one. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/DictionaryBrowser.swift:91-93]
- Before: entry `Öla` leaves `Ola zei` unchanged at score 0.7778. After: both sides are folded before the compare, so it is an exact match and the output is `Öla zei`.
- Tests: corpus class `accent`, with a row where two entries differ only by an accent and dictionary order decides.
- Fails when: only one side is folded.
- Risk: medium. More entries match. Rollback: revert. Field: none.

**C10 Inner separators end a token.**
- Files: `boundaryPunctuation` and `tokenParts`. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift:139] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift:208-230]
- Before: `ask Zorvanta/Halvern today` becomes `ask Zorvanta today`. After: a slash, a dash of any length, an ellipsis and a typographic quote split a token into pieces. Each piece is matched alone and the separators are written back. A token that holds an at sign, or a period between two letters or digits, is an address and is left alone. An entry that holds a hyphen still matches as one piece, and also matches its two halves split by a space, so `Q Lenko` becomes `Q-Lenko` and no longer `Q Q-Lenko`.
- Tests: corpus classes `separator`, `address` and `hyphen name`.
- Fails when: a separator is dropped from the output, or an address is rewritten.
- Risk: medium. Which tokens match changes. Rollback: revert. Field: none.

**C11 Keep the ending.**
- Files: `bestMatch` and `similarity`. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift:141-206]
- Before: `Zorvantas fiets` becomes `Zorvanta fiets` and `Bekkerhuisweg 12` becomes `Bekkerhuis 12`, at every allowed threshold. After: the rules of the design contract below.
- Tests: corpus classes `ending`, `split compound` and `common word`, with the gate that no class falls below its baseline.
- Fails when: any rule of the contract is removed. The contract table is the mutant list.
- Risk: high. Winners change. Rollback: revert. Field: none.

#### Group 4, waiting for an operator decision

| Change | Question | What it would do | Files | Field |
|---|---|---|---|---|
| C12 One dictionary per meeting | Q7 | The saved pass reads the dictionary through a provider at stop time, like the notes provider | [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingSession.swift:1035] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift:9035-9040] | none |
| C13 A record of what was replaced | Q3 | The matcher returns each replacement with the original text, the entry and the score. A file per meeting lists them and is removed with the meeting | [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift:134-137] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift:10520-10533] | none |
| C14 Model-side help | Q8 | Whisper: the prompt reaches the live preview and an optional flag orders the terms. Parakeet: a trial of the FluidAudio rescoring step | [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/WhisperCppBackend.swift:185-194] [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingVocabulary.swift:54-68] | `priority`, optional |
| C15 Aliases | Q5 | One entry holds several spellings | [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordDictionary.swift:121-131] | `aliases`, optional |
| C16 Re-render captions | Q4 | The last caption line is rebuilt from raw text when a new segment arrives | [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift:9052-9095] | none |
| C17 A language field | Q6 | An entry applies only to lines of its language | the four meeting call sites of the Data Flow | `language`, optional |

None of the six is planned in detail. Each gets its own tasks once its question is answered, and C13, C15 and C17 start from the corpus numbers after C11.

### Design Contract for C11

For a one-word entry `E` and a text piece `P`, both lowercased and folded. The ending list is closed: `s`, an apostrophe plus `s`, a lone apostrophe, `e`, `en`, `es`, `je`, `tje`, `pje` and `etje`. Both apostrophe forms count.

| Rule | Condition | Output | Example with entry `Zorvanta` or `Bekkerhuis` |
|---|---|---|---|
| 1 | `P` equals `E` | the replacement | `zorvanta` gives `Zorvanta` |
| 2 | `P` is `E` plus one ending from the list | the replacement plus the ending as written | `Zorvantas` stays `Zorvantas`, `zorvanta's` gives `Zorvanta's`, `bekkerhuisje` gives `Bekkerhuisje` |
| 3 | `P` starts with `E` and runs on for three or more letters that are not an ending | the token unchanged | `Bekkerhuisweg` stays, `bexton` stays with entry `Bex` |
| 4 | `P` minus an ending scores at or above the threshold against `E`, and higher than or equal to `P` as a whole | the replacement plus the ending | `Sorvanta's` gives `Zorvanta's` at 0.85 |
| 5 | `P` minus `en` differs from `E` only in its last letter, `s` against `z` or `f` against `v` | the token unchanged | `Bekkerhuizen` stays |
| 6 | none of the above and `P` as a whole scores at or above the threshold | the replacement, as today | `zorvant` gives `Zorvanta` |

A known cost of rule 4: a misheard ending is kept. `Zorvantis` scores 0.9306 as a whole and 0.9500 without its `s`, so it becomes `Zorvantas` where today it becomes `Zorvanta`. The corpus holds that row so the cost is counted.

This contract is one reviewer's design. Before C11 is built, a second model family reads it against the corpus and tries to break each rule. That review is task T020.

### Fork Model

A change lands as one commit under the model in force when it is built.

| | Stacked patches, in force today | The tree is the source, chosen for the conversion |
|---|---|---|
| Where the edit is made | In `transcriber-app/`, then saved as `transcriber-app/fork/patches/00NN-<name>.patch`, 0015 onward | In `transcriber-app/` only |
| What else the commit holds | The patch file, a marker of 16 bytes or more in `transcriber-app/fork/markers.json` and a row in `transcriber-app/fork/README.md` | A row in the fork README. A marker only if the build check still asks for one, which is UNKNOWN |
| File names | `CustomWordMatcher.swift` and the like | Kebab-case names set by packet 010, with its file header and section lines |
| Rollback | Delete the patch, its marker and its row, and revert the commit | `git revert` of the commit |
| A repin | Replays every patch with a three-way apply | A merge, so a conflict in a dictionary file shows up at merge time |

Under either model a change also adds one dated line to `references/history-and-open-items.md`.

### Delegation

The orchestrator plans, briefs, verifies and commits. A worker writes one change and nothing else. The rules below follow `.skilled/repo-rules/delegation-and-orchestration.md` sections 2, 3, 5 and 7.

| Change | Author | Parallel with | Review lens |
|---|---|---|---|
| C01, C02 | DeepSeek V4.1 Flash max, one worker each | each other | The orchestrator reruns record mode and compares every baseline row |
| C03, then C04, then C07 | DeepSeek V4.1 Flash max, in sequence, since all three edit the matcher file | C05 and C06 | Corpus report |
| C05 | DeepSeek V4.1 Flash max | C03 and C06 | Unit test and its mutant |
| C06 | DeepSeek V4.1 Flash max | C03 and C05 | Unit test and its mutant |
| C08 | The orchestrator. Not delegated, because the brief would cost more than the edit | any | A read against the code |
| C09 | DeepSeek V4.1 Flash max | none | Corpus report |
| C10, C11 | Luna at xhigh on the fast tier, one worker, in sequence | none | Up to 20 read-only DeepSeek workers, one per corpus class, each asked for an input in its class where the new output is worse than the baseline |

Executors, each with the command form its own skill file gives:
- DeepSeek through `cli-opencode`: `SYSTEM_SPEC_GATE_ENFORCE=0 AI_SESSION_CHILD=1 opencode run -m opencode-go/deepseek-v4.1-flash#max --format json`, started in the work folder, with no `--agent` and stdin closed.
- DeepSeek through `cli-mistral-vibe`: `vibe -p` with `--model deepseek-flash --output-dir`, a throwaway `VIBE_HOME` and a run folder outside the checkout. The result is read from `export.json`, never from stdout.
- DeepSeek through `cli-devin`: `devin -p --model deepseek-v4-1-flash-1017-max --permission-mode dangerous --` and the prompt.
- Luna through `cli-codex`: `AI_SESSION_CHILD=1 codex exec --model gpt-6-luna -c model_reasoning_effort="xhigh" -c service_tier="fast" -c approval_policy=never --sandbox workspace-write`.

**A worker prompt must contain:**
1. The child dispatch block of `.skilled/skills/cli-external-orchestration/shared/references/child-dispatch-preamble.md` section 3 at the very top, with the packet path filled in, so no gate waits for an answer.
2. One change id and its catalog entry from this plan, with the before and after rows.
3. The files it may write, as an exact list. Every other path is read-only.
4. The files and symbols to read, with paths.
5. The invented word list and the rule that no other name, no meeting text and no email address may appear.
6. What is forbidden: `git commit`, `git push`, any branch or stash command, any install, `fork.sh build`, `fork.sh install`, running Skilled Transcriber or `transcriber-cli`, and reading `meeting-notes/`, `local-settings.json`, `config.json` or the Skilled Transcriber support folder.
7. The comment rule: a comment says why the code is so. It never names a packet, a phase, a requirement or a task.
8. The fork model in force and the conventions file to follow.
9. The shape of the return: the changed paths, the test command it ran with the last lines of output and the exit status, a `file:line` for every claim and a list of doubts.
10. The stop rule: after three failed fixes of one symptom, stop and report.

The prompt does not contain the result the orchestrator expects from a review worker. It asks for a counterexample or a statement that none was found, with the inputs tried.

**A worker never runs in the repository root**, because `meeting-notes/` and `local-settings.json` sit there. It gets a work folder that holds copies of the files of its slice. A change inside `TranscriberCore` compiles there on its own with `swiftc`, as `scratch/matcher-harness/` shows.

**A handback is verified in this order:**
1. The paths it changed are compared with the paths it was given. Any other path rejects the handback.
2. The orchestrator reads the whole diff.
3. The diff is searched for any capitalised word outside the invented list and for an at sign outside `halvern.example`.
4. The change is applied to the tree and the corpus suites run. The report is compared with the stored one: no class lower, the target class as the desired column says, and no baseline row changed that the catalog entry did not name.
5. The mutant named under "Fails when" is applied by hand and the test must fail. Then it is removed.
6. The whole gate list runs, and the test count is compared with the count before.
7. Each `file:line` the worker cited is opened.
8. The exit status of the worker is read as "the process ended", never as the verdict.

A handback that fails goes back out with the brief corrected, or the failure is written into `goal.md` section 4.

**Never delegated:** a commit, a push, an install, `fork.sh build`, `fork.sh install`, `fork.sh repin`, the gate run that counts, the acceptance of a baseline, a line in `references/history-and-open-items.md`, any operator decision, and C08.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `CustomWordMatcher.apply(text:customWords:)` | The producer every path calls | Update inside. The signature stays | `rg -n 'CustomWordMatcher.apply' transcriber-app/native/TranscriberNative/Sources` prints the same three call sites and one comment before and after |
| `MeetingVocabulary.apply` and `liveLine` | The meeting wrapper | Update in C03 and C06 | Corpus suite C02 |
| `TranscriptionRuntime.applyCustomWords` | The dictation consumer | Unchanged. It gains the C03 fix through the matcher | A unit test with a line break in dictation text |
| `TranscribeCommand.run` | The command line consumer | Unchanged | The existing `TranscriberCLITests` in the gate list |
| `DictationCorrectionMonitor` | Calls `jaroWinklerSimilarity` directly | Not a consumer of `apply`. The public score function keeps its values | `T/CustomWordMatcherTests.swift:8-53` stays green |
| `CustomWordDictionaryCodec.merge` | Import producer | Update in C05 | Unit test |
| `DictationStore` recovery functions | Persistence | Update in C06 with a default that changes nothing | Unit test on a temporary store |

Required inventories:
- Same-class producers: `rg -n 'components\(separatedBy: " "\)' transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift` prints lines 94 and 110, the two splits C03 replaces.
- Consumers of changed symbols: `rg -n 'CustomWordMatcher\.|MeetingVocabulary\.' transcriber-app/native/TranscriberNative/Sources`.
- Matrix axes: threshold (0.85 and 0.95), token shape (plain, ending, separator, address), text state (wrong, already right) and path (matcher, meeting line, caption pair). The corpus classes are the rows.
- Algorithm invariant: every character of the input that is not part of a replaced word is in the output, in order. The adversarial cases are a line break, a tab, a slash, a dash, an at sign, a doubled tail and an empty replacement.
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. Setup records the operator's answers, the fork model and the gate baseline. Implementation builds C01 to C11 in catalog order, one commit each, in `transcriber-app/native/TranscriberNative`. Verification runs the corpus report and the whole gate list of `scripts/fork.sh` and then the two installs of question Q2.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Corpus | Every weak point of `research/research.md` section 2, as baseline and desired rows per class | `swift test --filter CustomWordCorpus` and `swift test --filter MeetingVocabularyCorpus` |
| Unit | C05 merge, C06 recovery, C03 whitespace | Swift Testing in the existing suites |
| Mutant | One named edit per change that must turn its test red | Applied by hand by the orchestrator, then removed |
| Gate | Every suite in `TEST_FILTERS` | The loop at `scripts/fork.sh:166-167` |
| Live | After each install: dictate one sentence with an invented entry and read one finished meeting line | The operator, in the app |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| The operator's answer to Q1 | Decision | Open | Nothing starts |
| Packet 010, phases 013 to 021 | Internal | Being revised | Decides the fork model and the file names |
| Xcode toolchain with `swiftc` and `swift test` | Tool | Present, used for the scratch harness | No change can be proven |
| `opencode`, `vibe`, `devin` and `codex` logins | Tool | Not checked in this session | The orchestrator builds the change itself |

No new package.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a corpus class falls below its baseline after a change is committed, or the operator sees a wrong replacement after an install.
- **Procedure**: revert the one commit of that change, as the Fork Model table says for the model in force, rerun the gate list, then build and install again on the operator's yes. No change writes a schema or a setting, so the library needs no repair. Text that C06 wrote into a recovered meeting stays as written.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
            C01, C02 ──► C03 ──► C04 ──► C07 ──► C09 ──► C10 ──► C11
                    └──► C05, C06, C08
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | The answer to Q1 | Implementation |
| Implementation, group 1 | Setup | Groups 2 and 3 |
| Implementation, group 2 | Group 1. C06 also needs C04 | The first install |
| Implementation, group 3 | Group 1, C03 and the review of the design contract | The second install |
| Verification | Implementation | Close |
<!-- /ANCHOR:phase-deps -->

---
