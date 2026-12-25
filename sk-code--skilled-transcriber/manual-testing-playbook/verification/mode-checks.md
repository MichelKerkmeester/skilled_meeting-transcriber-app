---
id: MU-003
category: verification
title: "MU-003 -- Mode document and changelog checks"
description: "Confirms the mode documents, playbook, changelog and graph metadata pass their validators."
expected_surface: TRANSCRIBER
expected_intent: VERIFICATION
expected_resources:
  - references/verification.md
  - assets/checklists/skilled-transcriber-verification-checklist.md
  - references/workflow-verify.md
version: 1.1.0.0
---

# MU-003 -- Mode document and changelog checks

This scenario checks the local evidence the mode can prove without the machine-global Skilled wiring. It validates every mode document, the changelog shape, the playbook, the markdown links and the graph metadata JSON.

---

## 1. OVERVIEW

A routing run needs the wired advisor. The document checks run anywhere. This scenario covers the second set.

---

## 2. SCENARIO CONTRACT

- Objective: confirm every mode document passes its validator and the changelog and playbook pass their checks
- Real user request: `Is the code skill still in order?`
- Prompt: `Check that the documents of the Skilled Transcriber code skill pass their validators.`
- Expected execution process: The agent runs each validator over the skill folder and reports one result per check.
- Expected signals: `validate_document.py` reports no blocking errors on `SKILL.md`, `README.md`, every reference, checklist, template, playbook and changelog file. `check_changelog_shape.py` on the newest changelog entry prints `PASS` with `fail=0`. The playbook validator prints `PASS`. `graph-metadata.json` parses as JSON and carries the `TRANSCRIBER` block.
- Desired user-visible outcome: one line per check, with any failure first.
- Pass/fail: PASS if every command passes. FAIL if any validator reports an error.

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `Check that the documents of the Skilled Transcriber code skill pass their validators.`

### Commands

1. Run `validate_document.py` on each mode document with its type.
2. Run `check_changelog_shape.py` on the newest entry in `sk-code--skilled-transcriber/changelog/`. `README.md` and the entries `v0.1.0.0.md` and `v0.1.1.0.md` keep their historical shape and are not checked.
3. Run `validate-playbook-package.cjs --package <this playbook folder> --repo-root <this repository>`.
4. Run `check-markdown-links.cjs` over the mode folder.
5. Parse the metadata with `python3 -m json.tool sk-code--skilled-transcriber/graph-metadata.json`.
6. Record each result in `verdicts.csv`.

### Expected

`validate_document.py` reports no blocking errors on `SKILL.md`, `README.md`, every reference, checklist, template, playbook and changelog file. `check_changelog_shape.py` on the newest changelog entry prints `PASS` with `fail=0`. The playbook validator prints `PASS`. `graph-metadata.json` parses as JSON and carries the `TRANSCRIBER` block.

### Evidence

The scenario id, the verdict, a one-line reason and the output of each command. Nothing from the operator's meeting library.

### Pass / Fail

- **Pass**: every command passes.
- **Fail**: any validator reports an error.

### Failure Triage

1. Each validator names the file and the rule. Fix the file and run the same command again.
2. When a validator itself is missing, check the path to the Skilled checkout.

### Skip

Record `SKIP` when the Skilled checkout with the validators is missing. Name it in the reason line.

---

## 4. SOURCE FILES

### Playbook Sources

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the run rules |

### Implementation And Test Anchors

| File | Role |
|---|---|
| `references/verification.md` | The checks before a completion claim |
| `graph-metadata.json` | The metadata under test |

---

## 5. SOURCE METADATA

- Group: Verification
- Playbook ID: MU-003
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `verification/mode-checks.md`
