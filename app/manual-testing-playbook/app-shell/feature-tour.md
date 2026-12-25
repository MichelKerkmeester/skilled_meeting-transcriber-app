---
title: "MUE-205 -- Feature tour"
description: "This scenario checks Feature tour for MUE-205: a tour started from the menu bar dims the dashboard, points at one control per step and moves on with the step buttons"
version: 1.0.0.0
---

# MUE-205 -- Feature tour

---

## 1. OVERVIEW

This scenario checks that a tour started from the menu bar dims the dashboard, shows a callout with its step position and moves on with the step buttons. The tour is how the app explains its newest screens, so a stuck callout leaves a user staring at a page they cannot read.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is open and has finished onboarding, so the dashboard opens.
- No tour overlay and no tour invitation is on screen.

- Feature ID: MUE-205
- Feature Name: Feature tour
- Scenario Objective: The menu bar item starts the tour, the callout counts its steps and the skip and close buttons end it.
- Exact Prompt: `I want to replay the walkthrough and move through its steps.`

### Exact Command Sequence

1. Click the Skilled Transcriber icon in the menu bar.
2. Choose **What's new in Skilled Transcriber**.
3. Click **Next**.
4. Click **Back**.
5. Click **Skip**.
6. Click the Skilled Transcriber icon in the menu bar and choose **What's new in Skilled Transcriber** again.
7. Click the close button whose help text reads **End walkthrough**.

### Expected Signals

- Step 1: the menu bar menu opens with **What's new in Skilled Transcriber** among its items.
- Step 2: the dashboard window comes forward on the **Meetings** page, dimmed, with a callout that reads **Granola import**, **Import your Granola conversations** and `1 of 10`.
- Step 3: the callout reads **Chat**, **Ask your meetings** and `2 of 10`, a **Back** button shows and the chat window opens on Chat while the dashboard behind keeps **Meetings** selected (no Chat row is selected in the sidebar).
- Step 4: the callout reads `1 of 10` again and **Back** is gone.
- Step 5: the dimming and the callout disappear and the dashboard responds to a click.
- Step 6: the same first callout shows `1 of 10` again.
- Step 7: the overlay closes and the dashboard responds to a click.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the callout shows its position on every step, **Next** and **Back** change the position and **Skip** plus the close button remove the overlay
- FAIL when no callout opens from the menu bar, the position does not change with **Next** or **Back** or the overlay stays after **Skip**

### Failure Triage

1. Click the Skilled Transcriber icon in the menu bar and check that **What's new in Skilled Transcriber** is listed.
2. Click the close button whose help text reads **End walkthrough** and start the tour again.
3. Quit and reopen Skilled Transcriber and start the tour again.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example onboarding is not complete and the menu bar item starts no tour.
- Undo: Click **Skip** or the close button whose help text reads **End walkthrough** if the overlay is still on screen.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/feature-tour.md`](../../feature-catalog/app-shell/feature-tour.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-205
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/feature-tour.md`
