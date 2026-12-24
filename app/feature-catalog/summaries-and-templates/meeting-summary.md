---
title: "Meeting notes by a model"
description: "A finished meeting recording gets markdown notes written by the selected model from the transcript."
trigger_phrases:
  - "meeting notes by a model"
  - "meeting summary"
  - "summarize a meeting"
  - "generated meeting notes"
version: 1.0.0.0
---

# Meeting notes by a model

## 1. OVERVIEW

A finished meeting recording gets markdown notes written by the selected model from the transcript.

The meeting view shows the notes under its "Notes" segment. The "Meeting summaries" section of Settings chooses the model that writes them. In this fork a long transcript can be capped before it is sent, and the notes then end with a line that says so.

---

## 2. HOW IT WORKS

When a recording stops, `MeetingSession` gathers the transcript, the participant names, the written notes and the captured screen context. It calls `summarize` with the selected note template. The transcript it passes is the one `SpeakerStopNaming` builds, so an applied name replaces a numbered label while a suggestion leaves the label generic. The saved transcript keeps its generic labels. `summaryInstructions` appends the template text to the instructions. `transcriptCap` shortens a long transcript when `meetingSummaryMaxTranscriptCharacters` holds a limit.

The model returns markdown. `notesByRetainingManualNotes` adds a written note that the model left out under a "### Written notes" heading. When the transcript was shortened, Skilled Transcriber adds a final line that begins "> Summary made from a capped transcript:" and gives the number of characters that were not sent.

Every backend says why its reply ended. A reply that stopped at the output token limit or at the end of the model's context is refused by `MeetingSummaryOutputPolicy` and is not retried, so a summary cut by a limit is never saved as a complete one. The message names what to change. A reply that a content filter or a refusal cut short is refused in the same way, with its own message. A reply that the provider broke off, which some report with HTTP 200 and half the text, is refused and tried again. A server that gives no reason counts as finished, except ChatGPT. Its reply is streamed and counts after the `response.completed` event. When that event never comes, a finished answer message with nothing after it counts as well. A stream that ends before that is an error that is tried again. The generated meeting title follows the same reasons in every backend that gives one. A title that was cut or broken off is not used, and the meeting keeps the title it has.

A failed call saves notes that begin with "## Summary failed" and include the error text. The same notes hold the raw transcript under "## Raw Transcript" and, when the user typed any, the written notes under "### Written notes". The controller stores the result as the meeting's notes.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-summary-client.swift` | Shared | line 209: MeetingSummaryClient builds the prompt and calls the chosen backend |
| `native/sources/transcriber-core/meeting-summary-output-policy.swift` | Shared | MeetingSummaryOutputPolicy refuses replies that stopped at a limit or were broken off |
| `native/sources/native-app/meeting-session.swift` | Shared | Calls the summary client when a recording finishes |
| `native/sources/native-app/speaker-stop-naming.swift` | Shared | line 21: captureThenName of `SpeakerStopNaming` builds the transcript the summary reads with the meeting's speaker names applied |
| `native/sources/native-app/controller.swift` | Handler | Saves the generated notes on the meeting record |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | Shows the notes under the "Notes" segment of a meeting |
| `native/sources/native-app/settings-view.swift` | Handler | Holds the "Meeting summaries" section that chooses the backend and model |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-summary-client-tests.swift` | Automated test | Checks prompt building, retries, failure notes and manual note retention |

---

## 4. SOURCE METADATA

- Group: Summaries and templates
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `summaries-and-templates/meeting-summary.md`
- Origin: fork-changed (summary-output-language-and-length-guard)

Related references:
- [summary-backend.md](summary-backend.md) - Chooses which service writes the notes
- [meeting-templates.md](meeting-templates.md) - Picks the note template that shapes the output
- [speaker-names-in-outputs.md](../meetings-library/speaker-names-in-outputs.md) - Where speaker names reach the notes and other outputs
