---
title: "Acceptance Criteria: Phase 7: auto-export-overwrite-log-rotation"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "auto export overwrite log rotation acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/007-auto-export-overwrite-log-rotation"
    last_updated_at: "2026-12-05T11:11:24Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the acceptance criteria for this packet"
    next_safe_action: "Meet, waive or supersede the open criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-007-auto-export-overwrite-log-rotation"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 7: auto-export-overwrite-log-rotation

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/007-auto-export-overwrite-log-rotation
**Level:** 2
**Status:** Closed on 2026-12-18 in the recC lane, manual check in the running app deferred to the operator
**Date:** 2026-12-18
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate` is the function in the `tasks.md` notation block. `$S`, `$T` and `$C` are the variables defined there.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given a meeting exported once, When it is exported again with changed notes, Then the folder holds 1 Markdown file with the new notes | Test `secondExportOfSameMeetingReplacesFile` in `$T/MeetingMarkdownAutoExporterTests.swift` | Met | - |
| AC-002 | REQ-002 | Given two meetings with the same title and date, When both are exported, Then the folder holds 2 files | Test `differentMeetingsNeverOverwrite` and the two upstream collision tests, which T008 rewrites on purpose to assert the fork's rule | Met | - |
| AC-003 | REQ-003 | Given one meeting, When it is exported once, Then the file bytes equal `MeetingExporter.buildMarkdown` output | The existing content tests in `MeetingMarkdownAutoExporterTests` pass and the patch holds no hunk for `MeetingExporter.swift` | Met | - |
| AC-004 | REQ-004 | Given an index entry whose file was moved away, When the meeting is exported again, Then a new file is written and the index points to it | Tests `movedFileFallsBackToNewFile` and `unreadableIndexIsTreatedAsEmpty` | Met | - |
| AC-005 | REQ-005 | Given an export log of 1,048,577 bytes, When one line is written, Then `.log.1` holds the old bytes and the log holds one line | Test `exportLogRotatesPastOneMegabyte` | Met | - |
| AC-006 | REQ-006 | Given one export, When the index is read, Then it is a JSON object with one key of the form `<id>.<ext>` and an entry of path, kind, size and modified | Test `indexRecordsIDAndPathOnly` | Met | - |
| AC-007 | REQ-007 | Given the saved patch, When the test file and the fork README are searched, Then the old display name is gone and the README row names the divergence | `grep -c 'repeated exports do not overwrite' app/muesli-native/tests/muesli-tests/meeting-markdown-auto-exporter-tests.swift` prints 0 (observed 2026-12-18) and `app/fork/README.md:58` holds the `0009` feature row that reads `diverges from upstream on purpose`. The patch row was retired with the patch workflow by `014-fork-model-switch` and the feature survives at `app/fork/features.tsv:10` | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met` or `Unmet`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation:
the point of a waiver is that someone recorded the reasoning, so an unbacked
waiver is treated as an unmet criterion rather than as a pass.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Closed on 2026-12-18 in the recC lane. Every criterion AC-001 to AC-007 is Met in the tree: `gate 'MeetingMarkdownAutoExporterTests'` printed `Test run with 31 tests in 1 suite passed` at hand-back, 57 tests in the suite after the review fixes, the whole list printed 487 then 513 tests in 19 suites passed and the build printed its `ok` line. At HEAD the suite sits at `app/muesli-native/tests/muesli-tests/meeting-markdown-auto-exporter-tests.swift` with 57 `@Test` cases and is listed at `scripts/fork.sh:113` and `app/scripts/ci_unsharded_test_suites.txt:28`. Install point B, the user check of resuming one meeting and the original push remain operator items and are listed in `implementation-summary.md`, the patch file was retired by `014-fork-model-switch` (`app/fork/README.md:20`).
<!-- /ANCHOR:closure -->
