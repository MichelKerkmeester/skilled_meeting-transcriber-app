---
title: "Dictionary tags"
description: "Tags group dictionary words, appear in each word's Tags cell and filter the word table."
trigger_phrases:
  - "dictionary tags"
  - "add a tag to a word"
  - "filter words by tag"
  - "edit tags"
version: 1.0.0.0
---

# Dictionary tags

## 1. OVERVIEW

Tags group dictionary words, appear in each word's Tags cell and filter the word table.

A word can carry several tags. "Edit tags…" opens an editor for one word and the filter chip narrows the table to one tag. In this fork, the word list gains tag chips, a tag editor and a tag filter.

---

## 2. HOW IT WORKS

Each row's Tags cell shows up to three tags as chips and a "+N" marker when more tags exist, with the rest in its help text. The plus at the end of the cell, shown while the row is hovered or selected, "Edit tags…" in the action panel or Command-T opens a popover for the selected word. Sorting by the Tags header orders the words by their first tag, with untagged words last.

The editor lists the tags on the word and gives each one a remove button whose help text is "Remove tag" followed by the tag. The "New tag" field takes the keyboard when the popover opens and adds a tag on submit. "Existing tags" lists tags used on other words so a tag can be reused.

The same work runs from the keyboard in Command-K. "Add tag" opens a page of the existing tags the word does not carry, plus "New tag…", which opens the popover. "Remove tag" opens a page of the word's own tags. With words marked, "Add tag" (Command-T) opens the same page and tags every marked word.

Adding trims whitespace and drops duplicates that differ only by case. `normalizedTags` performs that cleanup for every tag a word receives. When the tag already exists in a different case, `canonicalTag` reuses that spelling. The filter chip's "Tag" choices offer "All tags", "Untagged" and each tag with its count from `tagCounts`. Choosing a tag narrows the list to the words that carry it. A tag may carry any name. One called "all", "untagged" or "new" stays its own choice in the panel's Tag, Add tag and Remove tag pages, apart from "All tags", "Untagged" and "New tag…".

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/dictionary-view.swift` | Handler | line 1523: DictionaryTagsCell shows up to three tags, the overflow count and the plus that opens the editor |
| `muesli-native/sources/muesli-native-app/dictionary-browser-views.swift` | Handler | line 103: DictionaryTagEditor adds and removes tags on one word |
| `muesli-native/sources/muesli-native-app/dictionary-browser-views.swift` | Handler | line 36: addTag writes a tag to the selected words through the controller |
| `muesli-native/sources/muesli-core/dictionary-browser.swift` | Shared | line 251: tagCounts spells each tag once and counts its words |
| `muesli-native/sources/muesli-core/dictionary-browser.swift` | Shared | line 273: canonicalTag reuses an existing tag spelling |
| `muesli-native/sources/muesli-core/custom-word-metadata.swift` | Shared | line 8: normalizedTags cleans and deduplicates tags |
| `muesli-native/sources/muesli-native-app/dictionary-view.swift` | Handler | line 1299: DictionaryTableRow opens the tag editor from its Tags cell |
| `muesli-native/sources/muesli-native-app/dictionary-list-layout.swift` | Shared | line 518: DictionaryActionIDs keeps the ids of the panel's tag pages apart from any tag name |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/dictionary-browser-tests.swift` | Automated test | Checks tag counts, case-insensitive matching and spelling reuse in tag edits |
| `muesli-native/tests/muesli-tests/dictionary-list-layout-tests.swift` | Automated test | Checks that tags named all, untagged or new leave every id of the tag pages unique |

---

## 4. SOURCE METADATA

- Group: Dictionary
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictionary/dictionary-tags.md`
- Origin: fork-added (dictionary-sort-filter-tags)

Related references:
- [dictionary-search-sort.md](dictionary-search-sort.md) - Dictionary search, sort and filters
- [dictionary-bulk-actions.md](dictionary-bulk-actions.md) - Dictionary bulk actions
