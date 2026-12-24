---
title: "Show resolved paths"
description: "The info command reports the support folder and the database file that transcriber-cli resolved, with the bundle and executable paths it found."
trigger_phrases:
  - "show resolved paths"
  - "transcriber-cli info"
  - "where is the Skilled Transcriber database"
  - "Skilled Transcriber support folder"
version: 1.0.0.0
---

# Show resolved paths (transcriber-cli info)

## 1. OVERVIEW

The info command reports the support folder and the database file that transcriber-cli resolved, with the bundle and executable paths it found.

A caller runs it before a read command to learn which library that command will open. It opens no database and only checks whether the database file exists.

---

## 2. HOW IT WORKS

`transcriber-cli info` builds a `CLIContext` from the global options and prints one JSON success envelope through `emitSuccess`. The `Payload` holds `supportDirectory`, `databasePath`, `databaseExists`, `appBundlePath`, `executablePath` and `schemaVersion`.

`CLIContext` resolves the paths in a fixed order. `--db-path` wins first, then `--support-dir`, then `TRANSCRIBER_DB_PATH`, then `TRANSCRIBER_SUPPORT_DIR`. With none of them set it uses the default support folder that `TranscriberPaths.defaultSupportDirectoryURL()` returns. Without a database path the database file is `transcriber.db` inside the support folder.

`appBundlePath()` walks the executable path for a `Contents` component and returns the enclosing `.app` path. When it finds none it returns `/Applications/Skilled Transcriber.app` if that folder exists and nil if not, so the payload can lack `appBundlePath`.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/transcriber-cli/cli.swift` | Handler | line 560: InfoCommand declares the command, the Payload and the print call |
| `native/sources/transcriber-core/paths.swift` | Shared | line 66: defaultSupportDirectoryURL returns the fallback support folder |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/cli-tests.swift` | Automated test | `makeSearchDatabase` builds `CLIContext(dbPath:supportDir:)` with a database path and a support folder |

---

## 4. SOURCE METADATA

- Group: Command line
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `command-line/info.md`
- Origin: upstream

Related references:
- [spec.md](spec.md) - Prints every command as JSON
- [meetings-list.md](meetings-list.md) - Lists stored meetings
