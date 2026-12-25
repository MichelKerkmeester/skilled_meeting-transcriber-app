---
title: "Word suggestions from corrections"
description: "After a dictation the app reads focused app text and offers to add a noticed correction to the dictionary."
trigger_phrases:
  - "word suggestions from corrections"
  - "dictionary suggestions"
  - "suggested corrections"
  - "add correction"
version: 1.0.0.0
---

# Word suggestions from corrections

## 1. OVERVIEW

After a dictation the app reads focused app text and offers to add a noticed correction to the dictionary.

You meet the feature in the "Suggestions" section of the "Dictionary" screen, which holds the one-line switch "Dictionary suggestions" and, when suggestions exist, one line per suggestion under it. The action panel also offers "Turn suggestions on" or "Turn suggestions off". The app also shows a small card after a dictation when it sees you fix a word.

---

## 2. HOW IT WORKS

You turn on "Dictionary suggestions" on the "Dictionary" screen. When macOS has not granted Accessibility access, the app shows the alert "Enable Accessibility?" with "Enable" and "Cancel". The switch stays off until the permission is granted. A pending request is settled at the next launch of Skilled Transcriber when the permission has been granted by then and the request is at most 24 hours old.

### The prompt

With the switch on, `DictationCorrectionMonitor` reads the focused text after a dictation until `monitoringWindowSeconds` passes. It compares stable snapshots with the original transcript and passes them to `DictionaryCorrectionDetector`. A correction counts when the observed form loses an occurrence and the replacement gains one. One session stops after `maxSuggestionsPerSession` suggestions.

A suggestion appears as a floating card titled "Add correction?" with the observed text, the replacement, an "Add" button and an "Ignore" button. The card starts a countdown of `dismissDuration` and fades out when the countdown ends. Pointing at the card pauses the countdown and leaving the card resumes it. Only "Add" or "Ignore" suppresses the pair later, so a countdown that ends does not.

### The list

The "Suggestions" section lists the stored `dictionarySuggestions` as one line each with the observed text, the replacement, how often it was seen and the app name. Each line has the buttons "Add" and "Dismiss", which VoiceOver reads as "Add correction" and "Dismiss correction". The section shows ten at a time and a "Show N more of M" line when more exist, such as "Show 10 more of 23", where N is ten at most and smaller when little remains and M is the total.

`addDictionarySuggestion` stores a new pair at the front of the list or increments the count of an existing pair. `acceptDictionarySuggestion` stores the observed-to-replacement pair at 92% Strict with an added date, removes that pair from `dictionarySuggestions` and clears its dismissed key. If the pair already exists, it adds no duplicate. A dismissed pair goes to `dismissedDictionarySuggestionKeys` and is not offered again while it is among the newest `maxDismissedDictionarySuggestionKeys` keys. The stored list is cut to `maxDictionarySuggestions` entries.

The suggestions row explains under its label what turning suggestions on does ("Suggest corrections for words that dictation gets wrong.") and hands VoiceOver the label, the switch value and the hint together as one control. The empty dictionary centers below the suggestions row, Add word leads in the action bar as its primary action with Shift-Command-N, Import dictionary is the one button in the group, bordered, with Shift-Command-I and a visible focus ring, and cancelling the file panel returns focus to Import dictionary.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/dictionary-suggestion-prompt-controller.swift` | Handler | line 12: DictionarySuggestionPromptController shows the floating card and runs its countdown |
| `native/sources/native-app/dictation-correction-monitor.swift` | Handler | line 976: DictationCorrectionMonitor polls focused text and emits suggestions |
| `native/sources/native-app/dictation-correction-monitor.swift` | Handler | line 31: DictionaryCorrectionDetector selects the correction pairs |
| `native/sources/native-app/dictionary-view.swift` | Handler | line 715: handleDictionaryCorrectionPromptsToggle routes the switch through the controller |
| `native/sources/native-app/controller.swift` | Handler | line 5823: addDictionarySuggestion stores a suggestion and queues the prompt |
| `native/sources/native-app/models.swift` | Shared | line 1708: DictionarySuggestion carries the observed and replacement text |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/dictionary-suggestion-prompt-controller-tests.swift` | Automated test | Checks the auto-dismiss decisions at timer fire and after the fade |
| `native/tests/transcriber-tests/dictionary-correction-detector-tests.swift` | Automated test | Checks which edit shapes become suggestions |
| `native/tests/transcriber-tests/dictionary-browser-tests.swift` | Automated test | Checks that an accepted suggestion gets an added date |
| `native/tests/transcriber-tests/design-review-experimental-tests.swift` | Automated test | DesignReviewExperimentalTests covers the suggestions description, the combined VoiceOver label and value and the empty dictionary shortcuts |

---

## 4. SOURCE METADATA

- Group: Dictionary
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictionary/dictionary-suggestions.md`
- Origin: fork-changed (dictionary-sort-filter-tags)

Related references:
- [dictionary-screen.md](dictionary-screen.md) - The Dictionary screen
- [word-matching.md](word-matching.md) - Custom word matching
