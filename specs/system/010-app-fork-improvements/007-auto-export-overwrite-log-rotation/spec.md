---
title: "Feature Specification: Phase 7: auto-export-overwrite-log-rotation"
description: "The auto exporter never overwrites, so a meeting exported twice leaves two files, and its log grows without bound."
trigger_phrases:
  - "auto export overwrite log rotation"
  - "phase 7 auto export overwrite log rotation"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 7: auto-export-overwrite-log-rotation

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P2 |
| **Status** | Done: closed on 2026-12-18 in the recC lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-05 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 7 of 10 |
| **Predecessor** | 006-summary-language-length-guard |
| **Successor** | 008-speaker-labels-diarization-signal |
| **Handoff Criteria** | `transcriber-app/fork/patches/0009-auto-export-overwrite-and-log-rotation.patch` is saved and applied to the tree, the gate filter `MeetingMarkdownAutoExporterTests` passes and `bash scripts/fork.sh build` ends with its `ok` line |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 7** of the Skilled Transcriber app fork improvements specification. It covers research items 15 and 5 (auto-export log half) and ships as one fork patch.

**Scope Boundary**: `MeetingMarkdownAutoExporter.swift` and its test file. `MeetingExporter.swift`, which builds the Markdown, stays untouched.

**Dependencies**:
- Phase 006 only for patch order

**Deliverables**:
- Patch file `transcriber-app/fork/patches/0009-auto-export-overwrite-and-log-rotation.patch`, saved with `git diff --full-index` on top of every earlier patch
- Test filter `MeetingMarkdownAutoExporterTests` added to the gate in `scripts/fork.sh`
- Patch row in `transcriber-app/fork/README.md` section 2

**Patch decision for files shared with patch 0001**: Not applicable. This phase touches neither `TranscriberController.swift` nor `Models.swift`.

**Upstream overlap**: None of #638, #642, #644, #648, #611, #413 or #526. The research says the overwrite change interacts with #619. The overwrite rule itself is a deliberate divergence from upstream, recorded under Deliberate Divergence From Upstream below.

**Repin conflict risk**: Low for the source file, medium for the test file. `MeetingMarkdownAutoExporter.swift` is absent from the file lists of #642, #644 and #648 as read on 2026-12-05. `MeetingExporter.swift` is in #648 and this patch does not touch it. The patch rewrites the two upstream tests `collisionAppendsSuffix` and `concurrentExportsReserveDistinctDestinations` in `$T/MeetingMarkdownAutoExporterTests.swift`, so any upstream edit to those two tests conflicts at a repin. Keep the fork's version of both tests then.

**User-visible check after install**: Record a short meeting, stop it, resume the same finished meeting and stop again. The export folder holds one notes file for that meeting, with the content of the second stop. This only shows when the filing hook has not yet moved the first file.

**Worth patching**: Yes, by the operator's decision of 2026-12-05: the operator resumes finished meetings. The filing hook moves each notes export out of the export folder, so the replace rule acts while the first file is still there and the fallback writes a new file otherwise. The log rotation half is worth it too.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
`writeMarkdown` and `writeReservedFile` reserve a new path with `O_EXCL` and append `-2`, `-3` and so on when the name exists (`MeetingMarkdownAutoExporter.swift:107-134,155-180`). The exporter runs each time a meeting result is persisted (`TranscriberController.swift:10063-10066`), and that call takes an `existingMeetingID` for a resumed meeting (`TranscriberController.swift:10048-10050`), so the same meeting can be exported twice into two files. The export log `meeting-markdown-export.log` is appended forever (`MeetingMarkdownAutoExporter.swift:247-267`).

### Purpose
A meeting has one export file per format in the export folder, and the export log stays under a fixed size.

### Research Claims Checked
- Item 15, confirmed in the code and INFERRED for the trigger. Lines 113-131 never overwrite. That a resumed meeting reaches the exporter a second time is read from the `existingMeetingID` parameter and was not run. A test that persists the same meeting id twice and counts the files would confirm it, and Setup adds that test first.
- The research cites lines 113-131, which cover the Markdown path. The PDF path at lines 155-180 has the same rule and must change with it.
- Item 5 names the hook log and says the auto-exporter log has the same defect. Confirmed: `writeLog` at lines 247-267 only appends.
- A re-summarize does not export again: `rg -n 'exportIfConfigured' Sources` finds one call, at `TranscriberController.swift:10066`. So an edited summary leaves the first export stale. That is a separate gap and out of scope.

### Deliberate Divergence From Upstream
Upstream never overwrites an export. Its test `collisionAppendsSuffix` carries the display name `repeated exports do not overwrite, append numeric suffix` and exports one meeting twice into two files. Its test `concurrentExportsReserveDistinctDestinations` exports one meeting 8 times into 8 files. This fork replaces the earlier export of the same meeting id instead.

- **Reason.** The operator resumes finished meetings (decision of 2026-12-05). Each resume exports the meeting again, and under upstream's rule that leaves a numbered copy with stale notes beside the current one.
- **Tests.** The patch rewrites both upstream tests on purpose, in `$T/MeetingMarkdownAutoExporterTests.swift`, so they assert the fork's rule: a repeated export of one meeting replaces its file, and only a different meeting with the same name gets a numeric suffix. `collisionAppendsSuffix` also gets a new display name, because the old one states the rule this fork reverses.
- **What stays as upstream ships it.** A file the index does not map to the same meeting id is never replaced, and the bytes of a first export do not change.
- **Where it is named.** The fork README row for patch 0009 holds the words `diverges from upstream`.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ grep -c O_EXCL transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingMarkdownAutoExporter.swift
2
$ grep -n 'exportIfConfigured(meeting' transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift | cut -d: -f1
10066
$ grep -c rotat transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingMarkdownAutoExporter.swift
0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Keep an index file in the support directory that maps a meeting id and file extension to the path last written for it, the kind of content and the size and modification time of that file
- On export, replace the indexed file atomically only when it still has the recorded kind, size and modification time, checked again right before the swap, otherwise write a new file by today's rule and record it. A replace that fails keeps the old index entry and writes a new numbered file
- Apply the same rule to the PDF path, which renders to a hidden temporary file in the export folder and moves into place instead of being read into memory
- Rotate `meeting-markdown-export.log` to `.log.1` when it passes 1,048,576 bytes, through a temporary name, so a failed rotation keeps the older generation and the log and logs one line

### Out of Scope
- A marker inside the exported Markdown - the operator's filing script reads these files and their content must not change
- Export on re-summarize - a separate gap that nothing in the request names
- Finding a file the filing hook moved - the hook owns that file after the move
- A shared log helper for the hook runner and the exporter - each patch must apply without the other, so each file keeps a private helper

### Files to Change

Source paths are relative to the system folder. `$S` is `transcriber-app/native/TranscriberNative/Sources` and `$T` is `transcriber-app/native/TranscriberNative/Tests/TranscriberTests`. Line ranges are those of the pinned tree at `v0.8.6` with patches 0001 and 0002 applied.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `$S/TranscriberApp/MeetingMarkdownAutoExporter.swift` | Modify | Lines 54-103 index read and write, 107-134 and 155-180 replace rule, 247-267 log rotation |
| `$T/MeetingMarkdownAutoExporterTests.swift` | Modify | Tests for replace, no cross-meeting overwrite, moved file, bad index and rotation. Two upstream tests rewritten on purpose |
| `scripts/fork.sh` | Modify | `MeetingMarkdownAutoExporterTests` added to the test filter list |
| `transcriber-app/fork/README.md` | Modify | Patch row and patch count |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | A second export of the same meeting id and format replaces the file the first export wrote, when that file still exists. The folder holds one file for it. |
| REQ-002 | Two different meetings with the same date and title still get two files. No export ever overwrites a file the index does not map to that meeting id. |
| REQ-003 | The exported Markdown and PDF bytes are unchanged by this phase for a first export. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-004 | When the indexed file is gone, was edited, was replaced by another file or has another kind of content than the new export, the export writes a new file by the collision rule and records it. An index entry without a kind, as older versions wrote, is never replaced. When the index file is unreadable, it is treated as empty and one log line says so. |
| REQ-005 | Before a log write, a `meeting-markdown-export.log` larger than 1,048,576 bytes is moved to `meeting-markdown-export.log.1` and the write goes to a fresh file. |
| REQ-006 | The index holds meeting ids, file paths, the content kind and a size and modification time per file, and no title or meeting text. It lives at `meeting-markdown-export-index.json` in the support directory and is written atomically. |
| REQ-007 | The upstream tests `collisionAppendsSuffix` and `concurrentExportsReserveDistinctDestinations` are rewritten to assert the fork's rule, the old display name `repeated exports do not overwrite, append numeric suffix` is gone and the fork README row for patch 0009 names the divergence from upstream. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `gate 'MeetingMarkdownAutoExporterTests'` exits 0 and ends with a `passed` line.
- **SC-002**: After install point B a resumed and stopped meeting leaves one export file, when the hook has not moved the first.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | The filing hook moves notes exports out of the export folder | The replace rule rarely finds its file | Accepted and stated. The fallback writes a new file, exactly as today |
| Risk | Replacing a file the operator edited by hand in the export folder | Low | Only a path the index maps to the same meeting id, with the recorded kind, size and modification time, is replaced, and the check runs again right before the swap. An edit that restores size and modification time, and the microseconds between the last check and the swap, stay open. The export log names every replaced path |
| Risk | Two exports of one meeting run at the same time | Low | The index is read and written on one private serial queue |
| Risk | Repin conflict in `$T/MeetingMarkdownAutoExporterTests.swift` at the two rewritten upstream tests, `collisionAppendsSuffix` and `concurrentExportsReserveDistinctDestinations` (lines 109 to 152 at the pin) | Med | Keep the fork's version of both tests. If upstream changed the exporter's collision rule itself, read that change before the patch is saved again |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: One small JSON read and write per export. No timing budget is needed for a path that runs once per meeting.

### Security
- **NFR-S01**: The index holds ids, paths, the content kind and a file fingerprint. It holds no title text beyond what the file name already shows and no meeting content.

### Reliability
- **NFR-R01**: An index that cannot be read or written never blocks an export. The export falls back to today's rule.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: No index file yet: the first export creates it.
- Maximum input: An index with 10,000 entries is read once per export. One export checks at most 16 other entries on disk and drops those whose file is gone, so a large index is pruned over several exports and never statted in full.
- Failure path: The destination folder changed between two exports: the indexed path is in the old folder, so the old file is left alone and the new folder gets a new file, as before this phase. A replace also needs a plain file, not a link, the same kind of content (notes, transcript or full meeting, read from the index and never from the file name) and the recorded size and modification time. A failed replace is logged with both paths, the old index entry stays and the export goes to a new numbered file.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 8/25 | 1 source file, about 130 lines with tests |
| Risk | 8/25 | Replaces a file on disk where today nothing is ever overwritten |
| Research | 6/20 | Trigger inferred, PDF path and re-summarize gap found by reading |
| **Total** | **22/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Answered on 2026-12-05: the operator resumes finished meetings, so the overwrite half stays.
- Should an export after re-summarize exist at all? Out of scope, recorded for the operator.
- Answered on 2026-12-05: the overwrite half stays as a deliberate divergence from upstream. The patch rewrites the two upstream tests on purpose and the decision gate in `tasks.md` is cleared.
<!-- /ANCHOR:questions -->

---
