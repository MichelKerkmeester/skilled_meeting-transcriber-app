---
title: "OpenAI API summaries"
description: "OpenAI API summaries send the meeting transcript to the OpenAI Responses API and save the returned notes."
trigger_phrases:
  - "openai api summaries"
  - "openai"
  - "openai api key"
  - "openai meeting notes"
version: 1.0.0.0
---

# OpenAI API summaries

## 1. OVERVIEW

OpenAI API summaries send the meeting transcript to the OpenAI Responses API and save the returned notes.

A user selects "OpenAI" as the "Summary provider" in Settings and enters an OpenAI API key.

---

## 2. HOW IT WORKS

A user selects "OpenAI" as the "Summary provider" and enters an API key in the "API key" row. The "Model" row lists OpenAI models. When the selected model supports reasoning effort, a "Thinking" row appears.

`OpenAIAPISettings.resolvedAPIKey` trims an environment value and the saved value. A nonblank `OPENAI_API_KEY` overrides the saved `openAIAPIKey` and a blank environment value keeps it. `MeetingSummaryClient` reads the environment in `resolvedOpenAIAPIKey`.

`MeetingSummaryClient` calls `summarizeWithOpenAI` with the template instructions and the transcript. That function sends the request to `https://api.openai.com/v1/responses`. The request uses `openAIModel`, or `gpt-6.1-sol` when the field is empty, and asks for low verbosity text. The `transcribe` command resolves the same key through `OpenAIAPISettings`.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/transcriber-core/openai-api-settings.swift` | Shared | line 7: OpenAIAPISettings resolves the API key from an environment value or the saved value |
| `native/sources/native-app/meeting-summary-client.swift` | Shared | Resolves the OpenAI key and routes the request to the Responses API |
| `native/sources/native-app/settings-view.swift` | Handler | Shows the "API key" and "Model" rows |
| `native/sources/transcriber-cli/transcribe-command.swift` | Handler | Resolves the same key in the `transcribe` command |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-summary-client-tests.swift` | Automated test | Checks the environment key precedence for OpenAI |

---

## 4. SOURCE METADATA

- Group: Summaries and templates
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `summaries-and-templates/openai-api.md`
- Origin: upstream

Related references:
- [summary-backend.md](summary-backend.md) - Meeting summary provider
- [anthropic-api.md](anthropic-api.md) - Anthropic API summaries
