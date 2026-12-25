---
title: "MUE-103 -- Templates manager"
description: "This scenario checks Templates manager for MUE-103: the Auto and starter notes read, a custom template gets its output layout from headings and the Insert placeholder menu, shows invented sample notes under its layout, duplicated, reordered, set as default and deleted."
version: 1.0.0.0
---

# MUE-103 -- Templates manager

---

## 1. OVERVIEW

The Templates page is the dedicated list and detail page for meeting templates. It shows the custom templates above the read-only starters and edits a template as one document: the stored prompt is labelled **Instructions** and the stored skeleton **Output layout**, and the action bar carries the shared edit session with one Cancel and one Save. This scenario reads the Auto starter, creates one custom template from headings, inserts a placeholder with the Insert placeholder menu, reads its sample result, duplicates it, moves it, sets it as default, checks that an unsaved edit survives a way out and deletes both copies again. In this fork the import merges by name, so a file that already matches the list changes nothing.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.
- **Custom** contains no pre-existing templates before step 1. Record `SKIP` otherwise, so ordering, deletion, default selection and the duplicate name stay deterministic.
- The default template is noted before step 12 so it can be restored.

- Feature ID: MUE-103
- Feature Name: Templates manager
- Scenario Objective: The page lists custom templates first and explains Auto and the starters. A new custom template builds its output layout from level-two and level-three headings, takes placeholders at the cursor, shows a deterministic sample result, duplicates with a unique name, moves within the custom list, becomes the default and disappears again on delete.
- Exact Prompt: `I want to make my own structured meeting template on a Templates page and manage it there.`

### Exact Command Sequence

1. Click **Templates** under **Library** in the sidebar.
2. Click the **Auto** row under **Starters** and read the detail pane.
3. Click **New template**.
4. Type `Orchard recap` into the name field.
5. Click the **Instructions** box and type `## Lantern Budget`, then a new line and `### Path Decision`.
6. In the callout under **Instructions**, click **Create layout from headings**.
7. Click at the end of the **Lantern Budget** heading in the **Output layout** document, press Return, then open **Insert placeholder** and choose **Summary**.
8. Under **Sample result**, click **Customer call** and then **Planning session** beside **Sample meeting**. Then click **Show as text** and **Show as document**.
9. Press Command-S.
10. Right-click the `Orchard recap` row and choose **Duplicate**. Keep the automatic unique name `Orchard recap Copy` and just press Command-S.
11. Right-click the `Orchard recap` row and choose **Move down**.
12. Open `Orchard recap` and switch on **Use for new meetings**. Keep the switch staged as **Unsaved** until you press Command-S. Then open **Settings → Meetings** and verify **Default template** before continuing to step 13.
13. Click **Meetings** in the sidebar, press Command-K, choose **Meeting templates…**, then read that the **Templates** page opens again with the same list.
14. Open `Orchard recap`, add ` Kept` to **Instructions**, click **Meetings** and then **Templates**, and read that the edit and **Unsaved** return without a question. Press Command-S.
15. Right-click the `Orchard recap` row, choose **Delete…** and confirm **Delete**.
16. Delete `Orchard recap Copy` the same way, using **Delete…** for the row action and **Delete** for the confirmation button.

### Expected Signals

- Step 1: the action bar reads **Templates**, the list starts against the sidebar with the **Custom** header carrying **Import…** and **+ New**, then **Starters · Read only** with Auto and the five built-ins. With no custom template the detail shows **Create your first template** with a filled **New template**, and the action bar shows the same filled button. Up and Down walk the rows in that order. The action bar is the first row of the page with a hairline under it, and the list takes about a quarter of the width, up to 268 points, while the editor sits centred beside it with even margins.
- Step 2: the action bar reads **Templates** with **Auto** as its context. The detail pane shows the **Starter** label, the icon tile and title, **Default** while Auto is the default, the callout "Auto is the general fallback." with "It does not choose a template for you.", the **Instructions** header over the text in the same box and type as the editor, and **Output layout** reading "None. Auto uses the layout written in its instructions."
- Step 3: the detail pane shows the **New template** label, the icon chip left of an empty title field reading **Untitled template**, **Start from a starter** with a chevron that opens the app's own menu panel, the **Use for new meetings** row with "Existing meeting notes stay as they are.", then **Instructions**, **Output layout** marked **Optional** with **Show as text** and **Insert placeholder**, and **Sample result** under it. The action bar shows one **Cancel** with Escape and a disabled **Save** with Command-S. Escape before anything is typed closes the draft, as **Cancel** does, also with the caret in **Instructions** or **Output layout**. In a narrow window it returns to the list. Click **New template** again to go on.
- Step 5: a callout reads "Your instructions contain 2 headings." and names that the other section would keep the text you write under it, with **Create layout from headings** and **Keep instructions only**. The **Sample result** lists `Lantern Budget` and `Path Decision` as the sections the model is asked for.
- Step 6: the layout shows a large heading with a **Title** chip, the date and attendees lines with their chips, and **Lantern Budget** and **Path Decision** each at its own heading level, and the callout is gone.
- Step 7: a **Summary** chip lands on the new line under **Lantern Budget**, at the cursor, not at the end of the layout. Command-Z removes it. The action bar reads **Templates** with a warning dot and **Unsaved**, and **Save** is filled.
- Step 8: the invented sample notes card captioned **Sample meeting** holds the two headings and the switch beside the caption changes its meeting, without saving. The text view shows `## Lantern Budget` with `{{summary}}` under it, and the document comes back unchanged.
- Step 9: the row `Orchard recap` appears last in **Custom** with **Custom layout** under its name, and **Unsaved** leaves the action bar. A new template is appended to the custom list and the list draws that order.
- Step 10: the second template keeps the automatic unique name `Orchard recap Copy`, carries the same **Custom layout** line and shows the same layout and instructions.
- Step 11: `Orchard recap` sits below `Orchard recap Copy` in the **Custom** list.
- Step 12: the switch is staged as **Unsaved** until Command-S. After Command-S the row reads **Default for new meetings** under its name and **Settings → Meetings** shows the same **Default template**. Leaving the page is not presented as saving the default.
- Step 13: the **Templates** page opens again with the same list.
- Step 14: the added word and **Unsaved** return when the page reopens, with no leave question. Command-S saves the edit and **Unsaved** leaves.
- Step 16: both custom rows are gone and the detail shows the **Auto** starter.
- With unsaved changes, clicking another row shows the inline **Leave this draft?** banner under the header naming the destination, with **Keep editing** and **Discard changes**. Escape, the header's **Cancel** and, for a new draft, **Cancel** in the Actions panel all keep editing, and any of them again discards the draft. **Save** and Command-S save the draft and close the banner. In one column **Discard changes** on the way back to the list leaves no Unsaved draft behind.
- An unknown placeholder such as `{{owner}}` in the layout marks the error line, blocks **Save** and names the nearest allowed placeholder.
- Library page review: list metadata sits below the name, an unknown placeholder shows its notice with Remove line and a marked line, Save is disabled and the bar's **1 error** jumps to the line, the sample result shows the reading-type sample notes card with the model input behind What is sent to the model, and the narrow header keeps the **‹ Templates** back link with the template kind label beside it.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the Templates page shows Custom above Starters with the Auto and starter notes, the heading helper reads both heading levels, the Insert placeholder menu inserts at the cursor, the template saves and shows its sample result with invented notes, the action bar shows one Cancel and one Save, duplicate names are unique, move down changes the custom order, the default switch follows Settings, an unsaved edit survives a way out and deletes remove the rows
- FAIL when Starters sit above Custom, the Auto note is missing, Cancel shows twice, the helper drops a `###` heading, a placeholder appends at the end while the cursor sat elsewhere in the layout, **Save** accepts an unknown placeholder, a duplicate row appears with the same name, or a deleted row survives

### Failure Triage

1. Click **Meetings** in the sidebar, press Command-K, choose **Meeting templates…** and check that it opens the **Templates** page in the sidebar.
2. Reopen **New template** and check the **Output layout** document for a red error line and the bar's error count before saving.
3. Try the delete once more and read the message in the page banner.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the Templates page does not open or **Custom** already contains a template.
- Undo: choose **Delete…** on each `Orchard recap` row and confirm **Delete**, then set the **Default template** row back to the name noted before step 12.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`summaries-and-templates/templates-manager.md`](../../feature-catalog/summaries-and-templates/templates-manager.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Summaries and templates
- Playbook ID: MUE-103
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `summaries-and-templates/templates-manager.md`
