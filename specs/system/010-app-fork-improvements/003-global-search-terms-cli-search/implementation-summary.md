---
title: "Implementation Summary"
description: "Patch 0005 is saved, applied to the tree and tested. The build, install point B and the commit are still open."
trigger_phrases:
  - "global search terms cli search implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/003-global-search-terms-cli-search"
    last_updated_at: "2026-12-05T11:31:23Z"
    last_updated_by: "generate-context"
    recent_action: "Implemented patch 0005 through vibe, gates green, build waits for install point A"
    next_safe_action: "Wait for install point B (phase 007), then the operator's check, then the commit go-ahead"
    packet_purpose: "Purpose: A multi-word query finds every document that holds all its words, in the app and through one read-only CLI command."
    blockers: []
    key_files:
      - "specs/system/010-app-fork-improvements/003-global-search-terms-cli-search/spec.md"
      - "specs/system/010-app-fork-improvements/003-global-search-terms-cli-search/plan.md"
      - "specs/system/010-app-fork-improvements/003-global-search-terms-cli-search/tasks.md"
      - "specs/system/010-app-fork-improvements/003-global-search-terms-cli-search/acceptance-criteria.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-003-global-search-terms-cli-search"
      parent_session_id: null
    session_ref:
      runtime: "claude"
      sessionId: "5562E1EE-0AAE-4166-9D8B-0EF03B7B9AD5"
      workspace: "~/MEGA/Development/AI Systems/AI Systems/Muesli Meeting Transcriptions"
      savedAt: "2026-12-05T11:31:23Z"
      locatorKind: "transcript_path"
      version: 1
    completion_pct: 80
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
| **Spec Folder** | 003-global-search-terms-cli-search |
| **Completed** | Not completed. Implemented and built 2026-12-05. Install point B and the commit are open |
| **Level** | 2 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

Patch `muesli-app/fork/patches/0005-global-search-terms-and-cli-search.patch` (29,540 bytes) is saved on top of patches 0001 to 0004 and applied to the tree.

### Phase 3: global-search-terms-cli-search

A multi-word query now finds every document that holds all its words in any position, in the app and through a new read-only command, `muesli-cli meetings search`. A part in double quotes stays one phrase, and `OR`, `*` and `-` read as plain words. The chat history lookup keeps its literal phrase. The folder list needed no change, because its index is already used, and a new guard test checks that.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| `$S/MuesliCore/GlobalSearchIndex.swift` | Modified | `searchTerms` and `matchExpression`, a `readOnly` open that installs no schema at all three call sites, the `searchSnapshot` bind uses the expression. The `historyIDs` bind stays a literal phrase |
| `$S/MuesliCore/GlobalSearchService.swift` | Modified | The title tier needs every term |
| `$S/MuesliCLI/MuesliCLI.swift` | Modified | `MeetingSearchRow`, `MeetingsSearchCommand`, the subcommand entry and the `meetings search` spec row. The `withMigration` count stays 6 |
| `$T/GlobalSearchTests.swift` | Modified | Five tests |
| `$T/MuesliCLITests.swift` | Modified | Six tests and one temp database helper. Two cover the edge inputs: a blank query and the 4096-byte limit |
| `$T/ForkQueryPlanTests.swift` | Created | `folderListUsesChronologicalIndex` |
| `references/cli-capabilities.md` | Modified | `meetings search` row |
| `scripts/fork.sh` | Modified | Four suites added to `TEST_FILTERS` |
| `muesli-app/fork/README.md` | Modified | Patch row and `5 patch(es)` in the status example |
| `references/history-and-open-items.md` | Modified | Dated timeline row |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The code was written in the authoring clone by DeepSeek V4.1 Flash at max thinking through the Mistral Vibe CLI, in five dispatches (index and service, CLI command, search tests, CLI tests, query plan test) plus one for the docs and the script. Each task was checked by the orchestrator with its own `Verify:` command. A read-only vibe review of the saved patch found one defect this phase introduced: the CLI sort tiebreak compared source ids as strings. A sixth code dispatch made it numeric and a seventh added the two edge-input tests, the clone gate passed again and `resave_patch` rewrote the patch. The review's claim that a punctuation-only term breaks a multi-word query was refuted by SQLite 3.54.0, which drops an empty phrase beside a real term.

The build ran after install point A and staged the app. Install point B is not part of this entry yet.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Open the database read-only for the CLI search and build no index there | The system rule forbids a database write while Muesli runs, and the app keeps the index current through its triggers |
| The CLI sorts its 200 candidate hits itself: a title with every term first, then newest, then lowest id | The index orders by relevance, and REQ-004 asks for newest first within the title tier |
| `historyIDs` stays a literal phrase | The chat history tool tells the model its query is a literal phrase |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| `gate 'GlobalSearchTests|GlobalSearchWorkerTests|MuesliCLITests|ForkQueryPlanTests'` on the clone and on the tree | Test run with 93 tests in 4 suites passed, gate exit=0 (baseline 81 plus 12) |
| Outside-list suites `FeedbackCaptureStoreTests`, `MeetingParticipantStoreTests`, `MeetingChatClientTests`, `MeetingChatReviewTests` | 131 tests in 4 suites passed, same as the pin |
| Whole filter list from `scripts/fork.sh` | 202 tests in 11 suites passed, gate exit=0. The plan said 198. The earlier six suites measure 109, not 107, so 109 plus 93 is 202 and no suite is missing |
| Mutant check: the old literal bind put back in a scratch copy | 3 tests failed (`multiWordQueryMatchesNonAdjacentTerms`, `titleTierUsesAllTerms`, `historyIDsKeepLiteralPhrase`) |
| Edge inputs: scratch mutants | Removing the empty-query guard failed only `meetingsSearchRejectsEmptyQuery`. Removing the 4096-byte guard in `GlobalSearchIndex.searchSnapshot` failed only `meetingsSearchQueryByteLimit` |
| Warnings in the six changed files | 0 each |
| `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` | No output, exit 0 |
| Patch checks | `git apply --reverse --check` exit 0, 0 hits for `REQ-` or `specs/personal`, 0 hits for `DictationStore.swift` |
| `bash scripts/fork.sh build` | Exit 0, last line `ok    .../stage/Muesli.app: signature, com.muesli.app, no update feed, LocalVQE, fork settings`. The staged app holds the string `meetings search` |
| Strict validation of this folder | `RESULT: PASSED`, 0 errors |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **The 4096-byte limit returns no rows and no error.** The guard is upstream's, in the index. The CLI raises an error only for a blank query and a limit outside 1 to 50.
2. **Screen history keeps phrase matching.** A query now matches meetings and other sources by terms, while screen captures still match the whole phrase. The plan scopes screen history out.
3. **A missing database file or an inverted date range gives `ok` true with no rows.** The Design Contract fixes the missing-file case. The CLI does not warn about it, unlike `meetings list`.
4. **Every search or open failure reads as a missing index.** The contract maps any error to the `not_found` error with the open-Muesli fix. A busy database after five seconds gets the same text.
5. **The untouched-database test compares `muesli.db` only.** The no-index test is the one that catches a read-write open.
6. **The user-visible check waits.** Install point B (phase 007) and the operator's check in the app are open, and so is the commit on the operator's go-ahead.
<!-- /ANCHOR:limitations -->

---
