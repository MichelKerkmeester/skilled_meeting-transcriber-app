---
title: "Dictionary search, sort and filters"
description: "The Dictionary screen narrows the word table with search text, replacement, threshold and tag, then sorts it by any column."
trigger_phrases:
  - "dictionary search, sort and filters"
  - "search dictionary"
  - "sort dictionary"
  - "filter words by tag"
version: 1.0.0.0
---

# Dictionary search, sort and filters

## 1. OVERVIEW

The Dictionary screen narrows the word table with search text, replacement, threshold and tag, then sorts it by any column.

The search field, a filter chip and a sort chip sit in the search bar above the table, and the column headers sort it too. None of them change the stored words. In this fork, the screen adds search, header and chip sorting on every column, replacement and threshold filters, tag filters and a live word count.

---

## 2. HOW IT WORKS

The search bar is the shared `MuesliSearchBar` of every list: a bare `MuesliSearchField` whose placeholder counts the stored words, such as "Search 6 words…", and the filter and sort chips on its right. Focus shows only the caret, with no focus ring. While the field holds text a clear button sits at its right end; it empties the field and keeps the caret there. Search folds case and diacritics and matches the word or the replacement text. Each row tints the searched text in its Heard as and Write as cells with the `searchMatch` fill, from `highlightTerms`, which hands the row the same trimmed text the filter looked for. A blank search matches every word. Escape clears the search.

The filter chip opens the anchored action panel. On narrow pages it shows a filter symbol and keeps the full accessible label. "Show" offers "All words", "With replacement" and "Plain words". "Threshold" offers "Any threshold", "Strict, above 85%", "Default, 85%" and "Loose, below 85%" and compares each entry with `defaultThresholdPercent`. "Tag" offers "All tags", "Untagged" and each tag with its count. The chip reads "All words" while no filter is on, the filter's own name while one is, and the number of filters while more are. While any filter is on, the menu and the action panel offer "Clear filters". The action bar shows a word count from `countLabel`.

The table sorts by any of its five columns: "Heard as", "Write as", "Match", "Tags" by the first tag, and "Added". A click on a column header sorts by it and a second click reverses it, as Finder's list view does, and the sorted header shows a small up or down arrow. Text columns start A to Z, Match starts from the strictest and Added from the newest, the default sort. A word without the value, such as one with no replacement or no tags, goes last in either direction. Date sorts treat an entry without an added date as the oldest, the oldest-first sort keeps the stored order for equal dates and the newest-first sort is its exact reverse. Letter sorts ignore case and diacritics. The sort chip names the sort in words, such as "Sort: Heard as, A to Z", and opens a menu of the columns under "Sort by" and the two directions under "Order", so the keyboard and VoiceOver reach it without the header. On a narrow page the chip shows only the column and an arrow, such as "Heard as ↑". While a filter is on, a clear button beside the filter chip removes every filter in one click. The same choices sit in Command-K as the "Show", "Threshold", "Tag" and "Sort" pages, each with a check on the one in use, so a keyboard user filters and sorts without the chips. Clearing the filters keeps the sort. A tag that no longer exists falls back to all tags, and an empty result shows "No words match" with a "Clear filters" button. The query lives in `DictionaryBrowserState`, so it survives leaving the screen. The command line keeps its four sort names, which map onto the same sort.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-core/dictionary-browser.swift` | Shared | line 125: DictionaryQuery holds the search text, sort and filters |
| `muesli-native/sources/muesli-core/dictionary-browser.swift` | Shared | line 47: DictionarySort holds the sorted column and its direction and reverses on a second header click |
| `muesli-native/sources/muesli-core/dictionary-browser.swift` | Shared | line 157: DictionaryBrowser applies matching and sorting to the words |
| `muesli-native/sources/muesli-native-app/dictionary-view.swift` | Handler | line 272: scopedSections builds the filter chip Show, Tag, Threshold and Clear filters sections |
| `muesli-native/sources/muesli-native-app/dictionary-view.swift` | Handler | line 297: sortChip draws the sort chip, compact on a narrow page |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-editable-table.swift` | Shared | line 202: MuesliTableSortChip names the sort and offers every column and direction |
| `muesli-native/sources/muesli-native-app/dictionary-list-layout.swift` | Handler | line 189: scopeLabel names the active filters on the chip |
| `muesli-native/sources/muesli-native-app/dictionary-browser-views.swift` | Handler | line 21: DictionaryBrowserState keeps the query in shared state |
| `muesli-native/sources/muesli-native-app/dictionary-browser-views.swift` | Handler | line 191: DictionaryFilterEmptyState shows "No words match" |
| `muesli-native/sources/muesli-native-app/dictionary-view.swift` | Handler | line 110: listState applies the query to the word list |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/dictionary-browser-tests.swift` | Automated test | Checks search, sort order, each filter, combined filters and clearing |
| `muesli-native/tests/muesli-tests/dictionary-list-layout-tests.swift` | Automated test | Checks that the search tint covers the same text in a word and its replacement that the filter matched |
| `muesli-native/tests/muesli-tests/dictionary-table-tests.swift` | Automated test | Checks sorting by every column with missing values last and the header click direction |

---

## 4. SOURCE METADATA

- Group: Dictionary
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictionary/dictionary-search-sort.md`
- Origin: fork-added (dictionary-sort-filter-tags)

Related references:
- [dictionary-tags.md](dictionary-tags.md) - Dictionary tags
- [dictionary-screen.md](dictionary-screen.md) - The Dictionary screen
