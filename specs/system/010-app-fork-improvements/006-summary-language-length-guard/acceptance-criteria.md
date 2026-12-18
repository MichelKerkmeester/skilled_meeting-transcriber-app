---
title: "Acceptance Criteria: Phase 6: summary-language-length-guard"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "summary language length guard acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/006-summary-language-length-guard"
    last_updated_at: "2026-12-05T11:11:23Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the acceptance criteria for this packet"
    next_safe_action: "Meet, waive or supersede the open criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-006-summary-language-length-guard"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 6: summary-language-length-guard

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/006-summary-language-length-guard
**Level:** 2
**Status:** Closed on 2026-12-18 in the recC lane, manual check in the running app deferred to the operator
**Date:** 2026-12-18
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate` is the function in the `tasks.md` notation block. `$S`, `$T` and `$C` are the variables defined there.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given a default config, When the prompts are built, Then they equal the prompts built before the patch | Test `defaultConfigLeavesPromptsUnchanged` in `$T/MeetingSummaryClientTests.swift` Observed: `defaultConfigLeavesPromptsUnchanged` passes in the gate over the suites `MeetingSummaryClientTests` and `AppConfigTests` (152 tests in 2 suites passed, `gate exit=0`). Mutant M1, which removed the empty value guard, failed it and the empty case of `outputLanguageIsTrimmedAndCutToForty`. | Met | - |
| AC-002 | REQ-002 | Given the key set to `Dutch`, When the system prompt is built, Then it ends with `Write the notes in Dutch.` | Test `outputLanguageAppendsOneSentence` in `$T/MeetingSummaryClientTests.swift` Observed: `outputLanguageAppendsOneSentence` passes and also asserts that `summaryInstructions` equals the old instructions plus `\n\nWrite the notes in Dutch.`. Mutant M9 (wording) failed it, mutant M17 (name dropped from the copy) failed it. | Met | - |
| AC-003 | REQ-003 | Given a config file without the keys, When it is decoded, Then the language is empty and the cap is 0 | `gate 'AppConfigTests'` passes with the new asserts in `$T/ModelsTests.swift` Observed: the added asserts in `AppConfigTests` pass (defaults, missing fields, round trip, snake_case keys). Mutants M13 (default cap 1000), M14 (wrong coding key), M15 (decode line dropped) and M16 (wrong fallback) each failed a named test. | Met | - |
| AC-004 | REQ-004 | Given a cap of 1,000 and a transcript of 5,000 characters, When the prompt is built, Then the transcript sent is 1,000 characters in all: 579 leading and 386 trailing characters around the marker `[... 4035 characters omitted ...]`, which counts inside the cap, and a capped summary ends with the notice line (amended by the operator's approval D of 2026-12-06, parent `decision-record.md` Q099) | Test `transcriptCapKeepsHeadAndTail` at `app/muesli-native/tests/muesli-tests/meeting-summary-client-tests.swift:2111` and `cappedTranscriptNeverExceedsTheCap` at `:2145`, plus `notesWithCapNotice` cases at `:2182-2188` Observed: `transcriptCapKeepsHeadAndTail` covers 1,000 characters with a cap of 500 (279 leading, 186 trailing, marker naming 535) and the 5,000 character case with a cap of 1,000 (579 leading, 386 trailing, marker naming 4035). Mutants M3 (50 percent head), M7 (wrong omitted count) and M10 (tail from the head count) failed it. At HEAD the cap logic sits at `app/muesli-native/sources/muesli-native-app/meeting-summary-client.swift:255-271` and the notice at `:277-290`. | Met | - |
| AC-007 | REQ-004 | Given a capped transcript, When the summary is returned, Then the notes end with one notice line naming the omitted count and a repeated notice is replaced, not duplicated | Test `notesWithCapNotice` cases in `$T/MeetingSummaryClientTests.swift` and `notesWithCapNotice` at `app/muesli-native/sources/muesli-native-app/meeting-summary-client.swift:277-290` Observed at HEAD on 2026-12-18: `MeetingSummaryCapNoticeTests` and the `notesWithCapNotice` asserts exist at `meeting-summary-client-tests.swift:2182-2188`, and `summarize` returns `notesWithCapNotice` at `:341`. | Met | - |
| AC-005 | REQ-005 | Given a cap of 1,000 and a transcript of 1,000 characters, When the prompt is built, Then the transcript is unchanged | Test `transcriptAtCapIsUnchanged` in `$T/MeetingSummaryClientTests.swift` Observed: `transcriptAtCapIsUnchanged` covers caps of 500, 0, -1 and 1,000 on 500 characters and the one character longer boundary. Mutants M2 (at-cap inclusive), M7 and M8 (zero cap caps) failed it. | Met | - |
| AC-006 | REQ-006 | Given the staged app, When its binary is searched, Then both key names are found | `grep -caF meeting_summary_output_language "$C/stage/Muesli.app/Contents/MacOS/Muesli"` and the same for `meeting_summary_max_transcript_characters` each print 1 or more Observed: after `bash scripts/fork.sh build` printed its `ok` line, both greps printed 1. | Met | - |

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

Closed on 2026-12-18 in the recC lane. AC-001 to AC-007 are Met with the evidence recorded above and re-checked at HEAD, the cap wording of AC-004 follows the operator's approval D of 2026-12-06 (parent `decision-record.md` Q099). The goal of this phase also lists the check after install point B, a re-summarize with the language key set, and that check waits for the operator and is listed as an operator item in `implementation-summary.md`. No acceptance row depends on it.
<!-- /ANCHOR:closure -->
