---
title: "Feature Specification: Phase 4: cli-speaker-assignment"
description: "transcriber-cli has no speaker command, so an agent cannot list who speaks in a meeting, name a speaker or review older meetings. This phase adds `transcriber-cli speakers` with read, write and review commands that call the same services as the app, moved to TranscriberCore, and proves each rule with a test."
trigger_phrases:
  - "cli speaker assignment"
  - "phase 4 cli speaker assignment"
  - "transcriber-cli speakers"
  - "assign speakers from the command line"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/016-speaker-identification/004-cli-speaker-assignment"
    last_updated_at: "2026-12-09T19:00:00Z"
    last_updated_by: "phase-4-close-docs"
    recent_action: "Closed the build docs: gate 1472 tests passed, build ok, patch rebuilt, review triaged"
    next_safe_action: "Operator answers the boundary and rejection batch id questions, then the commit go-ahead"
    blockers: []
    key_files:
      - "scratch/state.md"
      - "scratch/cli-surface.md"
      - "scratch/runs.txt"
      - "scratch/review-triage.md"
      - "scratch/p4.patch"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-004-cli-speaker-assignment"
      parent_session_id: null
    completion_pct: 90
    open_questions:
      - "Does the AGENTS.md database write boundary change for the speakers commands while Skilled Transcriber runs?"
      - "Should rejection rows carry a batch id so review undo no longer needs the time rule?"
    answered_questions:
      - "Review route: OpenScale, by the operator's change relayed on 2026-12-09"
      - "Route of accept and reject: --route, defaulting to the suggestion's or the label's route"
      - "Undo of a single reject: assign to that person, printed only when that person was on the label"
      - "Identifier-only person in speakers people: displayName null, identifierOnly true"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core + level2-verify + level3-arch | v2.4 -->
# Feature Specification: Phase 4: cli-speaker-assignment

<!-- SPECKIT_LEVEL: 3 -->


---

## EXECUTIVE SUMMARY

`transcriber-cli` offers no speaker command today, so the operator's request to "check all past meetings and assign people" cannot run from the command line. This phase adds `transcriber-cli speakers` in four groups: read people and labels, name one label, review older meetings and decide a review. Every write runs through the app's own services, moved to `TranscriberCore`. Each new suite failed before its code existed, and the fixes made after the independent review were proved by a mutant that undoes each one.

**Key Decisions**: one rule for the app and the CLI by moving the two speaker services to `TranscriberCore` (ADR-001), writes while the app runs with a cross-process notice and no lock (ADR-002), a review that names nothing and reads its batches back from the store (ADR-003, ADR-004), and after the review a write that fails when the name changed since it was read (ADR-008)

**Critical Dependencies**: phases 1 to 3 on `main`, the store calls already public in `TranscriberCore` and the speaker model cached on this Mac for `speakers review run`

---
<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 3 |
| **Priority** | P1 |
| **Status** | Build complete, not closeable: acceptance rows still unmet, see `acceptance-criteria.md` section 3 |
| **Created** | 2026-12-09 |
| **Branch** | `main` at 02883c7, uncommitted. No branch is created for this phase |
| **Parent Spec** | ../spec.md |
| **Phase** | 4 of 4 |
| **Predecessor** | 003-live-provisional-names |
| **Successor** | None |
| **Handoff Criteria** | The whole gate passes with no baseline name missing, `fork.sh build` ends with its `ok` line, `scratch/p4.patch` rebuilds the tree in a scratch clone with 0 differing files and the operator gives the commit go-ahead |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 4** of the speaker identification build for the forked Skilled Transcriber app.

**Scope Boundary**: the `transcriber-cli` target, the two speaker services and their value types moved into `TranscriberCore`, four read-only store calls, an optional name check inside two store writes (ADR-008), one cross-process notice with its relay in the app and one diarizer wrapper. No schema change, no new table and no change to what the app shows.

**Dependencies**:
- Phases 1 to 3: the speaker tables, the matcher, `SpeakerAssignmentService` and `SpeakerBackfillService`
- The public store calls in `TranscriberCore`: `confirmSpeaker`, `rejectSpeaker`, `clearSpeakerName`, `speakerAssignments`, `insertSpeakerCapture`, `deleteSpeakerRows(batchID:removing:)`, `speakerNameTransaction`, `peopleWithVoices`, `speakerDisplayNames` and `searchMeetingPeople`
- FluidAudio's `DiarizerModels` in the local cache for the review

**Deliverables**:
- `transcriber-cli speakers` with 13 commands in four groups, each in `transcriber-cli spec` with usage and examples
- The speaker services in `TranscriberCore`, called by both the app and the CLI
- The cross-process notice `com.skilled.transcriber.speakerNamesChanged` and its relay in the app
- Six new test suites and an extended `transcriber-cli spec` test, 13 catalog entries and 13 playbook scenarios, and the skill reference for agents
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
On 2026-12-09 the operator asked to "check all past meetings and assign people". `transcriber-cli` cannot do it: it has no speaker command, and its only speaker code resolves applied names inside `meetings get` and `meetings update-notes`. The services that name a speaker are internal to the app target, so the CLI cannot call them either.

### Purpose
An agent can list the people and the speaker labels of a meeting, name or clear one label, run the older meetings review and accept or reject its suggestions from `transcriber-cli`, under the same rules as the app and safely while the app runs.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
N/A: `transcriber-cli spec` filtered to speaker commands has nothing to show, because no speaker command exists. The source of `transcriber-cli spec` is `specPayload` in `transcriber-app/native/sources/transcriber-cli/cli.swift`, read at 02883c7 with the uncommitted terminal phase in the tree, with `S=transcriber-app/native/sources`.
```text
$ grep -n "static func specPayload" $S/transcriber-cli/cli.swift
431:    static func specPayload() -> CommandSpecPayload {
$ sed -n 431,456p $S/transcriber-cli/cli.swift | grep -c "\.init(name:"
21
$ sed -n 431,456p $S/transcriber-cli/cli.swift | grep -ci speaker
0
$ grep -n "speakerDisplayNames" $S/transcriber-cli/cli.swift
539:        let speakerNames = (try? context.store.speakerDisplayNames(meetingID: meeting.id)) ?? [:]
679:        let speakerNames = (try? context.store.speakerDisplayNames(meetingID: updated.id)) ?? [:]
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Move `SpeakerAssignmentService`, `SpeakerBackfillService`, `SpeakerPrint` and `transcriptLabels(in:)` to `TranscriberCore`, public, with a settings value in place of `AppConfig`, so the app and the CLI call one rule
- Add `transcriber-cli speakers people` and `speakers show` to read people, labels, applied names, suggestions with a confidence word and rejections
- Add `speakers assign`, `rename`, `clear`, `accept` and `reject` for one label of one meeting, each with `--dry-run`
- Add `speakers review run`, `list`, `show`, `accept`, `reject` and `undo`, with a stderr progress line, a SIGINT cancel that removes the rows of the run and `--limit`
- Post a cross-process notice after every CLI write and relay it inside the app, so an open meeting view and the People page reload

### Out of Scope
- A new table, column or migration. The review reads its batches from rows that already carry a batch id
- Writing a name into the saved transcript. Parent ADR-002 keeps names at read time
- Naming during the review. Every row the review writes is `suggested`
- Changing the boundary text in `AGENTS.md`. That is the operator's call (ADR-007)
- Downloading the speaker model without `--allow-download`
- Any change to what the app shows or to its settings

### Files to Change

`S` is `transcriber-app/native/sources` and `T` is `transcriber-app/native/tests/transcriber-tests`.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `S/transcriber-core/speaker-print.swift` | Create | `SpeakerPrint` moved out of `speaker-print-accumulator.swift` |
| `S/transcriber-core/speaker-identity-settings.swift` | Create | `SpeakerIdentitySettings`: voice memory flag, auto naming flag, matcher thresholds and a loader that reads only the named speaker keys of a config file |
| `S/transcriber-core/speaker-assignment-service.swift` | Create (moved) | Body unchanged except `config()` becomes `settings()` |
| `S/transcriber-core/speaker-backfill-service.swift` | Create (moved) | Body unchanged except `config()` becomes `settings()` |
| `S/transcriber-core/speaker-roster.swift` | Create | The read model behind `speakers show` |
| `S/transcriber-core/speaker-identity-store.swift` | Modify | Four read-only calls, `speakerReviewBatches()`, `speakerBatchAssignments`, `speakerRejectionRecords(meetingID:)` and `personDisplayNames()`, the cross-process post and `SpeakerNameExpectation`, checked inside `confirmSpeaker` and `clearSpeakerName` |
| `S/transcriber-core/speaker-name-layer.swift` | Modify | `transcriptLabels(in:)` moves here |
| `S/native-app/speaker-assignment-service.swift`, `speaker-backfill-service.swift` | Delete | Moved to core |
| `S/native-app/speaker-print-accumulator.swift` | Modify | Loses `SpeakerPrint` |
| `S/native-app/speaker-identity-capture.swift` | Modify | `transcriptLabels(in:)` calls the core one |
| `S/native-app/speaker-core-bridge.swift` | Create | Two initializers over `() -> AppConfig` and `SpeakerIdentitySettings.init(config:)`, so every caller and test compiles unchanged |
| `S/native-app/speaker-name-change-relay.swift` | Create | Observes `com.skilled.transcriber.speakerNamesChanged` and posts `SpeakerNameChanges.didChange` in-process |
| `S/native-app/native-recording-diarizer.swift` | Create | Public wrapper over `TranscriptionCoordinator` that returns `SpeakerBackfillDiarization` |
| `S/native-app/controller.swift` | Modify | One line starts the relay beside `dataDidChangeObserver` |
| `S/transcriber-cli/speakers-command.swift` | Create | The `speakers` command group: read and single-label write commands |
| `S/transcriber-cli/speakers-review-command.swift` | Create | The six `speakers review` commands, split out of `speakers-command.swift` during the build |
| `S/transcriber-cli/cli.swift` | Modify | Registers `speakers` and adds 13 `spec` entries |
| `T/speaker-roster-tests.swift`, `speaker-cli-read-tests.swift`, `speaker-cli-write-tests.swift`, `speaker-cli-review-tests.swift`, `speaker-cross-process-tests.swift`, `speaker-cli-support.swift` | Create | Six suites (the roster file holds two) and a shared fixture. Synthetic fixtures only |
| `T/cli-tests.swift` | Modify | The `spec` test names the 13 speaker commands |
| `scripts/fork.sh`, `transcriber-app/fork/features.tsv`, `markers.json`, `conversion/fork-delta.txt`, `transcriber-app/fork/README.md` | Modify | Gate list, feature row, marker, delta lines |
| `transcriber-app/feature-catalog/`, `transcriber-app/manual-testing-playbook/` | Create | Catalog entries and playbook scenarios for the four groups |
| `S/transcriber-cli/README.md`, `references/cli-capabilities.md`, `references/improving-meetings.md`, `references/history-and-open-items.md` | Modify | Usage for agents, the dry-run-first rule, the procedure for past meetings, one dated history line and the boundary open item |
| `transcriber-app/feature-catalog/` entries outside `command-line/speakers-*` | Modify | 61 files: 55 in line anchor numbers only, moved by the source changes, five speaker entries also in the source paths of the two moved services, and the root index |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | One rule for the app and the CLI. `SpeakerAssignmentService` and `SpeakerBackfillService` exist once, in `TranscriberCore`, and the app and `speakers-command.swift` both call them. `rg -l 'final class SpeakerAssignmentService' "$S"` and `rg -l 'final class SpeakerBackfillService' "$S"` each print one file, under `transcriber-core/`, and every existing speaker suite passes unchanged |
| REQ-002 | `transcriber-cli speakers people [--query <text>] [--limit <1-100>]` prints one row per person with id, display name and confirmed voice sample count. A limit outside 1 to 100 exits 4 with `invalid_input`. Proved by `SpeakerCLIReadTests` |
| REQ-003 | `transcriber-cli speakers show <meeting-id>` prints each speaker label with route, line count, applied name and person id, source `user` or `voice`, locked, suggestions (person id, name, score, confidence, batch id) and rejected people. An unknown meeting exits 3 with `not_found`. Proved by `SpeakerRosterTests` and `SpeakerCLIReadTests` |
| REQ-004 | Confidence is `high` at or above the automatic floor, `medium` at or above the suggest floor and `low` below it, printed with the numeric score. The floors come from the named config keys, and their defaults apply when the file or a key is absent. Proved by `SpeakerRosterTests` rows at, above and below each floor |
| REQ-005 | `speakers assign` names a label that has no applied name through `SpeakerAssignmentService.assign`, so the label locks and the voice becomes teaching evidence. It refuses a reserved or non-numbered label and a label that already holds an applied name, the last with a message that names `rename`. `speakers rename` refuses a label with no applied name. Proved by `SpeakerCLIWriteTests` |
| REQ-006 | `speakers clear` removes the name through `clearSpeakerName`. `speakers accept` and `speakers reject` call the service as the app's review sheet does, and an accepted row keeps its batch id. Proved by `SpeakerCLIWriteTests` |
| REQ-007 | Every write command takes `--dry-run`, which prints `before` and `after` and leaves every speaker table unchanged. A real write prints the `before` it replaced, the `after` and the exact command that undoes it. Proved by `SpeakerCLIWriteTests`, which compares the speaker rows before and after each dry run |
| REQ-008 | `--person` takes a person id or an exact display name, case-insensitive. Two people with that name exit 4 with `invalid_input` and list both ids. A meeting with no such label exits 3 with `not_found`. Proved by `SpeakerCLIWriteTests` |
| REQ-009 | No command output carries an embedding, a voice print, an e-mail address or an audio path. Proved by a privacy test in `SpeakerCLIReadTests` and `SpeakerCLIReviewTests` that runs every command over a fixture holding all four and searches the JSON |
| REQ-010 | A CLI write lands while another connection holds the write lock, as long as the lock clears inside the 5 s busy timeout. Proved by `SpeakerCrossProcessTests`, which holds the lock from a second connection, runs `speakers assign`, releases the lock and reads the row back |
| REQ-011 | After every write the CLI posts `com.skilled.transcriber.speakerNamesChanged`, and the app's relay posts `SpeakerNameChanges.didChange` in-process. Proved by `SpeakerCrossProcessTests`, and a mutant that drops the post fails it |
| REQ-012 | `speakers review run` listens again to kept recordings, stores suggestions only and names nothing: every row it writes is `suggested`. stdout holds one JSON envelope, and stderr holds one line per meeting, `speakers review: meeting <n> of <total> (id <id>)`. Proved by `SpeakerCLIReviewTests` with a fake diarizer |
| REQ-013 | SIGINT during `speakers review run` removes every row of that run's batch, prints an envelope with `cancelled: true` and exits 130. Proved by `SpeakerCLIReviewTests` with a blocking diarizer and `raise(SIGINT)` |
| REQ-014 | `speakers review run --limit N` reviews the newest N candidates only. `--dry-run` prints the meeting count and the sum of the stored durations, loads no model and writes nothing. Proved by `SpeakerCLIReviewTests` |
| REQ-015 | With the speaker model cache not `complete`, `speakers review run` exits 3 with `not_found` and the fix "Open Skilled Transcriber once so it downloads the speaker model, or pass --allow-download". Only `--allow-download` starts a download. Proved by `SpeakerCLIReviewTests` with an absent cache |
| REQ-016 | `speakers review list`, `show`, `accept`, `reject` and `undo` take a batch id read from the store. `undo` removes the batch rows and the rejections on its labels made at or after the batch's first print time. Proved by `SpeakerCLIReviewTests` |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-017 | `transcriber-cli spec` lists all 13 speaker commands with usage and at least one example each. Proved by a test in `SpeakerCLIReadTests` that counts the `speakers` entries of `specPayload()` |
| REQ-018 | The CLI README and `references/cli-capabilities.md` describe the four groups, the undo of each write, the cost of the undo time rule and the agent rule: run `--dry-run`, then write only on the operator's yes for that change |
| REQ-019 | Each new suite fails before its code exists, and each behavior test fails on a one-line mutant that is then reverted. Recorded in `scratch/runs.txt` |
| REQ-020 | The whole gate passes with no baseline name missing, `fork.sh build` ends with its `ok` line, `convention_check.py` prints `violations=0`, both catalog and playbook checkers print `violations=0` and `bash -n` and shellcheck exit 0 on `scripts/fork.sh` |
| REQ-021 | An independent review by DeepSeek V4.1 Flash at max thinking through cli-pi reads the change, and every finding is triaged against the code in `scratch/review-triage.md`. The brief named the route `opencode-go/deepseek-v4.1-flash`. The operator changed it to OpenScale, `openscale/deepseek/deepseek-v4.1-flash`, relayed by the orchestrating session (decision record Q005), and the review ran there |

### Added after the independent review

The review of 2026-12-09 found defects that hold against the code. Each fix below became a requirement, and each was proved by a test written with the fix and a mutant that undoes it.

| ID | Requirement |
|----|-------------|
| REQ-022 | A write carries what it read about the label as a `SpeakerNameExpectation`, and the store fails with `changedMeanwhile` inside the writing transaction when another writer changed the applied name, so `assign`, `rename`, `clear` and `accept` never replace, remove or bring back a name silently (ADR-008) |
| REQ-023 | `--dry-run` skips the schema upgrade, through `SpeakerCLI.migrationPolicy` (ADR-009) |
| REQ-024 | An interrupted review keeps no row: `settleInterruptedRun` removes the batch when the service did not see the interrupt, and a failed removal names `speakers review undo <batch>` (ADR-010) |
| REQ-025 | `NativeRecordingDiarizer.makeDiarize(allowDownload:)` refuses to fetch the speaker model unless allowed (ADR-011) |
| REQ-026 | The relay removes its observer on deinit, and the controller stops an old relay before it makes a new one (ADR-012) |
| REQ-027 | `reject` prints an undo only when the rejected person was on the label, and the undo of `clear` carries `--route` (ADR-013) |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `/private/tmp/transcriber-cli/bin/gate.sh <log> "SpeakerRosterTests|SpeakerCLIReadTests|SpeakerCLIWriteTests|SpeakerCLIReviewTests|SpeakerCrossProcessTests"` prints `gate exit=0`
- **SC-002**: the whole gate prints `gate exit=0` and `/private/tmp/transcriber-cli/bin/names.sh <log>` prints `missing: 0` against the 1547 baseline names
- **SC-003**: `transcriber-cli spec` holds 34 entries, 13 of them named `speakers ...`
- **SC-004**: on a fixture database, `transcriber-cli speakers assign <id> --label "Speaker 1" --person <id> --dry-run` prints `before` and `after` and the speaker rows are byte-identical before and after it

<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | The speaker model in the local cache | The review cannot run | It stops with `not_found` and the fix text. `--allow-download` is the only path to a download, and the download carries no meeting content |
| Dependency | The app target's `TranscriptionCoordinator` is internal | The CLI cannot diarize | `NativeRecordingDiarizer`, one public wrapper in the app target, returns the plain `SpeakerBackfillDiarization` |
| Risk | A CLI write while the app runs | Medium | Every speaker write is one transaction with a 5 s busy timeout, and the app reads fresh on every call. `SpeakerCrossProcessTests` proves a write under a held lock |
| Risk | The move to core changes a rule by accident | High | The bodies move unchanged except `config()` to `settings()`. Every existing speaker suite runs before and after T003 |
| Risk | `AGENTS.md` says a database write other than `meetings update-notes` waits until Skilled Transcriber is closed | High | The skill reference tells agents to run `--dry-run` first, write only on the operator's yes and, until the operator answers, quit Skilled Transcriber and take a dated backup first. Amending `AGENTS.md` is the operator's (ADR-007) |
<!-- /ANCHOR:risks -->

---


## 7. NON-FUNCTIONAL REQUIREMENTS

### Performance
- **NFR-P01**: `speakers review run` loads the speaker model once per run, whatever the meeting count. A test with three candidate meetings counts one loader call
- **NFR-P02**: `speakers review run --dry-run` decodes no audio and loads no model. A test counts zero loader calls and zero diarizer calls
- **NFR-P03**: the cost of a real review is one pass over each kept recording at the app's own diarization speed. It is not benchmarked in this phase

### Security
- **NFR-S01**: output may carry names, person ids, labels, scores and a confidence word. It never carries an embedding, a voice print, an e-mail address or an audio path (REQ-009, parent ADR-002)
- **NFR-S02**: the settings loader reads only the named speaker keys of the config file and prints none of them. No key or credential is read

### Reliability
- **NFR-R01**: every write is one store transaction, so a failure leaves no partial change. A write blocked past the busy timeout fails with an error envelope and writes nothing

---

## 8. EDGE CASES

- Empty input: a meeting with no speaker rows prints an empty label list and exits 0. A library with no kept recording makes `review run` print a count of 0 and exit 0
- Maximum input: `--limit` on `people` accepts 1 to 100. `review run` with no `--limit` reviews every candidate, newest first
- Failure path: an unknown meeting or label exits 3 with `not_found`. An ambiguous name, a reserved label or a limit out of range exits 4 with `invalid_input`. A store failure exits 6 with `database_error`
- Running app: a write lands within the busy timeout and the open views reload through the relay. A write blocked longer fails and changes nothing
- Cancel: SIGINT during a review removes the rows of that run and exits 130
- Undo time rule: `review undo` also removes a rejection the operator made later in the app on one of the batch's labels. It only lets the matcher propose that person again. The help text and the skill reference say so (ADR-004)

---

## 9. COMPLEXITY ASSESSMENT

| Dimension | Score | Triggers |
|-----------|-------|----------|
| Scope | 18/25 | Files: about 30 with tests and bookkeeping, LOC: not estimated, Systems: CLI, core services, app relay, diarizer |
| Risk | 17/25 | Auth: N, API: Y (new CLI surface), Breaking: N. Writes to the live database while the app runs |
| Research | 8/20 | Premise checks done and recorded in `scratch/state.md` |
| Multi-Agent | 5/15 | Workstreams: 1 implementer and 1 review route |
| Coordination | 10/15 | Dependencies: phases 1 to 3, the uncommitted terminal phase in the same tree |
| **Total** | **58/100** | **Level 3** |

---

## 10. RISK MATRIX

| Risk ID | Description | Impact | Likelihood | Mitigation |
|---------|-------------|--------|------------|------------|
| R-001 | The move to core changes a speaker rule | H | L | Bodies move unchanged. Every existing speaker suite passes before and after T003 |
| R-002 | A CLI write collides with an app write | M | L | One transaction per write, 5 s busy timeout, a test under a held lock |
| R-003 | An open window shows a stale name after a CLI write | M | M | The distributed notice and its relay, with a test and a mutant |
| R-004 | A vector, address or audio path leaks into output | H | L | The privacy test over every command |
| R-005 | `review undo` removes a later rejection on the same label | L | M | Stated in the help and the reference. It only lets the matcher propose that person again |
| R-006 | An agent writes without the operator's yes | H | M | The reference rule: `--dry-run` first, a write only on the operator's yes for that change |

---

## 11. USER STORIES

### US-001: Name the speakers of past meetings from the command line (Priority: P0)

**As the** operator, **I want** an agent to read who speaks in a meeting and name a speaker with one command, **so that** past meetings get names without clicking through each one.

**Acceptance criteria:** see `acceptance-criteria.md` (rows referencing this story).

---

### US-002: Review older meetings without the app window (Priority: P1)

**As the** operator, **I want** to run the older meetings review from `transcriber-cli` and accept or reject its suggestions, **so that** stored voices propose names for meetings recorded before voice memory existed.

**Acceptance criteria:** see `acceptance-criteria.md` (rows referencing this story).

---

### US-003: Keep the app true while the CLI writes (Priority: P0)

**As the** operator, **I want** an open meeting view and the People page to show a name the CLI just wrote, **so that** the app and the CLI never disagree.

**Acceptance criteria:** see `acceptance-criteria.md` (rows referencing this story).

---

<!-- ANCHOR:questions -->
## 12. OPEN QUESTIONS

Open for the operator:

- Does the `AGENTS.md` boundary change for these commands? It says a database write other than `meetings update-notes` waits until Skilled Transcriber is closed and a dated backup exists. The commands can write while Skilled Transcriber runs, as the app's own menu does. Until the operator answers, the agent reference follows the boundary as written: quit Skilled Transcriber and take a dated backup before an approved write (ADR-007, open item 2 of `references/history-and-open-items.md`)
- Should rejection rows carry a batch id? Today `speakers review undo` removes every rejection made on the batch's labels since the batch began, so a later rejection the operator made on the same label goes too. `--dry-run` lists them first. A batch id on rejection rows is a schema change and would remove the time rule (ADR-004)

Settled during the build:

- The review route. The brief named `opencode-go`. The operator changed it to OpenScale, relayed by the orchestrating session, and the review ran there (decision record Q005)
- The route of `speakers accept` and `reject` for a label on two routes. Both take `--route`, defaulting to the route of the suggestion or of the label (T006)
- The undo of a single `reject`. No command of its own. `speakers assign` to that person clears the rejection and is printed as the undo only when that person was on the label (ADR-013)
- Whether `clear` exactly undoes `assign`. On a label with no suggestion, yes: the test "running the printed undo of an assign returns the label to how it was" passes. Over a suggestion it was not tested
- What `speakers people` prints for a person whose only name is an address or a phone number: `displayName: null` and `identifierOnly: true`, and the person can still be chosen by id (T004)
<!-- /ANCHOR:questions -->

---

## RELATED DOCUMENTS

- **Implementation Plan**: See `plan.md`
- **Task Breakdown**: See `tasks.md`
- **Verification Checklist**: See `tasks.md`
- **Decision Record**: See `decision-record.md`
- **Design source**: See `scratch/state.md` and `scratch/cli-surface.md`
- **Runs, mutants and review**: See `scratch/runs.txt` and `scratch/review-triage.md`
- **Checkpoint patch**: See `scratch/p4.patch`, `scratch/p4.files` and `scratch/p4.msg`
- **Cross-phase decisions**: See `../decision-record.md`
