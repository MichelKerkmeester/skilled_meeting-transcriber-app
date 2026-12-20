---
title: "Skilled Transcriber Verification"
description: "The completion gate for app work: build ok line, two equal gate runs, the four checkers at baseline, screenshot renders, manual playbook scenarios and honest evidence."
trigger_phrases:
  - "skilled transcriber verification"
  - "gate twice and build ok line"
  - "checker baseline and screenshot proof"
  - "manual playbook and completion claim"
importance_tier: important
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber Verification

Open this before claiming app work done, fixed, complete or passing. The shared evidence doctrine is `references/workflow-verify.md` and the app checklist is `assets/checklists/skilled-transcriber-verification-checklist.md`.

---

## 1. OVERVIEW

### Purpose

Set the concrete checks behind a completion claim for the app: the build line, two equal gate runs, the checkers, screenshot proof, manual scenarios and the evidence table that names the tested commit.

### When to Use

- Before any completion claim about app code, tests, docs or scripts.
- Preparing the land note and the evidence for the operator.
- Re-checking after a fix or review change.

### Source

- `scripts/fork.sh` lines 485-504 and 527-571.
- `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/node-check.sh` lines 105-169 and 199-315.
- `app/AGENTS.md` lines 3-66 and 200-227 before the app contract became a pointer.
- `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` lines 1-30.
- `app/fork/conversion/README.md`.

---

## 2. BUILD AND GATE

- Run `MUESLI_FORK_CACHE=<cache> bash scripts/fork.sh build`. It prints its `ok` line ending `fork settings, fork markers, Shortcuts metadata` and exits 0. Save the build log with a `head=<sha>` line at the top.
- Run the filtered gate twice with `gate.sh` on the final tree. Both runs pass with zero failures, equal test counts and a count at or above the recorded baseline.
- Each gate log ends `gate exit=0 seconds=<n>` and holds the same `head:`. A flake rerun log named `-flakes.log` covers a failed suite only when every failed suite passes in it.
- No Swift file may be newer than a gate log or the staged binary when the evidence is read.
- A documentation-only change needs no app rebuild or gate. Say so and run the doc checks instead.

---

## 3. CHECKERS AND SCREENSHOTS

- Run the four checkers from the repository root and keep the baselines:

```bash
python3 -I app/fork/conversion/convention_check.py app
python3 -I app/fork/conversion/check_catalog_anchors.py --catalog app/feature-catalog --root app --features app/fork/features.tsv
python3 -I app/fork/conversion/check_playbook_scenarios.py --playbook app/manual-testing-playbook --catalog app/feature-catalog
python3 -I app/fork/conversion/check_readme_images.py --root .
```

- A land may lower a checker count and never raise it. Record the before and after counts.
- The catalog anchor check must run after a source change because a moved line moves anchors.
- When a visible screen or component changed, re-take its renders with `MUESLI_SCREENSHOT_RENDER=1` and a synthetic `CFFIXED_USER_HOME`. Run `python3 app/scripts/check_set.py app/assets/screenshots` with plain `python3`. Never run a gate beside a render.
- Update `app/assets/screenshots/screens/index.md` and the contact sheet for the new or changed pictures.

---

## 4. DOCS AND MANUAL PLAYBOOK

- Run `check_changelog_shape.py` on changed changelog entries and expect `PASS` with `fail=0`.
- Update the feature catalog, playbook scenario, changelog, README and skill references the change needs. Name each doc on the land `DOCS` line.
- Run the relevant manual testing playbook scenarios from `app/manual-testing-playbook/` when the change is user-visible. Use fixtures only. Save the verdict, reason and evidence under `benchmark/reports/<YYYY-MM-DD>--<subject>--<variant>/` with a `verdicts.csv` header `scenario_id,verdict,reason,evidence`.
- A manual scenario in the running app is the operator's to run. Never tick it as done on the operator's behalf.

---

## 5. EVIDENCE TABLE

Record the following in the land note or implementation summary:

| Check | Evidence |
| --- | --- |
| Commit and lane | Full commit sha and the app lane tested |
| Build | The `ok` line and exit 0 from the build log |
| Gate 1 and gate 2 | Both counts equal and at or above the baseline, both logs end `gate exit=0` |
| Checkers | The four ending count lines before and after |
| Screenshots | Render command, picture count and `app/scripts/check_set.py` result |
| Privacy | Fixtures only and the scan or read-back result |
| Docs | `DOCS` line and the catalog, playbook and changelog checks |
| Operator items | Pending install, manual checks, pushes and approvals listed as open |

Never claim a check that did not run. Say what did not run and why. Distinguish pending or skipped review checks from approvals.
