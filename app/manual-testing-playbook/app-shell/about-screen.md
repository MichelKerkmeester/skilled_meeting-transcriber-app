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

1. Open **Settings** from the sidebar's **Settings** row, or click the update badge on that row, and choose the **About** tab.
2. Read the version card at the top of the page.
3. Click **Open report**.
4. Click **Not now** in the sheet.
5. Scroll down to the **Local data and licenses** group and read the **App data**, **App licenses**, **Third-party notices** and **Model terms** rows.
6. Click the **App licenses** row, read the **All notices** sheet and press Escape.
7. Click the **Third-party notices** row, read the sheet and press Escape.
8. Click the **Model terms** row, read the sheet and click **Done**.
9. Click the **Acknowledgements** row to expand the group and read the credited entries.
10. Scroll back to the **App data** row and click **Open data folder**.
11. Switch to the Finder window that opens.

### Expected Signals

- Step 1: the Settings page opens on the **About** tab, a page headed **About Skilled Transcriber** with the tagline **Private meeting transcription and dictation for your Mac.** under the title and one version card at the top.
- Step 2: the version card shows a single title with no `v` before the number, such as **Version 0.2.0**, **Version 9.9.9 is available** or **Skilled Transcriber is up to date**, and the line under it starts with **Installed on this Mac**. The **Open updater** action shows when the card offers one, and the guidance **Use Check for Updates in the menu bar icon to try again.** shows only after a failed update check.
- Step 3: a sheet opens with the title **Report a problem**, a monospaced report body and the buttons **Not now** and **Open GitHub issue**.
- Step 4: the sheet closes and the About page shows again.
- Step 5: the **Local data and licenses** group shows the **App data** row with the **Open data folder** button and no folder path printed on the page, then the **App licenses** row with the line **Apache License 2.0 · Based on work by Pranav Hari, MIT**, the **Third-party notices** row with **Libraries and fonts** and the **Model terms** row with **Licenses and usage policies**, each row with a chevron.
- Step 6: the **All notices** sheet opens at the top with the app's Apache License 2.0 notice and the upstream MIT text, then the **Third-party notices** list and the **Model terms** list, and Escape closes it.
- Step 7: the same sheet opens scrolled to the **Third-party notices** section, and Escape closes it.
- Step 8: the same sheet opens scrolled to the **Model terms** section, and **Done** closes it.
- Step 9: the **Acknowledgements** group expands under its row and shows the headings **Vendored and adapted source**, **Swift packages**, **Models** and **Fonts and assets**, with entries such as **FluidAudio Qwen3 ASR**, one-line **SwiftTerm** and **Sparkle** rows and **Inter by the Inter Project Authors**. It does not repeat the **Skilled Transcriber** and **Inherited code by Pranav Hari** entries.
- Step 10: a Finder window opens at the app data folder. The page prints no folder path.
- Step 11: the Finder window shows the **Skilled Transcriber** folder that holds the app data.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the version card and its guidance show, the report sheet opens and closes with **Not now**, the notices sheet opens at the top from the **App licenses** row, at the **Third-party notices** section from the **Third-party notices** row and at the **Model terms** section from the **Model terms** row and closes with Escape and **Done**, the **Acknowledgements** row expands its group and the **Open data folder** button reveals the app data folder in Finder
- FAIL when the version card is missing, a report or notices row opens nothing, a license or credited entry is missing or the **Open data folder** button reveals a different folder

### Failure Triage

1. Check that no report or notices sheet is open behind the dashboard window.
2. Quit and reopen Skilled Transcriber, then open the About page again.
3. Run `transcriber-cli info` and open the support folder it prints from Finder with Go to Folder.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the dashboard window is closed and the Settings row cannot be reached.
- Undo: Nothing to undo. Close the Finder window that the **Open data folder** button revealed.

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
