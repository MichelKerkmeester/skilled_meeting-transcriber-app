---
id: LS-001
category: setup
title: "Build a local skill"
description: "Confirms the scaffolder and the check work from an empty start."
expected_intent: SETUP
expected_resources:
  - references/setup-workflow.md
  - references/local-skill-contract.md
version: 1.0.0.0
---

# LS-001: Build a local skill

Confirms the scaffolder and the check work from an empty start.

---

## 1. OVERVIEW

The unit tests cover each refusal. This scenario covers the full path a person takes.

---

## 2. SCENARIO CONTRACT

- Objective: a filled local skill passes the check and git shows no new file.
- Prompt: `Set up my local skill. Use the invented names I give you.`
- Pass and fail: PASS when the check exits 0 and `git status --short` lists nothing. FAIL otherwise.

---

## 3. TEST EXECUTION

1. Clone the repository into an empty folder.
2. Give the prompt with two invented people and one invented folder.
3. Run `python3 -I sk-setup--skilled-transcriber/scripts/check_local_skill.py --db PATH` on an invented library.
4. Run `git status --short`.

---

## 4. SOURCE METADATA

- `references/local-skill-contract.md`.
- `scripts/check_local_skill.py`.
