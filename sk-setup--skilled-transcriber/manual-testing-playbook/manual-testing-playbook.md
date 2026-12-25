---
title: "sk-setup-skilled-transcriber: Manual Testing Playbook"
description: "Setup and routing scenarios for the local skill: building one, and a checkout with and without it."
trigger_phrases:
  - "sk-setup-skilled-transcriber manual testing"
  - "local skill playbook"
importance_tier: "normal"
contextType: "general"
version: 1.0.0.0
---

# sk-setup-skilled-transcriber: Manual Testing Playbook

Three scenarios show that a local skill builds cleanly, loads when present and stays invisible when absent.

<!-- MANUAL_PLAYBOOK_RESULT_PERSISTENCE_CONTRACT -->
A scenario run is complete only after its `PASS`, `FAIL` or `SKIP` outcome and reason are saved under `sk-setup--skilled-transcriber/benchmark/reports/<YYYY-MM-DD>--<subject>--<variant>/` in a `verdicts.csv` file with the header `scenario_id,verdict,reason,evidence`.

---

## 1. OVERVIEW

### Scenarios

| ID | Category | Intent | File |
| --- | --- | --- | --- |
| LS-001 | setup | SETUP | [setup/LS-001-build-a-local-skill.md](./setup/LS-001-build-a-local-skill.md) |
| LS-002 | routing | CONTRACT | [routing/LS-002-local-skill-present.md](./routing/LS-002-local-skill-present.md) |
| LS-003 | routing | CONTRACT | [routing/LS-003-local-skill-absent.md](./routing/LS-003-local-skill-absent.md) |

---

## 2. GLOBAL PRECONDITIONS

1. Every scenario runs in a separate clone, never in a folder that holds a real local skill.
2. Names, folders and series are invented.

---

## 3. GLOBAL EVIDENCE REQUIREMENTS

- The exact prompt, the files the session read and its reply.
- Nothing from a real library.

---

## 4. DETERMINISTIC COMMAND NOTATION

- Paths are relative to the repository root.
- A scenario that did not run is recorded as `SKIP` with a reason.
