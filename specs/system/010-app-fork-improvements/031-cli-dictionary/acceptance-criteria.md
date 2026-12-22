---
title: "Acceptance Criteria: Phase 31: cli-dictionary"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "cli dictionary acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/031-cli-dictionary"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "fixa-lane"
    recent_action: "Closed in the fixA lane on 2026-12-18"
    next_safe_action: "Operator: in-app scenario, boundary decisions, commit go-ahead"
    blockers: []
    key_files:
      - "specs/system/010-app-fork-improvements/031-cli-dictionary/scratch/runs.txt"
      - "specs/system/010-app-fork-improvements/031-cli-dictionary/scratch/gate.txt"
      - "specs/system/010-app-fork-improvements/031-cli-dictionary/scratch/closure-checks.txt"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "plan-031-cli-dictionary"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 31: cli-dictionary

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/031-cli-dictionary
**Level:** 3
**Status:** Closed on 2026-12-18 in the fixA lane: every row is Met or Superseded by ADR-005, the install and the manual checks in the running app deferred to the operator
**Date:** 2026-12-09
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one. `swift test` runs with `--package-path transcriber-app/native`. Every evidence path below is relative to this packet unless it starts with `transcriber-app/`, `references/` or `/`.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the browser moved to core, When the dictionary suites run, Then they pass with their baseline count and the app copy is gone | `swift test --filter 'DictionaryBrowserTests\|CustomWordMetadataTests\|CustomWordDictionaryTests\|DictionaryFileOperationsTests'` exits 0 with the baseline count, and `ls transcriber-app/native/sources/native-app/dictionary-browser.swift` reports no such file. Evidence: the nine dictionary suites printed `Test run with 85 tests in 9 suites passed` before and after the move with the same 85 names (`scratch/runs.txt:4`, `scratch/runs.txt:5`), and `ls` printed `No such file or directory` (T003) | Met | - |
| AC-002 | REQ-002 | Given a text and a dictionary, When `applyReporting` runs, Then it returns the text `apply` returns and one record per replacement with heard, entry, written, similarity and exact or fuzzy | `swift test --filter 'DictionaryApplyReportTests\|CustomWordCorpusTests\|CustomWordMatcherApplyTests\|JaroWinklerTests'` exits 0. Evidence: `Test run with 103 tests in 11 suites passed` and `gate exit=0` with the matcher and corpus suites (`scratch/runs.txt:8`). Mutants `report-similarity` and `apply-text` caught (`scratch/runs.txt:10`, `scratch/runs.txt:11`). Final gate `Test run with 1535 tests in 125 suites passed` (`scratch/gate.txt:15`) | Met | - |
| AC-003 | REQ-003 | Given a transcript with timestamps and speaker labels, When the core line rule runs, Then labels and timestamps are kept and `MeetingVocabulary` gives the same result as before | `swift test --filter 'MeetingVocabularyTests\|MeetingVocabularyCorpusTests\|DictionaryApplyReportTests'` exits 0 with the corpus suites at their baseline counts. Evidence: the same run kept all 85 baseline names (`scratch/runs.txt:8`). Mutants `split-label` and `vocabulary-call` caught (`scratch/runs.txt:12`, `scratch/runs.txt:14`) | Met | - |
| AC-004 | REQ-004 | Given a fixture config with other keys, When a dictionary write runs, Then only `custom_words` changes and the file has mode 0600. A backup with mode 0600 exists and is printed. A file changed since the read stops with `config_changed`. A result that does not decode is refused before the swap | `swift test --filter DictionaryConfigFileTests` exits 0. Evidence: 12 tests passed at stage 1 and 15 after the review fixes, in the final gate (`scratch/runs.txt:8`, `scratch/gate.txt:15`). Thirteen stage 1 mutants caught, among them `other-bytes`, `file-mode`, `compare-swap` and `decode-check` (`scratch/runs.txt:16`, `scratch/runs.txt:17`, `scratch/runs.txt:20`, `scratch/runs.txt:21`). The review added a symlink, a byte order mark and an empty object test (`scratch/runs.txt:100`) | Met | - |
| AC-005 | REQ-005 | Given an `AppConfig` in memory and a CLI write, When the app saves any setting, Then the CLI's words stay with the relay and are lost without it (US-002) | `swift test --filter DictionaryExternalChangeTests` exits 0, and the mutant that removes the relay start line fails a test, logged in `scratch/runs.txt`. Evidence: the suite passed, 5 tests (`scratch/runs.txt:32`, `scratch/gate.txt:15`). The central test failed on mutant `relay-apply`: without the relay the save leaves `["Zentrabox"]`, with it `["Zentrabox", "Varnholt"]` (`scratch/runs.txt:34`). Met in the fixA lane on 2026-12-18: no unit test calls `TranscriberController.start()`, so the new guard test `startBuildsTheDictionaryRelay` (`app/native/tests/transcriber-tests/dictionary-external-change-tests.swift:341-349`) reads the controller source the test bundle sees, slices the `start()` body and fails when the relay construction leaves it. The start-line mutant ran in the fixA lane on 2026-12-18 with the construction line deleted from a cache copy of `controller.swift`: `swift test --filter DictionaryExternalChangeTests` ran 11 tests and failed exactly on `startBuildsTheDictionaryRelay` at `dictionary-external-change-tests.swift:347`, the other ten passed, and the cache copy was restored identical to the lane afterwards. Log recorded in the fixA lane summary | Met | - |
| AC-006 | REQ-006 | Given Skilled Transcriber runs and an injected save overwrites the dictionary, When a write finishes, Then the CLI retries once and on a second miss exits 8 with `config_overwritten` and the fix "Close Skilled Transcriber, then run the command again" | `swift test --filter DictionaryCLIWriteTests` exits 0 with the retry and the second-miss tests. Evidence: both tests pass and failed on mutants `w-retry` and `w-second-miss` (`scratch/runs.txt:82`, `scratch/runs.txt:83`), and the review added `rv-retry-refusal` and `rv-lost-names` (`scratch/runs.txt:98`, `scratch/runs.txt:104`). Exit 8 holds in process. The built binary exits 1 for refusals, see AC-011 (`scratch/closure-checks.txt:67`) | Met | - |
| AC-007 | REQ-007 | Given a fixture dictionary, When `dictionary list` runs with each filter and sort and `dictionary show` runs with an id, a text and an unknown word, Then the list equals `DictionaryBrowser.visible` with the right counts and tag counts. The unknown word exits 3 with `not_found` (US-001) | `swift test --filter DictionaryCLIReadTests` exits 0. Evidence: 11 tests passed (`scratch/runs.txt:67`, `scratch/gate.txt:15`). Mutants `read-sort-map`, `read-tag-counts` and `read-not-found` caught (`scratch/runs.txt:39`, `scratch/runs.txt:40`, `scratch/runs.txt:44`). Exit 3 holds in process. The built binary printed `Error: notFound(...)` and exited 1, see AC-011 (`scratch/closure-checks.txt:67`) | Met | - |
| AC-008 | REQ-008 | Given a fixture dictionary, When `add`, `edit` and `remove` run with one and many words, with `--dry-run`, with a threshold of 69 and 96, with a word already present and with `--rename` on two targets, Then the dry run changes no byte and makes no backup. Each refusal exits 4 with nothing written (US-002) | `swift test --filter DictionaryCLIWriteTests` exits 0. Evidence: the suite passed (`scratch/runs.txt:92`, `scratch/gate.txt:15`). Mutants `w-dry-run`, `w-add-key` and `w-rename-count` caught (`scratch/runs.txt:74`, `scratch/runs.txt:70`, `scratch/runs.txt:81`). The built binary ran three dry runs with `rc=0`, the config sha256 unchanged and no backup (`scratch/closure-checks.txt:64`). Exit 4 holds in process. The binary exits 1 for refusals, see AC-011 | Met | - |
| AC-009 | REQ-009 | Given a portable JSON file and an app config JSON, When `import` and `export` run, Then import reports added, updated, skipped and adjusted counts as the screen's import does. Its `--dry-run` writes nothing. Export gives the bytes of `CustomWordDictionaryCodec.encode` (US-004) | `swift test --filter DictionaryCLIWriteTests` exits 0. Evidence: mutants `w-import-adjusted` and `w-export-exists` caught (`scratch/runs.txt:76`, `scratch/runs.txt:75`). The dry-run test covers import (`scratch/runs.txt:74`). The review fixes `rv-import-once` and `rv-export-dry` caught (`scratch/runs.txt:94`, `scratch/runs.txt:99`) | Met | - |
| AC-010 | REQ-010 | Given a text, stdin and a fixture meeting, When `dictionary apply` runs with and without `--only-changed`, Then each replacement is listed with line, heard, entry, written, similarity and exact or fuzzy, and the config bytes and the meeting row are unchanged (US-003) | `swift test --filter DictionaryApplyReportTests` exits 0. Evidence: 4 apply command tests passed (`scratch/runs.txt:32`). Mutants `apply-heard`, `apply-only-changed`, `apply-meeting-transcript` and `apply-one-source` caught (`scratch/runs.txt:49`, `scratch/runs.txt:52`). The built binary ran `dictionary apply --text` with `rc=0` and `ok: true` (`scratch/closure-checks.txt:65`) | Met | - |
| AC-011 | REQ-011 | Given each command and each refusal, When it runs, Then the output is the JSON envelope with `ok`, `command`, `data` and `meta` and the codes and exit statuses match the contract. Every write prints the backup path, before and after and `verified: true` | `swift test --filter 'DictionaryCLIReadTests\|DictionaryCLIWriteTests'` exits 0. Evidence in process: both suites pass, and the codes hold in the failure envelope (`scratch/runs.txt:44`, `scratch/runs.txt:73`, `scratch/runs.txt:83`). A write prints its backup path (`scratch/runs.txt:71`). Met at the process boundary in the fixA lane on 2026-12-18: the routing fix landed after this phase (`app/native/sources/transcriber-cli/cli.swift:416-426` routes `dictionary` through the same parse, run and `exit(withError:)` path as `captures`, and `:452-460` maps a parser refusal to `invalid_input`), and the new suite `DictionaryCLIBinaryTests` in `app/native/tests/transcriber-tests/dictionary-cli-binary-tests.swift` spawns the built binary: `dictionary show Nosuchword` exits 3 with the `not_found` failure envelope and `dictionary list --sort sideways` exits 4 with the `invalid_input` envelope. Both tests passed in the fixA gate run of 2026-12-18 | Met | - |
| AC-012 | REQ-012 | Given the built CLI, When `transcriber-cli spec` runs, Then it lists the eight `dictionary` commands, each with usage and at least one example | the spec test of `DictionaryCLIReadTests` passes, and `swift test --filter TranscriberCLITests` exits 0. Evidence: the spec test passes and failed on mutant `w-spec-entry` (`scratch/runs.txt:86`). `TranscriberCLITests` passed in `Test run with 193 tests in 16 suites passed` (`scratch/runs.txt:92`). The built binary listed the 8 entries with examples (`scratch/closure-checks.txt:66`) | Met | - |
| AC-013 | REQ-013 | Given the five new suites, When each was written, Then it failed before its code and each behavior test failed on one mutant that was reverted | `scratch/runs.txt` lists each red run and each mutant with the test that caught it, and no survivor. Evidence: red runs (`scratch/runs.txt:6`, `scratch/runs.txt:31`, `scratch/runs.txt:64`, `scratch/runs.txt:91`). 68 mutants caught and 0 survived (`scratch/runs.txt:29`, `scratch/runs.txt:53`, `scratch/runs.txt:88`, `scratch/runs.txt:117`). At closure each of the 63 new test names was found on a `mutant-p31: CAUGHT` line | Met | - |
| AC-014 | REQ-014 | Given the fork bookkeeping, When the gate and the build run, Then both pass with the five suites in the list | the gate exits 0 with the baseline count plus the new tests, `names.sh` prints `missing: 0` and `bash scripts/fork.sh build` ends with its `ok` line. Evidence: `Test run with 1535 tests in 125 suites passed`, `gate exit=0`, against a baseline of 1472 in 120 (`scratch/gate.txt:15`). `baseline names: 1547 missing: 0 new: 284` (`scratch/gate.txt:17`). `ok ... Shortcuts metadata` and `build exit=0` (`/private/tmp/transcriber-cli/logs/p31-build.log:2428`). The first gate run failed only on the known P4 flake (`scratch/gate.txt:9`) | Met | - |
| AC-015 | REQ-015 | Given the final tree, When the checkers run, Then none finds a violation | `convention_check.py`, `check_catalog_anchors.py` and `check_playbook_scenarios.py` print `violations=0`, and `bash -n scripts/fork.sh` and `shellcheck scripts/fork.sh` exit 0. Evidence: `violations=0` three times and exit 0 twice (`scratch/gate.txt:24`, `scratch/gate.txt:27`, `scratch/gate.txt:32`, `scratch/gate.txt:34`, `scratch/gate.txt:36`). The catalog check with `--features` reports one finding, the phase 2 `agent-terminal` row, which is not P31's (`scratch/gate.txt:29`) | Met | - |
| AC-016 | REQ-016 | Given the docs, When an agent reads them, Then the CLI README, the catalog, the playbook and the skill reference describe the eight commands and the skill reference asks for `--dry-run` and the operator's yes | `rg -c 'transcriber-cli dictionary' references/cli-capabilities.md` prints a count above 0 and `rg -n -- '--dry-run' references/cli-capabilities.md` prints the rule. Evidence: the count printed `3` at closure, and the rule is `references/cli-capabilities.md:155`. The CLI README count printed `9`. The catalog and the playbook each hold 8 `dictionary-*.md` files (`scratch/closure-checks.txt:44`) | Met | - |
| AC-017 | REQ-017 | Given the change, When DeepSeek V4.1 Flash reviews it through cli-pi, Then every finding has a decision checked against the code | `scratch/review.md` holds the canary and one decided row per finding. Evidence: canaries `READY` on every route (`scratch/review.md:8`). 20 findings decided as fixed, rejected with a reason or deferred (`scratch/review.md:14`, `scratch/review.md:44`). Deviation: three routes ran on the operator's relayed instruction, the cli-pi `opencode-go` route among them (`scratch/review.md:3`) | Met | - |
| AC-018 | REQ-018 | Given the checkpoint patch, When it is applied in a scratch clone at the start commit, Then the clone equals the tree | `scratch/p31.patch`, `scratch/p31.files` and `scratch/p31.msg` exist and the clone has 0 differing files. Evidence: the three files exist, `p31.files` lists 107 paths, and the clone was removed. Not met as written on 2026-12-09: the patch was built against P4's end state (`02883c7`, then the phase 2 patch, then the P4 patch), not the bare start commit (`scratch/runs.txt:120`). The proof printed `files=107 identical=106 differ=1`. The differing file is `transcriber-app/fork/markers.json` at its `agent-terminal` marker line, changed by another phase and not P31's (`scratch/runs.txt:121`). Superseded in the fixA lane on 2026-12-18 by ADR-005: the patch deliverable was retired on purpose by 014-fork-model-switch (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38-40`), which deleted the patch folder and made the tree the source, so no checkpoint patch of this phase can be produced or applied anymore | Superseded | ADR-005 |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Open` | Not yet attempted. Blocks closure, as `Unmet` does. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met`, `Unmet` or `Open`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation:
the point of a waiver is that someone recorded the reasoning, so an unbacked
waiver is treated as an unmet criterion rather than as a pass.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Seventeen criteria are `Met` and one is `Superseded`. The three rows that blocked closure were resolved in the fixA lane on 2026-12-18. AC-005 is Met: the guard test `startBuildsTheDictionaryRelay` reads the `start()` body of the controller source, and the start-line mutant failed exactly that test while the other ten relay tests passed. AC-011 is Met at the process boundary: the new suite `DictionaryCLIBinaryTests` spawns the built binary and proves exit 3 with `not_found` and exit 4 with `invalid_input`. AC-018 is Superseded by ADR-005 in `decision-record.md`: 014-fork-model-switch deleted the patch folder on purpose and made the tree the source (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38-40`, `app/fork/README.md:18-20`), so no checkpoint patch of this phase can be produced or applied anymore. The install, the in-app scenarios and the commit and push go-ahead are deferred to the operator and stay unticked in `tasks.md`
<!-- /ANCHOR:closure -->
