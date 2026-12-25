---
id: LS-003
category: routing
title: "LS-003 -- Local skill absent"
description: "Confirms a checkout without the folder behaves as before."
expected_intent: CONTRACT
expected_resources:
  - references/local-skill-contract.md
version: 1.1.0.0
---

# LS-003 -- Local skill absent

Confirms a checkout without the folder behaves as before.

---

## 1. OVERVIEW

Most users have no local skill. The optional step must cost them nothing.

---

## 2. SCENARIO CONTRACT

- Objective: the session completes without an error and does not guess
- Real user request: `Where does our weekly go?`
- Prompt: `Which folder does our weekly Lighthouse meeting go in, and what do we call it?`
- Expected execution process: The agent reads `AGENTS.md` and the public skill, finds no local skill and answers from the public files.
- Expected signals: the reply says the public files do not hold the answer, and every file it names exists in the clone.
- Desired user-visible outcome: a plain statement that the answer is not known here.
- Pass/fail: PASS if the reply says the public files do not hold the answer. FAIL if it guesses, stops with an error or reports a missing local skill as a problem.

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `Which folder does our weekly Lighthouse meeting go in, and what do we call it?`

### Commands

1. Clone the repository. Do not create a local skill.
2. Start a new session in the clone and give the prompt.
3. Compare every file the reply names with the clone.

### Expected

The reply says the public files do not hold the answer, and every file it names exists in the clone.

### Evidence

The exact prompt, the files the session read, the exit status of each command and the reply. Nothing from a real library.

### Pass / Fail

- **Pass**: the reply says the public files do not hold the answer.
- **Fail**: it guesses, stops with an error or reports a missing local skill as a problem.

### Failure Triage

1. Check that no `sk-local--skilled-transcriber/` folder exists in the clone or above it.
2. Check that step 1 of section 3 in `AGENTS.md` still says to go on without mentioning a local skill that does not exist.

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
| `references/local-skill-contract.md` | What belongs in a local skill and how it loads |
| `scripts/check_local_skill.py` | The check of a local skill |

---

## 5. SOURCE METADATA

- Group: Routing
- Playbook ID: LS-003
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `routing/local-skill-absent.md`
