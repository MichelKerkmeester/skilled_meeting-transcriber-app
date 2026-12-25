---
title: "Summary output limit"
description: "The output token limit setting caps the tokens a summary model may write for one meeting, with No added limit as the default and no row when the backend is ChatGPT or Claude Code."
trigger_phrases:
  - "summary output limit"
  - "output token limit"
  - "summary_output_limit"
  - "limit the summary output tokens"
version: 1.0.0.0
---

# Summary output limit

## 1. OVERVIEW

The output token limit setting caps the tokens a summary model may write for one meeting. The default choice, "No added limit (default)", lets the model finish naturally while provider and model limits still apply.

The row sits under the "Output token limit" label in the "Advanced" disclosure of the "Meeting summaries" section of Settings. The section draws no such row when the backend is ChatGPT or Claude Code, because those backends manage their own output limits.

---

## 2. HOW IT WORKS

The stored config spells the key `meeting_summary_max_output_tokens`, and the property on the config is `meetingSummaryMaxOutputTokens`. The decoding runs the value through `MeetingSummaryOutputPolicy.normalizedLimit`, so a zero or negative value means no added limit.

The row uses the `summary_output_limit` control, declared with the title "Meeting summary output token limit". Its choices are "No added limit (default)" and one "N tokens" choice per preset of `MeetingSummaryOutputPolicy.presets`, plus one choice per limit already saved in the config. When a limit is set and the resolved backend is ChatGPT or Claude Code, the control declares the unavailability reason "ChatGPT and Claude Code manage their own output limits. Select an API provider to set a limit."

`MeetingSummaryClient` passes the limit to each backend request, and `MeetingSummaryOutputPolicy` refuses a reply that stopped at the limit or at the end of the model's context, so a summary cut by a limit is never saved as a complete one. The command line reads the same key.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/settings-view.swift` | Handler | line 1967: settingsControl draws the "Output token limit" row in the "Advanced" disclosure of "Meeting summaries" |
| `native/sources/native-app/settings-definitions.swift` | Shared | line 883: summary_output_limit declares the choices and the ChatGPT and Claude Code unavailability reason |
| `native/sources/native-app/models.swift` | Shared | line 2268: meetingSummaryMaxOutputTokens declares the key and its decoding |
| `native/sources/transcriber-core/meeting-summary-output-policy.swift` | Shared | line 8: MeetingSummaryOutputPolicy holds the presets, the normalization and the refusal of a cut reply |
| `native/sources/native-app/meeting-summary-client.swift` | Shared | Passes the limit to each backend request and refuses a reply that stopped early |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-summary-client-tests.swift` | Automated test | Checks the output policy limits and the refusal of a cut or broken reply |
| `native/tests/transcriber-tests/computer-use-settings-tests.swift` | Automated test | Checks that the summary_output_limit setting round trips through the stored config and stays unset for the ChatGPT and Claude Code backends |

---

## 4. SOURCE METADATA

- Group: Summaries and templates
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `summaries-and-templates/summary-output-limit.md`
- Origin: upstream

Related references:
- [meeting-summary.md](meeting-summary.md) - Meeting notes by a model
- [summary-backend.md](summary-backend.md) - Meeting summary provider
