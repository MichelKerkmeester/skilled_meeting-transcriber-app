---
title: "MUE-040 -- Live transcript"
description: "This scenario checks Live transcript for MUE-040: the live transcript pane fills with captions and the dictionary correction shows in them."
version: 1.0.0.0
---

# MUE-040 -- Live transcript

---

## 1. OVERVIEW

This scenario checks that the live transcript pane fills with turn rows while a meeting records and that the dictionary correction for the fixture product shows in those captions. The correction is only visible when the model hears the product incorrectly, so the same sentence in the saved transcript decides the result.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is installed and open.
- A meeting transcription model is downloaded with **Models**.
- Microphone access is granted for Skilled Transcriber in System Settings.
- The dictionary holds an entry that matches `vel more` and replaces it with `Velmoor`. Add it with Shift-Command-N in **Dictionary** before step 1 when it is missing.
- The fixture script is open and ready to read aloud.

- Feature ID: MUE-040
- Feature Name: Live transcript
- Scenario Objective: The live transcript pane shows captions while speech arrives, its copy control confirms and the dictionary spelling appears in the live captions and the saved transcript.
- Exact Prompt: `I want to watch the live captions during a meeting and see my dictionary spelling in them.`

### Exact Command Sequence

1. Click **Dictionary** in the sidebar and check that the `vel more` row replaces it with `Velmoor`.
2. Open the menu bar icon and choose **Start meeting recording**.
3. Read the opening lines of the fixture script aloud.
4. Click **Transcript** in the path bar, or the transcript glyph there on a wide window.
5. Drag the right edge of the meeting window to the right until the window nearly fills the screen, choose both panes in the path bar and read the page.
6. Drag the right edge of the window to the left until the content narrows, then read the page again.
7. Read the rest of the fixture script and watch the live pane.
8. Click **Copy** at the top right of the live pane.
9. Click **Stop** in the meeting header.
10. Wait for the meeting to finish, then click **Transcript**.

### Expected Signals

- Step 1: the dictionary row shows `vel more` on the left and `Velmoor` on the right.
- Step 3: the meeting header shows the coral **Recording** tag and **Stop**.
- Step 4: the live transcript shows turn rows with an avatar, speaker, time and message. The model's unfinished text is a streaming tail whose waveform and dots appear beside the running recorded time.
- Step 5: My notes and Live transcript sit side by side under one header line, and the path bar offers three layout glyphs. The floating notes toolbar stays in its pane when a selection brings it up, and **Pause** and **Stop** are whole.
- Step 6: the path bar offers **Notes** and **Transcript** and one pane shows at a time. The floating toolbar moves tools into its three dots menu, the waveform gets shorter, and **Pause** and **Stop** stay whole.
- Step 7: captions appear as chunks commit, with no one-row-per-sentence requirement. `StreamingVadController` uses a 5 second maximum chunk and a 3 second hard-limit extension. `TranscriptFormatter.consolidate` merges consecutive same-speaker segments within 2 seconds subject to its line caps.
- Step 8: **Copy** changes to **Copied**.
- Step 10: the transcript holds the same sentences.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the live transcript pane fills with captions while you speak, **Copy** confirms and every product mention in a turn row and in the saved transcript reads `Velmoor`.
- FAIL when the live transcript pane stays empty, a turn row reads `vel more` while the dictionary holds that correction, or the turn rows and the saved transcript spell the product differently. The streaming tail may still read `vel more`.

### Failure Triage

1. Wait for the next transcribed chunk before judging an empty pane, because captions arrive per chunk.
2. Check that the dictionary entry still matches `vel more` and replaces it with `Velmoor`.
3. Compare the same sentence in **Transcript**, which separates a live view problem from a dictionary problem.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no meeting transcription model is downloaded so the meeting never starts.
- Undo: open **Dictionary**, select the `vel more` row, press Control-X and confirm with **Delete**. Then open **Meetings** and delete the fixture meeting row.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-recording/live-transcript.md`](../../feature-catalog/meeting-recording/live-transcript.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting recording
- Playbook ID: MUE-040
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-recording/live-transcript.md`
