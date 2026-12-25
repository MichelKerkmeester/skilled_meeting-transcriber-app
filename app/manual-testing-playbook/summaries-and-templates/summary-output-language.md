---
title: "MUE-100 -- Summary output language"
description: "This scenario always records SKIP for MUE-100 because meeting_summary_output_language has no control in Skilled Transcriber."
version: 1.0.0.0
---

# MUE-100 -- Summary output language

---

## 1. OVERVIEW

The output language key adds one sentence to the template prompt so the model writes the notes in a chosen language. The key has no control in Skilled Transcriber. The global preconditions therefore require `SKIP` for this scenario whether the stored key is empty or already holds a value. The config-key behavior stays in the feature catalog.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.
- No running precondition can make this scenario eligible, because `meeting_summary_output_language` has no app control.

- Feature ID: MUE-100
- Feature Name: Summary output language
- Scenario Objective: Always record `SKIP` with `meeting_summary_output_language has no control in Skilled Transcriber`.
- Exact Prompt: `I want my meeting notes written in another language while the transcript stays as it was.`

### Exact Command Sequence

1. Record `SKIP` with `meeting_summary_output_language has no control in Skilled Transcriber`. Do not execute any meeting or summary step.

### Expected Signals

- Outcome: `SKIP` with the reason `meeting_summary_output_language has no control in Skilled Transcriber`.

### Evidence

The `SKIP` verdict and the reason above. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- Record `SKIP` always with `meeting_summary_output_language has no control in Skilled Transcriber`. No behavior PASS rule exists.
- FAIL when any meeting or summary step executes or the verdict is not `SKIP` with that exact reason.

### Failure Triage

No running triage exists. The setting has no app control, so there is no scenario failure to diagnose.

---

## 3. TEST EXECUTION

- Run: do not execute meeting or summary steps. Record `SKIP` always with `meeting_summary_output_language has no control in Skilled Transcriber`.
- Skip: record `SKIP` always with `meeting_summary_output_language has no control in Skilled Transcriber`, whether the stored value is unset or already set.
- Undo: nothing to undo, because no running steps execute.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`summaries-and-templates/summary-output-language.md`](../../feature-catalog/summaries-and-templates/summary-output-language.md) | Feature catalog entry with the config-key behavior, source files and tests |

---

## 5. SOURCE METADATA

- Group: Summaries and templates
- Playbook ID: MUE-100
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `summaries-and-templates/summary-output-language.md`
