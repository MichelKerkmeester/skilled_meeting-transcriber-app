---
title: "Get a dictation"
description: "The dictations get command returns one dictation record, including its raw text, by ID."
trigger_phrases:
  - "get a dictation"
  - "transcriber-cli dictations get"
  - "full dictation record"
  - "dictation by id"
version: 1.0.0.0
---

# Get a dictation (transcriber-cli dictations get)

## 1. OVERVIEW

The dictations get command returns one dictation record, including its raw text, by ID.

A caller uses it after `dictations list` to read the transcript of one entry. The payload keeps the ID, timestamp, duration, word count and app context.

---

## 2. HOW IT WORKS

The command takes the dictation ID as its argument. It calls `ensureDatabaseAvailable` first, so a missing database fails with `database_unavailable` and "No Skilled Transcriber database exists at the resolved path."

`dictation` selects a row where `deleted_at` is null. An unknown or deleted ID fails with `not_found` and "No dictation exists with id ...". The success envelope carries a `DictationDetailPayload`.

`DictationDetailPayload` adds `rawText` to the list fields and omits `source` and the target app fields. The global `--db-path` and `--support-dir` options choose the database.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/transcriber-cli/cli.swift` | Handler | line 887: DictationsGetCommand declares the subcommand and prints the detail payload |
| `native/sources/transcriber-core/dictation-store.swift` | Shared | line 1420: dictation reads one dictation record by ID |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/cli-tests.swift` | Automated test | Checks that `DictationDetailPayload` omits target app metadata from the encoded payload |
| `native/tests/transcriber-tests/dictation-store-tests.swift` | Automated test | Reads a dictation back by ID, including the stored raw text |

---

## 4. SOURCE METADATA

- Group: Command line
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `command-line/dictations-get.md`
- Origin: upstream

Related references:
- [dictations-list.md](dictations-list.md) - Lists recent dictations with metadata
- [meetings-get.md](meetings-get.md) - Reads a full meeting record by ID
