---
title: "Implementation Plan: Phase 3: live-provisional-names"
description: "Embed each existing system chunk before its file is deleted, group chunks into in-meeting voices, match them with the phase 1 matcher and show provisional names, dropped at stop. Five slices in two waves."
trigger_phrases:
  - "live provisional names plan"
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
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 3: live-provisional-names

<!-- SPECKIT_LEVEL: 3 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6 package `muesli-native` |
| **Framework** | FluidAudio 0.17.3 `DiarizerManager.extractSpeakerEmbedding`, SwiftUI live transcript views |
| **Storage** | None. Live state is in memory and dropped at stop |
| **Testing** | Swift Testing with synthetic vectors, plus the operator's live check |

### Overview
The system chunk task at `meeting-session.swift:1270` deletes the chunk file after transcription. Just before that, when live names are on, the chunk's samples are embedded once through the coordinator. A pure grouper keeps one centroid per in-meeting voice. A voice that clears the phase 1 matcher gets a provisional name, sent to the live views by segment id. At stop the map is cleared and the post-meeting capture of phase 1 names the meeting.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Phase 2 landed, whole gate and build passed. Baseline 1076 tests in 62 suites, gate exit=0
- [x] The operator's answer to Q5 is known. Answered 2026-12-08: live names on by default
- [x] Slice copies made from the landed worktree. Every slice gate ran on its copy

### Definition of Done
- [ ] All acceptance criteria met. 5 of 6 are Met, AC-002 waits on the operator's live check
- [ ] `gate "$(gate_list)"` prints `gate exit=0` with phase 2's count plus this phase's tests, the build ends with `ok`, and the operator's live check is recorded. Gate and build pass: 1110 tests in 65 suites and `ok`. The live check is the operator's
- [x] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
A pure core grouper, an actor that owns per-meeting live state, and call-site hunks in the session and the views.

### Key Components
- **`LiveSpeakerGrouper`**: pure value type. Adds a chunk embedding to the nearest voice above a grouping floor or opens a candidate. A candidate becomes a voice at 3 segments or 8 s of speech, both config placeholders. At most 32 voices
- **`SystemChunkPurity`**: pure. Given chunk time ranges and final diarization segments, counts chunks whose speech overlaps two speakers by more than a minimum
- **`LiveSpeakerNaming`**: an actor per meeting. Loads a snapshot of people samples at start, feeds the grouper, asks the matcher for each voice, returns a provisional name for a segment id. Cleared at stop
- **Coordinator `embedSpeakerAudio(at:)`**: reads the chunk at 16 kHz mono and calls `extractSpeakerEmbedding` under the same reservation as diarization

### Data Flow
System chunk rotates, transcription runs as today and emits `Others` segments. When live names are on, the chunk task embeds the file before deleting it, passes the vector to `LiveSpeakerNaming`, and calls a new `onProvisionalSpeaker(segmentIDs, name)` callback. The controller stores the name beside the live row, and the views render it with a provisional mark. Checkpoints keep `Others`. At stop the session logs the purity count against the final system diarization and clears the naming actor.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `rotateSystemChunkOnQueue` task | Transcribes and deletes each system chunk | Update: embed before delete when on | `LiveSpeakerNamingTests`, `StreamingVadControllerTests` |
| Live transcript row state in the controller | Holds `Others` rows | Update: side map of provisional names by segment id | `LiveSpeakerNamingTests` stop case |
| Transcript checkpoints and `raw_transcript` | The record | Unchanged. Not consumers | A test saves a meeting and finds no provisional name |

Required inventories:
- Same-class producers: `rg -n 'onChunkTranscribed' muesli-app/native/muesli-native/sources`.
- Consumers of changed symbols: `rg -n 'LiveTranscript|FloatingMeetingTranscript' muesli-app/native/muesli-native/sources`.
- Matrix axes: switch (on, off), voice memory (on, off), chunk length (under, over minimum), voice state (candidate, named, unnamed), matcher outcome (none, suggest, auto), stop (before, after).
- Algorithm invariant: no write path to checkpoints or `raw_transcript` reads the provisional map.
<!-- /ANCHOR:affected-surfaces -->


---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Setup makes the slice copies from the landed phase 2 worktree and runs a canary. Implementation runs wave 1 (3A, 3B, 3C) and wave 2 (3D, 3E). Verification runs the whole gate, the build and the operator's live check. Follow the ordered tasks in `tasks.md`.

### Slices

| Slice | Wave | Files it owns | Suites it adds | Worker |
|-------|------|---------------|----------------|--------|
| 3A grouper | 1 | Create `S/muesli-core/live-speaker-grouper.swift`, `T/live-speaker-grouper-tests.swift` | `LiveSpeakerGrouperTests` | pi, `opencode-go/deepseek-v4.1-flash`, max. At most 4 on this route at once, `vibe` for overflow and after a `429` |
| 3B purity | 1 | Create `S/muesli-core/system-chunk-purity.swift`, `T/system-chunk-purity-tests.swift` | `SystemChunkPurityTests` | pi, same route |
| 3C embed call | 1 | Modify `S/muesli-native-app/transcription-runtime.swift` | none, compile only | pi, same route |
| 3D naming and session | 2 | Create `S/muesli-native-app/live-speaker-naming.swift`, `T/live-speaker-naming-tests.swift`. Modify `S/muesli-native-app/meeting-session.swift` | `LiveSpeakerNamingTests` | pi, same route |
| 3E display | 2 | Modify `S/muesli-native-app/muesli-controller.swift`, `live-transcript-view.swift`, `floating-meeting-transcript-panel.swift`, `meeting-detail-view.swift` | none, operator's live check | pi, same route |

### Interfaces fixed before wave 1

```swift
public struct LiveSpeakerGrouper: Sendable {
    public init(groupingSimilarity: Float, candidateSegments: Int, candidateSeconds: Double, maximumVoices: Int)
    public mutating func add(embedding: [Float], seconds: Double) -> Int?   // voice index once the voice is confirmed
    public func centroid(of voice: Int) -> [Float]?
}
public enum SystemChunkPurity {
    public static func mixedChunkCount(chunks: [ClosedRange<Double>], segments: [(speakerID: String, start: Double, end: Double)],
                                       minimumOverlapSeconds: Double) -> (total: Int, mixed: Int)
}
struct LiveSpeakerConfig: Sendable, Equatable {   // built from AppConfig's live fields
    let minimumChunkSeconds: Double, candidateSegments: Int, candidateSeconds: Double,
        groupingSimilarity: Float, maximumVoices: Int   // maximumVoices is 32
}
actor LiveSpeakerNaming { init(people: [SpeakerVoiceprintMatcher.PersonSamples], thresholds: SpeakerVoiceprintMatcher.Thresholds,
                               config: LiveSpeakerConfig)
    func provisionalName(segmentIDs: [UUID], embedding: [Float], seconds: Double) -> String?; func reset() }
// TranscriptionCoordinator: func embedSpeakerAudio(at url: URL) async throws -> [Float]?
// MeetingSession: var onProvisionalSpeaker: (([UUID], String) -> Void)?
```

The grouping floor is the config field `speakerLiveGroupingSimilarity`, a placeholder of 0.60 that phase 1 adds with the other live fields. It is unmeasured.

### Hunks in upstream files

| File | Hunk | Size |
|------|------|------|
| `transcription-runtime.swift` | `embedSpeakerAudio(at:)` | About 20 lines |
| `meeting-session.swift` | Naming actor at start, embed in the chunk task before delete, callback, purity log and reset at stop | About 30 lines |
| `muesli-controller.swift` | Wire the callback near `onChunkTranscribed` at `:9056` | About 12 lines |
| `live-transcript-view.swift`, `floating-meeting-transcript-panel.swift`, `meeting-detail-view.swift` | Render the provisional name and its mark | About 10 lines each |
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Grouper, purity count, naming actor with a fake embedder, off switch, stop reset, no provisional name in a saved transcript | Swift Testing through `gate` |
| Integration | Whole gate list and release build in the worktree with its own cache | `gate "$(gate_list)"`, `fork.sh build` |
| Manual | A test call with known voices, in a lane app the operator starts, live names on | Operator step, recorded in `scratch/live-check.md` without names |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Phase 2 landed | Internal | Green, landed in the worktree | Nothing to name against |
| `extractSpeakerEmbedding` in FluidAudio 0.17.3 | External | Green, read at `DiarizerManager.swift:92` | No live names |
| The operator's live call | Internal | Pending | The manual check waits |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: capture regresses, the gate or build fails after one fix round, or the live check shows a provisional name in a saved transcript
- **Procedure**: switch live names off, which makes every hunk a no-op. Then reverse the saved land diffs of 3D and 3E with `git apply -R`
<!-- /ANCHOR:rollback -->

---


---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup: copies, canary | Phase 2 landed | Wave 1 |
| Implementation: waves 1 and 2 | Setup, wave 2 on wave 1 | Verification |
| Verification: gate, build, live check | Both waves landed | The merge after the convention phases |
<!-- /ANCHOR:phase-deps -->

---


---

<!-- ANCHOR:dependency-graph -->
## L3: DEPENDENCY GRAPH

```
3A grouper ──┐
3B purity ───┼──► 3D naming and session ──► 3E display ──► verify
3C embed ────┘
```

### Dependency Matrix

| Component | Depends On | Produces | Blocks |
|-----------|------------|----------|--------|
| 3A grouper | Phase 1 matcher | Voice indexes | 3D |
| 3B purity | None | Count | 3D |
| 3C embed call | None | Chunk vector | 3D |
| 3D naming and session | 3A, 3B, 3C | Provisional names, purity log | 3E |
| 3E display | 3D | Visible names | Verification |
<!-- /ANCHOR:dependency-graph -->

---

<!-- ANCHOR:critical-path -->
## L3: CRITICAL PATH

1. **3D session hunk** - the only change on the live capture path - CRITICAL
2. **3E display** - four files, one brief each - CRITICAL
3. **Operator's live check** - needs a real call - CRITICAL

**Total Critical Path**: wave 1, then 3D, then 3E, then gate, build and the live check

**Parallel Opportunities**:
- 3A, 3B and 3C run at the same time
- 3E's four briefs run one after another inside one slice
<!-- /ANCHOR:critical-path -->

---

<!-- ANCHOR:milestones -->
## L3: MILESTONES

| Milestone | Description | Success Criteria | Target |
|-----------|-------------|------------------|--------|
| M1 | Pure pieces landed | Wave 1 suites pass in the whole gate | After wave 1 |
| M2 | Live naming wired | 3D and 3E land, whole gate and build pass | After wave 2 |
| M3 | Build ready to merge | The operator's live check recorded | End of phase |
<!-- /ANCHOR:milestones -->

---

## L3: ARCHITECTURE DECISION RECORD

### ADR-001: Provisional Names Live in a Side Map

**Status**: Accepted

**Context**: The live rows become checkpoints and then the saved transcript. Writing a name into a row would put a guess on record.

**Decision**: Provisional names sit in a map from segment id to name, read only by the views, cleared at stop.

**Consequences**:
- Nothing provisional can reach the record through the existing write paths
- The views need one lookup per row. Mitigation: the map is small and per meeting

**Alternatives Rejected**:
- Replacing `Others` in the live row: the row is the checkpoint source

---
