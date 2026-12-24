---
title: "Search meetings"
description: "The meetings search command finds stored meetings that hold every word of a query and prints the id, title, start time and an excerpt."
trigger_phrases:
  - "search meetings"
  - "transcriber-cli meetings search"
  - "find a meeting by word"
  - "read only meeting search"
version: 1.0.0.0
---

# Search meetings (transcriber-cli meetings search)

## 1. OVERVIEW

The meetings search command finds stored meetings that hold every word of a query and prints the id, title, start time and an excerpt.

In this fork the command is new. It is read-only and answers from the global search index, not from the meeting tables.

A caller runs it to find a meeting by a word it remembers, such as the word budget.

---

## 2. HOW IT WORKS

`transcriber-cli meetings search <query>` takes `--limit` from 1 to 50 with a default of 10, plus the optional `--from` and `--until` bounds in ISO-8601. A blank query and a limit outside that range are input errors.

The command parses the two dates and calls `MeetingsSearchCommand.rows(context:query:limit:from:until:)`. That function opens `GlobalSearchIndex` with `readOnly` set, asks for the `meeting` kind only and never migrates the store, so a read-only database file works. A missing database is a database unavailable error. A missing index is a not found error whose fix asks the caller to open Skilled Transcriber once so it builds the index.

`matchExpression(for:)` turns each term into one quoted phrase and joins the phrases, so a meeting matches when it holds all the terms in any position and the words need not sit next to each other. Rows come with title matches first, then the newest meeting, then the lowest id. Each row is a `MeetingSearchRow` with `id`, `title`, `startTime` and `excerpt`.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/transcriber-cli/cli.swift` | Handler | line 636: MeetingsSearchCommand declares the query options and prints the rows |
| `native/sources/transcriber-core/global-search-index.swift` | Shared | line 65: GlobalSearchIndex opens the index read-only and runs the query |
| `native/sources/transcriber-core/global-search-index.swift` | Shared | line 112: matchExpression makes each term a literal phrase |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/cli-tests.swift` | Automated test | `meetingsSearchReturnsBoundedRows` and `meetingsSearchWithoutIndexReportsFix` exercise `MeetingsSearchCommand.rows` |
| `native/tests/transcriber-tests/global-search-tests.swift` | Automated test | `operatorCharactersAreEscaped` checks that `matchExpression` keeps words literal |

---

## 4. SOURCE METADATA

- Group: Command line
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `command-line/meetings-search.md`
- Origin: fork-added (global-search-terms-and-cli-search)

Related references:
- [meetings-list.md](meetings-list.md) - Lists recent meetings with their ids
- [meetings-get.md](meetings-get.md) - Reads the record a hit points at
