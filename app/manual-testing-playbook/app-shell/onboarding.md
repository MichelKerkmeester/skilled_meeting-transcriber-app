---
title: "MUE-191 -- Onboarding"
description: "This scenario checks Onboarding for MUE-191: the 800 by 560 setup window shows eight steps in seven views with the Setup rail, the model compare cards, the shortcut keyboard preview, the shared Permissions and Meetings view, the live practice and Finish."
version: 1.1.0.0
---

# MUE-191 -- Onboarding

---

## 1. OVERVIEW

This scenario checks the onboarding window a new user meets on the first launch: the 800 by 560 window with the 195 point Setup rail and a 71 point footer, the Welcome name field and four use-case cards, the two speech model cards with download progress, the shortcut keyboard preview, the shared Permissions and Meetings view, the practice dictation and the Finish view with its Quick reference. A user cannot open this window again once setup is done, so the run needs a Mac where setup has never finished.

---

## 2. SCENARIO CONTRACT

Needs: model-download

Preconditions:
- Skilled Transcriber is installed and setup has not been finished on this Mac. Use a fresh install or a fresh macOS user account, because the app offers no way to run setup again.
- The speech model `Parakeet Unified` is already on disk, so the Speech model view offers **Continue** and its download block shows the ready state.
- No system permission is granted to this Skilled Transcriber copy yet, so the shared Permissions and Meetings view shows missing rows and keeps **Set up later** on screen.
- No meeting is recording and no dictation is running.

- Feature ID: MUE-191
- Feature Name: Onboarding
- Scenario Objective: The setup window opens at 800 by 560 with the Setup rail, shows the eight steps in seven views, keeps **Continue** disabled until the name is entered, and ends on the **Meetings** page of the dashboard.
- Exact Prompt: `I am starting Skilled Transcriber for the first time and want setup for meeting notes and dictation without granting every permission now.`

### Exact Command Sequence

1. Start Skilled Transcriber and look at the window that opens.
2. Type `Captain Teasel` into the **Your name** field.
3. Click the **Meetings** card so that **Dictation** and **Meetings** are selected, then click **Continue**.
4. On **Choose a speech model** check the **Parakeet Unified** and **Parakeet v3** cards, then click **Continue**.
5. On **Set your dictation shortcut** look at the keyboard preview, press and release **Right Option** to see the pressed cap and the key name, then click **Continue**.
6. On **Set up access on your Mac** click **Set up later**.
7. On **Try dictation** click **Skip test**.
8. On **Bring in your calendar** leave access as it is and click **Skip**.
9. On **You’re ready, Captain Teasel** click **Open Meetings** and look at the window that opens.

### Expected Signals

- Step 1: a dark window at 800 by 560 with the Setup rail headed **Setup** and **1 of 8**, the **Transcriber** wordmark, the privacy block **On this Mac**, and the heading **Welcome to Skilled Transcriber** with **Turn conversations into notes and dictate into any app on your Mac.**.
- Step 2: the **Continue** button in the footer changes from disabled to clickable.
- Step 3: the **Dictation** and **Meetings** cards show the selected surface and check box, and the window shows **Choose a speech model** with **2 of 8** in the rail.
- Step 4: the two cards **Parakeet Unified** and **Parakeet v3** compare language, speed and size, and the primary button reads **Continue** and advances to the shortcut view with **3 of 8**.
- Step 5: **Set your dictation shortcut** shows **Recording shortcut**, the enlarged key caps, **Right Option**, **Release to set this key** and the **Supported keys** chips, and **Continue** advances to the shared view with **4–5 of 8** and both **Permissions** and **Meetings** current.
- Step 6: the **Set up access on your Mac** view shows the permission rows with purpose and status and the **Meeting setup** card with **Ask me** and **Manual**, and **Set up later** moves to **Try dictation** with **6 of 8**.
- Step 7: **Try dictation** shows the practice card and the discard notice **This practice recording and transcript won’t be saved.**, and **Skip test** moves to **Bring in your calendar** with **7 of 8**.
- Step 8: the calendar view shows **Calendar access** and the accounts row, asks for nothing by itself, and **Skip** moves to **You’re ready, Captain Teasel** with **8 of 8**, the **Quick reference** card and **Parakeet Unified is ready on this Mac.**.
- Step 9: the onboarding window closes and the dashboard opens with **Meetings** highlighted in the sidebar, where the header shows the Transcriber mark and name.
- A speech model this Mac cannot run is dimmed while its reason stays red.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the window opens at 800 by 560, names all eight steps in the rail with the shared view counting **4–5 of 8**, the **Your name** field gates **Continue**, the shortcut preview fills on **Right Option**, and **Open Meetings** ends on the **Meetings** page.
- FAIL when the window opens at the old size, the rail does not name the eight steps, **Continue** is enabled before the name is entered, the shortcut preview does not respond to the pressed key, or the dashboard opens on another page.

### Failure Triage

1. Check that setup really was unfinished before step 1, because a finished setup sends every window request to the dashboard.
2. Read the rail count: the dictation and meetings flow has eight steps and shows **4–5 of 8** on the shared Permissions and Meetings view.
3. Check whether the name field already held text, because a setup that was quit halfway saves the name and fills it before you type.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example setup is already finished on this Mac, so the setup window never opens.
- Undo: Nothing to undo. The run leaves setup finished, so use a spare macOS account when you need to run it again.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/onboarding.md`](../../feature-catalog/app-shell/onboarding.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-191
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/onboarding.md`
