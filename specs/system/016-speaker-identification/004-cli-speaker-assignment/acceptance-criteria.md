---
title: "Acceptance Criteria: Phase 4: cli-speaker-assignment"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "cli speaker assignment acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/016-speaker-identification/004-cli-speaker-assignment"
    last_updated_at: "2026-12-09T19:00:00Z"
    last_updated_by: "phase-4-close-docs"
    recent_action: "Marked every criterion from the final gate, build, runs and review; eleven rows stay Unmet"
    next_safe_action: "Operator decides a fix or a waiver for each unmet row"
    blockers: []
    key_files:
      - "spec.md"
      - "tasks.md"
      - "scratch/runs.txt"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-004-cli-speaker-assignment"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 4: cli-speaker-assignment

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/016-speaker-identification/004-cli-speaker-assignment
**Level:** 3
**Status:** Build complete, not closeable
**Date:** 2026-12-09
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one. `Open` means not yet verified and blocks closure like `Unmet`. Suite names refer to the new suites in `transcriber-app/native/tests/transcriber-tests/`, run with `/private/tmp/transcriber-cli/bin/gate.sh <log> <suite>`. `T/` below is that folder. Every suite named here passed in the whole gate `/private/tmp/transcriber-cli/logs/gate-p4-final.log:4226`, `Test run with 1472 tests in 120 suites passed after 31.855 seconds.` A row is `Met` only when each of its Then clauses was observed. A row whose clause was read in the code but not run, or is contradicted, stays `Unmet` and says which clause.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-020 | Given `main` at 02883c7 before any phase 4 change, When the whole gate and `names.sh` run, Then the gate passes and no baseline name is missing | `/private/tmp/transcriber-cli/logs/gate-baseline.log:3852` reads `Test run with 1422 tests in 114 suites passed after 32.576 seconds` and `/private/tmp/transcriber-cli/logs/gate-baseline.log:3853` reads `gate exit=0 seconds=74`. `names.sh` printed `baseline names: 1547 missing: 0 new: 151` | Met | - |
| AC-002 | REQ-001 | Given the moved services, When `rg -l` looks for each class in `$S`, Then each prints one file under `transcriber-core/` and every existing speaker suite passes | `rg -l` prints `sources/transcriber-core/speaker-assignment-service.swift` and `sources/transcriber-core/speaker-backfill-service.swift` only. The filter `Speaker\|People\|Dictionary` after the move: `/private/tmp/transcriber-cli/logs/gate-t003.log:37267` `Test run with 568 tests in 89 suites passed`, and the whole gate passes with no baseline name missing | Met | - |
| AC-003 | REQ-002 | Given a fixture with people, When `speakers people` runs with and without `--query`, and with `--limit 0` and `--limit 101`, Then rows carry id, display name and confirmed sample count, and the bad limits exit 4 | Rows, query and refusal: `T/speaker-cli-read-tests.swift:21` and `T/speaker-cli-read-tests.swift:40` pass, mutants `read-identifier` and `read-limit` caught. The bad limits throw `CLIError.invalidInput` in-process, whose `exitCode` is 4. Not met: the staged binary printed `Error: databaseUnavailable(...)` and exited 1 for a `CLIError` raised in a `speakers` subcommand, as observed by the implementer session, an existing behavior of the CLI's async driver that the comment at `cli.swift:375` describes (`implementation-summary.md`, observed CLI issue). `invalidInput` takes the same path, inferred from the code, not run | Unmet | - |
| AC-004 | REQ-003 | Given a fixture meeting with applied, suggested and rejected rows, When `speakers show <id>` runs, Then every label prints with route, line count, name, person id, source, locked, suggestions and rejected people, and an unknown id exits 3 | Fields: `T/speaker-roster-tests.swift:14`, `T/speaker-roster-tests.swift:32`, `T/speaker-roster-tests.swift:71`, `T/speaker-roster-tests.swift:92` and `T/speaker-cli-read-tests.swift:57` pass. The unknown id throws `CLIError.notFound` (`T/speaker-cli-read-tests.swift:101`). Not met: exit 3 in the built binary, for the reason in AC-003 | Unmet | - |
| AC-005 | REQ-004 | Given scores at, above and below each floor, When the roster scores them, Then the words are `high`, `medium` and `low`, also with the config file absent | Bands: `T/speaker-roster-tests.swift:60` at 0.65, 0.60, 0.55, 0.50 and 0.40, mutant `roster-conf` caught. Floors read from the file: `T/speaker-cli-read-tests.swift:57`, mutant `read-thresholds` caught. Not met as written: with the file absent only `high` is observed (`T/speaker-cli-review-tests.swift:116`); the default floors with an absent file are not asserted for `medium` and `low` | Unmet | - |
| AC-006 | REQ-005 | Given an unnamed label, a named label and a reserved label, When `assign` and `rename` run on each, Then `assign` names and locks the unnamed one only, `rename` changes the named one only, and every refusal says why | `T/speaker-cli-write-tests.swift:70` (named, locked, source user, print confirmed, mutant `write-assign-lock` caught), `T/speaker-cli-write-tests.swift:92` (assign refuses a named label, rename an unnamed one), `T/speaker-cli-write-tests.swift:103` and `T/speaker-cli-write-tests.swift:220` (`Others` and an absent label refused). Each refusal is a `CLIError` with a message and a fix; the assign refusal names `rename` (`speakers-command.swift:224`) | Met | - |
| AC-007 | REQ-006 | Given a suggestion with a batch id, When `accept` runs, Then the applied row keeps the batch id. When `reject` and `clear` run, Then the rejection is stored and the name is removed | `T/speaker-cli-write-tests.swift:168` (batch `batch-x` kept), `T/speaker-cli-write-tests.swift:193` and `T/speaker-cli-write-tests.swift:116` pass; mutants `write-accept-batch`, `write-reject-record` and `write-clear` caught | Met | - |
| AC-008 | REQ-007 | Given each of the nine write commands, When it runs with `--dry-run`, Then it prints `before` and `after` and the speaker rows are identical before and after. When it runs for real, Then it prints the undo command | Dry run: `T/speaker-cli-write-tests.swift:135` for `assign`, `clear`, `accept` and `reject` (rows, rejections and prints unchanged, mutant `dry-run-notify` caught), `T/speaker-cli-review-tests.swift:137` for `review run`, `T/speaker-cli-review-tests.swift:285` for `review accept` and `T/speaker-cli-review-tests.swift:316` for `review undo`. Not met: `rename` and `review reject` have no dry-run test. `reject` prints no undo when the rejected person was not on the label, by ADR-013 | Unmet | - |
| AC-009 | REQ-008 | Given two people with one name in different cases, When `--person` names them, Then the command exits 4 and lists both ids. When the label is absent, Then it exits 3 | `T/speaker-cli-write-tests.swift:206`: two people with one name refused with both ids in the message, an unknown name refused. `T/speaker-cli-write-tests.swift:103`: a name in another case resolves. `T/speaker-cli-write-tests.swift:220`: an absent label refused. Not met: exits 4 and 3 in the built binary, for the reason in AC-003 | Unmet | - |
| AC-010 | REQ-009 | Given a fixture holding a vector, an e-mail address and an audio path, When every command runs, Then no output holds any of them | `T/speaker-cli-read-tests.swift:85` (`show`: no `embedding`, no `@`, no recording path) and `T/speaker-cli-read-tests.swift:21` (`people`: no `@`) pass. Not met: the write and review payloads have no privacy test | Unmet | - |
| AC-011 | REQ-010 | Given a second connection holding the write lock, When `speakers assign` runs and the lock clears inside 5 s, Then the row reads back named | `T/speaker-cross-process-tests.swift:125` passes and reads the row through a fresh connection inside the notice; mutants `busy-timeout` and `notice-order` caught | Met | - |
| AC-012 | REQ-011 | Given the relay is started, When a CLI write posts `com.skilled.transcriber.speakerNamesChanged`, Then `SpeakerNameChanges.didChange` is posted in-process, and a mutant that drops the post fails | `T/speaker-cross-process-tests.swift:57` and `T/speaker-cross-process-tests.swift:177` pass; `scratch/runs.txt` reads `CAUGHT relay-name` and `CAUGHT notify-dropped`. The relay was not watched in the running app, which was never quit, started or replaced | Met | - |
| AC-013 | REQ-012 | Given three candidate meetings and a fake diarizer, When `review run` runs, Then every written row is `suggested`, stdout holds one envelope and stderr holds three progress lines | `T/speaker-cli-review-tests.swift:116`: the label keeps no name, the suggestion carries the batch id, and the progress line is exactly `speakers review: meeting 1 of 1 (id N)`; mutant `review-progress` caught. Not met as written: the test reviews one meeting, not three, and the one envelope on stdout is read in the code (one `emitSuccess`), not run as a process | Unmet | - |
| AC-014 | REQ-013 | Given a blocking diarizer, When SIGINT arrives during `review run`, Then the batch has no rows, the envelope says `cancelled: true` and the exit is 130 | `T/speaker-cli-review-tests.swift:237` raises `kill(getpid(), SIGINT)` in-process during a blocking diarize and reads no batch, no print, `cancelled` and `interrupted`; mutant `review-interrupt-flag` caught. Not met as written: exit 130 is `Foundation.exit(130)` in `speakers-review-command.swift:482`, read in the code, not run as a process. A mutant that removes `task.cancel()` was not run, because it would hang the run by design | Unmet | - |
| AC-015 | REQ-014 | Given five candidates, When `review run --limit 2` runs, Then only the newest two are reviewed. When `--dry-run` runs, Then it prints the count and the stored durations and calls neither loader nor diarizer | `T/speaker-cli-review-tests.swift:151` keeps the newest of three with `--limit 1` (mutant `review-limit` caught). `T/speaker-cli-review-tests.swift:137` counts 3 candidates, 2 selected and 240 s of audio with 0 diarize calls, and the model loads only inside the diarize function (mutants `review-dry-run` and `review-audio` caught) | Met | - |
| AC-016 | REQ-015 | Given an absent or partial model cache, When `review run` runs without `--allow-download`, Then it exits 3 with the fix text and starts no download | `T/speaker-cli-review-tests.swift:161`: refused with 0 diarize calls, allowed with the flag (mutant `review-model-gate` caught). `T/speaker-cross-process-tests.swift:117`: the wrapper never fetches without consent (mutant `diarizer-consent` caught). The fix text is at `speakers-review-command.swift:232`. Not met: exit 3 in the built binary, for the reason in AC-003 | Unmet | - |
| AC-017 | REQ-016 | Given a finished review and a later rejection on one of its labels, When `review undo` runs, Then the batch rows and both rejections are gone. When `review accept` or `reject` runs, Then every undecided suggestion of the batch is decided | `T/speaker-cli-review-tests.swift:316`: undo removes the batch, its applied name and the later rejection, keeps the rejection made before the batch, and the dry run lists the rejection first (mutants `review-undo-time` and `review-undo-rejections` caught). `T/speaker-cli-review-tests.swift:285` and `T/speaker-cli-review-tests.swift:303` decide the batch (mutants `review-undecided` and `review-accept-swap` caught) | Met | - |
| AC-018 | REQ-017 | Given the built CLI, When `transcriber-cli spec` runs, Then it holds 13 `speakers` entries, each with usage and an example | `T/cli-tests.swift:28` names the 13 commands and passes (`/private/tmp/transcriber-cli/logs/t009-pass.log`, mutant `spec-undo-entry` caught). `rg -c 'name: "speakers ' cli.swift` prints 13, each entry with a usage and an `examples` list. The staged binary listed the 13 commands in `transcriber-cli spec`, as reported by the implementer session | Met | - |
| AC-019 | REQ-018 | Given the CLI README and `references/cli-capabilities.md`, When an agent reads them, Then they describe the four groups, each undo, the undo time rule and the dry-run-first rule | `rg -c 'dry-run'` prints 1 for the README and 10 for `references/cli-capabilities.md`. `references/cli-capabilities.md:57` to line 67 list each command with its undo, and §5 rules 2, 3, 6 and 7 hold the dry-run-first rule, the yes rule, the time rule and the undo of `reject`. The README describes the groups and the dry-run-first rule and points no further | Met | - |
| AC-020 | REQ-019 | Given the new suites, When each was written, Then it failed before its code, and each behavior test failed on its one-line mutant | `scratch/runs.txt` holds five failing runs, t004 to t008. Not met: the review-fix tests were written with their fixes and are proven by a mutant instead of a failing run, one line reads `SURVIVED interrupt-undo` (followed by the fix and `CAUGHT interrupt-undo2`), and 18 behavior tests have no mutant named against them: six in the roster file, `showHoldsNoPrivateData` and `showFailures`, seven in the write suite (`assignAndRenamePreconditions`, `renameChangesThePerson`, `acceptWrongPerson`, `personResolution`, `labelValidation`, `undoRoundTrip`, `commandsParse`) and three in the review suite (`runInterruptAfterTheWorkRemovesTheRows`, `rejectBatch`, `commandsParse`) | Unmet | - |
| AC-021 | REQ-020 | Given the finished phase, When the whole gate, `names.sh`, the build and the checkers run, Then all pass | `/private/tmp/transcriber-cli/logs/gate-p4-final.log:4227` `gate exit=0 seconds=79`. `names.sh`: `baseline names: 1547 missing: 0 new: 216`. `/private/tmp/transcriber-cli/logs/build-p4.log:2418` the `ok` line, ending in `Shortcuts metadata`. `convention_check.py` and the playbook checker print `violations=0`, `bash -n` and shellcheck exit 0. Not met: the catalog checker prints `entries=254 anchors=660 violations=1`, `features.tsv: fork feature not named: agent-terminal`, a finding of the terminal phase in the same tree, not of this phase | Unmet | - |
| AC-022 | REQ-021 | Given the finished change, When DeepSeek V4.1 Flash reviews it through cli-pi, Then every finding is triaged against the code | `scratch/review-triage.md`: route `openscale/deepseek/deepseek-v4.1-flash` at max thinking, the operator's change of the brief's `opencode-go` route (decision record Q005), canary answered `READY`, three slices, and one verdict and action per finding. The file replaces the planned `scratch/review.md` | Met | - |
| AC-023 | REQ-022 | Given a label read by a write command, When another writer names, renames or clears it before the write, Then the write fails and the other writer's name stays | `T/speaker-cli-write-tests.swift:259` passes in all three directions; mutants `cas-assign`, `cas-clear` and `cas-store` caught | Met | - |
| AC-024 | REQ-023 | Given a database that needs the schema upgrade, When a write runs with `--dry-run`, Then no table is created, and a real run creates them | `T/speaker-cli-write-tests.swift:303` passes; mutant `migrate-dry-run` caught | Met | - |
| AC-025 | REQ-024 | Given a review interrupted after the service's last check, When the run ends, Then no row of the batch is kept, and a failed removal names `speakers review undo <batch>` | `T/speaker-cli-review-tests.swift:190` and `T/speaker-cli-review-tests.swift:209` pass; mutant `interrupt-undo2` caught (`/private/tmp/transcriber-cli/logs/mutant-interrupt-undo2.log`) | Met | - |
| AC-026 | REQ-025 | Given a missing model cache, When the diarize function of `makeDiarize(allowDownload: false)` runs, Then it fails before any load | `T/speaker-cross-process-tests.swift:117` passes; mutant `diarizer-consent` caught | Met | - |
| AC-027 | REQ-026 | Given a relay dropped without a stop, or a stopped relay beside a running one, When the notice is posted, Then the dropped or stopped relay passes nothing on and the running one does | `T/speaker-cross-process-tests.swift:95` and `T/speaker-cross-process-tests.swift:72` pass; mutants `relay-deinit` and `relay-stop2` caught. The controller stops the old relay first (`controller.swift:1359`) | Met | - |
| AC-028 | REQ-027 | Given a rejection of someone not on the label and a clear of a named label, When each runs, Then the reject prints no undo and the clear's undo carries `--route` | `T/speaker-cli-write-tests.swift:282` and `T/speaker-cli-write-tests.swift:293` pass; mutants `reject-undo` and `clear-undo-route` caught | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Open` | Not yet verified because the work has not started. Blocks closure. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met`, `Open` or `Unmet`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation:
the point of a waiver is that someone recorded the reasoning, so an unbacked
waiver is treated as an unmet criterion rather than as a pass.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** No

17 of 28 criteria are `Met`. Eleven stay `Unmet`, in three kinds:

1. **Contradicted by an observed CLI behavior** (AC-003, AC-004, AC-009, AC-016). The commands throw the right `CLIError` in-process, but the built binary prints `Error: ...` and exits 1 for a `CLIError` raised in any subcommand other than `captures`, instead of the JSON failure envelope and exit 3 or 4. `meetings get` and `dictations get` behave the same, so this is existing behavior of the CLI driver, not introduced here. Fixing it means routing every subcommand through the CLI's own error exit, a change to `cli.swift` outside this phase's scope.
2. **Read in the code, not observed** (AC-013, AC-014). The one stdout envelope and exit 130 are each one line of code that no test runs as a process.
3. **Coverage short of the criterion** (AC-005, AC-008, AC-010, AC-020, AC-021). Threshold defaults with an absent file, the dry runs of `rename` and `review reject`, privacy over the write and review payloads, mutants for 18 tests, and one catalog checker finding from the terminal phase.

Each row can be met by a test or a fix, or waived or superseded by a decision record. That choice is the operator's.
<!-- /ANCHOR:closure -->
