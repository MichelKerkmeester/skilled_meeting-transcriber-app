---
title: "Implementation Summary: cli-dictionary"
description: "Built and verified. transcriber-cli reads, changes and applies the Skilled Transcriber dictionary through eight dictionary commands, and a write lands in the running app or fails loudly with a backup on file. The relay start-line guard and the process-boundary exit-code tests were added and the records closed on 2026-12-18 in the fixA lane. The operator items stay with the operator."
trigger_phrases:
  - "cli dictionary implementation summary"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/031-cli-dictionary"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "fixa-lane"
    recent_action: "Closed in the fixA lane on 2026-12-18"
    next_safe_action: "Operator: in-app scenario, boundary decisions, commit go-ahead"
    packet_purpose: "Purpose: An agent lists, searches, edits, imports, exports and tries the dictionary through `transcriber-cli dictionary`, and every write either lands on disk and in the running app or fails loudly with a backup on file."
    blockers: []
    key_files:
      - "specs/system/010-app-fork-improvements/031-cli-dictionary/scratch/runs.txt"
      - "specs/system/010-app-fork-improvements/031-cli-dictionary/scratch/gate.txt"
      - "specs/system/010-app-fork-improvements/031-cli-dictionary/scratch/closure-checks.txt"
      - "specs/system/010-app-fork-improvements/031-cli-dictionary/scratch/review.md"
      - "specs/system/010-app-fork-improvements/031-cli-dictionary/scratch/p31.patch"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "plan-031-cli-dictionary"
      parent_session_id: null
    session_ref:
      runtime: "claude"
      sessionId: "71283804-784e-44b8-aa38-7af3b7cd352c"
      workspace: "~/MEGA/Development/AI Systems/AI Systems/Skilled Transcriber Meeting Transcriptions"
      savedAt: "2026-12-10T17:24:59Z"
      locatorKind: "transcript_path"
      version: 1
    completion_pct: 95
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary: cli-dictionary

<!-- SPECKIT_LEVEL: 3 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 031-cli-dictionary |
| **Status** | Closed for implementation on 2026-12-18 in the fixA lane. Install, the in-app scenarios and the commit and push go-ahead deferred to the operator |
| **Completed** | Built and verified on 2026-12-09, closed in the fixA lane on 2026-12-18 with the relay start-line guard, its mutant and the process-boundary exit-code tests |
| **Level** | 3 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

An agent in the Agent terminal can now see, change and try your dictionary through `transcriber-cli dictionary`. A write changes only the dictionary in `config.json`, keeps a dated backup and lands in the open app, or it fails loudly and names the backup.

### Phase 31: cli-dictionary

Eight commands give the Dictionary screen's answers. `list` and `show` use the screen's search, sort, filters, counts and tag counts, and say when the dictionary is the built-in default or cannot be read. `add`, `edit` and `remove` change one or many words, `import` merges a dictionary file by word as the screen does and `export` writes one without overwriting a file. `apply` runs the dictionary over a text, standard input or a meeting transcript line by line, lists each replacement and saves nothing. Every write takes `--dry-run`, and a typed threshold outside 70 to 95 is refused, not clamped.

A write replaces only the bytes of the `custom_words` value, so every other byte of the file stays. It saves `config-backup-<yyyy-MM-dd-HHmmss>.json` with mode 0600 first, swaps the file only if it still holds what the command read (else `config_changed`, exit 7) and reads the dictionary back. Then it posts `com.skilled.transcriber.dictionaryChanged`. A new app relay reads the dictionary from disk on that notice and hands it to the running app, so the app's next save carries the new words. While Skilled Transcriber runs, the command checks after 1.5 seconds that its own change is still on disk, writes once more over an app save and fails with `config_overwritten` (exit 8) naming both backups after a second miss.

The dictionary browser moved from the app target to `TranscriberCore`, the matcher gained `applyReporting` that `apply` now calls and the transcript line rule moved to core, so the screen, meetings and the command line match words with one rule.

### Files Changed

`$S` is `transcriber-app/native/sources` and `$T` is `transcriber-app/native/tests/transcriber-tests`. The full list of 107 paths is `scratch/p31.files`.

| File | Action | Purpose |
|------|--------|---------|
| `$S/transcriber-core/dictionary-browser.swift` | Created | The browser types moved from the app, public, plus two public initializers |
| `$S/native-app/dictionary-browser.swift` | Deleted | The app copy |
| `$S/transcriber-core/dictionary-config-file.swift` | Created | Read, render and write the dictionary of `config.json` with backup, compare and swap, mode 0600 and a read back |
| `$S/transcriber-core/meeting-transcript-dictionary.swift` | Created | The transcript line rule and its reporting variant |
| `$S/transcriber-core/custom-word-matcher.swift` | Modified | `applyReporting`, with `apply` returning its text |
| `$S/transcriber-core/custom-word-dictionary.swift` | Modified | `normalizedWordKey` made public for `show` and the duplicate refusal |
| `$S/transcriber-core/paths.swift` | Modified | `DictionaryChanges` and the notice name |
| `$S/native-app/dictionary-external-change-relay.swift` | Created | The relay that reloads the dictionary on the notice |
| `$S/native-app/meeting-vocabulary.swift` | Modified | One-line calls to the core line rule |
| `$S/native-app/controller.swift` | Modified | Starts and stops the relay beside the speaker relay |
| `$S/transcriber-cli/dictionary-command.swift` | Created | The eight subcommands and their payloads |
| `$S/transcriber-cli/cli.swift` | Modified | Registration, `config_changed` (7), `config_overwritten` (8) and eight `spec` entries |
| `$S/transcriber-cli/README.md` | Modified | The dictionary section with codes and the restore steps |
| `$T/dictionary-apply-report-tests.swift`, `dictionary-config-file-tests.swift`, `dictionary-external-change-tests.swift`, `dictionary-cli-read-tests.swift`, `dictionary-cli-write-tests.swift` | Created | Five suites, 63 tests |
| `scripts/fork.sh`, `transcriber-app/fork/` (`features.tsv`, `markers.json`, `README.md`, `conversion/fork-delta.txt`, `conversion/renames.json`) | Modified | The five suites in `TEST_FILTERS`, the feature row, the marker and the delta lines |
| `transcriber-app/feature-catalog/` (71 paths), `transcriber-app/manual-testing-playbook/` (9 paths) | Created or modified | 8 catalog entries and 8 playbook scenarios plus their roots, and anchor line numbers that moved |
| `references/cli-capabilities.md`, `references/templates-and-vocabulary.md`, `references/history-and-open-items.md` | Modified | The commands, the dry-run-then-yes rule, the dated history line and open items 3 and 4 |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

Tests first, in three stages. Each new suite failed before its code (`scratch/runs.txt:6`, `scratch/runs.txt:31`, `scratch/runs.txt:64`) and then passed. Each stage ran one mutant per behavior test with a `cmp` after the revert: 19, 19 and 18 caught. An independent review by DeepSeek V4.1 Flash followed. Its fixes were written red first (`scratch/review.md:55`) and got 12 more mutants, all caught. Then the whole gate, the checkers, the build and a checkpoint patch rebuilt in a scratch clone that was removed afterwards. Nothing was installed.

The work stopped once at a handover with the review-fix mutants half run. The resumed session reran them cleanly, fixed 23 catalog anchors that the review fixes had moved, wrote the fork README row and the history line, then ran the final checks and the patch (`scratch/state.md:164`).
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Move the browser, the line rule and a reporting matcher to core | The CLI cannot reach internal app types, and one shared rule keeps the CLI's answer equal to the screen's (ADR-001) |
| Write while the app runs, with a reload relay and a check after the write | The Agent terminal runs inside the app, so refusing while Skilled Transcriber runs would remove the feature where it is used (ADR-002) |
| Check only this command's change after the write, by word id | Comparing the whole file counted a word the operator added in the app meanwhile as a lost write (review A1, ADR-002 as built) |
| Refuse a typed threshold outside 70 to 95, clamp an imported one | Clamping a typed value stores a number nobody typed. The import keeps the screen's behavior and counts it (ADR-003) |
| `config_changed` exits 7 and `config_overwritten` exits 8 | Exit 6 stays `database_error` alone (open question 1) |
| Ask for the operator's yes after a dry run | The `AGENTS.md` boundary on settings writes is the operator's to amend (ADR-004) |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Whole gate, run 2 | `Test run with 1535 tests in 125 suites passed after 28.916 seconds.`, `gate exit=0` (`/private/tmp/transcriber-cli/logs/p31-final-gate2.log`). Baseline 1472 in 120, so 63 tests and 5 suites more (`scratch/gate.txt:15`) |
| Whole gate, run 1 | `1535 tests in 125 suites failed ... with 1 issue`, only the known P4 flake at `speaker-cross-process-tests.swift:68`, a file P31 does not touch (`scratch/gate.txt:9`) |
| `names.sh` | `baseline names: 1547 missing: 0 new: 284` (`scratch/gate.txt:17`) |
| Build | `ok ... fork markers, Shortcuts metadata`, `build exit=0` (`/private/tmp/transcriber-cli/logs/p31-build.log:2428`). The new marker is in the staged `transcriber-cli`. Nothing installed |
| Mutants | 19 + 19 + 18 + 12 = 68 caught, 0 survived. Each of the 63 new tests failed on at least one (`scratch/runs.txt:117`) |
| Checkers | Convention, catalog and playbook `violations=0`, `bash -n` and shellcheck exit 0 (`scratch/gate.txt:24`). With `--features` the catalog check names the phase 2 `agent-terminal` row, which is not P31's |
| Built binary | `--dry-run` of `add`, `edit` and `remove` gave `rc=0`, the config sha256 unchanged and no backup. `transcriber-cli spec` listed 8 dictionary entries. `list` over 500 words ran in `real 0.02` (`scratch/closure-checks.txt:61`) |
| Refusal exit codes at the process boundary | Pass in the fixA lane on 2026-12-18: the routing fix landed after this phase (`app/native/sources/transcriber-cli/cli.swift:416-426,452-460`), and the new `DictionaryCLIBinaryTests` spawn the built binary. `dictionary show Nosuchword` exits 3 with the `not_found` envelope and `dictionary list --sort sideways` exits 4 with the `invalid_input` envelope. Both passed in the fixA gate run of 2026-12-18 |
| Patch | `scratch/p31.patch`, `p31.files` (107 paths) and `p31.msg` exist. Against P4's end state: `files=107 identical=106 differ=1`, the difference not P31's (`scratch/runs.txt:121`). Clone removed |
| Acceptance criteria | 17 `Met`, 1 `Superseded` (AC-018 by ADR-005), 0 `Unmet` in `acceptance-criteria.md` |
| Packet docs, `validate.sh --strict` | `Summary: Errors: 0  Warnings: 0` and `RESULT: PASSED`, after `repair-derived.cjs --apply` re-derived `graph-metadata.json` and `description.json` following the doc edits. The 010 parent: exit 0, 32 `RESULT: PASSED` and 0 `RESULT: FAILED`, with one warning in the parent's own decision record (4 of 131 operator decisions without a resolvable "Carried by"), none of them this phase's |
<!-- /ANCHOR:verification -->

---

## Closed in the fixA lane (2026-12-18)

The three criteria that blocked closure were resolved in the fixA lane:

1. **AC-011, the process-boundary exit codes.** The routing fix landed after this phase in `app/native/sources/transcriber-cli/cli.swift:416-426,452-460`, and the new suite `DictionaryCLIBinaryTests` (`app/native/tests/transcriber-tests/dictionary-cli-binary-tests.swift`, registered in `scripts/fork.sh` after `DictionaryCLIWriteTests`) spawns the built binary the way an agent does: `dictionary show Nosuchword` exits 3 with the `not_found` failure envelope and `dictionary list --sort sideways` exits 4 with the `invalid_input` envelope, each against a temporary support folder. Both tests passed in the fixA gate runs of 2026-12-18.
2. **AC-005, the relay start line.** No unit test calls `TranscriberController.start()`, so the new guard test `startBuildsTheDictionaryRelay` in `app/native/tests/transcriber-tests/dictionary-external-change-tests.swift` reads the controller source the test bundle sees and fails when the relay construction leaves `start()`. The start-line mutant ran in the fixA lane on 2026-12-18 with the construction line deleted from a cache copy of `controller.swift`: `swift test --filter DictionaryExternalChangeTests` ran 11 tests and failed exactly on `startBuildsTheDictionaryRelay` at `dictionary-external-change-tests.swift:347`, the other ten passed, and the cache copy was restored identical to the lane afterwards. The log is recorded in the fixA lane summary.
3. **AC-018, the checkpoint-patch proof.** Superseded by ADR-005 in `decision-record.md`: 014-fork-model-switch deleted the patch folder on purpose (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38-40`) and `app/fork/README.md:18-20` states that nothing applies the patches, so the proof obligation no longer exists. T015 and the goal box stay unticked with that note.

The strict validation of this folder prints `RESULT: PASSED` after `repair-derived.cjs --apply` refreshed the derived metadata.

---

<!-- ANCHOR:limitations -->
## Known Limitations

### Review

DeepSeek V4.1 Flash at max effort reviewed the code on three routes in four slices and raised 20 findings (`scratch/review.md`). Thirteen were fixed or covered with a new test or assertion. The fixes were written red first, and 12 mutants cover the fixes and the new tests. Among the fixes: a retry that lost its own refusal or reported the wrong change, an import read twice, a symlinked or byte-order-marked `config.json` that a write broke and an export dry run that printed no words. Four were rejected with a reason checked in the code, and two were deferred (a backup left after a failed rename, the relay reading on the main thread). One holds and stays open, the empty replacement below.

### Deviations

1. **The gate wait was narrowed to its own cache.** `gate.sh` waited for any Swift build on the Mac, so the mutant chain sat 20 minutes behind another session's gate in a different cache. The wait now covers only runs on the shared `transcriber-fork/spm` cache, which is the brief's rule of one Swift step at a time (`scratch/state.md:168`).
2. **The patch base is P4's end state.** P31 started from `02883c7` plus the uncommitted phase 2 and P4 work, so the patch was built and proved against that state, not the bare start commit. The one differing file is another phase's marker line.
3. **The review routes were chosen on the operator's relayed instruction.** The task named cli-pi on `opencode-go`. The review ran there and also on OpenScale through cli-pi and on Vibe, after the operator's words relayed by the orchestrator: "Increase parallel cli vibe or opencode go for cli work" (`scratch/review.md:3`).
4. **The relay start line has no mutant.** It sits in `TranscriberController.start()`, which no test calls. The `relay-apply` mutant proves the relay, and the build covers the line (CHK-022, AC-005).

### What is not confirmed

1. The relay was not exercised against a running Skilled Transcriber. No real write ran against the operator's settings, by design, so the in-app reload is proven by tests and the build only.
2. Whether P31 changes how often the P4 flake at `speaker-cross-process-tests.swift:68` fails. It failed without P31's files too, and too few runs exist to say more.
3. No test listed an empty dictionary at closure (CHK-024). Fixed after this phase: `listEmptyDictionary` in `app/native/tests/transcriber-tests/dictionary-cli-read-tests.swift:276` lists an empty stored dictionary with 0 words and a total of 0

### Open items for the operator

1. **The `AGENTS.md` boundary (ADR-004).** It says a settings change waits until Skilled Transcriber is closed. The commands write while it runs, with their own backup, and the skill reference asks for a dry run and the operator's yes. Amending the text is the operator's call. It is open item 3 in `references/history-and-open-items.md`.
2. **The matcher's empty replacement (review C1).** An entry whose replacement is `""` deletes the word it matches. That is upstream behavior. The screen and the CLI never store `""`, but a hand-edited or imported file can. Open item 4.
3. **The CLI driver's exit codes for commands outside this phase.** The routing fix that landed after this phase covers `captures`, `speakers` and `dictionary` (`app/native/sources/transcriber-cli/cli.swift:416-426`), so a dictionary refusal now exits 3, 4, 7 or 8 with the failure envelope, proven at the process boundary by `DictionaryCLIBinaryTests` in the fixA lane on 2026-12-18 (AC-011). Every other upstream command still ends in the argument parser's own exit with `Error:` and status 1. Changing those is upstream behavior and sits outside this packet
<!-- /ANCHOR:limitations -->

---
