---
title: "MUE-161 -- Browser automation"
description: "This scenario checks Browser automation for MUE-161: two spoken requests make Skilled Transcriber list the Google Chrome tabs and read the page text while the copied trace shows both results."
version: 1.0.0.0
---

# MUE-161 -- Browser automation

---

## 1. OVERVIEW

This scenario checks that a computer use run reaches Google Chrome through its own tab and page calls, first to list the open tabs and then to read the text of the front page. It uses the trace that the app copies to the clipboard, because the page text is handed to the planner rather than shown on screen. The Chrome only rule and the JavaScript from Apple Events rule are covered by the setup and by the triage.

---

## 2. SCENARIO CONTRACT

Needs: network-backend, model-download, permission

Preconditions:
- The **Recording indicator** section of **Settings** under **Appearance** is set to **Notch**, because the lines for tool results are drawn only in the notch panel. Note your value first.
- Skilled Transcriber is installed and open.
- A ChatGPT account is connected and **Planner provider** is **ChatGPT**, because the on-device planner is not offered the browser tools.
- The switch in the **Enable planner** row of the **Computer Use** section is on.
- A dictation model is downloaded and selected so the spoken request can be transcribed.
- The switch on the **Hold for a computer use command** row of the **Shortcuts** page is on and a key is shown there.
- **Screen Recording** and **Accessibility** are granted for Skilled Transcriber and macOS allows Skilled Transcriber to control Google Chrome.
- Google Chrome is the browser in use and Chrome allows JavaScript from Apple Events.
- Chrome is in front on a local page you prepared that holds the sentence `We keep the Kestrelite frames and drop the painted glass.`

- Feature ID: MUE-161
- Feature Name: Browser automation
- Scenario Objective: One spoken request lists the Chrome tabs and a second reads the page text while the copied trace holds the tab title and the fixture sentence.
- Exact Prompt: `I want Skilled Transcriber to look at my Chrome tabs and read the page I have open.`

### Exact Command Sequence

1. Bring Chrome to the front with the fixture page showing.
2. Click **Shortcuts** in the sidebar and note the key shown on the **Hold for a computer use command** row.
3. Hold the key on the **Hold for a computer use command** row, say `tell me which tabs I have open in Chrome` and release the key.
4. Read the indicator at the top of the screen and wait for the run to end.
5. Hold the key again, say `read the text of the page in the front Chrome tab` and release the key.
6. Read the indicator and wait for the run to end.
7. Click **Dictations** in the sidebar and right-click the older of the two new rows with the **CUA** tag, then choose **Copy CUA trace**.
8. Open TextEdit, press Command and N and press Command and V, then read the pasted lines.
9. Return to **Dictations**, right-click the newer row, choose **Copy CUA trace**, then press Command and V in the TextEdit document and read the new lines.

### Expected Signals

- Step 4: a tool result line under the spoken command reads **Listed browser tabs** and the run then shows **Done**.
- Step 6: a tool result line reads **Read page text** and the run then shows **Done**.
- Step 8: the pasted trace lists the Chrome tab title that holds the fixture page.
- Step 9: the pasted trace holds the sentence `We keep the Kestrelite frames and drop the painted glass.`

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when one spoken request makes the app list the Chrome tabs, a second makes it read the page, both show as tool results in the indicator and the copied trace holds the tab title and the fixture sentence.
- FAIL when no browser tool result appears, the pasted trace holds no tab title or no page text or the app reports that browser tools support another browser only or that Chrome blocks the page read.

### Failure Triage

1. Repeat step 3 with Chrome in front and read the copied trace, because a run goes on with the screen after a failed page call. A message that browser tools support Google Chrome only means a different browser owned the front window.
2. Check the JavaScript from Apple Events switch in the Chrome developer menu. A page read that fails while the tab list works points at that switch.
3. Set **Planner provider** to **ChatGPT** in **Settings** under **Experimental** and repeat step 3. A run that then lists the tabs means the on-device planner was in use and is never offered the browser tools.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no ChatGPT account is connected.
- Undo: close the TextEdit document without saving. On **Dictations**, select each of the two new rows with the **CUA** tag, press Control-X and confirm with **Delete**. In **Settings** → **Appearance** → **Recording indicator**, restore the value noted in the preconditions. Leave Chrome as it was.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`computer-use/computer-use-browser.md`](../../feature-catalog/computer-use/computer-use-browser.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Computer use
- Playbook ID: MUE-161
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `computer-use/computer-use-browser.md`
