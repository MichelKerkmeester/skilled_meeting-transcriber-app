---
title: "AI transcript cleanup"
description: "The app sends a dictated transcript to a language model and inserts the cleaned reply in place of the raw words."
trigger_phrases:
  - "ai transcript cleanup"
  - "transcript cleanup"
  - "clean up my dictation"
  - "transcript_cleanup"
version: 1.0.0.0
---

# AI transcript cleanup

## 1. OVERVIEW

The app sends a dictated transcript to a language model and inserts the cleaned reply in place of the raw words.

A user meets the feature as the "AI transcript cleanup" switch in the "Dictation cleanup" section of the "Dictation" settings pane. The stored value is `enablePostProcessor`.

---

## 2. HOW IT WORKS

### Core behavior

`TranscriptCleanupClient.clean` builds the request. `formatInput` wraps the transcript in a `<USER-INPUT>` block and adds an `<APP-CONTEXT>` block when app context exists. The system prompt gains guidance to use that context only for obvious transcription errors, names, acronyms and formatting intent, and never to copy it into the output unless the user dictated it. It then calls `generate`, which picks the transport from the selected backend: ChatGPT, OpenAI, Anthropic, Ollama, LM Studio or a custom endpoint. The reply passes through `cleanOutput`, which trims the ends and collapses runs of blank lines.

An empty reply is accepted only when the dictated words carried a deletion cue. A reply that the output cleaner judges unusable raises `TranscriptCleanupError.rejectedOutput`. `postProcessDictationWithHostedBackend` turns a refused empty reply and a rejected output into a nil result, so the dictation keeps its raw words and the runtime applies `FillerWordFilter` instead.

The room for the reply grows with the length of the dictation, up to 16,000 tokens. ChatGPT gets no limit. Each provider names why it stopped. When a reply ended at a limit, or was cut off by a filter, `clean` raises `TranscriptCleanupError.incompleteOutput` and the dictation keeps its raw words, so a cut reply never replaces what was said. A server that names no reason counts as finished. ChatGPT is stricter, because it streams its reply. `collectReply` on `ChatGPTResponsesClient` uses the text after the `response.completed` event. When the stream ends without it, a finished answer message with nothing after it is enough. A stop at a limit or a filter, a reported failure and a stream that just ends raise a `ChatGPTResponsesError`, and the raw words stay as well. An Ollama model too small for that room gets what it can hold. When the dictation and a reply of the same length do not fit, nothing is sent and the raw words stay.

When a cloud provider, a local server, S1-mini or Qwen Basic Cleanup stopped a reply early, the app shows the notice "Cleanup stopped early. Your original words were used." after the text is inserted. A ChatGPT reply counts as begun after its first words, so a connection that is lost or times out after them shows the notice too. A connection error before the first words keeps the raw words without a notice. An empty or prematurely ended stream and a reported response failure are treated as cut replies and show the notice; a rejected output still keeps the raw words without a notice. After "Retry locally" on a failed dictation the notice stands in the alert that reports the result.

S1-mini and Qwen Basic Cleanup follow the same rule on this Mac. Prompt, dictation and reply share 4,096 tokens. `acceptedText` uses a reply only when the model reached its own end, also an empty S1-mini reply. A dictation that does not fit keeps its raw words.

Meeting transcripts do not go to the cleanup model. The recording path calls `cleanMeetingTranscript`, which removes engine artifacts and filler words.

### Settings

"Cleanup source" chooses the backend. The ChatGPT and OpenAI sources add a "Cleanup model" row and an account or API key row. They also add a "Thinking" row when the chosen model lists selectable efforts. The other hosted sources show their own URL or key row and a model row. "Cleanup preset" picks the instructions that travel with the transcript.

`setPostProcessorEnabled` clears the switch again when the chosen backend cannot run with the transcription model. When the on-device model is missing it clears the switch and offers "Choose Model…".

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/transcript-cleanup-client.swift` | Shared | line 62: TranscriptCleanupClient sends the transcript to the selected backend and cleans the reply |
| `native/sources/native-app/transcription-runtime.swift` | Handler | line 1780: finalizeDictationTranscript runs cleanup for a dictation and keeps the raw words when cleanup returns nil |
| `native/sources/native-app/qwen3-post-processor.swift` | Shared | line 60: Qwen3PostProcessorOutputCleaner strips model scaffolding and decides when the reply is unusable |
| `native/sources/native-app/settings-view.swift` | Handler | line 1362: dictationCleanupSettingsSection draws the switch and the cleanup rows in the "Dictation" pane |
| `native/sources/native-app/controller.swift` | Handler | line 4173: setPostProcessorEnabled checks the model and stores the switch value |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/cleanup-formatting-tests.swift` | Automated test | Checks that `TranscriptCleanupClient.cleanOutput` keeps lists, paragraphs and inline spacing |
| `native/tests/transcriber-tests/cleanup-length-stop-tests.swift` | Automated test | Checks that every provider except ChatGPT refuses a cut reply here and that the output limit grows with the dictation |
| `native/tests/transcriber-tests/chatgpt-codex-transport-tests.swift` | Automated test | Checks that a whole ChatGPT reply is used, also without its closing event, and that a cut, failed or ended stream is refused |
| `native/tests/transcriber-tests/dictation-app-formatting-tests.swift` | Automated test | Checks that a cut cleanup shows its notice after the paste |
| `native/tests/transcriber-tests/local-cleanup-stop-tests.swift` | Automated test | Checks that S1-mini and Qwen Basic Cleanup refuse a cut reply and an input that did not fit |
| `native/tests/transcriber-tests/cleanup-v2-tests.swift` | Automated test | Checks that `TranscriptCleanupClient.cleanOutput` pulls spaces before punctuation and leaves relative paths alone |

---

## 4. SOURCE METADATA

- Group: Transcript cleanup
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `transcript-cleanup/transcript-cleanup.md`
- Origin: upstream

Related references:
- [filler-words.md](filler-words.md) - Removes filler words when no cleanup reply is used
- [cleanup-prompts.md](cleanup-prompts.md) - Edits the preset that supplies the cleanup instructions
