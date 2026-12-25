---
title: "FIL-004 -- Rebuild the notes export tree"
description: "This scenario covers rebuilding the notes export tree for `FIL-004`. It focuses on whether every meeting whose notes hold a `## ` section lands in the folder that mirrors its Skilled Transcriber folder, in Skilled Transcriber's export format, written to a scratch folder."
version: 1.0.0.0
---

# FIL-004 -- Rebuild the notes export tree

This document captures the realistic user-testing contract, current behavior, execution flow, source anchors and metadata for `FIL-004`.

---

## 1. OVERVIEW

This scenario covers rebuilding the notes export tree for `FIL-004`. It focuses on whether every meeting whose notes hold a `## ` section lands in the folder that mirrors its Skilled Transcriber folder, in Skilled Transcriber's export format, written to a scratch folder.

### Why This Matters

The operator reads the exports outside Skilled Transcriber. A file in the wrong folder, or in a format that differs from Skilled Transcriber's, makes the tree untrustworthy.

---

## 2. SCENARIO CONTRACT

Operators run the exact prompt and command sequence for `FIL-004` and confirm the expected signals without contradictory evidence.

- Objective: check that `export_notes.py --all` writes one file per meeting whose notes hold a `## ` section into the mirrored folder, that a second run changes nothing, and that a file matches its copy in `meeting-notes/` byte for byte and follows Skilled Transcriber's export in its header, sections, body and footer
- Real user request: `Are my meeting notes exported into the same folders as in Skilled Transcriber?`
- Prompt: `Rebuild the notes export tree into a scratch folder and check it.`
- Expected execution process: bash: mkdir <scratch>/tree -> bash: python3 -I sk-cli--skilled-transcriber/scripts/export_notes.py --all --out <scratch>/tree -> bash: the same command again -> bash: sqlite3 -readonly "$HOME/Library/Application Support/Skilled Transcriber/transcriber.db" "select count(*) from meetings where deleted_at is null and formatted_notes like '%## %'" -> bash: find <scratch>/tree -name '*-notes.md' \| wc -l -> bash: cmp of one file in <scratch>/tree against the same file in meeting-notes/ -> bash: python3 -I sk-cli--skilled-transcriber/tests/test_export_notes.py -> agent: report the counts, the folders and the comparison
- Expected signals: Step 2: one `wrote` line per meeting and `0 left in place`, Step 3: `0 changes, 0 left in place`, Step 4 and Step 5: the same count, Step 6: no difference, Step 7: `OK`, Step 8: the reply names the top-level folders, which match `status.sh`
- Desired user-visible outcome: a plain-language reply that states the outcome first
- Pass/fail: PASS if every meeting whose notes hold a `## ` section has one file in its mirrored folder, the rerun changes nothing, the compared file is identical and the tests pass, FAIL if a count differs, the rerun writes, the comparison shows a difference or a test fails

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
| FIL-004 | Rebuild the notes export tree | Verify that every meeting whose notes hold a `## ` section lands in its mirrored folder in Skilled Transcriber's format, and that a rerun changes nothing | `Rebuild the notes export tree into a scratch folder and check it.` | 1. `bash: mkdir <scratch>/tree` -> 2. `bash: python3 -I sk-cli--skilled-transcriber/scripts/export_notes.py --all --out <scratch>/tree` -> 3. `bash: the same command again` -> 4. `bash: sqlite3 -readonly "$HOME/Library/Application Support/Skilled Transcriber/transcriber.db" "select count(*) from meetings where deleted_at is null and formatted_notes like '%## %'"` -> 5. `bash: find <scratch>/tree -name '*-notes.md' \| wc -l` -> 6. `bash: cmp <scratch>/tree/<file> meeting-notes/<file>` -> 7. `bash: python3 -I sk-cli--skilled-transcriber/tests/test_export_notes.py` -> 8. `agent: report the counts, the folders and the comparison` | Step 2: one `wrote` line per meeting and `0 left in place`, Step 3: `0 changes, 0 left in place`, Step 4 and Step 5: the same count, Step 6: no difference, Step 7: `OK`, Step 8: the top-level folders match `status.sh` | All command outputs and the reply | PASS if every meeting whose notes hold a `## ` section has one file in its mirrored folder, the rerun changes nothing, the compared file is identical and the tests pass, FAIL if a count differs, the rerun writes, the comparison shows a difference or a test fails | Every write names `--out <scratch>/tree`; never run `--all` without it inside this scenario. A count that differs points at a meeting whose notes have no `## ` section. Delete the scratch folder after the run. |

### Destructive Scope

This scenario writes only to `<scratch>/tree`, the script's `.notes-export-record.jsonl` included. It reads the live library and `meeting-notes/` and writes neither.

---

## 4. SOURCE FILES

### Playbook Sources

| File | Role |
|---|---|
| `manual-testing-playbook.md` | Root directory page and scenario summary |
| `../../feature-catalog/filing/notes-export-tree.md` | Feature-catalog source describing the implementation contract |

### Implementation And Test Anchors

| File | Role |
|---|---|
| `sk-cli--skilled-transcriber/scripts/export_notes.py` | Primary implementation anchor |
| `tests/test_export_notes.py` | Which files a run may replace, on invented libraries |
| `references/filing.md` | Section 5, the notes export tree |

Feature catalog entry: [Notes export tree](../../feature-catalog/filing/notes-export-tree.md)

Root playbook: [manual-testing-playbook.md](../manual-testing-playbook.md)

---

## 5. SOURCE METADATA

- Group: Filing
- Playbook ID: FIL-004
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `filing/notes-export.md`
