---
title: "Acceptance Criteria: Phase 3: global-search-terms-cli-search"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "global search terms cli search acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/003-global-search-terms-cli-search"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "fixa-lane"
    recent_action: "Closed in the fixA lane on 2026-12-18"
    next_safe_action: "Operator: install, in-app check, commit go-ahead"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-003-global-search-terms-cli-search"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 3: global-search-terms-cli-search

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/003-global-search-terms-cli-search
**Level:** 2
**Status:** Closed on 2026-12-18 in the fixA lane: every row is Met, the install and the manual checks in the running app deferred to the operator
**Date:** 2026-12-05
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate` is the function in the `tasks.md` notation block. `$S`, `$T` and `$C` are the variables defined there.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given a meeting whose notes hold `budget` and `launch` in different paragraphs, When the query is `launch budget`, Then the meeting is returned | Test `multiWordQueryMatchesNonAdjacentTerms` in `$T/GlobalSearchTests.swift` (Observed 2026-12-05: test passed in the 91-test run, and a mutant with the old literal bind failed it) | Met | - |
| AC-002 | REQ-002 | Given the query `"launch budget"` in quotes, When the search runs, Then only documents with the adjacent phrase match | Tests `quotedQueryKeepsPhraseMatch` and `operatorCharactersAreEscaped` in `$T/GlobalSearchTests.swift` (Observed 2026-12-05: both tests passed in the 91-test run) | Met | - |
| AC-003 | REQ-003 | Given a database with a built search index, When `meetings search` runs, Then the file hash is unchanged | Test `meetingsSearchLeavesDatabaseUntouched` in `$T/TranscriberCLITests.swift` compares the file hash before and after (Observed 2026-12-05: test passed, the database bytes before and after were equal) | Met | - |
| AC-004 | REQ-004 | Given three matching meetings, When `meetings search budget --limit 2` runs, Then the envelope holds 2 rows and `ok` true | Test `meetingsSearchReturnsBoundedRows` in `$T/TranscriberCLITests.swift` (Observed 2026-12-05: test passed, limit 2 gave 2 rows and limit 10 gave 3) | Met | - |
| AC-005 | REQ-005 | Given a database without `global_search_fts`, When `meetings search` runs, Then the envelope holds `ok` false and that fix text | Test `meetingsSearchWithoutIndexReportsFix` in `$T/TranscriberCLITests.swift` (Observed 2026-12-05: test passed, the fix text matched and no global_search table existed afterwards) | Met | - |
| AC-006 | REQ-006 | Given the spec payload, When it is read, Then one row is named `meetings search` | Test `specListsMeetingsSearch` and `grep -c 'meetings search' references/cli-capabilities.md` prints 1 or more (Observed 2026-12-05: test passed and `grep -c 'meetings search' references/cli-capabilities.md` printed 1) | Met | - |
| AC-007 | REQ-007 | Given a query of two non-adjacent words, When results are ranked, Then a title holding both words sorts before a body-only match | Test `titleTierUsesAllTerms` in `$T/GlobalSearchTests.swift` (Observed 2026-12-05: test passed, and a mutant with the old literal bind failed it) | Met | - |
| AC-008 | REQ-008 | Given a fresh store, When the folder query plan is read, Then it names `idx_meetings_folder_chronological` | Test `folderListUsesChronologicalIndex` in `$T/ForkQueryPlanTests.swift` and `grep -c 'DictationStore.swift' transcriber-app/fork/patches/0005-global-search-terms-and-cli-search.patch` prints 0 (Observed 2026-12-05: test passed and `grep -c 'DictationStore.swift' transcriber-app/fork/patches/0005-global-search-terms-and-cli-search.patch` printed 0) | Met | - |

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

All eight criteria are `Met` with observed evidence, and the fixA lane closed the one open doc item on 2026-12-18: `references/cli-capabilities.md` now quotes the CLI's real messages at HEAD (`The search index is not available.`, `Open Skilled Transcriber once so it builds the index, then retry.`, `No Skilled Transcriber database exists at <path>.`, `Check the --db path, or open Skilled Transcriber once so it creates the library.`) and names the feature `global-search-terms-and-cli-search` instead of the retired patch 0005. Install point B, the operator's user-visible check and the commit on the operator's go-ahead are deferred to the operator and stay unticked in `tasks.md`
<!-- /ANCHOR:closure -->
