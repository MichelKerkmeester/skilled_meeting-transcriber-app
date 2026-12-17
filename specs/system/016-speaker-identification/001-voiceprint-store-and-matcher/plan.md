---
title: "Implementation Plan: Phase 1: voiceprint-store-and-matcher"
description: "Keep one print per meeting speaker from the diarization session, store it in four local-only tables through DictationStore, match it with a pure function, and add the settings. Six slices in two waves, each owning its files alone."
trigger_phrases:
  - "voiceprint store and matcher plan"
  - "speaker identification slices"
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
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 1: voiceprint-store-and-matcher

<!-- SPECKIT_LEVEL: 3 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6 package `muesli-native`, macOS app target `MuesliNativeApp`, core library `MuesliCore` |
| **Framework** | SwiftUI and AppKit, FluidAudio 0.17.3 diarization (`DiarizerManager`, 256-dimension WeSpeaker embeddings) |
| **Storage** | SQLite through `DictationStore`. Four new local-only tables. Config JSON through `AppConfig` |
| **Testing** | Swift Testing suites under `tests/muesli-tests`, synthetic fixtures only, run through the `gate` function with the worktree's own cache |

### Overview
The diarization session already computes an embedding per segment and drops it. A small accumulator inside the session keeps one centroid per raw speaker id. After the meeting, a capture step maps raw ids to the labels the transcript shows, stores the prints, and asks a pure matcher for suggestions. The matcher, the accumulator and the store are the fork's own design and code. Upstream speaker work was read as inspiration only and none of it is copied. The operator chose this route, option C of the parent ADR-001, on 2026-12-08.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] The operator chose the upstream route (Q1) and answered consent and retention (Q3) and the automatic naming default (Q4). Answered 2026-12-08
- [x] The baseline gate ran on the clean worktree and its result line is saved. 906 tests in 43 suites, `scratch/baseline.txt`
- [x] Each slice brief names its files, its interface and its suites. The 1B and 1D test briefs were written by the orchestrator after a redispatch

### Definition of Done
- [x] All acceptance criteria met. All 12 are Met, AC-008 by fix-up 1G, whose import capture with route `mixed` passed 10 capture tests (`../002-people-page-and-assignment/scratch/evidence.md:8`)
- [x] `gate "$(gate_list)"` prints `Test run with <N> tests in <M> suites passed` with N and M above the baseline by this phase's new tests, then `gate exit=0`, and `MUESLI_FORK_CACHE="$C" bash scripts/fork.sh build` ends with `ok`. 981 tests in 50 suites passed, gate exit=0, build `ok`
- [x] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Monolith app with a core library. New logic sits in new fork files: pure types in `MuesliCore`, glue in `MuesliNativeApp`. Upstream files get call-site hunks only.

### Key Components
- **`SpeakerPrintAccumulator`** (`muesli-native-app/speaker-print-accumulator.swift`): adds each segment's embedding weighted by its clipped duration into one sum per raw id, keeps speech seconds and the longest segment's range, returns normalized centroids. Memory is O(speakers)
- **`SpeakerVoiceprintMatcher`** (`muesli-core/speaker-voiceprint-matcher.swift`): pure. Scores a candidate against each person's best sample, applies the suggest and automatic floors, the margin over the next person, rejections, locks, reserved labels, model key and dimension, then resolves conflicts so one person goes to one label per meeting, highest score first. It scores a person by the best sample, so a person with one sample can be scored. A mean of the two best, as one upstream pull request does, cannot score that person. The calibration readout of phase 2 compares both before any threshold is raised
- **Speaker identity store** (`muesli-core/speaker-identity-store.swift`): `extension DictationStore` with the migration, inserts, queries, confirm, delete-sample, forget, the display-name map for the name layer, and the four helpers the people code calls on delete, clear, merge and undo
- **`SpeakerIdentityCapture`** (`muesli-native-app/speaker-identity-capture.swift`): turns raw-id prints into stored rows keyed by transcript label, drops a print whose label is not in the saved transcript, then writes suggestions. Does nothing when voice memory is off
- **Settings**: config fields in `AppConfig` and three toggles in `muesli-settings-definitions.swift`, all three on by default (parent ADR-004)

### Data Flow
Meeting stop: `diarizeRecordedAudioWithPrints` returns segments and prints. The formatter builds the transcript from the segments as today. The session hands the prints out with its result. The controller saves the meeting, then calls the capture with the meeting id. An automatically applied name never teaches: only `confirmSpeaker`, which a user action calls, sets `confirmed = 1`. The capture maps raw ids to labels through `TranscriptFormatter.speakerLabelMap`, stores prints with route `system` or `microphone`, reads people samples, rejections and locks, runs the matcher and writes `applied` assignments at or above the automatic floor when automatic naming is on, which is the default, and `suggested` ones otherwise. Import follows the same path with route `mixed`.

**Tables** (all local only. Their rows and vectors never reach `SyncTextRecord`, CloudKit, exports, CLI output, telemetry or prompts. Only a resolved display name reaches export, CLI output and summary input, through phase 2's read-time name layer):

| Table | Columns | Rules |
|-------|---------|-------|
| `meeting_speaker_voiceprints` | `id`, `meeting_id`, `route` (`system`, `microphone`, `mixed`), `speaker_label`, `speaker_key`, `person_id` (null until confirmed), `confirmed`, `embedding` (Float32 BLOB), `dimension`, `model_key`, `speech_seconds`, `sample_start`, `sample_end`, `batch_id`, `created_at` | Unique `(meeting_id, route, speaker_label)`. Only `confirmed = 1` rows with enough speech teach |
| `meeting_speaker_assignments` | `meeting_id`, `route`, `speaker_label`, `person_id`, `score`, `source` (`user`, `voice`), `state` (`suggested`, `applied`), `locked`, `batch_id`, `created_at`, `updated_at` | Primary key `(meeting_id, route, speaker_label)`. A locked row is never changed by an automatic pass |
| `meeting_speaker_rejections` | `meeting_id`, `route`, `speaker_label`, `person_id`, `created_at` | Primary key of all four keys |
| `meeting_people_merge_speaker_rows` | `merge_id`, `kind` (`voiceprint`, `assignment`, `rejection`), `row_key`, `original_person_id` | Read by undo, newest merge first, like the other journals |

`batch_id` and the sample range are written now so phase 2 needs no migration.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

This phase adds persistence for biometric data, so the surfaces are listed.

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `RecordedAudioDiarizationSession.process` | Clips segments and drops embeddings | Update: feed the accumulator first | `SpeakerPrintAccumulatorTests` and the existing `MeetingRecordingTranscriberTests` |
| `DictationStore.mergeMeetingPeople`, `undoMeetingPeopleMerge`, `deleteMeeting`, `clearMeetings` | Own people and meeting lifecycle | Update: one call each into the speaker store | `SpeakerIdentityStoreTests`, `MeetingParticipantStoreTests` |
| Sync record, Markdown export, CLI JSON, summary prompt, telemetry | Read meetings and `raw_transcript` | Unchanged in this phase. Phase 2 adds names to export, CLI and summary input through the read-time layer. Vectors never | `SpeakerIdentityPrivacyTests` asserts no vector on any of them |
| `TranscriptFormatter.speakerLabelMap` | Private label map | Update: visible inside the module | `TranscriptFormatterTests` unchanged and green |

Required inventories:
- Same-class producers: `rg -n 'diarizeRecordedAudio|diarizeSystemAudio' muesli-app/native/muesli-native/sources` lists every caller that may want prints.
- Consumers of changed symbols: `rg -n 'speakerLabelMap|clippedSegments' muesli-app/native/muesli-native` before and after.
- Matrix axes: matcher rows over score (below suggest, between, above automatic), margin (under, over), model key (same, other), dimension (same, other), rejection (yes, no), lock (yes, no), label (generic, reserved), conflict (one label, two labels for one person).
- Algorithm invariant: the matcher never returns a person for a label unless that person's best sample clears the floor and leads the next person by the margin, and no person appears twice in one meeting's output.
<!-- /ANCHOR:affected-surfaces -->


---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Setup records the baseline gate in the worktree with its own cache and makes the slice copies. Implementation runs wave 1 (slices 1A to 1D) and then wave 2 (slices 1E and 1F), each checked and landed by the orchestrator. Verification runs the whole gate, the build, the convention check and the privacy grep. Follow the ordered tasks in `tasks.md`.

### Slices

One slice owns each file. No two slices edit one file. The orchestrator alone edits `scripts/fork.sh`, `muesli-app/fork/README.md`, `muesli-app/fork/features.tsv` and `muesli-app/fork/markers.json`. A slice with several files gets one brief per file, one after another, per the cli-pi rule of one change per brief.

| Slice | Wave | Files it owns (`S` and `T` as in `spec.md`) | Suites it adds | Worker |
|-------|------|---------------------------------------------|----------------|--------|
| 1A matcher | 1 | Create `S/muesli-core/speaker-voiceprint-matcher.swift`, `T/speaker-voiceprint-matcher-tests.swift` | `SpeakerVoiceprintMatcherTests` | pi, `opencode-go/deepseek-v4.1-flash`, max |
| 1B store | 1 | Create `S/muesli-core/speaker-identity-store.swift`, `T/speaker-identity-store-tests.swift`. Modify `S/muesli-core/dictation-store.swift`, `muesli-app/database-schema.md` | `SpeakerIdentityStoreTests`. Neighbour `MeetingParticipantStoreTests` joins the list | pi, same route |
| 1C accumulator | 1 | Create `S/muesli-native-app/speaker-print-accumulator.swift`, `T/speaker-print-accumulator-tests.swift`. Modify `S/muesli-native-app/meeting-recording-transcriber.swift` | `SpeakerPrintAccumulatorTests` | pi, same route |
| 1D settings | 1 | Create `T/speaker-identity-settings-tests.swift`. Modify `S/muesli-native-app/models.swift`, `S/muesli-native-app/muesli-settings-definitions.swift`, `S/muesli-native-app/settings-view.swift` | `SpeakerIdentitySettingsTests` | pi, same route |
| 1E capture | 2 | Create `S/muesli-native-app/speaker-identity-capture.swift`, `T/speaker-identity-capture-tests.swift`. Modify `S/muesli-native-app/transcription-runtime.swift`, `transcript-formatter.swift`, `meeting-session.swift`, `muesli-controller.swift`, `audio-file-import-controller.swift` | `SpeakerIdentityCaptureTests` | pi, same route |
| 1F privacy | 2 | Create `T/speaker-identity-privacy-tests.swift` | `SpeakerIdentityPrivacyTests` | pi, same route |

### Interfaces fixed before wave 1

Wave 2 compiles against these, so wave 1 slices must ship them exactly. Names may gain parameters only with the orchestrator's agreement.

```swift
// MuesliCore
public enum SpeakerAudioRoute: String, Sendable, CaseIterable { case system, microphone, mixed }
public enum SpeakerVoiceprintModel {
    public static let currentKey = "fluidaudio-0.17.3/wespeaker/256"
    public static let dimension = 256
}
public struct SpeakerVoiceprint: Sendable, Equatable { /* id, meetingID, route, speakerLabel, speakerKey,
    personID, confirmed, embedding, modelKey, speechSeconds, sampleStart, sampleEnd, batchID, createdAt */ }
public struct SpeakerAssignment: Sendable, Equatable { /* meetingID, route, speakerLabel, personID, score,
    source (.user, .voice), state (.suggested, .applied), locked, batchID */ }
public enum SpeakerVoiceprintMatcher {
    public struct Thresholds: Sendable, Equatable { /* suggestSimilarity, autoSimilarity, margin,
        minimumSuggestSeconds, minimumTeachSeconds */ }
    public struct Candidate: Sendable, Equatable { /* label, route, embedding, modelKey, speechSeconds */ }
    public struct PersonSamples: Sendable, Equatable { /* personID, samples: [(embedding, modelKey, speechSeconds)] */ }
    public enum Outcome: Sendable, Equatable { case none(String), suggest(personID: String, score: Float),
        auto(personID: String, score: Float) }
    public static let reservedLabels: Set<String>   // You, Others, Multiple speakers, Unknown speaker
    public static func cosineSimilarity(_ a: [Float], _ b: [Float]) -> Float?
    public static func match(candidates: [Candidate], people: [PersonSamples], rejectedPersonIDsByLabel: [String: Set<String>],
                             lockedLabels: Set<String>, thresholds: Thresholds, autoNamingEnabled: Bool) -> [String: Outcome]
}
// DictationStore extension, public: insertSpeakerVoiceprints, speakerVoiceprints(meetingID:), personVoiceSamples(minimumSeconds:),
// upsertSpeakerAssignment, speakerAssignments(meetingID:), deleteSpeakerAssignment, addSpeakerRejection,
// speakerRejections(meetingID:), confirmSpeaker(meetingID:route:label:personID:batchID:), deleteVoiceSample(id:),
// forgetVoices(personID:), forgetAllVoices(), deleteSpeakerRows(batchID:), unnamedVoiceprints(),
// voiceSamples(personID:), peopleWithVoices() -> [(personID, displayName, sampleCount, lastHeardAt)],
// speakerDisplayNames(meetingID: Int64) throws -> [String: String]   // transcript label to display name,
//     from applied assignments joined to meeting_people only. A suggested row never resolves.
// Phase 2 and 3 call only these, so neither edits this file. Internal: migrateSpeakerIdentity(db:), deleteSpeakerRows(meetingID:db:),
// clearSpeakerRows(db:), moveSpeakerRows(mergeID:sourceID:targetID:db:), restoreSpeakerRows(mergeID:db:)
// MuesliNativeApp
struct SpeakerPrint: Sendable, Equatable { /* embedding, speechSeconds, longestStart, longestEnd */ }
struct SpeakerPrintAccumulator { mutating func add(_ segments: [TimedSpeakerSegment], windowStart: Double, windowEnd: Double)
    func prints() -> [String: SpeakerPrint] }   // weights by the duration clipped to the window
// RecordedAudioDiarizationSession.speakerPrints() -> [String: SpeakerPrint]
// AppConfig: speakerVoiceMemoryEnabled, speakerAutoNamingEnabled, speakerLiveNamesEnabled (true),
// speakerSuggestSimilarity 0.50, speakerAutoNameSimilarity 0.60, speakerMatchMargin 0.05,
// speakerMinimumSuggestSeconds 3, speakerMinimumTeachSeconds 10,
// speakerLiveMinimumChunkSeconds 1.5, speakerLiveCandidateSegments 3, speakerLiveCandidateSeconds 8,
// speakerLiveGroupingSimilarity 0.60
```

### Hunks in upstream files

| File | Hunk | Size |
|------|------|------|
| `dictation-store.swift` | One call in the schema setup, in `deleteMeeting`, `clearMeetings`, `mergeMeetingPeople` and `undoMeetingPeopleMerge` | 5 lines |
| `meeting-recording-transcriber.swift` | An accumulator property, one `add` call in `process`, one accessor | About 8 lines |
| `transcription-runtime.swift` | `diarizeRecordedAudioWithPrints` and `diarizeSystemAudioWithPrints`. The two old functions call them and drop the prints, so other callers are unchanged | About 30 lines |
| `transcript-formatter.swift` | Drop `private` on `speakerLabelMap` | 1 line |
| `meeting-session.swift` | Switch the system call at `:947` and the microphone call at `:956` to the prints variants, and carry the prints in the session result | About 12 lines |
| `muesli-controller.swift` | One call to the capture after the meeting row is saved | About 6 lines |
| `audio-file-import-controller.swift` | Use the prints variant and call the capture | About 8 lines |
| `models.swift` | Twelve fields, coding keys, decode defaults | About 50 lines |
| `muesli-settings-definitions.swift`, `settings-view.swift` | Three toggles and their placement in Meetings | About 15 lines |

### Worker rules

- Pi starts with its working folder at the outer workspace root and gets absolute paths into its slice copy under `/private/tmp/muesli-015/slices/<slice>`. Never the repository root, never the build worktree
- Envelope: `SYSTEM_SPEC_GATE_ENFORCE=0 AI_SESSION_CHILD=1 PI_BLACKHOLE_PASSIVE=true timeout 1800 pi -p "<brief>" --model opencode-go/deepseek-v4.1-flash --thinking max --mode json --offline </dev/null`. Read the JSON events, never the exit status. Billing errors exit 0
- Each brief starts with the child preamble, then the code persona inlined, then one change: the file, the interface lines it must match, the rules from `muesli-app/fork/code-conventions.md` and `muesli-app/AGENTS.md` that apply, the suite to write, and the line `END OF EDITS` as its last line
- A worker edits and does not build. The orchestrator checks and runs the gate
- At most 4 slices run on the `go` route at once. The rest of a wave runs on `vibe` (`cli-mistral-vibe`). On a `429`, `go` drops to 2 slices and the overflow moves to `vibe`. Never more than 4 on `go`. `devin` is not used
- A canary prompt proves each route used before each wave
- An empty answer at exit 0 is the DeepSeek output cap. Split the brief and send the smaller part

### Slice handback check

A slice lands only when all of these hold, each read by the orchestrator:
1. The JSON events end with an assistant message and hold no `429`, `No API key` or billing text
2. `git -C <copy> status --porcelain` lists only the slice's files
3. The tail of every edited file holds no text after the code, and no `END OF EDITS` line
4. Added lines hold no spec id, spec path, task id, email address or personal name
5. `python3 -I muesli-app/fork/conversion/convention_check.py <new file folder>` reports no violation in a new file, and a changed file's count is not above its baseline
6. `gate "<the slice's suites>|<its neighbour suites>" <copy>/muesli-app` prints `gate exit=0`
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Matcher matrix, accumulator, store lifecycle, settings decode, capture mapping, privacy absence | Swift Testing through `gate` with fixed synthetic vectors |
| Integration | The whole gate list from `scripts/fork.sh` and the release build, in the worktree with `C="$HOME/Library/Caches/muesli-fork-015"` | `gate "$(gate_list)"`, `fork.sh build` |
| Manual | None in this phase. Phase 2 adds the first UI. The measurement tasks are the operator's | |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Operator answers Q1 and Q3 | Internal | Green, answered 2026-12-08 | No code starts |
| FluidAudio 0.17.3 segment embeddings | External | Green, read in the SDK | No centroid. The accumulator test catches it |
| `opencode-go` route for pi | External | Yellow, proved by canary per wave | Overflow and a `429` move slices to `vibe` |
| The convention phases in the main tree | Internal | Running | Merge waits for phase 026. Hunks are re-applied by function name |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: the whole gate or the build fails after a land and one fix round does not clear it, or the operator rejects the phase
- **Procedure**: each land is one `git apply` of one slice diff into the worktree, saved as `scratch/land-<slice>.diff`. Reverse it with `git apply -R` of that file. Nothing is committed in this run, so the worktree's `git diff` is the whole phase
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
| Setup: baseline, slice copies, canary | The operator's answers, given 2026-12-08 | Wave 1 |
| Implementation: wave 1 then wave 2 | Setup. Wave 2 needs wave 1 landed | Verification |
| Verification: whole gate, build, checks | Both waves landed | Phase 2 |
<!-- /ANCHOR:phase-deps -->

---


---

<!-- ANCHOR:dependency-graph -->
## L3: DEPENDENCY GRAPH

```
1A matcher ─┐
1B store ───┼──► 1E capture ──┐
1C accum. ──┘                 ├──► whole gate, build
1D settings ──────────────────┤
1B store ──────► 1F privacy ──┘
```

### Dependency Matrix

| Component | Depends On | Produces | Blocks |
|-----------|------------|----------|--------|
| 1A matcher | None | `SpeakerVoiceprintMatcher` | 1E |
| 1B store | None | Tables and store APIs | 1E, 1F |
| 1C accumulator | None | `speakerPrints()` | 1E |
| 1D settings | None | Config fields and toggles | 1E |
| 1E capture | 1A, 1B, 1C, 1D | Stored prints and suggestions | Verification |
| 1F privacy | 1B | Absence proof | Verification |
<!-- /ANCHOR:dependency-graph -->

---

<!-- ANCHOR:critical-path -->
## L3: CRITICAL PATH

1. **Baseline gate in the worktree** - one full test build in a fresh cache - CRITICAL
2. **Slice 1B store** - the largest wave 1 slice, two briefs plus the schema doc - CRITICAL
3. **Slice 1E capture** - six briefs in a chain - CRITICAL

**Total Critical Path**: baseline, then the slowest wave 1 slice, then the 1E chain, then the whole gate and build. No time is claimed before the canary has run

**Parallel Opportunities**:
- 1A, 1B, 1C and 1D run at the same time
- 1E and 1F run at the same time after wave 1 lands
<!-- /ANCHOR:critical-path -->

---

<!-- ANCHOR:milestones -->
## L3: MILESTONES

| Milestone | Description | Success Criteria | Target |
|-----------|-------------|------------------|--------|
| M1 | Setup complete | Baseline result line saved, canary answered on `opencode-go` | Before wave 1 |
| M2 | Wave 1 landed | Four slices pass their handback check, the whole gate passes | After wave 1 |
| M3 | Phase ready | Whole gate, build and privacy suite pass | End of phase |
<!-- /ANCHOR:milestones -->

---

## L3: ARCHITECTURE DECISION RECORD

### ADR-001: Centroids From Segment Embeddings, Not From the SDK's Speaker State

**Status**: Accepted

**Context**: `SpeakerManager.getAllSpeakers()` holds a running embedding per speaker, but its keys are not proven to equal the segment ids, and its update rule is the SDK's.

**Decision**: Accumulate duration-weighted sums of segment embeddings keyed by the segment's own speaker id. This is the fork's own code. A closed upstream pull request took a similar route and was read only as inspiration.

**Consequences**:
- The keys equal the segment ids by construction
- Segments shorter than the SDK's embedding update minimum still count. Mitigation: the teach minimum of 10 s

**Alternatives Rejected**:
- Reading `getAllSpeakers()`: unproven key equality and an SDK-internal update rule

---
