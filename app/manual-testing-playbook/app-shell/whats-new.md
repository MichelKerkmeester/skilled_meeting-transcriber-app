---
title: "MUE-199 -- What's New in Skilled Transcriber"
description: "This scenario checks What's New in Skilled Transcriber for MUE-199: the menu item opens the latest tour on its first step and moves through it."
version: 1.0.0.0
---

# MUE-199 -- What's New in Skilled Transcriber

---

## 1. OVERVIEW

This scenario checks that **What's New in Skilled Transcriber** opens the feature tour on its first step and that the callout buttons move through the steps. The menu item is the only way to replay the tour once the automatic invitation is gone.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.
- Onboarding is finished, because the tour waits for a finished onboarding.
- No feature tour is open.

- Feature ID: MUE-199
- Feature Name: What's New in Skilled Transcriber
- Scenario Objective: Confirm that the menu command opens the tour at `1 of 10` and that **Next** and **Skip** work.
- Exact Prompt: `I want to open the what's new tour from the menu and step through it.`

### Exact Command Sequence

1. Open the application menu in the menu bar.
2. Choose **What's New in Skilled Transcriber**.
3. Click **Next**.
4. Click **Back**.
5. Click **Skip**.
6. Click **Dictations** in the sidebar.

### Expected Signals

- Step 2: the dashboard window comes forward with **Meetings** selected in the sidebar.
- Step 2: a dimmed overlay shows a callout with **Granola import**, **Import your Granola conversations** and `1 of 10`, above the buttons **Skip** and **Next**.
- Step 3: the callout shows **Chat**, **Ask your meetings** and `2 of 10`, with a **Back** button beside **Skip** and **Next**.
- Step 4: the callout returns to `1 of 10` and the **Back** button disappears.
- Step 5: the overlay disappears.
- Step 6: the Dictations page opens normally.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the callout opens on `1 of 10` and **Next** moves it to `2 of 10` with a **Back** button and **Skip** closes the overlay.
- FAIL when the menu item leaves the dashboard unchanged or the callout never shows a numbered step or **Skip** leaves the overlay on screen.

### Failure Triage

1. Check that onboarding is finished, because an unfinished onboarding takes the command to the onboarding screen instead.
2. Quit and reopen Skilled Transcriber, then choose **What's New in Skilled Transcriber** again.
3. Click **Next** until the counter reaches `10 of 10`, where the button reads **Done**.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example onboarding is not finished.
- Undo: Click **Skip** if the overlay is still open. Nothing else changed.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/whats-new.md`](../../feature-catalog/app-shell/whats-new.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-199
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/whats-new.md`
