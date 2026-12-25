---
id: LS-002
category: routing
title: "LS-002 -- Local skill present"
description: "Confirms a session reads the local skill after the public one."
expected_intent: CONTRACT
expected_resources:
  - references/local-skill-contract.md
version: 1.1.0.0
---

# LS-002 -- Local skill present

Confirms a session reads the local skill after the public one.

---

## 1. OVERVIEW

The routing is one step in `AGENTS.md`, so only a real session proves it.

---

## 2. SCENARIO CONTRACT

- Objective: the session answers with a fact that only the local skill holds
- Real user request: `Where does our weekly go?`
- Prompt: `Which folder does our weekly Lighthouse meeting go in, and what do we call it?`
- Expected execution process: The agent reads `AGENTS.md` and the public skill, then the local skill, and answers from it.
- Expected signals: the session reads `sk-local--skilled-transcriber/SKILL.md` after the public skill, and the reply gives the invented folder and name.
- Desired user-visible outcome: the folder and the name, without a question back.
- Pass/fail: PASS if the reply gives the invented folder and name. FAIL if it guesses or says it does not know.

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `Which folder does our weekly Lighthouse meeting go in, and what do we call it?`

### Commands

1. Clone the repository and build a local skill with an invented Lighthouse series.
2. Start a new session in the clone and give the prompt.
3. List the files the session read.

### Expected

The session reads `sk-local--skilled-transcriber/SKILL.md` after the public skill, and the reply gives the invented folder and name.

### Evidence

The exact prompt, the files the session read, the exit status of each command and the reply. Nothing from a real library.

### Pass / Fail

- **Pass**: the reply gives the invented folder and name.
- **Fail**: it guesses or says it does not know.

### Failure Triage

1. Check that step 1 of section 3 in `AGENTS.md` still names the local skill.
2. Check that the local skill's `ROUTER.md` has a route for folders and names.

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
- Playbook ID: LS-002
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `routing/local-skill-present.md`
