---
title: "MUE-093 -- Meeting notes by a model"
description: "This scenario checks Meeting notes by a model for MUE-093: a finished meeting recording shows model-written notes under Notes and the Meeting Summaries section offers a limit for the summary output"
version: 1.0.0.0
---

# MUE-093 -- Meeting notes by a model

---

## 1. OVERVIEW

This scenario checks that a finished meeting recording is turned into markdown notes by the chosen model and that the meeting shows those notes under **Notes**. It also checks the output limit that **Meeting summaries** offers for the summary. Two more behaviours in this build, a capped transcript notice and a notes language, need settings that no Skilled Transcriber screen shows, so they stay untested.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, network-backend, api-key, permission

Preconditions:
- Skilled Transcriber is installed and open and no meeting is recording.
- Microphone access is granted to Skilled Transcriber in System Settings.
- A meeting transcription model is downloaded and selected in Settings → **Meetings** → **Transcription**.
- In **Meeting summaries**, the **Summary provider** reads **OpenAI** and its **API key** row holds a working key.
- A post-meeting hook or an automatic export, if either is configured, also acts on the fixture recording. Leave both settings as they are.
- **Output token limit** reads **No added limit (default)** before step 1. Record `SKIP` instead when a saved limit is present.

- Feature ID: MUE-093
- Feature Name: Meeting notes by a model
- Scenario Objective: A finished fixture recording shows model-written notes under **Notes** and **Meeting summaries** offers an output token limit for the summary.
- Exact Prompt: `I want to record a meeting and see the notes the model writes for it.`

### Exact Command Sequence

1. Click **Meetings** in the sidebar.
2. Press Command-K and read the **Start meeting** row with its Command-N key cap. Then press Escape and press Command-N.
3. Read the fixture script aloud at a normal pace.
4. Click **Stop** in the meeting window, then click **Stop and process** in the **Stop recording?** sheet.
5. Wait until the **Processing on this Mac** banner is gone and the **Notes** and **Transcript** tabs appear.
6. Read the notes in the **Notes** segment.
7. Click **Settings** in the sidebar.
8. Click the **Meetings** tab in the Settings page's section navigation, open **Advanced** under **Meeting summaries** and read **Output token limit**.

### Expected Signals

- Step 2: the panel lists **Start meeting** with a Command-N key cap and closes after Escape. After Command-N the meeting window opens with the title **Meeting** and a timer.
- Step 4: the meeting page shows the progress banner **Processing on this Mac** (in the Meetings list the row carries an amber **Processing** chip under its title).
- Step 5: the banner is replaced by the **Notes** and **Transcript** tabs.
- Step 6: the notes show headings and bullet lines and no line begins with `## Summary failed`.
- Step 8: **Output token limit** reads **No added limit (default)**.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the finished meeting shows model-written notes with headings under **Notes** and **Advanced** in **Meeting summaries** offers **Output token limit**
- FAIL when the meeting shows an empty **Notes** segment or notes that begin with `## Summary failed` after processing or **Meeting summaries** has no **Output token limit** row under **Advanced**

### Failure Triage

1. Read the **Transcript** segment: an empty transcript means the microphone captured nothing.
2. Check that **Summary provider** still reads **OpenAI** and that its **API key** row holds a key.
3. Press Command-R on the meeting to write the notes once more.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no OpenAI key is saved or **Output token limit** holds a saved value instead of **No added limit (default)**.
- Undo: delete the fixture recording: open it, press Command-K, choose **Delete meeting…** and confirm with **Delete**. Leave **Summary provider** and **Output token limit** as they were.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`summaries-and-templates/meeting-summary.md`](../../feature-catalog/summaries-and-templates/meeting-summary.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Summaries and templates
- Playbook ID: MUE-093
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `summaries-and-templates/meeting-summary.md`
