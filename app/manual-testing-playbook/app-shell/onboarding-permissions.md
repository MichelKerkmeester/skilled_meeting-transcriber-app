---
title: "MUE-192 -- Onboarding permission gate"
description: "This scenario checks Onboarding permission gate for MUE-192: the shared permission view lists each access row with its purpose and status, keeps the primary button disabled while access is missing and lets Set up later continue to the dictation test."
version: 1.0.0.0
---

# MUE-192 -- Onboarding permission gate

---

## 1. OVERVIEW

This scenario checks the permission step of setup with the **Dictation** use case. The shared **Set up access on your Mac** view lists each permission with its purpose, its status and an action, and the primary button cannot be pressed while access is still missing. It also checks the escape hatch, because a user who will not grant access has to be able to finish setup. The gate is the only thing standing between a new user and a dictation shortcut that silently does nothing.

---

## 2. SCENARIO CONTRACT

Needs: model-download, permission

Preconditions:
- Setup has not been finished on this Mac, so the setup window still opens in place of the dashboard.
- Microphone access is not granted to this Skilled Transcriber copy yet, so macOS still shows its prompt at step 5.
- The transcription model on the first card of the model step is already on disk, so that step offers **Continue**.
- No meeting is recording and no dictation is running.

- Feature ID: MUE-192
- Feature Name: Onboarding permission gate
- Scenario Objective: Grant the microphone permission inside setup and check that the gate keeps the primary button disabled while the other permissions are still missing.
- Exact Prompt: `I want to see how Skilled Transcriber asks for microphone access before it lets me continue setup.`

### Exact Command Sequence

1. Start Skilled Transcriber and type `Captain Teasel` into **Enter your name**.
2. Click the **Dictation** card and then click **Continue**.
3. On **Choose a speech model** click **Continue**, then on **Set your dictation shortcut** click **Continue**.
4. On **Set up access on your Mac** read the rows **Microphone** (**Hear your voice for dictation and meetings.**), **Accessibility** (**Insert dictated text into other apps.**) and **Input Monitoring** (**Notice your dictation shortcut in any app.**), each **Off** with **Allow access**.
5. Click **Allow access** on the **Microphone** row and allow the one macOS prompt.
6. Read the **Microphone** row while the prompt is open and after it settles.
7. Check that **Continue** stays disabled while **Accessibility** and **Input Monitoring** are **Off**, then click **Set up later**.
8. On **Try dictation** click **Skip test**, then click **Open Dictations** on the Finish view.

### Expected Signals

- Step 2: the window shows **Choose a speech model**.
- Step 3: the window shows **Set your dictation shortcut** and, after its **Continue**, the shared **Set up access on your Mac** view with the subtitle **You can change these permissions later in System Settings.**
- Step 4: the rows read **Microphone** with **Hear your voice for dictation and meetings.**, **Accessibility** with **Insert dictated text into other apps.** and **Input Monitoring** with **Notice your dictation shortcut in any app.**, each **Off** with **Allow access**.
- Step 5: a macOS dialog asks for microphone access.
- Step 6: the **Microphone** row shows **Waiting** with **Open Settings** while the prompt is open, then **Allowed** with no action once access is granted.
- Step 7: **Continue** stays disabled while **Accessibility** and **Input Monitoring** are **Off**, and **Set up later** can be clicked.
- Step 8: **Try dictation** opens, **Skip test** leads to the Finish view and **Open Dictations** closes setup with the dashboard on **Dictations**.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the shared view shows the three rows with purpose, status and **Allow access**, the **Microphone** row moves from **Waiting** to **Allowed**, **Continue** stays disabled while access is missing and **Set up later** continues to **Try dictation** and on to the dashboard on **Dictations**.
- FAIL when **Continue** can be pressed while a permission is missing, the **Microphone** row does not reach **Allowed** after the prompt is allowed, or **Set up later** does not continue to **Try dictation**.

### Failure Triage

1. Check whether microphone access was already granted to this copy, because then the **Microphone** row already reads **Allowed** at step 4 and no prompt appears at step 5.
2. Give the one second permission poll a moment before judging the row status.
3. Check that Skilled Transcriber is in front when the macOS prompt appears, because a prompt behind another window looks like missing access.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example microphone access is already granted to this copy, so the prompt never appears.
- Undo: Nothing to undo. The run leaves setup finished on this Mac, so use a spare macOS account when you need to run it again.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/onboarding-permissions.md`](../../feature-catalog/app-shell/onboarding-permissions.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-192
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/onboarding-permissions.md`
