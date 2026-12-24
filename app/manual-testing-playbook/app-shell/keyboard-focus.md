---
title: "MUE-265 -- Keyboard focus rings"
description: "This scenario checks Keyboard focus rings for MUE-265: clicking header, tab and toolbar buttons with the mouse leaves no focus ring, and Tab navigation shows the shared ring again."
version: 1.0.0.0
---

# MUE-265 -- Keyboard focus rings

---

## 1. OVERVIEW

This scenario checks that buttons, tabs, switches, menu triggers and page toolbar controls draw their focus ring only for keyboard navigation. A mouse click must never leave a ring stuck on a control, typing in a field or editor never turns one on, and Tab, the arrow keys, Home, End, Space or Return must make the ring visible again for anyone who works from the keyboard, including the control reached when Tab leaves the notes editor.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open, and setup is finished so the main window opens on Meetings.
- A fixture meeting with notes and a transcript exists, so the meeting page tabs are enabled.
- Note the pointer position and keep the mouse still until step 3.
- Note whether **Keyboard navigation** is on in macOS **System Settings**, **Keyboard**. Buttons and single tabs take focus from Tab only while it is on, so steps 7 to 12 need it.

- Feature ID: MUE-265
- Feature Name: Keyboard focus rings
- Scenario Objective: Mouse clicks across the sidebar, page header, meeting tabs and toolbar buttons leave no focus ring, while Tab navigation puts one visible ring on the focused control and focus leaving clears it.
- Exact Prompt: `I want to click buttons and tabs with the mouse without them sticking in a keyboard-focused state, and still see a focus ring when I use Tab.`

### Exact Command Sequence

1. Click **Meetings** in the sidebar and watch the row and the sidebar collapse button.
2. Click **Templates**, **People**, **Dictionary** and **Insights** in turn, then open a meeting and watch the row under each click.
3. Click the **Notes** tab and then the **Transcript** tab, then click the **All speakers** menu, the **Copy** action and the **Ask** button. Watch every one.
4. Click the **Actions** button in the page header, type a query, and press Escape.
5. Click a switch in **Settings**, **Appearance** with the mouse and watch its capsule.
6. Click a **Dictations** row and the slider in **Settings**, **Chat** with the mouse, then click the **+** record button if one is visible. Watch the controls.
7. Turn on **Keyboard navigation** in macOS **System Settings**, **Keyboard**. Return to the meeting with its **Notes** tab open and press Tab through the sidebar, the sidebar toggle and the page header buttons until the meeting tabs take focus.
8. Keep pressing Tab, without an arrow key, until focus rests on the unselected **Transcript** tab. Count the rings in the tab row.
9. Press Left and then Right on that focused tab, then press Tab until focus leaves the tabs.
10. Open **Settings** on **General** and press Tab until focus rests on the unselected **Dictation** tab. Count the rings in the tab row, then press Right.
11. Press Tab until a button takes focus and read its ring, then click an empty part of the window with the mouse.
12. Click into the meeting notes editor, type a few words, press Tab to leave the editor and watch the next control, then click an empty part of the window.

### Expected Signals

- Step 1: the **Meetings** row takes its selected fill and shows no focus ring and no shortcut hint.
- Step 2: every sidebar row opens its screen, the old row keeps no ring and the new row keeps no ring. The sidebar collapse button keeps no ring after the click.
- Step 3: both meeting tabs switch with no ring left on either, and the menu, Copy and Ask show no ring or keyboard-focused fill after their click.
- Step 4: the action panel opens and closes, typing into its query field leaves no ring, and the **Actions** button keeps no ring after Escape returns focus to the page.
- Step 5: the switch changes state with no ring around its capsule.
- Step 6: the row, the slider thumb and the record button show no focus ring after the click.
- Step 7: each control reached by Tab shows the shared two point accent ring. The first stop in the meeting tabs is the row itself, which rings the selected **Notes** tab.
- Step 8: the ring sits on **Transcript** alone. **Notes** stays open and draws no ring.
- Step 9: each arrow key opens the neighboring tab and the one ring goes with it, and the ring leaves the tabs when focus moves on.
- Step 10: the ring sits on **Dictation** alone while **General** stays open and draws no ring. Right opens **Meetings** and moves the one ring there.
- Step 11: the focused button shows a ring while focus rests on it, and every ring disappears after the mouse click on the empty part of the window.
- Step 12: typing in the notes editor leaves no ring, the control reached by Tab after leaving the editor shows the shared ring, and the empty click clears it.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when every mouse click in steps 1 to 6 leaves no focus ring or keyboard-focused fill, and every keyboard focus stop in steps 7 to 12 shows one shared ring on the control that holds focus and clears when focus leaves or the mouse is clicked.
- FAIL when any mouse click leaves a focus ring, typing in a field turns one on, Tab leaving a field or the notes editor fails to show the ring on the next control, a toolbar or tab keeps a ring after focus moves, an unselected tab takes focus with no ring or beside a second ring, or Tab navigation fails to show the ring on a control.

### Failure Triage

1. Click an empty part of the window and repeat the click, because the last pointer event sets the modality.
2. Put the pointer over the control and press Tab, because hover never shows the focus ring.
3. Check that **Keyboard navigation** is on when Tab skips buttons or single tabs, because macOS then never gives them focus.
4. Open **Settings**, **Appearance** and check that a switch is not disabled, since a disabled switch never draws a focus ring.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no fixture meeting with notes and a transcript exists.
- Undo: no data is changed. Put **Keyboard navigation** back to the value noted before the run and click an empty part of the window to clear focus.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/keyboard-focus.md`](../../feature-catalog/app-shell/keyboard-focus.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-265
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/keyboard-focus.md`
