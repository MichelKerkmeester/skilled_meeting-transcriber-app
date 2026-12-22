---
title: "Feature Specification: Phase 9: chunk-rotation-word-splits"
description: "Meeting audio is cut into chunks every five seconds even in the middle of a word, and the two halves come back as two words."
trigger_phrases:
  - "chunk rotation word splits"
  - "phase 9 chunk rotation word splits"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 9: chunk-rotation-word-splits

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the recC lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-05 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 9 of 10 |
| **Predecessor** | 008-speaker-labels-diarization-signal |
| **Successor** | 010-meeting-chat-cap-stop-words |
| **Handoff Criteria** | `transcriber-app/fork/patches/0011-defer-forced-chunk-rotation-to-speech-end.patch` is saved and applied to the tree, the gate filter `StreamingVadControllerTests` passes and `bash scripts/fork.sh build` ends with its `ok` line |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 9** of the Skilled Transcriber app fork improvements specification. It covers research items the words split mid-transcript item and ships as one fork patch.

**Scope Boundary**: `StreamingVadController.swift` and its test file. The three text join helpers and `MeetingSession.swift` stay untouched.

**Dependencies**:
- Phase 008 only for patch order
- The FluidAudio package's streaming VAD events, already used by the controller

**Deliverables**:
- Patch file `transcriber-app/fork/patches/0011-defer-forced-chunk-rotation-to-speech-end.patch`, saved with `git diff --full-index` on top of every earlier patch
- Test filter `StreamingVadControllerTests` added to the gate in `scripts/fork.sh`
- Patch row in `transcriber-app/fork/README.md` section 2

**Patch decision for files shared with patch 0001**: Not applicable. This phase touches neither `TranscriberController.swift` nor `Models.swift`.

**Upstream overlap**: #413, `Diarization chunk boundaries split words mid-token in meeting transcripts`, and #526, whose first half is spaces inserted inside words in long meetings. Both are open. An upstream fix for either would most likely land in the same file.

**Repin conflict risk**: Medium. `StreamingVadController.swift` is absent from the file lists of #642, #644 and #648 as read on 2026-12-05, so the speaker stack does not collide. An upstream fix for #413 or #526 would, and it would also make this patch unnecessary.

**User-visible check after install**: Record a meeting of five minutes or more with long stretches of continuous speech. Read the transcript for words broken by a space, such as a long word split in two. None should appear at chunk boundaries. The live transcript may lag up to three seconds more than before.

**Worth patching**: Yes, if the cause holds. The cause is inferred from the code and not yet measured. The first Setup task is a test that shows the mid-speech cut. If that test does not fail today, stop and re-plan.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
`StreamingVadController` rotates the audio chunk when speech ends, and also every 5 seconds whatever is being said (`StreamingVadController.swift:38-47,139-153`). A forced cut in the middle of a word hands half the word to one transcription call and half to the next. The halves come back as two tokens, and the join helpers put a space between them (`TranscriptFormatter.swift:186-202`). `shouldConcatenateDirectly` glues some short pairs back together, only when both halves total 8 characters or fewer (`TranscriptFormatter.swift:171-184`).

### Purpose
A forced chunk cut waits for the next end of speech, within a hard limit, so a word is transcribed whole.

### Research Claims Checked
- The research left open where the chunker that produces mid-word splits is. It is `StreamingVadController`: `minChunkDuration` 3.0 and `maxChunkDuration` 5.0 at lines 40-42, and the forced rotation in `handleMaxDurationTimer` at lines 139-153. `MeetingSession.swift:1357-1377` wires one controller for the microphone and one for system audio.
- That the forced cut is THE cause of the split words in #413 and #526 is INFERRED from reading the cut and the join. It was not measured. What would confirm it: a test that feeds continuous speech and sees a boundary at the maximum duration, and a recording whose stderr line `[vad] max chunk duration reached, forcing rotation` lines up with a split word.
- The research says the join helper is duplicated in two types. It is in three: `TranscriptReconciler.swift:332`, `TranscriptFormatter.swift:186` and `MicTurnNormalizer.swift:174`. The research is right that a smarter join is the wrong fix, because the missing information is at the cut.
- `shouldConcatenateDirectly` at `TranscriptFormatter.swift:171-184` already repairs short splits and can also glue two real short words together when they arrive within 0.35 seconds. This phase does not touch it.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ sed -n -e 40p -e 42p transcriber-app/native/TranscriberNative/Sources/TranscriberApp/StreamingVadController.swift
            minChunkDuration: 3.0,
            maxChunkDuration: 5.0,
$ grep -c 'speechStart' transcriber-app/native/TranscriberNative/Sources/TranscriberApp/StreamingVadController.swift
0
$ grep -rn 'private static func joinText' transcriber-app/native/TranscriberNative/Sources/TranscriberApp | cut -d: -f1 | sed 's#.*/##'
TranscriptReconciler.swift
TranscriptFormatter.swift
MicTurnNormalizer.swift
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Track whether speech is active from the VAD's start and end events
- When the maximum duration is reached during speech, mark a pending cut instead of cutting
- Cut at the next end of speech, or after a hard limit of the maximum duration plus 3 seconds
- Keep the immediate cut when the maximum duration is reached during silence

### Out of Scope
- A smarter text join - the research eliminated it, because the information needed is at the cut
- Overlapping chunks with text de-duplication - a larger change to `MeetingSession.swift`, which the speaker stack rewrites
- A change to `shouldConcatenateDirectly` - it would add `TranscriptFormatter.swift`, which is in #642, #644 and #648, to this patch
- A config key for the durations - nothing asks for one and the test initializer already takes both values

### Files to Change

Source paths are relative to the system folder. `$S` is `transcriber-app/native/TranscriberNative/Sources` and `$T` is `transcriber-app/native/TranscriberNative/Tests/TranscriberTests`. Line ranges are those of the pinned tree at `v0.8.6` with patches 0001 and 0002 applied.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `$S/TranscriberApp/StreamingVadController.swift` | Modify | Lines 17-25 state, 32-60 hard limit value, 139-153 deferred cut, 196-218 speech tracking and cut at speech end |
| `$T/StreamingVadControllerTests.swift` | Modify | Tests for the deferred cut, the hard limit, the silent case and speech tracking |
| `scripts/fork.sh` | Modify | `StreamingVadControllerTests` added to the test filter list |
| `transcriber-app/fork/README.md` | Modify | Patch row and patch count |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | When the maximum chunk duration is reached while speech is active, no boundary is emitted at that moment. The boundary is emitted at the next end of speech. |
| REQ-002 | A pending cut is forced after the maximum duration plus 3 seconds when speech never ends, so a chunk is at most 8 seconds long with the shipped values. |
| REQ-003 | When the maximum duration is reached during silence, the boundary is emitted at once, as today. |
| REQ-004 | The five existing tests in `StreamingVadControllerTests.swift` pass: single flight, buffering before state, boundary on speech end, stale results after restart and stale drainer. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-005 | Speech state resets on `start` and `stop`, so a pending cut never carries into the next recording. |
| REQ-006 | No file other than `StreamingVadController.swift` and its test file has a hunk in the patch. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `gate 'StreamingVadControllerTests'` exits 0 and ends with a `passed` line.
- **SC-002**: After install point C a transcript of five minutes of continuous speech shows no word split at a chunk boundary.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | The name of the VAD's speech start event in FluidAudio | UNKNOWN until the package source is read. The controller uses `.speechEnd` today | The first Setup task reads the event type from the checked-out package. If there is no start event, track activity from the result's probability or state instead and record the choice |
| Risk | The inferred cause is wrong and words still split | Med | The first Setup test shows the mid-speech cut before any change. The manual check after install is the real proof |
| Risk | Longer chunks delay the live transcript | Low | The delay is bounded at 3 seconds by the hard limit |
| Risk | Noise keeps speech active, so every cut waits for the hard limit | Low | The result is 8 second chunks, which still bounds latency and memory |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: A chunk is at most the maximum duration plus 3 seconds. With the shipped values that is 8 seconds.

### Security
- **NFR-S01**: N/A for security: the controller handles audio samples in memory and writes nothing.

### Reliability
- **NFR-R01**: A VAD error leaves the timer path working: the hard limit still forces a cut.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: No audio: no events arrive, speech is not active and the timer cuts at once, as today.
- Maximum input: Speech that never ends: one cut every 8 seconds.
- Failure path: A stop during a pending cut clears it.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 7/25 | 1 source file, about 110 lines with tests |
| Risk | 10/25 | Changes how every meeting's audio is cut, with timer and lock interplay |
| Research | 12/20 | The cause is inferred, an event name is unknown and the research never found this file |
| **Total** | **29/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Does the forced cut explain the split words the operator sees? INFERRED. The Setup test and the manual check answer it.
- What is the VAD's speech start event called? UNKNOWN until the FluidAudio source is read in Setup.
<!-- /ANCHOR:questions -->

---
