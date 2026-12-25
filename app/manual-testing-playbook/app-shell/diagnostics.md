---
title: "MUE-202 -- Diagnostic incident reports"
description: "This scenario checks Diagnostic incident reports for MUE-202: the manual report sheet shows an anonymized issue to review before a browser opens."
version: 1.0.0.0
---

# MUE-202 -- Diagnostic incident reports

---

## 1. OVERVIEW

This scenario checks the report sheet behind **Open report** on **About** and the two buttons that close it. An automatic incident cannot be created on purpose, so only the manual report path is checked here.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.
- A default web browser is set in macOS.

- Feature ID: MUE-202
- Feature Name: Diagnostic incident reports
- Scenario Objective: Confirm that the manual report sheet shows an anonymized report and that both buttons close it.
- Exact Prompt: `I want to open a problem report from the About page and read what it would send.`

### Exact Command Sequence

1. Click **Settings** in the sidebar, then choose **About** in the Settings page section navigation.
2. Find the **Support** card and its **Report a problem** row.
3. Click **Open report**.
4. Scroll the report body to its end.
5. Click **Open GitHub issue**.
6. Return to Skilled Transcriber and click **Open report** again.
7. Click **Not now**.

### Expected Signals

- Step 3: a sheet opens titled **Report a problem** with a note about the anonymized report and a scrolling body of text.
- Step 4: the body ends with the anonymized diagnostics list and an incident id.
- Step 5: the sheet closes and the default browser opens a GitHub page.
- Step 7: the sheet closes and **About** is shown again.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the sheet shows the anonymized report and its buttons close it, with the browser opening from **Open GitHub issue**.
- FAIL when no sheet opens from **Open report** or the report body is empty or a button leaves the sheet on screen.

### Failure Triage

1. Check the **Support** card shows the **Report a problem** row with an **Open report** button, since the sheet comes only from that action.
2. Click **Open report** again after a short wait, in case an earlier sheet is still dismissing.
3. Quit and reopen Skilled Transcriber and repeat step 3.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the default web browser does not open.
- Undo: Nothing to undo. Both buttons close the sheet and nothing is saved.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/diagnostics.md`](../../feature-catalog/app-shell/diagnostics.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-202
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/diagnostics.md`
