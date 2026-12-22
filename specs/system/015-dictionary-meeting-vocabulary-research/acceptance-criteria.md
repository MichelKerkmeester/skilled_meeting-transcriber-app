---
title: "Acceptance Criteria: Dictionary and meeting vocabulary improvement research"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "dictionary meeting vocabulary acceptance criteria"
  - "dictionary corpus closure gate"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/015-dictionary-meeting-vocabulary-research"
    last_updated_at: "2026-12-06T16:11:54Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the acceptance criteria for this packet"
    next_safe_action: "Meet, waive or supersede the open criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-015-dictionary-meeting-vocabulary-research"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Acceptance Criteria: Dictionary and meeting vocabulary improvement research

<!-- SPECKIT_LEVEL: 2 -->

<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/015-dictionary-meeting-vocabulary-research
**Level:** 2
**Status:** Draft
**Date:** 2026-12-06
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`CORPUS` is `swift test --filter CustomWordCorpus`. `GATE` is the loop at `scripts/fork.sh:166-167` over every name in `TEST_FILTERS`. Every example word is invented.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the ten iteration files, When the review is done, Then `research/research.md` states a ranking method and `research/finding-review.md` holds a verdict for 134 findings | `rg -c '^### Ranking method' research/research.md` printed 1 and `rg -c '^\| Total \| .* \| 134 \|' research/finding-review.md` printed 1 on 2026-12-06 | Met | - |
| AC-002 | REQ-002 | Given the unchanged matcher, When `CORPUS` and `swift test --filter MeetingVocabularyCorpus` run, Then both print a line that ends in `passed` and record mode prints the same baseline strings the file holds | The two result lines and an empty diff of record-mode output against the baseline column. Observed 2026-12-06 on the tree with patches 0015 and 0016 applied, before any commit: `swift test --filter CustomWordCorpus` printed `Test run with 3 tests in 1 suite passed`, `swift test --filter MeetingVocabularyCorpus` printed `Test run with 4 tests in 1 suite passed`, and a record-mode rerun matched all 103 and 60 baseline rows | Met | - |
| AC-003 | REQ-003 | Given entry `Zorvanta` at 0.85, When the text is `- call Zorvanta`, a line break and `we ship friday`, Then the output still holds the line break and the word `we` | Corpus class `whitespace` reports 0 misses | Unmet | - |
| AC-004 | REQ-004 | Given entry `Zorvanta` with replacement `Zorvanta Labs`, When the text is `Zorvanta Labs shipped`, Then the output is the same text. Given entry `Halvern Inc.`, When the text is `we use Halvern Inc. today`, Then the output holds one period | Corpus class `doubled output` reports 0 misses | Unmet | - |
| AC-005 | REQ-005 | Given entry `Bekkerhuis` at 0.95, When the text is `Bekkerhuisweg 12` or `bekkerhuisje`, Then `weg` and `je` are in the output. Given entry `Zorvanta`, When the text is `Zorvantas fiets`, Then the `s` is in the output | Corpus class `ending` reports 0 misses and no class row is below `scratch/corpus-report-baseline.txt` | Unmet | - |
| AC-006 | REQ-006 | Given the final tree, When the store and the config model are compared with commit `dce2325`, Then no `CREATE TABLE`, no `ALTER TABLE` and no new settings key was added | `git diff dce2325 -- transcriber-app/native/TranscriberNative/Sources/TranscriberCore/DictationStore.swift` shows no `CREATE TABLE` or `ALTER TABLE` line, and the `CodingKeys` of `AppConfig` are unchanged | Unmet | - |
| AC-007 | REQ-007 | Given entry `Bekkerhuis` at 0.95, When a file that holds only the word is imported, Then the entry is still at 0.95 | A new test in `CustomWordDictionaryTests` passes and fails when the presence check is removed | Unmet | - |
| AC-008 | REQ-008 | Given a meeting with checkpoint rows and entry `zorvanta` with replacement `Zorvanta`, When it is recovered, Then the stored transcript holds `Zorvanta`. Given a resumed meeting whose first part holds `Zorvanta Labs` and an expansion entry, When it is recovered, Then the first part is unchanged | A new store test for both functions passes | Unmet | - |
| AC-009 | REQ-009 | Given entry `zorvanta`, When the text is `Zorvanta shipped it`, Then the output starts with `Zorvanta` | Corpus class `capital` reports 0 misses | Unmet | - |
| AC-010 | REQ-010 | Given entry `Öla`, When the text is `Ola zei`, Then the output is `Öla zei`. Given entry `Zorvanta`, When the text is `ask Zorvanta/Halvern today`, Then `Halvern` is in the output | Corpus classes `accent` and `separator` report 0 misses | Unmet | - |
| AC-011 | REQ-011 | Given the reference file, When it is searched for the stale claim, Then it is gone | `rg -c 'does not apply them to meeting transcripts' references/templates-and-vocabulary.md` prints 0 | Unmet | - |
| AC-012 | REQ-012 | Given the commits of C01 to C11, When each is checked out, Then `GATE` passes and the test count is written beside the commit | Eleven rows in `goal.md` section 4, each with a commit and a result line | Unmet | - |
| AC-013 | REQ-013 | Given questions Q1 to Q8, When the build starts, Then each has an answer line in `spec.md` | `grep -c '^- Answered, question Q[1-8]' spec.md` prints 8 | Unmet | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met` or `Unmet`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation:
the point of a waiver is that someone recorded the reasoning, so an unbacked
waiver is treated as an unmet criterion rather than as a pass.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** No

The review is done and nothing is built yet, so AC-002 blocks closure first.
<!-- /ANCHOR:closure -->
