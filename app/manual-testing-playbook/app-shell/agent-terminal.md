---
title: "MUE-261 -- Agent terminal"
description: "This scenario checks the agent terminal for MUE-261: the permanent notice on every face, a shell that starts only on an explicit click, and private mode ending a running shell and hiding the Terminal row."
version: 1.0.0.0
---

# MUE-261 -- Agent terminal

---

## 1. OVERVIEW

This scenario checks the Terminal page of the chat window. The page must show a permanent notice that names the provider, transcriber-cli, the agent folder and what the agent probably and cannot do, on its start face, its running face and its disabled face. No shell may start before the operator clicks Start. While private mode is on, a running shell must end, the page must show its disabled message and the Terminal row must disappear from the sidebar. Switching private mode off must bring the row and the start face back.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is built from this branch and open.
- The window is wide enough that the sidebar shows its labels, so the Terminal row reads **Terminal** next to **Chat**.
- Private mode is off. The Privacy switch in the gray line of the Meetings activity page is not lit.
- A temporary folder exists to use as the agent folder. Create it with `mktemp -d` as the global rules allow.

- Feature ID: MUE-261
- Feature Name: Agent terminal
- Scenario Title: Agent terminal
- Scenario Objective: Confirm that the notice stays visible on every face, no shell starts before Start, and private mode ends a running shell, shows the disabled message and hides the Terminal row until private mode is switched off.
- Exact Prompt: `I want a terminal in the chat window that tells me plainly what the agent can read, starts only when I ask, and stops when I turn private mode on.`

### Exact Command Sequence

1. In the sidebar, click **Terminal** in the chat window group, next to **Chat**.
2. Read the page. Note the notice at the top and the Start button. Do not click Start yet.
3. Click **Choose** next to **Agent folder** and pick the temporary folder. Then click **Prepare folder**.
4. Read the page again and wait a few seconds. Confirm no shell has opened.
5. Click **Start** and wait for the shell prompt.
6. Read the notice again above the running shell.
7. Open **Meetings**, choose **All activity**, and switch **Privacy** on in the gray line.
8. Return to the chat window and read the page and the sidebar.
9. Open **Meetings** again and switch **Privacy** off.
10. Return to the chat window and read the page and the sidebar.

### Expected Signals

- Step 1: the Terminal page opens in the chat window.
- Step 2: the notice sits at the top of the page and leads with **Agents send files and transcriber-cli output to their own model provider.** The second sentence names the summary model setting, inherited microphone, contacts, calendar and automation permissions and that the notice cannot restrict shell commands. The page centers on **Agent terminal** and **Run claude, opencode or pi from your agent folder.** The separate card row reads **Link your entire meeting library** with **This adds AGENTS.md and links the skill and all saved meetings. Agents in this folder can read every meeting.** and its own **Prepare folder** button. The **Start shell** button is shown with **Opens a shell in the agent folder. You choose which agent to run.** and no shell is running.
- Step 3: the chosen folder path appears on the page and the folder is prepared by the separate **Prepare folder** action.
- Step 4: the page still shows the start face with the **Start shell** button and no shell has opened. Preparing the folder alone never starts a shell.
- Step 5: the shell opens in the terminal surface and answers input.
- Step 6: the same notice is still visible above the running shell.
- Step 7: the Privacy switch is lit.
- Step 8: the running shell has ended, the page shows **Privacy mode is on** with **Terminal is unavailable. Turn Privacy mode off with the switch on Meetings.** and the **Show Privacy switch** button instead of the shell, no setup or Start control remains in the tab order, the notice is still visible, and the **Terminal** row has disappeared from the sidebar.
- Step 9: the Privacy switch is no longer lit.
- Step 10: the **Terminal** row is back in the sidebar and the page shows the start face again with the notice and the Start button.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the notice is visible on the start face, the running face and the disabled face, no shell starts before Start is clicked, private mode ends a running shell and hides the Terminal row, and switching private mode off brings the row and the start face back.
- FAIL when the notice is missing on any face, a shell starts before Start is clicked, private mode leaves the shell running or the Terminal row visible, or the row and the start face do not return after private mode is switched off.

### Failure Triage

1. Check private mode was really off before step 1, by the Privacy switch in the gray line of the Meetings activity page.
2. Check the window is wide enough for the sidebar labels. In the narrow rail the Terminal row shows as an icon only.
3. Check the running app was built from this branch, because the Terminal row, the notice and the private mode behaviour come from the fork.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker.
- Undo: switch private mode off and end any running shell by typing `exit` in the shell (or quitting the app), then remove the temporary folder.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/agent-terminal.md`](../../feature-catalog/app-shell/agent-terminal.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-261
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/agent-terminal.md`
