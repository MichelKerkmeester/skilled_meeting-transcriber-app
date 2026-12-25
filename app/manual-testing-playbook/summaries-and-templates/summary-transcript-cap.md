---
title: "MUE-101 -- Transcript length guard"
description: "This scenario always records SKIP for MUE-101 because meeting_summary_max_transcript_characters has no control in Skilled Transcriber."
version: 1.0.0.0
---

# MUE-101 -- Transcript length guard

---

## 1. OVERVIEW

The transcript cap keeps a long transcript inside a character limit and names the characters that never reached the model. The key has no control in Skilled Transcriber. The global preconditions therefore require `SKIP` for this scenario whether the stored key is empty or already holds a value. The config-key behavior stays in the feature catalog.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.
- No running precondition can make this scenario eligible, because `meeting_summary_max_transcript_characters` has no app control.

- Feature ID: MUE-101
- Feature Name: Transcript length guard
- Scenario Objective: Always record `SKIP` with `meeting_summary_max_transcript_characters has no control in Skilled Transcriber`.
- Exact Prompt: `I want to keep a long transcript small before it goes to the model and see what was left out.`

### Exact Command Sequence

1. Record `SKIP` with `meeting_summary_max_transcript_characters has no control in Skilled Transcriber`. Do not execute any meeting or summary step.

### Expected Signals

- Outcome: `SKIP` with the reason `meeting_summary_max_transcript_characters has no control in Skilled Transcriber`.

### Evidence

The `SKIP` verdict and the reason above. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- Record `SKIP` always with `meeting_summary_max_transcript_characters has no control in Skilled Transcriber`. No behavior PASS rule exists.
- FAIL when any meeting or summary step executes or the verdict is not `SKIP` with that exact reason.

### Failure Triage

No running triage exists. The setting has no app control, so there is no scenario failure to diagnose.

---

## 3. TEST EXECUTION

- Run: do not execute meeting or summary steps. Record `SKIP` always with `meeting_summary_max_transcript_characters has no control in Skilled Transcriber`.
- Skip: record `SKIP` always with `meeting_summary_max_transcript_characters has no control in Skilled Transcriber`, whether the stored value is unset or already set.
- Undo: nothing to undo, because no running steps execute.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`summaries-and-templates/summary-transcript-cap.md`](../../feature-catalog/summaries-and-templates/summary-transcript-cap.md) | Feature catalog entry with the config-key behavior, source files and tests |

---

## 5. SOURCE METADATA

- Group: Summaries and templates
- Playbook ID: MUE-101
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `summaries-and-templates/summary-transcript-cap.md`
