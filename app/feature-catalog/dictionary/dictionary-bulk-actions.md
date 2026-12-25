---
title: "Dictionary bulk actions"
description: "The Dictionary screen selects many words, adds a tag to them or deletes them in one step."
trigger_phrases:
  - "dictionary bulk actions"
  - "select all words"
  - "delete selected words"
  - "add tag to selection"
version: 1.0.0.0
---

# Dictionary bulk actions

## 1. OVERVIEW

The Dictionary screen selects many words, adds a tag to them or deletes them in one step.

Command-click or Shift-click marks words, and the action bar turns into a bulk bar for them. In this fork, the word list gains marking, a bulk bar, bulk threshold and tag edits and a delete confirmation.

---

## 2. HOW IT WORKS

A plain click selects one word. Command-click marks or unmarks a word, and the first Command-click also marks the word that was selected. Shift-click marks the run from the last clicked word. "Select" in the action panel, or Shift-Command-Return, marks or unmarks the word under the cursor, so arrows and that key build a selection word by word. "Select all shown words" in the panel, or Command-A while the search field or the panel query is empty, marks every word the search and filters show. Every line shows a check box at rest that marks or unmarks it, and a click in the box marks that word alone even when nothing was marked. A marked word carries a lighter plate than the word under the cursor, so the two read apart. Bulk actions apply only to words the current filters show, so a word hidden by a filter leaves the selection that the actions use.

While words are marked, the action bar reads "3 selected" with "Clear" (Escape), "Delete…" in coral, "Add tag", "Set match" (Return key cap), then "Ask" (Command-J) and "Actions" (Command-K). The drawn words leave the count to the bar context, "3 selected", and VoiceOver reads the delete item as "Delete 3 words". "Set match" offers the presets "Strict, 95%", "Default, 85%" and "Loose, 75%" and gives all marked words that value. "Add tag" opens the tag editor and applies the entered tag to all of them. Return opens the "Set match" choices instead of editing one word, so the marks stay. The action panel offers "Select" or "Deselect" for the word under the cursor, "Select all shown words" while some are unmarked, the same actions for the marked words, and "Clear selection".

"Delete…" opens a confirmation dialog. `deleteTitle` gives the dialog a title that matches the number of selected words. The message says the words leave the dictionary and suggests exporting first. Confirming removes the selected words from `customWords` and clears the selection. `DictionaryEdits` holds the tag, tag removal and delete edits that the controller applies.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/transcriber-core/dictionary-browser.swift` | Shared | line 294: DictionaryEdits applies tag additions, tag removals and deletions to a set of words |
| `native/sources/transcriber-core/dictionary-browser.swift` | Shared | line 284: effectiveSelection limits the selection to the visible words |
| `native/sources/transcriber-core/dictionary-browser.swift` | Shared | line 288: deleteTitle builds the confirmation title from the selected count |
| `native/sources/native-app/dictionary-browser-views.swift` | Handler | line 31: removeCustomWords writes the removal through the controller |
| `native/sources/native-app/dictionary-view.swift` | Handler | line 1372: bulkBar shows the marked count with Clear, Delete, Add tag and Set match |
| `native/sources/native-app/dictionary-list-layout.swift` | Handler | line 273: clicked turns a click with Command or Shift into the marked set |
| `native/sources/native-app/dictionary-view.swift` | Handler | line 62: DictionaryView holds the marked words and the delete confirmation |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/dictionary-browser-tests.swift` | Automated test | Checks selection limits, tag edits, deletions and the count labels |
| `native/tests/transcriber-tests/dictionary-list-layout-tests.swift` | Automated test | Checks click marking, the bulk threshold and the Escape order |

---

## 4. SOURCE METADATA

- Group: Dictionary
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictionary/dictionary-bulk-actions.md`
- Origin: fork-added (dictionary-sort-filter-tags)

Related references:
- [dictionary-tags.md](dictionary-tags.md) - Dictionary tags
- [dictionary-search-sort.md](dictionary-search-sort.md) - Dictionary search, sort and filters
