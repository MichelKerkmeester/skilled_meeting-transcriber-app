---
id: MU-003
category: verification
title: "Mode document and changelog checks"
description: "Confirms the mode documents, playbook, changelog and graph metadata pass their validators."
expected_surface: TRANSCRIBER
expected_intent: VERIFICATION
expected_resources:
  - references/verification.md
  - assets/checklists/skilled-transcriber-verification-checklist.md
  - references/workflow-verify.md
version: 1.0.0.0
---

# MU-003: Mode document and changelog checks

This scenario checks the local evidence the mode can prove without the machine-global Skilled wiring. It validates every mode document, the changelog shape, the markdown links and the graph metadata JSON.

---

## 1. OVERVIEW

A routing run needs the wired advisor. The document checks run anywhere. This scenario covers the second set.

---

## 2. SCENARIO CONTRACT

- Objective: confirm every mode document passes its validator and the changelog passes its shape check.
- Expected signals: `validate_document.py` reports no blocking errors on `SKILL.md`, `README.md`, every reference, checklist, template, playbook and changelog file. `check_changelog_shape.py` on `changelog/v0.1.2.0.md` prints `PASS` with `fail=0`. `changelog/README.md` and the dated earlier entries `v0.1.0.0.md` and `v0.1.1.0.md` keep their historical shape and are not shape-checked as entries. `graph-metadata.json` parses as JSON and carries the `TRANSCRIBER` block.
- Pass and fail: PASS when every command passes. FAIL when any validator reports an error.

---

## 3. TEST EXECUTION

1. Run `validate_document.py` on each mode document with its type.
2. Run `check_changelog_shape.py` on `sk-code--skilled-transcriber/changelog/v0.1.2.0.md`.
3. Run `check-markdown-links.cjs` over the mode folder.
4. Parse `graph-metadata.json` with `python3 -m json.tool sk-code--skilled-transcriber/graph-metadata.json`.
5. Record each result in `verdicts.csv`.

---

## 4. SOURCE METADATA

- `references/verification.md`.
- `changelog/v0.1.0.0.md`.
- `graph-metadata.json`.
