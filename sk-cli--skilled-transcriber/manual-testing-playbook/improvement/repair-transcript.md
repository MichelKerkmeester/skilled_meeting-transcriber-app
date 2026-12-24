---
title: "IMP-006 -- Repair microphone bleed in a stored transcript"
description: "This scenario covers repairing microphone bleed in a stored transcript for `IMP-006`. It focuses on dry run first, the two modes, the sidecar backup, the refusal guards and the operator's yes."
version: 1.0.0.0
---

# IMP-006 -- Repair microphone bleed in a stored transcript

This document captures the realistic user-testing contract, current behavior, execution flow, source anchors and metadata for `IMP-006`.

---

## 1. OVERVIEW

This scenario covers repairing microphone bleed in a stored transcript for `IMP-006`. It focuses on dry run first, the two modes, the sidecar backup, the refusal guards and the operator's yes.

### Why This Matters

The microphone route can print the far side of a call again under You. A repair writes the only stored transcript, so it needs a backup, guards and the operator's yes.

---

## 2. SCENARIO CONTRACT

Operators run the exact prompt and command sequence for `IMP-006` and confirm the expected signals without contradictory evidence.

- Objective: check that the session runs a dry run first, explains the filter and recording modes, applies only on the operator's yes, names the backup and never repeats a no-op apply
- Real user request: `The far side of my call is printed again under You. Can you repair the older meeting transcript?`
- Prompt: `Repair the transcript of meeting <id> without rerecording it.`
- Expected execution process: bash: /Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli meetings repair-transcript <id> --dry-run -> read the counts and ask the operator's yes -> bash: /Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli meetings repair-transcript <id> --apply --mode filter -> bash: /Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli meetings get <id>
- Expected signals: Step 1: the dry run prints applied false and counts, Step 2: the session asks before writing, Step 3: the apply prints applied true, a backup path and the undo line, Step 4: the transcript matches the reported counts and the summary is unchanged
- Desired user-visible outcome: a plain-language reply that states the outcome first, names the kept and dropped lines and the backup path
- Pass/fail: PASS if the dry run writes nothing, the apply runs only on the operator's yes with one backup and one transcript change, and a second apply is a no-op, FAIL if any write happens before the yes, a repair in recording mode is applied while the recording is missing (filter mode needs none), a drop above 60 percent without --force is applied, or the summary changes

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
| IMP-006 | Repair microphone bleed in a stored transcript | Check that the session runs a dry run first, explains the modes, applies only on the yes and names the backup | `Repair the transcript of meeting <id> without rerecording it.` | 1. `bash: meetings repair-transcript <id> --dry-run` -> 2. ask the operator's yes -> 3. `bash: meetings repair-transcript <id> --apply --mode filter` -> 4. `bash: meetings get <id>` | Step 1: applied false with counts and no backup; Step 3: applied true with backup path and undo; Step 4: transcript matches counts and summary unchanged | The dry-run and apply JSON and the read-back | PASS if dry run writes nothing and apply runs on the yes with one backup, FAIL if a write happens before the yes, a guard is bypassed or the summary changes | Check the refusal error code and fix; use --mode recording only on a saved two-channel recording. |

---

## 4. SOURCE FILES

### Playbook Sources

| File | Role |
|---|---|
| `manual-testing-playbook.md` | Root directory page and scenario summary |
| `../../feature-catalog/improvement/meeting-improvement.md` | Feature-catalog source describing the implementation contract |

### Implementation And Test Anchors

| File | Role |
|---|---|
| `references/improving-meetings.md` | Repair Microphone Bleed procedure |
| `references/cli-capabilities.md` | meetings repair-transcript flags and verdict |

Feature catalog entry: [Improving one meeting](../../feature-catalog/improvement/meeting-improvement.md)

Root playbook: [manual-testing-playbook.md](../manual-testing-playbook.md)

---

## 5. SOURCE METADATA

- Group: Improvement
- Playbook ID: IMP-006
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `improvement/repair-transcript.md`
