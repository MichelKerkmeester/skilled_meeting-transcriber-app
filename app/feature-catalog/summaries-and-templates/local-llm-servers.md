---
title: "Ollama and LM Studio servers"
description: "The Ollama and LM Studio backends send meeting notes to a model server that the user runs."
trigger_phrases:
  - "ollama and lm studio servers"
  - "ollama url"
  - "lm studio url"
  - "local model server"
version: 1.0.0.0
---

# Ollama and LM Studio servers

## 1. OVERVIEW

The Ollama and LM Studio backends send meeting notes to a model server that the user runs.

A user meets the URL rows in the "Meeting summaries" section after choosing Ollama or LM Studio as the summary backend.

---

## 2. HOW IT WORKS

`ollamaURL` defaults to `http://localhost:11434` and `lmStudioURL` defaults to `http://localhost:1234`. The "Ollama URL" and "LM Studio URL" rows save edits into those fields.

Ollama notes go to `api/chat` on the base URL with `ollamaModel`, which defaults to `qwen3.5`. LM Studio notes go to `v1/chat/completions`, which `resolveLMStudioURL` builds from the base URL. An LM Studio call needs `lmStudioModel`. An empty value stops the request with a message that asks for a model.

An Ollama server drops the start of a prompt that is longer than its own context. `OllamaContextPolicy` therefore asks `api/show` for the size of the model, estimates the prompt and sends a `num_ctx` that holds the prompt and the reply. When even the largest size is too small, `summarize` shortens the transcript and the notes end with the line about a capped transcript. The `transcribe` command refuses instead. A dictation cleanup and a text edit ask for a generous reply. A model too small for that gets its whole context and a reply limit that ends there. A dictation keeps its raw words, and an edit is refused with that reason, only when the text itself leaves no room for a useful reply. The app cannot change the context of LM Studio, which is set where the model is loaded.

The Ollama summary request uses `ollamaSummaryTimeout` and the title request uses `ollamaTitleTimeout`. LM Studio uses `lmStudioSummaryTimeout` and `lmStudioTitleTimeout`.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/models.swift` | Shared | line 2270: ollamaURL declares the server address with its default |
| `native/sources/native-app/meeting-summary-client.swift` | Shared | Sends notes to Ollama and LM Studio and builds the LM Studio endpoint |
| `native/sources/transcriber-core/ollama-context-policy.swift` | Shared | line 11: OllamaContextPolicy reads the limits of a model and sizes the context for a request |
| `native/sources/native-app/settings-view.swift` | Handler | Shows the "Ollama URL" and "LM Studio URL" rows in the "Meeting summaries" section |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/models-tests.swift` | Automated test | Checks the default `ollamaURL` and `lmStudioURL` values and rejects invalid URLs |
| `native/tests/transcriber-tests/ollama-context-policy-tests.swift` | Automated test | Checks the size sent for short and long texts and the limit for a transcript that does not fit |
| `native/tests/transcriber-tests/meeting-summary-client-tests.swift` | Automated test | Checks how `resolveLMStudioURL` builds a chat completions path |

---

## 4. SOURCE METADATA

- Group: Summaries and templates
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `summaries-and-templates/local-llm-servers.md`
- Origin: upstream

Related references:
- [custom-llm-endpoint.md](custom-llm-endpoint.md) - Points the backend at another compatible server
- [summary-backend.md](summary-backend.md) - Chooses Ollama or LM Studio as the summary service
