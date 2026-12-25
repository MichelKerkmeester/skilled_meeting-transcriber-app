---
title: "MUE-195 -- Shortcuts screen"
description: "This scenario checks Shortcuts screen for MUE-195: the table lists every shortcut, a click records into the key cap, Escape keeps the saved key and a non-exempt taken key shows a conflict note."
version: 1.0.2.0
---

# MUE-195 -- Shortcuts screen

---

## 1. OVERVIEW

This scenario checks the **Shortcuts** page: one table of every shortcut grouped by prominent area headings, the key-cap recorder cell that takes the next key press, the cancel path that must keep the saved key, the amber note for a non-exempt key that is already taken and the search by key. One conflict starts Replace shortcut, and several conflicts are visited in table order. The exact shipped meeting-recording key is exempt only from the common-key warning on a fresh default configuration. Other global, menu and list conflicts still apply, and custom chords undergo the common-key check normally. It matters because a capture that goes wrong rewrites a global key for every app on the Mac, and the only way back is another capture.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open, and setup is finished.
- Push to Talk is on for this copy, which the **Dictation** choice during setup sets, so the **Hold to dictate** row shows a key to change.
- No dictation and no meeting recording is running.
- The switch in the Availability column of the **Hold to edit with Quill** row is off.
- The switch in the Availability column of the **Start or stop meeting recording** row is off.
- A separate fresh default configuration is available for steps 15 and 16.
- Note the key cap of the **Hold to dictate** row before step 3, so that Undo can put it back.

- Feature ID: MUE-195
- Feature Name: Shortcuts screen
- Scenario Objective: Escape during a capture keeps the saved dictation key, and a captured chord replaces it in its cell. One conflict starts Replace shortcut and Escape keeps the old keys. Several conflicts are visited in table order and wrap. The search finds rows by key. The shipped meeting-recording key is exempt only from the common-key warning on a fresh default configuration.
- Exact Prompt: `I want to give dictation a different key and see what happens when I change my mind halfway.`

### Exact Command Sequence

1. Click **Settings** in the sidebar, then choose **Shortcuts** in the Settings page section navigation.
2. Note the key cap of the **Hold to dictate** row.
3. Click that key cap.
4. Press Escape.
5. Click the key cap again and then press and release Control-Option-J.
6. Wait a few seconds and then read the key cap again.
7. Turn on the switch in the Availability column of the **Hold to edit with Quill** row, click the key cap of that row and press and release Command-J.
8. Type `command j` into the **Search settings and shortcuts…** field.
9. Replace the search with `meeting` and click **1 conflict**.
10. Press Escape, type `meeting` again, press Command-K and choose **Show first conflict**.
11. Type `zoom` into the search field, read the rows, then click the **x** at the end of the field.
12. Press Command-K, type `mode` and press Escape.
13. Clear the search, turn on the switch in the Availability column of **Start or stop meeting recording**, click its key cap and press and release Command-J. Wait until the cap reads `⌘J`.
14. Click **2 conflicts** three times, reading the selected row after each press.
15. In the separate fresh default configuration, select **Start or stop meeting recording**, choose **Reset to default** and turn on its **Availability** switch.
16. In that fixture, click the key cap of **Start or stop meeting recording** and press and release Command-Option-R. Wait until the cap changes.

### Expected Signals

- Step 1: one search field, **Search settings and shortcuts…**, the columns **Action**, **Shortcut**, **Scope** and **Availability**, groups starting with **Recording**, **Dictation** and **Quill and Computer Use** in larger semibold primary ink, a hairline above every area but the first, and rows such as **Quit Skilled Transcriber** marked **Fixed**.
- Step 2: the **Hold to dictate** row shows one key cap and the scope **Global**.
- Step 3: the cell reads **Press keys…** with a coral dot and the action bar reads **Recording: press the new keys** with **Clear** and **Cancel**, and **Actions** in the Settings header shows no key cap.
- Step 4: the cell shows the key from step 2 again and the action bar shows the shortcut count.
- Step 5: the cell switches to the new chord and shows **Saving…** for as long as the save takes.
- Step 6: the key cap shows `⌃⌥J`.
- Step 7: the **Hold to edit with Quill** row shows `⌘J` with an amber note **Conflicts with Ask about meetings in Chat**, and a line under the search field shows **1 conflict**.
- Step 8: the table shows only the rows **Hold to edit with Quill** and **Ask about meetings**, both on `⌘J`, and the action bar reads **2 of** the whole count.
- Step 9: the search clears and the **Hold to edit with Quill** row is selected and in view. Its cell reads **Press keys…** with a coral dot and the action bar reads **Recording: press the new keys**, so one press starts Replace shortcut even when the row was already selected.
- Step 10: Escape cancels the capture and the cap stays `⌘J`. The search clears again and **Show first conflict** selects **Hold to edit with Quill**.
- Step 11: the rows read **Zoom in** and **Zoom out** in sentence case. The **x** empties the field, every row shows again and the caret stays in the field.
- Step 12: the one Actions panel opens under the Settings header and lists **Recording mode** and **Turn on hands-free mode** or **Turn off hands-free mode**. Escape closes it.
- Step 13: **Start or stop meeting recording** shows `⌘J` with an amber conflict note, and the line under the search field reads **2 conflicts**.
- Step 14: the selection moves to **Hold to edit with Quill**, then **Start or stop meeting recording**, then **Hold to edit with Quill** again in table order and with a wrap. No capture starts.
- Step 15: on the fresh default configuration, **Start or stop meeting recording** shows its shipped `⌘⇧R` key without the common-key warning. Other global, menu and list checks still apply.
- Step 16: the custom `⌘⌥R` chord shows the common-key warning, because the default-key exception does not extend to a custom chord.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the prominent headings are distinct and the cell takes the captured chord. Escape leaves the key from step 2 in place. Command-J on Quill shows the conflict note and the count. One conflict starts Replace shortcut and Escape keeps `⌘J`. Two conflicts are visited in table order and wrap. The search finds both Command-J rows, and the chip and **Show first conflict** select **Hold to edit with Quill**.
- PASS when the shipped meeting key has no common-key warning on the fresh default configuration and the custom chord does.
- FAIL when the cell keeps the old key after a captured chord. Escape must not replace the saved key. The cell must prompt while a capture runs. A non-exempt taken key must show a note.
- FAIL when the shipped default key or a custom chord gets the wrong common-key treatment. One conflict must not only select its row. Several conflicts must not skip a row or fail to wrap. A multiple-conflict press must not start a capture. The search must find every row with that key. The chip and **Show first conflict** must select **Hold to edit with Quill**.

### Failure Triage

1. Read any line under the row, because a chord macOS already owns is refused with a message instead of being saved.
2. Press Escape once in case a capture is still running, then click the key cap again.
3. Check that no dictation and no meeting is running, because a change is refused while the app is busy.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example a dictation or a meeting is running, so a key capture is refused.
- Undo: click the key cap of the **Hold to dictate** row and press the key noted in step 2 again. If that key was a single modifier, press and release that modifier alone. Select **Hold to edit with Quill**, press Command-K and choose **Reset to default**, then turn the **Quill shortcut** switch off. Select **Start or stop meeting recording**, choose **Reset to default** and turn the **Meeting recording shortcut** switch off. Repeat that meeting-row reset and turn-off in the separate fresh default fixture.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/shortcuts-screen.md`](../../feature-catalog/app-shell/shortcuts-screen.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-195
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/shortcuts-screen.md`
