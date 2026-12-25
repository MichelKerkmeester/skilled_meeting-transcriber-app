---
title: "MUE-256 -- Chat skills"
description: "This scenario checks Chat skills for MUE-256: the Skills book icon opens a grouped, searchable skills menu, a skill hidden in Manage skills leaves the menu and still answers a search, and picking a skill sends nothing."
version: 1.0.0.0
---

# MUE-256 -- Chat skills

---

## 1. OVERVIEW

This scenario checks that the Skills book icon in the Chat header opens the skills menu grouped as **From your history**, **Meeting templates** and **Yours**, with one line under each skill and a preview of the highlighted one. It then hides one built-in template in **Manage skills**, moves a skill with the keyboard, and checks that the hidden template leaves the menu and the "/" list yet still answers a search. Picking a skill only tags the draft, so no answer is sent and no network call is needed. Undo shows the template again and puts the order back.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.
- Chat opens and the composer is empty.

- Feature ID: MUE-256
- Feature Name: Chat skills
- Scenario Objective: The Skills book icon opens a grouped skills menu with a line per skill, a skill hidden in **Manage skills** leaves the menu and the empty "/" list but a search still finds it marked **Hidden**, and picking a skill tags the draft without sending.
- Exact Prompt: `I want to see what each chat skill does, hide one I never use and still find it when I search.`

### Exact Command Sequence

1. Click **Chat** in the sidebar and click **New chat** in the window header.
2. Click the Skills book icon in the header.
3. Type `candidate`, then press Escape.
4. Click the Skills book icon again and click **Manage skills…** in the fixed footer.
5. In the sheet, click **Hiring** under **Meeting templates** and clear its **In menu** box.
6. Click **Stand-up**, press Option-Command-Up once, then press Escape.
7. Click the Skills book icon, read the **Meeting templates** group, then type `candidate`.
8. Press Escape, click in the composer and type `/` and then `hiring`.
9. Press Return.

### Expected Signals

- Step 2: the app's Menu panel opens under the Skills book icon with a **Search skills…** field, the short tip "Skills are saved instructions. Pick one, add your question, then send." on a first open, the three groups with a quiet note after each title, a line under every skill, preview reserved for inputs such as a topic, and a fixed footer with **Manage skills…**. The open Skills book icon shows a selected plate and its tooltip reads **Skills (/)** and dismissing the tip keeps focus in search.
- Step 3: the list narrows to **Hiring**, found by its line with the shared highlight, and Escape closes the menu.
- Step 4: the **Manage skills** sheet opens over the Chat window with the groups, an **In menu** checkbox column and a drag handle per skill, and the detail of the selected skill.
- Step 5: the detail of **Hiring** shows the **Hidden** badge and the sentence "Hidden from the Skills menu and the initial / list. You can still find Hiring by typing /hir or searching Skills." beside the **In menu** checkbox turned off, and the actions offer **Duplicate to edit…** and **Open in Templates** with the editing rule "Built-in skills can't be edited or deleted. Edit a copy instead." and no **Delete…**.
- Step 6: **Stand-up** moves one place up inside **Meeting templates**, and Escape closes the sheet without closing the window while focus returns to the opener.
- Step 7: **Hiring** is not in **Meeting templates** and **Stand-up** sits in its new place. Typing `candidate` shows **Hiring** marked **Hidden** marked with the shared highlight.
- Step 8: the "/" list opens as the Insert skill panel with **Keep /hiring** for the typed `/hiring` query and an Esc key cap, ranks title prefixes first, shows **Hiring** with **Meeting template** and the **Hidden** badge, marks the match with the shared highlight, and keeps **Insert**, **Review before sending**, New…, Import… and Manage… in a fixed footer while Send stays in the composer, disabled.
- Step 9: the composer shows **Hiring** as a bold tag in front of the draft and no answer starts.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the menu shows the three groups with a line per skill, **Hiring** leaves the menu after step 5 and comes back for a search marked **Hidden**, **Stand-up** moved inside its group and step 9 only tags the draft.
- FAIL when the menu is a plain native list, a skill has no line, **Hiring** still shows in the menu after step 5 or a search cannot find it, the order did not change, or Return sends a question.

### Failure Triage

1. Open **Manage skills…** again and check the **In menu** box and the order of **Meeting templates**.
2. Close and reopen the Chat window, then repeat steps 7 and 8.
3. Look for an error line above the composer and read it.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example Chat does not open.
- Undo: clear the draft, open **Manage skills…**, tick **In menu** for **Hiring**, click **Stand-up** and press Option-Command-Down once.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-chat/chat-skills.md`](../../feature-catalog/meeting-chat/chat-skills.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting chat
- Playbook ID: MUE-256
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-chat/chat-skills.md`
