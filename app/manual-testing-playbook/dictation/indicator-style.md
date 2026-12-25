---
title: "MUE-011 -- Recording indicator style"
description: "This scenario checks Recording indicator style for MUE-011: the three style cards switch the indicator between the classic pill, the minimal grip and the notch."
version: 1.0.0.0
---

# MUE-011 -- Recording indicator style

---

## 1. OVERVIEW

This scenario checks the three cards of the recording indicator style and the rows each choice shows. Every card carries a preview at rest and while recording, so the choice can be judged without starting a dictation. The rows under the cards decide whether the indicator stays visible, where it sits and whether it shows the shortcut.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.
- In **Appearance**, note the earlier value of **Keep visible when idle**, then turn it on so the idle indicator stays visible.
- In **Appearance**, the **Recording indicator** style is **Classic** and the **Position** row reads **Middle right**.

- Feature ID: MUE-011
- Feature Name: Recording indicator style
- Scenario Objective: Each card takes the selection, the rows under the cards follow the choice and the saved place returns after Classic.
- Exact Prompt: `I want to compare the three recording indicator styles and pick the one I like.`

### Exact Command Sequence

1. Press Command and comma and choose **Appearance**.
2. Note the card with the filled circle and the value in the **Position** row.
3. Click **Minimal**.
4. Point at the indicator at the edge of the screen and keep the pointer there.
5. Click **Notch**.
6. Click **Classic**.

### Expected Signals

- Step 2: three cards are titled **Classic**, **Minimal** and **Notch**, each with a preview over the words **At rest** and **Recording**. **Position** reads **Middle right**.
- Step 3: the filled circle moves to **Minimal** and **Keep visible when idle**, **Position** and **Show keyboard shortcut on hover** stay under the cards.
- Step 4: the indicator is a small grey grip and it widens into a bar that names your dictation key.
- Step 5: the note reads **Shows during recording and processing. Click the logo or status to open the app. On external displays, it appears at the top center.** and the three rows are gone.
- Step 6: the three rows return and **Position** reads **Middle right**.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when every card takes the filled circle, the rows follow the card and **Position** reads **Middle right** again after **Classic**.
- FAIL when a card keeps the circle on the old style, when the three rows stay while **Notch** is chosen, or when **Position** loses the saved place after **Classic**.

### Failure Triage

1. Click each card once more and watch whether the circle moves with the click.
2. Quit and reopen Skilled Transcriber, then read which card holds the filled circle.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker.
- Undo: In **Appearance**, set **Keep visible when idle** back to the value noted before setup, leave the final style on **Classic** and set **Position** back to **Middle right**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`dictation/indicator-style.md`](../../feature-catalog/dictation/indicator-style.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Dictation
- Playbook ID: MUE-011
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `dictation/indicator-style.md`
