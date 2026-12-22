---
title: "Tasks: Dictionary and meeting vocabulary improvement research"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "dictionary meeting vocabulary research tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Dictionary and meeting vocabulary improvement research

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

`P` is `specs/system/015-dictionary-meeting-vocabulary-research`. `M` is `transcriber-app/native/TranscriberNative`. `S` is `$M/Sources` and `T` is `$M/Tests/TranscriberTests`. `GATE` is the loop at `scripts/fork.sh:166-167` over every name in `TEST_FILTERS`, and it passes when each suite prints a line that ends in `passed`. `CORPUS` is `swift test --filter CustomWordCorpus`, which prints one report row per class. A change id such as C03 points at its entry in the Change Catalog of `plan.md`. File names are those of commit `dce2325`. After the conversion in packet 010 a builder finds the file by the symbol the catalog names.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Review the ten iterations against the code and rewrite the synthesis (`research/research.md`). Verify: `rg -c '^### Ranking method' $P/research/research.md` prints 1.
- [x] T002 Record a verdict for each iteration finding (`research/finding-review.md`). Verify: `rg -c '^\| Total \| .* \| 134 \|' $P/research/finding-review.md` prints 1.
- [x] T003 Keep the first synthesis (`research/research-v1.md`). Verify: `rg -c 'Ranking is the orchestrator' $P/research/research-v1.md` prints 1.
- [x] T004 Diagnose the failed loop closeout and write the tooling proposal (`implementation-summary.md`). Verify: `rg -c 'count_only_state_findings_not_reconstructed' $P/implementation-summary.md` prints 1 or more.
- [B] T005 Record the operator's answer to each of Q1 to Q8 (`spec.md`). Verify: `grep -c '^- Answered, question Q[1-8]' $P/spec.md` prints 8. Blocked: Q1, Q2 and Q7 are answered. Q3, Q4, Q5, Q6 and Q8 wait for the operator. The meeting model setting `parakeet-v3` is recorded as a fact in the Q8 line.
- [x] T006 Record the fork model in force and the operator's choice of worktree or current branch (`goal.md`). Verify: `rg -c '^\| Fork model in force \|' $P/goal.md` prints 1.
- [x] T007 Record the gate baseline before any change (`scratch/gate-baseline.txt`). Verify: `rg -c 'tests in [0-9]+ suites passed' $P/scratch/gate-baseline.txt` prints 1 or more.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T008 [P] C01: write the matcher corpus with its record mode and per-class report (`$T/CustomWordCorpusTests.swift`). Verify: on the unchanged matcher `CORPUS` prints a line that ends in `passed` and 18 class rows.
- [x] T009 [P] C02: write the meeting-layer corpus (`$T/MeetingVocabularyCorpusTests.swift`). Verify: on the unchanged matcher `swift test --filter MeetingVocabularyCorpus` prints a line that ends in `passed`.
- [x] T010 C01 and C02: add both suite names to the gate list (`scripts/fork.sh`). Verify: `grep -c 'CustomWordCorpusTests\|MeetingVocabularyCorpusTests' scripts/fork.sh` prints 2 and `bash -n scripts/fork.sh` prints nothing.
- [x] T011 C01: store the first corpus report as the baseline every later task compares with (`scratch/corpus-report-baseline.txt`). Verify: `rg -c '^\| ending ' $P/scratch/corpus-report-baseline.txt` prints 1.
- [ ] T012 C03: split on any whitespace, write it back unchanged and remove one space on a delete (`$S/TranscriberCore/CustomWordMatcher.swift`). Verify: `CORPUS` prints 0 misses for class `whitespace` and every other class row equals the baseline file.
- [ ] T013 C03: write a line break inside a replacement as a space on the meeting path (`$S/TranscriberApp/MeetingVocabulary.swift`). Verify: `swift test --filter MeetingVocabularyCorpus` prints `passed` and the line-break row holds one output line.
- [ ] T014 C04: consume a tail the text already holds and write edge punctuation once (`$S/TranscriberCore/CustomWordMatcher.swift`). Verify: `CORPUS` prints 0 misses for class `doubled output`, and removing the look-ahead by hand makes it print a failure.
- [ ] T015 [P] C05: keep the existing threshold when an import omits it (`$S/TranscriberCore/CustomWordDictionary.swift`). Verify: `swift test --filter CustomWordDictionaryTests` prints `passed` with one more test than before, and the new test fails when the presence check is removed.
- [ ] T016 [P] C06: give the two recovery functions a text transform that defaults to no change, applied to checkpoint text only (`$S/TranscriberCore/DictationStore.swift`). Verify: a new store test with invented checkpoint rows prints `passed`, and it fails when the transform is applied to the joined text.
- [ ] T017 C06: pass the dictionary as that transform at the recovery call site (`$S/TranscriberApp/TranscriberController.swift`). Verify: `rg -c 'recoverLiveMeetingFromTranscriptCheckpoints\(id: meeting.id, ' $S/TranscriberApp/TranscriberController.swift` prints 1 and `GATE` passes.
- [ ] T018 C07: raise the first letter of a lowercase replacement when the text token starts with a capital (`$S/TranscriberCore/CustomWordMatcher.swift`). Verify: `CORPUS` prints 0 misses for class `capital` and every class row outside `capital` equals the baseline file.
- [ ] T019 C08: correct the five stale statements and the codec comment (`references/templates-and-vocabulary.md`). Verify: `rg -c 'does not apply them to meeting transcripts' references/templates-and-vocabulary.md` prints 0.
- [ ] T020 First install, on the operator's yes: build, install and one live check (`references/history-and-open-items.md`). Verify: `bash scripts/fork.sh build` ends with its `ok` line and the timeline holds a dated line for the install.
- [ ] T021 C09: fold accents on both sides of the compare with one shared helper (`$S/TranscriberCore/CustomWordMatcher.swift`). Verify: `CORPUS` prints 0 misses for class `accent` and no class row is below the baseline file.
- [ ] T022 Have a second model family try to break each rule of the C11 design contract against the corpus (`goal.md`). Verify: `rg -c '^\| Design contract review \|' $P/goal.md` prints 1 with the verdict and the inputs tried.
- [ ] T023 C10: split a token at inner separators, write them back and leave addresses alone (`$S/TranscriberCore/CustomWordMatcher.swift`). Verify: `CORPUS` prints 0 misses for classes `separator`, `address` and `hyphen name`.
- [ ] T024 C11: apply the six rules of the design contract in the match step (`$S/TranscriberCore/CustomWordMatcher.swift`). Verify: `CORPUS` prints 0 misses for class `ending` and no class row is below the baseline file.
- [ ] T025 C11: collect the counterexamples of the read-only review workers, one per corpus class (`scratch/c11-counterexamples.md`). Verify: the file holds one section per class, and each counterexample is either a new corpus row or a line that says why it is accepted.
- [ ] T026 Add one dated timeline line per committed change (`references/history-and-open-items.md`). Verify: `rg -c 'dictionary' references/history-and-open-items.md` prints at least 11 more than before T012.
- [ ] T027 Write tasks for each of C12 to C17 whose question the operator answered with a yes (`tasks.md`). Verify: each such change has a task line that ends in a `Verify:` clause.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [ ] T028 Store the final corpus report beside the baseline (`scratch/corpus-report-final.txt`). Verify: `diff <(cut -d'|' -f2,6 $P/scratch/corpus-report-baseline.txt) <(cut -d'|' -f2,6 $P/scratch/corpus-report-final.txt)` shows no class with a lower score.
- [ ] T029 Run the whole gate list from the final tree (`scripts/fork.sh`). Verify: `GATE` passes and the test count equals the T007 count plus the tests this packet added.
- [ ] T030 Second install, on the operator's yes (`references/history-and-open-items.md`). Verify: `bash scripts/fork.sh build` ends with its `ok` line and the timeline holds a dated line for the install.
- [ ] T031 Mark every row of the acceptance criteria with its evidence (`acceptance-criteria.md`). Verify: `rg -c '\| Unmet \|' $P/acceptance-criteria.md` prints 0.
- [ ] T032 Run the strict validator (`spec.md`). Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh $P --strict` prints `RESULT: PASSED`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`
- [ ] No `[B]` blocked tasks remaining
- [ ] Strict validation printed `RESULT: PASSED`
- [ ] `scratch/corpus-report-final.txt` shows no class below `scratch/corpus-report-baseline.txt`
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Research**: See `research/research.md` and `research/finding-review.md`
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

A task that waits for an operator answer is marked `[B]` with the question id, and the tasks that do not depend on it go on.
<!-- /ANCHOR:protocol -->

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' $P/spec.md` prints 13
- [x] CHK-002 [P0] Approach defined: `rg -c '^\*\*C[0-9]+ ' $P/plan.md` prints 11
- [ ] CHK-003 [P1] The operator's answers are recorded: `grep -c '^- Answered, question Q[1-8]' $P/spec.md` prints 8
<!-- /ANCHOR:pre-impl -->

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-010 [P0] The package builds: `GATE` prints no line with `error:`
- [x] CHK-011 [P0] `bash -n scripts/fork.sh` prints nothing
- [x] CHK-012 [P1] `CustomWordMatcher.apply(text:customWords:)` keeps its signature: `rg -c 'public static func apply\(text: String, customWords: \[CustomWord\]\) -> String' $S/TranscriberCore/CustomWordMatcher.swift` prints 1
- [x] CHK-013 [P1] No code comment names a packet path, a requirement id or a task id: `rg -c 'REQ-|specs/personal|T0[0-9][0-9]' $S/TranscriberCore/CustomWordMatcher.swift $T/CustomWordCorpusTests.swift` prints nothing
<!-- /ANCHOR:code-quality -->

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence
- [ ] CHK-021 [P0] `GATE` passes from the final tree
- [ ] CHK-022 [P1] Each edge case of `spec.md` has a corpus row or a unit test
- [ ] CHK-023 [P1] The mutant of each change was applied once and its test failed
<!-- /ANCHOR:testing -->

<!-- ANCHOR:fix-completeness -->
## FIX ADDENDUM: FIX COMPLETENESS

- [ ] CHK-FIX-001 [P0] Each weak point of `research/research.md` section 2 names its class: weak points 1, 5 and 9 are `algorithmic`, 2, 3, 4 and 8 are `class-of-bug`, 7 and 10 are `instance-only`, 6, 11 and 12 are left to an operator decision.
- [ ] CHK-FIX-002 [P0] Same-class producers found: `rg -n 'components\(separatedBy: " "\)' $S/TranscriberCore/CustomWordMatcher.swift` prints nothing after C03.
- [ ] CHK-FIX-003 [P0] Consumers checked: the three call sites of `CustomWordMatcher.apply` and the two of `MeetingVocabulary.apply(to:` compile unchanged.
- [x] CHK-FIX-004 [P0] The corpus holds an adversarial row for a line break, a tab, a slash, a dash, an at sign, a doubled tail and an empty replacement.
- [x] CHK-FIX-005 [P1] The matrix axes of `plan.md` and the corpus row count are written in `scratch/corpus-report-baseline.txt`.
- [x] CHK-FIX-006 [P1] The corpus reads no process-wide state except the record-mode variable, and passes with that variable unset.
- [ ] CHK-FIX-007 [P1] Each evidence row of `acceptance-criteria.md` names the commit of its change.
<!-- /ANCHOR:fix-completeness -->

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No test or document of this packet holds a name outside the invented list of `plan.md`
- [x] CHK-031 [P0] No worker brief holds meeting content, an email address or a key, and no worker ran in the repository root
- [ ] CHK-032 [P1] No change reads or writes `config.json` outside the app's own dictionary save path
<!-- /ANCHOR:security -->

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-040 [P1] `spec.md`, `plan.md` and `tasks.md` name the same eleven changes C01 to C11
- [ ] CHK-041 [P1] `references/templates-and-vocabulary.md` says the dictionary applies to meetings
- [ ] CHK-042 [P2] `transcriber-app/fork/README.md` has a row or a line for each change
<!-- /ANCHOR:docs -->

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-050 [P1] Reports and worker returns live under `scratch/` of this packet
- [ ] CHK-051 [P1] `scratch/matcher-harness/` is removed once C01 holds its cases
<!-- /ANCHOR:file-org -->

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 12 | 2/12 |
| P1 Items | 13 | 0/13 |
| P2 Items | 1 | 0/1 |

**Verification Date**: 2026-12-06
<!-- /ANCHOR:summary -->

---
