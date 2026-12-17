---
title: "Acceptance Criteria: Phase 1: voiceprint-store-and-matcher"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "voiceprint store and matcher acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/016-speaker-identification/001-voiceprint-store-and-matcher"
    last_updated_at: "2026-12-08T16:00:00Z"
    last_updated_by: "phase-1-close"
    recent_action: "Marked AC-008 Met from the fix-up 1G evidence. All 12 criteria Met"
    next_safe_action: "Phase 3 build"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-001-voiceprint-store-and-matcher"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 1: voiceprint-store-and-matcher

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/016-speaker-identification/001-voiceprint-store-and-matcher
**Level:** 3
**Status:** In Progress
**Date:** 2026-12-08
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given fixed synthetic vectors, When the matcher runs over the matrix of `plan.md`, Then no person is returned below the floor, under the margin, across model keys, for a rejected person, a locked or reserved label, or twice in one meeting | `gate SpeakerVoiceprintMatcherTests` prints `gate exit=0`. Evidence: 18 tests passed, gate exit=0 (`scratch/evidence.md:5`) | Met | - |
| AC-002 | REQ-002 | Given 10,000 segments of three speakers across windows, When the session processes them, Then `speakerPrints()` holds three normalized centroids keyed by the segment ids and the returned segments equal today's | `gate "SpeakerPrintAccumulatorTests\|MeetingRecordingTranscriberTests"` prints `gate exit=0`. Evidence: 24 tests in 2 suites passed, gate exit=0 (`scratch/evidence.md:5`) | Met | - |
| AC-003 | REQ-003 | Given a fresh database, When the store opens twice, Then the four tables exist once and every vector row carries a model key, dimension, route and speech seconds | `SpeakerIdentityStoreTests` migration case. Evidence: the store suites ran 31 tests in 2 suites, gate exit=0 (`scratch/evidence.md:5`) | Met | - |
| AC-004 | REQ-004 | Given voice rows for two meetings and two people, When one meeting is deleted, meetings are cleared, or people are merged and the merge undone, Then rows go, go, move and come back exactly | `gate "SpeakerIdentityStoreTests\|MeetingParticipantStoreTests"` prints `gate exit=0`. Evidence: 31 tests in 2 suites passed, gate exit=0 (`scratch/evidence.md:5`) | Met | - |
| AC-005 | REQ-005 | Given voice memory off, When a meeting stops or audio is imported, Then the speaker tables stay empty | `SpeakerIdentityCaptureTests` off case. Evidence: the capture gate ran 81 tests in 5 suites, gate exit=0 (`scratch/evidence.md:7`) | Met | - |
| AC-006 | REQ-006 | Given a meeting with prints and an applied assignment for a synthetic person, When its sync record, Markdown export, CLI JSON, summary prompt and telemetry payload are built, Then none holds vector bytes, a base64 form of a vector or a voice field, and the sync record holds no speaker table row | `gate SpeakerIdentityPrivacyTests` prints `gate exit=0`, and fails with one assertion inverted. Evidence: 6 tests in 1 suite passed. With one assertion inverted it failed (gate exit=1, 3 tests), then passed restored (`scratch/evidence.md:7`) | Met | - |
| AC-007 | REQ-007 | Given the default config and a diarized meeting, When it stops, Then each stored label appears in the saved transcript, a score at or above the automatic floor is `applied`, a score between the floors is `suggested`, and unmatched labels get no row | `SpeakerIdentityCaptureTests` label case. Evidence: the capture gate ran 81 tests in 5 suites, gate exit=0 (`scratch/evidence.md:7`) | Met | - |
| AC-008 | REQ-008 | Given an imported recording with voice memory on, When the import finishes, Then its prints have route `mixed` | `SpeakerIdentityCaptureTests` import case. Evidence: fix-up 1G, run with phase 2, adds the import capture with route `mixed`. Its gate ran 10 capture tests and passed, and the whole gate after phase 2 wave 2 passed 1064 tests in 60 suites, gate exit=0 (`../002-people-page-and-assignment/scratch/evidence.md:8`) | Met | - |
| AC-009 | REQ-009 | Given a config file with none of the new keys, When it decodes, Then the fields hold 0.50, 0.60, 0.05, 3 and 10 | `gate SpeakerIdentitySettingsTests` prints `gate exit=0`. Evidence: the settings gate ran 94 tests in 4 suites, gate exit=0 (`scratch/evidence.md:5`) | Met | - |
| AC-010 | REQ-010 | Given the settings catalog, When a voice mutation targets a speaker toggle, Then it is refused, and the three toggles default on | `gate "SpeakerIdentitySettingsTests\|ComputerUseSettingsTests"` prints `gate exit=0`. Evidence: the settings gate ran 94 tests in 4 suites, gate exit=0 (`scratch/evidence.md:5`) | Met | - |
| AC-011 | REQ-011 | Given the landed phase, When the whole gate and the build run in the worktree, Then both pass | T027 and T028 outputs in `scratch/`. Evidence: 981 tests in 50 suites passed, gate exit=0, and the build printed `ok` (`scratch/evidence.md`) (`scratch/evidence.md:8`) | Met | - |
| AC-012 | REQ-012 | Given a meeting with one applied and one suggested assignment, When `speakerDisplayNames(meetingID:)` runs, Then only the applied label maps to the person's display name, and after the person is renamed or the assignment undone the map follows | `gate SpeakerIdentityStoreTests` prints `gate exit=0` with the display-name case. Evidence: the store suites ran 31 tests in 2 suites, gate exit=0 (`scratch/evidence.md:5`) | Met | - |
| AC-013 | REQ-013 | Given a meeting with automatic, confirmed and rejected names, When it is re-transcribed and its speakers are renumbered, Then automatic names are recomputed, a confirmed name stays only where its voice matches at the automatic floor with the margin, rejections follow the rejected print, and an empty or failed diarization keeps the rows | Suites "Speaker retranscription remap" and "Speaker retranscription naming" pass. Evidence: 11 and 8 tests passed in the round 3 whole gate, `Test run with 1203 tests in 75 suites passed`, gate exit=0 (`../scratch/round3/evidence.md:9`, `../scratch/round3/evidence.md:22`) | Met | - |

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
`decision-record.md`.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Phase 1 is built and landed in the build worktree, not committed. All 13 rows are Met. AC-013 is Met by round 3, and its rule waits for the operator's confirmation in the parent `spec.md`. AC-008 is Met by fix-up 1G, whose evidence sits in `../002-people-page-and-assignment/scratch/evidence.md`. The open checklist items in `tasks.md` stay open.
<!-- /ANCHOR:closure -->
