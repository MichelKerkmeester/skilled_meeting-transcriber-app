---
title: "Acceptance Criteria: Phase 11: meeting-custom-words"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "meeting custom words acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/011-meeting-custom-words"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "fixa-lane"
    recent_action: "Closed in the fixA lane on 2026-12-18"
    next_safe_action: "Operator: install, in-app check, commit go-ahead"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-011-meeting-custom-words"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 11: meeting-custom-words

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/011-meeting-custom-words
**Level:** 2
**Status:** Closed on 2026-12-18 in the fixA lane: every row is Met, the install and the manual checks in the running app deferred to the operator
**Date:** 2026-12-05
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate` is the function in the `tasks.md` notation block. `$S`, `$T` and `$C` are the variables defined there. No command in this table holds a pipe, so each one can be pasted as it stands.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given a formatted meeting transcript whose line ends in a dictionary word, When the replacement runs, Then the word is replaced and the next line keeps its line break and timestamp | Test `lineBreakAndTimestampSurviveLineEndMatch` in `$T/MeetingVocabularyTests.swift`, and `grep -c 'MeetingVocabulary.apply(to: stitchedTranscript' $S/TranscriberApp/MeetingSession.swift` prints 1. Observed 2026-12-06: Test passed in `gate` (11 tests in 1 suite), grep printed 1 | Met | - |
| AC-002 | REQ-002 | Given lines with the labels the formatter writes, When a dictionary entry equals a label word, Then the label stays and only the text after it changes | Tests `speakerLabelIsNeverReplaced` and `noMatchLeavesTextByteIdentical`. Observed 2026-12-06: Both tests passed, mutants M2 and M4 fail them | Met | - |
| AC-003 | REQ-003 | Given a transcribed chunk during a meeting, When its caption line is built, Then the line shows the replaced text and the checkpoint code is unchanged | Test `liveLineKeepsLabelAndReplacesText`, and `grep -c '^[+-].*Checkpoint' transcriber-app/fork/patches/0013-meeting-custom-words.patch` prints 0. Observed 2026-12-06: Test passed, grep of the patch printed 0 | Met | - |
| AC-004 | REQ-004 | Given a re-transcription and an audio import, When each builds its final transcript, Then each passes it through the same replacement, and the re-transcription awaits it off the main actor | `grep -c '^+.*rawTranscript = await MeetingVocabulary.applyOffMain(to: diarization.transcript' transcriber-app/fork/patches/0013-meeting-custom-words.patch` prints 1 and `grep -c '^+.*MeetingVocabulary.apply(to: diarizedTranscript' transcriber-app/fork/patches/0013-meeting-custom-words.patch` prints 1. Observed 2026-12-06: Both greps printed 1 | Met | - |
| AC-005 | REQ-005 | Given the stitching and reconciliation suites, When the gate runs, Then all pass with no test changed and both skip comments are still in the source | `gate 'TranscriptReconcilerTests'` prints `Test run with 16 tests in 1 suite passed` and then `gate exit=0`. `gate 'MeetingRecordingTranscriberTests'` prints the same two lines. `grep -c 'intentionally skip Qwen/custom-word post-processing' $S/TranscriberApp/TranscriptionRuntime.swift` prints 2. Observed 2026-12-06: Guard gate printed 146 tests in 13 suites passed and the phase gate 43 tests in 3 suites, grep printed 2 | Met | - |
| AC-006 | REQ-006 | Given hint terms set on the coordinator, When a meeting route and a dictation route run, Then the meeting route sees the terms and the dictation route sees none, and the tokens hold whole terms within the budget | Tests `meetingChunksCarryTheHintAndDictationDoesNot`, `promptTokensKeepWholeTermsWithinBudget` and `hintTermsUseTargetSpellingOnceInOrder`, and `grep -rlF 'MeetingVocabulary.activeHintTerms' $S` prints one line, the path of `WhisperCppBackend.swift`. Observed 2026-12-06: All three tests passed, mutants M12, M13, M8, M7 fail them, grep printed the path of `WhisperCppBackend.swift` | Met | - |
| AC-007 | REQ-007 | Given an empty dictionary, an empty transcript or no match, When the replacement runs, Then the text is byte-identical and the count is 0 | Test `noMatchLeavesTextByteIdentical`, and `grep -c '^+.*fputs' transcriber-app/fork/patches/0013-meeting-custom-words.patch` prints 1. Observed 2026-12-06: Test passed, grep printed 1 | Met | - |
| AC-008 | REQ-008 | Given the pinned engine, When its sources are read, Then the boosting API is found, the verdict is recorded and the patch does not call it | `grep -c 'ADR-003' specs/system/010-app-fork-improvements/011-meeting-custom-words/decision-record.md` prints 1 or more and `grep -c 'VocabularyBoostingSession' transcriber-app/fork/patches/0013-meeting-custom-words.patch` prints 0. Observed 2026-12-06: ADR-003 grep printed 1 and the boosting grep printed 0 | Met | - |
| AC-009 | REQ-009 | Given the saved patch, When its file headers are counted, Then 7 files are named | `grep -c '^diff --git' transcriber-app/fork/patches/0013-meeting-custom-words.patch` prints 7. Observed 2026-12-06: grep printed 7 | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met` or `Unmet`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation:
the point of a waiver is that someone recorded the reasoning, so an unbacked
waiver is treated as an unmet criterion rather than as a pass.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

All nine rows are `Met` with observed evidence from 2026-12-06, and the fixA lane closed the one open code item on 2026-12-18: a dictionary replacement that holds an inner line break no longer adds a line to the saved transcript. `applyReporting` now flattens the line breaks in the replacement text to spaces through `transcriptEntry(_:)` (`app/native/sources/transcriber-core/meeting-transcript-dictionary.swift:115,133`), the word itself is untouched so matching is unchanged, and the test `replacementWithInnerLineBreakKeepsTheLineCount` plus the corpus row `line-break-inside-replacement` prove the line count stays equal. The install at point D, the user check in the running app and the commit stay with the operator and stay unticked in `tasks.md`
<!-- /ANCHOR:closure -->
