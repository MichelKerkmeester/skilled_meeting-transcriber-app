---
title: "Goal: Phase 4: cli-speaker-assignment"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "cli speaker assignment goal"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/016-speaker-identification/004-cli-speaker-assignment"
    last_updated_at: "2026-12-09T19:00:00Z"
    last_updated_by: "phase-4-close-docs"
    recent_action: "Logged the finished build, its proof and the questions left for the operator"
    next_safe_action: "Operator answers the boundary and rejection batch id questions, then the commit go-ahead"
    blockers: []
    key_files:
      - "scratch/state.md"
      - "scratch/cli-surface.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-004-cli-speaker-assignment"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
# Goal: Phase 4: cli-speaker-assignment

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Let `transcriber-cli` read, name and review the speakers of past meetings under the same rules as the app, safely while the app runs.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | The two speaker services live once, in `TranscriberCore`. The app and the CLI both call them |
| D2 | No lock and no refusal while the app runs. Every CLI write posts `com.skilled.transcriber.speakerNamesChanged`, and the app relays it to its views |
| D3 | The review runs in the CLI process, names nothing and downloads the model only with `--allow-download` |
| D4 | Review batches are read back from the store. Undo also removes rejections on the batch's labels made since the batch began |
| D5 | Output may carry names, ids, labels, scores and a confidence word. Never a vector, a voice print, an e-mail address or an audio path |
| D6 | Writes go through the app's own service calls. Every write takes `--dry-run` and prints its undo |
| D7 | Agents run `--dry-run` first and write only on the operator's yes. The `AGENTS.md` boundary is the operator's to amend |

<!-- /ANCHOR:directive -->

---


<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `/private/tmp/transcriber-cli/bin/gate.sh <log> "SpeakerRosterTests|SpeakerCLIReadTests|SpeakerCLIWriteTests|SpeakerCLIReviewTests|SpeakerCrossProcessTests"` prints `gate exit=0`
- [ ] The whole gate prints `gate exit=0`, `names.sh` prints `missing: 0` and `bash scripts/fork.sh build` ends with its `ok` line
- [ ] `rg -c 'name: "speakers ' transcriber-app/native/sources/transcriber-cli/cli.swift` prints 13
- [ ] `scratch/p4.patch` rebuilds the tree in a scratch clone with 0 differing files
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is VOLATILE. It is not part of the directive, it is not copied
into the objective, and it is expected to grow. Progress, evidence, deviations
and findings belong here.

### Progress

| Item | State | Evidence |
|------|-------|----------|
| T001 baseline | Done | `Test run with 1422 tests in 114 suites passed after 32.576 seconds`, `gate exit=0`, `names.sh` `baseline names: 1547 missing: 0 new: 151` |
| Packet docs | Done | Written 2026-12-09 from `scratch/state.md` and `scratch/cli-surface.md`, closed after the build |
| T003 to T008 build | Done | Five suites failed first, then passed. `scratch/runs.txt` |
| T009 to T015 verification | Done | Whole gate `Test run with 1472 tests in 120 suites passed after 31.855 seconds`, `gate exit=0 seconds=79`. `baseline names: 1547 missing: 0 new: 216`. Build `ok` line. Patch rebuilt with 0 differing files |
| T016 to T021 review fixes | Done | Six fixes, each with a test and a caught mutant |
| Acceptance | Not closeable | 17 of 28 rows `Met`, 11 `Unmet`, `acceptance-criteria.md` section 3 |
| Loop patch merged into main tree | done | merged gate 1741 passed, build ok, end steps in scratch/loop/convergence.md |

### Deviations and findings

| Item | Note |
|------|------|
| Route of `accept` and `reject` | Settled in T006: both take `--route`, defaulting to the route of the suggestion or the label |
| Undo of a single `reject` | Settled: no command of its own. `assign` to that person is printed as the undo only when that person was on the label (ADR-013) |
| `speakers people` and identifier names | Settled in T004: `displayName: null`, `identifierOnly: true` |
| Review route | Settled: OpenScale, by the operator's change of the brief's `opencode-go` route (decision record Q005) |
| `AGENTS.md` boundary | Open for the operator. Until answered, agents follow it as written: quit Skilled Transcriber and take a dated backup before a write (D7, ADR-007) |
| Rejection batch id | Open for the operator: a batch id on rejection rows would remove the undo time rule of D4 |
| CLI exit codes | Existing issue observed in the staged binary: a `CLIError` in a subcommand other than `captures` exits 1 without the JSON envelope |
<!-- /ANCHOR:log -->
