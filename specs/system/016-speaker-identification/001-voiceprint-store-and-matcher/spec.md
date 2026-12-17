---
title: "Feature Specification: Phase 1: voiceprint-store-and-matcher"
description: "The fork computes a voice embedding per speaker during diarization and drops it, so no voice is remembered. This phase keeps one print per meeting speaker, stores it linked to the existing people, matches it with a pure function, adds a display-name store call and the settings, with vectors local only and no UI."
trigger_phrases:
  - "voiceprint store and matcher"
  - "phase 1 voiceprint store and matcher"
  - "speaker voiceprint matcher"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/016-speaker-identification/001-voiceprint-store-and-matcher"
    last_updated_at: "2026-12-08T13:30:00Z"
    last_updated_by: "phase-1-close"
    recent_action: "Phase 1 built and landed in the build worktree, whole gate and build pass"
    next_safe_action: "Phase 2 build"
    blockers: []
    key_files:
      - "scratch/evidence.md"
      - "implementation-summary.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-001-voiceprint-store-and-matcher"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core + level2-verify + level3-arch | v2.4 -->
# Feature Specification: Phase 1: voiceprint-store-and-matcher

<!-- SPECKIT_LEVEL: 3 -->


---

## EXECUTIVE SUMMARY

Diarization computes a 256-number voice vector per speaker and the fork drops it at `meeting-recording-transcriber.swift:227`, so no voice survives a meeting. This phase keeps one print per meeting speaker, stores it in local-only tables linked to `meeting_people`, and adds a pure matcher that names a person only above a floor and a margin. It also adds the store call that phase 2's read-time name layer reads. Unit tests with synthetic vectors prove the matcher, the store, merge and undo, clearing and privacy, and the whole gate stays green.

**Key Decisions**: the fork's own design, upstream as inspiration only (parent ADR-001), voices link to existing people (parent ADR-003), thresholds are settings with placeholder defaults and the three switches default on (parent ADR-004)

**Critical Dependencies**: none open. The operator chose the route on 2026-12-08 (parent ADR-001)

---
<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 3 |
| **Priority** | P1 |
| **Status** | In Progress |
| **Created** | 2026-12-08 |
| **Branch** | `worktrees/001-speaker-identification` |
| **Parent Spec** | ../spec.md |
| **Phase** | 1 of 3 |
| **Predecessor** | None |
| **Successor** | 002-people-page-and-assignment |
| **Handoff Criteria** | Store, matcher, capture and settings merged into the build worktree. `gate "$(gate_list)"` prints `gate exit=0` and `fork.sh build` ends with `ok`, both with the worktree's own cache |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 1** of the speaker identification build for the forked Muesli app.

**Scope Boundary**: Data, matching, capture and settings. No view changes beyond three settings controls. Code goes only in the build worktree, through slice copies.

**Dependencies**:
- The operator's answer to Q1, the upstream route. Answered 2026-12-08
- FluidAudio 0.17.3 as pinned in `Package.swift:29`

**Deliverables**:
- Four local-only tables and their store APIs, including `speakerDisplayNames(meetingID:)` for the name layer
- A pure matcher and a print accumulator
- Prints stored after a meeting and after an import, with assignments written when voice memory is on
- Config fields and three switches, all on by default
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Each diarization job resets its speakers and returns segments with empty embeddings, so the voice of a meeting speaker is lost when the job ends. Nothing in the database can hold a voice, and nothing can compare one.

### Purpose
After a meeting, every diarized speaker with enough speech has a stored print, and the app can say which known person each one most likely is, or that it does not know.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
Run in the build worktree at `e5ec3d2`, with `S=muesli-app/native/muesli-native/sources`.
```text
$ grep -n "embedding: \[\]" $S/muesli-native-app/meeting-recording-transcriber.swift
227:            return TimedSpeakerSegment(speakerId: segment.speakerId, embedding: [],
$ grep -rn -c -E "voiceprint|extractSpeakerEmbedding|getAllSpeakers" $S | grep -v ":0$" | wc -l
       0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Accumulate a duration-weighted, normalized centroid per raw speaker id inside the diarization session before embeddings are dropped
- Store prints, assignments, rejections and a merge journal through `DictationStore` APIs, local only
- Return a meeting's label to display name map from applied assignments, for phase 2's read-time name layer
- Match prints to people with a pure function: floor, margin, one person per speaker, rejections, locks, model key
- Persist prints and suggestions after a meeting stops and after an audio import
- Add threshold config fields and three switches: voice memory, automatic naming, live names

### Out of Scope
- Any view other than the three settings controls - phase 2 owns the UI
- Live chunks - phase 3
- Writing names into `raw_transcript` - names resolve at read time in phase 2 (parent ADR-002)
- A FluidAudio upgrade - the model key handles it later

### Files to Change

`S` is `muesli-app/native/muesli-native/sources`, `T` is `muesli-app/native/muesli-native/tests/muesli-tests`. The slice that owns each file is in `plan.md`.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `S/muesli-core/speaker-voiceprint-matcher.swift` | Create | Pure matcher, cosine, model key, reserved labels |
| `S/muesli-core/speaker-identity-store.swift` | Create | `extension DictationStore`: migration, inserts, queries, the display-name map, merge and undo helpers, deletes |
| `S/muesli-core/dictation-store.swift` | Modify | Five call sites: migration, `deleteMeeting`, `clearMeetings`, `mergeMeetingPeople`, `undoMeetingPeopleMerge` |
| `S/muesli-native-app/speaker-print-accumulator.swift` | Create | Centroids per raw id at O(speakers) memory |
| `S/muesli-native-app/meeting-recording-transcriber.swift` | Modify | Feed the accumulator in `process`, expose `speakerPrints()` |
| `S/muesli-native-app/transcription-runtime.swift` | Modify | `diarizeRecordedAudioWithPrints` and a coordinator passthrough. The old function calls it |
| `S/muesli-native-app/transcript-formatter.swift` | Modify | `speakerLabelMap` loses `private` |
| `S/muesli-native-app/speaker-identity-capture.swift` | Create | Map raw ids to labels, persist prints, run the matcher, write suggestions |
| `S/muesli-native-app/meeting-session.swift` | Modify | Keep system and microphone prints at stop and hand them out with the result |
| `S/muesli-native-app/muesli-controller.swift` | Modify | Call the capture once the meeting row exists |
| `S/muesli-native-app/audio-file-import-controller.swift` | Modify | Prints for an import, route `mixed` |
| `S/muesli-native-app/models.swift` | Modify | Config fields with placeholder defaults |
| `S/muesli-native-app/muesli-settings-definitions.swift` | Modify | Three manual-only toggles |
| `S/muesli-native-app/settings-view.swift` | Modify | Render the toggles in Meetings |
| `T/speaker-voiceprint-matcher-tests.swift` and five more test files | Create | Synthetic vectors only |
| `muesli-app/database-schema.md` | Modify | The four tables and their rules |
| `scripts/fork.sh`, `muesli-app/fork/README.md`, `features.tsv`, `markers.json` | Modify | Orchestrator only: six filters, one feature row, one marker |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The matcher is a pure function. For each candidate label it returns none, suggest or auto with a person and a score. It never returns a person below the suggest floor, never when the lead over the next person is under the margin, never a rejected person, never for a locked or reserved label, never across model keys or dimensions, and never one person for two labels of one meeting |
| REQ-002 | The diarization session accumulates one normalized centroid and the speech seconds per raw speaker id across all windows, before it drops the embeddings. The segments it returns are unchanged |
| REQ-003 | Four tables exist through `DictationStore` APIs only: `meeting_speaker_voiceprints`, `meeting_speaker_assignments`, `meeting_speaker_rejections`, `meeting_people_merge_speaker_rows`. Every vector row has a model key, a dimension, a route and speech seconds |
| REQ-004 | Deleting a meeting removes its rows in all three speaker tables. Clearing meetings removes all four tables' rows. A people merge moves voice rows to the target and journals them. Undo restores them |
| REQ-005 | With voice memory off, a meeting stop or import stores nothing in the speaker tables |
| REQ-006 | No voiceprint vector appears in iCloud sync records, Markdown export, CLI JSON, a summary prompt or the insights telemetry payload: no vector bytes, no base64 of a vector and no voice field. No speaker table row reaches a sync record. Applied names may reach export, the CLI and summary input, only through phase 2's read-time name layer (parent ADR-002) |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-007 | With voice memory on, a meeting stop stores one print per system speaker (route `system`) and per microphone local speaker (route `microphone`), keyed by the label the transcript shows, and writes assignments from the matcher: `applied` at or above the automatic floor when automatic naming is on, `suggested` otherwise. Since round 4 the stop writes these rows in its save step, after the meeting is saved (parent ADR-008) |
| REQ-008 | An audio import stores prints with route `mixed` |
| REQ-009 | Config fields exist with placeholder defaults: suggest 0.50, automatic 0.60, margin 0.05, teach 10 s, suggest 3 s. A config file without them decodes to those defaults |
| REQ-010 | The three switches are settings definitions, default on, refused for voice mutation |
| REQ-011 | Every new suite is in `TEST_FILTERS`, and the whole gate and the build pass in the worktree |
| REQ-012 | `speakerDisplayNames(meetingID:)` returns a map from transcript label to the person's display name, built from `applied` assignments joined to `meeting_people` only. A suggested row never resolves |
| REQ-013 | Re-transcription captures prints with route `mixed` and re-matches by voice, never by label (parent ADR-007). Automatic names are recomputed. A confirmed or locked name stays only on the new label whose print matches that person at or above the automatic floor with the margin, else it becomes a suggestion, else it is dropped and counted. Rejections follow the rejected print. A deleted teaching sample is never written back. Voice memory off keeps no prints. Rows are planned again after the save and replaced in one transaction. An empty or failed diarization keeps the rows. The operator's answer "Capture prints, re-match" of 2026-12-08 |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `gate "SpeakerVoiceprintMatcherTests|SpeakerIdentityStoreTests|SpeakerPrintAccumulatorTests|SpeakerIdentitySettingsTests|SpeakerIdentityCaptureTests|SpeakerIdentityPrivacyTests"` prints `gate exit=0`
- **SC-002**: `gate "$(gate_list)"` prints `gate exit=0` with the baseline test count plus this phase's new tests, and no baseline test name missing
- **SC-003**: `MUESLI_FORK_CACHE="$C" bash scripts/fork.sh build`, run in the worktree, ends with a line that starts with `ok`
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | FluidAudio 0.17.3 segment embeddings | Without them no centroid can be built | A test runs the accumulator over segments with embeddings. A segment with an empty or wrong-size vector is skipped and counted |
| Risk | A stored vector leaks through sync, export, the CLI, a prompt or telemetry | High | The privacy suite asserts absence in all five outputs |
| Risk | Placeholder thresholds name strangers with automatic naming on by default | High | The automatic floor plus the margin, locks, rejections, no teaching from automatic names, the calibration readout and the off switches (parent ADR-004) |
| Risk | Merge undo leaves a voice with the wrong person | High | Journal table and a merge, merge, undo, undo test |
| Risk | Slices edit one file twice | Medium | One owner per file in `plan.md`. The orchestrator owns the shared files |
<!-- /ANCHOR:risks -->

---


## 7. NON-FUNCTIONAL REQUIREMENTS

### Performance
- **NFR-P01**: The accumulator holds one 256-float sum per speaker, never a vector per segment. A test feeds 10,000 segments of 3 speakers and checks three entries

### Security
- **NFR-S01**: Voice rows and vectors never leave the local database. No new network call, no new file outside the database

### Reliability
- **NFR-R01**: A failure in print capture never fails the meeting stop or the import. The error is logged and the meeting saves as today

---

## 8. EDGE CASES

- Empty input: a meeting with no diarization segments stores no prints and writes no suggestion
- Maximum input: 128 speakers, the session's limit at `meeting-recording-transcriber.swift:179`, store 128 prints at most
- Failure path: a non-finite, zero or wrong-size vector is skipped, the matcher returns none for that label, and the capture logs one line with no content

---

## 9. COMPLEXITY ASSESSMENT

| Dimension | Score | Triggers |
|-----------|-------|----------|
| Scope | 18/25 | Files: 21, LOC: about 1100 with tests, Systems: store, diarization, settings |
| Risk | 15/25 | Auth: N, API: N, Breaking: N. New tables and biometric data |
| Research | 8/20 | Done in the research phase. Thresholds unmeasured |
| Multi-Agent | 12/15 | Workstreams: 6 slices in 3 waves |
| Coordination | 10/15 | Dependencies: store and accumulator before capture |
| **Total** | **63/100** | **Level 3** |

---

## 10. RISK MATRIX

| Risk ID | Description | Impact | Likelihood | Mitigation |
|---------|-------------|--------|------------|------------|
| R-001 | Segment speaker ids differ from the session's keys | H | L | The accumulator keys by the segment id itself, and a test asserts the keys equal the ids in the returned segments |
| R-002 | The label map used for storage differs from the label in the transcript | H | M | Capture calls the formatter's own map, and a test formats a transcript and checks each stored label appears in it |
| R-003 | A DeepSeek slice returns an empty answer at the output cap | M | M | Small slices, structured output, split on a miss |
| R-004 | The convention phases in the main tree move lines before the merge | M | H | Tasks name functions. The merge reruns the gate |

---

## 11. USER STORIES

### US-001: Remember voices after a meeting (Priority: P0)

**As a** meeting organiser with voice memory on, the default, **I want** the app to keep a print of each speaker after a meeting, **so that** a person I name once can be recognised later.

**Acceptance criteria:** see `acceptance-criteria.md` (rows referencing this story).

---

### US-002: Keep voices private (Priority: P1)

**As a** meeting organiser, **I want** voices to stay in the local database only, **so that** nothing biometric reaches iCloud, an export, the CLI or a model.

**Acceptance criteria:** see `acceptance-criteria.md` (rows referencing this story).

---

<!-- ANCHOR:questions -->
## 12. OPEN QUESTIONS

- Q1 to Q5 in the parent `spec.md` were answered on 2026-12-08. None blocks this phase
- Does a meeting's sample stay with the person after the meeting is deleted? Answered 2026-12-08: no, it goes with the meeting, and there is no other retention limit (parent ADR-004)
- What happens to names when a meeting is re-transcribed? Answered 2026-12-08: "Capture prints, re-match" (REQ-013, parent ADR-007). The exact rule and voice memory off during re-transcription wait for the operator, in the parent `spec.md`
<!-- /ANCHOR:questions -->

---

## RELATED DOCUMENTS

- **Implementation Plan**: See `plan.md`
- **Task Breakdown**: See `tasks.md`
- **Verification Checklist**: See `tasks.md`
- **Cross-phase decisions**: See `../decision-record.md`
