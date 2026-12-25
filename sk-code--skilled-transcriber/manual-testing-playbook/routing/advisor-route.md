---
id: MU-002
category: routing
title: "MU-002 -- Advisor route for Skilled Transcriber prompts"
description: "Confirms advisor_recommend returns sk-code-skilled-transcriber for a Skilled Transcriber Swift prompt when the private link is wired and trusted."
expected_surface: TRANSCRIBER
expected_intent: DEBUGGING
expected_resources:
  - references/debugging.md
  - assets/checklists/skilled-transcriber-debugging-checklist.md
  - references/workflow-debug.md
version: 1.1.0.0
---

# MU-002 -- Advisor route for Skilled Transcriber prompts

This scenario checks the advisor route once the operator approves the shared Skilled symlink and trusted root. It records the command that proves the mode is discovered.

---

## 1. OVERVIEW

The mode lives in the project repository and reaches the advisor through one gitignored symlink in the Skilled skills root and a trusted root in the shell profile. Without that wiring the scenario cannot run.

---

## 2. SCENARIO CONTRACT

- Objective: confirm `advisor_recommend` returns `sk-code-skilled-transcriber` for a Skilled Transcriber Swift prompt and resolves the `DEBUGGING` resource set
- Real user request: `Why does the gate fail?`
- Prompt: `debug the failing Skilled Transcriber gate in the app`
- Expected execution process: The advisor scans the linked skill, matches the prompt with its domains and names the skill.
- Expected signals: `sk-code-skilled-transcriber` appears in the recommendations. The three `expected_resources` paths exist under the skill root.
- Desired user-visible outcome: the app's code rules are suggested for an app problem.
- Pass/fail: PASS if the advisor names the skill and the paths resolve. FAIL if the advisor misses the skill after the wiring is in place, or a path is missing.

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `debug the failing Skilled Transcriber gate in the app`

### Commands

1. Confirm the shared symlink `Skilled/.skilled/skills/local-sk-code-skilled-transcriber` resolves to this folder. The scanner follows only links whose name starts with `local-`.
2. Confirm `SPECKIT_PRIVATE_SKILL_ROOTS` contains this repository's `sk-code--skilled-transcriber` folder.
3. Run `node <Skilled>/.skilled/bin/skill-advisor.cjs advisor_recommend --json '{"prompt":"debug the failing Skilled Transcriber gate in the app"}' --format json`.
4. Record the recommendation list and the wiring state.

### Expected

`sk-code-skilled-transcriber` appears in the recommendations. The three `expected_resources` paths exist under the skill root.

### Evidence

The scenario id, the verdict, a one-line reason and the output of each command. Nothing from the operator's meeting library.

### Pass / Fail

- **Pass**: the advisor names the skill and the paths resolve.
- **Fail**: the advisor misses the skill after the wiring is in place, or a path is missing.

### Failure Triage

1. Check the link and the trusted root first. Without both the scanner never sees the skill.
2. Compare `domains` and `intent_signals` in `graph-metadata.json` with the words in the prompt.

### Skip

Record `SKIP` when the link or the trusted root is missing. Name the missing part in the reason line.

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

---

## 5. SOURCE METADATA

- Group: Routing
- Playbook ID: MU-002
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `routing/advisor-route.md`
