---
id: MU-002
category: routing
title: "Advisor route for Skilled Transcriber prompts"
description: "Confirms advisor_recommend returns sk-code-skilled-transcriber for a Skilled Transcriber Swift prompt when the private link is wired and trusted."
expected_surface: TRANSCRIBER
expected_intent: DEBUGGING
expected_resources:
  - references/debugging.md
  - assets/checklists/skilled-transcriber-debugging-checklist.md
  - references/workflow-debug.md
version: 1.0.0.0
---

# MU-002: Advisor route for Skilled Transcriber prompts

This scenario checks the advisor route once the operator approves the shared Skilled symlink and trusted root. It records the command that proves the mode is discovered.

---

## 1. OVERVIEW

The mode lives in the project repository and reaches the advisor through one gitignored symlink in the Skilled skills root and a trusted root in the shell profile. Before that wiring, the scenario is `SKIP` or `NOT RUN`.

---

## 2. SCENARIO CONTRACT

- Objective: confirm `advisor_recommend` returns `sk-code-skilled-transcriber` for a Skilled Transcriber Swift prompt and resolves the `DEBUGGING` resource set.
- Prompt: `debug the failing Skilled Transcriber gate in the app`.
- Expected signals: `sk-code-skilled-transcriber` appears in the recommendations. The three `expected_resources` paths exist under the skill root.
- Pass and fail: PASS when the advisor names the skill and the paths resolve. FAIL when the advisor misses it after wiring. SKIP when the wiring is not approved yet.

---

## 3. TEST EXECUTION

1. Confirm the shared symlink `Skilled/.skilled/skills/local-sk-code-skilled-transcriber` resolves to this folder. The scanner follows only links whose name starts with `local-`.
2. Confirm `SPECKIT_PRIVATE_SKILL_ROOTS` contains this repository's `sk-code--skilled-transcriber` folder.
3. Run `node <Skilled>/.skilled/bin/skill-advisor.cjs advisor_recommend --json '{"prompt":"debug the failing Skilled Transcriber gate in the app"}' --format json`.
4. Record the recommendation list and the wiring state.

---

## 4. SOURCE METADATA

- `SKILL.md` section 2b: `RESOURCE_MAP["DEBUGGING"]`.
- `graph-metadata.json`: `domains` and `intent_signals`.
