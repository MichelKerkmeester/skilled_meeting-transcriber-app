---
title: "Word replacements"
description: "A dictionary entry holds the word to match and the text that should replace it."
trigger_phrases:
  - "word replacements"
  - "dictionary replacement"
  - "write as cell"
  - "custom word target"
version: 1.0.0.0
---

# Word replacements

## 1. OVERVIEW

A dictionary entry holds the word to match and the text that should replace it.

A person fills the "Write as" cell when the saved spelling differs from what transcription writes. An entry without a replacement still forces the saved spelling.

---

## 2. HOW IT WORKS

`CustomWord` stores `word`, an optional `replacement` and `matchingThreshold`, beside fields that other features use. `targetWord` returns the replacement when one exists and the word otherwise. `CustomWordMatcher` writes `targetWord` over the matched words.

Every row shows its "Heard as" and "Write as" cells as fields at rest, with "Same as heard" in an empty Write as cell. A click or Tab puts the caret in a cell, and Return or leaving the cell calls `updateCustomWord`. Emptying the Write as cell saves no replacement, so the saved word becomes the text that is written, while an emptied Heard as cell is refused. The new word row above the table takes a word and its replacement the same way.

`CustomWordDictionaryCodec` merges an imported entry by its normalized word. In this fork an import without a replacement keeps the existing one. An import with an empty replacement clears it, so the matcher removes the matched word. `encode` writes `replacement` only for entries that have one.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-core/custom-word-matcher.swift` | Shared | line 9: CustomWord holds the match word and the optional replacement |
| `muesli-native/sources/muesli-native-app/dictionary-view.swift` | Handler | `DictionaryTableRow` edits both cells in place and the view saves each cell as it is left |
| `muesli-native/sources/muesli-native-app/dictionary-list-layout.swift` | Handler | `DictionaryTable.applying` turns one saved cell into the entry to store |
| `muesli-native/sources/muesli-native-app/dictionary-list-layout.swift` | Handler | `DictionaryEditDraft` turns the fields into the entry to store |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | `addCustomWord` and `updateCustomWord` store the entry |
| `muesli-native/sources/muesli-core/custom-word-dictionary.swift` | Shared | `merge` and `encode` keep replacements across import and export |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/custom-word-matcher-tests.swift` | Automated test | Checks that a missing replacement uses the saved word |
| `muesli-native/tests/muesli-tests/custom-word-dictionary-tests.swift` | Automated test | Checks the merge rules for a missing replacement and for an empty one |

---

## 4. SOURCE METADATA

- Group: Dictionary
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictionary/replacements.md`
- Origin: fork-changed (dictionary-threshold-and-import-diagnostics)

Related references:
- [word-matching.md](word-matching.md) - Custom word matching
- [matching-threshold.md](matching-threshold.md) - Matching threshold
