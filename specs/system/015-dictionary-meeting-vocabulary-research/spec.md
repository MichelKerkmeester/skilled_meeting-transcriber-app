---
title: "Feature Specification: Dictionary and meeting vocabulary improvement research"
description: "The dictionary replaces whole tokens, so it drops endings and can delete text. This packet holds the reviewed research and the plan for eleven changes that fix it, plus six that wait for an operator decision."
trigger_phrases:
  - "dictionary meeting vocabulary research"
  - "dictionary and meeting vocabulary improvement research"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Dictionary and meeting vocabulary improvement research

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Draft |
| **Created** | 2026-12-06 |
| **Branch** | `main` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The custom word dictionary replaces a whole space-separated token, so a saved meeting transcript loses Dutch endings, loses text glued to a name and gets doubled words, with no record of the original. On the dictation and command line paths it can delete a line break and the word after it.

### Purpose
The operator gets a dictionary that keeps endings and never deletes or doubles text, built as small changes that each prove themselves against a recorded corpus.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
# Run on 2026-12-06 at commit dce2325, in a scratch folder outside the repository that held unchanged copies of
# CustomWordMatcher.swift and CustomWordMetadata.swift plus scratch/matcher-harness/main.swift. Selected lines.
$ swiftc -O -o harness CustomWordMatcher.swift CustomWordMetadata.swift main.swift && ./harness
JW bekkerhuisweg ~ bekkerhuis = 0.9538
JW zorvanta's ~ zorvanta = 0.9600
JW bekkerhuisje ~ bekkerhuis = 0.9667
JW sorvanta ~ zorvanta = 0.9167
JW bakerhouse ~ bekkerhuis = 0.7771
APPLY ["Bekkerhuis->nil@0.95"] | "Bekkerhuisweg 12" => "Bekkerhuis 12"
APPLY ["Zorvanta->nil@0.95"] | "Zorvantas fiets" => "Zorvanta fiets"
APPLY ["Zorvanta->nil@0.85"] | "ask Zorvanta/Halvern today" => "ask Zorvanta today"
APPLY ["Zorvanta->nil@0.85"] | "line one zorvanta\nSorvanta said" => "line one Zorvanta said"
APPLY ["Halvern Inc.->nil@0.85"] | "we use Halvern Inc. today" => "we use Halvern Inc.. today"
APPLY ["Zorvanta Halvern->Zorvanta Halvern Labs@0.85"] | "the Zorvanta Halvern Labs deal" => "the Zorvanta Halvern Labs Labs deal"
APPLY ["zorvanta->nil@0.85"] | "Zorvanta shipped it" => "zorvanta shipped it"
# The same two copies plus scratch/matcher-harness/bench.swift, saved there as main.swift. 400 lines of 12 words.
$ swiftc -O -o bench CustomWordMatcher.swift CustomWordMetadata.swift main.swift && ./bench
N=100 saved400x12=0.245s live8w=0.41ms sink=35650
N=500 saved400x12=1.293s live8w=2.16ms sink=35650
N=2000 saved400x12=5.075s live8w=8.54ms sink=35650
# A third harness with 35 entries over the same 400 lines printed: N=35 full words: 0.094793 seconds
$ for f in CustomWordMatcherTests MeetingVocabularyTests CustomWordDictionaryTests CustomWordMetadataTests DictionaryBrowserTests; do echo "$f $(grep -c '@Test' Tests/TranscriberTests/$f.swift)"; done
CustomWordMatcherTests 26
MeetingVocabularyTests 11
CustomWordDictionaryTests 12
CustomWordMetadataTests 12
DictionaryBrowserTests 12
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Review the ten-iteration research run and rewrite its synthesis (`research/research.md`, `research/finding-review.md`). Done in this session.
- Add two test corpora that record what the matcher does today and what it should do.
- Fix the defects that change no match score: whitespace handling, doubled output, the import threshold, recovery, capitals and stale documents.
- Rebuild the match step so an accent, an inner separator and a word ending no longer cost text.
- Put six further changes to the operator as questions before any of them is built.

### Out of Scope
- Any database schema change or settings key. A change may add an optional field to a dictionary entry and nothing else.
- Packet `010-app-fork-improvements`. This packet reads its fork model and orders itself against it.
- Performance work. At the documented 35 entries the saved pass costs 0.095 seconds per 400 lines.
- Reading meeting content, the operator's real dictionary or `config.json`. Every example and test word is invented.
- Building anything in this session. It plans only.

### Files to Change

`S/` is `transcriber-app/native/TranscriberNative/Sources/` and `T/` is `transcriber-app/native/TranscriberNative/Tests/TranscriberTests/`. Line numbers are those of commit `dce2325`. The conversion in packet 010 renames every Swift file, so a builder finds each place by the symbol named in `plan.md`.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `T/CustomWordCorpusTests.swift` | Create | C01, the matcher corpus and its per-class report |
| `T/MeetingVocabularyCorpusTests.swift` | Create | C02, the meeting-layer corpus |
| `scripts/fork.sh` | Modify | C01 and C02, two suite names in `TEST_FILTERS` |
| `S/TranscriberCore/CustomWordMatcher.swift` | Modify | C03, C04, C07, C09, C10 and C11 |
| `S/TranscriberApp/MeetingVocabulary.swift` | Modify | C03 and C06 |
| `S/TranscriberCore/CustomWordDictionary.swift` | Modify | C05, and the format comment in C08 |
| `S/TranscriberCore/DictationStore.swift` | Modify | C06, a text transform on the two recovery functions |
| `S/TranscriberApp/TranscriberController.swift` | Modify | C06, the recovery call site |
| `S/TranscriberApp/DictionaryBrowser.swift` | Modify | C09, the fold helper moves to the core module |
| `T/CustomWordMatcherTests.swift`, `T/CustomWordDictionaryTests.swift`, `T/MeetingVocabularyTests.swift` | Modify | Unit tests per change |
| `references/templates-and-vocabulary.md`, `transcriber-app/fork/README.md`, `references/history-and-open-items.md` | Modify | C08 and one timeline line per change |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The reviewed synthesis exists: `research/research.md` states a ranking method and `research/finding-review.md` gives a verdict for each of the 134 findings. |
| REQ-002 | Both corpus suites pass on the unchanged matcher, and every baseline row was printed by the suite's record mode, never typed. |
| REQ-003 | No whitespace is lost: a line break or a tab next to a replaced word is still in the output. |
| REQ-004 | A replacement never doubles text: an expansion entry leaves already-correct text unchanged, and edge punctuation of an entry appears once. |
| REQ-005 | An ending survives: with entry `Bekkerhuis`, the inputs `Bekkerhuisweg 12`, `bekkerhuisje` and the possessive forms keep their ending at 0.85 and at 0.95, and no corpus class scores lower than its recorded baseline. |
| REQ-006 | No change alters the database schema or adds a settings key. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-007 | An import that omits `matching_threshold` keeps the threshold the entry already has. |
| REQ-008 | A meeting recovered from checkpoints holds replaced text, and a resumed recovery applies the dictionary to the checkpoint part only. |
| REQ-009 | A replacement keeps the capital of a sentence-initial word. |
| REQ-010 | The matcher compares without accents, and an inner separator ends a token. |
| REQ-011 | `references/templates-and-vocabulary.md` and the codec comment describe what the code does to meetings and which fields an entry holds. |
| REQ-012 | Each change is one commit that passes the whole gate list of `scripts/fork.sh`, with the test count before and after recorded. |
| REQ-013 | Questions Q1 to Q8 each carry an operator answer before the change that depends on it starts. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `swift test --filter CustomWordCorpus` prints a per-class table in which no class is below its baseline and the classes `ending`, `whitespace`, `doubled-output` and `separator` report zero misses against the desired column.
- **SC-002**: The whole gate list of `scripts/fork.sh` passes after each of the eleven changes C01 to C11.
- **SC-003**: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/015-dictionary-meeting-vocabulary-research --strict` prints `RESULT: PASSED`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | C11 changes which entry wins and fixes one class while breaking another | High | The corpus reports precision and recall per class. A change is accepted only when no class regresses |
| Risk | A rule that keeps an ending also keeps a misheard ending, so `Zorvantis` becomes `Zorvantas` instead of `Zorvanta` | Medium | The desired column holds cases of both kinds, and the design contract in `plan.md` says which wins |
| Risk | The conversion in packet 010 renames and re-comments the same files while this work is in flight | High | Question Q1. The recommended order keeps source changes out of the conversion window |
| Risk | A worker writes a real name or meeting text into a test | High | The brief carries the invented word list, and the handback check greps the diff |
| Dependency | The operator's answer to Q1 | No build task can start | The plan states a recommendation and a fallback |
| Dependency | The fork model in force when a change is built | Decides whether a change is a patch file or a direct edit | `plan.md` states both forms |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: With 35 entries, 400 lines of 12 words pass through the matcher in under 0.2 seconds in a release build. Today it takes 0.095 seconds.

### Security
- **NFR-S01**: No test, brief, comment or document holds meeting content, a personal name or an email address. Example words come from the invented list in `plan.md`.

### Reliability
- **NFR-R01**: The corpus is deterministic. Two runs of `swift test --filter CustomWordCorpus` print the same report.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: an empty text or an empty dictionary returns the text unchanged, as today. [SOURCE: transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift:101]
- Maximum input: 2000 entries over 400 lines completes in about 5 seconds today and must not get slower by more than a tenth.
- Failure path: a corpus row whose output differs from its baseline fails the suite and prints the row id, the expected text and the actual text.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 16/25 | About 22 files and 1800 lines with tests. `recommend-level.sh --loc 1800 --files 22` printed Level 2, score 52 of 100, phase score 20 of 50 |
| Risk | 15/25 | One change rewrites the match step that every transcript passes through |
| Research | 12/20 | The research is done and reviewed. Three model questions stay unconfirmed |
| **Total** | **43/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

Each question is the operator's. The options and their costs are in `research/research.md` section 7.

- Answered, question Q1 (operator, 2026-12-06): "Split (Recommended)". The two corpora land now, before the conversion in packet 010 records its baseline. Every source fix lands after the conversion. Was: when is this work built against the conversion in packet 010? Recommended: split. The two corpora land before phase 013 records its baseline and every source change lands after phase 021. Fallback: everything after phase 021.
- Answered, question Q2 (operator, 2026-12-06): "Two installs (Recommended)", after C08 and after C11.
- Open, question Q3: should each meeting keep a file that lists what the dictionary replaced? Recommended: yes, device-local and removed with the meeting, built after C11.
- Open, question Q4: should captions be re-rendered so a split phrase is corrected live? Recommended: no.
- Open, question Q5: should one entry hold several spellings? Recommended: not now. Decide again with the corpus numbers after C11.
- Open, question Q6: should an entry carry a language? Recommended: no.
- Answered, question Q7 (operator, 2026-12-06): "The dictionary at stop (Recommended)". The saved transcript uses the dictionary as it is when the meeting stops.
- Open, question Q8: which transcription model do meetings use? It decides whether any model-side work is worth doing. Fact from `references/cli-capabilities.md` section 4: the meeting model setting is `parakeet-v3`. The fact is recorded, the question stays open for the operator. Recommended: answer it and start no model-side work until C11 has run for two weeks.
- Open: at build start the operator picks a git worktree or the current branch, and each commit and push waits for the operator's go-ahead for that change.
<!-- /ANCHOR:questions -->

---
