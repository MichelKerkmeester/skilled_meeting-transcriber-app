---
title: "local-skilled-transcriber: Manual Testing Playbook"
description: "Routing and verification scenarios for the Skilled Transcriber sk-code surface: intent routing, TRANSCRIBER detection and the mode checks."
trigger_phrases:
  - "local-skilled-transcriber manual testing"
  - "transcriber surface routing playbook"
importance_tier: "normal"
contextType: "general"
version: 1.0.0.0
---

# local-skilled-transcriber: Manual Testing Playbook

This playbook checks that the Skilled Transcriber surface routes, detects and verifies as designed. It holds three scenarios: two routing checks and one verification check.

<!-- MANUAL_PLAYBOOK_RESULT_PERSISTENCE_CONTRACT -->
A scenario run is complete only after its `PASS`, `FAIL` or `SKIP` outcome and reason are saved under `local-skills/local-skilled-transcriber/benchmark/reports/<YYYY-MM-DD>--<subject>--<variant>/` in a `verdicts.csv` file with the header `scenario_id,verdict,reason,evidence`.

---

## 1. OVERVIEW

### Purpose

Exercise the machine-readable routing map, the `TRANSCRIBER` surface detection and the local mode's document and changelog checks.

### Scenarios

| ID | Category | Intent | File |
| --- | --- | --- | --- |
| MU-001 | routing | IMPLEMENTATION | [routing/MU-001-workspace-surface-routing.md](./routing/MU-001-workspace-surface-routing.md) |
| MU-002 | routing | DEBUGGING | [routing/MU-002-advisor-route.md](./routing/MU-002-advisor-route.md) |
| MU-003 | verification | VERIFICATION | [verification/MU-003-mode-checks.md](./verification/MU-003-mode-checks.md) |

---

## 2. GLOBAL PRECONDITIONS

1. The repository checkout is the Skilled Transcriber source tree.
2. For a wired run, the Skilled checkout exists and the operator has approved the shared symlink and trusted root.
3. No scenario reads `meeting-notes/`, `local-settings.json`, `config.json` or the operator library.
4. No scenario installs, relaunches or drives the installed app.

---

## 3. GLOBAL EVIDENCE REQUIREMENTS

- The scenario id, verdict and one-line reason for every scenario.
- The exact command and its output for the routing probe.
- The paths that resolved and the paths that did not.
- Nothing from the operator's meeting library.

---

## 4. DETERMINISTIC COMMAND NOTATION

- All paths are relative to the repository root or the skill root as named.
- An unwired probe is recorded as `NOT RUN` with the command and reason.
- A run folder uses the `<YYYY-MM-DD>--<subject>--<variant>` grammar.
- No scenario invents a run or copies a transcript.
