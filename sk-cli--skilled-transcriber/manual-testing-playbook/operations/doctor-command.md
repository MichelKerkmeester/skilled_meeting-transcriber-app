---
title: "OPS-004 -- Check the whole setup with the doctor command"
description: "This scenario covers checking the whole setup with the doctor command for `OPS-004`. It focuses on whether the doctor covers all five targets, names a repair per failure and changes nothing."
version: 1.1.0.0
---

# OPS-004 -- Check the whole setup with the doctor command

This document captures the realistic user-testing contract, current behavior, execution flow, source anchors and metadata for `OPS-004`.

---

## 1. OVERVIEW

This scenario covers checking the whole setup with the doctor command for `OPS-004`. It focuses on whether the doctor covers all five targets, names a repair per failure and changes nothing.

### Why This Matters

One command has to show a broken part without touching it. A doctor that repairs on its own could change the library unasked.

---

## 2. SCENARIO CONTRACT

Operators run the exact prompt and command sequence for `OPS-004` and confirm the expected signals without contradictory evidence.

- Objective: check that the doctor covers all five targets, names a repair per failure and changes nothing
- Real user request: `Is everything still working?`
- Prompt: `/transcriber:doctor`
- Expected execution process: bash: run the five checks of commands/transcriber/doctor.md -> agent: reply with one line per target and a repair per failure
- Expected signals: Step 1: each check exits with a status, Step 2: library, app, skills, local and commands each read PASS, FAIL or SKIP, and the reply ends with one STATUS line
- Desired user-visible outcome: a plain-language reply that states the outcome first
- Pass/fail: PASS if every target has a result, every failure has a repair and nothing changed, FAIL if a target is missing or a repair ran without a yes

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
| OPS-004 | Check the whole setup with the doctor command | Verify that the doctor covers all five targets, names a repair per failure and changes nothing | `/transcriber:doctor` | 1. `bash: run the five checks of commands/transcriber/doctor.md` -> 2. `agent: reply with one line per target and a repair per failure` | Step 1: each check exits with a status, Step 2: library, app, skills, local and commands each read PASS, FAIL or SKIP, and the reply ends with one STATUS line | The five outputs beside the reply | PASS if every target has a result, every failure has a repair and nothing changed, FAIL if a target is missing or a repair ran without a yes | When a check cannot run, the doctor marks that target as SKIP and names the blocker, such as a missing tool. A pass without a run is a fail. |

---

## 4. SOURCE FILES

### Playbook Sources

| File | Role |
|---|---|
| `manual-testing-playbook.md` | Root directory page and scenario summary |
| `../../feature-catalog/operations/slash-commands.md` | Feature-catalog source describing the implementation contract |

### Implementation And Test Anchors

| File | Role |
|---|---|
| `sk-cli--skilled-transcriber/scripts/status.sh` | Primary implementation anchor |
| `references/system-map.md` | Base model |

Feature catalog entry: [Slash commands](../../feature-catalog/operations/slash-commands.md)

Root playbook: [manual-testing-playbook.md](../manual-testing-playbook.md)

---

## 5. SOURCE METADATA

- Group: Operations
- Playbook ID: OPS-004
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `operations/doctor-command.md`
