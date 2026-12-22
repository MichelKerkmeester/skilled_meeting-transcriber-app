---
title: "Implementation Plan: Phase 7: auto-export-overwrite-log-rotation"
description: "Give the exporter a small index of what it wrote for each meeting and let a second export replace that file."
trigger_phrases:
  - "auto export overwrite log rotation plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 7: auto-export-overwrite-log-rotation

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6 toolchain on macOS, SwiftPM package `transcriber-app/native/TranscriberNative`, bash for `scripts/fork.sh` |
| **Framework** | Foundation `FileManager`, POSIX `open` with `O_EXCL` as today |
| **Storage** | `meeting-markdown-export-index.json` and `meeting-markdown-export.log.1` in the Skilled Transcriber support directory, beside the existing log |
| **Testing** | Swift Testing suites in `TranscriberTests`, run with `swift test --filter 'MeetingMarkdownAutoExporterTests'` |

### Overview
Give the exporter a small index of what it wrote for each meeting and let a second export replace that file. Keep the no-overwrite rule for everything the index does not name. Rotate the export log at one megabyte with a private helper.

### Patch
- **File**: `transcriber-app/fork/patches/0009-auto-export-overwrite-and-log-rotation.patch`
- **Size estimate**: M, about 70 source lines and 60 test lines in 1 source file
- **Applies after**: every patch with a lower number. It is saved in the authoring clone on top of them.
- **Patch 0001**: Not applicable. This phase touches neither `TranscriberController.swift` nor `Models.swift`.

### Unknowns
- Whether a resumed meeting reaches the exporter twice. INFERRED from `TranscriberController.swift:10048-10066`. The first Setup test settles it.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] `ls transcriber-app/fork/patches | wc -l` prints 8, so every earlier patch is saved
- [ ] The anchor checks in `tasks.md` Phase 1 print the lines this plan quotes
- [ ] `git status --short -- transcriber-app scripts/fork.sh` shows only changes that earlier phases of this packet made

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `gate 'MeetingMarkdownAutoExporterTests'` exits 0 and its last lines say `passed`
- [ ] `bash scripts/fork.sh build` ends with a line that starts with `ok` and names `fork settings`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Write-through index

### Key Components
- **Export index**: Maps `<meeting id>.<ext>` to the last path. Without it the exporter cannot tell its own earlier file from another meeting's file of the same name.
- **`writeMarkdown` and `writeReservedFile`**: Check the index first, then fall back to the collision rule.
- **`rotateLogIfNeeded`**: A private helper in this file, the same shape as the one phase 001 adds to the hook runner.

### Data Flow
`performExport` reads the index, asks it for this meeting's earlier path per format, replaces that file or reserves a new one, records the path and writes the index back. `writeLog` checks the log size before each append.
### Design Contract

Added by the final review of 2026-12-05, so the implementation needs no guesswork. The names and the wording below are binding.

- **Deliberate divergence, two upstream tests rewritten on purpose.** `collisionAppendsSuffix` (`MeetingMarkdownAutoExporterTests.swift:109-125`) exports one meeting twice and expects a second file with the suffix `-2`. `concurrentExportsReserveDistinctDestinations` (lines 127 to 152) exports one meeting 8 times at once and expects 8 names. Both contradict the overwrite rule, which the operator kept on 2026-12-05. Both are rewritten to assert the fork's rule, through a new `id` parameter on the test helper `makeMeeting`:
  - `collisionAppendsSuffix` keeps its function name and gets the display name `repeated exports of one meeting replace its file, another meeting appends numeric suffix`. It exports meeting id 1 twice, the second time with changed notes, and expects one file that holds the second notes. It then exports meeting id 2 with the same title and start time and expects a second file whose name ends in `-2`.
  - `concurrentExportsReserveDistinctDestinations` exports 8 meetings with 8 ids and the same title and start time at once and expects 8 distinct names. It then exports the first of those ids 8 times at once and expects the folder to still hold 8 files.
- **Serial access.** Eight exports can run at once. The index load, the choice between replace and reserve, the write and the index save for one export all run inside one private serial queue, `indexQueue`. Without it two exports of one meeting race on the index file.
- **Index.** A JSON object at `meeting-markdown-export-index.json` in the support folder. A key has the form `<meeting id>.<ext>` and the value is an entry with the absolute path of the file last written, the content kind and the size and modification time read back from that file. An older value that is a bare path string decodes with no kind and is never replaced. It is saved with an atomic write. An unreadable index counts as empty and writes one log line.
- **Replace rule.** When the index maps the key to a regular file in the current export folder whose kind, size and modification time match the entry, the new bytes replace that file with `replaceItemAt` and the path stays. The match is checked again right before the swap. In every other case the export reserves a new name by today's collision rule and records it. No export replaces a file the index does not map to its own meeting id.
- **Log rotation.** `private func rotateLogIfNeeded()` is called inside the `logQueue.async` block of `writeLog`, before the file is created or opened. Above 1,048,576 bytes it moves the log to a temporary name and swaps that over `meeting-markdown-export.log.1` with `rename(2)`, so the older generation is never removed first. It never throws, and a failed rotation puts the log back and writes one failure line.
- **Tests.**
  - `secondExportOfSameMeetingReplacesFile`: one meeting exported twice with changed notes leaves one Markdown file with the second notes.
  - `differentMeetingsNeverOverwrite`: meeting A is exported, meeting B with the same title and start time is exported, then A is exported again with changed notes. The folder holds two files, A's file holds the new notes and B's file is unchanged.
  - `movedFileFallsBackToNewFile`: after the first file is moved away, the second export writes a new file and the index points to it.
  - `unreadableIndexIsTreatedAsEmpty`: an index file that holds `not json` does not stop the export.
  - `indexRecordsIDAndPathOnly`: after one export the index is an object with one key of the form `<id>.md` and an entry that holds path, kind, size and modified and no title or meeting text.
  - `exportLogRotatesPastOneMegabyte`: write 1,048,577 bytes to `exporter.logURL`, call `exporter.recordMeetingLookupFailure(meetingID: 1, error: nil)` and then `exporter.waitForPendingLogWrites()`. The file `.log.1` holds 1,048,577 bytes and the log holds one line.

<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `MeetingMarkdownAutoExporter.performExport` | Producer of export files | update | Test `secondExportOfSameMeetingReplacesFile` |
| `MeetingMarkdownAutoExporter.writeLog` | Producer of the export log | update | Test `exportLogRotatesPastOneMegabyte` |
| `scripts/export_notes.py` | Consumer that moves a notes export into its folder | unchanged | File names and content of a first export do not change |
| `MeetingHookRunner.writeLog` | Same-class producer of an unbounded log | fixed in phase 001 | Phase 001 test `logRotatesPastOneMegabyte` |
| `TranscriptCleanupDebugLogger.rotateIfNeeded` | Existing private rotation helper | unchanged | It deletes the log, which loses the last lines, so it is not reused |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup rebuilds the authoring clone and adds a failing test that exports one meeting twice with `MeetingMarkdownAutoExporter.performExport`. Implementation edits `MeetingMarkdownAutoExporter.swift` and saves patch 0009. Verification runs `MeetingMarkdownAutoExporterTests` and `bash scripts/fork.sh build`, then install point B. The phase ends with a commit and push on the operator's go-ahead.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The one command is `gate 'MeetingMarkdownAutoExporterTests'`. It must exit 0 and end with a `passed` line. `gate` is defined in the `tasks.md` notation block and runs the same sync and `swift test` call as `run_tests` in `scripts/fork.sh`.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Replace, cross-meeting safety, moved file, bad index, index shape and rotation in `MeetingMarkdownAutoExporterTests` | Swift Testing with a temporary folder |
| Integration | None beyond the exporter's own file system tests | N/A |
| Manual | Record, stop, resume and stop one meeting after install point B | Skilled Transcriber and the export folder |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Swift toolchain and `swift test` | External | Green | No test can run and the phase stops |
| Network access to `github.com/the upstream project` for the authoring clone | External | Green | The patch cannot be saved with upstream blob ids |
| "Apple Development" signing identity for `fork.sh build` | Internal | Green | The build refuses with exit 2 |
| Skilled Transcriber closed for `fork.sh install` | Internal | Operator step | The install refuses with exit 2 and the user-visible check waits |

<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: An export replaces a file that belongs to another meeting, or the filing hook stops finding the notes export.
- **Procedure**: Run `git apply --directory=transcriber-app --reverse transcriber-app/fork/patches/0009-auto-export-overwrite-and-log-rotation.patch`, delete that patch file, remove this phase's entries from the test filter list in `scripts/fork.sh` and its row in `transcriber-app/fork/README.md`. Then run `bash scripts/fork.sh build`. If the patch was already installed, the operator quits Skilled Transcriber and the session runs the undo line that `fork.sh install` printed, which restores the dated app backup from `~/Library/Application Support/transcriber-fork/backups/` and the dated config backup. A fresh `bash scripts/fork.sh install` of the rebuilt app is the other route. After the rollback, delete `meeting-markdown-export-index.json` from the support directory with Skilled Transcriber closed. The upstream exporter ignores it, so leaving it is harmless.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Phase 006 for patch order | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Install point B and phase 008 |
<!-- /ANCHOR:phase-deps -->

---
