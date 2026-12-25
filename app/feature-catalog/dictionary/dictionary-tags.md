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

A word can carry several tags. The "Tags" submenu (Command-T) offers the tag choices for one word, with "Add tag…" opening the tag picker, and the filter chip narrows the table to one tag. In this fork, the word list gains tag chips, a tag picker and a tag filter.

---

## 2. HOW IT WORKS

Each row's Tags cell shows its tags as chips when all of them fit the column whole. When they do not, it shows a count such as "2 tags", so no tag is cut. The count button and the plus at the end of the cell, shown while the row is hovered or selected, both open the "Tags for <word>" panel. That panel holds a checkable row per existing tag and an "Add tag…" row. In the action panel the "Tags" submenu (Command-T) holds a checkable row per tag, so Return on a row adds or removes that tag, and its "Add tag…" row opens the tag picker. Sorting by the Tags header orders the words by their first tag, with untagged words last.

"Add tag…" opens the tag picker. Its "Search or create a tag" field takes the keyboard when the picker opens. Rows under "On this word" carry the value "Remove" and remove a tag from the word. Rows under "Existing tags" reuse a tag that another word carries. The "Create tag “<name>”" row adds the typed name as a new tag. The insertion row's Tags field opens that picker directly.

The same work runs from the keyboard in Command-K. The "Tags" submenu (Command-T) lists every existing tag with a check mark on the ones the word carries, so Return on a row toggles that tag, and ends with "Add tag…", which opens the popover. With words marked, "Add tag to N words" (Command-T) opens a page of the existing tags plus "New tag…" and tags every marked word.

Adding trims whitespace and drops duplicates that differ only by case. `normalizedTags` performs that cleanup for every tag a word receives. When the tag already exists in a different case, `canonicalTag` reuses that spelling. The filter chip's "Tag" choices offer "All tags", "Untagged" and each tag with its count from `tagCounts`. Choosing a tag narrows the list to the words that carry it. A tag may carry any name. One called "all", "untagged" or "new" stays its own choice in the panel's Tag page and Tags submenu, apart from the fixed rows "All tags", "Untagged" and "Add tag…".

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/dictionary-view.swift` | Handler | line 1829: DictionaryTagsCell shows the tags or their count and the plus that opens the Tags panel |
| `native/sources/native-app/dictionary-browser-views.swift` | Handler | line 193: DictionaryTagPickerPanel shows the tag picker panel that adds, removes and creates tags on one word |
| `native/sources/native-app/dictionary-browser-views.swift` | Handler | line 36: addTag writes a tag to the selected words through the controller |
| `native/sources/transcriber-core/dictionary-browser.swift` | Shared | line 251: tagCounts spells each tag once and counts its words |
| `native/sources/transcriber-core/dictionary-browser.swift` | Shared | line 273: canonicalTag reuses an existing tag spelling |
| `native/sources/transcriber-core/custom-word-metadata.swift` | Shared | line 8: normalizedTags cleans and deduplicates tags |
| `native/sources/native-app/dictionary-view.swift` | Handler | line 1508: DictionaryTableRow opens the “Tags for <word>” panel from its Tags cell |
| `native/sources/native-app/dictionary-list-layout.swift` | Shared | line 821: DictionaryActionIDs keeps the ids of the panel's tag pages apart from any tag name |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/dictionary-browser-tests.swift` | Automated test | Checks tag counts, case-insensitive matching and spelling reuse in tag edits |
| `native/tests/transcriber-tests/dictionary-list-layout-tests.swift` | Automated test | Checks that tags named all, untagged or new leave every id of the tag pages unique |

---

## 4. SOURCE METADATA

- Group: Dictionary
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictionary/dictionary-tags.md`
- Origin: fork-added (dictionary-sort-filter-tags)

Related references:
- [dictionary-search-sort.md](dictionary-search-sort.md) - Dictionary search, sort and filters
- [dictionary-bulk-actions.md](dictionary-bulk-actions.md) - Dictionary bulk actions
