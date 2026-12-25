---
title: "Matching threshold"
description: "One similarity range sets how close a transcribed word must be to a saved word before the dictionary replaces it."
trigger_phrases:
  - "matching threshold"
  - "similarity threshold"
  - "threshold slider"
  - "fuzzy match threshold"
version: 1.0.0.0
---

# Matching threshold

## 1. OVERVIEW

One similarity range sets how close a transcribed word must be to a saved word before the dictionary replaces it.

A person meets the threshold in each dictionary row's Match cell, as a meter, the exact percent and the band, in the slider that cell opens and as presets in the action panel. A low value accepts more distant words and a high value leaves more text as transcribed. In this fork the slider, the percentage field and the stored entry share one range.

---

## 2. HOW IT WORKS

`CustomWord.thresholdRange` runs from 0.70 to 0.95. `clampedThreshold` moves any value into that range in the constructor and in the decoder. An entry saved without a value keeps the 0.85 default. The `similarity` function in `CustomWordMatcher` keeps a match only when the score is at or above the entry's `matchingThreshold`.

Each row's Match cell shows a meter from the loosest to the strictest value, the exact whole percent and the band its value falls in, "Strict" above 85%, "Default" at 85% and "Loose" below. A caret at the end of the cell shows that it opens. A click on the cell, or Return while it holds the keyboard, opens the app's own panel under the cell with a percentage field, `TranscriberSlider` and the presets "Loose 75", "Default 85" and "Strict 95", the one in use filled. The panel keeps its value while open. Return in the percentage field and choosing a preset commit immediately. Closing the panel commits its current draft. While the cell holds the keyboard, the Left and Right arrows step the threshold by one point and save each step. The "Match" submenu (Shift-Command-M) in the action panel offers the presets "Strict, 95%", "Default, 85%" and "Loose, 75%" plus "Custom match…", which opens the same panel. The field, the slider and the arrow steps read `CustomWord.thresholdRange` as their bounds, so a typed 99 lands on 95. The slider rounds to a whole percent. The Match header sorts the table by threshold, strictest first.

An import counts entries whose `matching_threshold` sits outside the range in `adjustedThresholdCount`. `importDictionary` adds a sentence that names the count and the range when it is not zero and the import was saved. The imported entries themselves arrive clamped.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/transcriber-core/custom-word-matcher.swift` | Shared | line 67: thresholdRange holds the single range that CustomWord clamps to |
| `native/sources/native-app/dictionary-view.swift` | Handler | `DictionaryMatchCell` draws the cell and `DictionaryMatchPanelHost` with `DictionaryMatchPanel`, `DictionaryMatchDraft` and `TranscriberSlider` draws the panel the cell opens, reading the range and rounding the percentage |
| `native/sources/native-app/dictionary-list-layout.swift` | Handler | `DictionaryTable.stepped` moves a threshold by whole points inside the range |
| `native/sources/transcriber-core/custom-word-dictionary.swift` | Shared | `decodeReportingAdjustments` counts the entries that sit outside the range |
| `native/sources/native-app/dictionary-file-operations.swift` | Handler | `importDictionary` reports the adjusted count to the view |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/custom-word-matcher-tests.swift` | Automated test | Checks the bounds and that the constructor clamps a value |
| `native/tests/transcriber-tests/custom-word-dictionary-tests.swift` | Automated test | Checks that only values outside the range are counted |
| `native/tests/transcriber-tests/dictionary-file-operations-tests.swift` | Automated test | Checks the adjusted message in singular and plural |

---

## 4. SOURCE METADATA

- Group: Dictionary
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictionary/matching-threshold.md`
- Origin: fork-changed (dictionary-threshold-and-import-diagnostics)

Related references:
- [word-matching.md](word-matching.md) - Custom word matching
- [dictionary-import-export.md](dictionary-import-export.md) - Import and export the dictionary
