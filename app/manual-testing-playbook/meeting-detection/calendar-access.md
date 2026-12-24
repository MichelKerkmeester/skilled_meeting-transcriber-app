---
title: "MUE-069 -- Calendar access"
description: "This scenario checks Calendar access for MUE-069: the row reports the macOS permission and follows a change made in System Settings"
version: 1.0.0.0
---

# MUE-069 -- Calendar access

---

## 1. OVERVIEW

This scenario checks the **Calendars** row in the **Permissions** section of **General** and that it follows a change made in System Settings. Every meeting list and every reminder rests on that permission, so a stale row hides the reason a list is empty. The macOS request itself only appears for a copy of the app that has never asked, so this run checks the state texts and the way back.

---

## 2. SCENARIO CONTRACT

Needs: permission

Preconditions:
- Skilled Transcriber is installed and open.
- Skilled Transcriber holds Calendar access before step 1, so the row can be seen in both states.

- Feature ID: MUE-069
- Feature Name: Calendar access
- Scenario Objective: The row shows **Granted** with access, shows **Open System Settings** without it, opens the Calendars pane and returns to **Granted** after access comes back.
- Exact Prompt: `I want to see whether Skilled Transcriber can read my calendar and get to the setting that controls it.`

### Exact Command Sequence

1. Click **Settings** in the sidebar and click **General**.
2. Scroll to the **Permissions** heading and note the **Calendars** row.
3. In System Settings, go to Privacy & Security then Calendars and turn Skilled Transcriber off.
4. Return to Skilled Transcriber, click **Settings** then **General** and scroll to the **Permissions** heading.
5. Click **Open System Settings** in the **Calendars** row.
6. Turn Skilled Transcriber back on in the Calendars list.
7. Return to Skilled Transcriber, click **Settings** then **General** and scroll to the **Permissions** heading.

### Expected Signals

- Step 2: the **Calendars** row shows **Granted** beside a small green dot, with the description **Used to show upcoming meetings and reminders.**
- Step 4: the row shows an **Open System Settings** button where **Granted** stood, because macOS cannot ask again once it has answered.
- Step 5: System Settings opens on the Calendars list under Privacy & Security.
- Step 7: the row shows **Granted** again.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the row reads **Granted**, turns to **Open System Settings** once access is off, its button opens the Calendars list and the row reads **Granted** again once access returns.
- FAIL when the row keeps reading **Granted** after access is turned off, its button opens another system pane or the row stays on **Open System Settings** after access is turned back on.

### Failure Triage

1. Check that the entry you switched in the Calendars list belongs to the copy of Skilled Transcriber you are running and not to another copy.
2. Click **General** again so the row reads the permission afresh, because the section rereads the state when a pane is selected and when the app becomes active.
3. Quit Skilled Transcriber, open it again and check the row once more.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the Calendars list in System Settings holds no entry for this copy of Skilled Transcriber.
- Undo: turn Calendar access back on for Skilled Transcriber in System Settings, return to **Settings** then **General** and confirm the row reads **Granted**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-detection/calendar-access.md`](../../feature-catalog/meeting-detection/calendar-access.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting detection
- Playbook ID: MUE-069
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-detection/calendar-access.md`
