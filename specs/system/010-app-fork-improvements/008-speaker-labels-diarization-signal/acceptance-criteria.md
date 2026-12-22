---
title: "Acceptance Criteria: Phase 8: speaker-labels-diarization-signal"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "speaker labels diarization signal acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/008-speaker-labels-diarization-signal"
    last_updated_at: "2026-12-18T00:00:00Z"
    last_updated_by: "worker"
    recent_action: "Closed the acceptance criteria in the recA lane"
    next_safe_action: "Operator runs the deferred manual checks in the running app"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-008-speaker-labels-diarization-signal"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 8: speaker-labels-diarization-signal

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/008-speaker-labels-diarization-signal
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
| AC-001 | REQ-001 | Given the session source, When it is searched, Then no `try? await transcriptionCoordinator.diarizeSystemAudio` remains | `grep -c 'try? await transcriptionCoordinator.diarizeSystemAudio' $S/TranscriberApp/MeetingSession.swift` prints 0 | Met | - |
| AC-002 | REQ-002 | Given a diarization error, When `systemDiarizationErrorText` is called, Then it returns the privacy-safe description, and nil for no error. The field reaches disk only with the diagnostics flag file present | Tests `diagnosticsCarrySystemDiarizationError` and `diagnosticsOmitErrorOnSuccess` in `$T/MeetingSessionDiagnosticsTests.swift` | Superseded | ADR-001 |
| AC-003 | REQ-003 | Given the formatter tests, When the gate runs, Then all pass, including `singleSpeakerDiarizationFallback` | `gate 'TranscriptFormatterTests'` exits 0 and `grep -c 'TranscriptFormatter.swift' transcriber-app/fork/patches/0010-system-diarization-failure-signal.patch` prints 0 | Met | - |
| AC-004 | REQ-004 | Given a diarization error, When the session finishes, Then stderr holds one line with that prefix | `grep -c 'system diarization failed' $S/TranscriberApp/MeetingSession.swift` prints 1 and the line uses `ContentPrivacy.shared.logDescription` | Met | - |
| AC-005 | REQ-005 | Given a diarization error, When the session finishes, Then the transcript exists and remote lines read `Others` | Existing test `nilDiarizationFallback` at `$T/TranscriptFormatterTests.swift:289` | Met | - |
| AC-006 | REQ-006 | Given a folder without the flag file `MeetingDiagnostics.enabled`, When a diarization failure is recorded, Then `meeting-diarization-failures.log` in that folder gains one line with the time and the privacy-safe reason, a second failure adds a second line and an unwritable folder does not throw | Tests `systemDiarizationFailureIsRecordedWithoutDiagnosticsFlag`, `systemDiarizationFailuresAppend` and `systemDiarizationFailureRecordNeverThrows` in `$T/MeetingSessionDiagnosticsTests.swift`, and `grep -c 'recordSystemDiarizationFailure' $S/TranscriberApp/MeetingSession.swift` prints 1 | Met | - |
| AC-007 | REQ-007 | Given the saved patch, When it is searched, Then it names no `MeetingSessionDiagnostics.swift` | `grep -c 'MeetingSessionDiagnostics.swift' transcriber-app/fork/patches/0010-system-diarization-failure-signal.patch` prints 0 | Met | - |
| AC-008 | REQ-008 | Given the fork README, When the row of patch 0010 is read, Then it names the upstream PRs, the commits and the MIT licence | `grep '0010-system-diarization-failure-signal.patch' transcriber-app/fork/README.md \| grep -c 'MIT'` prints 1 and the same row holds `4070432da3` and `50a4963120` | Met | - |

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

Every row is Met or Superseded. AC-001 to AC-008 were checked on 2026-12-06 with the commands in the Verification column. AC-002 is superseded by ADR-001 in `decision-record.md`: the flag-only diagnostics field gave way to a log the app always writes. Closed on 2026-12-18 in the recA lane: the diarization catch, the always-on failure log and the four writer tests are present at HEAD, and the patch file and install point C were retired by packets 076 and 078. Manual checks in the running app are deferred to the operator.
<!-- /ANCHOR:closure -->
