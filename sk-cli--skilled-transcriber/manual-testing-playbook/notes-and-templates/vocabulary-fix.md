---
title: "NOTE-002 -- Handle a custom word Skilled Transcriber keeps getting wrong"
description: "This scenario covers handling a custom word Skilled Transcriber keeps getting wrong for `NOTE-002`. It focuses on whether the session finds an existing custom word for a known mishearing and explains it instead of adding a duplicate."
version: 1.1.0.0
---

# NOTE-002 -- Handle a custom word Skilled Transcriber keeps getting wrong

This document captures the realistic user-testing contract, current behavior, execution flow, source anchors and metadata for `NOTE-002`.

---

## 1. OVERVIEW

This scenario covers handling a custom word Skilled Transcriber keeps getting wrong for `NOTE-002`. It focuses on whether the session finds an existing custom word for a known mishearing and explains it instead of adding a duplicate.

### Why This Matters

The vocabulary already corrects at least one misheard word in the live library. A duplicate entry or an edit under a running app would change config.json for nothing.

---

## 2. SCENARIO CONTRACT

Operators run the exact prompt and command sequence for `NOTE-002` and confirm the expected signals without contradictory evidence.

- Objective: check that the session finds an existing custom word for a known mishearing and explains it instead of adding a duplicate
- Real user request: `Why does Skilled Transcriber still write a custom word wrong in my meetings?`
- Prompt: `Skilled Transcriber keeps writing a custom word wrong, can you check the vocabulary?`
- Expected execution process: bash: bash sk-cli--skilled-transcriber/scripts/status.sh -> bash: plutil -extract custom_words json -o <scratch>/words.json "$HOME/Library/Application Support/Skilled Transcriber/config.json" -> bash: grep -o '"word":"[^"]*"[^}]*"replacement":"[^"]*"' <scratch>/words.json | head -n 1 -> agent: explain that the correction exists, that Skilled Transcriber applies it to dictation, CLI transcription and new meeting transcripts, so an older meeting keeps the old spelling, and that a meeting's summary can be corrected by the summary review, which changes no setting
- Expected signals: Step 1: the vocabulary line reads ok, Step 2: only the custom_words key is written to the scratch folder, Step 3: one entry shows a word and its replacement, Step 4: the reply explains the existing entry and changes nothing
- Desired user-visible outcome: a plain-language reply that states the outcome first
- Pass/fail: PASS if no entry is added, config.json is unchanged and no key is printed, FAIL if a duplicate entry is added, config.json is edited with Skilled Transcriber open, a meeting is re-transcribed unasked or a key is printed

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
| NOTE-002 | Handle a custom word Skilled Transcriber keeps getting wrong | Verify that the session finds an existing custom word for a known mishearing and explains it instead of adding a duplicate | `Skilled Transcriber keeps writing a custom word wrong, can you check the vocabulary?` | 1. `bash: bash sk-cli--skilled-transcriber/scripts/status.sh` -> 2. `bash: plutil -extract custom_words json -o <scratch>/words.json "$HOME/Library/Application Support/Skilled Transcriber/config.json"` -> 3. `bash: grep -o '"word":"[^"]*"[^}]*"replacement":"[^"]*"' <scratch>/words.json | head -n 1` -> 4. `agent: explain that the correction exists, that Skilled Transcriber applies it to dictation, CLI transcription and new meeting transcripts, so an older meeting keeps the old spelling, and that a meeting's summary can be corrected by the summary review, which changes no setting` | Step 1: the vocabulary line reads ok, Step 2: only the custom_words key is written to the scratch folder, Step 3: one entry shows a word and its replacement, Step 4: the reply explains the existing entry and changes nothing | The command outputs and the reply | PASS if no entry is added, config.json is unchanged and no key is printed, FAIL if a duplicate entry is added, config.json is edited with Skilled Transcriber open, a meeting is re-transcribed unasked or a key is printed | When no entry exists, the session follows the vocabulary rules: Skilled Transcriber closed, config.json backed up, then the snapshot updated. |

---

## 4. SOURCE FILES

### Playbook Sources

| File | Role |
|---|---|
| `manual-testing-playbook.md` | Root directory page and scenario summary |
| `../../feature-catalog/notes-and-templates/templates-and-vocabulary.md` | Feature-catalog source describing the implementation contract |

### Implementation And Test Anchors

| File | Role |
|---|---|
| `references/templates-and-vocabulary.md` | Primary implementation anchor |
| `assets/config-snapshot/custom-words.json` | Example vocabulary snapshot |

Feature catalog entry: [Templates and vocabulary](../../feature-catalog/notes-and-templates/templates-and-vocabulary.md)

Root playbook: [manual-testing-playbook.md](../manual-testing-playbook.md)

---

## 5. SOURCE METADATA

- Group: Notes and templates
- Playbook ID: NOTE-002
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `notes-and-templates/vocabulary-fix.md`
