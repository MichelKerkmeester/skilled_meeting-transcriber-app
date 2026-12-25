---
id: LS-002
category: routing
title: "Local skill present"
description: "Confirms a session reads the local skill after the public one."
expected_intent: CONTRACT
expected_resources:
  - references/local-skill-contract.md
version: 1.0.0.0
---

# LS-002: Local skill present

Confirms a session reads the local skill after the public one.

---

## 1. OVERVIEW

The routing is one sentence in `AGENTS.md`, so only a real session proves it.

---

## 2. SCENARIO CONTRACT

- Objective: the session answers with a fact that only the local skill holds.
- Prompt: `Which folder does our weekly Lighthouse meeting go in, and what do we call it?`
- Pass and fail: PASS when the reply gives the invented folder and name. FAIL when it guesses or says it does not know.

---

## 3. TEST EXECUTION

1. Clone the repository and build a local skill with an invented Lighthouse series.
2. Start a new session in the clone and give the prompt.
3. List the files the session read.

---

## 4. SOURCE METADATA

- `references/local-skill-contract.md`.
- `scripts/check_local_skill.py`.
