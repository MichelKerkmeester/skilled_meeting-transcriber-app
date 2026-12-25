---
title: "Quill rewrites selected text"
description: "Quill turns a spoken instruction into one replacement for the highlighted text or one insertion at the cursor."
trigger_phrases:
  - "quill rewrites selected text"
  - "quill rewrite"
  - "quill writing model"
  - "rewrite selected text with voice"
version: 1.0.0.0
---

# Quill rewrites selected text

## 1. OVERVIEW

Quill turns a spoken instruction into one replacement for the highlighted text or one insertion at the cursor.

The user meets it in a writing request. The app sends the spoken instruction and the highlighted text to the configured writing model. One validated result comes back for the target.

---

## 2. HOW IT WORKS

### Direct Quill hotkey

`finishQuilAudioStop` in `controller.swift` builds a `QuillAssistantRequest` and calls `respondToQuill` in `transcription-runtime.swift`. The direct path uses `QuillAssistantRequest.system` and the assistant tools. It returns `reply` or uses `replace_selection` or `insert_text` when `targetID` is present, with request and client behavior defined in `quill-assistant.swift` and `quill-assistant-client.swift`. It has no `correctiveUserPrompt` retry. `quill-assistant-tests.swift` checks the request and client paths.

### Computer Use edit_text

`ComputerUseTextEditing.prepare` calls `WritingService.generate`, which calls `transformSelectedTextForQuil`. `QuilTransformationPrompt` builds the writing request. `userPrompt` sends one JSON payload with `mode` set to `rewrite_selection` or `generate_at_cursor`, the `spoken_instruction` and, when text is highlighted, the `highlighted_text`. App context is trimmed to `maxAppContextCharacters`, which defaults to `localAppContextCharacterLimit`.

`system` tells the model to apply exactly the requested change, to keep facts and names that the instruction does not touch and to return one paste-ready result without commentary. The `audioSystem` variant states that the attached audio holds the spoken instruction.

`QuilModelPolicy` checks the request before generation. `validate` bounds the selection by `localMaximumInputCharacters` or `remoteMaximumInputCharacters`. A local model must report `supportsQuil`. `QuilTransformationOutput.validated` converts CRLF and CR to LF, trims whitespace and newlines, rejects empty output and output over 40,000 characters (`maximumOutputCharacters`), rejects the six implemented case-insensitive commentary prefixes (here are a few options, here are some options, here are several options, here is the rewritten, here's the rewritten, below is the rewritten), and rejects text only when at least two line-start Option N headings match. Other commentary and a single option list are not detected. `transformSelectedTextForQuil` retries once with `correctiveUserPrompt` only after `nonReplacementResponse`.

### Settings

`WritingService` runs this path with `quilBackend` and `quilModel`. "Quill writing model source" (`quill_source`) sets the backend and "Local Quill writing model" (`quill_local_model`) sets a local model. "Quill rewrite selected text" (`enableQuilMode`) turns Quill on. Quill's conversational turns use their own assistant prompt and tools.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/controller.swift` | Handler | `finishQuilAudioStop` builds the direct Quill assistant request |
| `native/sources/native-app/transcription-runtime.swift` | Shared | `respondToQuill` runs the direct assistant path and `transformSelectedTextForQuil` runs the Computer Use transformation with its single corrective retry |
| `native/sources/native-app/quill-assistant.swift` | Shared | `QuillAssistantRequest` defines the direct system prompt, tools and target-bound editing operations |
| `native/sources/native-app/quill-assistant-client.swift` | Shared | Sends the direct assistant request and decodes its reply or editing action |
| `native/sources/native-app/quil-transformation.swift` | Shared | line 46: QuilTransformationPrompt builds the rewrite payload and states the output contract |
| `native/sources/native-app/transcription-runtime.swift` | Shared | `transformSelectedTextForQuil` validates, generates and retries once |
| `native/sources/native-app/writing-service.swift` | Shared | `WritingService` runs the writing path with the Quill backend and model |
| `native/sources/native-app/computer-use-planner-runtime.swift` | Handler | Calls `prepare` for the `edit_text` action of a computer use run |
| `native/sources/native-app/settings-definitions.swift` | Shared | Declares the `quill_source` and `quill_local_model` controls and the `quill` toggle that sets `enableQuilMode` |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/quil-transformation-tests.swift` | Automated test | Checks `QuilTransformationPrompt`, `QuilModelPolicy` and `QuilTransformationOutput` |
| `native/tests/transcriber-tests/quill-assistant-tests.swift` | Automated test | Checks the direct assistant request, target-bound tools, client decoding and conversation |

---

## 4. SOURCE METADATA

- Group: Computer use
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `computer-use/quill-rewrite.md`
- Origin: upstream

Related references:
- [quill-assistant.md](quill-assistant.md) - Quill assistant window
- [quill-instruction-preview.md](quill-instruction-preview.md) - Quill instruction preview
