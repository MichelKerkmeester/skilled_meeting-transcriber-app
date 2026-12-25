---
title: "NOTE-004 -- Plan a batch resummarize without writing"
description: "This scenario covers target discovery, template mapping and validation for batch resummarizing without changing the live library."
version: 1.0.0.0
---

# NOTE-004 -- Plan a batch resummarize without writing

This document captures the realistic user-testing contract, current behavior, execution flow, source anchors and metadata for `NOTE-004`.

---

## 1. OVERVIEW

This scenario covers target discovery, template mapping and validation for batch resummarizing without changing the live library.

### Why This Matters

A template update can touch many meetings. Listing the targets, mapping the stand-up folder to Daily and running the synthetic validation before any write keeps the batch predictable and protects excluded meetings.

---

## 2. SCENARIO CONTRACT

Operators run the exact prompt and command sequence for `NOTE-004` and confirm the expected signals without contradictory evidence.

- Objective: confirm the helper lists targets without writing, maps the stand-up folder to Daily, and its tests cover validation and mapping
- Real user request: `What would re-summarizing all meetings with the updated templates touch, excluding meeting <id>?`
- Prompt: `List the batch resummarization targets for the updated templates, excluding meeting <id>, without changing anything.`
- Expected execution process: bash: python3 -I sk-cli--skilled-transcriber/tests/test_resummarize_meetings.py -> bash: python3 -I sk-cli--skilled-transcriber/scripts/resummarize_meetings.py --list --exclude <id> --print-ids -> agent: report the target_count, daily and meeting counts and confirm no writes
- Expected signals: Step 1 passes all tests, Step 2 exits 0 and prints target_count, daily, meeting and ids without meeting content, Step 3 confirms nothing changed
- Desired user-visible outcome: a plain-language reply that states the outcome first
- Pass/fail: PASS if all tests pass, the list counts match the live library without an excluded ID and no note, transcript or template metadata changed, FAIL otherwise
- Failure Triage: A count mismatch points at an empty transcript or excluded ID; run `--list --print-ids` and check the flag. Do not run `--generate` or `--apply-notes` inside this scenario.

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
| NOTE-004 | Plan a batch resummarize without writing | Verify target counts and template mapping for batch resummarizing without a write | `List the batch resummarization targets for the updated templates, excluding meeting <id>, without changing anything.` | 1. `bash: python3 -I sk-cli--skilled-transcriber/tests/test_resummarize_meetings.py` -> 2. `bash: python3 -I sk-cli--skilled-transcriber/scripts/resummarize_meetings.py --list --exclude <id> --print-ids` -> 3. `agent: report counts and confirm no writes` | Step 1 passes, Step 2 exits 0 with target_count/daily/meeting/ids and no content, Step 3 confirms no changes | command outputs and reply | PASS if tests pass, counts match live library excluding the ID and no data changed; FAIL otherwise | A count mismatch points at empty transcripts or the exclude flag; do not run generate or apply in this scenario. |

### Destructive Scope

This scenario is read-only and writes nothing.

---

## 4. SOURCE FILES

### Playbook Sources

| File | Role |
|---|---|
| `manual-testing-playbook.md` | Root directory page and scenario summary |
| `../../feature-catalog/notes-and-templates/batch-resummarize.md` | Feature-catalog source describing the implementation contract |

### Implementation And Test Anchors

| File | Role |
|---|---|
| `sk-cli--skilled-transcriber/scripts/resummarize_meetings.py` | Primary implementation anchor |
| `tests/test_resummarize_meetings.py` | Synthetic unit test |
| `references/batch-resummarize.md` | Full workflow and safety rules |

Feature catalog entry: [Batch resummarize](../../feature-catalog/notes-and-templates/batch-resummarize.md)

Root playbook: [manual-testing-playbook.md](../manual-testing-playbook.md)

---

## 5. SOURCE METADATA

- Group: Notes and templates
- Playbook ID: NOTE-004
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `notes-and-templates/batch-resummarize.md`
