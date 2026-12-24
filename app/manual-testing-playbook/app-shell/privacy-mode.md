---
title: "MUE-201 -- Privacy mode"
description: "This scenario checks Privacy mode for MUE-201: the Meetings switch shows its notice and survives a page change."
version: 1.0.0.0
---

# MUE-201 -- Privacy mode

---

## 1. OVERVIEW

This scenario checks that the **Privacy** switch in the search row of the Meetings page turns on the notice about saved activity. Dictations and other captured activity are refused while the switch is on, so the visible effect is the notice under the search row.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.
- The **Privacy** switch in the search row of **Meetings** is off.

- Feature ID: MUE-201
- Feature Name: Privacy mode
- Scenario Objective: Confirm that the **Privacy** switch shows the notice about saved activity and that it survives a page change.
- Exact Prompt: `I want to turn on privacy mode and see what it says it will save.`

### Exact Command Sequence

1. Click **Meetings** in the sidebar.
2. Find the **Privacy** switch at the right end of the search row, with its word or with the glyph alone, and note the position of its switch.
3. Turn the switch on.
4. Click **Dictations** in the sidebar.
5. Click **Meetings** in the sidebar.
6. Turn the **Privacy** switch off.

### Expected Signals

- Step 2: the search row shows **Privacy** with a switch in the off position.
- Step 3: the switch moves to the on position and a line appears under the search row reading **Only meetings and their recordings are saved on this Mac. Cotypist is paused.**
- Step 4: the Dictations page opens normally.
- Step 5: the switch is still on and the line about saved activity is still shown.
- Step 6: the switch moves to the off position and the line disappears.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the notice appears while the switch is on, survives a page change and clears when it is off.
- FAIL when the notice never appears or the switch returns to off after leaving the page.

### Failure Triage

1. Click **Meetings** again and check the search row, because the notice is drawn only from the saved switch state.
2. Turn the switch off and on again and compare the notice under the search row.
3. Quit and reopen Skilled Transcriber and check that the switch keeps its saved state.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the Privacy switch is missing from the Meetings search row.
- Undo: Step 6 turns **Privacy** off again. Nothing else changed.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/privacy-mode.md`](../../feature-catalog/app-shell/privacy-mode.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-201
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/privacy-mode.md`
