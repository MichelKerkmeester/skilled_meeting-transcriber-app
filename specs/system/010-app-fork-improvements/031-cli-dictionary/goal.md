---
title: "Goal: Phase 31: cli-dictionary"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "cli dictionary goal"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/031-cli-dictionary"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "fixa-lane"
    recent_action: "Closed in the fixA lane on 2026-12-18"
    next_safe_action: "Operator: in-app scenario, boundary decisions, commit go-ahead"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "plan-031-cli-dictionary"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
# Goal: Phase 31: cli-dictionary

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Give agents `transcriber-cli dictionary` commands to list, search, change, import, export and try the Skilled Transcriber dictionary without ever losing an operator edit to a running app.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | The browser, the transcript line rule and a reporting matcher move to `TranscriberCore`, so the screen and the CLI share one rule |
| D2 | A write replaces only `custom_words`, with a dated backup, compare and swap, an atomic write with mode 0600 and a decode check. The app reloads on `com.skilled.transcriber.dictionaryChanged`, and the CLI verifies after the write and retries once |
| D3 | Eight subcommands. Every write takes `--dry-run`. A threshold outside 70 to 95 is refused, not clamped |
| D4 | The agent reference asks for `--dry-run`, then a write only on the operator's yes. The `AGENTS.md` boundary text is the operator's to amend |

<!-- /ANCHOR:directive -->

---


<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] `swift test --filter 'DictionaryCLIReadTests|DictionaryCLIWriteTests|DictionaryConfigFileTests|DictionaryApplyReportTests|DictionaryExternalChangeTests'` exits 0, and the relay mutant fails a test. Evidence: `scratch/gate.txt:15`, mutant `relay-apply` at `scratch/runs.txt:34` (the start-line mutant ran in the fixA lane on 2026-12-18 and failed exactly `startBuildsTheDictionaryRelay`, log recorded in the fixA lane summary)
- [x] The whole gate exits 0 with the baseline count plus the new tests, `names.sh` prints `missing: 0` and `bash scripts/fork.sh build` ends with its `ok` line. Evidence: `scratch/gate.txt:15`, `scratch/gate.txt:17`, `/private/tmp/transcriber-cli/logs/p31-build.log:2428`
- [x] `TranscriberCLI.specPayload()` lists the eight `dictionary` commands with usage and examples. Evidence: `scratch/runs.txt:86`
- [ ] `scratch/p31.patch` rebuilds the tree in a scratch clone with 0 differing files. Superseded in the fixA lane on 2026-12-18 by ADR-005 in `decision-record.md`: 014-fork-model-switch deleted the patch folder on purpose and made the tree the source (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38-40`), so no checkpoint patch of this phase can be produced or applied anymore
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
| Packet docs | Done | Written 2026-12-09 from `scratch/state.md` and `scratch/cli-surface.md`, validated with `--strict` |
| Start commit | Done | `02883c7` on `main`, with the uncommitted phase 2 and P4 in the tree (`scratch/baseline.txt`) |
| Baseline (T001) | Done | P4's final whole gate: 1472 tests in 120 suites passed, `names.sh` 0 of 1547 missing, 216 new (`scratch/baseline.txt`) |
| Code | Done | Stage 1 (T003 to T005) built in core. Stage 2a built the relay (T006) and `list`, `show` and `apply`. Stage 2b built `add`, `edit`, `remove`, `import`, `export` and the eight `spec` entries (T007 to T010). Red then green runs in `scratch/runs.txt` |
| Mutants (T011) | Done | 19 + 19 + 18 + 12 = 68 caught, 0 survived, each of the 63 new tests on a caught line (`scratch/runs.txt:117`) |
| Review (T012) | Done | 20 findings decided, fixes red first, `Test run with 193 tests in 16 suites passed` (`scratch/review.md:56`) |
| Bookkeeping (T013) | Done | Five suites in `TEST_FILTERS`, feature row, marker, delta lines, fork README row, history line, 8 catalog entries and 8 playbook scenarios |
| Gate and build (T014) | Done | `Test run with 1535 tests in 125 suites passed`, `gate exit=0`, `baseline names: 1547 missing: 0 new: 284` (`scratch/gate.txt:15`). Build `ok ... Shortcuts metadata`, `build exit=0`. Nothing installed |
| Patch (T015) | In Progress | Verify not met as written. Files exist and the clone is gone. Proof against P4's end state: `files=107 identical=106 differ=1` (`scratch/runs.txt:121`) |
| Closure (T016) | Done | 15 of 18 criteria `Met`. AC-005, AC-011 and AC-018 `Unmet`, each with its proposed fix in `acceptance-criteria.md`. `validate.sh --strict` printed `RESULT: PASSED` on this packet and on the 010 parent |
| Loop finished and merged into main tree | done | final gate 1578 passed, patch proved, merged gate 1741 passed |

### Deviations and findings

| Item | Note |
|------|------|
| CLI target imports the app target | `scratch/state.md` reads as if the CLI cannot import app internals. It imports `TranscriberApp` already and only internal symbols are out of reach. The design holds, and ADR-001 records why the logic moves anyway |
| Exit codes of the refusals | Decided: `config_changed` exits 7 and `config_overwritten` exits 8, so exit 6 stays `database_error` alone. Open question 1 of `spec.md` |
| Backup name per minute | Decided: the stamp carries seconds and a counter, and the backup is created exclusively, so two writes never collide. Open question 2 of `spec.md` |
| Relay read path | `ConfigStore.loadForReading()` falls back to the default list and can rewrite the file during a legacy key migration. Decided: the relay reads only `custom_words` with `DictionaryConfigFile.readBack` and applies nothing on a failed read. Open question 3 of `spec.md` |
| Relay start line | `tasks.md` T006 and AC-005 prove the relay with its start line removed, but that line sits in `TranscriberController.start()`, which no test can call. The relay's apply disabled is the mutant that stands for it; see `scratch/state.md`, stage 2a |
| Gate wait narrowed | `gate.sh` waited for any Swift build on the Mac. It now waits only for runs on the shared `transcriber-fork/spm` cache, the brief's one-step-at-a-time rule (`scratch/state.md:168`) |
| Patch base | The patch was built against P4's end state (`02883c7`, the phase 2 patch, the P4 patch), not the bare start commit. 106 of 107 files match. The differing one is the `agent-terminal` marker line of `markers.json`, another phase's (`scratch/runs.txt:121`) |
| Review routes | The review ran on cli-pi `opencode-go`, cli-pi OpenScale and Vibe on the operator's relayed instruction (`scratch/review.md:3`) |
| CLI driver exit codes | The built binary exits 1 with a plain `Error:` line for every refusal, upstream commands too. Only `captures` goes through `exit(withError:)` (`cli.swift:382-399`). The codes hold in process. Proposed fix: route every subcommand through the `captures` path (AC-011) |
| Open items | The `AGENTS.md` boundary (ADR-004) and the matcher's empty replacement (review C1) are open items 3 and 4 of `references/history-and-open-items.md` |
<!-- /ANCHOR:log -->
