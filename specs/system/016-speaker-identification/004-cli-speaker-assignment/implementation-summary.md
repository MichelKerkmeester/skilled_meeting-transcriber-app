---
title: "Implementation Summary"
description: "transcriber-cli now has 13 speakers commands that list people and labels, name or clear one label, review older meetings and decide a review, through the app's own services moved to TranscriberCore. Whole gate 1472 tests passed, build ok, patch rebuilt; eleven acceptance rows stay unmet."
trigger_phrases:
  - "cli speaker assignment implementation summary"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/016-speaker-identification/004-cli-speaker-assignment"
    last_updated_at: "2026-12-10T15:28:18Z"
    last_updated_by: "generate-context"
    recent_action: "Loop patch merged into main tree with the dictionary loop; end steps recorded"
    next_safe_action: "Run the commit chain rebuild from 02883c7 after the operator go-ahead"
    packet_purpose: "Purpose: An agent can list the people and the speaker labels of a meeting, name or clear one label, run the older meetings review and accept or reject its suggestions from `transcriber-cli`, under the same rules as the app and safely while the app runs."
    blockers: []
    key_files:
      - "scratch/p4.patch"
      - "scratch/p4.files"
      - "scratch/p4.msg"
      - "scratch/runs.txt"
      - "scratch/review-triage.md"
    session_dedup:
      fingerprint: "sha256:e79af9dccb1b7de515fe289904817993bc0d2eb992592ad273e106799f3df691"
      session_id: "scaffold-004-cli-speaker-assignment"
      parent_session_id: null
    session_ref:
      runtime: "claude"
      sessionId: "71283804-784e-44b8-aa38-7af3b7cd352c"
      workspace: "~/MEGA/Development/AI Systems/AI Systems/Skilled Transcriber Meeting Transcriptions"
      savedAt: "2026-12-10T15:28:18Z"
      locatorKind: "transcript_path"
      version: 1
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 3 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Status** | Build complete, not closeable: eleven acceptance rows stay unmet |
| **Spec Folder** | 004-cli-speaker-assignment |
| **Completed** | Build, gate, review fixes and patch on 2026-12-09. Not committed, waiting for the operator |
| **Level** | 3 |
| **Patch** | `scratch/p4.patch`, 122 paths in `scratch/p4.files`: 42 added, 78 modified, 2 deleted. Commit message in `scratch/p4.msg` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

You can now ask an agent to name the speakers of past meetings from the command line. `transcriber-cli speakers` reads the people and the speaker labels of a meeting with the suggestions and how sure each is, names, renames or clears one label, accepts or rejects a suggestion, runs the older meetings review over kept recordings and decides or undoes a whole review. The commands run the same code as the app's label menu and review sheet, so a name set from the command line locks the label and teaches the voice exactly as a name set in the app does.

### Phase 4: cli-speaker-assignment

| Group | Commands | What they do |
|-------|----------|--------------|
| Read | `speakers people`, `speakers show <meeting-id>` | People with their confirmed voice samples. Per meeting: each label with its route, line count, applied name, source, lock, suggestions with score and `high`, `medium` or `low`, and rejected people |
| Name one label | `speakers assign`, `rename`, `clear`, `accept`, `reject` | One label of one meeting. Each takes `--dry-run`, prints `before` and `after` and the command that undoes it |
| Review older meetings | `speakers review run` | Listens again to kept recordings and stores suggestions as one batch. Names nothing. One progress line per meeting on stderr, Ctrl-C removes the rows of the run, `--limit`, `--dry-run`, `--allow-download` |
| Decide a review | `speakers review list`, `show`, `accept`, `reject`, `undo` | Reads a review back from the store by its batch id and decides or removes it |

No command prints a voice print, a vector, an address or an audio path. A person whose only name is an address or a number prints with no name and `identifierOnly: true`.

Under the commands:

- **One rule.** `SpeakerAssignmentService`, `SpeakerBackfillService`, `SpeakerPrint` and the transcript label reader moved from the app target to `TranscriberCore`, public, with a small `SpeakerIdentitySettings` in place of the app's whole config. The app keeps compiling through two initializers in `speaker-core-bridge.swift`.
- **A running app stays true.** Each write is one store transaction that waits up to 5 s for a lock, then posts `com.skilled.transcriber.speakerNamesChanged`. A relay in the app turns it into the notice the meeting view and the People page already reload on.
- **No silent overwrite.** `assign`, `rename`, `clear` and `accept` carry what they read about the label, and the write fails inside its own transaction when a name set in the app changed it meanwhile (ADR-008).
- **No download by accident.** The diarizer wrapper refuses to fetch the speaker model unless `--allow-download` was given (ADR-011).

### Files Changed

`S` is `transcriber-app/native/sources`, `T` is `transcriber-app/native/tests/transcriber-tests`. The exact list is `scratch/p4.files`.

| File | Action | Purpose |
|------|--------|---------|
| `S/transcriber-core/speaker-assignment-service.swift`, `speaker-backfill-service.swift` | Moved from `S/native-app/` | The two services, public, with `settings()` in place of `config()`, plus the `expecting` parameter and `changedMeanwhile` |
| `S/transcriber-core/speaker-print.swift`, `speaker-identity-settings.swift`, `speaker-roster.swift` | Added | `SpeakerPrint`, the settings value and its loader of named keys, the read model of `speakers show` |
| `S/transcriber-core/speaker-identity-store.swift`, `speaker-name-layer.swift` | Modified | Four read-only calls, the cross-process post, `SpeakerNameExpectation`. `transcriptLabels` and `transcriptLabelCounts` |
| `S/native-app/speaker-core-bridge.swift`, `speaker-name-change-relay.swift`, `native-recording-diarizer.swift` | Added | Initializers over `AppConfig`, the relay, the public diarizer wrapper |
| `S/native-app/controller.swift`, `speaker-identity-capture.swift`, `speaker-print-accumulator.swift` | Modified | Relay start and stop. Delegation to the core label reader. `SpeakerPrint` moved out |
| `S/transcriber-cli/speakers-command.swift`, `speakers-review-command.swift` | Added | The 13 commands |
| `S/transcriber-cli/cli.swift`, `S/transcriber-cli/README.md` | Modified | Registration, 13 `spec` entries, the README rows and the dry-run-first rule |
| `T/speaker-roster-tests.swift`, `speaker-cli-read-tests.swift`, `speaker-cli-write-tests.swift`, `speaker-cli-review-tests.swift`, `speaker-cross-process-tests.swift`, `speaker-cli-support.swift` | Added | Six suites and their fixture |
| `T/cli-tests.swift` | Modified | The `spec` test names the 13 commands |
| `scripts/fork.sh` | Modified | The six suites in `TEST_FILTERS` |
| `transcriber-app/fork/README.md`, `features.tsv`, `markers.json`, `conversion/fork-delta.txt` | Modified | Feature row `cli-speaker-assignment`, marker `speakers review: meeting `, delta lines |
| `transcriber-app/feature-catalog/command-line/speakers-*.md` and `transcriber-app/manual-testing-playbook/command-line/speakers-*.md` | Added | 13 catalog entries and 13 playbook scenarios |
| `transcriber-app/feature-catalog/feature-catalog.md`, `transcriber-app/manual-testing-playbook/manual-testing-playbook.md` | Modified | The new entries and scenarios in the root indexes |
| 60 other files under `transcriber-app/feature-catalog/` | Modified | 55 in line anchor numbers only, five speaker entries also in the moved source paths |
| `references/cli-capabilities.md`, `references/improving-meetings.md`, `references/history-and-open-items.md` | Modified | The commands and rules for agents, the procedure for past meetings, a dated line and open item 2 |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

Skilled Transcriber ran the whole time (pid 63143) and was never quit, started or replaced. Every Swift step ran under `nice -n 19` through `/private/tmp/transcriber-cli/bin/gate.sh`.

1. **Baseline.** Whole gate 1422 tests in 114 suites passed, `names.sh` `baseline names: 1547 missing: 0`.
2. **Move first.** The services moved to core with every existing speaker suite green: filter `Speaker|People|Dictionary`, 568 tests in 89 suites passed.
3. **Tests first, per suite.** Each planned suite failed before its code, as a build failure naming the missing type (t004 to t008 in `scratch/runs.txt`), then passed.
4. **Mutants.** 44 one-line mutants ran, each reverted by the script after its run. 43 were caught at once. `interrupt-undo` survived, the decision moved into a testable function and `interrupt-undo2` was caught.
5. **Independent review.** DeepSeek V4.1 Flash at max thinking through `pi` on OpenScale, read-only tools, three slices. Every finding was checked against the code (`scratch/review-triage.md`) and six fixes followed, each written with its test and proven by a mutant.
6. **Final checks.** Whole gate, names, build, checkers, patch rebuild (Verification below).

No command was run against the operator's real library or config. The tests use temporary stores. The staged binary was asked only for `spec`, `--help` and a database path that does not exist. Nothing was installed.

### Deviations From the Plan

- **The review route.** The brief named `opencode-go/deepseek-v4.1-flash`. During the build a peer session asked for OpenScale; the implementer kept the brief's route because that request did not come from the operator, and recorded the question. The operator then changed the route to OpenScale, `pi --model openscale/deepseek/deepseek-v4.1-flash --thinking max`, relayed by the orchestrating session, and the review ran there. The question is closed (decision record Q005). Slices B and C hit "The model is temporarily at capacity" once each and were rerun one at a time.
- **Two files moved between targets.** `speaker-assignment-service.swift` and `speaker-backfill-service.swift` left `native-app/` for `transcriber-core/`. `p4.files` lists them as two deletions and two additions, and the patch records them as renames at 85% similarity.
- **Shape changes.** The review commands live in their own file, `speakers-review-command.swift`. The store gained four read calls, not two. The store reads got their own suite, `SpeakerReviewStoreReadTests`, so there are six new suites, not five. The `spec` test is the extended `TranscriberCLITests`, not a test in `SpeakerCLIReadTests`. The triage is `scratch/review-triage.md`, not `scratch/review.md`. No `scratch/gate.txt` was written; the logs under `/private/tmp/transcriber-cli/logs/` stand in for it.
- **Design changes after the review**, each a new decision record: compare and set on a write (ADR-008), no schema upgrade on a dry run (ADR-009), exit 130 always means no row was kept (ADR-010), the diarizer wrapper refuses a download it was not allowed (ADR-011), the relay ends with its owner (ADR-012), an undo line only when it undoes and with the route for `clear` (ADR-013).
- **Test-first and mutants, as they really ran.** The six review fixes were written together with their tests, so those tests have no failing run: a mutant that undoes each fix, caught by the test, stands in for it (`cas-assign`, `cas-clear`, `cas-store`, `reject-undo`, `clear-undo-route`, `migrate-dry-run`, `interrupt-undo2`, `model-order`, `dry-note`, `relay-deinit`, `relay-stop2`, `diarizer-consent`, `notice-order`). The `commandsParse` tests of the write and review suites were written after the commands and have neither a failing run nor a mutant. The `spec` test extension has no failing run and is proven by the mutant `spec-undo-entry`. The SIGINT cancel path of the live process is held by in-process `kill(getpid(), SIGINT)` tests, but a mutant that removes `task.cancel()` was not run, because it would hang the run by design. Not every behavior test got a mutant: 18 have none (acceptance row AC-020).
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Move the two speaker services to `TranscriberCore` (ADR-001) | The CLI cannot call an internal app type, and a copy would drift from the app's rules |
| Write while the app runs and relay a distributed notice (ADR-002) | The store already serializes writes, and the relay makes open views reload |
| Run the review in the CLI and name nothing (ADR-003) | The operator asked for suggestions only, and the wrapper keeps the coordinator internal |
| Read review batches back from the store, with a time rule for rejections (ADR-004) | No schema change. Its cost is limit 1 below |
| Follow the `AGENTS.md` boundary until the operator answers (ADR-007) | Only the operator can amend it. Agents dry-run first, write on a yes and, until then, quit Skilled Transcriber and take a dated backup first |
| Compare and set on a write (ADR-008) | The review found that a name set in the app between read and write could be lost silently |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Baseline gate | `Test run with 1422 tests in 114 suites passed after 32.576 seconds`, `gate exit=0 seconds=74` |
| Whole gate after the phase | `/private/tmp/transcriber-cli/logs/gate-p4-final.log`: `Test run with 1472 tests in 120 suites passed after 31.855 seconds.` and `gate exit=0 seconds=79`. All six new suites passed in it |
| Baseline names | `baseline names: 1547 missing: 0 new: 216`, rerun on the final log by the closing session |
| Build | `bash scripts/fork.sh build` exit 0, `/private/tmp/transcriber-cli/logs/build-p4.log`: `ok    .../stage/Skilled Transcriber.app: signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata`. Staged in the build cache, not installed. The staged binary lists the 13 `speakers` commands in `transcriber-cli spec`, and `speakers --help` works |
| Convention check | `files=891 skipped=12 violations=0`, rerun by the closing session |
| Playbook checker | `scenarios=254 entries=254 violations=0`, rerun by the closing session |
| Catalog checker | `entries=254 anchors=660 violations=1`: `features.tsv: fork feature not named: agent-terminal`, left by the Agent terminal phase in the same tree, not by this phase |
| `bash -n` and shellcheck on `scripts/fork.sh` | exit 0 and exit 0, rerun by the closing session |
| Em dashes | none in an added line of `scratch/p4.patch` |
| Patch rebuild | In a scratch clone at 02883c7, the Agent terminal phase 2 patch, then `p4.patch`: 0 differing files, and the clone's modified set equalled the union of both file lists, 143 paths. The clone was removed. `git apply -R --check scratch/p4.patch` in the working tree exits 0 |
| Review cost | Not measured. A real review is one pass over each kept recording at the app's own diarization speed |
| Acceptance criteria | 17 of 28 `Met`, 11 `Unmet` (`acceptance-criteria.md` section 3) |
<!-- /ANCHOR:verification -->

---

## Name Speakers in Past Meetings: Your Commands

Installing the build is your step. Quit Skilled Transcriber first, then:

```bash
bash scripts/fork.sh install
```

Until you answer the boundary question (limit 5 below), every write follows `AGENTS.md`: quit Skilled Transcriber and take a dated backup before it. With Skilled Transcriber closed:

```bash
sqlite3 "$HOME/Library/Application Support/Skilled Transcriber/transcriber.db" ".backup '$HOME/Library/Application Support/Skilled Transcriber/transcriber-backup-$(date +%F).db'"
```

The rollback is in `references/data-model.md`: quit Skilled Transcriber, copy the backup over `transcriber.db` and remove `transcriber.db-wal` and `transcriber.db-shm` beside it. The reads below write nothing and can run at any time. `<meeting-id>`, `<batch-id>` and `<person-id>` come from the output before them, and "Ada Example" stands for a real name.

Read first:

```bash
transcriber-cli speakers people
transcriber-cli speakers people --query "Ada Example"
transcriber-cli speakers show <meeting-id>
```

Review older meetings, dry run first, then the real run:

```bash
transcriber-cli speakers review run --dry-run
transcriber-cli speakers review run --limit 10
transcriber-cli speakers review list
transcriber-cli speakers review show <batch-id>
```

Decide the whole review, dry run first:

```bash
transcriber-cli speakers review accept <batch-id> --dry-run
transcriber-cli speakers review accept <batch-id>
```

See what an undo would remove before you run it. It also removes rejections made on the batch's labels since it began, yours included (limit 1), and it has no undo of its own:

```bash
transcriber-cli speakers review undo <batch-id> --dry-run
transcriber-cli speakers review undo <batch-id>
```

Name one label, dry run first:

```bash
transcriber-cli speakers assign <meeting-id> --label "Speaker 1" --person <person-id> --dry-run
transcriber-cli speakers assign <meeting-id> --label "Speaker 1" --person <person-id>
```

Keep the `undo` line each write prints. `speakers rename` takes the same arguments as `assign`. `speakers clear` takes `--label` and `--dry-run` with no `--person`, and `speakers accept` and `reject` take `--label`, an optional `--person` and `--dry-run`. `review run` needs voice memory on and the speaker model on this Mac; with the model missing it stops and names `--allow-download`, a download that carries no meeting content.

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **`review undo` also removes your later rejections on the same labels.** A rejection row has no batch id, so undo removes every rejection made on the batch's labels since the batch began, including one you made later in the app or with `speakers reject`. That only lets the matcher propose that person there again, and no name is written. `--dry-run` lists them first (`removedRejections`). A batch id on rejection rows would remove the rule; it is a schema change and an open question for you.
2. **The roster is read on several connections.** `before` and `after` can disagree if a person is renamed in the app during one command. Display only.
3. **`review accept` does not announce partial progress.** When a row of the batch fails, the rows applied before it are written but the running app is not told, so an open view shows them only after its next reload. The change was tried and reverted, because no test could force a store error in the middle of the loop.
4. **A cancelled report still lists reviewed meetings** in the service type, moved app code left unchanged. The CLI builds its own cancelled payload, which lists none.
5. **The `AGENTS.md` boundary and these commands disagree.** `AGENTS.md` says a database write other than `meetings update-notes` waits until Skilled Transcriber is closed and a dated backup exists. These commands can write while the app runs, as the app's own menu does. Whether that boundary changes is your call. Until you answer, `references/cli-capabilities.md` §5 rule 8 tells an agent to follow the boundary as written.
6. **Observed CLI issue, existing, for you to decide on.** In the staged binary, a `CLIError` raised inside a subcommand other than `captures` printed `Error: databaseUnavailable(...)` and exited 1, instead of the JSON failure envelope and the documented exit codes. `meetings get` and `dictations get` do the same, so it is existing behavior of the CLI's async driver (the comment at `cli.swift:375` names it), not introduced here. The code defines the codes 3, 4, 5 and 6 and the docs name them, so a failing `speakers` command does not exit with the code its docs promise. This is why acceptance rows AC-003, AC-004, AC-009 and AC-016 stay unmet.
7. **Not every guard covers every write.** `speakers reject` and the review batch commands carry no name expectation (ADR-008). `clear` as the undo of `assign` over a label that held a suggestion was not tested. The relay was not watched in the running app, which was never restarted on this build.
8. **The review cost is not measured.**
<!-- /ANCHOR:limitations -->

---
