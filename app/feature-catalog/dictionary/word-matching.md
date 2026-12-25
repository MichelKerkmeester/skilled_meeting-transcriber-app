---
title: "Custom word matching"
description: "The matcher replaces near-miss transcriptions with the saved spelling when the score reaches the threshold on the entry."
trigger_phrases:
  - "custom word matching"
  - "fuzzy word match"
  - "jaro winkler matching"
  - "replace transcribed words"
version: 1.0.0.0
---

# Custom word matching

## 1. OVERVIEW

The matcher replaces near-miss transcriptions with the saved spelling when the score reaches the threshold on the entry.

In the app nobody runs it by hand. The command line tool applies it in its transcribe command when a dictionary file is given. It runs on the finished text of a dictation. In this fork it also runs on each line of a meeting transcript.

---

## 2. HOW IT WORKS

`CustomWordMatcher.apply` splits the text on white space and tries windows of words, starting from the longest dictionary entry. A window is compared on its lowercased words with the boundary punctuation stripped. An exact match wins first. Without one, the private `jaroWinkler(_:_:flags1:flags2:)` overload scores the window and the best entry that reaches its `matchingThreshold` is used.

A multi-word entry only matches a window with the same number of words. Every word must reach the threshold. Punctuation at the edges of the window moves around the replacement. A comma between two words of a candidate window stops the phrase match, so the saved phrase is not written there. A line break does the same. White space outside a replaced window is preserved. Separators between consumed words are not copied. The matcher appends the replacement with its outer punctuation and only the separator after the last consumed word. A phrase cannot cross a line break, so list lines stay intact.

`finalizeDictationTranscript` runs `applyCustomWords`, which builds `CustomWord` entries from the serialized config and calls `apply`. `MeetingVocabulary` calls the same matcher once per meeting line.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/transcriber-core/custom-word-matcher.swift` | Shared | line 8: CustomWordMatcher scores word windows and writes the replacement text |
| `native/sources/native-app/transcription-runtime.swift` | Shared | `finalizeDictationTranscript` and `applyCustomWords` run the matcher on a dictation |
| `native/sources/native-app/meeting-vocabulary.swift` | Shared | `MeetingVocabulary` runs the matcher on each meeting line |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/custom-word-matcher-tests.swift` | Automated test | Checks exact matches, fuzzy matches, phrase windows, punctuation and threshold cutoffs |
| `native/tests/transcriber-tests/meeting-vocabulary-tests.swift` | Automated test | Checks that a phrase spread over two merged segments matches on one line |

---

## 4. SOURCE METADATA

- Group: Dictionary
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictionary/word-matching.md`
- Origin: fork-changed (meeting-custom-words)

Related references:
- [replacements.md](replacements.md) - Word replacements
- [matching-threshold.md](matching-threshold.md) - Matching threshold
