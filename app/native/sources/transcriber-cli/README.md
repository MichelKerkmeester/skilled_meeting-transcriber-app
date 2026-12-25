---
title: "transcriber-cli: Command Surface for Local Skilled Transcriber Data"
description: "ArgumentParser commands that read the local Skilled Transcriber store and print JSON envelopes."
trigger_phrases:
  - "Skilled Transcriber cli command"
  - "Skilled Transcriber cli subcommand"
  - "json envelope"
  - "transcribe command"
version: 1.0.0.0
---

# transcriber-cli: Command Surface for Local Transcriber Data

---

## 1. OVERVIEW

This folder holds the source of the `transcriber-cli` executable. Every ArgumentParser command of the executable is defined in this folder. `meetings-end-command.swift` defines the `MeetingsSplitRunner` and `MeetingsSignalsRunner` runners and their payloads behind the `MeetingsSignalsCommand` and `MeetingsSplitCommand` types in `cli.swift`, and `connector/tools.swift` and `connector/theme-store.swift` define the connector tools and theme store behind the `ConnectorCommand` type in `connector/server.swift`. Most commands print a JSON envelope. `transcribe` prints text, markdown or JSON, and `model-terms` prints the agreement text. The `connector` command runs a local MCP server for themes over stdio and prints only JSON-RPC lines on stdout.

`cli.swift` owns what every command shares. `CLIContext` resolves the support directory and the database path from `--db-path`, `--support-dir`, `TRANSCRIBER_DB_PATH` or `TRANSCRIBER_SUPPORT_DIR`. `emitSuccess` and `emitFailure` write `SuccessEnvelope` and `FailureEnvelope` with a `MetaBody`, and `CLIError` maps each failure to an error code and an exit code.

The `connector/` folder holds the local theme connector. `server.swift` has the stdio JSON-RPC server and the `connector` subcommand, `tools.swift` has the eight theme tools and their format guide, and `theme-store.swift` reads and writes the overlay theme library and keeps the optional cloud sync off by default with no transport.

---

## 2. KEY FILES

| File | Responsibility |
|---|---|
| `cli.swift` | Defines `TranscriberCLI` and its subcommand list, `CLIContext`, `CLIError`, the JSON envelopes, `GlobalOptions` and the `spec`, `info`, `meetings` and `dictations` commands. |
| `meetings-end-command.swift` | Defines `MeetingsSignalsRunner` and `MeetingsSplitRunner` with the payloads behind `meetings signals` and `meetings split`. |
| `transcribe-command.swift` | Defines `TranscribeCommand`, `TranscribeModel`, `TranscribeOutputFormat`, `TranscriberAudioTranscriptionPipeline` with its `AudioPreparing`, `AudioTranscribing` and `MeetingSummarizing` protocols, the per-model transcribers, `CLIWavReader`, `CLIWavWriter`, `CLISummaryConfig` and `CLISummaryClient`. |
| `mistral-command.swift` | Defines `MistralCheckCommand`, `MistralCLISettings`, `MistralCLITranscriber` and `MistralCheckReport`. `MistralCheckCommand` is the `mistral-check` subcommand. `MistralCLISettings` reads the stored key, the consent, the languages and the app's Privacy mode switch (`ContentPrivacy.preferenceKey`, `transcriber.privateMode`). With no `--db-path`, `--support-dir`, `TRANSCRIBER_DB_PATH` or `TRANSCRIBER_SUPPORT_DIR` given, `MistralCLISettings` reads the key, consent and languages from the support folder of the product app bundle that contains the tool (`CLIContext.mistralSettingsDirectory`), reads Privacy mode through `CFPreferences` from that app's bundle identifier and `com.skilled.transcriber`, and a tool in no product app bundle counts Privacy mode as on and refuses every Mistral send. `MistralCLITranscriber` is the hosted transcriber behind `--model voxtral-small-3.1` and sends the audio to Mistral. `MistralCheckReport` shapes the printed report of a check. `mistral-check` and `transcribe --model voxtral-small-3.1` refuse while Privacy mode is on, and `--send-audio-to-mistral` does not lift that refusal. The reason is "Privacy mode sends no audio to Mistral." and the fix is "Turn Privacy mode off in the app, or choose a local --model." |
| `history-command.swift` | Defines `HistoryCommand` with its `sample` and `read` subcommands, `SkillsCommand` with its `list` and `get` subcommands, `skillCatalog` and `historyDateEncoding`. |
| `model-terms-command.swift` | Defines `ModelTermsCommand`, which prints the MedASR agreement text and records acceptance when `--accept` is passed. |
| `speakers-command.swift` | Defines `SpeakersCommand` with its `people`, `show`, `assign`, `rename`, `clear`, `accept`, `reject`, `remove-person` and `review` subcommands, the payloads `SpeakerShowPayload`, `SpeakerWritePayload` and `SpeakerRemovePersonPayload`, and `SpeakerCLI`, which reads the people through the store's `searchMeetingPeople`, reads the labels of a meeting through `SpeakerRoster` and writes through `SpeakerAssignmentService`. `assign` and `rename` take `--create`, which turns a name nobody has into a new person and names the label after them in one store transaction through `DictationStore.confirmSpeakerAsNewPerson`, refuses an address or a phone number, reports an id-shaped value that names nobody as `not_found` and uses the person who already has the name. That transaction checks the name again and refuses with `invalid_input`, writing nothing, when the app added a person of that name after the command read the people. Adding the person to the meeting's people, and taking them out with the printed undo, writes the same participant rows as the app's own **Add person** and remove, so the app's chat triggers reset an automatic chat title that cites the meeting to "New chat" and drop a rolling summary that draws on it, as the app's **Add person** does. The printed undo does not bring them back. `clear` and `rename` take `--remove-person`, the id of the person the label holds, which in the same transaction removes that person from the meeting's people and deletes them only when nothing else refers to them. Otherwise the label write still goes ahead, the person is kept with their place in the meeting's people, `removedPerson` is `null` and a `meta.warnings` entry says why. A write prints `before`, `after`, `undo`, `undoNote`, `createdPerson` and `removedPerson`: `undo` is a command only when running it restores the label exactly, and otherwise it is `null` and `undoNote` says what no command restores. The undo of a create adds `--remove-person` with the new person's id. A write that removed a person has no undo, and a write that kept the person prints the undo of its label change, under the same exactness rule. A printed undo carries the `--db-path` and `--support-dir` the call was given. A write carries the name it read, with its source and lock, and fails with `invalid_input` when that name changed meanwhile. A write posts the cross-process speaker names notice, a store failure exits 6 with `database_error`, and a read-back that fails after a committed write leaves the success envelope with a warning. `failureContext` and `failureError` shape the failure envelope of every `speakers` call. |
| `speakers-review-command.swift` | Defines `SpeakersReviewCommand` with its `run`, `list`, `show`, `accept`, `reject` and `undo` subcommands. `run` drives `SpeakerBackfillService` over the kept recordings of older meetings and prints progress on stderr. `SpeakerReviewInterrupts` watches for Ctrl-C from the start of the command, which then ignores SIGINT until it exits, so a Ctrl-C before or during the review removes every row the run wrote and exit 130 always means nothing was kept. A run cancelled after its work began, and a run stopped by a store failure, post the cross-process speaker names notice so the running app reads again. A review's batch id starts with `review-`, and `list`, `show`, `accept`, `reject` and `undo` see only those batches. The run and decision payloads always print `undo` and `undoNote`, as `null` when they hold nothing, and the run also `batchID`. `accept` and `reject` print `review undo <batch>` only when they changed something, and every printed undo or recovery command carries the caller's `--db-path` and `--support-dir`. `withReviewStore` maps store failures outside the schema upgrade, so a failed upgrade stays the fix. `SpeakerReviewEnvironment` lets a test stand in a fake speaker model. |
| `dictionary-command.swift` | Defines `DictionaryCommand` with its `list`, `show`, `add`, `edit`, `remove`, `import`, `export` and `apply` subcommands, the payloads `DictionaryListPayload`, `DictionaryWritePayload`, `DictionaryExportPayload` and `DictionaryApplyPayload`, and `DictionaryCLI`, which reads and writes `config.json` through `DictionaryConfigFile`, filters and sorts through `DictionaryBrowser` and tries a text through `MeetingTranscriptDictionary`. A write makes a dated backup, posts the cross-process dictionary notice and reads the file back. `DictionaryWriteEnvironment` lets a test stand in the clock, the running app and the notice. |
| `folders-command.swift` | Defines `FoldersCommand` with `list`, `create`, `rename`, `move`, `reorder`, `file` and `delete`, and `FoldersCLI`, which calls the checked store writes and the one-key order writer. Every write takes `--dry-run` and answers with `before` and `after`. Folder backups hold folder rows and touched meeting placements without titles. Reorder also copies `config.json`, changes only `folder_order` and reads it back with one retry. Delete without `--confirm` lists meeting ids and subfolder parents and writes nothing. Rename and delete warn with filing rule numbers only. `FoldersWriteEnvironment` lets a test stand in the clock, the running app and the notice. |
| `ui-command.swift` | Defines `UICommand` with its `snapshot`, `tree`, `focus`, `key`, `click`, `navigate` and `windows` subcommands, their `spec` entries, `UIInspectionClient`, which posts one request to the running app and waits for its reply file, and `UICLIFailure` with the exit status of each code. The request, reply and parsing types live in `transcriber-core/ui-inspection.swift`, and the app side in `native-app/ui-inspection-server.swift`. |
| `connector/server.swift` | Defines `ConnectorServer`, the local MCP JSON-RPC server over stdio, and `ConnectorCommand`, the `connector` subcommand with its optional `--defaults-suite` option. |
| `connector/tools.swift` | Defines `ConnectorTools`, the eight theme tools on Veil's theme tool shape, their input schemas, dispatch and the theme format guide. |
| `connector/theme-store.swift` | Defines `ConnectorThemeStore`, the theme read and write side wired to the overlay theme engine, and `ThemeLibrarySync`, the off-by-default sync gate with no transport. |

---

## 3. HOW A COMMAND RUNS

```text
╭────────────────────────────╮
│ TranscriberCLI                  │
│ cli.swift           │
╰──────────────┬─────────────╯
              ▼
╭────────────────────────────╮
│ subcommand in another file │
│ of this folder             │
╰──────────────┬─────────────╯
              ▼
╭────────────────────────────╮
│ CLIContext resolves paths  │
╰──────────────┬─────────────╯
              ▼
╭────────────────────────────╮
│ store or catalog read      │
╰──────────────┬─────────────╯
              ▼
╭────────────────────────────╮
│ emitSuccess or             │
│ emitFailure                │
╰────────────────────────────╯
```

The `TranscriberCLI` configuration lists the top-level subcommands, and `specPayload()` supplies the usage strings and examples behind the `spec` command. `main()` sets `MLX_ENABLE_TF32` to 0 and parses the `speakers`, `dictionary` and `folders` verbs itself, so a parser error keeps the same command name and resolved paths as a runtime error, and a refusal prints the failure envelope with the exit status of its code instead of the library's plain error exit. Before parsing, `main()` calls `libraryCopyRefusal`; when `IdentityBootstrap.requiresAppLaunch()` says an earlier build's library has not been copied yet, every command except no arguments, `spec`, `help`, `--help`/`-h` or one given `--db-path`, `--support-dir`, `TRANSCRIBER_DB_PATH` or `TRANSCRIBER_SUPPORT_DIR` exits 5 with `database_unavailable`, the message "The library of an earlier version has not been copied yet." and the fix "Open Skilled Transcriber once so it copies the library, then run the command again." `SpeakersCommand.failureContext` builds the command name only from known subcommand names, such as `transcriber-cli speakers review accept`, and never from the arguments, which can hold an address. When `--db-path` or `--support-dir` is given more than once, it takes the last one, the store the command opened, so `meta.dbPath` of the failure names that store. `SpeakersCommand.failureError` turns a parser or validation error into `invalid_input` with exit status 4 and the fix "Run `transcriber-cli spec` for valid usage.", and hides a `--person`, `--query` or `--remove-person` value or an address from its message. `exit(withError:)` turns a `dictionary` call the parser refuses into `invalid_input` with exit 4 and the same fix, instead of the parser's usage exit 64. `--help` still prints the usage text with exit status 0. A runtime refusal thrown by any command other than `speakers`, `dictionary`, `folders` or `ui` reaches the library's own error exit and exits 1 without an envelope; `ui` catches its failures and prints the failure envelope with the exit status of its code, and an ArgumentParser validation refusal exits 64 without an envelope.

Every command that reads the store declares a `GlobalOptions` option group and builds a `CLIContext` from it. `MetaBody` carries `schemaVersion`, `generatedAt`, `dbPath`, `warnings`, `nextCursor` and `hasMore`, so a paged command can return its continuation token inside the envelope.

Every `speakers` command that writes takes `--dry-run`. A dry run reads the label or the batch and prints what the write would change without writing. A dry run of any of them, `assign`, `rename`, `clear`, `accept`, `reject`, `remove-person`, `review run`, `review accept`, `review reject` or `review undo`, opens the store read-only and does not upgrade the schema. Against an older schema, where a table or a column is missing, it exits 6 with a fix that says so. A busy store or a file that is not a database exits 6 without that fix. The commands are meant to be run with `--dry-run` first and for real only on the operator's yes for that change.

`withMigration` calls `migrationWarnings` and returns the warnings for the envelope. When a raw store error, or a `databaseError` with no fix of its own, is thrown after a migration warning, that warning becomes the error's `fix`; a deliberate `CLIError` refusal keeps its own code, message and fix. `CLIError` has an `exitCode` property that returns 4 for `invalidInput`, 3 for `notFound`, 5 for `databaseUnavailable`, 6 for `databaseError`, 7 for `configChanged` and 8 for `configOverwritten`.

---

## 4. DICTIONARY COMMANDS

The `dictionary` commands read and change `custom_words` in `config.json` of the support folder, with the Dictionary screen's search, filters, sort, import and export. Every other key of the file keeps its exact bytes.

```text
transcriber-cli dictionary list [--query <text>] [--tag <tag> | --untagged] [--replacement with|plain] [--threshold strict|standard|loose] [--sort newest|oldest|az|za] [--limit <n>] [--support-dir <dir>]
transcriber-cli dictionary show <word-or-id> [--support-dir <dir>]
transcriber-cli dictionary add <word>... [--replacement <text>] [--threshold <70-95>] [--tag <tag>]... [--dry-run] [--support-dir <dir>]
transcriber-cli dictionary edit <word-or-id>... [--replacement <text> | --clear-replacement] [--threshold <70-95>] [--add-tag <tag>]... [--remove-tag <tag>]... [--rename <text>] [--dry-run] [--support-dir <dir>]
transcriber-cli dictionary remove <word-or-id>... [--dry-run] [--support-dir <dir>]
transcriber-cli dictionary import <file> [--dry-run] [--support-dir <dir>]
transcriber-cli dictionary export [--output <new-file>] [--dry-run] [--support-dir <dir>]
transcriber-cli dictionary apply (--text <text> | --stdin | --meeting <id>) [--only-changed] [--db-path <path>] [--support-dir <dir>]
```

| Command | What it does |
|---|---|
| `list` | The words in the Dictionary screen's order with `shown`, `total`, `countLabel` and `tagCounts`. `--query` matches the text or the replacement, case and accents ignored. `--tag` is trimmed, its runs of spaces made one and matched with case ignored, and a blank `--tag` is refused. Read-only. |
| `show` | One word by its id, or by its text with case and runs of spaces ignored. Two stored words with that text are refused with both ids. On a stored dictionary that does not decode, a word the built-in default lacks is refused with `invalid_input`, as every write is, not reported as `not_found`. Read-only. |
| `add` | Adds words at 85 percent unless `--threshold` says otherwise. A word already present is refused with a fix that names `edit` and the word's id, or the word in single quotes when the list is the built-in default, whose id changes on every read. |
| `edit` | Changes words and keeps their ids and added dates. `--rename` takes one word, counted after the words are found, so a word named by its text and its id is one. `--remove-tag` matches a tag as `--add-tag` stores it, case and runs of spaces ignored, and a blank `--add-tag` or `--remove-tag` is refused. |
| `remove` | Removes words by id or text. |
| `import` | Merges a portable array or a Skilled Transcriber `config.json` as the screen's import does, with `addedCount`, `updatedCount`, `skippedCount` and `adjustedThresholdCount` in `importSummary`. |
| `export` | The screen's portable JSON array, to a new file or in `data.words` without `--output`. The file is written to a temporary file in the target's folder and moved into place only when nothing is there, so it never overwrites a file or changes `config.json` and an interrupted export leaves no partial file at the path. A volume without the exclusive move gets the file linked into place, and one without hard links as well gets the target created only when nothing is there and the bytes written into it, where an export killed part way can leave a partial file at the path. `--dry-run` refuses each output the real run refuses with the same message: a taken path or a link that points nowhere, a folder, a path ending in a slash, a missing, wrong or unwritable folder, a name over 255 bytes and a path of 1024 bytes or more. A stored dictionary that does not decode refuses `--output`, dry run or not. |
| `apply` | Runs the dictionary over a text or a stored transcript line by line, keeps timestamps and speaker labels, and lists each replacement with `line`, `heard`, `entry`, `entryID`, `written`, `similarity`, `kind` (`exact` or `fuzzy`) and `changesText`. `--text` and `--stdin` drop a leading byte order mark and read CRLF and CR as LF, standard input that is not UTF-8 is refused, and one line break at the end adds no line to `lineCount`. Saves nothing. |

### Writes

`add`, `edit`, `remove` and `import` each take `--dry-run`, which prints the change and writes nothing, not even a backup. A write prints `action`, `dryRun`, `changed`, `written`, `configPath`, `backupPath`, `retryBackupPath`, `transcriberRunning`, `noticePosted`, `retried`, `verified`, `added`, `updated`, `removed`, `before`, `after`, `importSummary`, `dictionaryState` and `usesBuiltInDefault`. A change that changes nothing writes nothing, makes no backup and says "This changes no word, so nothing was written." in `meta.warnings`. After a confirmed write `dictionaryState` is `stored` and `usesBuiltInDefault` is `false`. An agent runs `--dry-run` first and the write only on the operator's yes for that change.

A write first makes a dated backup `config-backup-<yyyy-MM-dd-HHmmss>.json` beside `config.json` with mode 0600, with a `-2`, `-3` or higher numeric suffix within one second, and never overwrites one. It replaces `config.json` atomically with mode 0600 only when the file still holds the bytes it read, then posts `com.skilled.transcriber.dictionaryChanged` for immediate delivery, so a menu-bar Skilled Transcriber that is not the active app takes it in at once, and the running app's relay applies the words. The relay also reads the file once when the app starts, comparing the words without their ids, so a write during the app's launch is not lost. When Skilled Transcriber runs, the command waits 1.5 seconds, reads the file again, writes once more on a miss or a file it cannot read back (`retried: true`) and fails with `config_overwritten` on a second miss. A retried `import` reports the counts of the second merge. With Skilled Transcriber closed there is no wait.

Every failure after the first write landed keeps its own code and fix, and its message says the change was written once and names the first backup and its folder, then the step that failed. A failed second write also names the backup it made. A file that cannot be read back after the second write is reported as that, with both backups and the cause, never as a Skilled Transcriber save. `config_overwritten` names both backups and the folder that holds them, which is the folder of the file `config.json` points to when it is a link.

A missing `custom_words` key shows Skilled Transcriber's built-in default list, the one word `Skilled Transcriber`, and the first write stores it with the change and says so in `meta.warnings`. A stored value that does not decode shows the default too, and every write is refused until a backup is restored.

### Refusals and exit codes

The process exits with the code of the table, never 1, and `--help` exits 0.

| Code | Exit | When |
|---|---|---|
| `invalid_input` | 4 | A blank word or tag, a word already present (with a pointer to `edit`), a threshold outside 70 to 95 (refused, never clamped), `--rename` on more than one word or onto another word, no change flag, `--replacement` with `--clear-replacement`, an unreadable stored dictionary, a bad import file, standard input of `apply` that is not UTF-8, an export output that is taken, a folder or cannot be written, or a call the parser refuses, such as an unknown flag or a value of the wrong type. |
| `not_found` | 3 | An unknown word or id, a missing `config.json` or a missing import file. The fix of an unknown word names `transcriber-cli dictionary list` to see every id and `--query` to find a word by its text. |
| `database_unavailable` | 5 | `apply --meeting` with no library at the database path. |
| `database_error` | 6 | `apply --meeting` on a file that is not a Skilled Transcriber library, or a store read that fails. |
| `config_changed` | 7 | `config.json` changed between the read and the swap. Nothing is written and the backup is removed. Run the command again. |
| `config_overwritten` | 8 | A running Skilled Transcriber saved over the change twice. The message names both backups and their folder. The fix is "Close Skilled Transcriber, then run the command again." |

### Restoring a backup

Every write names its backup in `backupPath`. To undo a write, close Skilled Transcriber, copy that `config-backup-*.json` over `config.json` in the same folder and keep mode 0600, then reopen Skilled Transcriber, or run `transcriber-cli dictionary list` to check. The backup is the whole file, so a setting changed after it goes back too.

```bash
cp "<support-dir>/config-backup-2026-12-09-101500.json" "<support-dir>/config.json"
```

---

## 4A. FOLDER COMMANDS

```text
transcriber-cli folders list [--db-path <path>] [--support-dir <dir>]
transcriber-cli folders create <name> [--parent <id>] [--dry-run] [--db-path <path>] [--support-dir <dir>]
transcriber-cli folders rename <id> <name> [--dry-run] [--filing-rules <path>] [--db-path <path>] [--support-dir <dir>]
transcriber-cli folders move <id> (--parent <id> | --top) [--dry-run] [--db-path <path>] [--support-dir <dir>]
transcriber-cli folders reorder <id> (--before <id> | --after <id>) [--dry-run] [--db-path <path>] [--support-dir <dir>]
transcriber-cli folders file <meeting-id>... (--folder <id> | --unfiled) [--dry-run] [--db-path <path>] [--support-dir <dir>]
transcriber-cli folders delete <id> [--confirm] [--dry-run] [--filing-rules <path>] [--db-path <path>] [--support-dir <dir>]
```

The commands use the same store as the app, with parent, duplicate-name, cycle and unknown-id checks inside the write transaction. A meeting list is all or nothing. Every write takes `--dry-run` and returns `before` and `after`. A real write first makes a dated `folders-backup-<stamp>.json` in the resolved support directory (the database's folder when no independent support directory is supplied), mode 0600, with every folder row and only the touched meeting ids and folder ids, never a meeting title. It reads the change back and posts `com.skilled.transcriber.foldersChanged` with no content.

`reorder` also makes the usual `config-backup-<stamp>.json`, changes only `folder_order` without decoding and encoding the whole settings object, and reads the key back. A running app gets 1.5 seconds to take the notice before the read-back. One miss writes the change once more from the current file and tree, and a second miss fails loudly with both backups.

`delete` without `--confirm` writes nothing, not even a backup. It lists the meeting ids and count that become unfiled and each subfolder with its new parent, says that no meeting and no recording is deleted and names the command that confirms. `--confirm` deletes only the folder row, makes its meetings unfiled and moves its subfolders one level up. Rename and delete read `filing_rules` only from the file `--filing-rules` names and warn with rule numbers only, never rule text.

## 5. UI COMMANDS

The `ui` commands ask the running Skilled Transcriber to picture, describe or drive its own windows, so an agent can check the real app without computer-use tools. The app draws and clicks in its own process, which holds the Screen Recording and Accessibility grants, so macOS shows no window picker for an unsigned helper.

The command makes a folder only the user can read, named `transcriber-ui-` and a random id in the temporary folder, posts the request as the distributed notice `com.skilled.transcriber.uiInspection.request` for immediate delivery and waits up to `--timeout` seconds, above 0 and at most 120, 5 by default, for `reply.json` there. The reply never travels in the notice. `--app <bundle-id>` names one Skilled Transcriber when more than one runs, and without it the first reply wins. The app answers when it launched with `TRANSCRIBER_UI_INSPECTION` set to `1`, `true`, `yes` or `on`, with case and surrounding whitespace ignored. Any other environment value leaves the `TranscriberUIInspection` default to decide, so a true default turns inspection on and a false default leaves it off. When inspection is off it answers `ui_inspection_disabled`, exit 10. No answer exits 9 with `app_unavailable`, a refused call or an unknown window name is 4 with `invalid_input`, a window selector whose window is not open or an element the app cannot find is 3 with `not_found` and any other failure 11 with `ui_failed`.

```bash
transcriber-cli ui navigate chat
transcriber-cli ui snapshot --out "$TMPDIR/transcriber-chat.png"
transcriber-cli ui tree --json
transcriber-cli ui key cmd+k
transcriber-cli ui focus
transcriber-cli ui click --label Ask
```

`snapshot` writes a PNG readable by the user alone, only to the path given, refuses an existing file or a link there without `--force` and prints a warning first, because the picture can show real meetings. Keep it under `$TMPDIR`. `key`, `click` and `focus` default to the key window and fall back to the main window while Skilled Transcriber is inactive; `key` and a click by point bring Skilled Transcriber forward and send nothing, failing with `ui_failed`, when the window does not become key. A press by identifier or label answers first and presses right after, so a press that opens an alert does not time out. Frames in `tree` and points in `click --point` count from the window's top-left corner in points; multiply by the scale `snapshot` prints to reach pixels.

---

## 6. IMPORTS AND TARGET

| Boundary | Rule |
|---|---|
| Imports | `cli.swift` imports `ArgumentParser`, `Foundation`, `TranscriberCore` and `TranscriberApp`. `dictionary-command.swift` imports `ArgumentParser`, `Darwin`, `Foundation` and `TranscriberCore`. `folders-command.swift`, `history-command.swift`, `model-terms-command.swift`, `speakers-command.swift` and `ui-command.swift` each import `ArgumentParser`, `Foundation` and `TranscriberCore`. `meetings-end-command.swift` imports `Foundation`, `TranscriberCore` and `TranscriberApp`. `mistral-command.swift` imports `ArgumentParser`, `Foundation`, `Security`, `TranscriberApp` and `TranscriberCore`. `speakers-review-command.swift` imports `ArgumentParser`, `Dispatch`, `Foundation`, `TranscriberCore` and `TranscriberApp`. `transcribe-command.swift` imports `ArgumentParser`, `AVFoundation`, `FluidAudio`, `Foundation`, `TranscriberCore`, `TranscriberApp` and `WhisperKit`. `connector/server.swift` imports only `ArgumentParser` and `Foundation`. `connector/theme-store.swift` imports `Foundation`, `TranscriberApp` and `TranscriberCore`. `connector/tools.swift` imports only `Foundation` and `TranscriberApp`. |
| Target | The package manifest declares the `TranscriberCLI` executable target for this folder, with `TranscriberCore`, `TranscriberApp`, `ArgumentParser`, `FluidAudio` and `WhisperKit` as dependencies. |
| Runtime | The target passes a linker rpath of @executable_path/../Frameworks. |

---

## 7. ENTRYPOINTS

| Entrypoint | Command name | Purpose |
|---|---|---|
| `TranscriberCLI` | `transcriber-cli` | Root command. Writes the `spec` payload when it runs without a subcommand. |
| `SpecCommand` | `spec` | Prints every command with its usage and examples. |
| `InfoCommand` | `info` | Prints the resolved support directory, database path, app bundle path and executable path. |
| `ModelTermsCommand` | `model-terms` | Prints the MedASR agreement text and records `--accept`. |
| `TranscribeCommand` | `transcribe` | Transcribes a local audio file. |
| `MistralCheckCommand` | `mistral-check` | Send audio files to Mistral with the stored key and print timing, speakers and text. Costs money on the account. It refuses while Privacy mode is on in the app. The reason is "Privacy mode sends no audio to Mistral." and the fix is "Turn Privacy mode off in the app, or choose a local --model." |
| `MeetingsCommand` | `meetings` | Holds `list`, `get`, `update-notes`, `search`, `repair-transcript`, `signals` and `split`. |
| `SpeakersCommand` | `speakers` | Holds `people`, `show`, `assign`, `rename`, `clear`, `accept`, `reject`, `remove-person` and `review`. |
| `SpeakersReviewCommand` | `speakers review` | Holds `run`, `list`, `show`, `accept`, `reject` and `undo`. |
| `DictionaryCommand` | `dictionary` | Holds `list`, `show`, `add`, `edit`, `remove`, `import`, `export` and `apply`. |
| `FoldersCommand` | `folders` | Holds `list`, `create`, `rename`, `move`, `reorder`, `file` and `delete`. |
| `DictationsCommand` | `dictations` | Holds `list` and `get`. |
| `HistoryCommand` | `history` | Holds `sample` and `read`. |
| `SkillsCommand` | `skills` | Holds `list` and `get`. |
| `UICommand` | `ui` | Holds `snapshot`, `tree`, `focus`, `key`, `click`, `navigate` and `windows`. |
| `ConnectorCommand` | `connector` | Runs the local MCP connector for themes over stdio. It serves JSON-RPC only on stdout and takes an optional `--defaults-suite`. |

---

## 8. VALIDATION

```bash
bash scripts/app.sh build
```

The last output line starts with `ok`. Run it from the root of the repository. Section 3 of the [maintenance README](../../../maintenance/README.md) holds the test gate command.

---

## 9. RELATED

- [Parent package README](../../README.md)
- [App architecture document](../../../ARCHITECTURE.md)
- [maintenance README](../../../maintenance/README.md)
