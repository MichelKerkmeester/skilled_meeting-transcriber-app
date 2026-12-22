---
title: "Feature Specification: Phase 66: mic-bleed-transcript"
description: "The microphone route records the call through the laptop speakers and nothing removes that copy, so remote speech appears as long You lines. Anchor the echo reference, filter bleed after transcription with a tunable trigram and time window, cap mic line length, and repair stored meetings."
trigger_phrases:
  - "microphone bleed transcript"
  - "phase 66 mic bleed"
  - "you line duplicate of system audio"
  - "echo cancellation meeting transcript"
  - "repair transcript bleed"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 66: mic-bleed-transcript

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done, landed as 573d5d87. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit. Hidden install and manual checks deferred to the operator |
| **Created** | 2026-12-14 |
| **Branch** | main, landed as 573d5d87 |
| **Parent Spec** | ../spec.md |
| **Phase** | 66 of 66 |
| **Predecessor** | 065-meetings-folders-navigation |
| **Successor** | None |
| **Handoff Criteria** | This packet validates with `RESULT: PASSED`, the operator answers the open questions on default-on filtering and on the repair default, and the build plan names every file, line, test and record it will touch. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the microphone route of a meeting recording and the transcript it produces. It covers the echo reference in `meeting-neural-aec.swift`, the join point in `transcript-reconciler.swift`, the line cap in `transcript-formatter.swift`, one new filter file, one new repair service, one new `transcriber-cli` command, two new command paths on the app side, and the tests, catalog, playbook and skill references.

It does **not** change the recording format, the retained `.m4a`, the system tap, the transcription model, the summary pipeline, the notes, the folders or the meeting list. It does not touch packet 062's capture-mode engine except to name the one resolution it needs.

**Dependencies**:
- The measured meeting in section 2, taken by the orchestrator from `transcriber-cli`. No session reads the meeting itself.
- Packet `062-capture-mode-switch` for the In person mode that item (d) hangs on, and the session API it already added.
- `scripts/fork.sh` `TEST_FILTERS` for every suite this packet adds or extends.
- `MeetingAecDiagnosticsSnapshot` (`meeting-session-diagnostics.swift:187`) for the runtime facts this packet cannot measure statically.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement

The microphone route of a 14-minute video call recorded the call through the laptop speakers, and nothing in the tree removes that copy, so the far side of the call is printed twice: once under the speaker who said it, once under You. The transcript has 45 lines. The system route holds Speaker 1 to Speaker 4 across 32 lines and six short Others lines. The microphone route holds seven lines labelled You, and three of them are 2,798, 2,305 and 1,892 characters long, starting at 00:00:13, 00:07:35 and 00:11:02. Each spans minutes while the system route has many turns in the same window, and several You lines share a timestamp with a system line.

The audio-side cause is echo through the laptop speakers, with no headphones, that echo cancellation did not remove. The transcript-side cause is that nothing in the tree removes the copy either. One You line then chains for minutes because the microphone route has a single label, so nothing breaks a line at a speaker change.

The user reads "a whole block unassigned where multiple people were talking". The block is not a long turn by one person. It is the far side of the call, recorded twice.

### The User's Words (verbatim, 2026-12-14)

> "check most recent meeting transcription there is a whole block unassigned where multiple
> people were talking"

That sentence is the whole report: the block is described as unassigned, and as several
people talking. Section 4 answers both halves, and Q2 and Q3 name the two decisions the
fix needs from the operator.

### Purpose

Make the microphone route show what the room actually said. Stop the bleed where the audio path allows it, drop or mark the bleed that survives transcription while keeping the user's own speech, cut long microphone lines into readable pieces, and give the stored meetings a repair path that does not require recording the meeting again.

<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Taken by the orchestrator through `transcriber-cli meetings get`, not by this session:

```text
lines                     45
system route              38 lines in total: 32 with Speaker 1 to Speaker 4, 6 short Others lines
mic route                 7 lines, all labelled You
You line 1                2,798 characters, starts 00:00:13
You line 2                2,305 characters, starts 00:07:35
You line 3                1,892 characters, starts 00:11:02
words, mic route          1,702
words, system route       1,010
mic trigrams also in system  32.8 percent
shared timestamps         several You lines start on a system line's timestamp
```

Code evidence from the tree, run before this packet was written:

```text
$ grep -rn "setVoiceProcessingEnabled" native/sources
(no matches)

$ grep -rn "setPrefersEchoCancelledInput\|isVoiceProcessing" -i native/sources
(no matches)

$ grep -rn "trigram\|bleed" -i native/sources
cohere-transcribe-backend.swift:14   trigram index inside the ASR token merge, not a route filter
audio-route-controller.swift:96      ducking comment about speaker bleed, not a transcript filter
(no transcript-level bleed filter)
```

The fields below are what the app's own meeting diagnostics would print for the measured meeting. They are the check this packet uses to tell "the echo section ran and was misaligned" apart from "no echo section ran": `aec.processor`, `aec.missingReferenceFrames`, `aec.partialReferenceFrames`, `aec.currentDelayMs`, and `micDiarization.localSpeakers` with `micDiarization.error` (`meeting-session-diagnostics.swift:187-213`). A `localSpeakers` of 1 and no error means the diarizer found one voice, not that it failed.

<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- One new pure module, `microphone-bleed-filter.swift`, with the configuration, the trigram matcher and the result counts.
- `transcript-reconciler.swift`: one call into the filter, a configuration parameter with a default, and the counts on `ReconciledTranscriptInputs`.
- `transcript-formatter.swift`: a character cap and a duration cap on consolidation, splitting on sentence boundaries with interpolated times.
- A shared sentence splitter extracted from `MicTurnNormalizer`.
- `meeting-neural-aec.swift` and `meeting-session.swift`: host-time anchored streams and a delay estimate for the active processor.
- A default-off voice-processing experiment on the meeting input graph.
- One settings definition for the filter, one for its threshold.
- `transcriber-cli meetings repair-transcript` with dry run, two modes, refusal guards and a transcript backup.
- The app's Repair transcript action and its progress and result.
- Tests, feature catalog, manual playbook, changelog, fork marker, `ARCHITECTURE.md`, and the skill's `improving-meetings.md`, `cli-capabilities.md`, `history-and-open-items.md` and `references/user-guide.md`.

### Out of Scope

- Removing the bleed from the retained `.m4a`. The recording keeps what it recorded; only the transcript is repaired.
- A re-encode or a re-mix of the two channels.
- A schema change. The filter counts go into the existing diagnostics payload and the repaired transcript overwrites `raw_transcript`.
- The system tap, the system route's diarization, and the summary.
- Automatic repair of the back catalogue without the operator's yes.
- Packet 062's own files, beyond the one resolution it must expose.

<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:root-cause -->
## 4. ROOT CAUSE IN THE TREE

Five independent facts, each confirmed by reading the source. Separately, none is a bug; together they produce the reported transcript.

### 4.1 No operating system echo cancellation is enabled

The meeting microphone is `RouteAwareMeetingMicRecorder` (`meeting-mic-recording.swift:208`). With the input on Automatic it runs `StreamingMicRecorder`, which installs an `AVAudioEngine` input tap and starts the engine (`streaming-mic-recorder.swift:262-278`, tap through `TranscriberAudioGraphInstallInputTap`, exception bridge `audio-graph-exception-bridge/AudioGraphExceptionBridge.m:79`). A chosen input device runs `AudioQueueInputRecorder` instead (`audio-queue-input-recorder.swift:34`), which has no voice-processing unit at all.

`AVAudioEngine.setVoiceProcessingEnabled` appears nowhere in `sources/`. The only echo section is the neural one, `MeetingNeuralAec` (`meeting-neural-aec.swift:106`), preloaded at `meeting-session.swift:464` and called on every mic block at `meeting-session.swift:1487`. It loads `LocalVQEAudioProcessor` first and falls back to DTLN (`meeting-neural-aec.swift:155-186`); with no processor loaded it passes the raw mic through (`meeting-neural-aec.swift:233-237`). The build prints its LocalVQE runtime check because `scripts/fork.sh` verifies the packaged local VQE files, not because the meeting used it.

So the app has exactly one echo stage, and it is a learned suppressor, not the OS voice-processing unit. That stage can leave a residual that a speech recognizer still transcribes as words. That is the audio-side cause, and the diagnostics snapshot is what confirms it per meeting.

What LocalVQE is, in this tree: a local neural voice-enhancement model, the `localvqe-v1.2-1.3M-f32.gguf` file whose sha256 is checked at load (`local-vqe-processor.swift:34-113`), run on the CPU through `liblocalvqe` and the C bridge (`sources/local-vqe-bridge/LocalVQEBridge.c`), in 256-sample frames at 16 kHz (`local-vqe-processor.swift:196-200`). It is not a service and makes no network call. Where it runs: `MeetingNeuralAec.preload` (`meeting-neural-aec.swift:155-186`) loads it as the preferred `MeetingAecProcessor`, and every cleaned mic frame goes `processStreamingMic` to `processQueuedFrames` to `LocalVQEAudioProcessor.processFrame(mic:reference:)` (`meeting-neural-aec.swift:256-308`, `local-vqe-processor.swift:214-239`), with the system tap audio as the reference. Whether it is on by default: yes. `MeetingAecProcessorSelection.environmentDefault` returns `.production` unless `TRANSCRIBER_AEC_PROCESSOR` is `dtln` or `localvqe-strict` (`meeting-neural-aec.swift:88-103`), `preload` is called before the meeting pipeline starts (`meeting-session.swift:464`), and DTLN is the fallback, not the first choice. The build's LocalVQE line is `verify_app`'s packaging check for the runtime files (`scripts/fork.sh`), so it proves the app *can* load the processor, not that a given meeting did. `aec.processor` in the diagnostics is the field that says which one ran.

### 4.2 The echo reference is position assumed, not measured

`feedSystemSamples` starts the system timeline at its own first callback (`meeting-neural-aec.swift:213-222`) and the mic timeline starts at zero in `processStreamingMic` (`meeting-neural-aec.swift:225-241`). Neither is anchored to host time, although the session already carries it: `audio.startFrame` for the mic and `screenStart` from `mach_absolute_time()` for the system (`meeting-session.swift:1483-1495`).

`referenceDelaySamples` returns zero for the local VQE processor (`meeting-neural-aec.swift:251-254`), and the test at `meeting-neural-aec-tests.swift:208-220` pins that choice: the reference frame is taken at the mic frame's own position. When the tap starts after the mic, or when the tap's buffer offset differs from the input's, every reference frame for the whole meeting is shifted by that constant. `systemFrame(forMicFrameStartingAt:)` then returns a frame that is near the echo, or a zero frame (`meeting-neural-aec.swift:322-351`), and a neural suppressor given a misaligned reference removes much less.

The delay estimator that would fix this exists (`MeetingAecDelayEstimator`, `meeting-neural-aec.swift:574-592`). It still runs for local VQE and records its observations, but the zero-delay branch means its result is applied for DTLN only.

### 4.3 Nothing after transcription removes the duplicate

`TranscriptReconciler.shouldKeepMicTurn` is the intended hook and it is a no-op guard (`transcript-reconciler.swift:172-180`):

```text
/// Preserve-first: keep all non-empty mic turns. System capture is the
/// remote source of truth; deleting a real local turn is irreversible.
private static func shouldKeepMicTurn(...) -> Bool {
    guard !overlappingSystemTurns.isEmpty else { return true }
    return !normalizedText(micTurn.text).isEmpty
}
```

Every non-empty mic turn survives. `dedupeSystemSegments` (`transcript-reconciler.swift:228-257`) deduplicates system against system only, and only for segments under 12 visible characters with token containment at or above 0.67, so it never looks at the mic route.

The formatter is explicitly source agnostic (`transcript-formatter.swift:26-28`) and the test at `transcript-formatter-tests.swift:148-169` pins that no text-based bleed filtering happens there. The reconciler tests at `transcript-reconciler-tests.swift:13-31`, `33-53` and `55-79` pin preserve-first for overlapping, substantive and ambiguous mic turns. The planned filter keeps all four of those tests green without an edit: the first turn is two words and sits under the word floor, the second shares no trigram, the third is far below the ratio, and the formatter test is unaffected because the filter runs upstream. What changes is the principle ("no text-based filtering"), not those assertions; section 8 states the change and the tests gain the duplicate case beside them.

### 4.4 The echo makes short chunks, but the line has no cap

The VAD cuts a meeting chunk at 5 seconds and defers a cut during speech by at most 3 more (`streaming-vad-controller.swift:49-59` and `163-194`). Each mic chunk is transcribed on its own (`meeting-session.swift:1544-1606`) and normalised with `MicTurnNormalizer` (`mic-turn-normalizer.swift:13-38`), which merges adjacent timed segments across 0.35 seconds (`mic-turn-normalizer.swift:9`).

Two later passes chain those chunks. The reconciler merges mic turns across a 0.35 second gap (`transcript-reconciler.swift:40` and `217`). The formatter then consolidates consecutive same-speaker segments across a 2.0 second gap, with no character limit and no duration limit (`transcript-formatter.swift:100-133`). All mic lines carry the same label, so the chain never breaks:

```text
if let localDiarization = SpeakerAttribution.localDiarization(...) { ... }
else { taggedMic = displayMicSegments.map { TaggedSegment(segment: $0, speaker: "You") } }
```

(`transcript-formatter.swift:33-46`, label at line 45.)

With continuous bleed the mic never falls silent for 2 seconds, so three minutes of 5 second chunks become one line. That is the mechanical answer to why one You line reaches 2,798 characters: not a long VAD chunk, but a long chain of short chunks under a single label and no cap. The three starts at 00:00:13, 00:07:35 and 00:11:02 are most likely the three places that chain broke, where the microphone went quiet for more than 2 seconds. The transcript cannot distinguish that from a speaker change, which is the point: the mic route has no speaker change to break on.

### 4.5 The mic route is labelled You unless diarization finds two local voices

`diarizeMicrophoneAudio` defaults to `false` (`models.swift:2343`) and is turned on by the "Identify in-room speakers" toggle (`settings-definitions.swift:643`). When it is on, the session records a whole-meeting copy of the **cleaned** mic (`meeting-session.swift:1410-1421` and `1538`) and diarizes it after capture (`meeting-session.swift:977-995`). Its segments reach the formatter only when more than one speaker has at least 5 seconds (`speaker-attribution.swift:18-40`), otherwise `localDiarization` is nil and every mic line is You.

So a mic route of remote bleed is mislabelled twice: first as the local user, then as one person, because the bleed is the far side and there is no local speaker change to find. Running diarization on the mic cannot fix this transcript: it would either find the remote voices and label them as local speakers, or find one mixed voice and keep You. The fix has to remove the bleed before attribution, or attribute by route.

### 4.6 What this means for the fix order

The transcript-level duplicate is guaranteed by code. The audio-level residual is probable and measurable through diagnostics. Therefore the deterministic fix is a filter after transcription, the visible fix is a line cap, and the root-cause fix is reference alignment and, if measurement supports it, OS voice processing. Section 5 turns that into requirements and `plan.md` into a ranked build order.

<!-- /ANCHOR:root-cause -->

---

<!-- ANCHOR:requirements -->
## 5. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | A pure filter between transcription and formatting drops a microphone sentence when its word trigrams match the system words in a padded time window at or above a configurable overlap ratio, with a word floor; the counts are returned and logged. |
| REQ-002 | The user's own speech survives: a mic sentence with no match, a short backchannel under the word floor, and an unrelated overlapping turn are kept, each pinned by a test. |
| REQ-003 | No transcript line exceeds a character cap or a duration cap; a split falls on a sentence boundary and the interpolated timestamps stay monotonic. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-004 | The echo reference is anchored to host time, and the delay estimate applies to the active processor, with tests for a late tap and a late mic. |
| REQ-005 | `AVAudioEngine` voice processing is available as a measured experiment behind a default-off flag, with a recorded verdict and no change to the default path until the verdict is read. |
| REQ-006 | The filter switch and its threshold are one settings definition each, declared once and read back through `AppConfig`, following the Finite Settings rules. |
| REQ-007 | `transcriber-cli meetings repair-transcript` supports dry run, a filter mode and a recording mode, refuses an unsafe drop or a missing two-channel recording, and backs up the old transcript before writing. |
| REQ-008 | The app offers the same repair with progress and a kept-versus-dropped result, and does not regenerate the summary. |
| REQ-009 | An In person capture diarizes the mic by default once packet 062 lands, without changing the stored global setting. |
| REQ-010 | The diagnostics carry the filter counts and the reference state; the catalog, playbook, changelog, fork marker, architecture note and skill references follow the change. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 6. SUCCESS CRITERIA

- **SC-001**: On the synthetic bleed fixture, the filter drops every injected echo sentence and keeps every injected local sentence, with the counts reported, at the default threshold and at both sides of the boundary.
- **SC-002**: A chained mic run of 60 chunks produces lines no longer than the cap, each starting at a monotonic time, with the text unchanged when the lines are joined.
- **SC-003**: A meeting recorded with the tap starting late keeps its reference aligned, proven by a test with a 400 ms start skew and by `aecDelayEstimate` on a new recording.
- **SC-004**: `transcriber-cli meetings repair-transcript <id> --dry-run` prints the same counts as `--apply` would, `--apply` writes a backup and one transcript change, and a second apply is a no-op.

<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 7. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | The filter deletes a real local turn that happened to repeat the far side | Lost speech, which is irreversible | Word floor of 4, a padded window, a 0.6 default ratio, sentence granularity rather than whole turns, counts in diagnostics, and a per-meeting report the operator can see |
| Risk | Enabling `setVoiceProcessingEnabled` changes the input format, adds gain control, and can degrade diarization or the live transcript | Worse audio on every meeting | Default off behind a flag; measured with the playbook fixture; only promoted after the verdict |
| Risk | Reference re-anchoring changes the delay for the working DTLN path | A regression where echo cancellation already works | Keep the estimator and its candidate table; tests pin the DTLN delay as well as the local VQE delay |
| Risk | The repair writes `raw_transcript` | A wrong repair is hard to see | Dry run, a timestamped sidecar backup, a compare-and-swap on the old text, a refusal above the drop guard, and no summary change |
| Risk | The back catalogue has 127 imported meetings, and a stored recording need not be a two-channel capture | Recording mode cannot run on every stored meeting | Filter mode works on the stored transcript; state the limit in the report; never touch a meeting unasked |
| Risk | The existing tests pin preserve-first and no text filtering | A green gate that hides a behavior change | The filter keeps the four named tests green by construction; add the duplicate case beside them, keep the preserve configuration, and record the principle change in the skill history (Q3) |
| Dependency | Packet 062 capture-mode-switch | Item (d) cannot land before the In person mode does | Item (d) is a separate task, listed last, and does not block the rest |
| Dependency | `MeetingAecDiagnosticsSnapshot` from a real recording | The audio cause cannot be closed by reading code | Read the snapshot of one new recording with the operator's yes; no session reads a stored meeting |

<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS

- **Q1. Headphones first?** Does the operator accept wearing headphones as the immediate mitigation for calls, with the code fixes aimed at the back catalogue and at meetings without headphones? This changes the priority of item (a), not its content.
  **Answer:** Yes. Default taken under the overnight directive, 2026-12-17: headphones are the immediate mitigation for calls, with the code fixes aimed at new meetings and the back catalogue, as `references/improving-meetings.md` and `references/user-guide.md` say.
- **Q2. Default-on filter?** The plan proposes on by default, threshold 0.6, word floor 4, with a per-meeting count. Is that acceptable, or must the first release ship it off and let the operator enable it after seeing the counts?
  **Answer:** On by default, threshold 0.6, word floor 4, 0.75 second padding and a per-meeting count in the log and diagnostics. Default taken under the overnight directive, 2026-12-17, as implemented in `BleedFilterConfiguration.default` and `AppConfig.microphoneBleedFilterEnabled`.
- **Q3. The "no text filtering" principle.** The four named tests stay green by construction, but the tree gains its first text-based filter on the mic route, which reverses the principle stated at `transcript-formatter-tests.swift:148-169` ("Capture/transcription owns source validity"). Is that principle change acceptable, with the word floor, the time window and the ratio as the guard rails? The change goes in the skill history either way.
  **Answer:** Accepted with the word floor, the time window and the ratio as guard rails. Default taken under the overnight directive, 2026-12-17. The principle change, the guard rails and why the four original tests stay green by construction are recorded in `references/history-and-open-items.md` at commit `573d5d87`, and this closing records commit appends the 2026-12-17 landing row.
- **Q4. Repair default?** Filter mode is cheap but coarse, because consolidation already destroyed chunk boundaries; recording mode is exact but costs a full two-channel re-transcription and needs the `.m4a`. Which is the default in the app's Repair transcript item?
  **Answer:** Filter mode is the default in the app's Repair transcript item and in `transcriber-cli`, and recording mode stays available for a saved two-channel recording. Default taken under the overnight directive, 2026-12-17.
- **Q5. Where does a repaired transcript live?** The plan overwrites `raw_transcript` with a sidecar backup, which needs no schema change. A versioned field would keep both in the database and needs a migration. Does the operator want the versioned form?
  **Answer:** Keep the plan's design. Overwrite `raw_transcript` after a timestamped sidecar backup with no schema change and no versioned field. Default taken under the overnight directive, 2026-12-17.
- **Q6. In person diarization (item d).** When packet 062 lands, should In person default to mic diarization on, or ask once per meeting? The global stored setting stays as the operator set it either way.
  **Answer:** In person defaults microphone diarization on for that meeting only, with no prompt, while the stored global setting stays as the operator set it. Default taken under the overnight directive, 2026-12-17, as `MeetingMicDiarizationResolution.resolve` implements.
- **Q7. Which echo processor ran?** The diagnostics snapshot of the measured meeting was not read here. Item (a) needs `aec.processor` and `aec.missingReferenceFrames` from one recording before its verdict is written. If local VQE was not loaded, the first fix is packaging, not alignment.
  **Answer:** No stored meeting snapshot was read by a session. Default taken under the overnight directive, 2026-12-17: the code anchors both streams to host time and applies the delay estimate to the active processor, and the diagnostics carry `aec.processor`, the reference frame counters, the delay observations and the filter counts. The operator reads those fields on a new fixture recording in the gitignored `scratch/manual.md`.
- **Q8. Summary impact.** A repaired transcript can disagree with the stored summary, which was written from the bleed. Does the operator want the repair to offer a re-summary, or to leave the summary alone and say so?
  **Answer:** Leave the summary alone and say so. Default taken under the overnight directive, 2026-12-17. The repair never changes the summary, and `references/improving-meetings.md` and `references/user-guide.md` say to ask for a re-summary separately if the operator wants one.

### Recorded answers (2026-12-17)

| ID | Recorded answer | Kind | Date |
|----|-----------------|------|------|
| Q1 | Headphones are the immediate mitigation for calls, with the code fixes aimed at new meetings and the back catalogue | Default taken under the overnight directive | 2026-12-17 |
| Q2 | On by default, threshold 0.6, word floor 4, 0.75 second padding and a per-meeting count in the log and diagnostics | Default taken under the overnight directive | 2026-12-17 |
| Q3 | Accept the first text-based filter on the microphone route with the word floor, time window and ratio as guard rails, recorded in the skill history | Default taken under the overnight directive | 2026-12-17 |
| Q4 | Filter mode is the default in the app and `transcriber-cli`, recording mode stays available for a saved two-channel capture | Default taken under the overnight directive | 2026-12-17 |
| Q5 | Overwrite `raw_transcript` after a timestamped sidecar backup, no schema change and no versioned field | Default taken under the overnight directive | 2026-12-17 |
| Q6 | In person defaults microphone diarization on for that meeting only while the stored global setting stays unchanged | Default taken under the overnight directive | 2026-12-17 |
| Q7 | No stored snapshot was read by a session. The diagnostics carry the processor, reference frame counters, delay observations and filter counts, and the operator reads a new fixture recording in `scratch/manual.md` | Default taken under the overnight directive | 2026-12-17 |
| Q8 | Leave the summary alone and say so, with a re-summary a separate ask | Default taken under the overnight directive | 2026-12-17 |

All eight questions take the spec's recommended default, recorded as default taken under the overnight directive, 2026-12-17.

<!-- /ANCHOR:questions -->

---

<!-- ANCHOR:complexity -->
## 9. COMPLEXITY

Level 2. The non-test code is about 470 lines across six files: the filter and its configuration (about 150), the line cap and the shared sentence splitter (about 70), the reference anchoring (about 80), the repair service and its store write (about 90), the CLI command (about 60), and the two settings and the In person resolution (about 20).

The risk is not the volume. It is the three places where a wrong decision is hard to see: a filter that drops a real turn, a reference that is shifted by a constant, and a repair that writes over the only copy of a transcript. Each gets a test that fails for that reason alone, and the repair gets a backup and a refusal guard.

<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:context -->
## 10. CONTEXT

The reported state is one screenshot, `context/CleanShot 2026-12-14 at 13.19.48.png`: a
"You" bubble from 00:00:13 holding several minutes of several people's speech. It lives in
`context/` and is local-only, because it shows a real transcript; `context/README.md`
describes it and the rule. It is evidence for the shape of the defect, not fixture data.

The measured counts in section 2 came through `transcriber-cli meetings get`, not from this
screenshot. No test, catalog entry, playbook scenario or committed file may quote the
screenshot's text, and the synthetic bleed fixture is built from invented sentences.

<!-- /ANCHOR:context -->
