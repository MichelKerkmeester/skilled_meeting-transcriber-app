---
title: "MUE-108 -- OpenAI API summaries"
description: "This scenario checks OpenAI API summaries for MUE-108: a saved meeting gets new notes from the OpenAI Responses API with a saved key."
version: 1.0.0.0
---

# MUE-108 -- OpenAI API summaries

---

## 1. OVERVIEW

This scenario selects OpenAI as the summary backend, saves an API key and regenerates the notes of a saved meeting. It checks that the key state and the model rows appear in Settings and that a run replaces the placeholder notes with a generated summary.

---

## 2. SCENARIO CONTRACT

Needs: recording, network-backend, api-key

Preconditions:
- Skilled Transcriber is installed and open.
- No OpenAI API key is stored in Skilled Transcriber, so the **API key** row reads **No API key configured** when **OpenAI** is selected.
- An OpenAI API key is at hand.
- This Mac has a working network connection.
- A fixture recording of the Lantern Orchard script, recorded through the app, is in the library with generated notes.

- Feature ID: MUE-108
- Feature Name: OpenAI API summaries
- Scenario Objective: A saved meeting receives new notes through the OpenAI Responses API after the key is saved.
- Exact Prompt: `I want to regenerate my meeting notes with my OpenAI API key.`

### Exact Command Sequence

1. Note the current **Summary provider** value. Click **Settings**, choose **Meetings**, set **Summary provider** to **OpenAI** and note the **Model** value that appears.
2. Click **API key**, paste the key and press Tab.
3. Choose **GPT-6.1 Sol (default)** in the **Model** menu and check the row under it.
4. Open the fixture recording.
5. Click into the notes text under **Notes**, select all and type `OpenAI check`. The notes block editor is always editable and autosaves, and there is no **Done** button.
6. Press Command-K, choose **Regenerate with** and then **OpenAI** > **GPT-6.1 Sol (default)**.
7. Wait until the **Regenerate summary** action is enabled again and the notes stop changing.

### Expected Signals

- Step 2: **Key configured** appears in the **Meeting summaries** section.
- Step 3: the **Model** menu reads **GPT-6.1 Sol (default)** and a **Thinking** row is visible.
- Step 5: the notes area shows only `OpenAI check`.
- Step 6: the **Regenerate summary** action beside the meeting tabs is greyed while the summary runs.
- Step 7: the notes show a generated summary with several sections instead of only the single line.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the notes become a generated summary with several sections instead of only the placeholder line and no **Couldn't Save Summary** alert appears.
- FAIL when the **OpenAI** option is missing from **Summary provider**, the key never shows **Key configured**, the run leaves only `OpenAI check` or an error alert appears.

### Failure Triage

1. Check that the key was pasted into the **API key** field and that **Key configured** appears.
2. Reopen the meeting and try **GPT-6.1 Sol (default)** once more.
3. Set **Summary provider** to another provider that is configured and re-summarize once, to check whether the summary path works at all.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no OpenAI key is held.
- Undo: Set the **Model** value back to the noted OpenAI value, then set **Summary provider** back to the noted value. Clear the **API key** field. Delete the fixture meeting.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`summaries-and-templates/openai-api.md`](../../feature-catalog/summaries-and-templates/openai-api.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Summaries and templates
- Playbook ID: MUE-108
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `summaries-and-templates/openai-api.md`
