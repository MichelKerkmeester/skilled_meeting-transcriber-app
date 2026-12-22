---
title: "Acceptance Criteria: Phase 2: dictionary-threshold-import-diagnostics"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "dictionary threshold import diagnostics acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/002-dictionary-threshold-import-diagnostics"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "fixa-lane"
    recent_action: "Closed in the fixA lane on 2026-12-18"
    next_safe_action: "Operator: install, in-app check, commit go-ahead"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-002-dictionary-threshold-import-diagnostics"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 2: dictionary-threshold-import-diagnostics

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/002-dictionary-threshold-import-diagnostics
**Level:** 2
**Status:** Closed on 2026-12-18 in the fixA lane: every row is Met, the install and the manual checks in the running app deferred to the operator
**Date:** 2026-12-05
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate` is the function in the `tasks.md` notation block. `$S`, `$T` and `$C` are the variables defined there.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the threshold popover, When the slider is dragged to its end, Then the value is 95 percent and the end label reads 95% | `grep -c '0.99' $S/TranscriberApp/DictionaryView.swift` prints 0 and test `thresholdRangeIsSeventyToNinetyFive` passes. Observed: `grep -c '0.99\|99%'` on `DictionaryView.swift` printed 0 and `thresholdRangeIsSeventyToNinetyFive` passed in `Test run with 41 tests in 4 suites passed`. The label is built from `CustomWord.thresholdRange.upperBound`. Evidence: transcriber-app/native/TranscriberNative/Sources/TranscriberApp/DictionaryView.swift:518. The slider end seen in the app waits for the operator check | Met | - |
| AC-002 | REQ-002 | Given a dictionary file whose third entry has no `word`, When it is imported, Then the message names entry 3 | Tests `decodeReportsNotJSON`, `decodeReportsWrongShape` and `decodeReportsEntryIndex` in `$T/CustomWordDictionaryTests.swift`. Observed: `decodeReportsNotJSON`, `decodeReportsWrongShape` and `decodeReportsEntryIndex` passed. The index test asserts the text `Entry 2 has a missing or invalid word.` Evidence: transcriber-app/native/TranscriberNative/Tests/TranscriberTests/CustomWordDictionaryTests.swift:123. | Met | - |
| AC-003 | REQ-003 | Given the existing codec tests, When the gate runs, Then all pass | `gate 'CustomWordDictionaryTests'` exits 0 with a `passed` line. Observed: the existing codec tests passed unchanged inside the 41 tests, `gate exit=0`. Test `decodeTreatsNullThresholdAsAbsent` shows an explicit null threshold still reads as the default 0.85, as before the patch. Evidence: transcriber-app/native/TranscriberNative/Tests/TranscriberTests/CustomWordDictionaryTests.swift:8. | Met | - |
| AC-004 | REQ-004 | Given a file with one threshold of 0.99, When it is imported, Then the message says 1 threshold was adjusted to the 70 to 95 percent range | Test `importReportsAdjustedThresholds` in `$T/DictionaryFileOperationsTests.swift`. Observed: `importReportsAdjustedThresholds` passed, the message holds `Adjusted 1 threshold to the 70% to 95% range.` and `importReportsAdjustedThresholdsInThePlural` holds `Adjusted 10 thresholds to the 70% to 95% range.` Evidence: transcriber-app/native/TranscriberNative/Tests/TranscriberTests/DictionaryFileOperationsTests.swift:72. | Met | - |
| AC-005 | REQ-005 | Given the CLI dictionary path, When the package builds, Then `TranscribeCommand.swift` compiles unchanged | `bash scripts/fork.sh build` ends with its `ok` line and the patch holds no hunk for `TranscribeCommand.swift`. Observed: `grep -c 'TranscribeCommand.swift'` on the patch printed 0 and `bash scripts/fork.sh build` ended `ok ... fork settings`. Evidence: scripts/fork.sh:104. | Met | - |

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

All five rows are `Met` on the gate and build evidence of 2026-12-05, and the fixA lane closed the one open test item on 2026-12-18: the empty-import edge case now has the test `importReportsAnEmptyDictionary` in `app/native/tests/transcriber-tests/dictionary-file-operations-tests.swift`, which asserts the message `The selected dictionary did not contain any entries.` and that the import adds nothing. The install at point A, the in-app check and the commit and push go-ahead are deferred to the operator and stay unticked in `tasks.md`
<!-- /ANCHOR:closure -->
