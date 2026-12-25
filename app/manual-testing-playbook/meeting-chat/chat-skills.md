---
title: "MUE-256 -- Chat skills"
description: "This scenario checks Chat skills for MUE-256: the Skills book icon opens a grouped, searchable skills menu, a skill hidden in Manage skills leaves the menu and still answers a search, and picking a skill sends nothing."
version: 1.0.0.0
---

# MUE-256 -- Chat skills

---

## 1. OVERVIEW

This scenario checks that the Skills book icon in the Chat header opens the skills menu grouped by source, with **Yours** only when at least one visible custom template exists. Empty groups are dropped. Only a skill that requires a query has a preview part, currently Project brief. The scenario records every initial **In menu** state and the full initial order before it changes anything. It then checks that **Hiring** is hidden and absent from the unfiltered menu yet still answers a search, and moves adjacent visible rows so the order change is visible. Picking a skill only tags the draft, so no answer is sent and no network call is needed. Undo restores every original checkbox and the original order.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.
- Chat opens and the composer is empty.

- Feature ID: MUE-256
- Feature Name: Chat skills
- Scenario Objective: The Skills book icon opens each non-empty skill group with a line per skill, **Hiring** is absent from the unfiltered menu but a search still finds it marked **Hidden**, adjacent visible rows change order and picking a skill tags the draft without sending.
- Exact Prompt: `I want to see what each chat skill does, hide one I never use and still find it when I search.`

### Exact Command Sequence

1. Click **Chat** in the sidebar and click **New chat** in the window header. Click the Skills book icon, click **Manage skills…**, record every initial **In menu** state and the full initial order, then press Escape.
2. Click the Skills book icon in the header.
3. Type `candidate`, then press Escape.
4. Click the Skills book icon again and click **Manage skills…** in the fixed footer.
5. In the sheet, click **Hiring** under **Meeting templates**. Clear its **In menu** box if it is on. If it was already off, leave it off and record that initial state.
6. If every skill was initially visible in the default order and **Stand-up** sits immediately before **Weekly team meeting**, click **Stand-up** and press Option-Command-Down once. Otherwise choose adjacent visible rows in one group, record the pair and move the upper row down once. Press Escape.
7. Click the Skills book icon, read the **Meeting templates** group, then type `candidate`.
8. Press Escape, click in the composer and type `/` and then `hiring`.
9. Press Return.

### Expected Signals

- Step 1: the initial checkbox states and full order are recorded, and Escape closes **Manage skills** without closing the Chat window.
- Step 2: the app's Menu panel opens under the Skills book icon with a **Search skills…** field, the short tip "Skills are saved instructions. Pick one, add your question, then send." on a first open, each non-empty group with a quiet note after its title, a line under every skill and a fixed footer with **Manage skills…**. **Yours** appears only when at least one visible custom template exists. A preview appears only for a skill with `requiresQuery == true`, currently **Project brief**. The open Skills book icon shows a selected plate and its tooltip reads **Skills (/)**, and dismissing the tip keeps focus in search.
- Step 3: **Hiring** appears, found by its line with the shared highlight. Other skills whose title, summary or id match `candidate` may also appear. Escape closes the menu.
- Step 4: the **Manage skills** sheet opens over the Chat window with the groups, an **In menu** checkbox column and a drag handle per skill, and the detail of the selected skill.
- Step 5: the detail of **Hiring** shows its kind and origin badges, the sentence "Hidden from the Skills menu and the initial / list. You can still find Hiring by typing /hir or searching Skills." and the **In menu** checkbox turned off. The actions offer **Duplicate to edit…** and **Open in Templates** with the editing rule "Built-in skills can't be edited or deleted. Edit a copy instead." and no **Delete…**. No **Hidden** badge is required in this detail pane.
- Step 6: for the all-visible default order, **Stand-up** moves down once and swaps with **Weekly team meeting**. Otherwise the chosen upper visible row swaps with the next visible row. Escape closes the sheet without closing the window while focus returns to the opener.
- Step 7: **Hiring** is not in the unfiltered **Meeting templates** group. For the all-visible default order, **Stand-up** sits after **Weekly team meeting**. Otherwise the moved row sits after its recorded visible neighbor. Typing `candidate` shows **Hiring** marked **Hidden** with the shared highlight, alongside any other matching skills.
- Step 8: the "/" list opens as the Insert skill panel with **Keep /hiring** for the typed `/hiring` query and a key cap reading **esc**, ranks title prefixes first, shows **Hiring** with **Meeting template** and the **Hidden** badge, marks the match with the shared highlight, and keeps **Insert**, **Review before sending**, New…, Import… and Manage… in a fixed footer while Send stays in the composer, disabled.
- Step 9: the composer shows **Hiring** as a bold tag in front of the draft and no answer starts.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the menu shows each non-empty group with a line per skill, includes **Yours** only when a visible custom template exists, **Hiring** is absent from the unfiltered menu and comes back for a search marked **Hidden**, the visible order changes and step 9 only tags the draft.
- FAIL when the menu is a plain native list, a skill has no line, **Hiring** still shows in the unfiltered menu after step 5 or a search cannot find it, the visible order did not change or Return sends a question.

### Failure Triage

1. Open **Manage skills…** again and compare every **In menu** box and the full order with the initial record from step 1.
2. Close and reopen the Chat window, then repeat steps 7 and 8.
3. Look for an error line above the composer and read it.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example Chat does not open or no adjacent visible rows are available for the order check.
- Undo: clear the draft and open **Manage skills…**. Restore every original **In menu** checkbox from step 1, including leaving **Hiring** hidden if it started hidden. For the all-visible default order, click **Stand-up** and press Option-Command-Up once to reverse the downward move. Otherwise drag the rows back into the full original order recorded in step 1.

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
