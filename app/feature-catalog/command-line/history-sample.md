---
title: "Sample history"
description: "The history sample command returns bounded samples of the selected saved sources for a fixed interval."
trigger_phrases:
  - "sample history"
  - "transcriber-cli history sample"
  - "read history for a time range"
version: 1.0.0.0
---

# Sample history (transcriber-cli history sample)

## 1. OVERVIEW

The history sample command returns bounded samples of the selected saved sources for a fixed interval.

A caller uses it to gather evidence for a question about past work without asking a model to answer that question.

---

## 2. HOW IT WORKS

### Interval and sources

`transcriber-cli history sample` takes `from` and `until` timestamps, an inclusive start and an exclusive end. Both must carry a timezone, and `HistorySample.date` rejects a value without one. The interval may span at most 31 days, and `query` accepts at most 300 UTF-8 bytes.

`sources` takes a comma-separated list from `meetings`, `dictations`, `commands`, `quill`, `cotypist` and `chat`. Omitting `--sources` or passing an empty list fails with `invalid_input` and exit 4, and the message is "Choose at least one source with --sources, such as meetings,dictations." An unknown source name still fails with `invalid_input` and the message "Unknown history source: <name>".

### Local read and payload

The command reads only the local database, each source when a chosen kind needs it, and makes no model call.

The payload holds `from`, `until`, `meetings`, `history` and `coverage`. `coverage` states that the result is partial and not exhaustive history. `TranscriberHistoryAccess` rechecks every returned source in `sample` before it answers, and a changed source raises `GlobalSearchError.changedSources`.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/transcriber-cli/history-command.swift` | Handler | line 19: HistorySample declares the interval options and the source list and prints the history packet |
| `native/sources/transcriber-core/history-access.swift` | Shared | Buckets the interval, retrieves meetings and revalidates every source |
| `native/sources/transcriber-core/history-reader.swift` | Shared | Reads each optional source class over the interval |
| `native/sources/transcriber-core/history-kind.swift` | Shared | Declares the accepted source names |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/history-skill-tests.swift` | Automated test | Checks that a timestamp without a zone fails and that a zoned value equals the matching UTC value |

---

## 4. SOURCE METADATA

- Group: Command line
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `command-line/history-sample.md`
- Origin: upstream

Related references:
- [history-read.md](history-read.md) - Reads one current text record
