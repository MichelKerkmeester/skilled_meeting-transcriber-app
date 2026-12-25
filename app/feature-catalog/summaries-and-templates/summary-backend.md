---
title: "Meeting summary provider"
description: "The Summary provider menu chooses which service writes meeting notes and supplies the model for meeting chat."
trigger_phrases:
  - "meeting summary provider"
  - "summary provider"
  - "choose summary model"
  - "summary provider menu"
version: 1.0.0.0
---

# Meeting summary provider

## 1. OVERVIEW

The Summary provider menu chooses which service writes meeting notes and supplies the model for meeting chat.

The row sits in the "Meeting summaries" section of Settings. The menu bar offers the same list under "Meeting summary provider".

---

## 2. HOW IT WORKS

The "Summary provider" row uses the `summary_source` control. Its menu comes from `selectable`, which leaves out Claude Code when Skilled Transcriber cannot find the executable and Claude Code is not the selected backend.

The choice is stored in `meetingSummaryBackend`. The backend lookup in `MeetingSummaryBackendOption` returns ChatGPT when the value is empty or unknown. `summaryConfiguration` copies the config with another backend and model for one request without changing the saved default.

When Skilled Transcriber writes notes, `summarizeOnce` sends the request to the function for the chosen service. `MeetingTextGenerationClient` reads the same setting for meeting chat. Its `makeRequest` builds the URL and model for the HTTP services and applies the credential. `generate` routes the request through the native Gemma chat runtime, ChatGPT, Claude Code or an HTTP call.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-text-generation-client.swift` | Shared | line 82: MeetingTextGenerationClient builds and sends text requests for the selected backend |
| `native/sources/native-app/models.swift` | Shared | Declares `MeetingSummaryBackendOption` and `meetingSummaryBackend` |
| `native/sources/native-app/meeting-summary-client.swift` | Shared | Routes note generation to a function for each service |
| `native/sources/native-app/settings-view.swift` | Handler | Shows the "Summary provider" row in the "Meeting summaries" section |
| `native/sources/native-app/status-bar-controller.swift` | Handler | Shows the "Meeting summary provider" submenu |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-chat-context-budget-tests.swift` | Automated test | Checks that `makeRequest` applies the output budget for the selected backend |

---

## 4. SOURCE METADATA

- Group: Summaries and templates
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `summaries-and-templates/summary-backend.md`
- Origin: upstream

Related references:
- [meeting-summary.md](meeting-summary.md) - Writes the notes with the chosen service
- [custom-llm-endpoint.md](custom-llm-endpoint.md) - Sends the notes to a server the user runs
