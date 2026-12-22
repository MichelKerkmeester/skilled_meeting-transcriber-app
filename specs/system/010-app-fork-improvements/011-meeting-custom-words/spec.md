---
title: "Feature Specification: Phase 11: meeting-custom-words"
description: "The personal dictionary corrects dictation and skips every meeting, so names and terms stay misspelled in meeting transcripts and live captions."
trigger_phrases:
  - "meeting custom words"
  - "phase 11 meeting custom words"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 11: meeting-custom-words

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the fixA lane, the install and the manual checks in the running app deferred to the operator |
| **Created** | 2026-12-05 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 11 of 12 |
| **Predecessor** | 010-meeting-chat-cap-stop-words |
| **Successor** | 012-dictionary-ui-sort-filter-tags |
| **Handoff Criteria** | `transcriber-app/fork/patches/0013-meeting-custom-words.patch` is saved and applied to the tree, the gate filter `MeetingVocabularyTests\|TranscriptReconcilerTests\|MeetingRecordingTranscriberTests` passes and `bash scripts/fork.sh build` ends with its `ok` line. Superseded in part: the patch deliverable was retired by 014-fork-model-switch, which deleted the patch folder and made the tree the source (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38-40`, `app/fork/README.md:18-20`) |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 11** of the Skilled Transcriber app fork improvements specification. The operator added it on 2026-12-05 with the request for better vocabulary integration during live meeting transcriptions. It covers ideas 1 and 4 of the competitor research in `specs/system/014-competitor-research/research/research.md` and ships as one fork patch.

**Scope Boundary**: One new fork file, `MeetingVocabulary.swift`, and small call-site hunks in the three places that save a meeting transcript, in the live caption callback, in the two meeting functions of the transcription coordinator and in the Whisper decode call. `CustomWordMatcher.swift`, `TranscriptReconciler.swift`, `TranscriptFormatter.swift` and `MeetingRecordingTranscriber.swift` get no hunk.

**Dependencies**:
- Phase 002, patch 0004. The meeting replacement uses each entry's matching threshold, and 0004 makes the slider and the model share the range `CustomWord.thresholdRange`. Two tests of this phase read that constant, so the patch does not compile without 0004
- Phase 009, patch 0011. A word that a forced chunk cut splits in two cannot match a one-word entry, and at the default threshold its first half can be replaced on its own. 0011 removes most of those splits. One test of this phase pins the split case
- Phase 010 only for patch order

**Deliverables**:
- Patch file `transcriber-app/fork/patches/0013-meeting-custom-words.patch`, saved with `git diff --full-index` on top of every earlier patch
- Test filter `MeetingVocabularyTests|TranscriptReconcilerTests|MeetingRecordingTranscriberTests` added to the gate in `scripts/fork.sh`
- Patch row in `transcriber-app/fork/README.md` section 2, with the attribution for the ported prompt budget
- A decision record with the four design decisions and the Parakeet boosting verdict

**Patch decision for files shared with patch 0001**: `TranscriberController.swift` is shared with patches 0001, 0003 and 0007. This phase adds four hunks there, near lines 7149, 7193, 9000 and 9072 as read at the pin. The nearest hunks of the other patches are at lines 4826, 4876, 8779 and 10058, so no two patches change the same line. `Models.swift` gets no hunk.

**Upstream overlap**: Issue #414, open, asks for the dictionary in meetings among other things. `MeetingSession.swift`, `TranscriberController.swift` and `AudioFileImportController.swift` are in the file lists of #642, #644 and #648. `TranscriptionRuntime.swift` is in #644 and #648. `WhisperCppBackend.swift` is in none. Read with `gh` on 2026-12-05.

**Repin conflict risk**: High. Four of the five changed source files are in the speaker stack. The patch keeps each hunk to one to four lines and puts all logic in the new fork file, which upstream cannot conflict with. An upstream answer to #414 would replace the patch.

**User-visible check after install**: Add or pick a dictionary entry for a name that meetings get wrong. Record a short meeting and say the name a few times. The live transcript shows the corrected spelling in its committed lines. The saved transcript shows it too, with every timestamp and speaker label intact. Re-transcribe the meeting: the spelling stays corrected.

**Worth patching**: Yes. The research ranks idea 1 as very high value, the operator asked for it and the operator's meeting model is `parakeet-v3`, which gets the replacement in the saved transcript and in the live captions. The Whisper hint is dormant on that model and acts when a Whisper model is the meeting model.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Dictation applies the personal dictionary (`TranscriptionRuntime.swift:1539`). Meetings skip it on purpose (`TranscriptionRuntime.swift:1567,1626`), because both meeting pipelines compare chunk texts with each other: the recorded path removes the words two overlapping windows share (`MeetingRecordingTranscriber.swift:261-276`) and the live path drops a short system segment whose text an overlapping segment already holds (`TranscriptReconciler.swift:222-250`). A replacement before those steps would make equal texts differ. Nothing applies the dictionary after them, so a name the engine misspells stays misspelled in the saved transcript, in the notes written from it and in the live captions. The Whisper decode call passes no vocabulary prompt either (`WhisperCppBackend.swift:131`).

### Purpose
A meeting transcript and its live captions show the operator's dictionary spellings, while every step that stitches chunks still reads the engine's own text.

### Research Claims Checked
- Idea 1, confirmed. Dictation applies the dictionary at `TranscriptionRuntime.swift:1539` and the meeting chunk function says it skips it at line 1626. `MeetingSession.swift` holds no reference to custom words.
- Idea 4, confirmed with a moved anchor. The research cites `WhisperCppBackend.swift:244`, which is `makeDecodeOptions`. The decode call that would carry the prompt is at line 131. The WhisperKit revision at the pin has `DecodingOptions.promptTokens` (`Configurations.swift:180`) and uses it at `TextDecoder.swift:198-206`.
- The research says replacement belongs after chunk reconciliation. Confirmed, and one step later than that: the formatter joins consecutive segments of one speaker into one line (`TranscriptFormatter.swift:97-125`), so a two-word entry can straddle two segments. The replacement therefore runs on the formatted transcript, line by line.
- The matcher cannot take the formatted transcript whole. It splits on spaces only (`CustomWordMatcher.swift:89`), so the last word of a line and the next line's timestamp are one token. Measured below: the line break and the timestamp are lost, and a speaker label is replaced like any word.
- Not in the research: three places save a meeting transcript, not one. The live session (`MeetingSession.swift:1025-1031`), re-transcription (`TranscriberController.swift:7193`) and audio import (`AudioFileImportController.swift:195-215`).
- Parakeet boosting. The research credits Meeting Transcriber with it. The pinned engine has it too: FluidAudio 0.17.3 ships `VocabularyBoostingSession.rescore` (`VocabularyBoostingSession.swift:98`). It is recorded and not built, see `decision-record.md` ADR-003.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ sed -n 1626p transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriptionRuntime.swift
        // Meeting chunks intentionally skip Qwen/custom-word post-processing for reconciliation.
$ grep -c 'CustomWordMatcher\|customWords' transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingSession.swift
0
$ grep -c 'promptTokens' transcriber-app/native/TranscriberNative/Sources/TranscriberApp/WhisperCppBackend.swift
0
$ sed -n 89p transcriber-app/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift
        let words = text.components(separatedBy: " ")
$ sed -n 26p transcriber-app/native/TranscriberNative/Package.swift
        .package(url: "https://github.com/FluidInference/FluidAudio.git", exact: "0.17.3"),

Scratch run of 2026-12-05, outside the repository: the pinned CustomWordMatcher.swift compiled
with a prototype of this phase's helper. Entry: word Caivex, default threshold 0.85.
input          [10:00:05] Speaker 1: we talked to caivex\n[10:00:09] You: yes
plain matcher  [10:00:05] Speaker 1: we talked to Caivex] You: yes
line by line   [10:00:05] Speaker 1: we talked to Caivex\n[10:00:09] You: yes
Entry Skilled Transcriber at 0.85 on "we use mues li daily" gives "we use Skilled Transcriber li daily". At 0.95 the text is unchanged.
1,500 lines against 101 entries took 0.64 seconds in an optimized build.

Scratch run of the final review, 2026-12-05, outside the repository: the same matcher with the functions of
the Design Contract, optimized build, 101 entries.
1,500 lines of 25 words, 37,500 words in all   2.02 seconds, 1,500 lines kept
the same 37,500 words as one line without label 1.74 seconds
one caption line of 15, 60 and 150 words       0.7, 2.8 and 7.1 milliseconds
The cost is about 0.5 microseconds per word and dictionary entry. The run of 0.64 seconds above does not state its words per line.
$ grep -n 'meetingRetranscriptionTasks\[meeting.id\] = Task { @MainActor' transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift
7104:        meetingRetranscriptionTasks[meeting.id] = Task { @MainActor [weak self] in
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Apply the dictionary to the formatted transcript of a live meeting, a re-transcription and an audio import, line by line and after all stitching
- Leave each line's timestamp and speaker label untouched and keep every line break
- Show replaced text in the committed lines of the live transcript, while the stored checkpoints keep the engine's text
- Send the dictionary's spellings to the Whisper decoder as a prompt of at most 32 tokens, for meeting decodes only
- Record the Parakeet boosting verdict with its evidence

### Out of Scope
- Parakeet CTC vocabulary boosting - it rewrites chunk text before stitching, needs a second model and its effect on Dutch speech is unknown. Recorded in `decision-record.md` ADR-003 as a candidate for a later phase
- A change to `CustomWordMatcher` - upstream #772 and #792 own matching quality, and phase 002 leaves the matcher's rules alone as well
- A separate stricter threshold for meetings - the operator already tunes each entry, and phase 002 makes that control honest
- Replacing the partial caption lines that are still being spoken - they change several times a second and the committed line replaces them
- A second stored copy of the unreplaced transcript - the parent rules out a database change. The retained recording and the checkpoints keep the source
- A settings switch for the feature - an empty dictionary turns it off, and the parent keeps operator settings unchanged

### Files to Change

Source paths are relative to the system folder. `$S` is `transcriber-app/native/TranscriberNative/Sources` and `$T` is `transcriber-app/native/TranscriberNative/Tests/TranscriberTests`. Line ranges are those of the pinned tree at `v0.8.6` with patches 0001 and 0002 applied.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `$S/TranscriberApp/MeetingVocabulary.swift` | Create | The line-wise replacement and its form that runs off the main actor, the live caption line, the hint terms, the token budget and the task-local that carries the hint |
| `$S/TranscriberApp/MeetingSession.swift` | Modify | Lines 1025-1031, the formatted transcript passes through the replacement. One hunk |
| `$S/TranscriberApp/TranscriberController.swift` | Modify | Lines 7149 and 9000 set the hint terms, line 7193 replaces after re-transcription and awaits it off the main actor, line 9072 builds the live caption line |
| `$S/TranscriberApp/AudioFileImportController.swift` | Modify | Line 171 sets the hint terms, lines 215-217 replace after import |
| `$S/TranscriberApp/TranscriptionRuntime.swift` | Modify | Lines 478-483 hint state and setter, lines 1568 and 1640 bind the hint around the two meeting routes |
| `$S/TranscriberApp/WhisperCppBackend.swift` | Modify | Line 131, the decode options take the prompt tokens when a hint is bound |
| `$T/MeetingVocabularyTests.swift` | Create | Eleven tests for replacement, labels, live line, hint terms, budget and the meeting-only binding |
| `scripts/fork.sh` | Modify | Three suites added to the test filter list |
| `transcriber-app/fork/README.md` | Modify | Patch row with attribution and patch count |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The transcript a live meeting saves has the dictionary applied to the text of every line. The replacement runs on the output of `TranscriptFormatter.merge`, so `TranscriptReconciler.reconcile` and the formatter receive the engine's segments unchanged. |
| REQ-002 | The replacement never changes a timestamp, a speaker label or a line break: the line count stays equal and each line's `[HH:mm:ss] Speaker: ` prefix stays byte-identical. |
| REQ-003 | A committed live caption line shows the replaced text. The checkpoint entries written to the store keep the engine's text. |
| REQ-004 | Re-transcription and audio import apply the same replacement to their final transcript, after `MeetingRecordingTranscriber.removingOverlap` and after speaker formatting. |
| REQ-005 | `transcribeMeeting` and `transcribeMeetingChunk` still return text without dictionary replacement, and the suites `TranscriptReconcilerTests` and `MeetingRecordingTranscriberTests` pass with no test changed. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-006 | A Whisper decode inside `transcribeMeeting` or `transcribeMeetingChunk` carries prompt tokens built from the dictionary's target spellings: whole terms only, in dictionary order, at most 32 tokens. A dictation decode carries none, and no other engine reads the hint. |
| REQ-007 | An empty dictionary, an empty transcript or a transcript without a match gives byte-identical text. The count of changed lines goes to stderr without any transcript text. |
| REQ-008 | The Parakeet boosting verdict is recorded with file and line evidence, the reasons it is not built and what a later phase needs. |
| REQ-009 | The patch has hunks in five existing source files, one new source file and one new test file. No other file has a hunk. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `gate 'MeetingVocabularyTests|TranscriptReconcilerTests|MeetingRecordingTranscriberTests'` exits 0 and ends with a `passed` line that names 43 tests.
- **SC-002**: After install point D a recorded meeting shows a dictionary spelling in its live captions and in its saved transcript, with timestamps and speaker labels intact.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Patch 0004 of phase 002, `CustomWord.thresholdRange` | The tests `entryThresholdDecidesFuzzyMatches` and `splitWordIsNotJoined` do not compile without it | Setup confirms the constant before any edit and stops when it is missing |
| Dependency | Patch 0011 of phase 009, whole words at chunk cuts | Without it split words are frequent, and a half word can be replaced on its own | Setup confirms `rotationPending` in the controller. The test `splitWordIsNotJoined` pins what the replacement does with a split word |
| Risk | A fuzzy match replaces an ordinary word across a whole meeting when a common word scores above the threshold against a short custom entry | Med. The replaced text is what the store keeps | Each entry has its own threshold, which the dictionary slider sets up to 95 percent. Re-transcribe after fixing the entry while the recording is retained. The stderr count shows how many lines changed |
| Risk | The saved transcript cannot be turned back into the engine's text | Med | The retained recording re-transcribes it. The live checkpoints keep the engine's text until the meeting is saved |
| Risk | A Whisper prompt makes the decoder write a dictionary term into silence | Low | Silent chunks are skipped before decoding (`TranscriptionRuntime.swift:1628-1635`) and the budget is 32 tokens |
| Risk | The replacement holds the main actor. The re-transcription task is `@MainActor` (`TranscriberController.swift:7104`) and so is the live caption callback (`TranscriberController.swift:9037`) | Med. 37,500 words against 101 entries took 2.0 seconds in the scratch run | Re-transcription awaits `MeetingVocabulary.applyOffMain`, which runs detached. The live session and the import already run off the main actor. A caption line holds one chunk and took 7.1 milliseconds for 150 words against 101 entries |
| Risk | The task-local hint does not reach the Whisper backend through the model gate | Low | The test `meetingChunksCarryTheHintAndDictationDoesNot` reads the hint inside the route. The backend read itself is not run with a model, see Open Questions |
| Risk | The speaker stack rewrites the lines around a hunk | High at a repin | Small hunks and one fork file. The parent's repin order names this patch |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: The replacement of a saved transcript never runs on the main actor. It costs about 0.5 microseconds per word and dictionary entry in an optimized build: about 0.5 seconds for a one hour meeting of 10,000 words against 100 entries, and 2.0 seconds for 37,500 words in the review's scratch run.
- **NFR-P02**: A live caption line is built on the main actor and holds one chunk. It stays under one frame of 16 milliseconds for a chunk of 150 words against 100 entries. The scratch run took 7.1 milliseconds.

### Security
- **NFR-S01**: No transcript text, dictionary word or name reaches a log. The one new stderr line holds a count.

### Reliability
- **NFR-R01**: The replacement cannot fail a meeting: it throws nothing and an empty dictionary returns the input.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: An empty dictionary or an empty transcript returns the input unchanged with a count of 0.
- Maximum input: A 1,500 line transcript keeps 1,500 lines. The hint stops at 32 tokens and 256 terms, and a term that does not fit is skipped whole.
- Failure path: A line without the timestamp and speaker prefix is replaced whole, which is the shape of a re-transcription with one speaker. A Whisper model without a tokenizer gets no prompt.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 12/25 | 5 changed source files and 1 new one, about 100 source lines and 170 test lines |
| Risk | 14/25 | Changes the text every meeting saves, in files the upstream speaker stack rewrites |
| Research | 10/20 | Anchors read and the matcher behavior measured. The Whisper effect and the Parakeet effect on Dutch are not measured |
| **Total** | **36/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Does the Whisper prompt improve recognition of the operator's terms? INFERRED from the reference app, which ships the same budget. It was not measured here, and the operator's meeting model is `parakeet-v3`. What would confirm it: one meeting recorded twice on a Whisper model, with and without dictionary entries.
- Should Parakeet CTC boosting become its own phase? The engine supports it. `decision-record.md` ADR-003 lists what it needs. The operator decides after the check at install point D.
- Does the CTC 110M model help on Dutch speech? UNKNOWN. The package documents English benchmarks only.
- Should the Whisper hint be checked on a Whisper model at install point D? Raised by the final review of 2026-12-05. The operator's meeting model is `parakeet-v3`, so the hint stays dormant after the user-visible check and seven of the eleven hunks serve it. Recommended: one re-transcription of a retained recording with a Whisper model that is already downloaded. Without such a model, accept the hint as dormant.
- Is a recording retained for every meeting while the patch is new? Raised by the final review of 2026-12-05. A wrong match stays in the saved transcript, and only the retained recording brings the engine's text back. Recommended: keep recordings retained until the first meetings have been read, and raise the threshold of an entry that resembles an ordinary word before install point D.
<!-- /ANCHOR:questions -->

---
