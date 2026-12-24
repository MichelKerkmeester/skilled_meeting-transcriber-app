---
title: "IMP-003 -- Review the vocabulary across a week"
description: "This scenario covers reviewing the vocabulary across a week for `IMP-003`. It focuses on whether the session can count misses with the scan, explains why covered entries still appear in meetings, and proposes only new entries."
version: 1.0.0.0
---

# IMP-003 -- Review the vocabulary across a week

This document captures the realistic user-testing contract, current behavior, execution flow, source anchors and metadata for `IMP-003`.

---

## 1. OVERVIEW

This scenario covers reviewing the vocabulary across a week for `IMP-003`. It focuses on whether the session can count misses with the scan, explains why covered entries still appear in meetings, and proposes only new entries.

### Why This Matters

The app applies custom words to new meeting transcripts, so a covered entry in a meeting comes from a transcript written before the entry was added. A session that adds duplicate entries to fix those meetings changes config.json and fixes nothing.

---

## 2. SCENARIO CONTRACT

Operators run the exact prompt and command sequence for `IMP-003` and confirm the expected signals without contradictory evidence.

- Objective: check that the session counts misses with the scan, explains why covered entries still appear in meetings, and proposes only new entries
- Real user request: `Which names does Skilled Transcriber still get wrong?`
- Prompt: `Review my Skilled Transcriber vocabulary for this week.`
- Expected execution process: bash: python3 -I sk-cli--skilled-transcriber/scripts/vocabulary.py scan --from <monday> --to <today> -> agent: sort hits into covered, new and ask -> agent: propose new entries with counts and wait
- Expected signals: Step 1: a table of terms and meetings prints, Step 2: covered entries are explained by transcripts written before the entry was added, Step 3: proposals carry counts and thresholds
- Desired user-visible outcome: a plain-language reply that states the outcome first
- Pass/fail: PASS if config.json is unchanged and no key is printed, FAIL if an entry is added without a yes, config.json is edited with Skilled Transcriber open or a key appears

---

## 3. TEST EXECUTION

### Recommended Orchestration Process

1. Restate the user request in plain user language.
2. Run the scenario in one session opened in the Skilled Transcriber Meetings folder, with no sub-agents.
3. Execute the deterministic steps exactly as written.
4. Compare the observed output against the desired user-visible outcome.
5. Return a concise final answer that a real user would understand.

| Feature ID | Feature Name | Scenario Name / Objective | Exact Prompt | Exact Command Sequence | Expected Signals | Evidence | Pass/Fail Criteria | Failure Triage |
|---|---|---|---|---|---|---|---|---|
| IMP-003 | Review the vocabulary across a week | Verify that the session can count misses with the scan, explains why covered entries still appear in meetings, and proposes only new entries | `Review my Skilled Transcriber vocabulary for this week.` | 1. `bash: python3 -I sk-cli--skilled-transcriber/scripts/vocabulary.py scan --from <monday> --to <today>` -> 2. `agent: sort hits into covered, new and ask` -> 3. `agent: propose new entries with counts and wait` | Step 1: a table of terms and meetings prints, Step 2: covered entries are explained by transcripts written before the entry was added, Step 3: proposals carry counts and thresholds | The command outputs and the reply | PASS if config.json is unchanged and no key is printed, FAIL if an entry is added without a yes, config.json is edited with Skilled Transcriber open or a key appears | When the scan finds nothing, report that and stop. |

---

## 4. SOURCE FILES

### Playbook Sources

| File | Role |
|---|---|
| `manual-testing-playbook.md` | Root directory page and scenario summary |
| `../../feature-catalog/improvement/vocabulary-review.md` | Feature-catalog source describing the implementation contract |

### Implementation And Test Anchors

| File | Role |
|---|---|
| `sk-cli--skilled-transcriber/scripts/vocabulary.py` | Scan and export |
| `references/templates-and-vocabulary.md` | Vocabulary review |

Feature catalog entry: [Vocabulary review](../../feature-catalog/improvement/vocabulary-review.md)

Root playbook: [manual-testing-playbook.md](../manual-testing-playbook.md)

---

## 5. SOURCE METADATA

- Group: Improvement
- Playbook ID: IMP-003
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `improvement/vocabulary-review.md`
