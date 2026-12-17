---
title: "Implementation Plan: Phase 2: people-page-and-assignment"
description: "A read-time name layer for the meeting view, exports, the CLI and summary input, who-is-this, suggestion chips, a People page with its switches, sample playback and delete, a backfill review pass with batch undo and a calibration readout, built on phase 1's store and matcher. Twelve slices in three waves."
trigger_phrases:
  - "people page and assignment plan"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/016-speaker-identification/002-people-page-and-assignment"
    last_updated_at: "2026-12-08T16:00:00Z"
    last_updated_by: "phase-2-close"
    recent_action: "Phase 2 built and landed in the build worktree, whole gate and build pass"
    next_safe_action: "Phase 3 build"
    blockers: []
    key_files:
      - "scratch/evidence.md"
      - "implementation-summary.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-002-people-page-and-assignment"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 2: people-page-and-assignment

<!-- SPECKIT_LEVEL: 3 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6 package `muesli-native`, app target, core library and the `muesli-cli` target |
| **Framework** | SwiftUI with `MuesliTheme`, AVFoundation for sample playback |
| **Storage** | Phase 1's four tables through the `DictationStore` extension. Round 4 adds `meeting_speaker_dropped_names` in the same extension. `raw_transcript` is never written |
| **Testing** | Swift Testing suites with synthetic fixtures, plus one manual UI check |

### Overview
Pure pieces first: the name layer, the backfill alignment and the calibration. Then the surfaces that read the transcript: export, the CLI and the summary input, each passing the store's names through the layer. Then services that call phase 1's store: assignment and backfill. Then views: the meeting view changes and the People page with its switches. Every view change uses the design system rules of `muesli-app/AGENTS.md`.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Phase 1 landed, whole gate and build passed in the worktree. Baseline 981 tests in 50 suites, gate exit=0
- [x] The operator's answer to Q2 is known. Answered 2026-12-08: names everywhere, at read time
- [x] Slice copies made from the landed worktree. Every slice gate ran on its copy

### Definition of Done
- [ ] All acceptance criteria met. 24 of 26 are Met, AC-005 and AC-018 wait on the operator check
- [ ] `gate "$(gate_list)"` prints `gate exit=0` with phase 1's count plus this phase's tests, the build ends with `ok`, and the manual check is saved with screenshot paths. Gate and build pass: 1076 tests in 62 suites and `ok`. The manual check is the operator's
- [x] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
MVVM for the page. Pure core functions, services as plain types that take the store, views that observe a view model. Surfaces that read the transcript take a names map and pass the text through one pure layer.

### Key Components
- **`SpeakerNameLayer`** (`muesli-core/speaker-name-layer.swift`): pure. `displayName(for:names:)` maps one label to its name or returns the label. `resolve(transcript:names:)` replaces exact speaker-label line prefixes, the generic `Speaker N` and `Local speaker N` that the transcript formatter writes, and nothing else. Reserved labels and text inside a line stay as they are
- **`SpeakerNameSummaryInput`** (`muesli-native-app/speaker-name-summary-input.swift`): reads `speakerDisplayNames(meetingID:)` and returns the resolved transcript for the summary step. On a store error it returns the plain transcript
- **Export**: `MeetingExporter.buildMarkdown` and `export` take `speakerNames` and resolve `meeting.rawTranscript` at the three append sites. The automatic exporter takes the names from the controller
- **CLI**: `MeetingDetailPayload` resolves `rawTranscript` with `store.speakerDisplayNames`. No vector or voice field is in any payload
- **`SpeakerAssignmentService`**: assign from "who is this", confirm or reject a suggestion, rerun the matcher for one meeting. Never touches a locked row
- **`SpeakerBackfillAlignment`**: pure. Given re-diarized segments and the transcript's timed label lines, maps each raw speaker to the label that holds a clear majority of its overlap, or to nothing. Reserved labels are skipped
- **`SpeakerBackfillService`**: lists meetings with a kept recording and no prints, diarizes one at a time off the main actor, aligns, stores prints and suggestions under one batch id, undoes a batch
- **`SpeakerThresholdCalibration`**: pure. Leaves one meeting out at a time over confirmed samples and counts right, wrong and no name per threshold step
- **People page**: a header with the voice memory, automatic naming and live names switches, a list of people with voices and of people from meetings, a person detail with samples, playback, delete and forget, an unnamed-voices section, entry to backfill review and the calibration readout

### Data Flow
"Who is this" writes an applied, locked assignment through `confirmSpeaker`, which marks the print as confirmed so it teaches. A chip accept does the same. A chip reject writes a rejection and deletes the suggestion. Backfill writes prints and suggested assignments with one batch id, and undo calls `deleteSpeakerRows(batchID:)`. Every reader of the transcript asks the store for `speakerDisplayNames(meetingID:)` at read time and passes the text through `SpeakerNameLayer`: the meeting view when a transcript loads, export when a file is built, the CLI when a payload is built, and the regenerate summary paths before the summary call. A rename or an undo changes the map, so the next read on every surface shows it. The summary call at meeting stop in `meeting-session.swift` and the one at import in `audio-file-import-controller.swift` ran before capture and matching in the phase 2 build. Round 3 made the stop summary wait for matching. Round 4 makes that matching run in memory, and the save stores the rows (parent ADR-008).
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `DashboardTab` and its switches | Sidebar destinations | Update: `people` case in every exhaustive switch. Today these are `dashboard-root-view.swift:278` and `sidebar-order.swift:223` and `:240`. The feature tour files switch over their own enums and change only if the tour adds a People step | The compiler: the slice gate fails on a missing case |
| `MeetingTranscriptView` label drawing | Shows generic labels | Update: `SpeakerNameLayer.displayName` where the label is drawn | `SpeakerNameLayerTests`, `SpeakerNameSurfaceTests` and the manual check |
| `MeetingExporter.buildMarkdown` and `export` | Append `meeting.rawTranscript` at about lines 125, 130 and 147 | Update: resolve through the layer with `speakerNames`, default empty | `SpeakerNameExportTests`, `MeetingExporterTests` |
| `MeetingMarkdownAutoExporter` | Builds Markdown after a meeting saves | Update: takes `speakerNames` from the controller call at about line 10089 | `SpeakerNameExportTests`, `MeetingMarkdownAutoExporterTests` |
| `MeetingDetailPayload` in `muesli-cli.swift` | Built for `meetings get` and `meetings update-notes`, about lines 266, 539 and 678 | Update: `rawTranscript` resolved through the layer | `SpeakerNameCLITests`, `MuesliCLITests` |
| `MeetingSummaryClient.summarize` callers in `muesli-controller.swift` | Resummarize at about 7021, re-transcription at about 7224, resume at about 10148 | Update: pass the transcript through `SpeakerNameSummaryInput` | `SpeakerNameSummaryInputTests` |
| `MeetingSummaryClient.summarize` in `meeting-session.swift` about 1080 and `audio-file-import-controller.swift` about 241 | First summary at stop and at import | Updated in round 3. Since round 4 the stop step matches in memory, summarizes the named transcript and writes nothing. The save stores the rows. Import reads a read-only matcher preview. A failure or a switch off keeps `Speaker N` | Suites "Speaker stop naming" and "Speaker stop save failure", the parent ADR-002 and ADR-008 |
| Meetings directory | Lists people with visible meetings | Unchanged | Not a consumer |

Required inventories:
- Same-class producers: `rg -n 'isLikelySpeakerLabel|TranscriptChatBubble' muesli-app/native/muesli-native/sources`.
- Readers of the transcript: `rg -n 'rawTranscript' muesli-app/native/muesli-native/sources` before and after. Each reader is either routed through the layer or named here as out of scope.
- Consumers of changed symbols: `rg -n 'DashboardTab|buildMarkdown|exportIfConfigured|MeetingDetailPayload' muesli-app/native/muesli-native` before and after.
- Matrix axes: assignment state (none, suggested, applied), source (user, voice), lock (yes, no), rejection (yes, no), backfill batch (none, open, undone), surface (view, export, CLI, summary input), label kind (generic, local, reserved, inside a line).
- Algorithm invariant: a locked assignment is identical before and after any automatic pass, a batch undo leaves zero rows with that batch id, and the layer never changes a byte outside a speaker-label line prefix.
<!-- /ANCHOR:affected-surfaces -->


---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Setup makes the slice copies from the landed phase 1 worktree and runs a canary on each route. Implementation runs wave 1 (2A to 2F, 2J, 2K), wave 2 (2H, 2I, 2M and the second pass of 2F) and wave 3 (2G), each landed after the handback check of phase 1's `plan.md`. Inside wave 1, 2A lands first. The copies of 2F, 2J and 2K are made after that land, so their slice gates compile against the real layer. Verification runs the whole gate, the build and the manual check. Follow the ordered tasks in `tasks.md`.

### Slices

One slice owns each file. No two slices of this phase edit one file. `go` is pi with `opencode-go/deepseek-v4.1-flash` and `--thinking max`. `vibe` is `cli-mistral-vibe`. At most 4 slices run on `go` at once. On a `429`, `go` drops to 2 and the overflow moves to `vibe`. Never more than 4 on `go`.

| Slice | Wave | Files it owns | Suites it adds | Worker |
|-------|------|---------------|----------------|--------|
| 2A name layer | 1, lands first | Create `S/muesli-core/speaker-name-layer.swift`, `T/speaker-name-layer-tests.swift` | `SpeakerNameLayerTests` | `go` |
| 2B assignment | 1 | Create `S/muesli-native-app/speaker-assignment-service.swift`, `T/speaker-assignment-service-tests.swift` | `SpeakerAssignmentServiceTests` | `go` |
| 2C alignment | 1 | Create `S/muesli-core/speaker-backfill-alignment.swift`, `T/speaker-backfill-alignment-tests.swift` | `SpeakerBackfillAlignmentTests` | `go` |
| 2D sample player | 1 | Create `S/muesli-native-app/speaker-sample-player.swift`, `T/speaker-sample-player-tests.swift` | `SpeakerSamplePlayerTests` | `vibe` |
| 2E calibration | 1 | Create `S/muesli-core/speaker-threshold-calibration.swift`, `T/speaker-threshold-calibration-tests.swift` | `SpeakerThresholdCalibrationTests` | `go` |
| 2F controller | 1, after 2A lands. Second pass in 2 | Create `S/muesli-native-app/speaker-name-summary-input.swift`, `T/speaker-name-summary-input-tests.swift`. Modify `S/muesli-native-app/muesli-controller.swift`: accessors, the three regenerate summary calls, and in wave 2 the automatic export call | `SpeakerNameSummaryInputTests` | `go`, in the slot 2A frees |
| 2J export | 1, after 2A lands | Modify `S/muesli-native-app/meeting-exporter.swift`, `S/muesli-native-app/meeting-markdown-auto-exporter.swift`. Create `T/speaker-name-export-tests.swift` | `SpeakerNameExportTests` | `vibe` |
| 2K CLI | 1, after 2A lands | Modify `S/muesli-cli/muesli-cli.swift`. Create `T/speaker-name-cli-tests.swift`. `T/muesli-cli-tests.swift` stays as it is | `SpeakerNameCLITests` | `vibe` |
| 2H meeting view | 2 | Create `S/muesli-native-app/meeting-speaker-assignment-view.swift`. Modify `S/muesli-native-app/meeting-detail-view.swift` | none, manual check | `go` |
| 2I backfill | 2 | Create `S/muesli-native-app/speaker-backfill-service.swift`, `S/muesli-native-app/speaker-backfill-review-view.swift`, `T/speaker-backfill-service-tests.swift` | `SpeakerBackfillServiceTests` | `go` |
| 2M surfaces | 2 | Create `T/speaker-name-surface-tests.swift`. Tests only | `SpeakerNameSurfaceTests` | `go` |
| 2G People page | 3 | Create `S/muesli-native-app/people-view.swift`, `person-voice-detail-view.swift`, `people-view-model.swift`, `T/people-view-model-tests.swift`, `T/people-sidebar-order-tests.swift`. Modify `app-state.swift`, `sidebar-order.swift`, `sidebar-view.swift`, `dashboard-root-view.swift`, `feature-tour.swift`, `feature-tour-view.swift` | `PeopleViewModelTests`, `PeopleSidebarOrderTests` | `go` |

Wave 1 starts 2A, 2B, 2C and 2E on `go` and 2D on `vibe`. When 2A lands, 2F takes its `go` slot and 2J and 2K start on `vibe`. Wave 2 runs four on `go`: 2H, 2I, 2M and the 2F second pass. The orchestrator adds every suite in the table to `TEST_FILTERS` in `scripts/fork.sh` when its slice lands.

2F is one slice across two waves because its automatic export call needs 2J's new parameter. Its second pass runs on a fresh copy named `2F-2`, so its land diff does not overwrite the first. 2G is one slice because a new enum case breaks every exhaustive switch until all of them change. Its briefs run one file at a time, and it lands whole.

### Interfaces fixed before wave 1

2F, 2J, 2K and 2M compile against 2A's interface. Wave 2 compiles against all of wave 1. Names may gain parameters only with the orchestrator's agreement.

```swift
// Phase 1, already landed
// DictationStore.speakerDisplayNames(meetingID: Int64) throws -> [String: String]
public enum SpeakerNameLayer {
    public static func displayName(for label: String, names: [String: String]) -> String
    public static func resolve(transcript: String, names: [String: String]) -> String
    // Replaces exact speaker-label line prefixes only: `Speaker N` and `Local speaker N`.
    // Never text inside a line, never You, Others, Multiple speakers, Unknown speaker. Empty map: input unchanged.
}
enum SpeakerNameSummaryInput {
    static func transcript(_ raw: String, meetingID: Int64, store: DictationStore) -> String   // plain raw on a store error
}
// MeetingExporter
static func buildMarkdown(meeting: MeetingRecord, content: MeetingExportContent, notesOverride: String? = nil,
                          speakerNames: [String: String] = [:]) -> String
static func export(meeting: MeetingRecord, content: MeetingExportContent, notesOverride: String? = nil,
                   speakerNames: [String: String] = [:])
// MeetingMarkdownAutoExporting gains a requirement with a default in an extension that forwards to the old call
func exportIfConfigured(meeting: MeetingRecord, config: AppConfig, speakerNames: [String: String])
// muesli-cli
// MeetingDetailPayload.init(_ meeting: MeetingRecord, speakerNames: [String: String] = [:])
final class SpeakerAssignmentService { init(store: DictationStore, config: () -> AppConfig)
    func assign(meetingID: Int64, route: SpeakerAudioRoute, label: String, personID: String) throws
    func accept(...) throws; func reject(...) throws; func rerunMatcher(meetingID: Int64) throws }
public enum SpeakerBackfillAlignment {
    public static func align(rawSegments: [(speakerID: String, start: Double, end: Double)],
                             labelLines: [(label: String, start: Double)], transcriptEnd: Double,
                             minimumShare: Double, minimumSeconds: Double) -> [String: String]
}
public enum SpeakerThresholdCalibration {
    public struct Row: Sendable, Equatable { /* threshold, right, wrong, unnamed */ }
    public static func leaveOneMeetingOut(samples: [(meetingID: Int64, personID: String, embedding: [Float], modelKey: String)],
                                          steps: [Float], margin: Float) -> [Row]
}
struct SpeakerSampleRange { static func clamped(start: Double, end: Double, fileDuration: Double) -> ClosedRange<Double>? }
// MuesliController accessors (2F): speakerDisplayNames(meetingID:), the speaker config, setters for the three switches,
// and the diarize-with-prints call
```

### Hunks in upstream files

| File | Hunk | Size |
|------|------|------|
| `meeting-detail-view.swift` | Name through the layer and source mark where the label draws, a menu on the label, a chip row above the transcript, `speakerNames` passed to the export calls at about 1330 and 1336 and to the copy text at about 1893 | About 45 lines |
| `meeting-exporter.swift` | A `speakerNames` parameter on `buildMarkdown` and `export`, the layer at three append sites | About 10 lines |
| `meeting-markdown-auto-exporter.swift` | The new protocol requirement, its default, and the names passed to `buildMarkdown` | About 10 lines |
| `muesli-cli.swift` | A `speakerNames` parameter on the payload init and the store read at the two call sites | About 8 lines |
| `app-state.swift` | One enum case | 1 line |
| `sidebar-order.swift` | `.people` in `defaults` and a case in its two switches | About 5 lines |
| `sidebar-view.swift` | One sidebar item and one collapsed item | About 6 lines |
| `dashboard-root-view.swift` | One route | About 3 lines |
| `feature-tour.swift`, `feature-tour-view.swift` | A `people` case where a switch needs one | About 4 lines |
| `muesli-controller.swift` | Accessors, three summary calls through the helper, names on the automatic export call | About 25 lines |
### Round 4 slices

Round 4 ran 38 one-file briefs from four read-only designs, then a review and a fix wave. The work splits into four proposed commits: 1 the stop and save path, 2 dropped names and the merge undo journal, 3 names in citations and the history SQL tool, 4 backfill Start. Parent ADR-008 changes the stop path: the stop step names in memory and writes nothing, and the save stores the speaker rows once. Tasks T041 to T048 in `tasks.md` hold the proof.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Name layer, summary input, export, CLI payload, assignment locks and rejections, alignment, backfill batch and undo, sample range, calibration, view model with its switches, sidebar order | Swift Testing through `gate` |
| Cross-surface | Apply a name, rename the person, undo the assignment, and check the view label, export, CLI payload and summary input each time. No vector on any | `SpeakerNameSurfaceTests` with a synthetic store |
| Integration | Whole gate list and release build in the worktree with its own cache | `gate "$(gate_list)"`, `fork.sh build` |
| Manual | People in the sidebar with its switches, a person with samples, playback, delete, a name over a label, a chip, a name in an exported file, in Light, Dark, Ultra Dark and a narrow window | Operator step: a lane app such as `scripts/dev-test.sh --lane B` installs a separate app into `/Applications`, so the operator starts it and records the result. Never the installed Muesli |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Phase 1 landed, `speakerDisplayNames` included | Internal | Red until phase 1 ends | Nothing compiles |
| Kept recordings for backfill | Internal | Off by default in the app | Backfill finds nothing. The page says so |
| A lane app for the manual check | Internal | Available through `dev-test.sh --lane` | The UI check waits |
| `go` and `vibe` routes | External | Proved by a canary per wave | A `429` drops `go` to 2 and moves the overflow to `vibe` |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: the whole gate, the build or the manual check fails after a land and one fix round does not clear it
- **Procedure**: reverse the saved land diff of the failing slice with `git apply -R`. 2G reverses as one diff. 2F reverses `2F-2` before `2F`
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
| Setup: copies, canary | Phase 1 landed | Wave 1 |
| Implementation: waves 1, 2, 3 | Setup, each wave on the one before. 2F, 2J and 2K on 2A | Verification |
| Verification: gate, build, manual check | All waves landed | Phase 3 |
<!-- /ANCHOR:phase-deps -->

---


---

<!-- ANCHOR:dependency-graph -->
## L3: DEPENDENCY GRAPH

```
2A name layer ──┬──► 2F controller ──┬──► 2H meeting view ──┐
                ├──► 2J export ──────┼──► 2F second pass ───┤
                └──► 2K CLI ─────────┼──► 2M surfaces ──────┤
2B assignment ───────────────────────┤                      ├──► 2G People page ──► verify
2C alignment ────────────────────────┼──► 2I backfill ──────┤
2D sample player ────────────────────┤                      │
2E calibration ──────────────────────┴──────────────────────┘
```

### Dependency Matrix

| Component | Depends On | Produces | Blocks |
|-----------|------------|----------|--------|
| 2A | Phase 1 | The name layer | 2F, 2J, 2K, 2H, 2M |
| 2C, 2D, 2E | Phase 1 | Pure functions and the player | 2I, 2G |
| 2B | Phase 1 | Assignment service | 2H, 2I, 2G |
| 2F | Phase 1, 2A. Second pass on 2J | Accessors, summary input, export names | 2H, 2I, 2M, 2G |
| 2J, 2K | Phase 1, 2A | Export and CLI with names | 2H, 2M, 2F second pass |
| 2H, 2I, 2M | Wave 1 | Meeting view, backfill, surface proof | 2G |
| 2G | Waves 1 and 2 | People page | Verification |
<!-- /ANCHOR:dependency-graph -->

---

<!-- ANCHOR:critical-path -->
## L3: CRITICAL PATH

1. **Slice 2A** - the layer every surface compiles against, landed first - CRITICAL
2. **Wave 1 slice 2F** - accessors and summary input, after 2A - CRITICAL
3. **Wave 2 slice 2I** - backfill service and review view - CRITICAL
4. **Wave 3 slice 2G** - eleven files, one brief each - CRITICAL

**Total Critical Path**: 2A, then 2F, then 2I, then the 2G chain, then the gate, build and manual check

**Parallel Opportunities**:
- 2A, 2B, 2C, 2D and 2E start at the same time
- 2F, 2J and 2K start together once 2A lands
- 2H, 2I, 2M and the 2F second pass run at the same time
<!-- /ANCHOR:critical-path -->

---

<!-- ANCHOR:milestones -->
## L3: MILESTONES

| Milestone | Description | Success Criteria | Target |
|-----------|-------------|------------------|--------|
| M1 | Pure pieces, surfaces and services landed | Wave 1 suites pass in the whole gate | After wave 1 |
| M2 | Meeting view, backfill and the cross-surface proof landed | Wave 2 lands, whole gate passes, `SpeakerNameSurfaceTests` green | After wave 2 |
| M3 | People page landed | Whole gate, build and manual check pass | End of phase |
<!-- /ANCHOR:milestones -->

---

## L3: ARCHITECTURE DECISION RECORD

### ADR-001: Backfill Writes Suggestions Only, Under One Batch Id

**Status**: Accepted

**Context**: Re-diarizing a kept recording numbers speakers anew, and the recording mixes both channels, so its speakers must be aligned to the old labels by time.

**Decision**: Backfill stores prints and suggested assignments tagged with one batch id. It never applies a name. Undo deletes every row with that id, including accepts made inside that review.

**Consequences**:
- A wrong alignment costs a click, never a wrong name
- An undo after accepts removes those accepts too. Mitigation: the undo button says so

**Alternatives Rejected**:
- Applying matches above the automatic floor during backfill: alignment error adds to match error, unmeasured

---

### ADR-002: Each Surface Reads Names at Call Time Through One Pure Layer

**Status**: Accepted

**Context**: The operator chose names everywhere, at read time (parent ADR-002). Four surfaces read the transcript: the meeting view, export, the CLI and the summary input.

**Decision**: Each surface asks the store for the meeting's names when it reads, and passes the text through `SpeakerNameLayer`. No surface caches names across reads. Each surface's change sits in a small hunk, and the logic sits in the fork's own files.

**Consequences**:
- A rename or undo shows on the next read of every surface
- Each surface pays one small query per read. Mitigation: the map is per meeting and small

**Alternatives Rejected**:
- A names cache kept in the controller: a stale name after a rename, and one more thing to invalidate

---
