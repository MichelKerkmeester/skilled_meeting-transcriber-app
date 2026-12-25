---
title: "MUE-157 -- On-device planner"
description: "This scenario checks On-device planner for MUE-157: switching the Planner provider to a local Gemma model hides the ChatGPT account row and lets one spoken command run with no sign-in."
version: 1.0.0.0
---

# MUE-157 -- On-device planner

---

## 1. OVERVIEW

This scenario checks that the computer use planner can move from ChatGPT to a downloaded general-purpose Gemma 4 model and that the settings rows around the choice follow it. On-device planning requires macOS 15 or later and `Gemma4LiteRTModel.generalPurpose`, currently e2b or e4b. Cleanup-only `transcriberCleanupV2` is not a planner. It then checks that one spoken command is planned and run on this Mac while no ChatGPT account is connected, which is the point of the on-device path. A small local model can still choose a poor step, so the settings rows carry the Planner provider verdict and the trace carries the run.

---

## 2. SCENARIO CONTRACT

Needs: model-download, permission

Preconditions:
- Skilled Transcriber is installed and open.
- On-device planning requires macOS 15 or later and a downloaded general-purpose Gemma 4 model (`Gemma4LiteRTModel.generalPurpose`, currently e2b or e4b), so an on-device planner is offered. Cleanup-only `transcriberCleanupV2` is not a planner.
- A dictation model is downloaded and selected so the spoken command can be transcribed.
- The switch in the **Enable planner** row of the **Computer Use** section is on.
- The switch on the **Hold for a computer use command** row of the **Shortcuts** page is on and a key is shown there.
- **Screen Recording** and **Accessibility** are granted for Skilled Transcriber in System Settings.
- Skilled Transcriber is not signed in to ChatGPT.
- **Planner provider** is **ChatGPT** and its **Account** row shows **Sign in with ChatGPT**.
- **Planner model** holds a hosted name.

- Feature ID: MUE-157
- Feature Name: On-device planner
- Scenario Objective: The **On-device** choice in **Planner provider** hides the **Account** row, leaves only Gemma 4 names in **Planner model**, keeps that state after leaving the pane and lets one spoken command finish on this Mac with no ChatGPT sign-in.
- Exact Prompt: `I want my spoken commands to be planned on this Mac instead of through ChatGPT.`

### Exact Command Sequence

1. Click **Settings** in the sidebar, choose **Experimental** and find the **Computer Use** section.
2. Note the current **Planner provider** value and the model name in **Planner model**.
3. Open the **Planner provider** menu and choose **On-device**.
4. Read the rows between **Planner provider** and **Planner model**, then open the **Planner model** menu and read the names in it.
5. Click **General** in the settings list, click **Experimental** again and read the same two rows.
6. Open TextEdit, press Command and N for a new document and click in its text area.
7. Hold the key on the **Hold for a computer use command** row, say `type the word lantern` and release it.
8. Wait for the indicator to stop, open **Dictations**, right-click the entry that holds your spoken words and choose **Copy CUA trace**.
9. Click back in the TextEdit document and press Command and V.

### Expected Signals

- Step 3: the menu lists **ChatGPT** and **On-device**.
- Step 4: no **Account** row sits under **Planner provider** and the **Planner model** menu lists Gemma 4 names only.
- Step 5: **Planner provider** still reads **On-device** and the note under **Planner model** reads **Planning runs on this Mac. No ChatGPT sign-in is needed.**
- Step 7: the indicator shows the spoken words, and from the first action on a step status such as **Typing** takes their place.
- Step 8: the indicator stops on **Done** and the word `lantern` appears in the TextEdit document.
- Step 9: the pasted trace holds **CUA Command**, a **Final Status** line that reads done and a **Step Trail** with one **Planning** line per step.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when **Planner provider** stays on **On-device** after the pane is left and reopened, no **Account** row shows, **Planner model** offers Gemma 4 names only and one spoken command ends on **Done** with `lantern` in the document and a trace whose **Final Status** reads done.
- FAIL when the **Planner provider** menu shows **ChatGPT** again, an **Account** row stays, a hosted name stays in **Planner model**, the run asks to connect ChatGPT or the command ends without **Done** and without the word in the document.

### Failure Triage

1. Open **Models** and check macOS 15 or later and a downloaded general-purpose Gemma 4 model, currently e2b or e4b. Cleanup-only `transcriberCleanupV2` does not satisfy this requirement. Reopen **Experimental** and see whether **Planner provider** offers **On-device** a second time. An unavailable stored planner keeps its menu row and shows **Download this on-device planner in Models first.**
2. Set **Planner provider** back to **ChatGPT** and repeat the spoken command. A sign-in request there means the earlier run used the hosted planner.
3. Set **Planner provider** to **On-device**, repeat the command in a fresh TextEdit document and read the **Step Trail** to see which step the local model chose.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example macOS is earlier than 15 or no general-purpose Gemma 4 model is downloaded.
- Undo: set **Planner provider** back to **ChatGPT**. Choose the original **Planner model** noted in step 2 and check that **Account** shows **Sign in with ChatGPT** again. Close the TextEdit document without saving. On **Dictations**, select the entry the command added, press Control-X and confirm with **Delete**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`computer-use/computer-use-local-planner.md`](../../feature-catalog/computer-use/computer-use-local-planner.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Computer use
- Playbook ID: MUE-157
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `computer-use/computer-use-local-planner.md`
