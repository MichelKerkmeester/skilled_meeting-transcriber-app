---
title: "Acceptance Criteria: Phase 10: meeting-chat-cap-stop-words"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "meeting chat cap stop words acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/010-meeting-chat-cap-stop-words"
    last_updated_at: "2026-12-18T00:00:00Z"
    last_updated_by: "worker"
    recent_action: "Closed the acceptance criteria in the recA lane"
    next_safe_action: "Operator runs the deferred manual checks in the running app"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-010-meeting-chat-cap-stop-words"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 10: meeting-chat-cap-stop-words

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/010-meeting-chat-cap-stop-words
**Level:** 2
**Status:** Closed on 2026-12-18 in the recA lane, manual checks in the running app deferred to the operator
**Date:** 2026-12-05
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate` is the function in the `tasks.md` notation block. `$S`, `$T` and `$C` are the variables defined there.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given 40 matching passages of 1,000 bytes each, When an ordinary question is retrieved, Then at most 12,000 excerpt bytes are selected and `isPartialRecap` is true | Test `excerptCapOmissionIsDisclosed` in `$T/MeetingChatRetrievalTests.swift` | Superseded | ADR-001 |
| AC-002 | REQ-002 | Given 3 matching passages of 500 bytes, When an ordinary question is retrieved, Then all 3 are selected and `isPartialRecap` is false | Test `fullCoverageStaysUnflagged` | Superseded | ADR-001 |
| AC-003 | REQ-003 | Given the saved patch, When it is searched, Then it names no `MeetingChatClient.swift` and no coverage flag, and the limit is still in the source once | `grep -c 'MeetingChatClient.swift' transcriber-app/fork/patches/0012-meeting-chat-excerpt-cap-and-stop-words.patch` prints 0, `grep -c 'isPartialRecap' transcriber-app/fork/patches/0012-meeting-chat-excerpt-cap-and-stop-words.patch` prints 0 and `grep -c '12_000' $S/TranscriberCore/MeetingChatRetrieval.swift` prints 1 | Met | - |
| AC-004 | REQ-004 | Given 12 English questions of one to ten words, among them `can we get the budget for all teams`, `budget status` and `roadmap`, When tokens are built with and without prior questions, Then they equal the output of a copy of today's expression in content and order | Test `englishQuestionTokensAreUnchanged` in `$T/MeetingChatRetrievalTests.swift` | Met | - |
| AC-005 | REQ-005 | Given the language code `de`, When the stop words are built, Then they hold `der`, `die` and `und`, and for `en`, no code or the unknown code `xx` they equal the 28 base words exactly | Test `questionStopWordsFollowDetectedLanguage` | Met | - |
| AC-006 | REQ-006 | Given a Dutch question with `de`, `het` and `een`, When tokens are built, Then those three are removed | Test `dutchQuestionStopWordsAreRemoved` and `grep -c '\.dutch' $S/TranscriberCore/InsightsWordAnalyzer.swift` prints 1 | Met | - |
| AC-007 | REQ-007 | Given the chat view source, When the partial coverage wording is found, Then `tasks.md` quotes it | `rg -n 'isPartialRecap' $S/TranscriberApp` output is quoted in `scratch/baseline.txt` | Superseded | ADR-001 |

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

AC-003 to AC-006 are Met on 2026-12-06: the patch holds 0 matches for `MeetingChatClient.swift` and for `isPartialRecap`, the source holds `12_000` once and `.dutch` once, and the four tests pass in a run of 87 tests in 3 suites. AC-001, AC-002 and AC-007 are superseded by ADR-001 in `decision-record.md`: the operator dropped the excerpt cap half on 2026-12-05. Closed on 2026-12-18 in the recA lane: the stop-word functions and the Dutch list are present at HEAD, and packet 076 retired the patch file and install point C. Manual checks in the running app are deferred to the operator.
<!-- /ANCHOR:closure -->
