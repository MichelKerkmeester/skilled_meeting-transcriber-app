---
title: "MUE-105 -- Re-summarize a meeting"
description: "This scenario checks Re-summarize a meeting for MUE-105: a saved meeting keeps its stored template instructions when it is summarized again after the template text changes."
version: 1.0.0.0
---

# MUE-105 -- Re-summarize a meeting

---

## 1. OVERVIEW

This scenario applies a custom template to a saved meeting, then edits that template and re-summarizes the meeting. It checks that the new notes still follow the template instructions stored with the meeting. The missing stored template name that this fork also handles cannot be produced from the app, so the scenario tests the same saved prompt path through the template edit.

---

## 2. SCENARIO CONTRACT

Needs: recording, network-backend, api-key

Preconditions:
- Skilled Transcriber is installed and open.
- This Mac has a working network connection.
- A fixture recording of the Lantern Orchard script, recorded through the app, is in the library with generated notes.
- No custom template named `Lantern Recap` exists.
- No OpenAI API key is stored in Skilled Transcriber, so the **API key** row reads **No API key configured** when **OpenAI** is selected.
- An OpenAI API key is at hand.

- Feature ID: MUE-105
- Feature Name: Re-summarize a meeting
- Scenario Objective: A saved meeting keeps the template instructions it was summarized with after the template text is edited and the meeting is summarized again.
- Exact Prompt: `I want to summarize my saved meeting again and have it keep the template instructions it was saved with.`

### Exact Command Sequence

1. Note the current **Summary provider** value. Click **Settings**, choose **Meetings** and set **Summary provider** to **OpenAI**.
2. Click **API key**, paste the key and press Tab. Under **Meeting notes**, click **Manage templates…**.
3. Click **New template**, type `Lantern Recap` into the title field (its placeholder reads **Untitled template**), type `Begin the notes with the exact line SNAPSHOT TEMPLATE.` into **Instructions** and press Command-S (or click **Save**).
4. Open the fixture recording. Press Command-T and choose `Lantern Recap` under **Custom templates**.
5. Press Command-K, choose **Regenerate with** and then **OpenAI** > **GPT-6.1 Sol (default)**. Wait until the **Regenerate summary** action is enabled again and the notes stop changing. The notes contain `SNAPSHOT TEMPLATE`.
6. Go to **Settings** > **Meetings** > **Manage templates…**, click the `Lantern Recap` row, change **Instructions** to `Begin the notes with the exact line EDITED TEMPLATE.` and press Command-S (or click **Save**).
7. Return to the fixture meeting. Click into the notes text under **Notes**, select all and type `Neutral notes`. The notes block editor is always editable and autosaves (Saving then Saved on this Mac), and there is no **Done** button.
8. Press Command-K, choose **Regenerate with** and then **OpenAI** > **GPT-6.1 Sol (default)**. Wait until the **Regenerate summary** action is enabled again and the notes stop changing.

### Expected Signals

- Step 2: **Key configured** appears in the **Meeting summaries** section.
- Step 3: a `Lantern Recap` row appears under **Custom** and its **Instructions** hold the marker sentence.
- Step 5: the notes contain `SNAPSHOT TEMPLATE`.
- Step 6: the `Lantern Recap` row's **Instructions** read the new marker sentence.
- Step 7: the notes show only `Neutral notes`.
- Step 8: the notes contain `SNAPSHOT TEMPLATE` and do not contain `EDITED TEMPLATE`.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the second summary keeps the stored template instructions, so the notes contain `SNAPSHOT TEMPLATE` and never `EDITED TEMPLATE`.
- FAIL when the second summary follows the edited template so the notes contain `EDITED TEMPLATE` or a **Couldn't Save Summary** alert appears.

### Failure Triage

1. Open the `Lantern Recap` row on the Templates page and check that its **Instructions** read `Begin the notes with the exact line EDITED TEMPLATE.`
2. Open the fixture meeting, press Command-K and check that the summary action reads **Regenerate summary** and not **Apply template**.
3. Click into the notes text and check that the notes before step 8 contain `Neutral notes` and neither marker. Option-Command-E toggles the transcript editor, not the notes.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no OpenAI key is held, so the missing stored template name case stays unchecked.
- Undo: Delete the fixture meeting. On the Templates page, right-click the `Lantern Recap` row, choose **Delete…** and confirm **Delete**. Set **Summary provider** back to the noted value and clear the **API key** field.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`summaries-and-templates/resummarize.md`](../../feature-catalog/summaries-and-templates/resummarize.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Summaries and templates
- Playbook ID: MUE-105
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `summaries-and-templates/resummarize.md`
