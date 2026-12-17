---
title: "Dictionary screen"
description: "The Dictionary destination lists saved words and lets a person add, edit, tag, filter and delete them."
trigger_phrases:
  - "dictionary screen"
  - "dictionary destination"
  - "custom words list"
  - "edit dictionary words"
version: 1.0.0.0
---

# Dictionary screen

## 1. OVERVIEW

The Dictionary destination lists saved words and lets a person add, edit, tag, filter and delete them.

A person opens it from the "Dictionary" item in the sidebar. Every edit goes through the controller, which writes the word list into the app config.

---

## 2. HOW IT WORKS

The page is a Raycast list. The shared search bar of every list sits on top, with a placeholder that counts the words, such as "Search 6 words…", a clear button while it holds text, no focus ring and a scope chip on its right. The chip opens one menu with the "Show", "Threshold", "Tag" and "Sort" choices and names the filter that is on, "All words" when none is, followed by a sort other than "Recently added", such as "Clients · A to Z". While a filter is on, a small clear button beside the chip brings every word back in one click. Above the words, the switch "Dictionary suggestions" sits on one quiet gray line, with its explanation in the help text. The "Words" section lists every word as one 36 point line: a W tile, the word, an arrow and the replacement in gray, or a faint dash when it has none, then the threshold band ("Strict", "Default" or "Loose") and up to two tags as small chips with "+N" for the rest. Hovering a line swaps the chips for edit, tags and more buttons.

The action bar at the bottom shows the word count, "Add word" with Command-N, "Edit word" with Return and "Actions" with Command-K. Return opens the selected word in place as two fields, "Word" and "Replace with", with the threshold control beside them. Tab moves to the second field, Return saves through `updateCustomWord` and Escape cancels. Command-N opens the same editor for a new word at the top of the list and Return saves it through `addCustomWord`. A word left empty is not saved and the bar says "Type a word first". Command-K or "Actions" while editing saves the word and opens its panel. The fields show only the caret when focused, with no ring.

Command-K opens the action panel for the selected word: "Edit word", "Set threshold…" (Shift-Command-M), "Edit tags…" (Command-T), "Add tag" and "Remove tag" pages, "Duplicate" (Command-D, and Escape on the copy's editor, or saving or leaving it unchanged, removes the copy, so no exact twin stays), "Select" (Shift-Command-Return) and "Delete word…" (Control-X) in coral. A delete always asks in a confirmation dialog before `removeCustomWords` runs. The panel's Dictionary section holds "Add word", "Import dictionary…" (Shift-Command-I), "Select all shown words" (Command-A in the empty search field), "Export dictionary…" (Command-E), the suggestions switch, "Show", "Threshold", "Tag" and "Sort" pages that repeat the scope chip's choices with a check on the one in use, and, while a filter is on, "Clear filters". A right click offers the word's actions as a menu. Turning "Dictionary suggestions" on without Accessibility permission shows the alert "Enable Accessibility?" instead of a saved setting. An empty list shows "No custom words yet" with an "Add word" button and a quieter "Import dictionary…" button.

`DictionaryBrowser.visible` returns the matching rows in the chosen order, and the "Words" header reports how many are shown against the total.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/dictionary-view.swift` | Handler | line 29: DictionaryView renders the search bar, the word lines, the inline editor, the action panel and the action bar |
| `muesli-native/sources/muesli-native-app/dictionary-view.swift` | Handler | line 1023: DictionaryWordRow draws one word as a 36 point line with its chips and hover buttons |
| `muesli-native/sources/muesli-native-app/dictionary-list-layout.swift` | Handler | line 12: DictionaryShortcuts names every key the list answers |
| `muesli-native/sources/muesli-native-app/dictionary-browser-views.swift` | Handler | The bulk edit calls on the controller live here |
| `muesli-native/sources/muesli-core/dictionary-browser.swift` | Shared | `DictionaryBrowser.visible` filters and sorts the rows |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | `addCustomWord`, `updateCustomWord` and `removeCustomWord` write the config |
| `muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | Handler | Routes the `dictionary` destination to `DictionaryView` |
| `muesli-native/sources/muesli-native-app/sidebar-order.swift` | Shared | Names the destination "Dictionary" and gives it a sidebar icon |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/dictionary-browser-tests.swift` | Automated test | Checks search, filters, sort order and the count labels the list shows |
| `muesli-native/tests/muesli-tests/dictionary-list-layout-tests.swift` | Automated test | Checks the keys, the threshold bands, the scope chip, click selection, the key outcomes and the edit draft |

---

## 4. SOURCE METADATA

- Group: Dictionary
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictionary/dictionary-screen.md`
- Origin: fork-changed (dictionary-sort-filter-tags)

Related references:
- [dictionary-import-export.md](dictionary-import-export.md) - Import and export the dictionary
- [dictionary-search-sort.md](dictionary-search-sort.md) - Dictionary search, sort and filters
