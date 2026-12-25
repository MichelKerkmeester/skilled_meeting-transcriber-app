---
id: LS-001
category: setup
title: "LS-001 -- Build a local skill"
description: "Confirms the scaffolder and the check work from an empty start."
expected_intent: SETUP
expected_resources:
  - references/setup-workflow.md
  - references/local-skill-contract.md
version: 1.1.0.0
---

# LS-001 -- Build a local skill

Confirms the scaffolder and the check work from an empty start.

---

## 1. OVERVIEW

The unit tests cover each refusal. This scenario covers the full path a person takes.

---

## 2. SCENARIO CONTRACT

- Objective: a filled local skill passes the check and git shows no new file
- Real user request: `Teach the agent my team and my folders.`
- Prompt: `Set up my local skill. Use the invented names I give you.`
- Expected execution process: The agent reads the library first, interviews you once, runs the scaffolder, fills the files and runs the check.
- Expected signals: the check exits 0 without a `FAIL` line, no `{{` placeholder is left and `git status --short` lists nothing.
- Desired user-visible outcome: a local skill with only the facts you gave, and a list of what is still unknown.
- Pass/fail: PASS if the check exits 0 and `git status --short` lists nothing. FAIL if the check fails, a placeholder is left, git lists a file or a fact was invented.

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `Set up my local skill. Use the invented names I give you.`

### Commands

1. Clone the repository into an empty folder.
2. Give the prompt with two invented people and one invented folder.
3. Run `python3 -I sk-setup--skilled-transcriber/scripts/check_local_skill.py --db PATH` on an invented library.
4. Run `git status --short`.

### Expected

The check exits 0 without a `FAIL` line, no `{{` placeholder is left and `git status --short` lists nothing.

### Evidence

The exact prompt, the files the session read, the exit status of each command and the reply. Nothing from a real library.

### Pass / Fail

- **Pass**: the check exits 0 and `git status --short` lists nothing.
- **Fail**: the check fails, a placeholder is left, git lists a file or a fact was invented.

### Failure Triage

1. Read each `FAIL` line of the check. It names the file.
2. When git lists the folder, check that `.gitignore` still names `sk-local--skilled-transcriber/`.

### Skip

Record `SKIP` when no separate clone is available and name that missing environment in the reason line.

---

## 4. SOURCE FILES

### Playbook Sources

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the run rules |

### Implementation And Test Anchors

| File | Role |
|---|---|
| `references/setup-workflow.md` | The interview and the build |
| `references/local-skill-contract.md` | What belongs in a local skill and how it loads |
| `scripts/init_local_skill.py` | The scaffolder |
| `scripts/check_local_skill.py` | The check of a local skill |

---

## 5. SOURCE METADATA

- Group: Setup
- Playbook ID: LS-001
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `setup/build-a-local-skill.md`
