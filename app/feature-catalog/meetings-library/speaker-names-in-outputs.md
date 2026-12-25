---
title: "Speaker names in exports, summaries and chat"
description: "An applied speaker name stands in for its speaker label wherever the transcript is read, while the saved transcript keeps the label."
trigger_phrases:
  - "speaker names in exports, summaries and chat"
  - "speaker names in exports"
  - "speaker names in the summary"
  - "speaker names in chat"
version: 1.0.0.0
---

# Speaker names in exports, summaries and chat

## 1. OVERVIEW

An applied speaker name stands in for its speaker label wherever the transcript is read, while the saved transcript keeps the label.

A user meets the names in the meeting view, in "Copy" and in the export menu. The same names reach the command line, the generated summary, meeting chat and the answers that cite a meeting.

---

## 2. HOW IT WORKS

### The label rule

`SpeakerNameLayer` rewrites one line at a time and changes only the label at the start of the line. Only a numbered label can take a name. A line that opens with "Speaker 1" or "Local speaker 1" is a candidate, and the label may follow a bracketed time and one space. The same words later in the line are part of what was said and stay as they are. The reserved labels never change, and they are "You", "Others", "Local speaker", "Multiple speakers" and "Unknown speaker". A mapped name that is only an identifier is not shown, so a contact whose only name is an address or a phone number reads as the speaker label. A name that holds an at sign is an address. A phone number is a name with at least one digit, no letter, and only spaces and the characters "+", "-", "(", ")" and "." besides. A name is folded onto one line and trimmed, and an empty name leaves the label.

### Where the name appears

The meeting view shows the name over the label of each transcript bubble, and the notes pane shows it in the raw transcript fallback. "Copy transcript", the Return action of the transcript, writes the named transcript when no edit is in progress. The export items "Export transcript", "Export notes" and "Export full meeting" write the named text, the PDF file renders from that same text and the automatic export writes it to its folder when a meeting is saved. `transcriber-cli meetings get` and `transcriber-cli meetings update-notes` return the transcript with the names in their JSON payload. A fresh transcription has no saved meeting, so its summary receives the text as transcribed.

The summary reads the named transcript when a meeting stops and on "Re-summarize". An import names its summary only when voice memory and automatic naming are on and a stored voice matches. A re-transcription names the transcript that its planning step hands to the summary. Meeting chat gives the model named passage text while the stored passage keeps its label. A citation popover, the previews in the sources list and the chat export show the named excerpt, and the history query tool names the meeting rows before it runs the model's SQL.

### Renames and failed reads

A name belongs to the speaker label, so an applied name from one audio route names that label on every route and the newest decision wins. The text readers ask the store for the names on each call. The meeting view keeps a copy and reads it again when a speaker or a person changes. A rename or an undo therefore reaches every surface, and the saved transcript keeps its labels. An open sources list follows those changes until it closes. When the cited excerpt no longer sits in the current transcript, a citation shows its stored text. When the first name read fails, the surface shows the plain transcript. A later failed read in the meeting view keeps the names already on screen.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/transcriber-core/speaker-name-layer.swift` | Shared | line 11: SpeakerNameLayer rewrites the speaker label at the start of a transcript line into its applied name |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | line 1276: copyContent composes the text that "Copy" puts on the clipboard |
| `native/sources/native-app/meeting-exporter.swift` | Handler | line 175: buildMarkdown resolves the names into the transcript that the Markdown file and the PDF share |
| `native/sources/native-app/meeting-markdown-auto-exporter.swift` | Handler | line 139: performExport writes the named text into the automatic export folder |
| `native/sources/native-app/speaker-name-summary-input.swift` | Shared | line 13: SpeakerNameSummaryInput reads the names per call and returns the plain transcript when the read fails |
| `native/sources/native-app/speaker-stop-naming.swift` | Shared | line 21: captureThenName names the transcript that a stopped meeting summarizes |
| `native/sources/native-app/speaker-name-chat-input.swift` | Shared | line 15: attachingNames reads the applied names for each meeting a chat turn cites |
| `native/sources/native-app/speaker-name-citation-text.swift` | Shared | line 15: displayedExcerpt shows the named excerpt only while the cited text sits in the current transcript |
| `native/sources/native-app/speaker-name-history-sql.swift` | Shared | line 14: SpeakerNameHistorySQL names the meeting rows the history query tool exposes |
| `native/sources/native-app/chat-history-sql.swift` | Handler | line 245: nameMeetingSpeakers replaces the meeting text rows before the model SQL runs |
| `native/sources/transcriber-cli/cli.swift` | Script | line 306: MeetingDetailPayload resolves the names into the transcript the command line prints |
| `native/sources/transcriber-cli/transcribe-command.swift` | Script | line 427: summaryTranscript names the summary input only when the transcription already has a saved meeting |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/speaker-name-layer-tests.swift` | Automated test | Checks that a numbered label resolves, a label inside a sentence stays, a reserved label never takes a name and a cleaned name adds no line |
| `native/tests/transcriber-tests/speaker-name-export-tests.swift` | Automated test | Checks the name in every content kind, the named line in the automatic export and no voice data in a file |
| `native/tests/transcriber-tests/speaker-name-cli-tests.swift` | Automated test | Checks the encoded payload, a suggestion held back, a reserved label and the summary seam |
| `native/tests/transcriber-tests/speaker-name-summary-input-tests.swift` | Automated test | Checks the named summary input, a failed read and the next call after a removal |
| `native/tests/transcriber-tests/speaker-name-chat-input-tests.swift` | Automated test | Checks the chat prompt text, a rename without reindexing and a suggestion kept out |
| `native/tests/transcriber-tests/speaker-name-citation-tests.swift` | Automated test | Checks the shown citation text, the stored excerpt kept for lookup and the excerpt that left the transcript |
| `native/tests/transcriber-tests/speaker-name-history-sql-tests.swift` | Automated test | Checks a rename in the history query result and the refusal to read voice tables |
| `native/tests/transcriber-tests/speaker-name-surface-tests.swift` | Automated test | Reads the view label, both exports, the command line payload and the summary input together for a rename, an undo and an address name |
| `native/tests/transcriber-tests/speaker-identifier-name-tests.swift` | Automated test | Checks that an address and a phone number are no name, that a digit of any script counts, that a phone-named label keeps its line, that a live name of an identifier never shows and that the store still returns the stored number |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/speaker-names-in-outputs.md`
- Origin: fork-added (speaker-identification)

Related references:
- [name-a-speaker.md](name-a-speaker.md) - Apply a person to a speaker label
- [transcript-view.md](transcript-view.md) - Read the transcript in the meeting view
- [../meeting-recording/speaker-labels.md](../meeting-recording/speaker-labels.md) - The labels every reader starts from
