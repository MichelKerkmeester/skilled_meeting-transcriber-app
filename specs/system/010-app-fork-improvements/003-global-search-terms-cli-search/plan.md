---
title: "Implementation Plan: Phase 3: global-search-terms-cli-search"
description: "Replace the quoted bind of searchSnapshot with a small expression builder and add a read-only CLI search."
trigger_phrases:
  - "global search terms cli search plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 3: global-search-terms-cli-search

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6 toolchain on macOS, SwiftPM package `transcriber-app/native/TranscriberNative`, bash for `scripts/fork.sh` |
| **Framework** | SQLite FTS5 through the C API, swift-argument-parser for the CLI |
| **Storage** | The app database `transcriber.db`, read-only from the CLI. No new table |
| **Testing** | Swift Testing suites in `TranscriberTests`, run with `swift test --filter 'GlobalSearchTests|GlobalSearchWorkerTests|TranscriberCLITests|ForkQueryPlanTests'` |

### Overview
Replace the quoted bind of `searchSnapshot` with a small expression builder. `historyIDs` keeps its literal phrase bind, because the chat history tool tells the model that its query is a literal phrase (`ChatLibraryTools.swift:65`) and filters chat hits on that phrase (`ChatLibraryTools.swift:224-232`). Add a read-only open that installs no schema, then build the CLI command on it. Add a query plan test for the folder list and change no line of `DictationStore.swift`.

### Patch
- **File**: `transcriber-app/fork/patches/0005-global-search-terms-and-cli-search.patch`
- **Size estimate**: M to L, about 110 source lines and 110 test lines in 3 source files plus one new test file
- **Applies after**: every patch with a lower number. It is saved in the authoring clone on top of them.
- **Patch 0001**: Not applicable. This phase touches neither `TranscriberController.swift` nor `Models.swift`.

### Unknowns
- Resolved by the final review: the CLI uses `GlobalSearchIndex` directly with `readOnly: true`, so `GlobalSearchService` needs no read-only switch. The service changes its title tier only.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] `ls transcriber-app/fork/patches | wc -l` prints 4, so every earlier patch is saved
- [ ] The anchor checks in `tasks.md` Phase 1 print the lines this plan quotes
- [ ] `git status --short -- transcriber-app scripts/fork.sh` shows only changes that earlier phases of this packet made

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `gate 'GlobalSearchTests|GlobalSearchWorkerTests|TranscriberCLITests|ForkQueryPlanTests'` exits 0 and its last lines say `passed`
- [ ] `bash scripts/fork.sh build` ends with a line that starts with `ok` and names `fork settings`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Query expression builder

### Key Components
- **`GlobalSearchIndex.matchExpression(for:)`**: Turns a query into a quoted term list. Without it the two bind sites would each parse the query.
- **`GlobalSearchIndex.init(databaseURL:readOnly:)`**: Opens read-only for the CLI. Without it the CLI writes schema into a database the running app owns.
- **`MeetingsSearchCommand`**: The new subcommand. It is not shaped like `MeetingsListCommand`, because that one calls `withMigration`, which writes. The search command never migrates.
- **`ForkQueryPlanTests`**: Guards the index use that makes item 12 a non-issue.

### Data Flow
The app or the CLI hands a query to `GlobalSearchService`. The index builds the match expression, runs the FTS query, validates each hit against its source and returns rows. The CLI wraps the rows in the standard envelope.
### Design Contract

Added by the final review of 2026-12-05, so the implementation needs no guesswork. The names and the wording below are binding.

- **Terms.** `package static func searchTerms(for query: String) -> [String]` on `GlobalSearchIndex`. It walks the trimmed query once. A `"` switches phrase mode on or off and is never part of a term. Outside phrase mode, whitespace ends a term. Inside phrase mode, whitespace stays in the term. An unbalanced quote runs to the end of the query. Empty terms are dropped.
- **Expression.** `package static func matchExpression(for query: String) -> String` wraps each term of `searchTerms` in double quotes and joins them with one space. With no term it returns `""`, an empty phrase that matches nothing. Examples: `launch budget` gives `"launch" "budget"`. `"launch budget" Q3` gives `"launch budget" "Q3"`. `orchid OR secret` gives `"orchid" "OR" "secret"`, so the operator is a plain word. A lone `"` gives `""`.
- **Bind sites.** Only the bind in `searchSnapshot` at line 285 uses `matchExpression(for: text)`. The bind in `historyIDs` at line 226 and the screen history bind at `VisualMemoryStore.swift:579` stay literal phrases.
- **Read-only open.** `public init(databaseURL: URL, readOnly: Bool = false) throws`. It stores `private let readOnly: Bool` and opens with `SQLITE_OPEN_READONLY | SQLITE_OPEN_FULLMUTEX` when the flag is set. `installAvailableSources()` runs `BEGIN IMMEDIATE` and schema statements, so a read-only index never calls it: not in the initializer at line 52, not in `searchSnapshot` at line 260 and not in `historyIDs` at line 215.
- **Service.** `GlobalSearchService` gets no read-only switch. Its only change is the title tier at lines 112 to 117: a result is in the top tier when its title holds every term of `GlobalSearchIndex.searchTerms(for: text)`, compared case-insensitively. With no term, no result is in the top tier. `excerpt` stays as it is, because it serves screen history, which still matches a phrase.
- **CLI row.** `struct MeetingSearchRow: Encodable` with `let id: Int64`, `let title: String`, `let startTime: String` in ISO-8601 and `let excerpt: String`.
- **CLI command.** `struct MeetingsSearchCommand: ParsableCommand` with the command name `search`, `@OptionGroup var global: GlobalOptions`, `@Argument var query: String`, `@Option var limit: Int = 10`, `@Option var from: String?` and `@Option var until: String?`. The work is in `static func rows(context: CLIContext, query: String, limit: Int, from: Date?, until: Date?) throws -> [MeetingSearchRow]`, so a test can call it with a temp context. `run()` parses the two dates as ISO-8601, calls `rows` and prints with `emitSuccess(command: "transcriber-cli meetings search", ...)`.
- **`rows`.** A limit outside 1 to 50 or an empty trimmed query throws `CLIError.invalidInput`. A missing database file returns no rows. Otherwise it opens `GlobalSearchIndex(databaseURL: context.databaseURL, readOnly: true)` and searches the kind `.meeting` only. Any error from the open or the search becomes `CLIError.notFound("The search index is not available.", fix: "Open Skilled Transcriber once so it builds the index, then retry.")`, the case that carries a `fix` text. `rows` never calls `withMigration`, `migrationWarnings` or `migrateIfNeeded`.
- **Spec row.** Name `meetings search`, usage `transcriber-cli meetings search <query> [--limit <1-50>] [--from <ISO8601>] [--until <ISO8601>]`, summary `Search meetings by words. Read-only.`
- **Tests in `GlobalSearchTests.swift`**, on the suite's own `Fixture`:
  - `multiWordQueryMatchesNonAdjacentTerms`: a meeting whose text holds `alpha beta gamma` is found by `alpha gamma`. Fails before the change.
  - `quotedQueryKeepsPhraseMatch`: the same meeting is not found by `"alpha gamma"` and is found by `"alpha beta"`.
  - `operatorCharactersAreEscaped`: `matchExpression(for: "orchid OR secret")` equals `"orchid" "OR" "secret"`, and a query of one `"` returns no result and throws nothing.
  - `titleTierUsesAllTerms`: through `GlobalSearchService`, an older meeting titled `Alpha gamma review` ranks above a newer one that holds both words in its transcript only.
  - `historyIDsKeepLiteralPhrase`: `historyIDs` with the phrase `alpha gamma` returns nothing for that meeting, while `search` finds it.
- **Tests in `TranscriberCLITests.swift`.** Each builds a database in a temp folder with the table statements of `GlobalSearchTests.Fixture` (lines 15 to 26), opens one read-write `GlobalSearchIndex` on it to install the index, inserts its meetings, releases that index and passes `CLIContext(dbPath: <temp>/transcriber.db, supportDir: <temp>)`:
  - `meetingsSearchReturnsBoundedRows`: three matching meetings and a limit of 2 give 2 rows.
  - `meetingsSearchLeavesDatabaseUntouched`: the bytes of `transcriber.db` are equal before and after `rows`.
  - `meetingsSearchWithoutIndexReportsFix`: a database with the source tables and no index tables makes `rows` throw a `CLIError`, and afterwards `SELECT count(*) FROM sqlite_master WHERE name LIKE 'global_search%'` is 0. This is the assert that catches a read-write open.
  - `specListsMeetingsSearch`: `TranscriberCLI.specPayload()` holds a command named `meetings search`.
- **Query plan guard.** `ForkQueryPlanTests.swift` holds `@Suite("Fork query plan") struct ForkQueryPlanTests` with one test, `folderListUsesChronologicalIndex`. It creates the schema with `CLIContext(dbPath: <temp>/transcriber.db, supportDir: nil).store.migrateIfNeeded()`, opens the file with `sqlite3_open` and runs `EXPLAIN QUERY PLAN SELECT id FROM meetings WHERE folder_id = 1 AND deleted_at IS NULL ORDER BY julianday(start_time) DESC, id DESC LIMIT 10`. The plan text holds `idx_meetings_folder_chronological`. The guard covers the index a repin could drop. It cannot see a change to the query text inside `DictationStore.swift`.

<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `GlobalSearchIndex.searchSnapshot` | Producer of the match bind | update | `grep -c 'matchExpression' $S/TranscriberCore/GlobalSearchIndex.swift` prints 2 or more |
| `GlobalSearchIndex.historyIDs` | Second producer, used by the chat history tool and the recap search | unchanged, stays a literal phrase | Test `historyIDsKeepLiteralPhrase` |
| `GlobalSearchService.searchResponse` | Consumer that ranks and excerpts | update | Test `titleTierUsesAllTerms` |
| `VisualMemoryStore.searchMoments` | Same-class producer for screen history | unchanged | Out of scope: screen history has its own store and CLI command |
| `MeetingChatRetrieval.retrieve` | Sibling search with term semantics | unchanged | Phase 010 owns it |
| `references/cli-capabilities.md` | Documents the CLI contract | update | `grep -c 'meetings search' references/cli-capabilities.md` |
| `TranscriberCLI.specPayload` | Hand-maintained command list | update | Test `specListsMeetingsSearch` |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup rebuilds the authoring clone, re-reads the bind sites in `GlobalSearchIndex.swift` and reruns the query plan. Implementation edits `GlobalSearchIndex.swift`, `GlobalSearchService.swift` and `TranscriberCLI.swift`, adds `ForkQueryPlanTests.swift` and saves patch 0005. Verification runs the four suites and `bash scripts/fork.sh build`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The one command is `gate 'GlobalSearchTests|GlobalSearchWorkerTests|TranscriberCLITests|ForkQueryPlanTests'`. It must exit 0 and end with a `passed` line. `gate` is defined in the `tasks.md` notation block and runs the same sync and `swift test` call as `run_tests` in `scripts/fork.sh`.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Expression builder, phrase, escaping and title tier in `GlobalSearchTests` | Swift Testing |
| Integration | CLI command, envelope, missing index and untouched database in `TranscriberCLITests`. Query plan in `ForkQueryPlanTests` | Swift Testing with a temporary database |
| Manual | Two-word search in the app and one CLI search after install point B | Skilled Transcriber and `transcriber-cli` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Swift toolchain and `swift test` | External | Green | No test can run and the phase stops |
| Network access to `github.com/the upstream project` for the authoring clone | External | Green | The patch cannot be saved with upstream blob ids |
| "Apple Development" signing identity for `fork.sh build` | Internal | Green | The build refuses with exit 2 |
| Skilled Transcriber closed for `fork.sh install` | Internal | Operator step | The install refuses with exit 2 and the user-visible check waits |
| System SQLite with FTS5 | External | Green | The tests cannot build the index |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: The app's search returns clearly worse results for the operator, or the CLI search changes the database file.
- **Procedure**: Run `git apply --directory=transcriber-app --reverse transcriber-app/fork/patches/0005-global-search-terms-and-cli-search.patch`, delete that patch file, remove this phase's entries from the test filter list in `scripts/fork.sh` and its row in `transcriber-app/fork/README.md`. Then run `bash scripts/fork.sh build`. If the patch was already installed, the operator quits Skilled Transcriber and the session runs the undo line that `fork.sh install` printed, which restores the dated app backup from `~/Library/Application Support/transcriber-fork/backups/` and the dated config backup. A fresh `bash scripts/fork.sh install` of the rebuilt app is the other route. No later phase touches these files.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Phase 002 for patch order | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Phase 004 |
<!-- /ANCHOR:phase-deps -->

---
