---
title: "Feature Specification: Phase 3: global-search-terms-cli-search"
description: "Global search binds the whole query as one literal phrase, the CLI has no meeting search and the research claims the folder list defeats its index."
trigger_phrases:
  - "global search terms cli search"
  - "phase 3 global search terms cli search"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 3: global-search-terms-cli-search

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
| **Phase** | 3 of 10 |
| **Predecessor** | 002-dictionary-threshold-import-diagnostics |
| **Successor** | 004-template-transfer-snapshot-fallback |
| **Handoff Criteria** | `transcriber-app/fork/patches/0005-global-search-terms-and-cli-search.patch` is saved and applied to the tree, the gate filter `GlobalSearchTests|GlobalSearchWorkerTests|TranscriberCLITests|ForkQueryPlanTests` passes and `bash scripts/fork.sh build` ends with its `ok` line. Superseded in part: the patch deliverable was retired by 014-fork-model-switch, which deleted the patch folder and made the tree the source (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38-40`, `app/fork/README.md:18-20`) |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 3** of the Skilled Transcriber app fork improvements specification. It covers research items 3, 11 and 12 and ships as one fork patch.

**Scope Boundary**: `GlobalSearchIndex.swift`, `GlobalSearchService.swift`, the meetings command in `TranscriberCLI.swift` and one new test file. `DictationStore.swift` is read and not changed.

**Dependencies**:
- Phase 002 only for patch order. No code in this phase needs phases 001 or 002

**Deliverables**:
- Patch file `transcriber-app/fork/patches/0005-global-search-terms-and-cli-search.patch`, saved with `git diff --full-index` on top of every earlier patch
- Test filter `GlobalSearchTests|GlobalSearchWorkerTests|TranscriberCLITests|ForkQueryPlanTests` added to the gate in `scripts/fork.sh`
- Patch row in `transcriber-app/fork/README.md` section 2

**Patch decision for files shared with patch 0001**: Not applicable. This phase touches neither `TranscriberController.swift` nor `Models.swift`.

**Upstream overlap**: None of #638, #642, #644, #648, #611, #413 or #526. The research lists items 3, 11 and 12 as untracked upstream and names #167 for CLI write actions, which this phase does not add.

**Repin conflict risk**: Low. `GlobalSearchIndex.swift`, `GlobalSearchService.swift` and `TranscriberCLI.swift` are absent from the file lists of #642, #644 and #648 as read on 2026-12-05. `DictationStore.swift` is in #648, which is one reason the guard test lives in a new file.

**User-visible check after install**: In the app's global search, type two words that occur apart in one meeting: the meeting is listed. The operator runs `transcriber-cli meetings search "<two words>" --limit 3` in a terminal and gets `ok` true with that meeting. No agent runs the CLI against the real library.

**Worth patching**: Yes for term search and the CLI command. No source change for item 12: the claim is refuted and only a guard test is planned.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The global index wraps the whole query in one pair of quotes before it binds it (`GlobalSearchIndex.swift:226,285`), so two words match only when they stand next to each other. Meeting chat splits the same question into terms (`MeetingChatRetrieval.swift:33-34,44`), so one question finds different meetings in two places. `transcriber-cli meetings` offers `list`, `get` and `update-notes` only (`TranscriberCLI.swift:463`), so a script reads the whole list to find a meeting.

### Purpose
A multi-word query finds every document that holds all its words, in the app and through one read-only CLI command.

### Research Claims Checked
- Item 3, confirmed as behavior. Lines 226 and 285 bind `"` + query + `"`. The doc comment at line 244 calls it `Bounded, literal phrase search`, so the phrase match is upstream's stated design and this phase changes it on purpose. A quoted query keeps the phrase match.
- Item 11, confirmed with a corrected anchor. The research names `TranscriberCLI/HistoryCommand.swift`. The meetings command lives in `TranscriberCLI/TranscriberCLI.swift:462-503`. `history sample --query` at `HistoryCommand.swift:24` already filters a time interval by topic, which is a sampler and not a search.
- Item 11, confirmed risk. `GlobalSearchIndex.init` opens the database with `SQLITE_OPEN_READWRITE` at line 47 and `searchSnapshot` installs schema at line 260. The system rule forbids a database write while Skilled Transcriber runs, so the CLI path must open read-only and install nothing.
- Item 12, REFUTED. The research says the folder list orders by `julianday(start_time)` and defeats the existing index. `DictationStore.swift:414-417` creates the expression index `idx_meetings_folder_chronological` on exactly `(folder_id, julianday(start_time) DESC, id DESC)`. `EXPLAIN QUERY PLAN` on an in-memory copy of the schema, run on 2026-12-05 with SQLite 3.54.0, printed `SEARCH meetings USING INDEX idx_meetings_folder_chronological (folder_id=?)`. The lines the research cites, 415-417, are that index. The Measured Behavior block holds the run.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ sed -n 244p transcriber-app/native/TranscriberNative/Sources/TranscriberCore/GlobalSearchIndex.swift
    /// Bounded, literal phrase search. An empty kind set means no results, never all content.
$ grep -c 'replacingOccurrences(of: ' transcriber-app/native/TranscriberNative/Sources/TranscriberCore/GlobalSearchIndex.swift
2
$ grep -c MeetingsSearch transcriber-app/native/TranscriberNative/Sources/TranscriberCLI/TranscriberCLI.swift
0
$ printf 'CREATE TABLE meeting_folders(id INTEGER PRIMARY KEY, parent_id INTEGER)\x3b CREATE TABLE meetings(id INTEGER PRIMARY KEY, start_time TEXT, folder_id INTEGER, deleted_at TEXT)\x3b CREATE INDEX idx_meetings_folder_chronological ON meetings(folder_id, julianday(start_time) DESC, id DESC) WHERE deleted_at IS NULL\x3b EXPLAIN QUERY PLAN SELECT id FROM meetings WHERE folder_id = 1 AND deleted_at IS NULL ORDER BY julianday(start_time) DESC, id DESC LIMIT 10\x3b' | sqlite3 :memory:
QUERY PLAN
`--SEARCH meetings USING INDEX idx_meetings_folder_chronological (folder_id=?)
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Build the FTS match expression from the query's terms. Each term is quoted and required. A part the user put in double quotes stays one phrase
- Use that expression at the `searchSnapshot` bind in `GlobalSearchIndex.swift`. The `historyIDs` bind stays a literal phrase, because the chat history tool depends on it
- Make the title tier in `GlobalSearchService.swift` work for a query whose words are not adjacent. The excerpt of an index hit comes from the FTS `snippet` function and already follows the terms
- Add `transcriber-cli meetings search <query>` with `--limit`, `--from` and `--until`, opening the database read-only and installing no schema
- Add the command to the `spec` payload and to `references/cli-capabilities.md`
- Add a test that fails when the folder list stops using `idx_meetings_folder_chronological`

### Out of Scope
- A change to the `ORDER BY` in `DictationStore.swift` - the index already serves it, as measured
- Search over dictations, chat or screen history from the CLI - the request is meetings and `time-turner search` already covers screen history
- CLI write actions - upstream #167 owns them
- A cursor for search results - the service is bounded to 200 hits and nothing asks for more

### Files to Change

Source paths are relative to the system folder. `$S` is `transcriber-app/native/TranscriberNative/Sources` and `$T` is `transcriber-app/native/TranscriberNative/Tests/TranscriberTests`. Line ranges are those of the pinned tree at `v0.8.6` with patches 0001 and 0002 applied.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `$S/TranscriberCore/GlobalSearchIndex.swift` | Modify | Lines 46-53 read-only open that installs no schema, 215 and 260 schema install skipped when read-only, 285 match expression. The `historyIDs` bind at 226 stays a literal phrase |
| `$S/TranscriberCore/GlobalSearchService.swift` | Modify | Lines 112-117 title tier by all terms. No read-only switch and no excerpt change |
| `$S/TranscriberCLI/TranscriberCLI.swift` | Modify | Line 412 spec row, line 463 subcommand list, new `MeetingsSearchCommand` after line 502 |
| `$T/GlobalSearchTests.swift` | Modify | Tests for terms, quoted phrase and escaping |
| `$T/TranscriberCLITests.swift` | Modify | Tests for the command, the spec row and the read-only open |
| `$T/ForkQueryPlanTests.swift` | Create | Query plan guard for the folder list. A new file, because `DictationStoreTests.swift` is in upstream PR #648 |
| `references/cli-capabilities.md` | Modify | Document `meetings search` |
| `scripts/fork.sh` | Modify | Four suites added to the test filter list |
| `transcriber-app/fork/README.md` | Modify | Patch row and patch count |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | A query of two words matches a document that holds both words in any order and position. A document that holds only one of them does not match. |
| REQ-002 | A query in double quotes keeps the phrase match, and a query that holds FTS operators such as `OR`, `*` or `-` is treated as plain words and never raises an FTS syntax error. |
| REQ-003 | `transcriber-cli meetings search` opens the database with `SQLITE_OPEN_READONLY` and never runs the schema install. The database file's bytes are identical before and after a search. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-004 | `transcriber-cli meetings search <query> [--limit <n>] [--from <ISO8601>] [--until <ISO8601>]` returns the standard envelope with the id, title, date and excerpt of each hit, newest first within the title tier. |
| REQ-005 | When the search index tables are missing, the command fails with an error whose `fix` says to open Skilled Transcriber once so the app builds the index. It does not build the index itself. |
| REQ-006 | The `spec` payload lists `meetings search` and `references/cli-capabilities.md` documents it. |
| REQ-007 | The title tier of `GlobalSearchService` works when the query's words are not adjacent: a title that holds every term ranks first. The excerpt of an index hit comes from the FTS `snippet` function and needs no change. The private `excerpt` helper serves screen history only, which still matches a phrase, and stays as it is. |
| REQ-008 | A test fails when the folder meeting list stops using `idx_meetings_folder_chronological`. `DictationStore.swift` has no hunk in the patch. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `gate 'GlobalSearchTests|GlobalSearchWorkerTests|TranscriberCLITests|ForkQueryPlanTests'` exits 0 and ends with a `passed` line.
- **SC-002**: After install point B a two-word query finds a meeting whose words are apart, in the app and through the CLI.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | The app builds and refreshes the search index | The CLI reports the missing-index error on a database the app never opened | The error's fix text tells the user to open Skilled Transcriber once |
| Risk | Term search in `historyIDs` would contradict the chat history tool, which tells the model its query is a literal phrase and filters chat hits on it (`ChatLibraryTools.swift:65,224-232`) | Med | `historyIDs` keeps its literal phrase bind. Test `historyIDsKeepLiteralPhrase` guards it and the chat suites run after the tree gate |
| Risk | The plan guard copies the folder SQL into the test and can drift from the store | Low | The test builds the schema through `DictationStore` itself and states in a comment which query it mirrors |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: A search binds at most 4,096 bytes of query, the existing limit at `GlobalSearchIndex.swift:262`, and returns at most 200 rows.

### Security
- **NFR-S01**: The CLI search writes nothing: the database is opened read-only and no schema statement runs.

### Reliability
- **NFR-R01**: An FTS syntax error cannot reach the user, because every term is quoted and inner quotes are doubled.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: An empty or whitespace query returns no rows, as today.
- Maximum input: A query at the 4,096 byte limit is split into terms and bound once.
- Failure path: A query that is only a quote character is treated as an empty term list and returns no rows.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 14/25 | 3 source files, a new CLI command and a new test file, about 220 lines |
| Risk | 10/25 | Changes a search contract upstream calls deliberate and adds a database reader |
| Research | 8/20 | One claim refuted by a measured query plan, one anchor corrected |
| **Total** | **32/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Should a quoted phrase and loose terms mix in one query, such as `"launch budget" Q3`? The plan says yes, because FTS5 supports it at no extra cost.
- Answered on 2026-12-05: the chat history tool and the recap search keep literal-phrase matching. `historyIDs` stays on a literal phrase, because `ChatLibraryTools.swift:65` tells the model so.
<!-- /ANCHOR:questions -->

---
