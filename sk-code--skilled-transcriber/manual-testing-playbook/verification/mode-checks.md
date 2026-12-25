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

This scenario checks the local evidence the mode can prove without the machine-global Skilled wiring. It validates every mode document, the changelog shape, the playbook and the graph metadata JSON. It records the markdown-link walk as SKIP when its fixed ROOTS cannot cover this root-level tree.

---

## 1. OVERVIEW

A routing run needs the wired advisor. The document checks run anywhere. This scenario covers the second set.

---

## 2. SCENARIO CONTRACT

- Objective: confirm every mode document passes its validator and the changelog and playbook pass their checks
- Real user request: `Is the code skill still in order?`
- Prompt: `Check that the documents of the Skilled Transcriber code skill pass their validators.`
- Expected execution process: The agent runs each validator over the skill folder and reports one result per check.
- Expected signals: `validate_document.py` reports no blocking errors on `SKILL.md`, `README.md`, every reference, checklist, template, playbook and changelog file. `check_changelog_shape.py` on `v0.1.4.0.md` prints `PASS` with `fail=0`. The playbook validator prints `PASS`. `graph-metadata.json` parses as JSON and carries the `TRANSCRIBER` block. The recorder writes `results.csv`, `README.md` and `source.md`.
- Desired user-visible outcome: one line per applicable check, with any failure first and a named reason for each SKIP.
- Pass/fail: PASS if every applicable command passes and each SKIP names its reason. FAIL if any applicable validator reports an error or a run folder is written by hand.

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `Check that the documents of the Skilled Transcriber code skill pass their validators.`

### Commands

1. Run `python3 <Skilled>/.skilled/skills/sk-doc/scripts/validate_document.py <file> --type <type>` on each mode document with its type.
2. Run `python3 <Skilled>/.skilled/skills/sk-doc/sk-create-changelog/scripts/check_changelog_shape.py sk-code--skilled-transcriber/changelog/v0.1.4.0.md`. `README.md` and the entries `v0.1.0.0.md` and `v0.1.1.0.md` keep their historical shape and are not checked.
3. Run `node <Skilled>/.skilled/skills/sk-doc/sk-create-manual-testing-playbook/scripts/validate-playbook-package.cjs --package sk-code--skilled-transcriber/manual-testing-playbook --repo-root "$PWD"`.
4. Run `node <Skilled>/.skilled/skills/system-spec-kit/runtime/cli/check-markdown-links.cjs` with no folder argument only where the mode is really under its fixed ROOTS. For this root-level skill, record SKIP because the walk does not cover this tree and skips symlinks.
5. Parse the metadata with `python3 -m json.tool sk-code--skilled-transcriber/graph-metadata.json`.
6. Capture each result in `<verdicts.csv>` with the header `scenario_id,verdict,reason,evidence` as recorder input.
7. Invoke the recorder with the root persistence command and this input.

### Expected

`validate_document.py` reports no blocking errors on `SKILL.md`, `README.md`, every reference, checklist, template, playbook and changelog file. `check_changelog_shape.py` on `v0.1.4.0.md` prints `PASS` with `fail=0`. The playbook validator prints `PASS`. `graph-metadata.json` parses as JSON and carries the `TRANSCRIBER` block. The recorder writes `results.csv`, `README.md` and `source.md`.

### Evidence

The scenario id, the verdict, a one-line reason and the output of each applicable command. Name every SKIP and its reason. Keep the recorder input and the three recorded files. Nothing from the operator's meeting library.

### Pass / Fail

- **Pass**: every applicable command passes and each SKIP names its reason.
- **Fail**: any applicable validator reports an error or a run folder is written by hand.

### Failure Triage

1. Each validator names the file and the rule. Fix the file and run the same command again.
2. When a validator itself is missing, check the path to the Skilled checkout.

### Skip

Record `SKIP` when the Skilled checkout with the validators is missing. Also record SKIP for the no-argument markdown link walk in this root-level skill. Its fixed ROOTS do not contain this tree and its walk skips symlinks. A `local-*` symlink alone is not mode coverage. Name the missing checkout or uncovered root in the reason line.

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
