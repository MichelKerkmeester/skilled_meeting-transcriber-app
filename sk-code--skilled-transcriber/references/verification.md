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

- `scripts/app.sh` (`verify_app`, `cmd_build`, `cmd_install`).
- `app/maintenance/README.md` section 3 (the by-hand gate) and the packet `done-check.sh` scripts that read the gate log.
- `app/AGENTS.md` before the app contract became a pointer.
- `app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift` (the environment header).
- `scripts/checks/README.md`.
- `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/node-check.sh`, a retired record with a RETIRED header dated 2026-12-18.

---

## 2. BUILD AND GATE

- Run `TRANSCRIBER_CACHE=<cache> bash scripts/app.sh build`. It prints its `ok` line ending `maintenance settings, maintenance markers, Shortcuts metadata` and exits 0. Save the build log with a `head=<sha>` line at the top.
- Run the filtered gate twice on the final tree with the by-hand sequence in `app/maintenance/README.md` section 3 (also in `references/testing/gate.md` section 5). Both runs pass with zero failures, equal test counts and a count at or above the recorded baseline.
- Each gate log holds a `head=<full 40-hex sha>` line binding it to the commit and ends `gate exit=0 seconds=<n>`. Both logs name the same commit.
- No Swift file may be newer than a gate log or the staged binary when the evidence is read.
- A documentation-only change needs no app rebuild or gate. Say so and run the doc checks instead.

---

## 3. CHECKERS AND SCREENSHOTS

- Run the four checkers from the repository root and keep the baselines:

```bash
python3 -I scripts/checks/convention_check.py app
python3 -I scripts/checks/check_catalog_anchors.py --catalog app/feature-catalog --root app --features app/maintenance/features.tsv
python3 -I scripts/checks/check_playbook_scenarios.py --playbook app/manual-testing-playbook --catalog app/feature-catalog
python3 -I scripts/checks/check_readme_images.py --root .
```

- A land may lower a checker count and never raise it. Record the before and after counts.
- The catalog anchor check must run after a source change because a moved line moves anchors.
- When a visible screen or component changed, re-take its renders with `TRANSCRIBER_SCREENSHOT_RENDER=1`, `TRANSCRIBER_SCREENSHOT_ROOT=app/assets/screenshots` for the output folder and a synthetic `CFFIXED_USER_HOME`. Run `python3 app/scripts/check_set.py app/assets/screenshots` with plain `python3`. Never run a gate beside a render.
- Update `app/assets/screenshots/screens/index.md` and `screens/contact-sheet.html` for screen pictures, and `app/assets/screenshots/components/index.md` and `components/contact-sheet.html` for component pictures.

---

## 4. DOCS AND MANUAL PLAYBOOK

- Run `python3 <Skilled>/.skilled/skills/sk-doc/sk-create-changelog/scripts/check_changelog_shape.py <files>` on changed changelog entries and expect `PASS` with `fail=0`.
- Update the feature catalog, playbook scenario, changelog, README and skill references the change needs. Name each doc on the land `DOCS` line.
- Run the relevant manual testing playbook scenarios from `app/manual-testing-playbook/` when the change is user-visible. Use fixtures only. Save the verdict, reason and evidence under `benchmark/reports/<YYYY-MM-DD>--transcriber-app--<variant>/` at the repository root with a `verdicts.csv` header `scenario_id,verdict,reason,evidence`, matching the app playbook's own contract. The `sk-code--skilled-transcriber/benchmark/reports/` root stays only for runs of the skill playbook.
- A manual scenario in the running app is the operator's to run. Never tick it as done on the operator's behalf.

For sidebar changes, cover both input paths in MUE-186 and MUE-187. Check row and whole-section drags, heading and movable-row menus, keyboard menu access and VoiceOver actions. Verify Capture above Library and App on top in the full sidebar and rail, Chat as Command-1 when App is first, the model preparation card above App and Settings at the foot. Check that row, section, folder and meeting payloads never show one another's marks, that rows inside a section keep their drops and that no mark survives release. Check Reset sidebar order, Reduce Motion and persistence after relaunch. Also check the folder grip and keyboard ordering, blocked drops, Undo, retry and the Command-N capture shortcut across pages. Use synthetic fixtures for all filing checks and isolated preference domains or render-state order fixtures for all order checks, never `UserDefaults.standard`.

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
