---
title: "MUE-156 -- Computer use settings"
description: "This scenario checks Computer use settings for MUE-156: the section shows Enable planner, Planner provider, Planner model and Execution timeout, plus Thinking only when the planner is non-local and ReasoningEffortPolicy.selectableEfforts(for: plannerModel) is nonempty. A missing Thinking row when that condition is false is not a failure. A timeout change survives a pane switch. With Enable planner off, the desktop request Open TextEdit ends on Failed with \"CUA planner is disabled.\""
version: 1.0.0.0
---

# MUE-156 -- Computer use settings

---

## 1. OVERVIEW

The Computer Use settings choose the planner, its provider and model and the execution timeout. Thinking appears only when the planner is non-local and `ReasoningEffortPolicy.selectableEfforts(for: plannerModel)` is nonempty. A missing Thinking row when that condition is false is not a failure. This scenario checks the rows in the section and a timeout change that survives leaving the pane. With Enable planner off, the desktop request Open TextEdit ends on Failed with "CUA planner is disabled." It puts both changed values back at the end.

---

## 2. SCENARIO CONTRACT

Needs: network-backend, permission

Preconditions:
- Skilled Transcriber is installed and open.
- Microphone, Accessibility, Input Monitoring and Screen Recording are granted to Skilled Transcriber.
- Dictation works on this Mac, so the spoken command can be transcribed.
- On **Shortcuts**, the switch on the **Hold for a computer use command** row is on and its key is not your dictation key.
- The **Computer Use** section shows **Signed in** on its **Account** row.
- Enable planner is on, Planner provider is ChatGPT and TextEdit is closed.
- You know the current value of **Execution timeout**, so you can put it back.

- Feature ID: MUE-156
- Feature Name: Computer use settings
- Scenario Objective: The section shows Enable planner, Planner provider, Planner model and Execution timeout, plus Thinking only when the planner is non-local and `ReasoningEffortPolicy.selectableEfforts(for: plannerModel)` is nonempty. A missing Thinking row when that condition is false is not a failure. The timeout keeps a new value after leaving the pane. With Enable planner off, the desktop request Open TextEdit ends on Failed with "CUA planner is disabled."
- Exact Prompt: `I want to look at the computer use settings, shorten the timeout and see what happens when I switch the planner off.`

### Exact Command Sequence

1. Click **Settings** in the sidebar and choose **Experimental**.
2. Read **Enable planner**, **Planner provider**, **Planner model** and **Execution timeout** in **Computer Use**. Read **Thinking** too when the planner is non-local and `ReasoningEffortPolicy.selectableEfforts(for: plannerModel)` is nonempty.
3. Click **Planner provider** and read the menu.
4. Press Escape.
5. Type `30` into the **Execution timeout** field and press Return.
6. Click **General**.
7. Click **Experimental** and read **Execution timeout** again.
8. Switch **Enable planner** off.
9. Hold the key on the **Hold for a computer use command** row, say `Open TextEdit` and release.
10. Watch the floating indicator and the screen.

### Expected Signals

- Step 2: **Enable planner**, **Planner provider**, **Planner model** and **Execution timeout** appear, with **Enable planner** on, **Planner provider** showing **ChatGPT**, **Planner model** showing **GPT-6.1 Sol (default)** unless you changed it and **Execution timeout** showing its number with **seconds** at its right. **Thinking** appears only when the planner is non-local and `ReasoningEffortPolicy.selectableEfforts(for: plannerModel)` is nonempty, showing **Medium** unless you changed it. A missing **Thinking** row when that condition is false is not a failure.
- Step 3: the menu lists **ChatGPT** and **On-device**.
- Step 5: the field shows 30 with **seconds** at its right.
- Step 7: the field still shows 30 after you leave the pane and come back.
- Step 9: with Enable planner off, the desktop request Open TextEdit ends on **Failed** with "CUA planner is disabled." The floating indicator shows **Parsing command** and then **Failed**.
- Step 10: TextEdit stays closed and no window opens.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS requires Enable planner, Planner provider, Planner model and Execution timeout, plus Thinking only when the planner is non-local and ReasoningEffortPolicy.selectableEfforts(for: plannerModel) is nonempty. A missing Thinking row when that condition is false is not a failure. The timeout keeps 30 after leaving the pane. With Enable planner off, the desktop request Open TextEdit ends on **Failed** with "CUA planner is disabled." and TextEdit stays closed. An unrelated settings request is not failed merely because Enable planner is off.
- FAIL when a required row is missing. **Thinking** must be present when its condition holds. The timeout must not go back on its own. This desktop request must not still run while **Enable planner** is off.

### Failure Triage

1. If **Thinking** is missing, the selected **Planner model** offers no efforts, so note it and carry on.
2. If the field goes back on its own, click **General** and return to **Experimental** once more before reporting.
3. If a command ends on **Failed** while **Enable planner** is on, check that the **Account** row shows **Signed in**.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the ChatGPT account is signed out.
- Undo: Set **Execution timeout** back to the value you noted, then switch **Enable planner** back on. On **Dictations** select the row the spoken command added, press Control-X and confirm with **Delete**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`computer-use/computer-use-settings.md`](../../feature-catalog/computer-use/computer-use-settings.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Computer use
- Playbook ID: MUE-156
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `computer-use/computer-use-settings.md`
