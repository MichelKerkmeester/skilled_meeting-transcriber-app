---
title: "Transcribe an audio file"
description: "The transcribe command turns a local audio file into text with a local model, or with Mistral when you ask for it, and prints text, Markdown or JSON."
trigger_phrases:
  - "transcribe an audio file"
  - "transcriber-cli transcribe"
  - "transcribe mp3 to text"
  - "save transcript as meeting"
version: 1.0.0.0
---

# Transcribe an audio file (transcriber-cli transcribe)

## 1. OVERVIEW

The transcribe command turns a local audio file into text with a local model, or with Mistral when you ask for it, and prints text, Markdown or JSON.

A person runs it on a recording they already have, such as a weekly planning call, to get a transcript without opening the app.

---

## 2. HOW IT WORKS

### Reading the file

`transcriber-cli transcribe <file>` accepts only the extensions in `supportedExtensions`: `m4a`, `mp4`, `wav` and `mp3`. `validate()` throws "Unsupported audio file extension. Supported extensions: mp3, mp4, m4a, wav." for anything else. `run()` reports a path that does not exist as a not found error. Its fix names the accepted extensions.

### Transcription

The command hands the file to `TranscriberAudioTranscriptionPipeline.run`. The pipeline prepares a temporary WAV through `TranscriberAudioFilePreparer`. It transcribes that WAV with `RoutingAudioTranscriber` and the `--model` value and then trims the text. It stops with an input error when no speech is left. Progress lines go to standard error.

`--model` accepts every case of `TranscribeModel`, the enum `transcribe-command.swift` declares, with `parakeet-unified` as the default. The accepted values, in enum order, are `parakeet-v3`, `parakeet-v2`, `parakeet-redux`, `phonon-2.5`, `parakeet-unified`, `parakeet-eou-320ms`, `sensevoice`, `qwen3-asr`, `granite-speech-4.1`, `voxtral-mini`, `nemotron35`, `apple-speech`, `medasr`, `cohere-transcribe`, `bodhan-core`, `bodhan-flex`, `bodhan-core-int8`, `bodhan-flex-int8`, `gemma4-e2b`, `gemma4-e4b`, `whisper-tiny`, `whisper-tiny-english`, `whisper-small`, `whisper-small-english`, `whisper-medium-english`, `whisper-large-turbo` and `voxtral-small-3.1`. `transcriber-cli spec` and `transcriber-cli transcribe --help` enumerate the same set, both built from `TranscribeModel.allCases`. Among these values, `granite-speech-4.1` and `voxtral-mini` reach the `mlx-speech` backend and need the MLX shader library. `voxtral-small-3.1` sends the file to Mistral with the key from the app. It needs the confirmation given in the app or `--send-audio-to-mistral`, refuses while Privacy mode is on in the app, prints one line per speaker turn and sends the `--dictionary` words along. `transcriber-cli mistral-check` is a separate check with real audio, run by hand. `--dictionary` loads a JSON file through `loadCustomWords` and applies its entries to the transcript. An entry set that empties the transcript is an input error. The payload counts words with `DictationStore.countWords`.

### Output and saving

`--format` chooses `text`, `markdown` or `json`. The `json` form wraps `TranscribeJSONPayload` in the success envelope. `--output` is checked before the audio is read: a folder or a place that cannot be written is an input error. It creates the parent folder and writes the text there, otherwise the text goes to standard output. When the write fails after all, the text goes to standard error and the command ends with an input error.

`--summarize` asks the configured summary backend. A failure becomes a warning instead of an error. `--save-meeting` opens and migrates an existing database before the transcription and stops when it cannot be written. After it, the command copies the audio into the `meeting-recordings` folder and inserts a meeting with the template id `cli-audio-import`. A failed copy becomes a warning and the meeting is still inserted. A meeting that cannot be saved becomes a warning too, the text is still returned and the copy is removed. The saved meeting names the model that made it. The title comes from `--title`, else from the file name.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/transcriber-cli/transcribe-command.swift` | Handler | line 31: graniteSpeech41 declares `--model granite-speech-4.1` and voxtralMini declares `--model voxtral-mini` |
| `native/sources/transcriber-cli/transcribe-command.swift` | Handler | line 136: TranscribeCommand declares the options and writes the chosen format |
| `native/sources/transcriber-cli/cli.swift` | Shared | line 12: CLIContext resolves the support folder and the store the pipeline writes to |
| `native/sources/transcriber-core/dictation-store.swift` | Shared | line 7423: countWords counts the words reported in the payload |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/cli-tests.swift` | Automated test | `transcribeRejectsUnsupportedExtension` and `dictionaryOptionParses` exercise `TranscribeCommand` parsing |
| `native/tests/transcriber-tests/cli-tests.swift` | Automated test | `transcribeEnumsAcceptDocumentedValues` checks the `--model` and `--format` values |

---

## 4. SOURCE METADATA

- Group: Command line
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `command-line/transcribe.md`
- Origin: fork-changed (mlx-speech-models)

Related references:
- [../transcription-models/mistral-backend.md](../transcription-models/mistral-backend.md) - The hosted model and the live check
- [model-terms.md](model-terms.md) - Reads and accepts the MedASR terms
- [meetings-list.md](meetings-list.md) - Lists the meetings a saved import joins
