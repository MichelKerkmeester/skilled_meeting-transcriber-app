---
title: "MUE-105 -- Templates manager"
description: "This scenario checks Templates manager for MUE-105: a custom structured template is created on the Templates page, previewed against an invented fixture, duplicated, reordered, set as default and deleted."
version: 1.0.0.0
---

# MUE-105 -- Templates manager

---

## 1. OVERVIEW

The Templates page is the dedicated list and detail page for meeting templates. It shows the read-only starters and the custom templates and edits a template's prompt and structured output skeleton with validated placeholders. This scenario creates one custom template with a skeleton, previews it with an invented fixture, duplicates it, moves it, sets it as default and deletes both copies again. In this fork the import merges by name, so a file that already matches the list changes nothing.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Muesli is installed and open.
- No custom template is named `Orchard recap` or `Orchard recap Copy`.
- The default template is noted before step 11 so it can be restored.

- Feature ID: MUE-105
- Feature Name: Templates manager
- Scenario Objective: A new custom template with an output skeleton shows in the list and detail pane, previews deterministically, duplicates with a unique name, moves within the custom list, becomes the default and disappears again on delete.
- Exact Prompt: `I want to make my own structured meeting template on a Templates page and manage it there.`

### Exact Command Sequence

1. Click **Templates** under **Library** in the sidebar.
2. Click **New template**.
3. Type `Orchard recap` into the **Name** field.
4. Click the **Prompt** box and type `## Lantern Budget`, then a new line and `## Path Decision`.
5. Click the **Output skeleton** box and type `# {{title}}`, then a new line and `{{summary}}`; open **Insert placeholder** and choose `{{decisions}}`.
6. Open the **Preview** fixture switch and choose **Fixture Customer Call**.
7. Click **Save**.
8. Right-click the `Orchard recap` row and choose **Duplicate**.
9. Type `Orchard recap Copy duplicate` into the **Name** field and click **Save**.
10. Right-click the `Orchard recap` row and choose **Move down**.
11. Open `Orchard recap` and switch on **Set as default**.
12. Click **Meetings** in the sidebar, press Command-K, choose **Meeting templates…**, then read that the **Templates** page opens again with the same list.
13. Click the actions menu on the `Orchard recap` row, choose **Delete** and confirm **Delete**.
14. Delete `Orchard recap Copy duplicate` the same way.

### Expected Signals

- Step 1: the page title reads **Templates** and the list shows **Starters** with Auto and the five built-ins, then **Custom** with an empty state **No custom templates yet**.
- Step 2: the detail pane shows **New template**, the **Name** field, the **Output skeleton** editor with the six placeholder legend entries, the **Prompt** editor and the **Preview** panel.
- Step 5: the skeleton contains `# {{title}}`, `{{summary}}` and `{{decisions}}`, and the placeholder legend lists app-filled `{{title}}`, `{{date}}`, `{{attendees}}` and model-filled `{{summary}}`, `{{action_items}}`, `{{decisions}}`.
- Step 6: the preview shows **Fixture Customer Call**, `Date not recorded` and sample content from the invented fixture, with the notice that model placeholders show sample content from an invented fixture.
- Step 7: the row `Orchard recap` appears under **Custom** with a **Skeleton** badge and the detail pane shows **Edit template**.
- Steps 8 and 9: the second template is named `Orchard recap Copy duplicate`, the duplicated row carries the same **Skeleton** badge and opening it shows the same skeleton and prompt.
- Step 10: `Orchard recap` sits below `Orchard recap Copy duplicate` in the **Custom** list.
- Step 11: **Set as default** is on, `Orchard recap` shows the **Default** badge and **Settings** under **Meetings** shows the same **Default template**.
- Step 12: the **Templates** page opens again with the same list.
- Step 14: both custom rows are gone and **Custom** shows **No custom templates yet** again.
- An unknown placeholder such as `{{owner}}` in the skeleton marks the error line, blocks **Save** and names the nearest allowed placeholder.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the Templates page shows the starters and custom sections, the structured template saves and previews with invented fixtures, duplicate names are unique, move down changes the custom order, the default badge follows Settings and deletes remove the rows
- FAIL when the Templates page is missing, the skeleton placeholder legend or preview is missing, **Save** accepts an unknown placeholder, a duplicate row appears with the same name, or a deleted row survives

### Failure Triage

1. Click **Meetings** in the sidebar, press Command-K, choose **Meeting templates…** and check that it opens the **Templates** page in the sidebar.
2. Reopen **New template** and check the **Output skeleton** editor for a red error line before **Save**.
3. Try the delete once more and read the message in the page banner.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the Templates page does not open.
- Undo: click **Delete** on each `Orchard recap` row and confirm, then set the **Default template** row back to the name noted before step 11.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`summaries-and-templates/templates-manager.md`](../../feature-catalog/summaries-and-templates/templates-manager.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Summaries and templates
- Playbook ID: MUE-105
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `summaries-and-templates/templates-manager.md`
