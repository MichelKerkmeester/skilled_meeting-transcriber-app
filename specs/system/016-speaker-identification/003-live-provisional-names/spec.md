---
title: "Feature Specification: Phase 3: live-provisional-names"
description: "During a meeting every remote line reads Others. This phase embeds each existing system chunk once, groups chunks into in-meeting voices, matches voices against stored people with the phase 1 matcher, shows the name as provisional and drops it at stop, when the post-meeting pass names the meeting."
trigger_phrases:
  - "live provisional names"
  - "phase 3 live provisional names"
  - "live speaker names"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/016-speaker-identification/003-live-provisional-names"
    last_updated_at: "2026-12-08T17:00:00Z"
    last_updated_by: "phase-3-close"
    recent_action: "Phase 3 built and landed in the build worktree, whole gate and build pass"
    next_safe_action: "Whole-build review, then the operator's live checks and the commit go-ahead"
    blockers: []
    key_files:
      - "scratch/evidence.md"
      - "implementation-summary.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-003-live-provisional-names"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core + level2-verify + level3-arch | v2.4 -->
# Feature Specification: Phase 3: live-provisional-names

<!-- SPECKIT_LEVEL: 3 -->


---

## EXECUTIVE SUMMARY

Remote speech is transcribed live in system chunks of 3 to 5 s, each labelled `Others`, and nothing names a voice until the meeting stops. This phase embeds each chunk before its file is deleted, groups chunks into voices, and shows a provisional name when a voice matches a known person above the floor and margin. Unit suites prove grouping, naming, the off switch and that nothing provisional reaches the saved transcript. A count of chunks that span two speakers is logged at stop.

**Key Decisions**: per-chunk embedding on the existing chunks rather than streaming diarization (parent ADR-005), provisional names are display only

**Critical Dependencies**: phase 1's matcher and config, phase 2's people samples

---
<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 3 |
| **Priority** | P2 |
| **Status** | In Progress |
| **Created** | 2026-12-08 |
| **Branch** | `worktrees/001-speaker-identification` |
| **Parent Spec** | ../spec.md |
| **Phase** | 3 of 3 |
| **Predecessor** | 002-people-page-and-assignment |
| **Successor** | None |
| **Handoff Criteria** | Live naming landed, whole gate and build pass in the worktree, the operator's live check recorded. Then the worktree waits for the merge after the convention phases |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 3** of the speaker identification build for the forked Muesli app.

**Scope Boundary**: the system chunk path during capture and the live transcript display. No change to post-meeting diarization or to storage.

**Dependencies**:
- Phase 1 matcher, config fields and the `extractSpeakerEmbedding` call of FluidAudio 0.17.3
- Phase 2 for confirmed samples to match against

**Deliverables**:
- A pure grouper and a pure chunk-purity counter
- Embedding of each system chunk when live names are on
- Provisional names in the live transcript, the meeting view's live section and the floating panel
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Every remote line in the live transcript reads `Others` (`meeting-session.swift:1326`), whoever speaks. The operator cannot see who said what until the meeting ends and diarization runs.

### Purpose
While a meeting runs, a remote line from a known voice shows that person's name, marked as provisional, and the saved meeting is still named only by the post-meeting pass.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
Run in the build worktree at `e5ec3d2`, with `S=muesli-app/native/muesli-native/sources`.
```text
$ sed -n 51,53p $S/muesli-native-app/streaming-vad-controller.swift
            minChunkDuration: 3.0,
            // Keep live transcript latency bounded by forcing shorter meeting chunks.
            maxChunkDuration: 5.0,
$ grep -n '"Others")' $S/muesli-native-app/meeting-session.swift
1326:                self.onChunkTranscribed?(resolvedSegments, "Others")
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Embed each system chunk once, before its file is deleted, when live names and voice memory are on, which is the default
- Group chunk embeddings into in-meeting voices and hold a new voice back until it has enough segments or seconds
- Match each voice against stored people with the phase 1 matcher and show the result as provisional
- Drop the live map at stop and log a count of chunks that span two diarized speakers

### Out of Scope
- Microphone speakers during the meeting - the `You` channel stays as it is
- Streaming diarization - upstream draft territory, not chosen
- Teaching from live names - a live name never confirms or stores a print

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `S/muesli-core/live-speaker-grouper.swift` | Create | Pure in-meeting voice grouping |
| `S/muesli-core/system-chunk-purity.swift` | Create | Pure count of chunks spanning two speakers |
| `S/muesli-native-app/live-speaker-naming.swift` | Create | Holds the grouper and a people snapshot, returns a provisional name per segment |
| `S/muesli-native-app/transcription-runtime.swift` | Modify | `embedSpeakerAudio(at:)` on the coordinator, serialized with other diarizer work |
| `S/muesli-native-app/meeting-session.swift` | Modify | Embed before the chunk file goes, emit provisional names, log purity and clear at stop |
| `S/muesli-native-app/muesli-controller.swift` | Modify | Route provisional names to the live transcript state |
| `S/muesli-native-app/live-transcript-view.swift`, `floating-meeting-transcript-panel.swift`, `meeting-detail-view.swift` | Modify | Show the provisional name with its mark |
| `T/` three new test files | Create | Synthetic vectors only |
| `scripts/fork.sh`, `muesli-app/fork/README.md`, `markers.json` | Modify | Orchestrator only |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The grouper assigns a chunk to the nearest in-meeting voice above a grouping floor, else opens a candidate voice that shows no name until it has the configured segments or seconds |
| REQ-002 | A voice is named only when the phase 1 matcher returns suggest or auto for it, and the name is marked provisional |
| REQ-003 | Checkpoints and the saved transcript never hold a provisional name. The live map is empty after stop |
| REQ-004 | With live names or voice memory off, no chunk is embedded |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-005 | At stop the log holds one line with the number of chunks and the number that span two diarized speakers, with no content |
| REQ-006 | The whole gate and the build pass in the worktree |
| REQ-007 | One failed live embedding skips only its chunk. Three failures in a row stop live names for the meeting. A success resets the count. The operator's answer "Skip that chunk only" of 2026-12-08 |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `gate "LiveSpeakerGrouperTests|SystemChunkPurityTests|LiveSpeakerNamingTests|StreamingVadControllerTests"` prints `gate exit=0`
- **SC-002**: `gate "$(gate_list)"` prints `gate exit=0` with no baseline test missing, and the build ends with `ok`
- **SC-003**: The operator's live check shows a provisional name during a test call and `Others` or `Speaker N` in the saved transcript
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | `extractSpeakerEmbedding` during capture | No live names without it | A failure logs once and turns live naming off for that meeting |
| Risk | A chunk holds two voices and gets one name | Medium | The name is provisional and replaced at stop. The purity count measures how often |
| Risk | Embedding competes with transcription for the Neural Engine | Medium | Serialized on the coordinator, skipped when the chunk queue backs up, measured by the operator. Live names are on by default, so the off switch sits in Settings and on the People page header (parent ADR-004) |
<!-- /ANCHOR:risks -->

---


## 7. NON-FUNCTIONAL REQUIREMENTS

### Performance
- **NFR-P01**: At most one embedding per system chunk, and none for a chunk shorter than the configured minimum of 1.5 s

### Security
- **NFR-S01**: Live embeddings stay in memory and are dropped at stop. None is written to disk

### Reliability
- **NFR-R01**: A live naming failure never delays or drops a transcript chunk

---

## 8. EDGE CASES

- Empty input: no stored people means voices group but none is named
- Maximum input: a long meeting keeps one centroid per in-meeting voice, capped at 32 voices, after which new chunks stay unnamed
- Failure path: a failed embedding skips its chunk. Three in a row switch live naming off for the rest of that meeting (REQ-007)

---

## 9. COMPLEXITY ASSESSMENT

| Dimension | Score | Triggers |
|-----------|-------|----------|
| Scope | 14/25 | Files: 13, LOC: about 700 with tests, Systems: capture, live UI |
| Risk | 15/25 | Auth: N, API: N, Breaking: N. Runs during capture |
| Research | 10/20 | Chunk purity and cost unmeasured |
| Multi-Agent | 10/15 | Workstreams: 5 slices in 2 waves |
| Coordination | 10/15 | Dependencies: phase 1 and 2 landed |
| **Total** | **59/100** | **Level 3** |

---

## 10. RISK MATRIX

| Risk ID | Description | Impact | Likelihood | Mitigation |
|---------|-------------|--------|------------|------------|
| R-001 | A provisional name leaks into the saved transcript | H | L | Names live in a side map keyed by segment id. A test saves a meeting and greps the transcript |
| R-002 | Capture slows down | H | L | Skipped under backlog, a measurement task, and the off switch in Settings and on the People page |
| R-003 | Wrong provisional name | M | M | Provisional mark, replaced at stop |

---

## 11. USER STORIES

### US-001: See who speaks during a call (Priority: P1)

**As a** meeting organiser, **I want** remote lines to show a likely name while the call runs, **so that** I can follow who said what.

**Acceptance criteria:** see `acceptance-criteria.md` (rows referencing this story).

---

### US-002: Keep the record clean (Priority: P0)

**As a** meeting organiser, **I want** the saved meeting to be named only by the post-meeting pass, **so that** a live guess never becomes the record.

**Acceptance criteria:** see `acceptance-criteria.md` (rows referencing this story).

---

<!-- ANCHOR:questions -->
## 12. OPEN QUESTIONS

- Q5 in the parent `spec.md` was answered on 2026-12-08: "Auto and live on". Live names are on by default, and their cost is measured by the operator
- Does a high purity count move the live approach to streaming diarization? Decided after the operator's measurement, not in this build
- What happens when one live embedding fails? Answered 2026-12-08: "Skip that chunk only" (REQ-007, parent ADR-005)
<!-- /ANCHOR:questions -->

---

## RELATED DOCUMENTS

- **Implementation Plan**: See `plan.md`
- **Task Breakdown**: See `tasks.md`
- **Verification Checklist**: See `tasks.md`
- **Cross-phase decisions**: See `../decision-record.md`
