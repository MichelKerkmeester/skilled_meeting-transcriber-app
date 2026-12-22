---
title: "Feature Specification: Phase 8: speaker-labels-diarization-signal"
description: "When speaker diarization of system audio fails, the error is dropped and every remote line is labelled Others with no trace of why."
trigger_phrases:
  - "speaker labels diarization signal"
  - "phase 8 speaker labels diarization signal"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 8: speaker-labels-diarization-signal

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P2 |
| **Status** | Done: closed on 2026-12-18 in the recA lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-05 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 8 of 10 |
| **Predecessor** | 007-auto-export-overwrite-log-rotation |
| **Successor** | 009-chunk-rotation-word-splits |
| **Handoff Criteria** | `transcriber-app/fork/patches/0010-system-diarization-failure-signal.patch` is saved and applied to the tree, the gate filter `MeetingSessionDiagnosticsTests|TranscriptFormatterTests` passes and `bash scripts/fork.sh build` ends with its `ok` line |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 8** of the Skilled Transcriber app fork improvements specification. It covers research items 14 and the speaker labeling item and ships as one fork patch.

**Scope Boundary**: The diarization call in `MeetingSession.swift` and one new fork file that appends the failure reason to a log. `MeetingSessionDiagnostics.swift` and `TranscriptFormatter.swift` get no hunk. The formatter is guarded by its existing tests.

**Dependencies**:
- Phase 007 only for patch order

**Deliverables**:
- Patch file `transcriber-app/fork/patches/0010-system-diarization-failure-signal.patch`, saved with `git diff --full-index` on top of every earlier patch
- Test filter `MeetingSessionDiagnosticsTests|TranscriptFormatterTests` added to the gate in `scripts/fork.sh`
- Patch row in `transcriber-app/fork/README.md` section 2

**Patch decision for files shared with patch 0001**: Not applicable. This phase touches neither `TranscriberController.swift` nor `Models.swift`.

**Upstream overlap**: #638 is the roadmap issue for speaker identity. #642 adds speaker editing and sample playback, #644 recognizes the enrolled owner on a shared microphone and #648 attributes action items to resolved speakers. All three PRs are open and change `MeetingSession.swift`. #648 also changes `MeetingSessionDiagnostics.swift`. #611 is the bug where system audio goes silent mid-meeting with no warning, which is the same class of silent failure in the same file. What this patch takes from upstream is listed under Upstream Reuse below.

**Repin conflict risk**: High for one hunk, none for the rest. The hunk at `MeetingSession.swift:934-940` sits on the `try?` lines that commit `83163f7158` of PR #648 deletes, so the patch conflicts at the first repin after #648 lands. Drop it then, because upstream brings its own failed state. `MeetingSessionDiagnostics.swift` has no hunk. The new source file is fork-owned, and `MeetingSessionDiagnosticsTests.swift` is in none of the file lists of #642, #644 and #648 as read on 2026-12-05.

**User-visible check after install**: A call with two remote speakers still shows `Speaker 1` and `Speaker 2` in the transcript, and a one-to-one call still shows `Speaker 1` for the other side. Nothing new is visible on success. After a failure the Skilled Transcriber support folder holds `meeting-diarization-failures.log` with one line for it, written without any diagnostics flag. The operator reads that file. No agent does.

**Worth patching**: Built by the operator's decision of 2026-12-05, with upstream code reused where the pinned tree holds it. The gain is a recorded reason for a rare failure. The cost is one hunk that the upstream speaker stack will replace.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
`MeetingSession` runs speaker diarization on the system audio with `try?` (`MeetingSession.swift:937`). Any error, including the speaker safety limit (`MeetingRecordingTranscriber.swift:206-213`), is dropped. The transcript then labels every remote line `Others` (`TranscriptFormatter.swift:53-55`) and the session diagnostics hold a reason for the microphone side only (`MeetingSession.swift:1100-1105`).

### Purpose
A failed speaker labeling of system audio leaves its reason in a log file the app always writes and on one stderr line.

### Research Claims Checked
- Item 14, confirmed. Line 937 reads `if let diarizationResult = try? await transcriptionCoordinator.diarizeSystemAudio(at: systemAudioURL) {`. The microphone branch at lines 948-955 uses `do` and `catch` and keeps the error.
- Speaker labeling, single-label result: the research calls it a defect that a single-label result short-circuits timing. `TranscriptFormatter.swift:155-157` does return the one label for every segment. The test `singleSpeakerDiarizationFallback` at `TranscriptFormatterTests.swift:269-287` asserts exactly that, under the name `single-speaker diarization labels all system segments consistently`. It is upstream's tested design and correct for a one-to-one call, so this phase does NOT change it.
- Speaker labeling, speaker cap: confirmed that `validateSpeakerCount` throws at more than 128 speakers (`MeetingRecordingTranscriber.swift:172,206-213`). A meeting with 129 distinct voices is not a realistic case. The failure reaches the new signal and the cap itself stays.
- Speaker labeling, missing system-audio toggle: confirmed that the config holds `diarize_microphone_audio` only (`Models.swift:2317`) and `diarizeSystemAudio` runs whenever a diarizer is available (`TranscriptionRuntime.swift:1672-1682`). Nothing fails without a toggle, so none is added.
- The research says the join helper is duplicated in two types. It exists in three: `TranscriptReconciler.swift:332`, `TranscriptFormatter.swift:186` and `MicTurnNormalizer.swift:174`. Phase 009 owns the word split.
- Renaming a speaker does not exist in the pinned version. Upstream PR #642 adds it.

### Upstream Reuse
The operator asked on 2026-12-05 to reuse from upstream what is more efficient. Upstream is `the upstream project`, MIT licence. PRs #642, #644 and #648 and roadmap issue #638 were read with `gh` on 2026-12-05. All three PRs are open, with heads `ceceb3780d`, `2a13770211` and `8678cd53ef`. Only code that applies to the pinned `v0.8.6` tree is used.

| Piece | Upstream source | In the pinned tree | Decision | Size |
|-------|-----------------|--------------------|----------|------|
| A catch that keeps the error and logs one line | The microphone branch at `MeetingSession.swift:948-956`. It came with PR #636, merged on 2026-10-22, in commits `4070432da3` and `8206adba74`. The same two commits open the branch of PR #648 | Yes | Port the shape to the system branch a few lines above it | About 8 source lines, 1 hunk |
| A log append to a file in the support folder | `MeetingHookRunner.writeLog` at `MeetingHookRunner.swift:214-232`, commit `50a4963120` of PR #67 | Yes | Port the shape into a new fork file | About 25 source lines, no hunk in an upstream file |
| The failure reason as a diagnostics field | `MeetingSessionDiagnostics.MicDiarizationStats.error`, commit `8206adba74` of PR #636 | Yes | Not used. `diagnostics.json` is written only with the flag file, and the diffs of #644 and #648 leave that `guard enabled` line unchanged. A field there cannot fix the review's finding, and leaving it out removes every hunk from `MeetingSessionDiagnostics.swift` | 0 |
| A durable failed state with a retry | Commit `83163f7158` of PR #648: `MeetingSpeakerLabelingService.swift`, 492 added lines, with the outcomes `failed` and `timedOut` | No. It builds on the speaker identity model of commit `f81b5ed0b9`. A search of the pinned `Sources` for `MeetingSpeakerLabelingService`, `speakerBacklog` and `pendingSpeakerLabeling` finds nothing | Not ported | 0 |
| Speaker editing and owner recognition | PRs #642 and #644 | No | Nothing to port. Neither holds failure handling for system audio | 0 |
| The always-on record of the reason | None. No upstream branch writes the reason without the flag | - | Written fresh, on the ported append | Counted in the second row |

Roadmap issue #638 lists labels that survive a failed or timed out diarization, with a later retry, as an outcome upstream wants. That retry stays upstream's. This patch records the reason only.

**Attribution.** The fork README row for patch 0010 names both ported shapes with PR, commit and the MIT licence.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ sed -n 937p transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingSession.swift
            if let diarizationResult = try? await transcriptionCoordinator.diarizeSystemAudio(at: systemAudioURL) {
$ sed -n -e 155p -e 156p transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriptFormatter.swift
        if labelMap.count == 1 {
            return labelMap.values.first ?? fallback
$ grep -n 'static let maximumSpeakers' transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingRecordingTranscriber.swift
172:    static let maximumSpeakers = 128
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Catch the error of system audio diarization instead of dropping it, and log one stderr line through `ContentPrivacy.shared.logDescription`
- Append one line with the time and the privacy-safe reason to `meeting-diarization-failures.log` in the Skilled Transcriber support folder, with no diagnostics flag
- Keep every label rule as it is and prove that with the existing formatter tests

### Out of Scope
- Renaming speakers or a speaker table - upstream #638 and PR #642 own it, and the research eliminated a fork version
- Recognizing the owner's voice - upstream PR #644
- Speaker names in summary notes - upstream PR #648
- A change to the single-label rule - it is upstream's tested design
- A higher speaker cap - 128 distinct voices is not a case this setup meets
- A `diarize_system_audio` toggle - nothing fails without it, and it would be a third patch on `Models.swift`
- A banner or notification on failure - no existing channel shows one for the microphone side either, and a new one would touch more of the contested files
- A `systemDiarizationError` field in `diagnostics.json` - that file is written only when the flag file `MeetingDiagnostics.enabled` exists, so a field there is invisible by default
- A retry of failed labeling - upstream PR #648 builds it on a speaker model the pinned tree lacks

### Files to Change

Source paths are relative to the system folder. `$S` is `transcriber-app/native/TranscriberNative/Sources` and `$T` is `transcriber-app/native/TranscriberNative/Tests/TranscriberTests`. Line ranges are those of the pinned tree at `v0.8.6` with patches 0001 and 0002 applied.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `$S/TranscriberApp/MeetingSession.swift` | Modify | Lines 934-940, catch the error, log it and record it. One hunk |
| `$S/TranscriberApp/SystemDiarizationFailureLog.swift` | Create | An extension of `MeetingSessionDiagnostics` with `recordSystemDiarizationFailure`, which appends to the failure log without reading the diagnostics flag |
| `$T/MeetingSessionDiagnosticsTests.swift` | Modify | Three tests of the failure log, added to the existing suite |
| `scripts/fork.sh` | Modify | Two suites added to the test filter list |
| `transcriber-app/fork/README.md` | Modify | Patch row and patch count |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | `MeetingSession.swift` no longer calls `diarizeSystemAudio` with `try?`. The error is caught and kept. |
| REQ-002 | Dropped on 2026-12-05 by ADR-001. Was: the session diagnostics carry `systemDiarizationError`, a field that reaches disk only with the diagnostics flag file. |
| REQ-003 | Transcript labels are unchanged in every case. All tests in `TranscriptFormatterTests.swift` pass and `TranscriptFormatter.swift` has no hunk in the patch. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-004 | A failure writes one stderr line that starts with `[meeting] system diarization failed:` and holds no transcript text. |
| REQ-005 | A meeting still completes with a transcript when diarization fails. Remote lines are labelled `Others`, as today. |
| REQ-006 | A failure appends one line to `meeting-diarization-failures.log` in the Skilled Transcriber support folder, whether or not the flag file `MeetingDiagnostics.enabled` exists. The line holds the time and the privacy-safe description and no transcript text. A failed append never fails the meeting. |
| REQ-007 | `MeetingSessionDiagnostics.swift` has no hunk in the patch. The writer lives in the new file `SystemDiarizationFailureLog.swift`. |
| REQ-008 | The fork README row for patch 0010 names the upstream code the patch follows, with PR and commit, and the MIT licence. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `gate 'MeetingSessionDiagnosticsTests|TranscriptFormatterTests'` exits 0 and ends with a `passed` line.
- **SC-002**: After install point C a two-speaker call still shows `Speaker 1` and `Speaker 2`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Upstream PRs #642, #644 and #648 | #648 deletes the lines this patch changes and brings its own failed state | Keep the patch to one hunk in an upstream file. At the first repin after #648 lands, drop this patch |
| Risk | The catch changes control flow in the stop path of a recording | Med | The catch only stores the error. The code after it is unchanged, and a nil result already meant `Others` |
| Risk | The failure log grows without a limit | Low | One line of about 150 bytes per failed meeting. No rotation is added, and the fork README row says so |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: No added work on success. One string and one file append on failure.

### Security
- **NFR-S01**: The error text goes through `ContentPrivacy.shared.logDescription`, the same call the line at `MeetingSession.swift:928` uses.

### Reliability
- **NFR-R01**: A diarization failure never fails the meeting. The transcript falls back to `Others`.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: No system audio file: diarization does not run and nothing is written.
- Maximum input: More than 128 speakers: the cap throws, the log holds that reason and the transcript uses `Others`.
- Failure path: Diarizer unavailable: `diarizeSystemAudio` returns nil without an error and nothing is written.
- Failure path: The support folder cannot be written: the append fails, one stderr line says so and the meeting completes.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 4/25 | 1 changed and 1 new source file, about 85 lines with tests |
| Risk | 12/25 | One hunk sits in a 105 file upstream PR chain, and the edit is in the stop path of a recording |
| Research | 10/20 | Three research claims checked and two of them not adopted. Three upstream PRs read for reuse |
| **Total** | **28/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Does the operator mean renaming speakers when asking for speaker labeling? This plan does not include it. Upstream PR #642 adds it.
- Answered on 2026-12-05: build this phase now and reuse from upstream what the pinned tree holds. See ADR-001 in `decision-record.md`.
- Answered on 2026-12-05: the flag-only field is replaced by a log file the app always writes, and the decision gate in `tasks.md` is cleared.
<!-- /ANCHOR:questions -->

---
