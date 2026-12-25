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

The page is an editable table, Finder's list view for words, so every field of a word shows and changes where it sits. The shared search bar of every list sits on top, with the fixed placeholder "Search words…", shortened to one word, "Search", when a narrow row leaves room for no more, a clear button while it holds text and no focus ring. On its right a filter chip opens the "Show", "Tag" and "Threshold" choices and names the filter that is on, "All words" when none is, and while a filter is on a small clear button beside it brings every word back in one click. A sort chip beside it draws the column title and the direction arrow at regular width, such as "Added ↓". On a narrow row the sort control is a direction-arrow icon alone with the label "Sort words" and the tooltip "Sort the table". The full sentence, such as "Sort: Added, Newest first", is its regular-width VoiceOver label and tooltip ("Sort the table. Sort: Added, Newest first"). Above the table, the switch "Dictionary suggestions" has its own row, with a short description under the label and a hairline below.

The table has five columns under a 28 point header: "Heard as", "Write as", "Match", "Tags" and "Added". A click on a header sorts by it and a second click reverses it, with a small arrow on the sorted column. Add word opens a "New word" insertion row above the first word, with a "New word" field, a "Write as" field and the default "85% Default". An idle list shows no empty input row. Each word is one 36 point row: the word, an arrow and the replacement in gray, or "Same as heard" when it has none, the Match cell with a meter, the exact percent and the band ("Strict", "Default" or "Loose"), up to three tags as chips with "+N" for the rest and a plus that opens the tag editor while the row is hovered or selected. Its Added date follows. Added always uses `dd.MM.yyyy`, such as `25.12.2026`, regardless of region. An entry without an added date leaves the cell blank. A narrow window drops the meter first, then the band word, then Added and Tags, so the three cells that edit always show and no band word is cut.

Every cell is plain text at rest. Hovering a row draws a Slate hairline round its editable cells, and the cell holding the caret draws the field well. A click or Tab puts the caret in a cell, Tab and Shift-Tab walk Heard as, Write as and Match and then the next row, and Return or leaving the cell saves it through `updateCustomWord` with the toast "Saved" and the word. Escape puts the stored text back and a second Escape leaves the cell. A word left empty is not saved and the toast says "A word can't be empty", while an emptied Write as cell saves the word with no replacement. On the Match cell the Left and Right arrows step the threshold by one point and a click or Return opens its slider. Shift-Command-N opens the insertion row with the caret in it, Return there adds the word through `addCustomWord` and keeps the row ready for the next one, a new row left empty says "Type a word first", and Escape on an empty row closes it. With no cell focused, the Up and Down arrows move the selected row and Return puts the caret in its Heard as cell. The action bar reads "Dictionary" with the word count beside it and shows "Add word" with Shift-Command-N, "Edit word" with Return, "Ask" with Command-J and "Actions" with Command-K. While a text cell or the insertion row holds the caret it carries the shared edit session: the word and the column, such as "brenix labs · Write as", or "New word", the amber "Unsaved" mark and its warning dot from the moment the cell or insertion row opens, with Save dim until the draft holds a changed, valid, non-duplicate word, one "Cancel" with Escape and one "Save" with Command-S. Return still saves the cell. Cancel puts the stored text back, or clears and closes the insertion row, in one step. Command-K or "Actions" saves a cell being edited first.

Where the page is too narrow for the columns, a row stacks Heard as over Write as and the Match percent, and the in-place insertion row sets Heard as over Write as, each under its own label, with the Match button and the tag field sharing the last line. A zoom or a change of window width that switches between the two forms moves the same fields, so the caret and the typed text stay and an open rename is not saved by the change.

Command-K opens the action panel for the selected word: "Edit word", a "Tags" submenu (Command-T) whose checkable rows toggle a tag on or off, with "Add tag…" opening the tag editor, then a "Match" submenu (Shift-Command-M) holding the presets "Strict, 95%", "Default, 85%" and "Loose, 75%" plus "Custom match…", which opens the Match panel, then "Duplicate" (Command-D, and leaving the copy unchanged removes it, so no exact twin stays), "Select" (Shift-Command-Return) and "Delete word…" (Control-X) in coral. A delete always asks in a confirmation dialog before `removeCustomWords` runs. The panel's Dictionary section then holds "Add word", "Ask about meetings" (Command-J), "Show", "Tag" and "Threshold" pages that repeat the filter chip's choices, then a "Sort" page with every column and both directions and a check on the ones in use. "Select all shown words" (Command-A in the empty search field) follows when no words are marked, with "Clear filters" after it when a filter is on. The following untitled file section holds "Import dictionary…" (Shift-Command-I), "Export dictionary…" (Command-E) and "Turn suggestions on" or "Turn suggestions off". A right click offers the word's actions as a menu. Turning "Dictionary suggestions" on without Accessibility permission shows the alert "Enable Accessibility?" instead of a saved setting. An empty list shows "No custom words yet" with an "Import dictionary…" button, and the action bar makes "Add word" its primary action.

`DictionaryBrowser.visible` returns the matching rows in the chosen order, and the action bar reports how many are shown against the total. The table's parts are the shared editable table of the design system, so later pages reuse its header, cells and keys.
### Library page review

The Tags board governs the page. The create row Match percentage aligns with the word rows, and Match is explained as the closeness needed before Write as replaces the heard word across the column, create row, help and Actions. The replacement cell reserves an arrow gutter that clears the focused outline, and the editing bar names the word and column with an Esc hint beside Save. One Tags submenu holds checkable existing tags plus Add tag…, and the marked-words page lists the full tag names plus New tag…. Bulk selection always reserves the check gutter so columns never shift, focused and checked rows read apart, and threshold and tag commands name the count such as "Set match for 3 words" and "Add tag to 3 words". At 200 percent zoom the sort chip shortens first and a word row's Tags cell draws up to three chips with "+N" for the rest when the group fits, or one "N tags" count button that opens the same full-name keyboard panel when the chips do not fit, also reachable from Actions. A saved word is revealed, or an active filter that hides it is explained with Clear filters. At the 520 point minimum width the bar gives up Edit word, the secondary action, first. Add word with Actions always stay. Word and replacement cells use the shared `TranscriberSearchHighlightLogic`. The compact rail centers the complete selected target and keeps Settings pinned at its foot.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/dictionary-view.swift` | Handler | line 62: DictionaryView renders the search bar, the table, the insertion row, the action panel and the action bar, and saves and reverts each cell |
| `native/sources/native-app/dictionary-view.swift` | Handler | line 1508: DictionaryTableRow draws one word as a 36 point row of cells |
| `native/sources/native-app/dictionary-view.swift` | Handler | line 1739: DictionaryMatchCell shows the meter, percent and band and steps the threshold with the arrow keys |
| `native/sources/native-app/dictionary-list-layout.swift` | Handler | line 13: DictionaryShortcuts names every key the table answers |
| `native/sources/native-app/dictionary-list-layout.swift` | Handler | line 396: DictionaryTable names the columns, the cells Tab walks and what saving a cell stores |
| `native/sources/native-app/dictionary-list-layout.swift` | Handler | line 723: DictionaryTableWidthMemory keeps the measured cells of the table between the steps of a window resize, keyed by the words, the zoom and the font, so a step that changes none of them only shares the new width out |
| `native/sources/native-app/inline-table-layout.swift` | Shared | line 127: TranscriberInlineTableLayout fits the columns to the width and sorts on a header click |
| `native/sources/native-app/design-system/organisms/editable-table.swift` | Shared | line 168: TranscriberTableHeader draws the sortable column header |
| `native/sources/native-app/dictionary-browser-views.swift` | Handler | The bulk edit calls on the controller live here |
| `native/sources/transcriber-core/dictionary-browser.swift` | Shared | `DictionaryBrowser.visible` filters and sorts the rows |
| `native/sources/native-app/controller.swift` | Handler | `addCustomWord`, `updateCustomWord` and `removeCustomWord` write the config |
| `native/sources/native-app/dashboard-root-view.swift` | Handler | Routes the `dictionary` destination to `DictionaryView` |
| `native/sources/native-app/sidebar-order.swift` | Shared | Names the destination "Dictionary" and gives it a sidebar icon |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/dictionary-browser-tests.swift` | Automated test | Checks search, filters, sort order and the count labels the list shows |
| `native/tests/transcriber-tests/dictionary-list-layout-tests.swift` | Automated test | Checks the keys, the threshold bands, the filter chip, click selection, the key outcomes and the edit draft |
| `native/tests/transcriber-tests/dictionary-table-tests.swift` | Automated test | Checks sorting by every column, saving and reverting a cell, the arrow-key threshold steps, the narrow-window columns and the Tab order, and that the width memory measures the cells once over 96 widths that change no word |
| `native/tests/transcriber-tests/inline-table-tests.swift` | Automated test | Checks the shared table's widths, header sort, cell edit, Escape and cell chrome |

---

## 4. SOURCE METADATA

- Group: Dictionary
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictionary/dictionary-screen.md`
- Origin: fork-changed (dictionary-sort-filter-tags)

Related references:
- [dictionary-import-export.md](dictionary-import-export.md) - Import and export the dictionary
- [dictionary-search-sort.md](dictionary-search-sort.md) - Dictionary search, sort and filters
