---
id: MU-002
category: routing
title: "MU-002 -- Advisor route for Skilled Transcriber prompts"
description: "Confirms the exact DEBUGGING resource route and separate advisor discovery for a Skilled Transcriber prompt."
expected_surface: TRANSCRIBER
expected_intent: DEBUGGING
expected_resources:
  - references/debugging.md
  - assets/checklists/skilled-transcriber-debugging-checklist.md
  - references/workflow-debug.md
version: 1.1.0.0
---

# MU-002 -- Advisor route for Skilled Transcriber prompts

This scenario checks the local resource route with an executable probe. It checks advisor discovery separately once the operator approves the shared Skilled symlink and trusted root.

---

## 1. OVERVIEW

The advisor check reaches the mode through one gitignored symlink in the Skilled skills root and a trusted root in the shell profile. The local resource probe runs without that wiring.

---

## 2. SCENARIO CONTRACT

- Objective: confirm the exact `DEBUGGING` resource route and separate advisor discovery
- Real user request: `Why does the gate fail?`
- Prompt: `debug the failing Skilled Transcriber gate in the app`
- Expected execution process: `select_resources_for_request` picks `DEBUGGING` and resolves its resources. The advisor separately scans the linked skill and names the skill.
- Expected signals: the resource probe returns `DEBUGGING` and exactly the three `expected_resources` paths. Every path exists under the skill root. `sk-code-skilled-transcriber` appears in the recommendations.
- Desired user-visible outcome: the app's code rules are selected and suggested for an app problem.
- Pass/fail: PASS if the local route matches exactly and the advisor names the skill. FAIL for a wrong intent, a missing or extra resource, a missing path or an advisor miss after the wiring is in place.

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `debug the failing Skilled Transcriber gate in the app`

### Commands

1. Confirm the shared symlink `Skilled/.skilled/skills/local-sk-code-skilled-transcriber` resolves to this folder. The scanner follows only links whose name starts with `local-`.
2. Confirm `SPECKIT_PRIVATE_SKILL_ROOTS` contains this repository's `sk-code--skilled-transcriber` folder.
3. Run `python3 sk-code--skilled-transcriber/scripts/probe-resource-route.py "debug the failing Skilled Transcriber gate in the app"`. Require `DEBUGGING` and exactly the three `expected_resources`. Resolve every path under `sk-code--skilled-transcriber/`.
4. Run `node <Skilled>/.skilled/bin/skill-advisor.cjs advisor_recommend --json '{"prompt":"debug the failing Skilled Transcriber gate in the app"}' --format json` as the separate discovery check. Record the recommendation list and the wiring state.
5. Capture the resource-probe output, the recommendation output and the wiring state in `<verdicts.csv>` with the header `scenario_id,verdict,reason,evidence` as recorder input.
6. Invoke the recorder with the root persistence command and this input.

### Expected

The resource probe returns `DEBUGGING` and exactly the three `expected_resources` paths. Every path exists under the skill root. `sk-code-skilled-transcriber` appears in the recommendations. The recorder writes `results.csv`, `README.md` and `source.md`.

### Evidence

The scenario id, the verdict, a one-line reason and the output of each command. Keep the local probe separate from the discovery output. Keep the recorder input and the three recorded files. Nothing from the operator's meeting library.

### Pass / Fail

- **Pass**: `select_resources_for_request` returns `DEBUGGING` and exactly the three `expected_resources`, and the advisor names the skill.
- **Fail**: the intent differs, a resource is missing or extra, a path is missing, or the advisor misses the skill after the wiring is in place.

### Failure Triage

1. For a wrong local route, compare `INTENT_SIGNALS` and `RESOURCE_MAP` in `ROUTER.md` with the probe output.
2. For an advisor miss, check the link and the trusted root first. Without both the scanner never sees the skill.
3. Compare `domains` and `intent_signals` in `graph-metadata.json` with the words in the prompt.

### Skip

Record `SKIP` for the scenario only when a named missing link or trusted root prevents the advisor discovery check. Keep the local resource-probe output in the evidence and name the missing part in the reason line.

---

## 4. SOURCE FILES

### Playbook Sources

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the run rules |

### Implementation And Test Anchors

| File | Role |
|---|---|
| `ROUTER.md` | `RESOURCE_MAP["DEBUGGING"]` |
| `graph-metadata.json` | `domains` and `intent_signals` |
| `scripts/probe-resource-route.py` | Executable resource-selection probe |

---

## 5. SOURCE METADATA

- Group: Routing
- Playbook ID: MU-002
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `routing/advisor-route.md`
