---
title: "Goal: Dictionary and meeting vocabulary improvement research"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "dictionary meeting vocabulary research goal"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/015-dictionary-meeting-vocabulary-research"
    last_updated_at: "2026-12-06T15:22:26Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the durable directive"
    next_safe_action: "Execute against the completion criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "[SESSION-ID]"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
# Goal: Dictionary and meeting vocabulary improvement research

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Make the Skilled Transcriber fork dictionary keep word endings and never delete or double text, as eleven corpus-proven changes built from the reviewed research, with six further changes held for the operator's decision.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | The two corpora land before any change to the matcher, and every baseline row is printed by record mode, never typed |
| D2 | Each change is one commit under the fork model in force when it is built, and it is accepted only when no corpus class falls below its baseline |
| D3 | No change alters the database schema or adds a settings key. Only C14, C15 and C17 may add an optional dictionary field |
| D4 | Tests, briefs and documents use the invented word list of `plan.md` and never a real name, meeting text or email address |
| D5 | Workers write one change in a copy of its files. Commits, pushes, installs, the gate run that counts and operator decisions are never delegated |
| D6 | C12 to C17 are not built until their question in `spec.md` carries an operator answer |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `swift test --filter CustomWordCorpus` and `swift test --filter MeetingVocabularyCorpus` each print a line that ends in `passed`, and `grep -c 'CustomWordCorpusTests\|MeetingVocabularyCorpusTests' scripts/fork.sh` prints 2
- [ ] The corpus report prints 0 misses for the classes `whitespace`, `doubled output`, `capital`, `accent`, `separator` and `ending`, and no class row is below `scratch/corpus-report-baseline.txt` of this packet
- [ ] With entry `Bekkerhuis` at 0.95 the matcher returns `Bekkerhuisweg 12` for `Bekkerhuisweg 12`, and with entry `Zorvanta` it returns `Zorvantas fiets` for `Zorvantas fiets`
- [ ] An import of a file that holds only the word `Bekkerhuis` leaves an existing `Bekkerhuis` entry at 0.95, proven by a test in `CustomWordDictionaryTests`
- [ ] `swift test` over the whole filter list of `scripts/fork.sh` prints a `passed` line for every suite after each of the eleven commits C01 to C11
- [ ] `rg -c 'does not apply them to meeting transcripts' references/templates-and-vocabulary.md` prints 0
- [ ] `grep -c '^- Answered, question Q[1-8]' spec.md` of this packet prints 8
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is VOLATILE. It is not part of the directive, it is not copied
into the objective, and it is expected to grow. Progress, evidence, deviations
and findings belong here.

### Progress

| Item | State | Evidence |
|------|-------|----------|
| Ten research iterations | Done | ten narratives match `research/iterations/iteration-0??.md` |
| Review of the research | Done | `research/finding-review.md`: 116 confirmed, 6 corrected, 6 downgraded, 6 unconfirmed of 134 |
| Synthesis rewritten | Done | `research/research.md`, with the first version kept as `research/research-v1.md` |
| Plan for C01 to C17 | Done | `plan.md` Change Catalog, 2026-12-06 |
| Build | In progress | Q1, Q2 and Q7 answered on 2026-12-06. C01 and C02 are built as fork patches 0015 and 0016 and wait for a commit. Whole gate 771 tests in 37 suites passed. C03 onward waits for the conversion in packet 010 and the open answers |

### Deviations and findings

| Item | Note |
|------|------|
| Loop closeout failed its findings invariant | It cannot pass without editing a write-once iteration file. The reason and the tooling proposal are in `implementation-summary.md` |
| Planning defaults | The plan follows the recommended answers to Q1 to Q8 of `spec.md`. Amend this goal if the operator answers another way |
| Fork model in force | Stacked patches, as of 2026-12-06. Patches 0001 to 0014 are committed and stay byte-identical. The two corpora land as patches 0015 and 0016, test files only, with no `markers.json` entry. Work runs on the current branch `main`, as the operator's brief for this slice directs, with no commit, push or install. |
| Open question: fork model | Packet 010 is being revised from stacked patches to a tree that is the source. `plan.md` states both forms. Write the model in force here as a row `Fork model in force` before the first build task |
| Goal rewritten | The first goal was research only, with decision D1 "the packet researches only". The operator asked on 2026-12-06 to plan the final recommendations, so the directive now covers the build |
<!-- /ANCHOR:log -->
