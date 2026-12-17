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

A person meets the threshold as a band chip on each dictionary line, as a percentage in the inline editor and as presets in the action panel. A low value accepts more distant words and a high value leaves more text as transcribed. In this fork the slider, the percentage field and the stored entry share one range.

---

## 2. HOW IT WORKS

`CustomWord.thresholdRange` runs from 0.70 to 0.95. `clampedThreshold` moves any value into that range in the constructor and in the decoder. An entry saved without a value keeps the 0.85 default. The `similarity` function in `CustomWordMatcher` keeps a match only when the score is at or above the entry's `matchingThreshold`.

Each line shows the band its value falls in, "Strict" above 85%, "Default" at 85% and "Loose" below, with the percent in its help text. "Set threshold…" in the action panel offers the presets "Strict, 95%", "Default, 85%" and "Loose, 75%" and "Custom threshold…". The inline editor's control is `ThresholdEditor`. It shows the value as a whole percent and opens a popover with a percentage field and `ThresholdSlider`. Both read `CustomWord.thresholdRange` as their bounds, so a typed 99 lands on 95. The slider rounds to a whole percent.

An import counts entries whose `matching_threshold` sits outside the range in `adjustedThresholdCount`. `importDictionary` adds a sentence that names the count and the range when it is not zero and the import was saved. The imported entries themselves arrive clamped.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-core/custom-word-matcher.swift` | Shared | line 67: thresholdRange holds the single range that CustomWord clamps to |
| `muesli-native/sources/muesli-native-app/dictionary-view.swift` | Handler | `ThresholdEditor` and `ThresholdSlider` read the range and round the percentage |
| `muesli-native/sources/muesli-core/custom-word-dictionary.swift` | Shared | `decodeReportingAdjustments` counts the entries that sit outside the range |
| `muesli-native/sources/muesli-native-app/dictionary-file-operations.swift` | Handler | `importDictionary` reports the adjusted count to the view |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/custom-word-matcher-tests.swift` | Automated test | Checks the bounds and that the constructor clamps a value |
| `muesli-native/tests/muesli-tests/custom-word-dictionary-tests.swift` | Automated test | Checks that only values outside the range are counted |
| `muesli-native/tests/muesli-tests/dictionary-file-operations-tests.swift` | Automated test | Checks the adjusted message in singular and plural |

---

## 4. SOURCE METADATA

- Group: Dictionary
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictionary/matching-threshold.md`
- Origin: fork-changed (dictionary-threshold-and-import-diagnostics)

Related references:
- [word-matching.md](word-matching.md) - Custom word matching
- [dictionary-import-export.md](dictionary-import-export.md) - Import and export the dictionary
