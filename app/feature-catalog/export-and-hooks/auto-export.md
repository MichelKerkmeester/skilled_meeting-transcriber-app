---
title: "Automatic Markdown export"
description: "Automatic export writes a finished meeting to a folder the user chooses, as Markdown, PDF or both."
trigger_phrases:
  - "automatic markdown export"
  - "auto-export meetings"
  - "meeting export folder"
  - "automatic meeting export"
version: 1.0.0.0
---

# Automatic Markdown export

## 1. OVERVIEW

Automatic export writes a finished meeting to a folder the user chooses, as Markdown, PDF or both.

The user meets it in Settings, in the "Auto export" section, with the "Auto-export meetings" switch, the "Destination folder" picker, the "Content" menu and the "File format" menu. In this fork, a repeated export of the same meeting replaces its earlier export file and the export log rotates into a second file.

---

## 2. HOW IT WORKS

### Core behavior

`MeetingMarkdownAutoExporter` returns from `exportIfConfigured` at once unless `autoExportMarkdownEnabled` is on. `performExport` trims `autoExportMarkdownFolderPath`, refuses an empty path and a path that is not absolute, creates the folder and builds the Markdown with `MeetingExporter.buildMarkdown`.

`persistCompletedMeetingResultAndDispatchHook` reads the meeting's applied speaker names and hands them to the exporter. `performExport` passes them to `MeetingExporter.buildMarkdown`, so a "Transcript" or "Full Meeting" file shows an applied name on the label at the start of a line. A name that is empty or is only an address or a phone number is left out.

The exporter writes the formats that `resolvedAutoExportFileFormat` includes. The file name adds a date from the meeting `startTime` when the app can parse it, and continues with the title stem from `suggestedFilename`.

An audio file that a person imports is a finished meeting too. `persistImportedAudioMeeting` stores the names a voice match applies to the import and then starts the same export, so the file shows them too. Meetings that come from Granola or from `transcriber-cli transcribe --save-meeting` are left out.

### Repeated exports

The exporter keeps `meeting-markdown-export-index.json` beside its log. An entry records the path, the content kind, the size and the modification date. A Markdown entry also has a SHA-256 of the written text and the start of the meeting, by which the notes export script proves whose file it is, and the hashes of the versions the app wrote over. When the indexed file still matches the first four, the next export of the same meeting replaces that file. When the file changed, moved or holds another content kind, the export takes the next free name.

An export without a summary never replaces one that has it, because the library may no longer hold the earlier summary. `lacksSummary` in `MeetingExporter` recognises a failure page, the raw transcript, the empty-recording line and empty notes. Such a page gets an entry of its own, `<id>.page.md` or `<id>.page.pdf`, and the next free name. A later page replaces that page. A summary replaces the earlier summary, or the page when there is no earlier summary it may replace. This holds for the "Notes" and "Full Meeting" content.

An entry with a hash stays in the index after its file is gone. When another export gets its path, the entry is marked `retired` and that file is no longer its own to replace. An entry without a hash is dropped as before.

The automatic full pass can replace the transcript and the notes after the first export. The exporter then runs again on the new text and replaces the file under the same rule. Exports run one after the other, so an older text never lands over a newer one. A later edit, a new summary and a re-transcription a person starts do not write the file again.

### Log

Each export attempt appends a line to `meeting-markdown-export.log`. `rotateLogIfNeeded` moves the log to `meeting-markdown-export.log.1` once its size passes `maxLogBytes`.

### Settings

"Content" comes from `MeetingExportContent` with the labels "Notes", "Transcript" and "Full Meeting". "File format" comes from `MeetingAutoExportFileFormat` with the labels "Markdown", "PDF" and "Markdown and PDF".

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-markdown-auto-exporter.swift` | Shared | line 97: MeetingMarkdownAutoExporter writes each export from the speaker names it is given, keeps the index and rotates the log |
| `native/sources/native-app/controller.swift` | Handler | line 12428: persistCompletedMeetingResultAndDispatchHook starts the export after the meeting is stored and passes its applied speaker names |
| `native/sources/native-app/meeting-exporter.swift` | Handler | line 175: buildMarkdown composes the text the exporter writes and resolves the transcript through the applied speaker names |
| `native/sources/native-app/settings-view.swift` | Handler | line 3964: autoExportFolderPicker chooses and clears the destination folder |
| `native/sources/native-app/settings-definitions.swift` | Shared | Declares the auto-export switch and the content and format menus |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-markdown-auto-exporter-tests.swift` | Automated test | Covers the destination rules, the replacement of an earlier file, pages without a summary, the hashes in the index and the log rotation |

---

## 4. SOURCE METADATA

- Group: Export and hooks
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `export-and-hooks/auto-export.md`
- Origin: fork-changed (auto-export-overwrite-and-log-rotation)

Related references:
- [meeting-export.md](meeting-export.md) - Writes one meeting from its Export menu
- [meeting-hook.md](meeting-hook.md) - Runs an executable after a meeting ends
- [speaker-names-in-outputs.md](../meetings-library/speaker-names-in-outputs.md) - The full story of the applied names in exports and command output
