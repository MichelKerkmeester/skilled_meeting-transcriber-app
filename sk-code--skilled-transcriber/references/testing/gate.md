---
title: "Skilled Transcriber Filtered Gate"
description: "How GATE_TEST_FILTERS, the by-hand gate run, the gate log format and the checker baselines work, and which land checks read them."
trigger_phrases:
  - "skilled transcriber gate"
  - "GATE_TEST_FILTERS and the filtered gate"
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

Describe the filtered gate: the suite list in `scripts/gate-config.sh`, the by-hand run, the log format the land checks read and the checker baselines.

### When to Use

- Adding or renaming a test suite.
- Running gate 1 or gate 2 for a land.
- Reading a failed gate log.

### Source

- `scripts/gate-config.sh` (`GATE_TEST_FILTERS`, `GATE_PACKAGE_PATH` and the fail-closed checks), and `scripts/app.sh` (`run_checkers` and `run_tests`).
- `app/maintenance/README.md` section 3 (the by-hand gate).
- The packet `done-check.sh` scripts under `specs/system/010-app-fork-improvements/` (115-design-review-wave, 116-identity-cleanup), which read the gate log.
- `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/`, the records of the superseded 059 loop (section 3).

---

## 2. TEST_FILTERS

- `scripts/gate-config.sh` holds `GATE_TEST_FILTERS=(...)` and the package path `GATE_PACKAGE_PATH`.
- A new suite is added in the same commit as its test file.
- A filter matches a suite by its type name. A test file that holds several suites needs one line per suite, because a kebab-case file name never matches a suite name.
- Sourcing `scripts/gate-config.sh` fails closed: an empty filter exits nonzero, and any filter name that no test declaration in `app/native/tests` provides is named and refused. A suite rename must update `GATE_TEST_FILTERS` in the same commit.
- Guard suites open source files by name and assert on their text, such as `UpdateFailureGuidanceTests`, `ComputerUseSettingsTests` and `AppReleaseVersionTests`. A comment or file name change can break them.

---

## 3. THE 059 SCRIPTS AND THE CURRENT LOG

- The 059 `gate.sh` cannot run against the current tree. It reads its filter from `scripts/fork.sh`, which commit a86420084 renamed to `scripts/app.sh`, so the filter comes back empty and it exits 2 with `no test filter found`. The 059 packet closed as superseded on 2026-12-18.
- `node-check.sh` carries a RETIRED header dated 2026-12-18 and reads paths that are absent. ADR-003 in the 059 decision record marks it, `next-meeting-done-check.sh` and `workflows/node-rotation.js` retired and states that nothing may present them as runnable.
- The runnable land checks are the packet `done-check.sh` scripts (115-design-review-wave, 116-identity-cleanup) plus `scripts/app.sh` and `scripts/gate-config.sh`.
- The log format differs by script. Only the 115-design-review-wave done-check.sh scripts read a `head=<full 40-hex sha>` line and bind the log to the commit (HEAD or an ancestor with no code diff, through log_head_sha and sha_bound). Those and the 116-identity-cleanup done-check.sh scripts except 011-history-rewrite-plan read the last line `gate exit=0 seconds=<n>`. The 116 scripts also compare the two gate logs' `Test run with N tests in M suites passed` counts. 011-history-rewrite-plan reads no gate log. No 116-identity-cleanup done-check.sh reads a head= line. scripts/app.sh and scripts/gate-config.sh read no log. The 115 scripts also require the build log to hold the ok line and `build exit=0`, and a render log bound to the commit with a `head=<full 40-hex sha>` line that holds `SCREENSHOT-RENDER wrote N pictures` and `render exit=0`. The 116 scripts except 011 also require `build exit=0` in the build log. `scripts/app.sh cmd_build` prints no `build exit=0` line. Record those lines when saving the logs.

---

## 4. CHECKERS AND BASELINES

- `run_checkers` in `scripts/app.sh` calls `python3 -I scripts/checks/check_readme_images.py --root <repo>` before `cmd_build` and `run_tests`, but not `cmd_previews`.
- `scripts/checks/` holds five Python checkers (`convention_check.py`, `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `check_readme_images.py` and `check_notice_lines.py`) plus the shell checker `check_notes_page.sh`. A land runs the four listed in `references/verification.md` section 3, and `scripts/check_licenses.sh` runs `check_notice_lines.py`.
- The retired `node-check.sh` held the loop baselines in `ANCHOR_MAX`, `PLAYBOOK_MAX`, `CONV_HEADER_MAX`, `CONV_SPDX_MAX`, `CONV_LOWERCASE_MAX`, `CONV_TRAILING_MAX` and `CONV_ISSUE_ID_MAX`. The current baselines live in the packet `done-check.sh` scripts, such as `MIN_TESTS`, `CATALOG_VIOLATION_BASELINE`, `PLAYBOOK_VIOLATION_BASELINE` and `CONVENTION_VIOLATION_BASELINE` in `115-design-review-wave/001-meeting-page/scripts/done-check.sh`.
- A land may lower a checker count and never raise it. Record the baseline before and the count after.

---

## 5. RUNNING THE GATE

Run from the repository root, as `app/maintenance/README.md` section 3 describes:

```bash
source scripts/gate-config.sh
C="${TRANSCRIBER_CACHE:-$HOME/Library/Caches/transcriber/$(basename "$PWD" | tr -cs 'A-Za-z0-9._-' '-')$(printf '%s' "$PWD" | shasum -a 256 | cut -c1-12)}"
F=$(printf '%s|' "${GATE_TEST_FILTERS[@]}"); F=${F%|}
rsync -a --delete --filter='P native/local-vqe/lib/' --exclude=/maintenance/ app/ "$C/src/" \
  && swift test --package-path "$C/src/${GATE_PACKAGE_PATH#app/}" --scratch-path "$C/spm/test" --filter "$F"
```

Save the log with a `head=<full sha>` line at the top naming the commit under test, and keep the last line `gate exit=0 seconds=<n>`. Run the gate twice for a land and compare the counts. Rerun one failed suite with the same command and a filter of that suite's type name. Always pass the filter: a run without it fails on an MLX error that is no regression. Never run a gate beside a screenshot render.
