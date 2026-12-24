---
title: "Import an audio file"
description: "An audio file dropped on the meetings screen or chosen in the Import menu becomes a meeting with a transcript, notes and a saved recording."
trigger_phrases:
  - "import an audio file"
  - "audio file import"
  - "transcribe an existing recording"
  - "import audio file for transcription"
version: 1.0.0.0
---

# Import an audio file

## 1. OVERVIEW

An audio file dropped on the meetings screen or chosen in the Import menu becomes a meeting with a transcript, notes and a saved recording.

A user meets it in the action panel of the Meetings list (Command-K), where "Import audio file…" opens a file panel. The same screen accepts a dropped file.

---

## 2. HOW IT WORKS

`importAudioFile` refuses while a meeting records, while a re-transcription runs or while model files change. It also refuses when no transcription model is available and shows "Download a transcription model before importing audio files.". It then opens `selectFile`, the panel titled "Import Audio File for Transcription" with the hint "Choose an audio file (m4a, mp4, wav, mp3)". `importAudioFileFromURL` takes a file dropped on the meetings screen and checks it with `isSupportedFileURL`, which accepts m4a, mp4, wav and mp3.

`AudioFileImportController.importAudioFile` converts the file with `convertToWAV` into a temporary copy, loads the transcription model and transcribes the file. When a diarizer is available it runs `diarizeRecordedAudioWithPrints` and `formatTranscriptWithSpeakers` puts speaker labels on the result. The same run keeps one voice print per speaker. In this fork the dictionary terms go to the model as hints and the dictionary is applied to the transcript. The app then generates a title and the notes from a meeting template. While voice memory and automatic naming are on, `SpeakerStopNaming.previewTranscript` gives the notes a copy of the transcript with the names a voice match applies. The saved transcript keeps its generic labels. Each stage reports a string such as "Transcribing audio · 42%" through `progress`, and `floatingProgressLabel` drops the percentage for the floating indicator.

The import copies the converted audio into `meeting-recordings` so the meeting can be transcribed again, then `persistImportedAudioMeeting` stores the meeting with the transcript, the notes, the folder and the saved recording path. When the library refuses the meeting, the copied recording is deleted again. When `speakerVoiceMemoryEnabled` is on, `persistImportedAudioMeeting` then calls `captureSpeakerIdentity`, which stores one voice print per speaker and the name matches it proposes. The meeting hook and the automatic export run after that, so both find the names. The start time sits one file duration before the end time. The title comes from the generated title, or from the file name when that title is empty. A file without speech stops the import with "No speech was transcribed from the selected audio file.".

The temporary copy goes away when the import ends, fails or is cancelled. A copy that a crash left behind goes away at the next launch, through `cleanupMeetingTemporaryAudio`.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/audio-file-import-controller.swift` | Handler | line 15: AudioFileImportController runs the convert, transcribe, diarize, title and persist steps |
| `native/sources/native-app/controller.swift` | Handler | line 10474: persistImportedAudioMeeting stores the import, its voice prints and the names it matched, then starts the hook and the export |
| `native/sources/native-app/controller.swift` | Handler | line 10338: importAudioFile opens the file panel and guards the app state before an import |
| `native/sources/native-app/meetings-view.swift` | Handler | line 1064: screenActions holds "Import audio file…" in the action panel |
| `native/sources/native-app/transcript-formatter.swift` | Shared | line 11: TranscriptFormatter builds the labeled transcript of an imported file |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/audio-file-import-controller-tests.swift` | Automated test | Names `AudioFileImportController` and checks `convertToWAV` and `floatingProgressLabel` |

---

## 4. SOURCE METADATA

- Group: Meeting recording
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-recording/audio-file-import.md`
- Origin: fork-changed (meeting-custom-words)

Related references:
- [speaker-labels.md](speaker-labels.md) - Speaker labels
- [recording-save-policy.md](recording-save-policy.md) - Save the meeting recording
- [automatic-speaker-naming.md](automatic-speaker-naming.md) - Name the speakers a voice match finds
