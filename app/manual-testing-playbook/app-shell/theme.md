---
title: "MUE-196 -- Theme and appearance"
description: "This scenario checks the Dark-only, Raycast-styled theme: an overlay theme picker with no accent or light theme choice, neutral gray controls, coral only for live state, Inter text, and a window that stays dark when the Mac is set to Light."
version: 1.1.0.0
---

# MUE-196 -- Theme and appearance

---

## 1. OVERVIEW

This scenario checks the **Appearance** pane and the one Dark theme: the Themes section with its overlay theme tiles, warm off-black backgrounds, neutral gray and white controls with no blue, switches that turn green when on, Inter text, and a window that stays dark when macOS is set to Light. Overlay themes change only overlay artwork while the chrome keeps the design roles, and the Meeting now overlay draws the selected theme artwork and composition across the whole display. It matters because a theme that repaints wrongly can hide a control or make a label unreadable on every screen of the app. The Raycast Style Reference gives the color, text and shape.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open, and setup is finished.
- At least one switch in the **Menu bar and sounds** section is on, for example **Play sound effects**, so that the on state is visible.

- Feature ID: MUE-196
- Feature Name: Theme and appearance
- Scenario Objective: The **Appearance** pane offers the overlay theme picker in **Themes**, the window stays dark when the Mac is set to Light, and controls are neutral while color marks only meaning. The pane has no accent choice and no light theme.
- Exact Prompt: `I want to check that Skilled Transcriber is always dark and looks like Raycast, with gray controls and no blue.`

### Exact Command Sequence

1. Click **Settings** in the sidebar and then click **Appearance**.
2. Read the **Menu bar and sounds** section.
3. With the Mac set to Light in System Settings, look at the window and then read the switches on the page.
4. Read the **Overlay artwork quality** control in the **Themes** section, choose **Static** and then **Full**.
5. Click **Meetings** in the sidebar and look at the segmented control, the sort menu, the folder chips and any primary button.
6. Open a meeting detail and compare its title, its secondary label and its timestamp.
7. Click **Search** in the sidebar, look at the search panel against the page behind it, then press Escape.

### Expected Signals

- Step 1: the pane shows the **Menu bar and sounds**, **Recording indicator** and **Themes** sections plus the **Widgets** editor. The **Themes** section has the **Designed**, **Minimal** and **Mine** tiers, the theme tiles with their artwork thumbnails, an **In use** badge on the active theme, **Import...** and **Export...** actions, and the **Overlay artwork quality** control offering **Full**, **Reduced** and **Static**. The **Menu bar and sounds** section lists **Menu bar icon**, **Show hotkey in menu bar**, **Play sound effects** and **Show next meeting in menu bar**, with no **Accent color** row and no light theme tile.
- Step 2: the sidebar shows no light, system or dark switcher, and the sidebar text starts at its left margin with no letters cut off.
- Step 3: the window stays dark, with warm off-black backgrounds and white text, the switches that are on have a green track with a white knob, and the switches that are off stay gray.
- Step 4: the chosen quality segment takes the selection plate, and the choice survives closing and reopening Settings, so the overlay artwork later draws at that tier.
- Step 5: the selected segment, the sort menu, the folder chips and primary buttons are white or light gray, with no blue or green; a recording meeting shows a coral badge.
- Step 6: the title reads at the primary level, the secondary label dimmer, and the timestamp dimmer again, as three distinct steps, all in Inter.
- Step 7: the search panel has the same warm off-black as the page, not a cool gray or blue-black.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the Themes section lists the designed, minimal and imported themes with their thumbnails and applies one, the window stays dark when the Mac is set to Light, controls are gray or white, switches that are on are green, the three text levels stay distinct, and the search panel matches the warm page.
- FAIL when an accent row, a light theme or a sidebar appearance switcher appears, a theme colour leaks into the chrome around the thumbnails, the window turns light with the Mac, a plain control is blue or green, a switch that is on stays gray, sidebar text is cut off at the left, two text levels read the same, or the search panel is a cool gray or blue-black.

### Failure Triage

1. Look at another page, such as **Dictations**, because the theme paints the whole window and not only this pane.
2. Check the Mac appearance in System Settings, because the window must stay dark there and a light window means the app did not apply its own appearance.
3. Quit and reopen Skilled Transcriber and look again, because the theme is applied at launch.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example setup is not finished on this Mac, so the dashboard and its **Settings** page never open.
- Undo: set **Overlay artwork quality** back to the tier you noted before step 4. The scenario changes no other setting.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/theme.md`](../../feature-catalog/app-shell/theme.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-196
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/theme.md`
