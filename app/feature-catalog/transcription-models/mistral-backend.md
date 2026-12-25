---
title: "Mistral transcription"
description: "With a Mistral key, dictation, live meeting text and finished transcripts can use the Voxtral 3.1 models that Mistral runs, after one confirmation that audio leaves this Mac."
trigger_phrases:
  - "mistral transcription"
  - "voxtral small transcribe 3.1"
  - "voxtral realtime"
  - "mistral api key"
  - "sends audio to mistral"
version: 1.0.0.0
---

# Mistral transcription

## 1. OVERVIEW

With a Mistral key, dictation, live meeting text and finished transcripts can use the Voxtral 3.1 models that Mistral runs, after one confirmation that audio leaves this Mac.

A user pastes a key in the "Mistral" section of Settings, Dictation, and presses "Connect", which saves the key and tests it at once. Switches in the same section then turn Mistral on for dictation, live text and final transcripts. The Models page lists both models too. Models on this Mac stay the default everywhere. `voxtral-mini` in the model list is another model, one that runs on this Mac.

---

## 2. HOW IT WORKS

### Key, consent and Privacy mode

One key serves every use. It lives in the app's Keychain item with the other provider keys, and `mistralAPIKey` has no coding key, so no path writes it to `config.json`. "Connect", or Return in the field, saves the key and asks Mistral which models it can use, which sends no audio. "Test connection" repeats that check. "Remove" deletes the key and the consent, and puts every default and every stored choice that used Mistral back on this Mac. Live text goes to a downloaded live model, or to "Off" when there is none. During a dictation the provider goes back at once, and the local model loads when that dictation is over. Emptying the key field does the same.

Every row that offers a hosted model says that it sends audio to Mistral. The first choice opens the question "Send audio to Mistral?" with the answers "Send audio to Mistral" and "Keep audio on this Mac". Nothing changes until the first answer. A voice command cannot make that first choice. `MistralAccess` holds the one rule for every send from the app: a key, a yes and no Privacy mode. The command line tool reads the same three, and a flag can stand in for the yes. It refuses `transcribe` with the hosted model and `mistral-check` while Privacy mode is on. Turning Privacy mode on, or "Remove", stops what is being sent. The live text of a meeting moves to a model on this Mac, a running dictation or Quill question is written on this Mac from its recording and a final pass stops with a note that says so.

### Finished recordings

`voxtral-small-transcribe-3-1` transcribes a whole recording. `MistralRecordedTranscriber` writes each side of a two-channel recording to its own 16 kHz mono WAV and sends it in one request. A silent side is not sent. The request asks for segment times and speaker labels, names the languages from "Languages you speak" and sends the dictionary as the bias list. The labels become the app's own speakers, and a short clip per speaker is turned into a voice print on this Mac, so known people are still recognized.

The strip shows the share that was sent, then that Mistral is transcribing. Cancel stops the request. The copies that are sent live in one temporary folder. Each is deleted after its send, and the launch of the app empties that folder. A file above 2 GB is refused before the upload. A failed pass offers "Retry" and does not send a side again that Mistral already answered.

### Live text and dictation

`voxtral-mini-transcribe-realtime-3-1` streams text over a WebSocket. In dictation it stands beside OpenAI as a provider, and a Quill question uses it too. When the connection fails, a model on this Mac transcribes the saved audio of either one. When no local model can, the message says what went wrong with Mistral. In a meeting, each side has its own connection. When one drops, the recording continues, a model on this Mac takes over the live text and one quiet line says so. A session that the service ends by itself counts as dropped. After a change of live model, a piece of speech that the new model only half heard takes its text from the recording. The app calls the two models "Voxtral Small 3.1" and "Voxtral Realtime 3.1" everywhere.

### Errors

A missing key, a refused key, no access, a payment that is needed, a rate limit, no network, a file Mistral cannot read and a file that is too large each have their own message. At most four attempts are made only for retryable rate limits (never Free mode or Retry-After above the 60-second maximumDelay), dropped connections, timeouts and server errors. Payment errors are not retried.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/transcriber-core/mistral-transcription.swift` | Shared | line 11: MistralTranscription holds the model names, the addresses and the documented limits |
| `native/sources/transcriber-core/mistral-transcription.swift` | Shared | line 186: MistralTranscriptionError names every failure in words a person can act on |
| `native/sources/transcriber-core/mistral-transcription.swift` | Shared | line 329: MistralRetryPolicy decides which failures are tried again |
| `native/sources/transcriber-core/mistral-transcription-client.swift` | Shared | line 123: MistralTranscriptionClient uploads one file, checks the connection and never follows a redirect |
| `native/sources/native-app/mistral-recorded-transcription.swift` | Shared | line 85: MistralRecordedTranscriber runs a saved recording side by side and maps the speakers |
| `native/sources/native-app/mistral-realtime-client.swift` | Shared | line 161: MistralRealtimeSession keeps one realtime connection from greeting to final text |
| `native/sources/native-app/mistral-realtime-client.swift` | Shared | line 384: MistralHostedDictationSession is the dictation provider |
| `native/sources/native-app/mistral-realtime-client.swift` | Shared | line 421: MistralMeetingPartialEngine writes the live text of one side of a meeting |
| `native/sources/native-app/meeting-model-choice.swift` | Shared | line 293: MistralAccess holds the one rule for key, consent and Privacy mode |
| `native/sources/native-app/mistral-connection-settings.swift` | Handler | line 157: MistralConnectionSection draws the key, the connection and the languages |
| `native/sources/native-app/mistral-connection-settings.swift` | Handler | line 532: MistralConsentNotice asks the one question under a settings row |
| `native/sources/transcriber-core/credential-vault.swift` | Shared | line 21: ConfigCredentials keeps the key in the Keychain item |
| `native/sources/transcriber-cli/mistral-command.swift` | Handler | line 168: MistralCheckCommand is the live check a person runs by hand |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/mistral-transcription-tests.swift` | Automated test | Checks the form fields, languages, bias list, speakers, errors, retries, limits and that the key never shows, with a stand-in for the network |
| `native/tests/transcriber-tests/mistral-realtime-tests.swift` | Automated test | Checks the messages, a dropped connection, the dictation session, a Quill question that has to stop or fails and the meeting live text with scripted sockets |
| `native/tests/transcriber-tests/mistral-cli-tests.swift` | Automated test | Checks the consent and key guards of the command line tool and the report of the live check |
| `native/tests/transcriber-tests/meeting-model-controller-tests.swift` | Automated test | Checks the connection states, the consent and what Privacy mode stops |

---

## 4. SOURCE METADATA

- Group: Transcription models
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `transcription-models/mistral-backend.md`
- Origin: fork-added (mistral-transcription)

Related references:
- [../meeting-recording/meeting-model-choice.md](../meeting-recording/meeting-model-choice.md) - Chooses the model for one meeting or for all
- [openai-dictation-backend.md](openai-dictation-backend.md) - The other hosted dictation provider
- [voxtral-backend.md](voxtral-backend.md) - The Voxtral model that runs on this Mac
- [../dictation/hosted-dictation-fallback.md](../dictation/hosted-dictation-fallback.md) - Takes over when a hosted dictation fails
