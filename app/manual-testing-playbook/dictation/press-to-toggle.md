---
title: "MUE-003 -- Press to toggle"
description: "This scenario checks Press to toggle for MUE-003: one press of a saved key combination starts a hands-free take, the next press stops it and Escape discards a take."
version: 1.0.0.0
---

# MUE-003 -- Press to toggle

---

## 1. OVERVIEW

This scenario checks the toggle recording mode. One press of the saved combination must start a take that keeps recording with no key held. The next press must insert the text. Escape must throw a take away.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is installed and open.
- Skilled Transcriber was set up so that dictation goes to the frontmost app and not to a voice note.
- The fixture script from the root playbook is at hand to read aloud.
- A local dictation model is downloaded and selected in **Dictations**.
- Microphone, Accessibility and Input Monitoring are granted to Skilled Transcriber.
- The **Push to talk dictation** switch on the **Hold to dictate** row in the **Dictation** section of **Shortcuts** is on.
- The **Recording mode** menu shows **Hold to talk** and the key cap of the **Hold to dictate** row shows `Right ⌥`.

- Feature ID: MUE-003
- Feature Name: Press to toggle
- Scenario Objective: A saved key combination records hands-free on one press, stops and inserts the sentence on the next press and Escape discards a take.
- Exact Prompt: `I want to press a key combination once to start dictating and press it again to stop.`

### Exact Command Sequence

1. Open **Shortcuts** in the sidebar and check that the **Recording mode** menu shows **Hold to talk**.
2. Open the **Recording mode** menu under **Options** and choose **Press to toggle**.
3. Press `Control`, `Option` and `D` together, then release all three keys.
4. Open TextEdit, make a new document and click in it.
5. Press `Control`, `Option` and `D` once and let go, then say "The north path has no power. Can we move it to the south path?" without touching the keyboard.
6. Press `Control`, `Option` and `D` once more and let go.
7. Wait for the text to appear in the document.
8. Press `Control`, `Option` and `D` once to start another take, then press Escape.

### Expected Signals

- Step 2: the cell of the **Hold to dictate** row reads **Press keys…** and the line under it reads **Press a modifier and another key to turn on Toggle. Escape cancels and keeps your current setup.**
- Step 3: the row is renamed **Start or stop dictation**, its key cap shows `⌃⌥D` and the dictation **Activation delay** field is gone.
- Step 5: the recording indicator appears after the press and keeps a moving waveform while you speak with no key held.
- Step 6: the indicator leaves the recording state and the take is transcribed.
- Step 7: the spoken sentence appears in the document.
- Step 8: the indicator disappears and the document gains no text.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when one press records hands-free, the next press inserts the sentence and Escape discards the last take.
- FAIL when recording ends on key release, a second press does not stop the take, Escape leaves a take running or Escape inserts text.

### Failure Triage

1. Reopen **Shortcuts** and check that the **Dictation** group still lists **Start or stop dictation**.
2. Try the two presses with the recording indicator in view to see whether the first press starts a take at all.
3. Open **Dictations** and check whether a take was saved.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example another app already owns that key combination.
- Undo: open the **Recording mode** menu and choose **Hold to talk**. Click the key cap of the **Hold to dictate** row, press the right Option key alone and release it. On **Dictations**, select each new row, press Control-X and confirm **Delete**. Close the TextEdit document without saving.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`dictation/press-to-toggle.md`](../../feature-catalog/dictation/press-to-toggle.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Dictation
- Playbook ID: MUE-003
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `dictation/press-to-toggle.md`
