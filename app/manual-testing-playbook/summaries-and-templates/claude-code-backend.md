---
title: "MUE-106 -- Claude Code summaries"
description: "This scenario checks Claude Code summaries for MUE-106: a saved meeting gets new notes from the Claude Code command line on this Mac."
version: 1.0.0.0
---

# MUE-106 -- Claude Code summaries

---

## 1. OVERVIEW

This scenario selects Claude Code as the summary backend and regenerates the notes of a saved meeting. It checks that the Claude Code sign-in is detected and that a run replaces the placeholder notes with a generated summary. The steps do not sign in or out of Claude Code.

---

## 2. SCENARIO CONTRACT

Needs: recording, network-backend

Preconditions:
- Skilled Transcriber is installed and open.
- Claude Code is installed and signed in on this Mac.
- This Mac has a working network connection.
- A fixture recording of the Lantern Orchard script, recorded through the app, is in the library with generated notes.

- Feature ID: MUE-106
- Feature Name: Claude Code summaries
- Scenario Objective: A saved meeting receives new notes from Claude Code while the Account row shows a connected sign-in.
- Exact Prompt: `I want to write new meeting notes with the Claude Code setup that is already signed in on this Mac.`

### Exact Command Sequence

1. Note the current **Summary provider** value. Click **Settings**, choose **Meetings** and set **Summary provider** to **Claude Code**.
2. Check that the **Account** row shows **Connected to Claude Code**.
3. Open the fixture recording.
4. Click into the notes text under **Notes**, select all and type `Claude Code check`. The notes block editor is always editable and autosaves, and there is no **Done** button.
5. Press Command-K, choose **Regenerate with** and then **Claude Code** > **Claude Sonnet**.
6. Wait until the **Regenerate summary** action is enabled again and the notes stop changing.

### Expected Signals

- Step 2: **Connected to Claude Code** shows under **Account**.
- Step 4: the notes area shows only `Claude Code check`.
- Step 5: the **Regenerate summary** action beside the meeting tabs is greyed while the summary runs.
- Step 6: the notes show a generated summary with several sections instead of only the single line.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the notes become a generated summary with several sections instead of only the placeholder line and no **Couldn't Save Summary** alert appears.
- FAIL when the run leaves only `Claude Code check`, a **Couldn't Save Summary** alert appears or **Claude Code** is missing from the **Summary provider** menu.

### Failure Triage

1. Confirm that the **Account** row reads **Connected to Claude Code**. If it offers a sign-in instead, sign in and click **Check again**.
2. Reopen the meeting and try **Claude Sonnet** once more.
3. Set **Summary provider** to another provider that is configured and re-summarize once, to check whether the summary path works at all.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example Claude Code is not installed or not signed in.
- Undo: Set **Summary provider** back to the noted value. Delete the fixture meeting.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`summaries-and-templates/claude-code-backend.md`](../../feature-catalog/summaries-and-templates/claude-code-backend.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Summaries and templates
- Playbook ID: MUE-106
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `summaries-and-templates/claude-code-backend.md`
