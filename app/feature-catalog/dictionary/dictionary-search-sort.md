---
title: "Dictionary search, sort and filters"
description: "The Dictionary screen narrows the word list with search text, replacement, threshold and tag, then sorts it by date or letters."
trigger_phrases:
  - "dictionary search, sort and filters"
  - "search dictionary"
  - "sort dictionary"
  - "filter words by tag"
version: 1.0.0.0
---

# Dictionary search, sort and filters

## 1. OVERVIEW

The Dictionary screen narrows the word list with search text, replacement, threshold and tag, then sorts it by date or letters.

The search field and one scope chip sit in the search bar above the list and leave the stored words unchanged. In this fork, the screen adds search, sort, replacement and threshold filters, tag filters and a live word count.

---

## 2. HOW IT WORKS

The search bar is the shared `MuesliSearchBar` of every list: a bare `MuesliSearchField` whose placeholder counts the stored words, such as "Search 6 words…", and a scope chip on its right. Focus shows only the caret, with no focus ring. While the field holds text a clear button sits at its right end; it empties the field and keeps the caret there. Search folds case and diacritics and matches the word or the replacement text. Each listed word tints the searched text in its word and its replacement with the `searchMatch` fill, from `highlightTerms`, which hands the row the same trimmed text the filter looked for. A blank search matches every word. Escape clears the search.

The chip opens one menu. "Show" offers "All words", "With replacement" and "Plain words". "Threshold" offers "Any threshold", "Strict, above 85%", "Default, 85%" and "Loose, below 85%" and compares each entry with `defaultThresholdPercent`. "Tag" offers "All tags", "Untagged" and each tag with its count. The chip reads "All words" while no filter is on, the filter's own name while one is, and the number of filters while more are. While any filter is on, the menu and the action panel offer "Clear filters". The "Words" header shows a word count from `countLabel`.

"Sort" in the same menu offers "Recently added", "Oldest first", "A to Z" and "Z to A". Date sorts treat an entry without an added date as the oldest. The oldest-first sort keeps the stored order for equal dates, and the newest-first sort is its exact reverse. Letter sorts ignore case and diacritics. A sort other than "Recently added" joins the chip label after a dot, such as "All words · A to Z", so the order is visible without opening the menu. While a filter is on, a clear button beside the chip removes every filter in one click. The same choices sit in Command-K as the "Show", "Threshold", "Tag" and "Sort" pages, each with a check on the one in use, so a keyboard user filters and sorts without the chip. Clearing the filters keeps the sort. A tag that no longer exists falls back to all tags, and an empty result shows "No words match" with a "Clear filters" button. The query lives in `DictionaryBrowserState`, so it survives leaving the screen.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-core/dictionary-browser.swift` | Shared | line 74: DictionaryQuery holds the search text, sort and filters |
| `muesli-native/sources/muesli-core/dictionary-browser.swift` | Shared | line 106: DictionaryBrowser applies matching and sorting to the words |
| `muesli-native/sources/muesli-native-app/dictionary-view.swift` | Handler | line 198: scopeMenu draws the filter and sort choices of the scope chip |
| `muesli-native/sources/muesli-native-app/dictionary-list-layout.swift` | Handler | line 115: scopeLabel names the active filters on the chip |
| `muesli-native/sources/muesli-native-app/dictionary-browser-views.swift` | Handler | line 16: DictionaryBrowserState keeps the query in shared state |
| `muesli-native/sources/muesli-native-app/dictionary-browser-views.swift` | Handler | line 165: DictionaryFilterEmptyState shows "No words match" |
| `muesli-native/sources/muesli-native-app/dictionary-view.swift` | Handler | line 70: listState applies the query to the word list |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/dictionary-browser-tests.swift` | Automated test | Checks search, sort order, each filter, combined filters and clearing |
| `muesli-native/tests/muesli-tests/dictionary-list-layout-tests.swift` | Automated test | Checks that the search tint covers the same text in a word and its replacement that the filter matched |

---

## 4. SOURCE METADATA

- Group: Dictionary
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictionary/dictionary-search-sort.md`
- Origin: fork-added (dictionary-sort-filter-tags)

Related references:
- [dictionary-tags.md](dictionary-tags.md) - Dictionary tags
- [dictionary-screen.md](dictionary-screen.md) - The Dictionary screen
