---
title: "Skilled Transcriber Verification Checklist"
description: "Checklist for proving Skilled Transcriber app work before any done, fixed or passing claim."
trigger_phrases:
  - "skilled transcriber verification checklist"
  - "verify app change before claiming done"
  - "gate twice checker baseline"
  - "evidence before completion claim"
importance_tier: important
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber Verification Checklist

Use this checklist before claiming app work is done, fixed, complete or passing. A check counts only when its command ran and its output was read.

---

## 1. OVERVIEW

### Purpose

Hold the completion gate for app work: build, two gate runs, checkers, screenshots, docs, privacy and honest operator items.

### Usage

Run every applicable section before the completion claim. Leave an inapplicable line unticked and say why.

---

## 2. BUILD AND GATE

- [ ] `bash scripts/app.sh build` printed its `ok` line and exited 0
- [ ] The saved build log starts with `head=<sha>` naming the built commit
- [ ] Gate 1 passed with zero failures and ended `gate exit=0`
- [ ] Gate 2 passed with zero failures and ended `gate exit=0`
- [ ] Both gate counts are equal and at or above the recorded baseline
- [ ] No Swift file is newer than either gate log or the staged binary
- [ ] Any failed suite passed when rerun alone with the same command and a filter of its type name, or the failure was fixed
- [ ] A documentation-only change states that no build or gate applies

---

## 3. CHECKERS AND SCREENSHOTS

- [ ] `convention_check.py app` ran and its `violations=` did not rise
- [ ] `check_catalog_anchors.py` ran and its `violations=` did not rise
- [ ] `check_playbook_scenarios.py` ran and its `violations=` did not rise
- [ ] `check_readme_images.py --root .` ran and its counts did not worsen
- [ ] Changed screens or components were rendered with `TRANSCRIBER_SCREENSHOT_RENDER=1` and `TRANSCRIBER_SCREENSHOT_ROOT=app/assets/screenshots`, the output folder
- [ ] The render used a synthetic `CFFIXED_USER_HOME`
- [ ] `python3 app/scripts/check_set.py app/assets/screenshots` ran with plain `python3` and passed
- [ ] No gate ran beside a render

---

## 4. DOCS, PRIVACY AND EVIDENCE

- [ ] The feature catalog entry names its anchors and source files
- [ ] The playbook scenario matches the catalog entry
- [ ] Both changelog folders follow the `0.1.x` pre-release line
- [ ] `check_changelog_shape.py` passed on changed entries
- [ ] README, ARCHITECTURE, catalog and playbook links resolve
- [ ] The `DOCS` line names every doc the change touched
- [ ] Fixtures only and no meeting content, real name, email or key in tracked files
- [ ] No readable forbidden path was touched
- [ ] The evidence table names the commit, app lane, counts and outputs
- [ ] Operator items such as install, manual checks, alignment and pushes stay listed as open
