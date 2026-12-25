---
title: "NOTE-003 -- Render a summary in the canonical Meeting markdown"
description: "This scenario covers rendering one meeting summary in the canonical Meeting layout without changing the live library."
version: 1.0.0.0
---

# NOTE-003 -- Render a summary in the canonical Meeting markdown

This document captures the realistic user-testing contract, current behavior, execution flow, source anchors and metadata for `NOTE-003`.

---

## 1. OVERVIEW

This scenario covers rendering one meeting summary in the canonical Meeting layout without changing the live library.

### Why This Matters

A deterministic renderer keeps every meeting's summary in the same section order, headings, dividers and owner/speaker grouping. A dry run makes sure the format can be checked without rewriting notes.

---

## 2. SCENARIO CONTRACT

Operators run the exact prompt and command sequence for `NOTE-003` and confirm the expected signals without contradictory evidence.

- Precondition: <id> uses the Meeting template and formattedNotes contains at least one non-empty recognized summary section, so render_body does not return the notes unchanged.
- Objective: check that `render_summary.py` prints the canonical sections in order, groups owners and speakers, is idempotent and changes nothing on a dry run while the unit tests pass
- Real user request: `Show meeting <id> in the canonical Meeting markdown format.`
- Prompt: `Render meeting <id> in the canonical Meeting markdown format.`
- Expected execution process: bash: python3 -I sk-cli--skilled-transcriber/tests/test_render_summary.py -> bash: python3 -I sk-cli--skilled-transcriber/scripts/render_summary.py <id> --scope body --output <scratch>/body.md -> bash: python3 -I sk-cli--skilled-transcriber/scripts/render_summary.py <id> --write --dry-run -> agent: check the section order, dividers and owner/speaker grouping in `<scratch>/body.md` and run the command a second time writing to `<scratch>/body-2.md` to compare
- Expected signals: Step 1 passes all tests, Step 2 exits 0 and prints any warnings to stderr, Step 3 makes no write, Step 4 reports unchanged or would-write with no library change and the second render matches the first
- Desired user-visible outcome: a plain-language reply that states the outcome first
- Pass/fail: PASS if every recognized template source section that has content once dividers and empty spacer headings are removed appears under its mapped heading in render_body's actual emission order. That order is Meeting Summary, In Short, Action Items, Progress Updates, Blockers, Discussion Points, Decisions Made, Notable Quotes and Meeting Feedback, omitting empty blocks. Every emitted heading has `***` immediately after it. Missing source sections are omitted with their `missing section: <key>` warnings. No heading is invented and no source text is lost. Owner and speaker groups are bold. Written notes are preserved. The second render is byte-identical. The non-writing dry run leaves live notes unchanged. FAIL if any of those criteria fails
- Failure Triage: Warnings naming missing sections or plain Discussion Points bullets come from the meeting's source notes; report them and do not invent headings. A golden mismatch points at `sk-cli--skilled-transcriber/scripts/render_summary.py` or the source notes format.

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
| NOTE-003 | Render a summary in the canonical Meeting markdown | Verify that one meeting renders in the canonical section order, is idempotent and writes nothing on a dry run | `Render meeting <id> in the canonical Meeting markdown format.` | 1. `bash: python3 -I sk-cli--skilled-transcriber/tests/test_render_summary.py` -> 2. `bash: python3 -I sk-cli--skilled-transcriber/scripts/render_summary.py <id> --scope body --output <scratch>/body.md` -> 3. `bash: python3 -I sk-cli--skilled-transcriber/scripts/render_summary.py <id> --write --dry-run` -> 4. `bash: render the same meeting again to <scratch>/body-2.md and compare` | Step 1 passes, Step 2 exits 0, Step 3 makes no write, Step 4 renders match and no live note changed | `<scratch>/body.md`, `<scratch>/body-2.md`, command outputs | PASS if every recognized template source section that has content once dividers and empty spacer headings are removed appears under its mapped heading in render_body's actual emission order of Meeting Summary, In Short, Action Items, Progress Updates, Blockers, Discussion Points, Decisions Made, Notable Quotes and Meeting Feedback, omitting empty blocks. Every emitted heading has `***` immediately after it. Missing source sections are omitted with their `missing section: <key>` warnings. No heading is invented and no source text is lost. Owner and speaker groups are bold. Written notes are preserved. The two renders are byte-identical. The non-writing dry run leaves live notes unchanged. FAIL otherwise | Warnings name missing sections or plain discussion bullets. Report them and do not invent headings. Check `tests/test_render_summary.py` and `sk-cli--skilled-transcriber/scripts/render_summary.py` on a mismatch. |

### Destructive Scope

This scenario writes only to `<scratch>`. It reads the live library through `transcriber-cli` and writes neither notes nor the database.

---

## 4. SOURCE FILES

### Playbook Sources

| File | Role |
|---|---|
| `manual-testing-playbook.md` | Root directory page and scenario summary |
| `../../feature-catalog/notes-and-templates/summary-renderer.md` | Feature-catalog source describing the implementation contract |

### Implementation And Test Anchors

| File | Role |
|---|---|
| `sk-cli--skilled-transcriber/scripts/render_summary.py` | Primary implementation anchor |
| `tests/test_render_summary.py` | Synthetic unit test |
| `references/templates-and-vocabulary.md` | Section 2, canonical layout and write rules |

Feature catalog entry: [Summary renderer](../../feature-catalog/notes-and-templates/summary-renderer.md)

Root playbook: [manual-testing-playbook.md](../manual-testing-playbook.md)

---

## 5. SOURCE METADATA

- Group: Notes and templates
- Playbook ID: NOTE-003
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `notes-and-templates/summary-format.md`
