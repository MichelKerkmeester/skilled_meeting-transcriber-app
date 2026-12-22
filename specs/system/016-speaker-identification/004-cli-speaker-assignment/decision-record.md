---
title: "Decision Record: Phase 4: cli-speaker-assignment"
description: "Thirteen design records the implementer chose for this phase, seven before the build and six after the independent review, each with its context, the rejected options and what would change it, and the operator's answers of 2026-12-09."
trigger_phrases:
  - "004-cli-speaker-assignment decisions"
  - "cli speaker assignment decision record"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/016-speaker-identification/004-cli-speaker-assignment"
    last_updated_at: "2026-12-09T19:00:00Z"
    last_updated_by: "phase-4-close-docs"
    recent_action: "Added ADR-008 to ADR-013 from the review fixes, updated ADR-007 and recorded the review route"
    next_safe_action: "Operator answers the AGENTS.md boundary question of ADR-007"
    blockers: []
    key_files:
      - "scratch/state.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-004-cli-speaker-assignment"
      parent_session_id: null
    completion_pct: 5
    open_questions: []
    answered_questions: []
---
# Decision Record: Phase 4: cli-speaker-assignment

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

ADR-001 to ADR-013 are design records. The implementer chose ADR-001 to ADR-007 on 2026-12-09 before the build, from the premise checks in `scratch/state.md`, and ADR-008 to ADR-013 the same day after the independent review, from its findings in `scratch/review-triage.md`. None is an operator answer. Each names what would change it. The operator's own answers are in the Operator Decisions table at the end.

---

<!-- ANCHOR:adr-001 -->
## ADR-001: Move the Speaker Services to TranscriberCore

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted, by the implementer for this plan |
| **Date** | 2026-12-09 |
| **Deciders** | The implementer |

---

<!-- ANCHOR:adr-001-context -->
### Context

The CLI target already depends on the app target. `Package.swift` lists `TranscriberApp` in the dependencies of `TranscriberCLI`, and `transcribe-command.swift` and `captures-command.swift` import it. What the CLI cannot reach is an internal symbol. `SpeakerAssignmentService`, `SpeakerBackfillService` and `SpeakerPrint` are internal to the app target. Every store call they use is already public in `TranscriberCore`.

### Constraints

- The operator asked for one rule for the app and the CLI
- The services take `() -> AppConfig`, and `AppConfig` lives in the app target. Only the matcher rerun and the review read it. Assign, accept, reject and clear never do
<!-- /ANCHOR:adr-001-context -->

---

<!-- ANCHOR:adr-001-decision -->
### Decision

**We chose**: move both services and their value types to `TranscriberCore`, public, with a settings value in place of `AppConfig`.

**How it works**: new core files hold `SpeakerPrint`, `SpeakerIdentitySettings`, the two moved services and the new `SpeakerRoster`. The bodies move unchanged except `config()` becomes `settings()`. `SpeakerNameLayer.transcriptLabels(in:)` moves to core and the app's copy calls it. A small app file keeps two initializers over `() -> AppConfig`, so every existing caller and test compiles unchanged.

**What would change it**: a body that cannot move without an app-only type. Then T003 stops and the plan is reopened.
<!-- /ANCHOR:adr-001-decision -->

---

<!-- ANCHOR:adr-001-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Move to core with a settings value** | One rule. The CLI links pure store logic only | A move touches many callers, handled by the bridge | 9/10 |
| Make the app types `public` in place | Smallest diff | The CLI links the whole app target for pure store logic, and the services still name `AppConfig` | 4/10 |
| A copy of the rules in the CLI | No app change | Two rules drift | 2/10 |

**Why this one**: it is the only option that keeps one rule without tying the CLI to `AppConfig`.
<!-- /ANCHOR:adr-001-alternatives -->

---

<!-- ANCHOR:adr-001-consequences -->
### Consequences

**What improves**:
- The app and the CLI run the same assign, accept, reject, clear and review code
- The CLI reads the speaker settings without loading the app's whole config type

**What it costs**:
- A move across modules in one step. Mitigation: every existing speaker suite runs before and after T003

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A body changes during the move | H | Only `config()` to `settings()` changes, checked by the speaker suites |
<!-- /ANCHOR:adr-001-consequences -->

---

<!-- ANCHOR:adr-001-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The CLI cannot call an internal app type |
| 2 | **Beyond Local Maxima?** | PASS | Three options |
| 3 | **Sufficient?** | PASS | Store calls are already public. Only the services move |
| 4 | **Fits Goal?** | PASS | One rule for the app and the CLI |
| 5 | **Open Horizons?** | PASS | Any later surface calls the same core types |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-001-five-checks -->

---

<!-- ANCHOR:adr-001-impl -->
### Implementation

**What changes**:
- `transcriber-core/`: `speaker-print.swift`, `speaker-identity-settings.swift`, `speaker-assignment-service.swift`, `speaker-backfill-service.swift`, `speaker-roster.swift` and a hunk in `speaker-name-layer.swift`
- `native-app/`: the two service files deleted, `speaker-print-accumulator.swift` loses `SpeakerPrint`, `speaker-identity-capture.swift` delegates and `speaker-core-bridge.swift` is new

**How to roll back**: `git apply -R scratch/p4.patch`. The services return to the app target.
<!-- /ANCHOR:adr-001-impl -->
<!-- /ANCHOR:adr-001 -->

---

<!-- ANCHOR:adr-002 -->
## ADR-002: Write While the App Runs, With a Cross-Process Notice

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted, by the implementer for this plan |
| **Date** | 2026-12-09 |
| **Deciders** | The implementer |

---

<!-- ANCHOR:adr-002-context -->
### Context

The store opens one SQLite connection per call, in WAL mode with a 5 s busy timeout, and every speaker write is one transaction. The app keeps no in-memory copy of speaker rows. So a second process writing the same file is safe at the file level. The gap is the views: `SpeakerNameChanges.post()` is an in-process post, so a CLI write never refreshes an open meeting view or the People page today. `TranscriberNotifications.postDataDidChange()` is the only cross-process notice, and the speaker views do not listen to it.

### Constraints

- The brief asks for a safe rule for a running app, proved by a test
- Skilled Transcriber runs on this Mac while the phase is built
<!-- /ANCHOR:adr-002-context -->

---

<!-- ANCHOR:adr-002-decision -->
### Decision

**We chose**: no lock and no refusal. The CLI posts the distributed notice `com.skilled.transcriber.speakerNamesChanged` after every write, and a small app file relays it as `SpeakerNameChanges.didChange`.

**How it works**: `speaker-name-change-relay.swift` observes the distributed notice and posts the in-process one, so the views reload through the path they already follow. One line in `controller.swift` starts it next to `dataDidChangeObserver`. A test holds a write lock from a second connection, runs `speakers assign`, releases the lock inside the busy timeout and reads the row back. A second test posts the distributed notice and sees the in-process one. A mutant that drops the post is caught.

**What would change it**: the lock test failing, or the app starting to cache speaker rows in memory.
<!-- /ANCHOR:adr-002-decision -->

---

<!-- ANCHOR:adr-002-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Transactions, busy timeout, distributed notice and relay** | Writes land while the app runs, and open views reload | One new notice name and one app file | 9/10 |
| Refuse to write while Skilled Transcriber runs | Matches the `AGENTS.md` boundary text | The operator must quit the app to name a speaker, though the app's own menu writes while it runs | 4/10 |
| A lock file shared by both processes | Explicit ordering | The store already serializes writes. The app holds no copy to protect | 3/10 |
| Reuse `dataDidChange` | No new name | The speaker views do not listen to it, so every one would need a hunk | 5/10 |

**Why this one**: the file is already safe, and the relay fixes the stale views with one small file.
<!-- /ANCHOR:adr-002-alternatives -->

---

<!-- ANCHOR:adr-002-consequences -->
### Consequences

**What improves**:
- A CLI write shows in an open meeting view and on the People page

**What it costs**:
- A write blocked longer than 5 s fails. Mitigation: one transaction, so it leaves nothing partial, and the envelope says so

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| The relay is not started | M | A test and a mutant on the post. The start line sits next to an observer the app already starts |
<!-- /ANCHOR:adr-002-consequences -->

---

<!-- ANCHOR:adr-002-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | Open views stay stale after a CLI write today |
| 2 | **Beyond Local Maxima?** | PASS | Four options |
| 3 | **Sufficient?** | PASS | One notice name and one relay |
| 4 | **Fits Goal?** | PASS | A safe rule for a running app, proved by a test |
| 5 | **Open Horizons?** | PASS | Any other process can post the same notice |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-002-five-checks -->

---

<!-- ANCHOR:adr-002-impl -->
### Implementation

**What changes**:
- `speaker-identity-store.swift`: the distributed post after a write
- `speaker-name-change-relay.swift`: new. `controller.swift`: one start line

**How to roll back**: `git apply -R scratch/p4.patch`. Nothing persists from a notice.
<!-- /ANCHOR:adr-002-impl -->
<!-- /ANCHOR:adr-002 -->

---

<!-- ANCHOR:adr-003 -->
## ADR-003: The Review Runs in the CLI Process and Names Nothing

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted, by the implementer for this plan |
| **Date** | 2026-12-09 |
| **Deciders** | The implementer |

---

<!-- ANCHOR:adr-003-context -->
### Context

The app diarizes through `TranscriptionCoordinator.diarizeRecordedAudioWithPrints`. Its default loader is `DiarizerModels.download`, which fetches the model over the network when the cache is absent. `DiarizerModelCacheState.resolve()` reports the cache state. `TranscriptionCoordinator()` has defaults for every argument, so a CLI process can build one, but it is internal to the app target.

### Constraints

- The operator asked for a review that listens again to kept recordings, prints suggestions from stored voices and names nothing
- The brief asks for a progress line on stderr, a SIGINT cancel that removes the rows of the run and a meeting limit
<!-- /ANCHOR:adr-003-context -->

---

<!-- ANCHOR:adr-003-decision -->
### Decision

**We chose**: a public wrapper, `NativeRecordingDiarizer`, in the app target that returns the plain `SpeakerBackfillDiarization`, and a review run inside the CLI process with naming off.

**How it works**: the model is FluidAudio's `DiarizerModels`, loaded once per run. A cache that is not `complete` stops the command with `not_found` and the fix "Open Skilled Transcriber once so it downloads the speaker model, or pass --allow-download". `--allow-download` is the only way the CLI starts a download, and the download carries no meeting content. stderr gets one line per meeting, `speakers review: meeting <n> of <total> (id <id>)`, and stdout stays one envelope. SIGINT cancels the run task, the service removes the batch rows through its existing abandon path, and the command prints `cancelled: true` and exits 130. `--limit N` keeps the newest N candidates. `--dry-run` prints the meeting count and the sum of the stored durations. The service runs with `autoNamingEnabled: false`, so every row is `suggested`.

**Amended after the review**: the model check runs only when a meeting waits, so a review with nothing to do succeeds without the model, and the dry run names `--allow-download` only when the model is missing and the flag is absent. An interrupt the service did not see is settled by the command (ADR-010), and the wrapper itself refuses a download it was not allowed (ADR-011).

**What would change it**: the speaker model failing to load outside the app process. The review would then need the app.
<!-- /ANCHOR:adr-003-decision -->

---

<!-- ANCHOR:adr-003-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Wrapper in the app target, run in the CLI** | The CLI never sees the coordinator. The service's cancel and undo are reused | One public file in the app target | 8/10 |
| Make `TranscriptionCoordinator` public | No new file | Exposes a large internal actor to the CLI | 4/10 |
| Let the coordinator download the model on first use | No cache check | A network fetch the operator did not ask for | 2/10 |

**Why this one**: the smallest public surface, and no download without an explicit flag.
<!-- /ANCHOR:adr-003-alternatives -->

---

<!-- ANCHOR:adr-003-consequences -->
### Consequences

**What improves**:
- The older meetings review runs without the app window, and names nothing

**What it costs**:
- One pass over each kept recording at the app's own diarization speed. Mitigation: `--limit` and `--dry-run`

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A cancel leaves rows behind | M | A test with a blocking diarizer and `raise(SIGINT)` reads the batch back as empty |
<!-- /ANCHOR:adr-003-consequences -->

---

<!-- ANCHOR:adr-003-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The CLI cannot reach the internal coordinator |
| 2 | **Beyond Local Maxima?** | PASS | Three options |
| 3 | **Sufficient?** | PASS | One wrapper file, the service unchanged |
| 4 | **Fits Goal?** | PASS | The operator's third command group |
| 5 | **Open Horizons?** | PASS | Any later caller uses the same wrapper |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-003-five-checks -->

---

<!-- ANCHOR:adr-003-impl -->
### Implementation

**What changes**:
- `native-app/native-recording-diarizer.swift`: new
- `transcriber-cli/speakers-review-command.swift`: the review run with progress, cancel, limit, dry run and the download flag

**How to roll back**: `git apply -R scratch/p4.patch`. A finished run is undone with `speakers review undo <batch>`.
<!-- /ANCHOR:adr-003-impl -->
<!-- /ANCHOR:adr-003 -->

---

<!-- ANCHOR:adr-004 -->
## ADR-004: Read Review Batches Back From the Store

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted, by the implementer for this plan |
| **Date** | 2026-12-09 |
| **Deciders** | The implementer |

---

<!-- ANCHOR:adr-004-context -->
### Context

In the app, the report and the decisions of a review live in memory (`SpeakerBackfillLastReviews`). A CLI run is one process per command, so a later command cannot see that memory. The store keeps enough: suggested rows carry the batch id, an accepted row keeps it and prints carry it. A rejection row carries no batch id, but it carries `created_at`.

### Constraints

- No schema change in this phase
- The operator asked to accept or reject one suggestion or all of a review, and to undo a review, as the app's sheet does
<!-- /ANCHOR:adr-004-context -->

---

<!-- ANCHOR:adr-004-decision -->
### Decision

**We chose**: list review batches from the store. A batch is a `batch_id` shared by `mixed` route prints, and `review list`, `show`, `accept`, `reject` and `undo` take that id.

**How it works**: undo removes the batch rows and the rejections recorded on its labels at or after the batch's first print time. The time rule stands in for the app's in-memory list. Its cost: a rejection the operator made later in the app on the same label is removed too. That only lets the matcher propose that person again. The command help and the skill reference say so, and `review undo --dry-run` lists every rejection it would remove (`removedRejections`) before anything goes. Four read-only store calls are added: `speakerReviewBatches()`, `speakerBatchAssignments`, `speakerRejectionRecords(meetingID:)` and `personDisplayNames()`.

**What would change it**: a batch id on rejection rows, or a persisted batch record, one of the parent's held round 9 findings. Either would name a review's rejections exactly and remove the time rule. The independent review raised the cost as P1, and it stays open for the operator (`spec.md` section 12).
<!-- /ANCHOR:adr-004-decision -->

---

<!-- ANCHOR:adr-004-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Batches from existing rows, time rule for rejections** | No schema change | May remove a later rejection on the same label | 7/10 |
| A new table for review batches and their rejections | Exact undo | A schema change and a migration in a CLI phase | 5/10 |
| Undo removes batch rows only | Exact for rows with a batch id | Leaves the review's rejections behind, unlike the app's undo | 4/10 |

**Why this one**: it matches the app's undo closely without a schema change, and its one cost is stated and harmless to names.
<!-- /ANCHOR:adr-004-alternatives -->

---

<!-- ANCHOR:adr-004-consequences -->
### Consequences

**What improves**:
- A review started in one command can be decided and undone in later commands

**What it costs**:
- The time rule. Mitigation: stated in the help and the reference

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A later rejection is removed by an undo | L | It only lets the matcher propose that person again. No name is written |
<!-- /ANCHOR:adr-004-consequences -->

---

<!-- ANCHOR:adr-004-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The CLI has no memory between commands |
| 2 | **Beyond Local Maxima?** | PASS | Three options |
| 3 | **Sufficient?** | PASS | Two read-only calls |
| 4 | **Fits Goal?** | PASS | The operator's fourth command group |
| 5 | **Open Horizons?** | PASS | A later batch table replaces the time rule without changing the commands |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-004-five-checks -->

---

<!-- ANCHOR:adr-004-impl -->
### Implementation

**What changes**:
- `speaker-identity-store.swift`: the four read-only calls named above
- `speakers-review-command.swift`: the review commands, split out of `speakers-command.swift`

**How to roll back**: `git apply -R scratch/p4.patch`. The two calls only read.
<!-- /ANCHOR:adr-004-impl -->
<!-- /ANCHOR:adr-004 -->

---

<!-- ANCHOR:adr-005 -->
## ADR-005: Names and Scores in Output, Never Voice Data

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted, by the implementer for this plan |
| **Date** | 2026-12-09 |
| **Deciders** | The implementer |

---

<!-- ANCHOR:adr-005-context -->
### Context

Parent ADR-002 lets names appear on every read surface, the CLI included, and keeps vectors off all of them. The operator asked for each suggestion with "how sure each is".

### Constraints

- Parent ADR-002: names may appear in CLI output, voice prints and vectors never
<!-- /ANCHOR:adr-005-context -->

---

<!-- ANCHOR:adr-005-decision -->
### Decision

**We chose**: output carries names, person ids, labels, scores and a confidence word. It never carries an embedding, a voice print, an e-mail address or an audio path.

**How it works**: confidence is `high` at or above the automatic floor, `medium` at or above the suggest floor and `low` below it, printed with the numeric score. The floors come from the named config keys, with the defaults when the file or a key is absent.

**What would change it**: a change to parent ADR-002.
<!-- /ANCHOR:adr-005-decision -->

---

<!-- ANCHOR:adr-005-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Names, scores and a confidence word** | An agent can rank suggestions and explain them | Names leave the app, as parent ADR-002 allows | 9/10 |
| Scores only, no word | Fewer fields | An agent must know the floors to read a score | 6/10 |
| Person ids only, no names | Less personal data in output | An agent cannot tell the operator who is suggested | 3/10 |

**Why this one**: it answers "how sure each is" in plain words and stays inside parent ADR-002.
<!-- /ANCHOR:adr-005-alternatives -->

---

<!-- ANCHOR:adr-005-consequences -->
### Consequences

**What improves**:
- An agent can present a suggestion with its confidence without knowing the thresholds

**What it costs**:
- A person whose only name is an address or a phone number needs a rule in `speakers people`. Settled in T004: such a person prints `displayName: null` and `identifierOnly: true` and can still be chosen by id

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A vector or an address reaches output | H | A privacy test over every command |
<!-- /ANCHOR:adr-005-consequences -->

---

<!-- ANCHOR:adr-005-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The operator asked how sure each suggestion is |
| 2 | **Beyond Local Maxima?** | PASS | Three options |
| 3 | **Sufficient?** | PASS | One word and one score per suggestion |
| 4 | **Fits Goal?** | PASS | Inside parent ADR-002 |
| 5 | **Open Horizons?** | PASS | The floors are settings, so the words follow a change of floor |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-005-five-checks -->

---

<!-- ANCHOR:adr-005-impl -->
### Implementation

**What changes**:
- `speaker-roster.swift` and `speaker-identity-settings.swift`: the confidence word from the floors
- The privacy test in the read and review suites

**How to roll back**: `git apply -R scratch/p4.patch`.
<!-- /ANCHOR:adr-005-impl -->
<!-- /ANCHOR:adr-005 -->

---

<!-- ANCHOR:adr-006 -->
## ADR-006: The CLI Writes Through the App's Own Calls

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted, by the implementer for this plan |
| **Date** | 2026-12-09 |
| **Deciders** | The implementer |

---

<!-- ANCHOR:adr-006-context -->
### Context

The meeting view passes `AppConfig()` to `SpeakerAssignmentService` for assign, accept, reject and clear, and those four never read it. `assign` locks the label and turns the voice into teaching evidence. It refuses a reserved label and any label the name layer cannot resolve.

### Constraints

- The operator asked for the same confirm, lock and undo rules as the app
- The brief asks for `--dry-run` on every write
<!-- /ANCHOR:adr-006-context -->

---

<!-- ANCHOR:adr-006-decision -->
### Decision

**We chose**: `assign` and `rename` call `SpeakerAssignmentService.assign`, `clear` calls `clearSpeakerName`, and `accept` and `reject` call the service as the review sheet does.

**How it works**: `assign` refuses a label that already holds an applied name and says to use `rename`. `rename` refuses a label with no applied name. `clear` is the undo of `assign` and `rename`. Accept keeps the suggestion's batch, so a review undo also undoes it. Every write takes `--dry-run`, which reads the row, prints `before` and `after` and writes nothing. A write prints the `before` it replaced and the exact command that undoes it. `--person` takes a person id or an exact display name, case-insensitive, and two people with that name is an error that lists their ids. A meeting with no such label is `not_found`.

**What would change it**: the operator preferring one command that both names and renames.
<!-- /ANCHOR:adr-006-decision -->

---

<!-- ANCHOR:adr-006-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Service calls, split assign and rename, dry run and undo line** | Same rules as the app. A replacement is never silent | Two commands where one would do | 9/10 |
| One `assign` that also replaces an applied name | One command | Replaces a name without saying so | 5/10 |
| Direct store writes from the CLI | No service in the path | A second rule that drifts, as ADR-001 rejects | 2/10 |

**Why this one**: it keeps the app's rules and makes every replacement explicit.
<!-- /ANCHOR:adr-006-alternatives -->

---

<!-- ANCHOR:adr-006-consequences -->
### Consequences

**What improves**:
- An agent can show the operator the exact change and its undo before writing

**What it costs**:
- `reject` has no undo command of its own. Settled in T006: `speakers assign` to the rejected person clears the rejection and is printed as the undo when that person was on the label (ADR-013). `accept` and `reject` take `--route`, defaulting to the route of the suggestion or the label

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A dry run writes | H | A test compares the speaker rows before and after each dry run |
<!-- /ANCHOR:adr-006-consequences -->

---

<!-- ANCHOR:adr-006-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The operator's second and fourth command groups |
| 2 | **Beyond Local Maxima?** | PASS | Three options |
| 3 | **Sufficient?** | PASS | No new write path |
| 4 | **Fits Goal?** | PASS | Same confirm, lock and undo rules as the app |
| 5 | **Open Horizons?** | PASS | A rule change in the service reaches both surfaces |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-006-five-checks -->

---

<!-- ANCHOR:adr-006-impl -->
### Implementation

**What changes**:
- `speakers-command.swift`: the five label commands with `--dry-run` and the undo line

**How to roll back**: `git apply -R scratch/p4.patch`. A single write is undone with the command it printed.
<!-- /ANCHOR:adr-006-impl -->
<!-- /ANCHOR:adr-006 -->

---

<!-- ANCHOR:adr-007 -->
## ADR-007: Dry Run First, and the Boundary Text Stays the Operator's

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted, by the implementer for this plan. The boundary amendment is open for the operator |
| **Date** | 2026-12-09 |
| **Deciders** | The implementer |

---

<!-- ANCHOR:adr-007-context -->
### Context

`AGENTS.md` says a database write other than `transcriber-cli meetings update-notes` waits until Skilled Transcriber is closed and a dated backup exists. These commands write while the app runs, as the app's own menu does.

### Constraints

- Only the operator can amend the boundary in `AGENTS.md`
- The operator asked for the possibility to name speakers from the command line
<!-- /ANCHOR:adr-007-context -->

---

<!-- ANCHOR:adr-007-decision -->
### Decision

**We chose**: the skill reference for agents says to read first, run `--dry-run`, then write only on the operator's yes for that change. Until the operator answers the boundary question, the boundary in `AGENTS.md` stands as written: the agent names it when it asks for the yes, quits Skilled Transcriber and takes a dated backup first. This phase does not edit `AGENTS.md`.

**How it works**: `references/cli-capabilities.md` §5 rules 1 to 3 and 8 carry the rule, and the CLI README carries the dry-run-first sentence. The commands themselves can write while the app runs: a single store transaction and the relay of ADR-002 keep that safe at the file level and keep open views fresh. Whether agents may use that while Skilled Transcriber runs is the open question, recorded as open item 2 of `references/history-and-open-items.md` and in `spec.md` section 12.

**What would change it**: the operator's answer on the boundary. A yes for these commands removes the quit and backup step from rule 8 of the reference. A no keeps it, and the commands stay usable only with Skilled Transcriber closed.
<!-- /ANCHOR:adr-007-decision -->

---

<!-- ANCHOR:adr-007-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Dry run first, write on the operator's yes, boundary followed as written until the operator answers** | The operator sees each change before it lands, and no rule is relaxed without the operator | Naming a speaker means quitting Skilled Transcriber until the operator answers | 8/10 |
| Dry run first and write while Skilled Transcriber runs, boundary left to the operator | No quit needed | Relaxes a boundary the operator has not relaxed | 3/10 |
| Make the commands refuse every speaker write while Skilled Transcriber runs | Matches the text in code | Bakes one answer into the code before the operator gives it | 4/10 |
| Amend `AGENTS.md` in this phase | Text and commands agree | Not the implementer's call | 1/10 |

**Why this one**: it keeps the operator in control of each write and of the boundary, and the code needs no change whichever way the operator answers.
<!-- /ANCHOR:adr-007-alternatives -->

---

<!-- ANCHOR:adr-007-consequences -->
### Consequences

**What improves**:
- No speaker write lands without the operator's yes for that change, and none lands while Skilled Transcriber runs until the operator says it may

**What it costs**:
- Until the operator answers, an agent quits Skilled Transcriber and takes a dated backup before each approved write, although the commands could write while it runs. Mitigation: the question is in the report, in `spec.md` section 12 and in open item 2 of the history

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| An agent skips the dry run | H | The rule sits in the reference agents load for any `transcriber-cli` command |
<!-- /ANCHOR:adr-007-consequences -->

---

<!-- ANCHOR:adr-007-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The commands and the boundary text disagree |
| 2 | **Beyond Local Maxima?** | PASS | Three options |
| 3 | **Sufficient?** | PASS | One rule in the reference |
| 4 | **Fits Goal?** | PASS | The operator decides each write |
| 5 | **Open Horizons?** | PASS | An amended boundary needs no code change |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-007-five-checks -->

---

<!-- ANCHOR:adr-007-impl -->
### Implementation

**What changes**:
- `references/cli-capabilities.md` §5: the read-first, dry-run-first and yes-per-change rules, and rule 8 on the boundary
- `transcriber-cli/README.md`: the dry-run-first sentence
- `references/history-and-open-items.md`: open item 2, the boundary question

**How to roll back**: remove the rule lines from the two files.
<!-- /ANCHOR:adr-007-impl -->
<!-- /ANCHOR:adr-007 -->

---

<!-- ANCHOR:adr-008 -->
## ADR-008: A Write Fails When the Name Changed Since It Was Read

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted, by the implementer after the independent review |
| **Date** | 2026-12-09 |
| **Deciders** | The implementer |

---

<!-- ANCHOR:adr-008-context -->
### Context

The independent review (slice A, finding 1, raised as P0) found that a write was three steps: read the label, check the refusal rules, write. A name set in the open app between the read and the write could be replaced, removed or brought back without the command knowing. The window is milliseconds wide, but the rule for this library is that an operator edit is never lost silently.

### Constraints

- ADR-002: no lock and no refusal while the app runs
- The check must run inside the same transaction as the write, or another process can still slip between them
<!-- /ANCHOR:adr-008-context -->

---

<!-- ANCHOR:adr-008-decision -->
### Decision

**We chose**: compare and set. The command passes what it read about the label, a `SpeakerNameExpectation` holding the applied person or none, and the store fails with `SpeakerAssignmentError.changedMeanwhile` inside the writing transaction when the applied person on the label is no longer that one.

**How it works**: `confirmSpeaker` and `clearSpeakerName` in `speaker-identity-store.swift` take an optional expectation and check it in their own transaction (`requireAppliedPerson`). `SpeakerAssignmentService.assign`, `accept` and `clear` pass it through. `speakers assign`, `rename`, `clear` and `accept` pass what they read, and the command maps the error to `invalid_input` with the fix "Run `transcriber-cli speakers show <id>` to see the current name, then decide again". The app's own callers pass no expectation, so the app behaves as before. `speakers reject` and the review batch decisions pass none either: a rejection records what the operator said about one person, and a batch accept goes through the service's own suggestion check.

**What would change it**: the app starting to need the same guard, or an operator report of a review accept that replaced a name set in the app.
<!-- /ANCHOR:adr-008-decision -->

---

<!-- ANCHOR:adr-008-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Expectation checked inside the writing transaction** | No lost edit, no lock, the app's callers unchanged | One optional parameter on two store calls and three service calls | 9/10 |
| Re-read just before the write | Smaller change | Narrows the window but does not close it | 3/10 |
| Leave it, the window is milliseconds | No change | An operator edit can be lost silently | 2/10 |

**Why this one**: it is the only option that closes the window.
<!-- /ANCHOR:adr-008-alternatives -->

---

<!-- ANCHOR:adr-008-consequences -->
### Consequences

**What improves**:
- A name set in the open app is never replaced, removed or brought back silently by `assign`, `rename`, `clear` or `accept`

**What it costs**:
- A write that lost the race fails and asks the agent to read again. Mitigation: nothing is written, and the fix text says what to run

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A check on the wrong route lets a change through | M | The check reads the applied person on any route of the label, and the test covers all three directions |
<!-- /ANCHOR:adr-008-consequences -->

---

<!-- ANCHOR:adr-008-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | Review slice A finding 1, checked against the code |
| 2 | **Beyond Local Maxima?** | PASS | Three options |
| 3 | **Sufficient?** | PASS | Test `changedMeanwhileIsRefused` covers replace, remove and bring back |
| 4 | **Fits Goal?** | PASS | Safe while the app runs |
| 5 | **Open Horizons?** | PASS | Any later writer can pass an expectation |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-008-five-checks -->

---

<!-- ANCHOR:adr-008-impl -->
### Implementation

**What changes**:
- `transcriber-core/speaker-identity-store.swift`: `SpeakerNameExpectation` and the check in `confirmSpeaker` and `clearSpeakerName`
- `transcriber-core/speaker-assignment-service.swift`: `changedMeanwhile` and the `expecting` parameter
- `transcriber-cli/speakers-command.swift`: the expectation passed and the error mapped

**Proof**: test "a name another writer set after the read is never replaced, removed or brought back" in `speaker-cli-write-tests.swift`, written with the fix. Mutants `cas-assign`, `cas-clear` and `cas-store` were each caught (`scratch/runs.txt`).

**How to roll back**: `git apply -R scratch/p4.patch`.
<!-- /ANCHOR:adr-008-impl -->
<!-- /ANCHOR:adr-008 -->

---

<!-- ANCHOR:adr-009 -->
## ADR-009: A Dry Run Skips the Schema Upgrade

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted, by the implementer after the independent review |
| **Date** | 2026-12-09 |
| **Deciders** | The implementer |

---

<!-- ANCHOR:adr-009-context -->
### Context

Every store command of the CLI runs `migrationWarnings` before it reads, and that upgrades an older schema in place. The review (slice A, finding 4) found that `--dry-run` did the same, so a dry run could write to the database.

### Constraints

- A dry run writes nothing (REQ-007)
<!-- /ANCHOR:adr-009-context -->

---

<!-- ANCHOR:adr-009-decision -->
### Decision

**We chose**: `SpeakerCLI.migrationPolicy(dryRun:)` returns a step that does nothing for a dry run and `migrationWarnings` for a real run. Every speaker write command and `review run` take their migration step from it.

**What would change it**: a schema so old that the read of a dry run cannot run without the upgrade. The dry run would then fail with the store error instead of upgrading.
<!-- /ANCHOR:adr-009-decision -->

---

<!-- ANCHOR:adr-009-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **No upgrade on a dry run** | A dry run never writes | A dry run against an old schema may fail to read | 9/10 |
| Upgrade on a dry run and say so | Always reads | A dry run writes | 2/10 |

**Why this one**: a dry run that writes breaks the rule agents rely on before asking the operator.
<!-- /ANCHOR:adr-009-alternatives -->

---

<!-- ANCHOR:adr-009-consequences -->
### Consequences

**What improves**:
- `--dry-run` writes nothing, the schema included

**What it costs**:
- None measured. The fork's own database is already on the current schema

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A dry run on an old schema fails | L | The real run upgrades as before |
<!-- /ANCHOR:adr-009-consequences -->

---

<!-- ANCHOR:adr-009-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | Review slice A finding 4 |
| 2 | **Beyond Local Maxima?** | PASS | Two options |
| 3 | **Sufficient?** | PASS | One function used by every dry run |
| 4 | **Fits Goal?** | PASS | REQ-007 |
| 5 | **Open Horizons?** | PASS | A later write command takes the same policy |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-009-five-checks -->

---

<!-- ANCHOR:adr-009-impl -->
### Implementation

**What changes**:
- `transcriber-cli/speakers-command.swift` and `speakers-review-command.swift`: `migrationPolicy(dryRun:)` and its callers

**Proof**: test "a dry run skips the schema upgrade and a real run makes it", written with the fix. Mutant `migrate-dry-run` was caught.

**How to roll back**: `git apply -R scratch/p4.patch`.
<!-- /ANCHOR:adr-009-impl -->
<!-- /ANCHOR:adr-009 -->

---

<!-- ANCHOR:adr-010 -->
## ADR-010: Exit Code 130 Always Means No Row Was Kept

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted, by the implementer after the independent review |
| **Date** | 2026-12-09 |
| **Deciders** | The implementer |

---

<!-- ANCHOR:adr-010-context -->
### Context

`review run` cancels its task on SIGINT, and the service removes the rows of its batch when it sees the cancel. The review (slice B, finding 2) found the window after the service's last check: an interrupt that landed there left the rows in place while the command still exited 130.

### Constraints

- ADR-003: SIGINT removes the rows of the run
<!-- /ANCHOR:adr-010-context -->

---

<!-- ANCHOR:adr-010-decision -->
### Decision

**We chose**: the command settles every interrupted run itself. `SpeakerCLI.settleInterruptedRun` removes the batch when the command saw an interrupt and the service's report is not cancelled, and reports the run as cancelled. When that removal fails it throws `database_error` whose fix names `transcriber-cli speakers review undo <batch>`.

**What would change it**: a service that checks for a cancel after its last write. The settlement would then never find rows, and could go.
<!-- /ANCHOR:adr-010-decision -->

---

<!-- ANCHOR:adr-010-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Settle in the command** | 130 has one meaning. The service, moved app code, stays unchanged | The decision lives outside the service | 8/10 |
| Change the service to check once more after its loop | One place | Changes moved app code and its tests | 5/10 |
| Exit 130 and keep the rows | No change | 130 means two things | 2/10 |

**Why this one**: it closes the gap without touching code the app shares.
<!-- /ANCHOR:adr-010-alternatives -->

---

<!-- ANCHOR:adr-010-consequences -->
### Consequences

**What improves**:
- After exit 130 the batch has no rows, whenever the interrupt landed

**What it costs**:
- A failed removal ends the command with `database_error` and the undo command to run

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| The removal fails | L | The error names the undo command |
<!-- /ANCHOR:adr-010-consequences -->

---

<!-- ANCHOR:adr-010-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | Review slice B finding 2 |
| 2 | **Beyond Local Maxima?** | PASS | Three options |
| 3 | **Sufficient?** | PASS | One function, tested directly |
| 4 | **Fits Goal?** | PASS | REQ-013 |
| 5 | **Open Horizons?** | PASS | Survives a later service fix |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-010-five-checks -->

---

<!-- ANCHOR:adr-010-impl -->
### Implementation

**What changes**:
- `transcriber-cli/speakers-review-command.swift`: `settleInterruptedRun` and its call after the run

**Proof**: the first mutant, `interrupt-undo`, survived, because the branch it removed sits in a race window the service closes first in the test. The decision then moved into `settleInterruptedRun`, the test "an interrupt that the service did not see is settled by removing the rows, and a failed removal names the undo command" calls it directly, and mutant `interrupt-undo2` was caught (`/private/tmp/transcriber-cli/logs/mutant-interrupt-undo2.log`). The test "an interrupt that arrives after the last meeting still removes every row" raises the signal in-process with `kill(getpid(), SIGINT)`.

**How to roll back**: `git apply -R scratch/p4.patch`.
<!-- /ANCHOR:adr-010-impl -->
<!-- /ANCHOR:adr-010 -->

---

<!-- ANCHOR:adr-011 -->
## ADR-011: The Diarizer Wrapper Refuses a Download It Was Not Allowed

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted, by the implementer after the independent review |
| **Date** | 2026-12-09 |
| **Deciders** | The implementer |

---

<!-- ANCHOR:adr-011-context -->
### Context

ADR-003 kept the download behind `--allow-download`, but only the command checked the flag. The review (slice C, finding 5) found that the public wrapper `NativeRecordingDiarizer` would fetch the model for any caller, because the coordinator's default loader downloads when the cache is absent.

### Constraints

- No network fetch the operator did not ask for
<!-- /ANCHOR:adr-011-context -->

---

<!-- ANCHOR:adr-011-decision -->
### Decision

**We chose**: `NativeRecordingDiarizer.makeDiarize(allowDownload:)`. The diarize function it returns throws `modelNotCached` before it loads anything unless the download was allowed or the cache is complete. The command passes its flag.

**What would change it**: a later caller that must download without asking, which would then pass `allowDownload: true` on purpose.
<!-- /ANCHOR:adr-011-decision -->

---

<!-- ANCHOR:adr-011-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Consent in the wrapper** | No caller can download by accident | One parameter | 9/10 |
| Consent in the command only | Smaller | Any other caller of a public type can download | 4/10 |

**Why this one**: the wrapper is public, so the guard belongs to it.
<!-- /ANCHOR:adr-011-alternatives -->

---

<!-- ANCHOR:adr-011-consequences -->
### Consequences

**What improves**:
- No caller of the wrapper starts a download without saying so

**What it costs**:
- None

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| The cache check is wrong | M | It is the app's own `DiarizerModelCacheState.resolve()` |
<!-- /ANCHOR:adr-011-consequences -->

---

<!-- ANCHOR:adr-011-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | Review slice C finding 5 |
| 2 | **Beyond Local Maxima?** | PASS | Two options |
| 3 | **Sufficient?** | PASS | One check before the load |
| 4 | **Fits Goal?** | PASS | REQ-015 |
| 5 | **Open Horizons?** | PASS | Any caller states its consent |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-011-five-checks -->

---

<!-- ANCHOR:adr-011-impl -->
### Implementation

**What changes**:
- `native-app/native-recording-diarizer.swift`: `makeDiarize(allowDownload:cacheComplete:)`
- `transcriber-cli/speakers-review-command.swift`: passes the flag

**Proof**: test "the speaker model is never fetched unless the caller allowed it" in `speaker-cross-process-tests.swift`. Mutant `diarizer-consent` was caught.

**How to roll back**: `git apply -R scratch/p4.patch`.
<!-- /ANCHOR:adr-011-impl -->
<!-- /ANCHOR:adr-011 -->

---

<!-- ANCHOR:adr-012 -->
## ADR-012: The Relay Ends With Its Owner

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted, by the implementer after the independent review |
| **Date** | 2026-12-09 |
| **Deciders** | The implementer |

---

<!-- ANCHOR:adr-012-context -->
### Context

The review (slice C, finding 3) found that a `SpeakerNameChangeRelay` dropped without `stop()` kept its distributed observer, and that the controller replaced its relay without stopping the old one. Two relays would post the in-process notice twice for one write.

### Constraints

- ADR-002: one relay per running app
<!-- /ANCHOR:adr-012-context -->

---

<!-- ANCHOR:adr-012-decision -->
### Decision

**We chose**: the relay removes its observer in `deinit` as well as in `stop()`, and `controller.swift` stops the old relay before it makes a new one and when it shuts down.

**What would change it**: a relay that must outlive its owner, which none does today.
<!-- /ANCHOR:adr-012-decision -->

---

<!-- ANCHOR:adr-012-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Remove on deinit, stop before replace** | No orphan observer in either path | Two small hunks | 9/10 |
| Stop before replace only | One hunk | A dropped relay still listens | 5/10 |

**Why this one**: it covers both ways a relay can be lost.
<!-- /ANCHOR:adr-012-alternatives -->

---

<!-- ANCHOR:adr-012-consequences -->
### Consequences

**What improves**:
- One write gives one reload in the app

**What it costs**:
- None

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A relay is stopped while the app still needs it | L | The controller makes the new one right after |
<!-- /ANCHOR:adr-012-consequences -->

---

<!-- ANCHOR:adr-012-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | Review slice C finding 3 |
| 2 | **Beyond Local Maxima?** | PASS | Two options |
| 3 | **Sufficient?** | PASS | Both paths covered by a test |
| 4 | **Fits Goal?** | PASS | REQ-011 |
| 5 | **Open Horizons?** | PASS | Holds for any owner |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-012-five-checks -->

---

<!-- ANCHOR:adr-012-impl -->
### Implementation

**What changes**:
- `native-app/speaker-name-change-relay.swift`: `deinit`
- `native-app/controller.swift`: stop before replace and on shutdown

**Proof**: tests "a relay that is dropped without a stop stops listening" and "a stopped relay passes nothing on while a running one still does", the second rewritten after the review with a running control relay on the same bus instead of a 700 ms sleep. Mutants `relay-deinit` and `relay-stop2` were caught.

**How to roll back**: `git apply -R scratch/p4.patch`.
<!-- /ANCHOR:adr-012-impl -->
<!-- /ANCHOR:adr-012 -->

---

<!-- ANCHOR:adr-013 -->
## ADR-013: An Undo Line Is Printed Only When It Undoes

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted, by the implementer after the independent review |
| **Date** | 2026-12-09 |
| **Deciders** | The implementer |

---

<!-- ANCHOR:adr-013-context -->
### Context

ADR-006 has every write print the command that undoes it. The review found two undo lines that did not: `reject` printed `speakers assign` even when the rejected person was not on the label (slice A, finding 2), where that command names a label the operator never named or is refused, and `clear` printed `speakers assign` without `--route` (slice A, finding 3), so a name on a route other than the default came back on the wrong one.

### Constraints

- An agent keeps the printed undo in the chat and may run it later
<!-- /ANCHOR:adr-013-context -->

---

<!-- ANCHOR:adr-013-decision -->
### Decision

**We chose**: `reject` prints `speakers assign ... --person <id>` as its undo only when the rejected person was the name on the label, and no undo otherwise. `clear` prints `speakers assign ... --route <route>` with the route the name was on.

**What would change it**: a `speakers unreject` command, which would give every rejection an undo of its own.
<!-- /ANCHOR:adr-013-decision -->

---

<!-- ANCHOR:adr-013-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Undo only when it is one, with the route** | Every printed line puts the label back | A rejection of someone not on the label has no printed undo | 8/10 |
| A new `unreject` command | Every write has an undo | A new write path in this phase | 5/10 |
| Keep the old lines | No change | A printed undo that names the wrong state | 1/10 |

**Why this one**: a wrong undo is worse than none, and the reference says how to clear a rejection by hand.
<!-- /ANCHOR:adr-013-alternatives -->

---

<!-- ANCHOR:adr-013-consequences -->
### Consequences

**What improves**:
- Every printed undo restores the label it came from

**What it costs**:
- A rejection of someone not on the label prints no undo. Mitigation: `references/cli-capabilities.md` §5 rule 7

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| An agent expects an undo on every write | L | The payload's `undo` is null and the reference says why |
<!-- /ANCHOR:adr-013-consequences -->

---

<!-- ANCHOR:adr-013-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | Review slice A findings 2 and 3 |
| 2 | **Beyond Local Maxima?** | PASS | Three options |
| 3 | **Sufficient?** | PASS | Two lines of the write function |
| 4 | **Fits Goal?** | PASS | ADR-006, the undo of each write |
| 5 | **Open Horizons?** | PASS | An `unreject` command can still be added |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-013-five-checks -->

---

<!-- ANCHOR:adr-013-impl -->
### Implementation

**What changes**:
- `transcriber-cli/speakers-command.swift`: the undo of `reject` and of `clear`

**Proof**: tests "rejecting someone who is not on the label prints no undo, rejecting the shown name prints one" and "the undo of a clear names the route the name was on". Mutants `reject-undo` and `clear-undo-route` were caught.

**How to roll back**: `git apply -R scratch/p4.patch`.
<!-- /ANCHOR:adr-013-impl -->
<!-- /ANCHOR:adr-013 -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | Check all past meetings and assign people. | Not stated. | None | REQ-005, REQ-012, US-001 in spec.md |
| Q002 | Upgrade the command line so speakers can be named from it. | Given after hearing that the CLI cannot name speakers. | None | REQ-001, REQ-005, T005, T006 |
| Q003 | The docs of this work live in a new phase, phase 4 of speaker identification. | Not stated. | None | 004-cli-speaker-assignment |
| Q004 | All four command groups: read people and speakers, name a speaker, review older meetings and decide a review by accepting, rejecting or undoing it. | Not stated. | None | REQ-002, REQ-003, REQ-005, REQ-012, REQ-016, T005, T006, T008 |
| Q005 | Run the independent review on OpenScale, `pi --model openscale/deepseek/deepseek-v4.1-flash --thinking max`, not on the brief's `opencode-go/deepseek-v4.1-flash`. | Not stated in the relay. | The brief's review route in REQ-021 | REQ-021, T011, scratch/review-triage.md |
| Q006 | DeepSeek is used for code work only, never to read meeting content. | The Skilled Transcriber skill says meeting content and names never go to an outside service. | None | plan.md |
| Q007 | The first speaker names go in through the CLI, proposed by an agent and confirmed by the operator one by one. | Not stated. | None | tasks.md |
| Q008 | The speaker commands gain a way to create a new person, which became --create and speakers remove-person. | Not stated. | None | scratch/loop/convergence.md |
<!-- /ANCHOR:operator-decisions -->

---

## Brief Requirements

The orchestrator's brief of 2026-12-09 adds these requirements. They are not operator answers.

| Requirement | Carried by |
|-------------|------------|
| Every write command has `--dry-run` | REQ-007 |
| Output follows the existing JSON envelope | REQ-002, REQ-003 |
| `transcriber-cli spec` lists every new command with usage and examples | REQ-017 |
| For the review: a progress line on stderr, a SIGINT cancel that removes the rows of the run and a meeting limit | REQ-012, REQ-013, REQ-014 |
| One rule for the app and the CLI | REQ-001 |
| A safe rule for a running app, proved by a test | REQ-010, REQ-011 |

---

<!-- ANCHOR:operator-answers-verbatim -->
## Appendix: Verbatim Operator Answers

Each appendix item uses the same id as its operator decision. The answers reached this packet through the orchestrator's brief of 2026-12-09. The questions and the options offered were not recorded in the brief, so only the answers are kept.

### Q001

Answer:
```text
Check all past meetings and assign people
```

### Q002

Context: given after hearing the CLI cannot name speakers.

Answer:
```text
Upgrade command line so we have the possibility
```

### Q003

Answer, as given in the brief:
```text
docs in this new phase P4
```

### Q004

Answer, as given in the brief:
```text
all four command groups: (1) people and speakers, read: list the people, and per meeting its speaker labels with the confirmed name, suggestions and how sure each is; (2) name a speaker, write: assign, rename or clear a person on one label in one meeting, with the same confirm, lock and undo rules as the app; (3) review older meetings: run the older-meetings pass from the CLI, listening again to kept recordings and printing suggestions from stored voices, naming nothing; (4) accept or reject one suggestion or all of a review, and undo a review, as the app's sheet does
```

### Q005

Context: during the build, a peer session first asked for the OpenScale route. The implementer kept the brief's route, because that request did not come from the operator, and recorded the question. The orchestrating session then relayed the operator's change, and the review ran on OpenScale. The operator's own words were not relayed, so only the route as relayed is kept.

Answer, as relayed by the orchestrating session:
```text
pi --model openscale/deepseek/deepseek-v4.1-flash --thinking max
```

### Q006
<!-- source: claude:4f3cb37d-6792-43db-9db8-c4088f251047:toolu_011DXhudQtDvc4QnxTdtotmW:0 -->

Question:
```text
You asked for DeepSeek through vibe or opencode-go in parallel. The Skilled Transcriber skill's AGENTS.md says meeting content and names 'never go into a request to an outside service' (only Skilled Transcriber's own summary call is exempt). Six Opus medium readers are already proposing speaker names, Claude only. Where should DeepSeek go?
```

Options:
```text
Code work only (Recommended)
Also for meeting reading
```

Answer:
```text
Code work only (Recommended)
```

### Q007
<!-- source: claude:4f3cb37d-6792-43db-9db8-c4088f251047:toolu_01LGNVbFWHxR5WN52JcYsqDq:0 -->

Question:
```text
The People page is empty because no speaker has been named yet. It only lists voices, and a voice is stored when someone names a speaker. 'Review older meetings' also has nothing to match against until a few people are named. How do you want the first names in?
```

Options:
```text
Agent proposes, you confirm (Recommended)
Same, but with Skilled Transcriber closed
I'll name them in the app
```

Answer:
```text
Agent proposes, you confirm (Recommended)
```

### Q008
<!-- source: claude:4f3cb37d-6792-43db-9db8-c4088f251047:toolu_01Wqo6YwTqsQRg6h8axUQgDH:0 -->

Question:
```text
Yes, the speaker commands are installed (the build from before the review loop), and they did the 4 names. Two gaps blocked the rest: the commands cannot create a new person (one colleague's name), and they cannot name speakers in imported meetings whose labels are already names (a team name, Nov 10). Add these to the speaker command work now?
```

Options:
```text
Create people (Recommended)
Imported meeting labels
```

Answer:
```text
Create people (Recommended)
```

<!-- /ANCHOR:operator-answers-verbatim -->

---
