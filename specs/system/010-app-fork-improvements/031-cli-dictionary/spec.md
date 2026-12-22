---
title: "Feature Specification: Phase 31: cli-dictionary"
description: "An agent in the Agent terminal cannot read or change the Skilled Transcriber dictionary, because transcriber-cli only reads a dictionary file for transcribe. This phase adds transcriber-cli dictionary commands to list, show, add, edit, remove, import, export and apply words, with a write rule that never loses an operator edit to a running app."
trigger_phrases:
  - "cli dictionary"
  - "phase 31 cli dictionary"
  - "transcriber-cli dictionary commands"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core + level2-verify + level3-arch | v2.4 -->
# Feature Specification: Phase 31: cli-dictionary

<!-- SPECKIT_LEVEL: 3 -->


---

## EXECUTIVE SUMMARY

An agent can read meetings through `transcriber-cli` but cannot see or change the dictionary, so it guesses at words and asks the operator to click through the Dictionary screen. This phase adds `transcriber-cli dictionary` with eight commands that give the Dictionary screen's answers. A write changes only the `custom_words` key of `config.json`, with a dated backup, a compare and swap and a check after the write. A running app takes the new words over instead of saving over them. A test proves that without the app's reload relay an app save drops the words a CLI wrote, and that with it the words stay.

**Key Decisions**: The browser, the transcript line rule and a reporting matcher move to `TranscriberCore` so the CLI and the screen share one rule (ADR-001). The CLI writes while the app runs, and the app reloads the dictionary on a notice, with verify and retry after the write (ADR-002). Every write takes `--dry-run`, and a threshold outside 70 to 95 is refused, not clamped (ADR-003). The agent reference asks for the operator's yes before any write (ADR-004).

**Critical Dependencies**: Phase P4 of the speaker identification tree (`specs/system/016-speaker-identification/004-cli-speaker-assignment`) lands first in the same tree, and its end state is this phase's baseline.

---
<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 3 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the fixA lane, the install and the manual checks in the running app deferred to the operator |
| **Created** | 2026-12-09 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 31 of 31 |
| **Predecessor** | 030-agent-terminal |
| **Successor** | None |
| **Handoff Criteria** | The eight `transcriber-cli dictionary` commands exist and `transcriber-cli spec` lists them, the five new suites are in `TEST_FILTERS` and pass, the whole gate passes with 0 baseline names missing, `bash scripts/fork.sh build` ends with its `ok` line and `scratch/p31.patch` rebuilds the tree in a scratch clone with 0 differing files. Superseded in part: the patch deliverable was retired by 014-fork-model-switch, which deleted the patch folder and made the tree the source (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38-40`, `app/fork/README.md:18-20`), recorded as ADR-005 in `decision-record.md`. The command, suite and gate parts hold in the fixA lane: both gate runs of 2026-12-18 passed with 3185 tests in 291 suites, and the build at this head stops at the README-images check on a stale screenshot index that predates the fixA lane, recorded in the fixA lane summary |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 31** of the Skilled Transcriber app fork improvements. The operator asked for it on 2026-12-09: "also add command line features so ai can use dictioanry properly". It gives the agents that run in the Agent terminal of phase 030, and any shell on this Mac, the same dictionary the Dictionary screen of phase 012 shows.

**Scope Boundary**: The dictionary only. Logic the CLI needs from the app target moves to `TranscriberCore`. One new app file reloads the dictionary when the CLI changes it, and one line in `controller.swift` starts it. One new CLI file holds the commands. No other setting is read for output or written, no meeting row changes and nothing installs. The parent's decision D2 keeps settings as they are during the work: the build and the tests use a temporary support folder and never the operator's `config.json`.

**Dependencies**:
- P4 (`specs/system/016-speaker-identification/004-cli-speaker-assignment`) lands first. It changes `cli.swift` and `TEST_FILTERS` too, so this phase starts from its end state. Its gate count and test names are the baseline of task T001, filled in when P4 finishes
- Phase 012 built `DictionaryBrowser`, the tags and the dates. Phase 011 built `MeetingVocabulary`. Phase 002 built `CustomWordDictionaryCodec.decodeReportingAdjustments`
- Phase 030 runs agents inside the app, which is why a write must work while Skilled Transcriber runs

**Deliverables**:
- Three new core files, one new app file, one new CLI file and five new test files
- Hunks in the matcher, the codec, `paths.swift`, `meeting-vocabulary.swift`, `controller.swift` and `cli.swift`
- The app copy of `dictionary-browser.swift` deleted
- Eight `transcriber-cli spec` entries and a CLI README section
- Fork bookkeeping, catalog entries, playbook scenarios, skill references and one dated history line
- A checkpoint patch with its file list and commit message in `scratch/`
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
An agent that helps the operator with a meeting cannot see which words the dictionary holds, cannot add a name it found misheard and cannot test what the dictionary would change in a transcript. `transcriber-cli` reads a dictionary file only as an input to `transcribe`. The dictionary lives in the `custom_words` key of `config.json`, which the app holds in memory and saves whole on any setting change, so a naive CLI write is lost at the app's next save, and a malformed one resets the dictionary to its one built-in word.

### Purpose
An agent lists, searches, edits, imports, exports and tries the dictionary through `transcriber-cli dictionary`, and every write either lands on disk and in the running app or fails loudly with a backup on file.

### Facts Checked Against the Source

`$S` is `transcriber-app/native/sources`. Line numbers were read in the working tree of 2026-12-09 on `main` at `02883c7`.

- The config decoder reads the key with `try? c.decode([CustomWord].self, forKey: .customWords)` and falls back to the defaults (`$S/native-app/models.swift:2941`). The default list is one word, `Skilled Transcriber` with replacement `Skilled Transcriber` (`models.swift:2429-2431`).
- `ConfigStore.save` writes the whole config atomically and sets mode 0600 (`$S/native-app/config-store.swift:126-127`). The controller loads the file once at launch (`controller.swift:1066`), and `updateConfig` saves on every setting change (`controller.swift:2265`, save at `2374`). No file watcher reads `config.json`.
- `DictionaryBrowser`, `DictionaryQuery`, `DictionarySort`, the three filters and `DictionaryEdits` are internal types of the app target (`$S/native-app/dictionary-browser.swift`), which imports only `Foundation` and `TranscriberCore`.
- The CLI target already depends on and imports `TranscriberApp` (`transcriber-app/native/Package.swift:117-124`, `captures-command.swift:8`). It cannot reach an internal symbol there.
- `CustomWordMatcher.apply(text:customWords:)` is public in core and returns text only (`$S/transcriber-core/custom-word-matcher.swift:103`). `CustomWord.init` clamps a threshold into `thresholdRange`, 0.70 to 0.95 (`custom-word-matcher.swift:29`, `66-69`).
- `MeetingVocabulary.splitSpeakerPrefix` and `apply` sit in the app target (`$S/native-app/meeting-vocabulary.swift:18`, `29`).
- `CLIError` maps `invalid_input` to exit 4, `not_found` to 3, `database_unavailable` to 5 and `database_error` to 6 (`$S/transcriber-cli/cli.swift:84-110`).
- `fork.sh install` names its config backup `config-backup-<stamp>.json` with a stamp of `%Y-%m-%d-%H%M` (`scripts/fork.sh:664-666`).
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

N/A: `transcriber-cli` has no dictionary command to run. Its one dictionary surface is `transcribe --dictionary <path>`, which reads a file and never lists, edits or writes the dictionary. Source: `transcriber-app/native/sources/transcriber-cli/cli.swift`, `specPayload()` at line 431. Its 21 entries hold one dictionary mention, the `transcribe` usage at line 443, as read on 2026-12-09 at `02883c7`.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Move `dictionary-browser.swift` to `TranscriberCore` with public members, so `dictionary list` gives the Dictionary screen's answer
- Add a reporting matcher entry point and a core transcript line rule, so `dictionary apply` lists each replacement and the app keeps one matcher
- Add a core config file reader and writer that replaces only `custom_words`, with a dated backup, a compare and swap, an atomic write with mode 0600 and a decode check before and after
- Add an app relay that reloads the dictionary on the notice `com.skilled.transcriber.dictionaryChanged`, so the app's next save carries the CLI's words
- Add `transcriber-cli dictionary` with `list`, `show`, `add`, `edit`, `remove`, `import`, `export` and `apply` per `scratch/cli-surface.md`, each with a `transcriber-cli spec` entry

### Out of Scope
- Any other setting through the CLI - the operator asked for the dictionary only
- Dictionary suggestions and the correction prompt - they are a separate config list the screen owns
- Writing a transcript with the dictionary applied - `apply` reports and never saves, by the operator's answer
- Amending the `AGENTS.md` boundary text - the operator's call, kept as an open item (ADR-004)
- Install of the app - nothing installs in this phase

### Files to Change

`$S` is `transcriber-app/native/sources` and `$T` is `transcriber-app/native/tests/transcriber-tests`. Names of new files are this plan's proposal.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `$S/transcriber-core/dictionary-browser.swift` | Create | The moved browser: `DictionarySort`, the three filters, `DictionaryTagFilter`, `DictionaryTagCount`, `DictionaryQuery`, `DictionaryBrowser` and `DictionaryEdits`, public |
| `$S/native-app/dictionary-browser.swift` | Delete | The app copy. `dictionary-view.swift` and `dictionary-browser-views.swift` keep their names through `TranscriberCore` |
| `$S/transcriber-core/dictionary-config-file.swift` | Create | Read the dictionary of a config file, change it, back up, compare and swap, write atomically with mode 0600 |
| `$S/transcriber-core/meeting-transcript-dictionary.swift` | Create | `splitSpeakerPrefix`, `apply` and a reporting variant, line by line with timestamp and speaker label kept |
| `$S/transcriber-core/custom-word-matcher.swift` | Modify | `applyReporting(text:customWords:)`, and `apply` calls it |
| `$S/transcriber-core/custom-word-dictionary.swift` | Modify | A shared normalizer if the CLI needs the codec's private `normalizedWordKey` (line 233) |
| `$S/transcriber-core/paths.swift` | Modify | The notice name `com.skilled.transcriber.dictionaryChanged` beside `dataDidChange` (line 19) |
| `$S/native-app/meeting-vocabulary.swift` | Modify | `splitSpeakerPrefix` and `apply` become one-line calls to the core rule |
| `$S/native-app/dictionary-external-change-relay.swift` | Create | Observes the notice, reads `custom_words` from disk and applies it with `updateConfig` when it differs |
| `$S/native-app/controller.swift` | Modify | One line starts the relay |
| `$S/transcriber-cli/dictionary-command.swift` | Create | The eight subcommands |
| `$S/transcriber-cli/cli.swift` | Modify | Register `dictionary` in the subcommand list (line 368), the two refusal codes and eight `specPayload` entries (line 431) |
| `$S/transcriber-cli/README.md` | Modify | A dictionary section with usage and examples |
| `$T/dictionary-cli-read-tests.swift`, `$T/dictionary-cli-write-tests.swift`, `$T/dictionary-config-file-tests.swift`, `$T/dictionary-apply-report-tests.swift`, `$T/dictionary-external-change-tests.swift` | Create | Suites `DictionaryCLIReadTests`, `DictionaryCLIWriteTests`, `DictionaryConfigFileTests`, `DictionaryApplyReportTests` and `DictionaryExternalChangeTests` |
| `$T/dictionary-browser-tests.swift` | Modify | Its import follows the moved types, and its tests stay as they are |
| `scripts/fork.sh` (`TEST_FILTERS` at line 133), `transcriber-app/fork/features.tsv`, `transcriber-app/fork/markers.json`, `transcriber-app/fork/conversion/fork-delta.txt`, `transcriber-app/fork/README.md` | Modify | Five suites, one feature row, one marker, the delta lines and a README row |
| `transcriber-app/feature-catalog/command-line/`, `transcriber-app/feature-catalog/dictionary/`, `transcriber-app/manual-testing-playbook/` | Modify | Catalog entries and playbook scenarios for the commands and the relay |
| `references/cli-capabilities.md`, `references/templates-and-vocabulary.md`, `references/history-and-open-items.md` | Modify | The commands, the dry-run-then-yes rule and one dated history line |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

`swift test` runs with `--package-path transcriber-app/native`.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The browser types live in `$S/transcriber-core/dictionary-browser.swift` with public members and the app copy is gone. `swift test --filter 'DictionaryBrowserTests\|CustomWordMetadataTests\|CustomWordDictionaryTests\|DictionaryFileOperationsTests'` exits 0 with the same test count as the baseline. |
| REQ-002 | `CustomWordMatcher.applyReporting(text:customWords:)` returns the text and one record per replacement: the words heard, the entry matched, the replacement written, the similarity and exact or fuzzy. `apply` returns its text. `swift test --filter 'DictionaryApplyReportTests\|CustomWordCorpusTests\|CustomWordMatcherApplyTests\|JaroWinklerTests'` exits 0. |
| REQ-003 | The transcript line rule lives in `$S/transcriber-core/meeting-transcript-dictionary.swift`, and `MeetingVocabulary.splitSpeakerPrefix` and `apply` are one-line calls to it. `swift test --filter 'MeetingVocabularyTests\|MeetingVocabularyCorpusTests\|DictionaryApplyReportTests'` exits 0. |
| REQ-004 | A dictionary write replaces only `custom_words`, and every other key decodes to the value it had. The file is written atomically with mode 0600. A backup `config-backup-<stamp>.json` with mode 0600 exists before the swap and its path is printed. A file changed since the read stops the write with `config_changed`. A result that does not decode as `[CustomWord]` is refused before the swap. `swift test --filter DictionaryConfigFileTests` exits 0. |
| REQ-005 | The app reloads the dictionary on `com.skilled.transcriber.dictionaryChanged`. With an `AppConfig` in memory, a CLI write and then an app save, the words stay. With the relay start removed (the mutant) the save drops them and a test fails. `swift test --filter DictionaryExternalChangeTests` exits 0. |
| REQ-006 | After a write, when a Skilled Transcriber process runs, the CLI waits 1.5 s, reads the file again and compares the dictionary with what it wrote. On a miss it writes once more and checks again. A second miss exits 8 with `config_overwritten` and the fix "Close Skilled Transcriber, then run the command again". A test with an injected overwrite covers both paths in `DictionaryCLIWriteTests`. |
| REQ-007 | `transcriber-cli dictionary list` with `--query`, `--tag`, `--untagged`, `--replacement`, `--threshold`, `--sort` and `--limit` returns the same words in the same order as `DictionaryBrowser.visible` for the same query, with the shown and total counts and the tag counts. `dictionary show <word-or-id>` returns one word or `not_found` with exit 3. `swift test --filter DictionaryCLIReadTests` exits 0. |
| REQ-008 | `add`, `edit` and `remove` take one or many words. `--dry-run` leaves the config bytes unchanged and makes no backup. A threshold outside 70 to 95 exits 4 with `invalid_input` and nothing written. `add` refuses a word already present by normalized key and names `edit`. `edit --rename` with more than one target exits 4. `swift test --filter DictionaryCLIWriteTests` exits 0. |
| REQ-009 | `dictionary import <file>` merges through `CustomWordDictionaryCodec.merge` as the screen's import does and reports added, updated, skipped and adjusted-threshold counts. Its `--dry-run` writes nothing. `dictionary export --output <path>` writes the bytes of `CustomWordDictionaryCodec.encode` for the current words, and without `--output` returns them in `data.words`. `swift test --filter DictionaryCLIWriteTests` exits 0. |
| REQ-010 | `dictionary apply` with `--text`, `--stdin` or `--meeting <id>` lists each replacement with line, heard, entry matched, written, similarity and exact or fuzzy, keeps timestamps and speaker labels of a transcript, honors `--only-changed` and leaves the config bytes and the meeting row unchanged. `swift test --filter DictionaryApplyReportTests` exits 0. |
| REQ-011 | Every command answers in the existing JSON envelope with `ok`, `command`, `data` and `meta`. Errors use `invalid_input` (exit 4), `not_found` (exit 3), `config_changed` (exit 7) and `config_overwritten` (exit 8). Every write prints the backup path, the words before and after and `verified: true`. A test per code in `DictionaryCLIReadTests` and `DictionaryCLIWriteTests`. |
| REQ-012 | `transcriber-cli spec` lists `dictionary list`, `show`, `add`, `edit`, `remove`, `import`, `export` and `apply`, each with usage and at least one example. A test in `DictionaryCLIReadTests` reads `TranscriberCLI.specPayload()` and finds the eight names. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-013 | Each new suite fails before its code exists, and each behavior test fails on one mutant that is then reverted. `scratch/runs.txt` lists every red run and every mutant with the test that caught it. |
| REQ-014 | The five suites are in `TEST_FILTERS`, `features.tsv`, `markers.json`, `fork-delta.txt` and the fork README hold the phase, the whole gate exits 0 with the baseline count plus the new tests, `names.sh` reports 0 baseline names missing and `bash scripts/fork.sh build` ends with its `ok` line. |
| REQ-015 | `convention_check.py`, `check_catalog_anchors.py` and `check_playbook_scenarios.py` each print `violations=0`. `bash -n scripts/fork.sh` and `shellcheck scripts/fork.sh` exit 0. |
| REQ-016 | The CLI README, the catalog entries, the playbook scenarios and `references/cli-capabilities.md` describe the eight commands. The skill reference states the rule of ADR-004: `--dry-run` first, then a write only on the operator's yes for that change. `rg -c 'transcriber-cli dictionary' references/cli-capabilities.md` prints a count above 0. |
| REQ-017 | DeepSeek V4.1 Flash at max effort reviews the change through cli-pi on `opencode-go/deepseek-v4.1-flash`, and every finding is triaged against the code as fixed, rejected with a reason or deferred, in `scratch/review.md`. |
| REQ-018 | `scratch/p31.patch`, `scratch/p31.files` and `scratch/p31.msg` exist, and the patch rebuilds the tree from the start commit in a scratch clone with 0 differing files. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: In the Agent terminal with Skilled Transcriber open, `transcriber-cli dictionary add Kubernetes --dry-run` changes nothing, `transcriber-cli dictionary add Kubernetes` prints a backup path and `verified: true`, the Dictionary screen shows the word and after the operator changes any other setting `transcriber-cli dictionary show Kubernetes` still finds it.
- **SC-002**: `transcriber-cli dictionary apply --meeting <id>` lists what the dictionary would replace in that transcript, and the config and the meeting row are byte-identical afterwards.
- **SC-003**: The whole gate passes with the baseline count plus the new tests and 0 baseline names missing, so the change is covered and the rest is not disturbed.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | P4 lands first in the same tree and changes `cli.swift` and `TEST_FILTERS` | High: no baseline, and both phases edit the same two lists | T001 waits for P4's end state. This phase adds its own lines below P4's and records the merged baseline |
| Risk | An app save of any setting overwrites a dictionary the CLI wrote while the app runs | High: an operator edit lost without a word | The relay applies the disk list to the app's copy. The CLI verifies after the write and retries once. A second miss fails loudly with the backup on file (ADR-002) |
| Risk | A malformed `custom_words` value makes the app fall back to its one-word default and save it | High: the whole dictionary reset | The CLI decodes the bytes it is about to write and refuses a result that does not decode, before the swap |
| Risk | The relay reads through `ConfigStore.loadForReading()`, whose `AppConfig` decode falls back to the default list when the key does not decode | Medium | Open question 3: the relay decodes `custom_words` with the strict codec and ignores a value that does not decode |
| Risk | Moving the browser and the line rule changes what the app matches | Medium | The moved code is unchanged, and the dictionary, browser and corpus suites must keep their counts |
| Risk | Backups pile up, one per write | Low | Each is a small JSON file with mode 0600 beside `config.json`. Pruning stays out of scope and is the operator's call |
<!-- /ANCHOR:risks -->

---


## 7. NON-FUNCTIONAL REQUIREMENTS

### Performance
- **NFR-P01**: `transcriber-cli dictionary list` over a 500-word fixture returns in under 1 s wall time on this Mac, process start included. Phase 012 measured the sort and filter of 500 words below 1 ms.
- **NFR-P02**: A write with no Skilled Transcriber process running adds no wait. The 1.5 s check runs only when a Skilled Transcriber process runs.

### Security
- **NFR-S01**: The config file and every backup keep mode 0600. A test reads the mode after each write.
- **NFR-S02**: No command prints a config key other than `custom_words`, and no output holds a credential. A test writes a fixture config with sentinel values in other keys and searches every output for them.

### Reliability
- **NFR-R01**: No write path ends with the dictionary changed on disk and not reported. The command prints `verified: true` or exits non-zero, and the backup of the file before the write exists in both cases.
- **NFR-R02**: A refused write (`config_changed`, a decode failure or a bad threshold) leaves `config.json` byte-identical. A test compares the bytes.

---

## 8. EDGE CASES

- Empty input: `dictionary add` with a blank word exits 4 with `invalid_input`. `dictionary apply --text ""` returns the empty text and no replacement, because the matcher returns early on empty text (`custom-word-matcher.swift:104`). An empty dictionary lists zero words with a total of 0.
- Absent key: `config.json` without `custom_words` lists the app's built-in default (the one word `Skilled Transcriber`). The first write stores that default plus the change, as the app would on its next save.
- Malformed write: a result that would not decode as `[CustomWord]` would make the app reset the dictionary to its default. The CLI decodes its own bytes before the swap and refuses with `invalid_input`, leaving the file unchanged.
- A word present twice by normalized key: `add` refuses a word whose normalized key matches an existing entry or an earlier word of the same command, and names the entry. Addressing by text when two stored entries share a key is open question 4.
- Threshold outside 70 to 95: `add --threshold 96` and `edit --threshold 69` exit 4 with `invalid_input` and write nothing. An imported file with such a value is clamped and counted as adjusted, as the screen's import does.
- Maximum input: `add` with 500 words in one command writes once, makes one backup and verifies once.
- Failure path: a config changed between the read and the swap exits 7 with `config_changed` and writes nothing. A second overwrite after the retry exits 8 with `config_overwritten`.

---

## 9. COMPLEXITY ASSESSMENT

| Dimension | Score | Triggers |
|-----------|-------|----------|
| Scope | 19/25 | Files: 10 new (5 source, 5 test), about 8 modified sources plus bookkeeping and docs. LOC: 1,200 to 1,800 estimated. Systems: core, app, CLI |
| Risk | 19/25 | Auth: N. API: Y, a new CLI surface. Breaking: N. Writes the operator's settings file while the app runs |
| Research | 8/20 | The relay's read path, the backup stamp and the exit code are open questions |
| Multi-Agent | 6/15 | Workstreams: 2, the implementer and one external review |
| Coordination | 9/15 | Dependencies: 2, P4 first in the same tree and shared edits to `cli.swift` and `TEST_FILTERS` |
| **Total** | **61/100** | **Level 3** |

---

## 10. RISK MATRIX

| Risk ID | Description | Impact | Likelihood | Mitigation |
|---------|-------------|--------|------------|------------|
| R-001 | An app save drops the CLI's words | H | H without the relay, L with it | Relay, verify and retry, `config_overwritten`, a test with the relay mutant |
| R-002 | A malformed write resets the dictionary | H | L | Decode check before the swap, a test that feeds a bad result |
| R-003 | A concurrent change lost between read and swap | M | L | Compare and swap on the bytes read, `config_changed`, a test that changes the file in between |
| R-004 | The moved browser or line rule matches differently | M | L | Moved unchanged, corpus suites keep their counts |
| R-005 | A write refusal mistaken for `database_error` (exit 6) | L | L | Decided: `config_changed` exits 7 and `config_overwritten` exits 8, so exit 6 stays `database_error` alone |
| R-006 | Two writes in one minute collide on the backup name | M | M | Open question 2. A backup is never overwritten |

---

## 11. USER STORIES

### US-001: Read the dictionary (Priority: P0)

**As an** agent in the Agent terminal, **I want** `transcriber-cli dictionary list --query` and `show`, **so that** I check a word before I suggest one and see the same list the operator sees.

**Acceptance criteria:** see `acceptance-criteria.md` (rows referencing this story).

---

### US-002: Change words safely while Skilled Transcriber runs (Priority: P0)

**As the** operator, **I want** an agent's `add`, `edit` and `remove` to show me a dry run first and then land in the open app, **so that** I approve each change and no later click in Settings undoes it.

**Acceptance criteria:** see `acceptance-criteria.md` (rows referencing this story).

---

### US-003: Try the dictionary on a meeting (Priority: P0)

**As the** operator, **I want** `transcriber-cli dictionary apply --meeting <id>` to list what would change, **so that** I tune a word before the next meeting without touching the transcript.

**Acceptance criteria:** see `acceptance-criteria.md` (rows referencing this story).

---

### US-004: Move a dictionary between files (Priority: P1)

**As the** operator, **I want** `import` and `export` with the screen's JSON file, **so that** an agent can merge a word list I keep elsewhere and write a copy for a backup.

**Acceptance criteria:** see `acceptance-criteria.md` (rows referencing this story).

---

<!-- ANCHOR:questions -->
## 12. OPEN QUESTIONS

- 1. Exit code. `scratch/cli-surface.md` gives `config_changed` and `config_overwritten` exit 6, which `CLIError` already uses for `database_error` (`cli.swift:108`). Proposal: keep 6 as the contract says, since the `code` string differs. Decision before T008.
  Decision: each refusal gets its own exit code. `CLIError.configChanged` exits 7 with `config_changed` and `CLIError.configOverwritten` exits 8 with `config_overwritten`, the next free codes. Exit 6 stays `database_error` (decided by the orchestrator's brief of 2026-12-09, built in T005).
- 2. Backup stamp. `fork.sh install` stamps to the minute and refuses when the name exists. Two CLI writes in one minute would collide. Proposal: the CLI never overwrites a backup and adds seconds to its stamp. Decision before T005, recorded in `decision-record.md`.
  Decision: the name is `config-backup-<yyyy-MM-dd-HHmmss>.json` in local time, beside `config.json`, mode 0600. A second write in the same second takes `-2`, then `-3`, and so on. The file is created exclusively, so an earlier backup is never overwritten (built in T005). Recorded in `decision-record.md` ADR-003.
- 3. Relay read path. `ConfigStore.loadForReading()` runs a full `load()`, which decodes the whole `AppConfig` with the default-list fallback, reads the Keychain and can rewrite a sanitized file during a legacy key migration (`config-store.swift:24-60`). Proposal: the relay reads the file bytes and decodes only `custom_words` with the strict codec, and applies nothing when that fails. Decision before T006.
  Decision: as proposed. The relay reads with `DictionaryConfigFile.readBack`, applies nothing when the file, the key or the value cannot be read, and applies nothing when the list equals the app's copy (built in T006).
- 4. A stored dictionary holding two entries with the same normalized key, addressed by text. Proposal: refuse with `invalid_input` and name both ids, so the agent addresses one by id. Decision before T007.
  Decision: as proposed. Text is matched by `CustomWordDictionaryCodec.normalizedWordKey`, the key an import merges on, and an id always finds its word (built in stage 2a for `show`).
- 5. A stored `custom_words` value that does not decode today. Proposal: `list` reports it as a warning and shows the default list as the app does, and every write refuses with `invalid_input` until the operator fixes the file. Decision before T005.
  Decision: as proposed. `DictionaryConfigFile.read` returns the built-in default list with the state `undecodable`, and every write refuses with `DictionaryConfigFileError.storedDictionaryUndecodable` before anything is written. Mapping that error to `invalid_input` is the command's, in T007 and T008. A missing `config.json` is refused with `configMissing` rather than shown as the default, so a wrong `--support-dir` never invents a dictionary (built in T005).
- 6. The `AGENTS.md` boundary text says a settings change waits until Skilled Transcriber is closed. Amending it is the operator's call (ADR-004).
- 7. The baseline gate count and names are UNKNOWN until P4 finishes (T001).
  Answered: P4's final whole gate passed 1472 tests in 120 suites, and `names.sh` read 0 of 1547 baseline names missing and 216 new. `scratch/baseline.txt` holds the record.
<!-- /ANCHOR:questions -->

---

## RELATED DOCUMENTS

- **Implementation Plan**: See `plan.md`
- **Task Breakdown**: See `tasks.md`
- **Verification Checklist**: See `tasks.md`
- **Acceptance Criteria**: See `acceptance-criteria.md`
- **Decision Record**: See `decision-record.md`
- **Design and command contract**: `scratch/state.md` and `scratch/cli-surface.md`
- **Parent**: `../spec.md`

---
