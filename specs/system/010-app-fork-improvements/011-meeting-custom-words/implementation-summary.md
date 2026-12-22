---
title: "Implementation Summary"
description: "The meeting custom-words feature is implemented and wired: saved transcripts, live captions, re-transcription and audio import apply the dictionary line by line. The inner-line-break defect was fixed and the records closed on 2026-12-18 in the fixA lane. Install point D, the user check and the commit go-ahead stay with the operator."
trigger_phrases:
  - "meeting custom words implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/011-meeting-custom-words"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "fixa-lane"
    recent_action: "Closed in the fixA lane on 2026-12-18"
    next_safe_action: "Operator: install, in-app check, commit go-ahead"
    packet_purpose: "Purpose: A meeting transcript and its live captions show the operator's dictionary spellings, while every step that stitches chunks still reads the engine's own text."
    blockers: []
    key_files:
      - "specs/system/010-app-fork-improvements/011-meeting-custom-words/spec.md"
      - "specs/system/010-app-fork-improvements/011-meeting-custom-words/plan.md"
      - "specs/system/010-app-fork-improvements/011-meeting-custom-words/tasks.md"
      - "specs/system/010-app-fork-improvements/011-meeting-custom-words/acceptance-criteria.md"
      - "specs/system/010-app-fork-improvements/011-meeting-custom-words/decision-record.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-011-meeting-custom-words"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 011-meeting-custom-words |
| **Status** | Closed for implementation on 2026-12-18 in the fixA lane. Install point D, the user check in the running app and the commit and push go-ahead deferred to the operator |
| **Completed** | Implemented on 2026-12-06, the inner-line-break defect fixed and the records closed on 2026-12-18 in the fixA lane. T030, T031 and T034 stay open with the operator |
| **Level** | 2 |

<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

The operator's dictionary now applies to meetings. The saved transcript of a live meeting, a re-transcription and an audio import pass through it once, line by line, after stitching and speaker formatting. A line keeps its timestamp, its speaker label and its line break. Committed live caption lines show the replaced text, while the stored checkpoints and the partial lines keep the engine's text. A Whisper meeting model also gets a vocabulary prompt of whole dictionary terms within 32 tokens, bound to meeting decodes only. Dictation carries no prompt. Parakeet boosting is recorded in ADR-003 and not built.

### Phase 11: meeting-custom-words

The patch is `transcriber-app/fork/patches/0013-meeting-custom-words.patch`, 22,641 bytes with 7 file headers.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| `transcriber-app/fork/patches/0013-meeting-custom-words.patch` | Created | The patch |
| `$S/TranscriberApp/MeetingVocabulary.swift` | Created | Line-wise replacement, live caption line, hint terms, token budget and the task-local that carries the hint |
| `$S/TranscriberApp/MeetingSession.swift` | Modified | The formatted transcript passes through the replacement and one stderr count line is written |
| `$S/TranscriberApp/TranscriberController.swift` | Modified | Hint setters before the meeting preload and after re-transcription setup, the replacement after re-transcription off the main actor, the live caption line |
| `$S/TranscriberApp/AudioFileImportController.swift` | Modified | Hint setter and the replacement after import |
| `$S/TranscriberApp/TranscriptionRuntime.swift` | Modified | Hint state and setter, the task-local bound around both meeting routes |
| `$S/TranscriberApp/WhisperCppBackend.swift` | Modified | The decode options take the prompt tokens when a hint is bound |
| `$T/MeetingVocabularyTests.swift` | Created | Eleven tests |
| `scripts/fork.sh` | Modified | `MeetingVocabularyTests`, `TranscriptReconcilerTests` and `MeetingRecordingTranscriberTests` joined the test list |
| `transcriber-app/fork/README.md` | Modified | The patch row with the attribution, the patch count and the markers row |
| `transcriber-app/fork/markers.json` | Modified | The marker `custom words changed` |
| `references/history-and-open-items.md` | Modified | The dated timeline line |

<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The test file was added first and failed to compile with `cannot find 'MeetingVocabulary' in scope`. The source and the hooks were then written in the authoring clone by two external executors working from the Design Contract, the new file and the coordinator hooks on one side and the test file and the controller hooks on the other. Each result was checked against its diff and its grep. Thirteen scratch mutants each failed at least one of the eleven tests and every test is killed by one of them. The patch was saved, the deep review of `013-phase-reviews-pt-05` found no P0 and no P1, and its fixes were saved into the same patch with `resave_patch`. `bash scripts/fork.sh build` was run last. The install happens at install point D.

<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Replace on the formatted transcript, line by line, in the three places that save a meeting transcript | Stitching and reconciliation compare chunk texts and must read the engine's text. The plain matcher on a whole transcript loses line breaks and timestamps, measured on 2026-12-05. Re-transcription awaits the replacement off the main actor. ADR-001 |
| Live captions show replaced text and the stored checkpoints keep the engine's text | The checkpoints are the durable fallback. ADR-002 |
| Parakeet boosting is recorded and not built | FluidAudio 0.17.3 supports it, but it rewrites chunk text before stitching, needs a second model and is unmeasured on Dutch. ADR-003 |
| The Whisper prompt holds at most 32 tokens and is bound to meeting decodes through a task-local | Dictation stays as it is and no function signature in an upstream-contested file changes. ADR-004 |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| `gate 'MeetingVocabularyTests\|TranscriptReconcilerTests\|MeetingRecordingTranscriberTests'` | `Test run with 43 tests in 3 suites passed`, `gate exit=0` |
| `gate 'TranscriptionRuntimeTests'` | `Test run with 56 tests in 8 suites passed`, `gate exit=0` |
| Guard suites | `Test run with 146 tests in 13 suites passed`, the same as the baseline |
| Whole test list | `Test run with 740 tests in 33 suites passed`. The plan said 633. The base is 697 after the phase 009 fix, plus 43 |
| `bash scripts/fork.sh build` | `ok ... signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers` |
| Warnings | 9 in `TranscriberController.swift`, 6 in `MeetingSession.swift`, 0 in the other changed files, the same as the pin |
| Mutants | Listed in `scratch/mutants.txt` |
| Deep review | Part 05: 0 P0, 0 P1, 16 P2. Five P2 findings were fixed, the rest are notes below |
| Acceptance criteria | 9 of 9 rows Met in `acceptance-criteria.md` |

<!-- /ANCHOR:verification -->

---

## Closed in the fixA lane (2026-12-18)

The one open code item from the audit of this packet was closed in the fixA lane. REQ-002 and decision D2 say a replacement never changes a line break and the line count stays equal, but a replacement holding an inner newline produced an extra untimestamped line. `applyReporting` in `app/native/sources/transcriber-core/meeting-transcript-dictionary.swift:107` now maps the dictionary through the new private `transcriptEntry(_:)` (`:133`), which flattens `\r\n`, `\n` and `\r` in the replacement text to spaces before matching. The heard word is untouched, so matching is unchanged, and pre-existing line breaks in the transcript body pass through untouched. The test `replacementWithInnerLineBreakKeepsTheLineCount` in `app/native/tests/transcriber-tests/meeting-vocabulary-tests.swift` covers the three newline variants and the live caption line, and the corpus row `line-break-inside-replacement` in `meeting-vocabulary-corpus-tests.swift` now baselines the fixed output. Both suites passed in the fixA gate runs of 2026-12-18, and the strict validation of this folder prints `RESULT: PASSED` after `repair-derived.cjs --apply` refreshed the derived metadata. The later research packet's fix task for this defect (`specs/system/015-dictionary-meeting-vocabulary-research/tasks.md:55`) belongs to that packet and was not edited here.

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Whisper effect not measured** The prompt is built and bound in tests. Its effect on recognition was not measured, and the operator's meeting model is `parakeet-v3`.
2. **Install and user check open** Install point D, the user check and the commit wait for the operator.
3. **Review notes, not fixed** The live caption reads the current dictionary while the saved transcript reads the dictionary taken at the meeting start. Captions replace per segment and the saved text per consolidated line. Only the live path writes the changed line count. The hint trims whitespace only. The line format lives in three places and no test ties them together. The inner-line-break note that used to sit in this list is fixed, see the fixA section below
4. **Review lineage** The planned `cli-pi` lineage on the LLM Gateway failed with a daily usage cap error, so the review ran with two Vibe lineages on the same model.

<!-- /ANCHOR:limitations -->

---
