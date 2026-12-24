---
title: "Dictionary in meeting transcripts"
description: "Skilled Transcriber applies the personal dictionary to meeting transcripts, imported recordings and live captions."
trigger_phrases:
  - "dictionary in meeting transcripts"
  - "meeting custom words"
  - "dictionary in live captions"
  - "correct meeting transcript names"
version: 1.0.0.0
---

# Dictionary in meeting transcripts

## 1. OVERVIEW

Skilled Transcriber applies the personal dictionary to meeting transcripts, imported recordings and live captions.

A person who saved names, brands or internal terms in the Dictionary destination finds those words spelled the same way in meeting text. The replacement rewrites the transcript text after transcription. In this fork the dictionary is applied to meeting transcripts and to live captions.

---

## 2. HOW IT WORKS

`MeetingVocabulary.apply` walks the transcript line by line. `splitSpeakerPrefix` takes a leading timestamp and speaker name off each line. Only the remaining spoken text goes through `CustomWordMatcher.apply`. The speaker label keeps its original spelling. The result is a `Replacement` that carries the new text and `changedLineCount`. A replacement that holds a line break is flattened to spaces before the matcher runs, so a meeting transcript keeps its line count.

The finished meeting transcript takes this path after the mic and system segments are merged, so the notes and the automatic title are built from the corrected text. A live meeting calls `liveLine` for each new caption and writes the timestamp, the speaker and the corrected words as one line. A re-transcription calls `applyOffMain` on the diarized transcript. An imported recording calls `apply` after diarization.

`hintTerms` turns the same dictionary into the term list that a meeting model can receive. It reads each entry's `targetWord`, drops blank targets and repeats, then stops at `hintTermLimit`.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/transcriber-core/meeting-transcript-dictionary.swift` | Shared | line 55: MeetingTranscriptDictionary holds the line rule: splitSpeakerPrefix, the applyReporting line walk and changedLineCount |
| `native/sources/native-app/meeting-vocabulary.swift` | Shared | Forwards splitSpeakerPrefix, apply and applyOffMain to MeetingTranscriptDictionary as the app-side face of the line rule |
| `native/sources/native-app/meeting-session.swift` | Shared | Applies the dictionary to the stitched transcript before the title and the notes |
| `native/sources/native-app/controller.swift` | Handler | Builds live caption lines with `liveLine` and re-runs the replacement on a re-transcribed meeting |
| `native/sources/native-app/audio-file-import-controller.swift` | Handler | Runs the replacement on an imported recording after diarization |
| `native/sources/transcriber-core/custom-word-matcher.swift` | Shared | `CustomWordMatcher.apply` does the word matching for each line |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-vocabulary-tests.swift` | Automated test | Checks speaker labels, live lines, per-entry thresholds and the hint on meeting routes |
| `native/tests/transcriber-tests/meeting-vocabulary-corpus-tests.swift` | Automated test | Runs recorded meeting lines through `apply` and `liveLine` |

---

## 4. SOURCE METADATA

- Group: Dictionary
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictionary/meeting-custom-words.md`
- Origin: fork-added (meeting-custom-words)

Related references:
- [whisper-meeting-vocabulary.md](whisper-meeting-vocabulary.md) - Vocabulary prompt for meeting models
- [word-matching.md](word-matching.md) - Custom word matching
