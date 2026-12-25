---
title: "MUE-104 -- Export and import templates"
description: "This scenario checks Export and import templates for MUE-104: a custom structured template survives an export and a delete when it is imported back from the versioned v2 file."
version: 1.0.0.0
---

# MUE-104 -- Export and import templates

---

## 1. OVERVIEW

The Templates page exports custom meeting templates to a versioned JSON file and imports them back. This scenario exports a custom template with a skeleton, deletes it, imports the file back, edits its skeleton, imports the same file again to check that the stored skeleton is restored, and checks that a newer-version file is refused. Only invented template names are used.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.
- **Custom** contains no pre-existing templates before step 1. Record `SKIP` otherwise, so the export contains only the invented `Lantern Recap` and reports `Exported 1 templates.`
- No file named `transcriber-templates.json` exists on the Desktop.
- The Desktop is available for the exported file.

- Feature ID: MUE-104
- Feature Name: Export and import templates
- Scenario Objective: A custom structured template exported to a v2 file comes back when imported, a second import restores an edited skeleton and a version 3 file is refused without changing the list.
- Exact Prompt: `I want to export my meeting templates to a file, delete one and then import the file back.`

### Exact Command Sequence

1. Click **Templates** in the sidebar and click **New template**.
2. Type `Lantern Recap` in the name field, type `List the decisions and the owner of each action.` in the **Instructions** box and type `## Decisions` then a new line and `{{decisions}}` in the **Output layout** box, then click **Save**.
3. Press Command-K and choose **Export templates…** in the **Templates** section.
4. In the panel titled **Export Skilled Transcriber Templates**, keep the name `transcriber-templates.json` and save it to the Desktop.
5. Open the `Lantern Recap` row, press Command-K, choose the row's **Delete…** action and confirm **Delete**.
6. Press Command-K and choose **Import templates…** in the **Templates** section, then choose `transcriber-templates.json` from the Desktop in the panel titled **Import Skilled Transcriber Templates**.
7. Open the imported `Lantern Recap` row, change the **Output layout** to `## Summary` then a new line and `{{summary}}` and click **Save**.
8. Press Command-K, choose **Import templates…** in the **Templates** section and choose `transcriber-templates.json` from the Desktop again.
9. Open any text editor and change `"version": 2` in a copy of the file to `"version": 3`. Import that copy from the Templates page.

### Expected Signals

- Step 2: a `Lantern Recap` row appears under **Custom** with the subtitle line **Custom layout** under its name.
- Step 3: the **Templates** section lists **Import templates…** and **Export templates…**.
- Step 4: `transcriber-templates.json` appears on the Desktop and the page banner reports `Exported 1 templates.`.
- Step 5: the `Lantern Recap` row disappears from **Custom**. The list shows only the **Custom** header keeping **Import…** and **+ New** (the app has no empty-list message), and with no custom template left the detail pane shows the **Auto** starter.
- Step 6: the page banner reports `Imported 1 new, updated 0, skipped 0 templates.` and the row returns with the subtitle line **Custom layout** under its name.
- Step 7: the row shows the edited layout `## Summary` with `{{summary}}`.
- Step 8: the page banner reports `Imported 0 new, updated 1, skipped 0 templates. Replaced the prompt, skeleton, icon or description of: Lantern Recap.` and the row shows `## Decisions` with `{{decisions}}` again.
- Step 9: the page banner reports that the template file was made with a newer version of Skilled Transcriber and the `Lantern Recap` row stays unchanged.
- An exported file holds `"format": "transcriber-templates"` and `"version": 2` around a `templates` list.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the `Lantern Recap` row returns after the first import, the second import restores the exported skeleton and a version 3 file is refused without a change
- FAIL when the imported list lacks `Lantern Recap`, a duplicate row appears, the edited skeleton is still shown after the second import, or the version 3 file changes the list

### Failure Triage

1. Open the Desktop in Finder and check that `transcriber-templates.json` exists and that step 6 chose that file.
2. Quit and reopen Skilled Transcriber, open the **Templates** page and check whether the `Lantern Recap` row is still there.
3. Export again and compare the count in the page banner with the rows in the list.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the Desktop is not available for the export file or **Custom** already contains a template.
- Undo: choose **Delete…** on each `Lantern Recap` row and confirm **Delete**. Remove `transcriber-templates.json` and its copy from the Desktop in Finder.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`summaries-and-templates/template-export-import.md`](../../feature-catalog/summaries-and-templates/template-export-import.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Summaries and templates
- Playbook ID: MUE-104
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `summaries-and-templates/template-export-import.md`
