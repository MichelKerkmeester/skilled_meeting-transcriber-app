---
title: "Import and export the dictionary"
description: "The Dictionary screen imports custom words from a JSON file and exports them back to a portable JSON file."
trigger_phrases:
  - "import and export the dictionary"
  - "import dictionary"
  - "export dictionary"
  - "dictionary json file"
version: 1.0.0.0
---

# Import and export the dictionary

## 1. OVERVIEW

The Dictionary screen imports custom words from a JSON file and exports them back to a portable JSON file.

The action panel of the "Dictionary" screen offers "Import dictionary…" and "Export dictionary…" in the untitled file section after the Dictionary section. You use them to save the word list as a file and to load one back. In this fork, an import reports how many matching thresholds it adjusted and why a file cannot be read.

---

## 2. HOW IT WORKS

Press Command-K on the "Dictionary" screen and choose "Import dictionary…", or press Shift-Command-I. The open panel is titled "Import Skilled Transcriber Dictionary", accepts a JSON file and returns one URL. The app reads the file in a detached task, merges the entries into `customWords` and saves the config. "Export dictionary…", or Command-E, opens a save panel titled "Export Skilled Transcriber Dictionary" with `transcriber-dictionary.json` as the file name. While an operation runs, both actions are disabled and the action bar reads "Importing…" or "Exporting…".

The decoder accepts a portable JSON array of entries or an app config object with a `custom_words` array. The exported file is a pretty-printed array of portable entries that can carry `word`, `replacement`, `matching_threshold`, `added_at` and `tags`, and it leaves out app identifiers. A merge keeps the stored identifier of an updated entry and adds a new one for a new entry. An omitted replacement keeps the stored replacement, an empty replacement clears it and imported tags join the stored tags. The result counts added, updated and skipped entries.

When the work ends, an alert titled "Dictionary" shows one message. A successful import reports the counts of new and updated entries, plus skipped entries when some were skipped. If nothing changed, the message is "All dictionary entries were already present." or, for an empty file, "The selected dictionary did not contain any entries." A save that fails says the entries stay active until Skilled Transcriber quits. When the save worked and the decoder moved thresholds into the 70% to 95% range, the message also gives how many it adjusted. A file that `CustomWordDictionaryCodec` cannot parse reports "The file is not valid JSON.", "The file is not a valid Skilled Transcriber dictionary." or "Entry N has a missing or invalid <field>." when one entry is malformed (N is the 1-based entry index and the field is "entry", "word", "replacement" or "matching_threshold").

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/dictionary-file-operations.swift` | Handler | line 8: DictionaryFileOperation declares the importing and exporting states |
| `native/sources/transcriber-core/custom-word-dictionary.swift` | Shared | line 16: CustomWordDictionaryCodec decodes, merges and encodes the portable dictionary |
| `native/sources/native-app/dictionary-view.swift` | Handler | line 1453: importDictionary opens the open panel and starts the import |
| `native/sources/native-app/app-state.swift` | Shared | line 382: dictionaryFileOperation stores the running file operation |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/dictionary-file-operations-tests.swift` | Automated test | Checks import merging, export content, reported thresholds and a failed save |
| `native/tests/transcriber-tests/custom-word-dictionary-tests.swift` | Automated test | Checks the portable array, the config shape and merge rules |

---

## 4. SOURCE METADATA

- Group: Dictionary
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictionary/dictionary-import-export.md`
- Origin: fork-changed (dictionary-threshold-and-import-diagnostics)

Related references:
- [dictionary-screen.md](dictionary-screen.md) - The Dictionary screen
- [dictionary-bulk-actions.md](dictionary-bulk-actions.md) - Dictionary bulk actions
