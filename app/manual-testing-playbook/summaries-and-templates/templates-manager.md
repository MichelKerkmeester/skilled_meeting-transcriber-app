---
title: "MUE-103 -- Templates manager"
description: "This scenario checks Templates manager for MUE-103: the Auto and starter notes read, a custom template gets its output layout from headings and chips, is previewed against an invented fixture, duplicated, reordered, set as default and deleted."
version: 1.0.0.0
---

# MUE-103 -- Templates manager

---

## 1. OVERVIEW

The Templates page is the dedicated list and detail page for meeting templates. It shows the custom templates above the read-only starters and edits a template as a guided stack: the stored prompt is labelled **Instructions** and the stored skeleton **Output layout**, each with one line of help. This scenario reads the Auto starter, creates one custom template from headings, inserts placeholders with the chips, previews it with an invented fixture, duplicates it, moves it, sets it as default and deletes both copies again. In this fork the import merges by name, so a file that already matches the list changes nothing.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.
- No custom template is named `Orchard recap` or `Orchard recap Copy`.
- The default template is noted before step 12 so it can be restored.

- Feature ID: MUE-103
- Feature Name: Templates manager
- Scenario Objective: The page lists custom templates first and explains Auto and the starters. A new custom template builds its output layout from level-two and level-three headings, takes placeholders at the cursor, previews deterministically, duplicates with a unique name, moves within the custom list, becomes the default and disappears again on delete.
- Exact Prompt: `I want to make my own structured meeting template on a Templates page and manage it there.`

### Exact Command Sequence

1. Click **Templates** under **Library** in the sidebar.
2. Click the **Auto** row under **Starters** and read the detail pane.
3. Click **New template**.
4. Type `Orchard recap` into the name field.
5. Click the **Instructions** box and type `## Lantern Budget`, then a new line and `### Path Decision`.
6. In the callout under **Output layout**, click **Create layout from headings**.
7. Click at the end of the `## Lantern Budget` line in the **Output layout** box, press Return, then click the `{{summary}}` chip under **Written by the model**.
8. Open the **Preview** fixture switch and choose **Fixture Customer Call**.
9. Click **Save**.
10. Right-click the `Orchard recap` row and choose **Duplicate**, type `Orchard recap Copy duplicate` into the name field and click **Save**.
11. Right-click the `Orchard recap` row and choose **Move down**.
12. Open `Orchard recap` and switch on **Use for new meetings**.
13. Click **Meetings** in the sidebar, press Command-K, choose **Meeting templates…**, then read that the **Templates** page opens again with the same list.
14. Right-click the `Orchard recap` row, choose **Delete** and confirm **Delete**.
15. Delete `Orchard recap Copy duplicate` the same way.

### Expected Signals

- Step 1: the page title reads **Templates**, the list starts against the sidebar with **Custom** and the empty state **No custom templates yet**, then **Starters** with the note "Read-only. Duplicate one to change it." and Auto with a **Fallback** badge, then the five built-ins. Up and Down walk the rows in that order. The action bar is the first row of the page with a hairline under it, and in a wide window the list takes about a quarter of the width while the editor sits centred beside it with even margins.
- Step 2: the detail pane starts on the line of the list's **Custom** heading and shows the **Starter** badge, **Default** while Auto is the default, then **Fallback**, the callout "Auto is the general fallback." with "It does not choose a template for you.", the callout "Starters are read-only.", the **Instructions** header with its caption over the text in the same box and type as the editor, and **Output layout** reading "None. Auto uses the layout written in its instructions."
- Step 3: the detail pane shows the icon button left of an empty name field, the status line **New template**, **Start from a starter** with a chevron that opens the app's own menu panel, the **Use for new meetings** card with "Save the template first.", then **Instructions**, **Output layout** marked **Optional** with the chips "Filled by the app" and "Written by the model", and **Preview**.
- Step 5: a callout reads "Your instructions contain 2 headings." and names that 2 sections would keep the text written under them, with **Create layout from headings** and **Keep instructions only**. The **Preview** lists `Lantern Budget` and `Path Decision` as the sections the model is asked for.
- Step 6: the layout holds `# {{title}}`, the date and attendees lines, `## Lantern Budget` and `### Path Decision`, each heading at its own level, and the callout is gone.
- Step 7: `{{summary}}` lands on the new line under `## Lantern Budget`, at the cursor, not at the end of the layout. Command-Z removes it.
- Step 8: the preview shows **Fixture Customer Call**, `Date not recorded` and sample content from the invented fixture, with the notice that model placeholders show sample content from an invented fixture.
- Step 9: the row `Orchard recap` appears at the top of **Custom** with a **Layout** badge, and the status line reads "Custom template · Not the default".
- Step 10: the second template is named `Orchard recap Copy duplicate`, carries the same **Layout** badge and shows the same layout and instructions.
- Step 11: `Orchard recap` sits below `Orchard recap Copy duplicate` in the **Custom** list.
- Step 12: the switch is on, the line under it says new meetings are summarised with this template, the status line reads "Default for new meetings", `Orchard recap` shows the **Default** badge and **Settings** under **Meetings** shows the same **Default template**.
- Step 13: the **Templates** page opens again with the same list.
- Step 15: both custom rows are gone and **Custom** shows **No custom templates yet** again.
- An unknown placeholder such as `{{owner}}` in the layout marks the error line, blocks **Save** and names the nearest allowed placeholder.
- Library page review: list metadata sits below the name, an unknown placeholder shows its notice with Remove line and a marked line, Save is disabled and Go to error jumps to the line, Preview opens from the header switch with the reading-type sample notes card and the model input behind What is sent to the model, and the narrow header keeps Back and the switch on one row.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the Templates page shows Custom above Starters with the Auto and starter notes, the heading helper reads both heading levels, a chip inserts at the cursor, the template saves and previews with invented fixtures, duplicate names are unique, move down changes the custom order, the default switch follows Settings and deletes remove the rows
- FAIL when Starters sit above Custom, the Auto or starter note is missing, the helper drops a `###` heading, a chip appends at the end while the cursor sits elsewhere in the layout, **Save** accepts an unknown placeholder, a duplicate row appears with the same name, or a deleted row survives

### Failure Triage

1. Click **Meetings** in the sidebar, press Command-K, choose **Meeting templates…** and check that it opens the **Templates** page in the sidebar.
2. Reopen **New template** and check the **Output layout** editor for a red error line before **Save**.
3. Try the delete once more and read the message in the page banner.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the Templates page does not open.
- Undo: click **Delete** on each `Orchard recap` row and confirm, then set the **Default template** row back to the name noted before step 12.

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
