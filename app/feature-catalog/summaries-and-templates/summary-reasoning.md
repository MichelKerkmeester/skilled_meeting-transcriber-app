---
title: "Summary thinking level"
description: "The summary thinking setting sets the reasoning effort that ChatGPT and OpenAI receive with meeting-summary and meeting-chat requests."
trigger_phrases:
  - "summary thinking level"
  - "meeting summary thinking"
  - "summary_thinking"
  - "thinking level for meeting notes"
version: 1.0.0.0
---

# Summary thinking level

## 1. OVERVIEW

The summary thinking setting sets the reasoning effort that the ChatGPT and OpenAI backends receive with meeting-summary and meeting-chat requests.

A user meets it as the "Thinking" row of the "Meeting summaries" section in the "Meetings" pane of Settings, and in a meeting chat as the rows of the "Thinking" section on a chat model's settings page in the model menu and as a "Thinking level" menu in the chat settings inspector. The app registers three thinking sliders: Meeting summary thinking, Transcript cleanup thinking and Computer use thinking. Only the ChatGPT and OpenAI backends carry this effort, for both meeting-summary and meeting-chat requests. Chat uses session settings over chatDefault over the summary settings.

---

## 2. HOW IT WORKS

The user moves the thinking slider. The app stores the choice in `meetingSummaryReasoningEffort`. `ReasoningEffortPolicy.selectableEfforts` returns the levels that the chosen model accepts. `ReasoningEffortPolicy.resolvedEffort` keeps the stored level when the model offers it and falls back to the model default otherwise. A model that the policy does not describe sends no effort.

`MeetingSummaryClient` reads the level for a summary request. The ChatGPT path hands it to `ChatGPTResponsesClient`, which writes a `reasoning` object with an `effort` value into the request. The OpenAI path writes `reasoning` into the request body when `ReasoningEffortPolicy.apiValue` returns a value. Meeting-chat requests use `ChatRequestOverlay.config`. A chat-session `reasoningEffort` overrides the chat default, which overrides the meeting-summary value. Moving the summary slider therefore does not unconditionally change an existing or overridden chat. A new chat with the same ChatGPT model and no session or chat-default override inherits the summary level.

The "Thinking" row appears only when the backend is ChatGPT or OpenAI and the model offers at least one level. The control is a discrete slider. A stored level that the current model does not offer is read as the level that `ReasoningEffortPolicy.resolvedEffort` returns. A choice the model does not offer carries the reason "This thinking level is unavailable for the selected model.".

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/models.swift` | Shared | line 2257: meetingSummaryReasoningEffort declares the stored level and the policy that validates it |
| `native/sources/native-app/settings-definitions.swift` | Handler | Declares the `summary_thinking` setting and writes the chosen level |
| `native/sources/native-app/settings-view.swift` | Handler | Renders the "Thinking" row for the ChatGPT and OpenAI backends |
| `native/sources/native-app/meeting-summary-client.swift` | Shared | Puts the resolved effort into the OpenAI request body |
| `native/sources/native-app/chatgpt-responses-client.swift` | Shared | Puts the resolved effort into the ChatGPT request body |
| `native/sources/native-app/chat-model-picker.swift` | Handler | Offers the thinking levels again on a chat model's settings page, for that chat only |
| `native/sources/native-app/chat-model-catalog.swift` | Shared | `ChatRequestOverlay.config` applies session settings over chatDefault over the summary settings |
| `native/sources/native-app/meeting-text-generation-client.swift` | Shared | Carries the effective effort into ChatGPT and OpenAI meeting-chat requests |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/models-tests.swift` | Automated test | Checks the effort each model reports and the fallback to the model default |
| `native/tests/transcriber-tests/meeting-chat-client-tests.swift` | Automated test | Checks that a chat request and its retry keep the selected effort |

---

## 4. SOURCE METADATA

- Group: Summaries and templates
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `summaries-and-templates/summary-reasoning.md`
- Origin: upstream

Related references:
- [meeting-summary.md](meeting-summary.md) - Meeting notes by a model
- [summary-backend.md](summary-backend.md) - Meeting summary provider
