---
title: "Summary output language"
description: "The meeting summary output language key adds one sentence to the template prompt so the model writes the notes in the chosen language."
trigger_phrases:
  - "summary output language"
  - "meeting summary language"
  - "meeting_summary_output_language"
  - "write meeting notes in another language"
version: 1.0.0.0
---

# Summary output language

## 1. OVERVIEW

The meeting summary output language key adds one sentence to the template prompt so the model writes the notes in the chosen language.

In this fork the `meeting_summary_output_language` key sets that language for every meeting summary. A user sets it in `config.json` in the support folder.

---

## 2. HOW IT WORKS

`ConfigStore` reads `AppConfig` from `config.json` in the support folder, where the key is spelled `meeting_summary_output_language`. The property on the config is `meetingSummaryOutputLanguage`. An empty value is the default and changes nothing.

The `summarize` function of `MeetingSummaryClient` passes the value to `templateSnapshot`. The function keeps the first 40 characters and trims them. It returns the template unchanged when nothing remains. Otherwise it copies the template and appends a sentence that starts with "Write the notes in" and ends with the language and a period.

For a prompt-only template, `summaryInstructions` ends with "Follow this note template exactly:" and the template prompt, including any language sentence. For a structured template, `MeetingTemplateSkeleton.instructionBlock` appends "Use this output skeleton exactly…", "Model placeholders:" and "Output skeleton:" after that prompt and language sentence. The text goes in as written, so the user names the language themselves.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-summary-client.swift` | Shared | line 250: templateSnapshot appends the language sentence to the template prompt |
| `native/sources/native-app/models.swift` | Shared | line 2292: meetingSummaryOutputLanguage declares the key and its decoding |
| `native/sources/native-app/config-store.swift` | Shared | Reads and writes `config.json` |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-summary-client-tests.swift` | Automated test | Checks the appended sentence, the trimming and the cut at forty characters |
| `native/tests/transcriber-tests/models-tests.swift` | Automated test | Checks that the key round trips through the stored config |

---

## 4. SOURCE METADATA

- Group: Summaries and templates
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `summaries-and-templates/summary-output-language.md`
- Origin: fork-added (summary-output-language-and-length-guard)

Related references:
- [summary-transcript-cap.md](summary-transcript-cap.md) - Transcript length guard
- [meeting-summary.md](meeting-summary.md) - Meeting notes by a model
