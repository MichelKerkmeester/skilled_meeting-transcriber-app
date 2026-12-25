---
title: "sk-code-skilled-transcriber: Manual Testing Playbook"
description: "Routing and verification scenarios for the Skilled Transcriber sk-code surface: intent routing, TRANSCRIBER detection and the mode checks."
trigger_phrases:
  - "sk-code-skilled-transcriber manual testing"
  - "transcriber surface routing playbook"
importance_tier: "normal"
contextType: "general"
version: 1.1.0.0
---

# sk-code-skilled-transcriber: Manual Testing Playbook

This playbook checks that the Skilled Transcriber surface routes, detects and verifies as designed. It holds three scenarios: two routing checks and one verification check.

<!-- MANUAL_PLAYBOOK_RESULT_PERSISTENCE_CONTRACT -->
A scenario run is complete only after its `PASS`, `FAIL` or `SKIP` outcome and reason are saved by the recorder. Keep `scenario_id,verdict,reason,evidence` CSV only as recorder input, not as a hand-written run-folder output. Run from the repository root:

```bash
node <Skilled>/.skilled/skills/sk-doc/sk-create-manual-testing-playbook/scripts/record-playbook-run.cjs --playbook sk-code--skilled-transcriber/manual-testing-playbook --results <verdicts.csv> --label manual-testing-playbook--<variant> --executor "<runtime and model>"
```

The recorder is the sole run-folder writer. It validates the input verdict CSV and writes `results.csv`, `README.md` and `source.md`.

---

## 1. OVERVIEW

### Purpose

Exercise the machine-readable routing map, the `TRANSCRIBER` surface detection and the local mode's document and changelog checks.

### Scenarios

| ID | Category | Intent | File |
| --- | --- | --- | --- |
| MU-001 | routing | IMPLEMENTATION | [routing/workspace-surface-routing.md](./routing/workspace-surface-routing.md) |
| MU-002 | routing | DEBUGGING | [routing/advisor-route.md](./routing/advisor-route.md) |
| MU-003 | verification | VERIFICATION | [verification/mode-checks.md](./verification/mode-checks.md) |

---

## 2. GLOBAL PRECONDITIONS

1. The repository checkout is the Skilled Transcriber source tree.
2. For a wired run, the Skilled checkout exists and the operator has approved the shared symlink and trusted root.
3. No scenario reads `meeting-notes/`, `local-settings.json`, `config.json` or the operator library.
4. No scenario installs, relaunches or drives the installed app.

---

## 3. GLOBAL EVIDENCE REQUIREMENTS

- The scenario id, verdict and one-line reason for every scenario.
- The exact command and its output for every probe.
- The paths that resolved and the paths that did not.
- The recorder input CSV, the recorder output and the three files it wrote.
- Nothing from the operator's meeting library.

---

## 4. DETERMINISTIC COMMAND NOTATION

- All paths are relative to the repository root or the skill root as named.
- An unwired probe is recorded as `SKIP` with the command and the missing wiring or fixture.
- A run folder uses the `<YYYY-MM-DD>--manual-testing-playbook--<variant>` grammar.
- No scenario invents a run or copies a transcript.
