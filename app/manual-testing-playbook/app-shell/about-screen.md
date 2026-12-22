---
title: "MUE-204 -- About screen"
description: "This scenario checks About screen for MUE-204: the About page shows the version and the update guidance, opens the report and notices sheets and reveals the app data folder in Finder"
version: 1.0.0.0
---

# MUE-204 -- About screen

---

## 1. OVERVIEW

This scenario checks that the About page shows the app version, the update guidance, the licenses and notices sheets, the report sheet and the folder that holds the app data. A user reads this page before reporting a problem or checking attribution, so a wrong version or a dead button sends a report off course.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and its dashboard window is open.
- No report or notices sheet is open.

- Feature ID: MUE-204
- Feature Name: About screen
- Scenario Objective: The About page shows the version and the update guidance, opens the report and notices sheets, shows the licenses and acknowledgements and reveals the app data folder in Finder.
- Exact Prompt: `I want to read the app version, check the licenses and open the folder that holds my app data.`

### Exact Command Sequence

1. Click **About** in the sidebar.
2. Read the value beside **Version** and the text beside **Updates**.
3. Click **Open report**.
4. Click **Not Now** in the sheet.
5. Scroll down to the **Licenses** group and read the **Skilled Transcriber** and **The upstream project** rows.
6. Click **View notices** on the **Third-party notices** row.
7. Read the **All notices** sheet and press Escape.
8. Click **View terms** on the **Model terms** row, then click **Done**.
9. Scroll down to the **Acknowledgements** group and read the credited entries.
10. Scroll back to the folder path in the **Data** group and click **Open**.
11. Switch to the Finder window that opens.

### Expected Signals

- Step 1: a page headed **About Skilled Transcriber** opens with the tagline **Private meeting transcription and dictation for your Mac.** under the title and the **Version** and **Updates** rows in the first card, under the gray heading **App info** in sentence case.
- Step 2: the version reads as `v` followed by the version number of the installed app, while the guidance reads **Use the menu bar icon > Check for Updates...**.
- Step 3: a sheet opens with the title **Report a Problem**, a monospaced report body and the buttons **Not Now** and **Open GitHub Issue**.
- Step 4: the sheet closes and the About page shows again.
- Step 5: the **Licenses** group shows **Apache License 2.0** with **Copyright (c) 2026 Michel Kerkmeester** on the **Skilled Transcriber** row and **Based on work by Pranav Hari, MIT** with **Copyright (c) 2026 Pranav Hari** on the **The upstream project** row, plus the **View notices** and **View terms** buttons.
- Step 6: a sheet titled **All notices** opens at the top with the app's Apache License 2.0 notice and the upstream MIT text, then the **Third-party notices** list and the **Model terms** list.
- Step 7: Escape closes the sheet and the About page shows again.
- Step 8: the same sheet opens scrolled to the **Model terms** section, and **Done** closes it.
- Step 9: the **Acknowledgements** group shows the headings **Vendored and adapted source**, **Swift packages**, **Models** and **Fonts and assets**, with entries such as **FluidAudio Qwen3 ASR**, one-line **SwiftTerm** and **Sparkle** rows and **Inter by the Inter Project Authors**. It does not repeat the **Skilled Transcriber** and **Skilled Transcriber by Pranav Hari** rows of the **Licenses** group.
- Step 10: a Finder window opens at the folder path printed beside the **Open** button.
- Step 11: the Finder window shows the same folder as that path.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the version and the guidance show, the report sheet opens and closes with **Not Now**, the notices sheet opens at the top from **View notices** and at the model terms from **View terms** and closes with Escape and **Done**, the licenses and acknowledgements show and the Open button reveals the folder printed on the page
- FAIL when the version row is missing, the report or notices button opens nothing, a license or credited entry is missing or the Open button reveals a different folder

### Failure Triage

1. Check that no report or notices sheet is open behind the dashboard window.
2. Quit and reopen Skilled Transcriber, then open the About page again.
3. Copy the folder path from the page and open it from Finder with Go to Folder.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the dashboard window is closed and the About row cannot be reached.
- Undo: Nothing to undo. Close the Finder window that the Open button revealed.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/about-screen.md`](../../feature-catalog/app-shell/about-screen.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-204
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/about-screen.md`
