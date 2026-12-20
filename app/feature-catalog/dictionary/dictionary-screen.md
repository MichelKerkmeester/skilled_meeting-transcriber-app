---
title: "Dictionary screen"
description: "The Dictionary destination shows saved words as an editable table and lets a person add, edit in place, tag, sort, filter and delete them."
trigger_phrases:
  - "dictionary screen"
  - "dictionary destination"
  - "custom words list"
  - "edit dictionary words"
  - "dictionary table"
version: 1.0.0.0
---

# Dictionary screen

## 1. OVERVIEW

The Dictionary destination shows saved words as an editable table and lets a person add, edit in place, tag, sort, filter and delete them.

A person opens it from the "Dictionary" item in the sidebar. Every edit goes through the controller, which writes the word list into the app config.

---

## 2. HOW IT WORKS

The page is an editable table, Finder's list view for words, so every field of a word shows and changes where it sits. The shared search bar of every list sits on top, with a placeholder that counts the words, such as "Search 6 words…", a clear button while it holds text and no focus ring. On its right a filter chip opens the "Show", "Threshold" and "Tag" choices and names the filter that is on, "All words" when none is, and while a filter is on a small clear button beside it brings every word back in one click. A sort chip beside it names the sort, such as "Sort: Added, Newest first", and on a narrow page shows only the column and an arrow, such as "Added ↓". Above the table, the switch "Dictionary suggestions" sits on one quiet gray line, with its explanation in the help text.

The table has five columns under a 28 point header: "Heard as", "Write as", "Match", "Tags" and "Added". A click on a header sorts by it and a second click reverses it, with a small arrow on the sorted column. A "New word" row is pinned above the first word, with a "New word" field, a "Write as" field, the default "85% Default" and the Command-N key cap. Each word is one 36 point row: the word, an arrow and the replacement in gray, or "Same as heard" when it has none, the Match cell with a meter, the exact percent and the band ("Strict", "Default" or "Loose"), up to three tags as chips with "+N" for the rest and a plus that opens the tag editor while the row is hovered or selected, and the date the word was added. A narrow window drops Added first, then Tags, so the three cells that edit always show.

Every cell is plain text at rest. Hovering a row draws a Slate hairline round its editable cells, and the cell holding the caret draws the field well. A click or Tab puts the caret in a cell, Tab and Shift-Tab walk Heard as, Write as and Match and then the next row, and Return or leaving the cell saves it through `updateCustomWord` with the toast "Saved" and the word. Escape puts the stored text back and a second Escape leaves the cell. A word left empty is not saved and the toast says "A word can't be empty", while an emptied Write as cell saves the word with no replacement. On the Match cell the Left and Right arrows step the threshold by one point and a click or Return opens its slider. Command-N puts the caret in the new word row, Return there adds the word through `addCustomWord` and keeps the row ready for the next one, and a new row left empty says "Type a word first". With no cell focused, the Up and Down arrows move the selected row and Return puts the caret in its Heard as cell. The action bar shows the word count, "Add word" with Command-N, "Edit word" with Return and "Actions" with Command-K, and while a cell is edited it names the word and the column, such as "Editing brenix labs, Write as", with "Save" on Return. Command-K or "Actions" saves a cell being edited first.

Command-K opens the action panel for the selected word: "Edit word", "Set threshold…" (Shift-Command-M) with "Custom threshold…" opening the Match slider, "Edit tags…" (Command-T), "Add tag" and "Remove tag" pages, "Duplicate" (Command-D, and leaving the copy unchanged removes it, so no exact twin stays), "Select" (Shift-Command-Return) and "Delete word…" (Control-X) in coral. A delete always asks in a confirmation dialog before `removeCustomWords` runs. The panel's Dictionary section holds "Add word", "Import dictionary…" (Shift-Command-I), "Select all shown words" (Command-A in the empty search field), "Export dictionary…" (Command-E), the suggestions switch, "Show", "Threshold" and "Tag" pages that repeat the filter chip's choices, a "Sort" page with every column and both directions, with a check on the ones in use, and, while a filter is on, "Clear filters". A right click offers the word's actions as a menu. Turning "Dictionary suggestions" on without Accessibility permission shows the alert "Enable Accessibility?" instead of a saved setting. An empty list shows "No custom words yet" with an "Add word" button and a quieter "Import dictionary…" button.

`DictionaryBrowser.visible` returns the matching rows in the chosen order, and the action bar reports how many are shown against the total. The table's parts are the shared editable table of the design system, so later pages reuse its header, cells and keys.
### Library page review

The Tags board governs the page. The create row Match percentage aligns with the word rows, and Match is explained as the closeness needed before Write as replaces the heard word across the column, create row, help and Actions. The replacement cell reserves an arrow gutter that clears the focused outline, and the editing bar names the word and column with an Esc hint beside Save. One Tags submenu holds checkable existing tags and New tag, and the keyboard panel lists full tag names with Add tag. Bulk selection always reserves the check gutter so columns never shift, focused and checked rows read apart, and threshold and tag commands name the count such as "Set match for 3 words" and "Add tag to 3 words". At 200 percent zoom the sort chip shortens first and three or more tags collapse to a count button such as "3 tags" that opens the same full-name keyboard panel, also reachable from Actions. A saved word is revealed, or an active filter that hides it is explained with Clear filters. At the 520 point minimum width Add word gives way first. Word and replacement cells use the shared `MuesliSearchHighlightLogic`. The compact rail centers the complete selected target and keeps Settings pinned at its foot.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/dictionary-view.swift` | Handler | line 28: DictionaryView renders the search bar, the table, the new word row, the action panel and the action bar, and saves and reverts each cell |
| `muesli-native/sources/muesli-native-app/dictionary-view.swift` | Handler | line 1299: DictionaryTableRow draws one word as a 36 point row of cells |
| `muesli-native/sources/muesli-native-app/dictionary-view.swift` | Handler | line 1455: DictionaryMatchCell shows the meter, percent and band and steps the threshold with the arrow keys |
| `muesli-native/sources/muesli-native-app/dictionary-list-layout.swift` | Handler | line 13: DictionaryShortcuts names every key the table answers |
| `muesli-native/sources/muesli-native-app/dictionary-list-layout.swift` | Handler | line 320: DictionaryTable names the columns, the cells Tab walks and what saving a cell stores |
| `muesli-native/sources/muesli-native-app/muesli-inline-table-layout.swift` | Shared | line 116: MuesliInlineTableLayout fits the columns to the width and sorts on a header click |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-editable-table.swift` | Shared | line 123: MuesliTableHeader draws the sortable column header |
| `muesli-native/sources/muesli-native-app/dictionary-browser-views.swift` | Handler | The bulk edit calls on the controller live here |
| `muesli-native/sources/muesli-core/dictionary-browser.swift` | Shared | `DictionaryBrowser.visible` filters and sorts the rows |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | `addCustomWord`, `updateCustomWord` and `removeCustomWord` write the config |
| `muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | Handler | Routes the `dictionary` destination to `DictionaryView` |
| `muesli-native/sources/muesli-native-app/sidebar-order.swift` | Shared | Names the destination "Dictionary" and gives it a sidebar icon |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/dictionary-browser-tests.swift` | Automated test | Checks search, filters, sort order and the count labels the list shows |
| `muesli-native/tests/muesli-tests/dictionary-list-layout-tests.swift` | Automated test | Checks the keys, the threshold bands, the filter chip, click selection, the key outcomes and the edit draft |
| `muesli-native/tests/muesli-tests/dictionary-table-tests.swift` | Automated test | Checks sorting by every column, saving and reverting a cell, the arrow-key threshold steps, the narrow-window columns and the Tab order |
| `muesli-native/tests/muesli-tests/muesli-inline-table-tests.swift` | Automated test | Checks the shared table's widths, header sort, cell edit, Escape and cell chrome |

---

## 4. SOURCE METADATA

- Group: Dictionary
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictionary/dictionary-screen.md`
- Origin: fork-changed (dictionary-sort-filter-tags)

Related references:
- [dictionary-import-export.md](dictionary-import-export.md) - Import and export the dictionary
- [dictionary-search-sort.md](dictionary-search-sort.md) - Dictionary search, sort and filters
