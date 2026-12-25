---
title: "Export a meeting"
description: "The Export menu on a meeting writes its notes, transcript or full record to a Markdown or PDF file."
trigger_phrases:
  - "export a meeting"
  - "export meeting notes"
  - "export meeting transcript"
  - "export full meeting"
version: 1.0.0.0
---

# Export a meeting

## 1. OVERVIEW

The Export menu on a meeting writes its notes, transcript or full record to a Markdown or PDF file.

"Export" sits in the Command-K panel of an open meeting, with Command-E. Its page offers the current document under a "Notes" or "Transcript" header as "Export notes as PDF" and "Export notes as Markdown" or "Export transcript as PDF" and "Export transcript as Markdown", plus "Export full meeting as PDF" and "Export full meeting as Markdown" under a "Full meeting" header. It is disabled while the transcript is being edited. The Meetings page also offers Export for the selected meeting from its page actions and its action panel.

---

## 2. HOW IT WORKS

### Core behavior

`MeetingExporter.export` builds the Markdown with `buildMarkdown` and opens a save panel named after the meeting. `suggestedFilename` keeps the alphanumeric parts of the title in lowercase and adds `-notes`, `-transcript` or nothing. For a note-only meeting or a Granola import the notes item exports the notes the meeting view displays, through `notesExportOverride`.

### Speaker names

The meeting view passes the applied speaker names to the export. `buildMarkdown` runs the stored transcript through `SpeakerNameLayer.resolve`, so a label such as "Speaker 2" at the start of a line shows the applied name. A name that is empty or is only an address or a phone number is left out. The stored transcript keeps its numbered labels.

Notes that a person typed into the transcript of a meeting without a summary export with the applied names. When their copy of the transcript is older or cut, the whole transcript follows them.

### Formats

The format is chosen on the Export page, where each content has a row for PDF and one for Markdown, and the save panel opens with that format. Markdown writes a `.md` file. PDF renders the Markdown through `buildAttributedString` and `writePDF`. Both paths open the finished file, and both report "Export Failed" when the write fails.

### File header

The header of the file holds the title, the date, the duration and the word count, and it adds the template name when the meeting has one. A Granola import shows "Created in Granola" and "Source: Imported from Granola" in place of the date and the duration. `MeetingExportBranding` appends a logo footer to the Markdown and stamps the same footer on each PDF page.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-exporter.swift` | Handler | line 88: MeetingExporter builds the Markdown, resolves each transcript block through the applied speaker names, presents the save panel and writes the file |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | line 2107: exportPage offers the current document and the full meeting as PDF and Markdown before the save panel opens |
| `native/sources/native-app/meeting-export-branding.swift` | Shared | line 12: MeetingExportBranding adds the logo footer to Markdown and PDF output |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-exporter-tests.swift` | Automated test | Checks the metadata header, the notes and transcript Markdown and the branded PDF pages |

---

## 4. SOURCE METADATA

- Group: Export and hooks
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `export-and-hooks/meeting-export.md`
- Origin: fork-changed (speaker-identification)

Related references:
- [auto-export.md](auto-export.md) - Writes a finished meeting to a folder without a save panel
- [meeting-hook.md](meeting-hook.md) - Runs an executable after a meeting ends
- [speaker-names-in-outputs.md](../meetings-library/speaker-names-in-outputs.md) - The full story of the applied names in exports and command output
