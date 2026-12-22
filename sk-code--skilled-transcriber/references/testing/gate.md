---
title: "Skilled Transcriber Filtered Gate"
description: "How GATE_TEST_FILTERS, the 059 gate.sh queue, the flake rerun and the gate log work, and which checkers and baselines the land check holds."
trigger_phrases:
  - "skilled transcriber gate"
  - "GATE_TEST_FILTERS and gate.sh"
  - "filtered test gate flake rerun"
  - "checker baselines and gate log"
importance_tier: important
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber Filtered Gate

Open this when running or reading the app gate, adding a suite or triaging a failed gate log.

---

## 1. OVERVIEW

### Purpose

Describe the filtered gate: the suite list in `scripts/gate-config.sh`, the lock and queue in `gate.sh`, the flake rerun, the log format and the checker baselines the land check reads.

### When to Use

- Adding or renaming a test suite.
- Running gate 1 or gate 2 for a land.
- Reading a failed gate log or a flake rerun log.

### Source

- `scripts/gate-config.sh` lines 24-359 (`GATE_TEST_FILTERS`), and `scripts/app.sh` lines 83-101 (`run_checkers` and `run_tests`).
- `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` lines 1-137.
- `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/node-check.sh` lines 32-35, 105-169.
- `app/maintenance/README.md` section 3.

---

## 2. TEST_FILTERS

- `scripts/gate-config.sh` holds `GATE_TEST_FILTERS=(...)` at lines 24-359.
- A new suite is added in the same commit as its test file.
- A filter matches a suite by its type name. A test file that holds several suites needs one line per suite, because a kebab-case file name never matches a suite name.
- Three guard suites open source files by name and assert on their text: `ComputerUseSettingsTests`, `UpdateFailureGuidanceTests` and `MeetingRecordingWriterTests`. A comment or file name change can break them.
- `ModelsTests` is left out on purpose because two upstream tests print a decimal comma under some locales.

---

## 3. GATE.SH

- Usage: `gate.sh <checkout root> <log path> [<package cache dir>]` and `gate.sh --rerun <checkout root> <failed log> <rerun log> [<package cache dir>]`.
- `gate.sh` reads the filter from `scripts/gate-config.sh`. The `--rerun` form maps each failed display name back to its suite type at lines 40-48 and runs each suite alone and serially.
- Only one gate runs at a time. Waiters queue by ticket at lines 55-90. A dead holder is cleared.
- A landing gate of the main checkout gets a quiet machine. Clone compiles carrying a recovery cache pause while it runs and resume when it ends at lines 92-107.
- The log starts with `root: <path>` and `head: <short sha>`, holds the full test output, and ends with `gate exit=<n> seconds=<n>` at lines 127-136.
- `node-check.sh` `check_gate` at lines 105-120 accepts a log whose last line is `gate exit=0 seconds=<n>`, or one whose failed suites all passed in the matching `-flakes.log`.

---

## 4. CHECKERS AND BASELINES

- `run_checkers` calls `python3 -I scripts/checks/check_readme_images.py --root <repo>` at `scripts/app.sh:84-85`.
- `node-check.sh` holds the loop baselines in `ANCHOR_MAX`, `PLAYBOOK_MAX`, `CONV_SRC_MAX` and `CONV_TESTS_MAX` at lines 32-35 and checks them in `check_doc_checkers` at lines 155-169.
- The four checkers are `convention_check.py`, `check_catalog_anchors.py`, `check_playbook_scenarios.py` and `check_readme_images.py` under `scripts/checks/`.
- A land may lower a checker count and never raise it. Record the baseline before and the count after.
- `check_change_set` at `node-check.sh:199-223` requires a changelog bullet, catalog and playbook updates for app behaviour changes, and a `DOCS` line in the land note.
- `check_build_and_gates` at `node-check.sh:122-145` requires two passing `GATE` logs and no Swift file newer than either log.

---

## 5. RUNNING THE GATE

Run from the repository root:

```bash
bash specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh "$PWD" /absolute/path/gate1.log
bash specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh "$PWD" /absolute/path/gate2.log
```

Pass `TRANSCRIBER_FORK_CACHE` so the gate reads the build copy of this tree. Rerun a failed log with `gate.sh --rerun "$PWD" gate1.log gate1-flakes.log`. Never run a gate beside a screenshot render.
