---
title: "MUE-244 -- Automatic full pass after a meeting"
description: "This scenario checks the automatic full pass for MUE-244: a meeting that ends with a saved recording is transcribed again in full, the transcript editor stays disabled while the pass runs, and the guard keeps any transcript or notes edit made meanwhile."
version: 1.0.0.0
---

# MUE-244 -- Automatic full pass after a meeting

---

## 1. OVERVIEW

This scenario checks the automatic full pass. It records a short meeting with the setting on, stops it, follows the "Re-transcribing" progress and reads the replaced transcript. It matters because the pass must run without a click, must not let an edit be lost under it and must stay quiet about a second completion notification.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download

Preconditions:
- Skilled Transcriber is installed and open.
- **Save meeting recording** in **Settings** under **Meetings** is set to **Always**. Note your value first.
- **Re-transcribe after each meeting** is on. It is on by default and sits under **Recording format**. Note your value first.
- A meeting transcription model is downloaded in **Models**.
- No meeting is recording and no meeting is being re-transcribed.

- Feature ID: MUE-244
- Feature Name: Automatic full pass after a meeting
- Scenario Objective: After a short meeting ends, the meeting shows Re-transcribing and then the transcript is replaced. The **Edit transcript** action stays greyed while the pass runs.
- Exact Prompt: `I want each meeting transcribed again in full as soon as it ends, without asking for it.`

### Exact Command Sequence

1. Open Settings and click **Meetings**. Confirm **Re-transcribe after each meeting** is on and **Save meeting recording** is `Always`.
2. Click **Meetings** in the sidebar and press Command-N.
3. Read the first two lines of the fixture script aloud and click **Stop**. Read the warning and confirm Stop recording (or press Command-Delete).
4. Watch the meeting row and the meeting header right after **Stop**.
5. Wait until the progress is gone and open the meeting.
6. Read the transcript and the notes.
7. Click **Meetings** in the sidebar and press Command-N to start another short meeting.
8. Read three lines of the fixture script aloud, click **Stop**. Read the warning and confirm Stop recording (or press Command-Delete). Open the meeting at once, while the strip still reads **Re-transcribing**.
9. Click **Transcript**, press Command-K and point at **Edit transcript**, then wait until the strip is gone and open the panel again.

### Expected Signals

- Step 1: the **Re-transcribe after each meeting** toggle is on.
- Step 3: the warning offers **Stop recording** and **Cancel**, with **Cancel** as the default. Cancel, Return or Escape leaves the recording running. The timer and **Stop** button remain until you confirm.
- Step 4: only after confirmation, the meeting shows **Preparing model…** and then **Re-transcribing · N%** with a progress bar, and no second completion banner appears.
- Step 5: the progress is gone and the meeting opens with the replaced transcript.
- Step 6: the transcript and the notes match the full pass, and any note you wrote by hand is kept.
- Step 8: the warning offers **Stop recording** and **Cancel**, with **Cancel** as the default. Cancel, Return or Escape leaves the recording running. Only after confirmation does the strip read **Preparing model…** or **Re-transcribing · N%**.
- Step 9: **Edit transcript** is greyed while the strip shows, and it can be chosen once the strip is gone. The panel item reads **Done editing** while an edit runs.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when a meeting that ends with a saved recording is transcribed again without a click, the transcript is replaced, and **Edit transcript** stays greyed until the pass ends.
- FAIL when the pass never starts, the transcript keeps the live text, a second completion banner appears or **Edit transcript** can be chosen while the pass runs.

### Failure Triage

1. Check **Re-transcribe after each meeting** is on and **Save meeting recording** is `Always`.
2. Check **Models** for a downloaded meeting transcription model.
3. Check no other meeting is recording or transcribing and no keep-or-delete alert is open.
4. When the strip ends with **You edited this meeting before its final transcript was ready, so your version was kept.**, something outside the editor changed the transcript or the notes during the pass, and the pass left them as they were.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no meeting transcription model is downloaded.
- Undo: turn **Re-transcribe after each meeting** and **Save meeting recording** back to the values you noted, then delete the fixture meetings with **Delete meeting…** in the Command-K panel.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meetings-library/automatic-full-pass.md`](../../feature-catalog/meetings-library/automatic-full-pass.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meetings library
- Playbook ID: MUE-244
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meetings-library/automatic-full-pass.md`
