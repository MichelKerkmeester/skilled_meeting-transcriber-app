---
title: "Acceptance Criteria: Phase 4: template-transfer-snapshot-fallback"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "template transfer snapshot fallback acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/004-template-transfer-snapshot-fallback"
    last_updated_at: "2026-12-18T00:00:00Z"
    last_updated_by: "worker"
    recent_action: "Closed the acceptance criteria in the recA lane"
    next_safe_action: "Operator runs the deferred manual checks in the running app"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-004-template-transfer-snapshot-fallback"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 4: template-transfer-snapshot-fallback

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/004-template-transfer-snapshot-fallback
**Level:** 2
**Status:** Closed on 2026-12-18 in the recA lane, manual checks in the running app deferred to the operator
**Date:** 2026-12-05
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate` is the function in the `tasks.md` notation block. `$S`, `$T` and `$C` are the variables defined there.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given two custom templates, When they are exported, Then the file is a JSON array of 2 objects without `id` | Test `encodeWritesPortableArrayWithoutIDs` in `$T/CustomMeetingTemplateCodecTests.swift` (Observed 2026-12-05: test passed in the 20-test run, and a mutant that writes the id failed it and `exportTemplatesWritesFile`) | Met | - |
| AC-002 | REQ-002 | Given an exported file, When it is decoded, Then names, prompts and icons equal the originals | Tests `roundTripKeepsNamePromptIcon` and `decodeAcceptsConfigShape` (Observed 2026-12-05: both tests passed, and a mutant that ignores the config shape failed `decodeAcceptsConfigShape`) | Met | - |
| AC-003 | REQ-003 | Given one existing template and a file with that template changed plus one new template, When the file is imported, Then the counts are 1 new and 1 updated and the existing id is unchanged | Test `mergeAddsUpdatesAndSkips` in `$T/CustomMeetingTemplateCodecTests.swift` (Observed 2026-12-05: test passed, a mutant that gives an updated template a fresh id failed it and `importTemplatesReportsCounts`) | Met | - |
| AC-004 | REQ-004 | Given the templates manager, When Import finishes, Then an alert states the new, updated and skipped counts | Test `importTemplatesReportsCounts` in `$T/MeetingTemplateFileOperationsTests.swift` (Observed 2026-12-05: test passed with `Imported 1 new, updated 1, skipped 0 templates.`. The manual check in the running app is deferred to the operator) | Met | - |
| AC-005 | REQ-005 | Given a meeting with a stored id and prompt and no stored name, whose template was deleted, When the snapshot is taken, Then its prompt is the stored prompt | Test `storedPromptSurvivesMissingName` in `$T/MeetingTemplatesDefaultFallbackTests.swift` (Observed 2026-12-05: test passed, and a mutant with the branch removed failed it) | Met | - |
| AC-006 | REQ-006 | Given the existing default fallback tests, When the gate runs, Then all pass | `gate 'MeetingTemplatesDefaultFallbackTests'` exits 0 with a `passed` line (Observed 2026-12-05: the 8 existing tests passed unchanged inside the 9-test suite) | Met | - |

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

All six criteria are Met on 2026-12-05 as recorded in the rows. Closed on 2026-12-18 in the recA lane: the codec, the controller operations, the snapshot fallback and the tests are present at HEAD, the bare-array export gave way to the version 2 envelope of packet 083, and packet 076 retired the patch file and install point B. Manual checks in the running app are deferred to the operator.
<!-- /ANCHOR:closure -->
