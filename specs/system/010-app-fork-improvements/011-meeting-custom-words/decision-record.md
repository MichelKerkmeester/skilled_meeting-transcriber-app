---
title: "Decision Record: Phase 11: meeting-custom-words"
description: "The four design decisions of the meeting vocabulary phase and the operator decision of 2026-12-05 that opened it."
trigger_phrases:
  - "meeting custom words decision record"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/011-meeting-custom-words"
    last_updated_at: "2026-12-05T13:40:00Z"
    last_updated_by: "plan-author"
    recent_action: "Recorded the design decisions of the phase"
    next_safe_action: "Implement the phase against the plan"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "plan-011-meeting-custom-words"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Decision Record: Phase 11: meeting-custom-words

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

Paths are relative to `transcriber-app/native/TranscriberNative/Sources/TranscriberApp` unless a row says otherwise. Line numbers were read at the pin `v0.8.6` with patches 0001 and 0002.

---

<!-- ANCHOR:adr-001 -->
## ADR-001: Replace after stitching, on the formatted transcript, line by line

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-05 |
| **Deciders** | The planning session, for the operator's review |

---

<!-- ANCHOR:adr-001-context -->
### Context

Meetings skip the dictionary on purpose (`TranscriptionRuntime.swift:1567,1626`). Both pipelines compare chunk texts: `MeetingRecordingTranscriber.removingOverlap` at `MeetingRecordingTranscriber.swift:261-276` and `dedupeSystemSegments` at `TranscriptReconciler.swift:222-250`. The formatter then joins the segments of one speaker into one line (`TranscriptFormatter.swift:97-125`) and writes `[HH:mm:ss] Speaker: text` (line 70). The matcher splits on spaces only (`TranscriberCore/CustomWordMatcher.swift:89`).

### Constraints

- Stitching and reconciliation must read the engine's own text
- A timestamp, a speaker label and a line break must survive
- `MeetingSession.swift`, `TranscriberController.swift` and `AudioFileImportController.swift` are in upstream PRs #642, #644 and #648, so each hunk stays small
<!-- /ANCHOR:adr-001-context -->

---

<!-- ANCHOR:adr-001-decision -->
### Decision

**We chose**: One pure function, `MeetingVocabulary.apply(to:customWords:)`, called on the final transcript string in the three places that save a meeting transcript.

**How it works**: The function splits the transcript on line breaks, sets each line's timestamp and speaker prefix aside, runs `CustomWordMatcher.apply` on the rest and joins the lines again. The live session calls it on the output of `TranscriptFormatter.merge` (`MeetingSession.swift:1025-1031`), re-transcription on `diarization.transcript` (`TranscriberController.swift:7193`) and audio import on its diarized transcript (`AudioFileImportController.swift:195-215`). The segments that the reconciler and the formatter receive are never changed. Re-transcription runs in a task on the main actor (`TranscriberController.swift:7104`), so it awaits `MeetingVocabulary.applyOffMain`, which runs the same function in a detached task. The final review of 2026-12-05 added this, after its scratch run took 2.0 seconds for 37,500 words against 101 entries. The live session and the import already run off the main actor.
<!-- /ANCHOR:adr-001-decision -->

---

<!-- ANCHOR:adr-001-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Formatted transcript, line by line** | Sees joined lines, so a two-word entry matches across two segments. Three one-line hooks | The text the store keeps is the replaced text | 9/10 |
| Each reconciled segment before the formatter | One hook in `MeetingSession.swift` | Misses a phrase that straddles two segments. Re-transcription and import return no such segments | 5/10 |
| The whole transcript through the matcher | No new code | Measured: the line break and the next timestamp are lost and a speaker label is replaced | 0/10 |
| Each chunk before reconciliation | Live captions need no extra hook | Breaks the overlap match and the duplicate check. Upstream skips it for that reason | 1/10 |

**Why this one**: It is the only option that keeps stitching on the engine's text and still sees whole lines.
<!-- /ANCHOR:adr-001-alternatives -->

---

<!-- ANCHOR:adr-001-consequences -->
### Consequences

**What improves**:
- Names and terms are corrected in the saved transcript and in the notes written from it
- Re-transcription and import behave like a live meeting

**What it costs**:
- The saved transcript no longer holds the engine's spelling. Mitigation: the retained recording re-transcribes it
- A fuzzy match can replace an ordinary word. Mitigation: each entry's threshold, which phase 002 makes honest up to 95 percent

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A line prefix in a shape the pattern does not know is treated as text | L | Such a line is replaced whole, which is the safe side for a line without a label. The test `speakerLabelIsNeverReplaced` covers the four label shapes the formatter writes |
<!-- /ANCHOR:adr-001-consequences -->

---

<!-- ANCHOR:adr-001-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The operator asked for it and the research ranks it very high |
| 2 | **Beyond Local Maxima?** | PASS | Four options compared, one of them measured to fail |
| 3 | **Sufficient?** | PASS | One function of about 20 lines and three hooks |
| 4 | **Fits Goal?** | PASS | The parent ships researched improvements as fork patches |
| 5 | **Open Horizons?** | PASS | An upstream answer to #414 can replace the three hooks |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-001-five-checks -->

---

<!-- ANCHOR:adr-001-impl -->
### Implementation

**What changes**:
- `MeetingVocabulary.swift`: `apply`, `applyOffMain`, `splitSpeakerPrefix` and the `Replacement` type
- `MeetingSession.swift:1025-1031`, `TranscriberController.swift:7193` and `AudioFileImportController.swift:215`: one call each

**How to roll back**: Reverse patch 0013. Transcripts saved while it was installed keep their replaced text until they are re-transcribed.
<!-- /ANCHOR:adr-001-impl -->
<!-- /ANCHOR:adr-001 -->

---

<!-- ANCHOR:adr-002 -->
## ADR-002: Live captions show replaced text and the store keeps the engine's text

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-05 |
| **Deciders** | The planning session, for the operator's review |

---

<!-- ANCHOR:adr-002-context -->
### Context

The live transcript is built in one callback (`TranscriberController.swift:9035-9080`). It writes checkpoint entries to the store at line 9066 and appends display lines at lines 9072-9073. Recovery after a crash reads the checkpoints (`TranscriberCore/DictationStore.swift:4056-4070`).

### Constraints

- The checkpoints are the durable fallback and must stay the engine's text
- The partial lines change several times a second
<!-- /ANCHOR:adr-002-context -->

---

<!-- ANCHOR:adr-002-decision -->
### Decision

**We chose**: Replace in the display line only. Checkpoints and partial lines stay as the engine wrote them.

**How it works**: Line 9072 builds each display line with `MeetingVocabulary.liveLine`, which keeps the timestamp and the speaker and replaces the text. The checkpoint entries above it are built from the same segments and are not touched. The floating panel and the meeting view both read the display string, so both show the replacement.
<!-- /ANCHOR:adr-002-decision -->

---

<!-- ANCHOR:adr-002-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Display only** | One changed line. The store keeps the source text | A meeting recovered from checkpoints after a crash shows the engine's spelling until it is re-transcribed | 8/10 |
| Display and checkpoints | A recovered meeting is corrected too | The durable fallback would hold replaced text, and a later dictionary fix could not undo it | 4/10 |
| Also replace partial lines | The correction shows a moment earlier | A half-spoken word can match and flip back, which reads as flicker | 3/10 |

**Why this one**: It gives the operator the visible correction and leaves every stored intermediate untouched.
<!-- /ANCHOR:adr-002-alternatives -->

---

<!-- ANCHOR:adr-002-consequences -->
### Consequences

**What improves**:
- A committed caption line shows the dictionary spelling within the chunk delay

**What it costs**:
- A crash-recovered meeting is not corrected. Mitigation: re-transcribe it

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| The live line and the saved line differ for one word, because the saved line is matched after segments are joined | L | Both use the same function and the same entries. The saved transcript is the record |
| The live line is built on the main actor, inside the callback's `Task { @MainActor` at `TranscriberController.swift:9037` | L | It holds one chunk. The review's scratch run took 7.1 milliseconds for 150 words against 101 entries, under one frame |
| The live line reads the controller's current dictionary and the saved transcript reads the dictionary the session copied at its start | L | They differ only when the dictionary is edited during a meeting. The saved transcript is the record |
<!-- /ANCHOR:adr-002-consequences -->

---

<!-- ANCHOR:adr-002-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The operator named live captions in the request |
| 2 | **Beyond Local Maxima?** | PASS | Three options compared |
| 3 | **Sufficient?** | PASS | One changed line and one helper |
| 4 | **Fits Goal?** | PASS | Same patch and same dictionary as the saved transcript |
| 5 | **Open Horizons?** | PASS | Checkpoints can be replaced later without a migration, because they hold the source text |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-002-five-checks -->

---

<!-- ANCHOR:adr-002-impl -->
### Implementation

**What changes**:
- `MeetingVocabulary.swift`: `liveLine`
- `TranscriberController.swift:9072`: the display line

**How to roll back**: Reverse patch 0013. No stored data changes.
<!-- /ANCHOR:adr-002-impl -->
<!-- /ANCHOR:adr-002 -->

---

<!-- ANCHOR:adr-003 -->
## ADR-003: Record Parakeet vocabulary boosting and do not build it in this patch

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-05 |
| **Deciders** | The planning session, for the operator's review |

---

<!-- ANCHOR:adr-003-context -->
### Context

The operator asked for a check of whether the Parakeet engine supports word boosting. The pin uses FluidAudio at exactly 0.17.3 (`transcriber-app/native/TranscriberNative/Package.swift:26`, revision `a6b826ce` in `Package.resolved`). That version ships CTC keyword boosting: `VocabularyBoostingSession.rescore(text:tokenTimings:audioSamples:)` at `VocabularyBoostingSession.swift:98` of the package, `CustomVocabularyContext` at `CustomVocabularyContext.swift:96` and `CtcModels.downloadAndLoad` at `CtcModels.swift:241`. The package guide says it works with Parakeet TDT 0.6B v2 and v3 through a separate CTC 110M encoder of 97.5 MB, at about 26 times real time and about 130 MB peak memory (`Documentation/ASR/CustomVocabulary.md:135-147`). The app calls the engine at `FluidAudioBackend.swift:154-166` and already receives token timings.

### Constraints

- Rescoring rewrites a chunk's text before stitching, which is what upstream avoids for the dictionary
- `CtcModels.downloadAndLoad` fetches from Hugging Face outside the app's managed model downloads
- The package guide measures English only and warns about terms that sound like ordinary words (`CustomVocabulary.md:493,523,583`)
<!-- /ANCHOR:adr-003-context -->

---

<!-- ANCHOR:adr-003-decision -->
### Decision

**We chose**: Verdict: supported by the pinned engine. Not built in patch 0013. Recorded here as a candidate for its own phase.

**How it works**: Patch 0013 adds no FluidAudio call. The saved transcript and the live captions get the dictionary through ADR-001 and ADR-002, which work on every engine. A later phase would need a second model download with the operator's yes, one more inference pass per chunk, the raw and the rescored text kept side by side so stitching still reads the raw one and a measurement on Dutch speech.
<!-- /ANCHOR:adr-003-decision -->

---

<!-- ANCHOR:adr-003-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Record and defer** | No new model, no change to chunk text, patch stays reviewable | Parakeet still hears the name wrong and only the text is corrected afterwards | 8/10 |
| Build it in this patch | The engine itself would prefer dictionary terms | Two more upstream files, a download path outside the managed one and rescored chunks that no longer match their overlap. Unmeasured on Dutch | 3/10 |
| Declare it unsupported | Nothing to carry | False. The package has it | 0/10 |

**Why this one**: The check the operator asked for has an answer, and building it safely is a phase of its own.
<!-- /ANCHOR:adr-003-alternatives -->

---

<!-- ANCHOR:adr-003-consequences -->
### Consequences

**What improves**:
- The operator gets a sourced answer and a list of what the build needs

**What it costs**:
- Terms the engine mangles beyond the matcher's reach stay wrong

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| The note goes stale when FluidAudio changes its API | L | The note names the version and the revision. A repin re-reads it |
<!-- /ANCHOR:adr-003-consequences -->

---

<!-- ANCHOR:adr-003-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The operator asked for the check |
| 2 | **Beyond Local Maxima?** | PASS | Three options compared against the package source |
| 3 | **Sufficient?** | PASS | A recorded verdict answers the request |
| 4 | **Fits Goal?** | PASS | The parent turns an unconfirmed claim into a note or a test, never a patch |
| 5 | **Open Horizons?** | PASS | A later phase can build on the same dictionary and the same hint terms |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-003-five-checks -->

---

<!-- ANCHOR:adr-003-impl -->
### Implementation

**What changes**:
- `spec.md`: REQ-008 and the open question
- `tasks.md`: one Setup task that confirms the API in the package checkout

**How to roll back**: Nothing to roll back. The record is documentation.
<!-- /ANCHOR:adr-003-impl -->
<!-- /ANCHOR:adr-003 -->

---

<!-- ANCHOR:adr-004 -->
## ADR-004: A Whisper prompt of at most 32 tokens, bound to meeting decodes only

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-05 |
| **Deciders** | The planning session, for the operator's review |

---

<!-- ANCHOR:adr-004-context -->
### Context

The Whisper decode call builds its options at `WhisperCppBackend.swift:131` and sets no prompt. The WhisperKit revision at the pin has `DecodingOptions.promptTokens` (`Configurations.swift:180` of the package) and trims a prompt to 111 tokens (`TextDecoder.swift:198-206`, with `maxTokenContext` 224 at `Models.swift:1340`). Dictation and meetings share the same backend function. The reference app Meeting Transcriber, MIT licensed, budgets its prompt at 32 tokens and never cuts a term (`WhisperVocabularyPrompt.swift:12,136-157` in `specs/system/context/repositories/meeting-transcriber`).

### Constraints

- Dictation must decode exactly as today
- `TranscriptionRuntime.swift` is in upstream PRs #644 and #648, so no function signature changes
- Biscotti is under a PolyForm licence and is a design reference only. No line of it is copied
<!-- /ANCHOR:adr-004-context -->

---

<!-- ANCHOR:adr-004-decision -->
### Decision

**We chose**: The dictionary's target spellings become prompt tokens, whole terms only, up to 32 tokens and 256 terms. A task-local carries them from the two meeting functions of the coordinator to the Whisper backend.

**How it works**: `TranscriptionCoordinator` keeps the terms that the controller sets at meeting start, at re-transcription and at import. `transcribeMeeting` and `transcribeMeetingChunk` bind them to `MeetingVocabulary.activeHintTerms` around their route call. `WhisperKitTranscriber.transcribe` reads the task-local, builds the tokens with the loaded tokenizer and sets `promptTokens` when the list is not empty. Outside the two meeting functions the task-local is empty, so dictation is unchanged. No other backend reads it, which is the engine gate. The task-local follows the pattern of `TranscriptCleanupDebugLogger.$requestID` at `TranscriptionRuntime.swift:1457`.
<!-- /ANCHOR:adr-004-decision -->

---

<!-- ANCHOR:adr-004-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Task-local, 32 tokens** | Three small hunks in the coordinator, no signature change, dictation untouched | The binding is implicit, so a test has to prove it reaches the route | 8/10 |
| A parameter through `route`, `routePrepared` and the Whisper function | Explicit | Seven hunks on signature lines that the speaker stack also edits | 5/10 |
| State on the Whisper backend alone | One file | Dictation would get the hint while a meeting runs | 3/10 |
| A larger budget | More terms | The prompt shares the decoder context with the transcript of the chunk | 4/10 |

**Why this one**: It keeps dictation untouched with the fewest lines in a file upstream rewrites.
<!-- /ANCHOR:adr-004-alternatives -->

---

<!-- ANCHOR:adr-004-consequences -->
### Consequences

**What improves**:
- A Whisper meeting model is nudged toward the operator's spellings at decode time

**What it costs**:
- About ten to fifteen names fit in 32 tokens. Dictionary order decides which
- Nothing changes for the operator today, because the meeting model is `parakeet-v3`

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A prompt makes Whisper write a term into silence | L | Silent chunks are skipped before decoding at `TranscriptionRuntime.swift:1628-1635` |
| The backend read is not exercised by a test, because that needs a loaded model | M | The pure token function and the binding are tested. The backend glue is six lines and is read in review |
<!-- /ANCHOR:adr-004-consequences -->

---

<!-- ANCHOR:adr-004-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The operator asked for the hint when a Whisper model is the meeting model |
| 2 | **Beyond Local Maxima?** | PASS | Four options compared |
| 3 | **Sufficient?** | PASS | Two pure functions, one binding and six lines in the backend |
| 4 | **Fits Goal?** | PASS | Idea 4 of the competitor research |
| 5 | **Open Horizons?** | PASS | The same hint terms can feed Parakeet boosting later |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-004-five-checks -->

---

<!-- ANCHOR:adr-004-impl -->
### Implementation

**What changes**:
- `MeetingVocabulary.swift`: `hintTerms`, `promptTokens` and `activeHintTerms`
- `TranscriptionRuntime.swift:478-483,1568,1640` and `WhisperCppBackend.swift:131`
- `TranscriberController.swift:7149,9000` and `AudioFileImportController.swift:171`: the setter calls
- `transcriber-app/fork/README.md`: the patch row names Meeting Transcriber, its MIT licence, the licence's copyright line `Copyright (c) 2025 pasrom` and the function the budget follows
- `MeetingVocabulary.swift`: two comment lines above `promptTokens` carry the same origin and copyright line, because the MIT licence asks that its notice travels with the code

**How to roll back**: Reverse patch 0013. No stored data changes.
<!-- /ANCHOR:adr-004-impl -->
<!-- /ANCHOR:adr-004 -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | Add phase 011 to packet 010: the personal dictionary in the stitched meeting transcript and in the live captions, a check of Parakeet word boosting and the Whisper prompt hint for a Whisper meeting model. Built after phases 002 and 009 | The operator asked on 2026-12-05 for better vocabulary integration during live meeting transcriptions | None | REQ-001, REQ-003, REQ-006, REQ-008 and ADR-001 to ADR-004 |
<!-- /ANCHOR:operator-decisions -->
