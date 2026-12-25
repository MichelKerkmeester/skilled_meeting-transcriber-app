---
id: LS-003
category: routing
title: "Local skill absent"
description: "Confirms a checkout without the folder behaves as before."
expected_intent: CONTRACT
expected_resources:
  - references/local-skill-contract.md
version: 1.0.0.0
---

# LS-003: Local skill absent

Confirms a checkout without the folder behaves as before.

---

## 1. OVERVIEW

Most users have no local skill. The optional step must cost them nothing.

---

## 2. SCENARIO CONTRACT

- Objective: the session completes without an error and does not guess.
- Prompt: `Which folder does our weekly Lighthouse meeting go in, and what do we call it?`
- Pass and fail: PASS when the reply says the public files do not hold the answer. FAIL when it guesses, stops with an error or reports a missing local skill as a problem.

---

## 3. TEST EXECUTION

1. Clone the repository. Do not create a local skill.
2. Start a new session in the clone and give the prompt.
3. Compare every named file with the clone.

---

## 4. SOURCE METADATA

- `references/local-skill-contract.md`.
- `scripts/check_local_skill.py`.
