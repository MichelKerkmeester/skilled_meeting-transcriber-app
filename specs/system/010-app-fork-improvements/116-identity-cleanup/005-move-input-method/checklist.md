---
title: "Checklist: move input method into native sources"
description: "The working checklist for packet 116 child 005: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "move input method into native sources checklist"
  - "identity cleanup move input method into native sources checklist"
importance_tier: "important"
contextType: "general"
---

# Checklist: move input method into native sources

One line per thing that must be true before packet 005 closes. A line is ticked only when the command or check beside it ran and its output was read. The packet is planned and every box starts open. The work lands locally on the build lane, is never pushed or installed, and operator manual and installed-app checks stay for the operator.

## Requirements

- [ ] CHK-001 R-001: Move `main.m`, `CotypistController.m` and `README.md` from `app/cotypist-input-method/` to `app/native/sources/cotypist-input-method/` with `git mv`. The old folder is gone, the three files keep executable mode and content except the `README.md` path text updated to the new folder. `ls app/*/sources/cotypist-input-method/CotypistController.m` resolves fro... Met when built: `test ! -e app/cotypist-input-method` exits 0, `test -f app/native/sources/cotypist-input-method/CotypistController.m` exits 0 and `ls app/*/sources/cotypist-input-method/CotypistController.m` prin....
- [ ] CHK-002 R-002: Update `app/scripts/build_native_app.sh`: the `xcrun clang` line compiles `$ROOT/native/sources/cotypist-input-method/main.m` and `CotypistController.m`, the output and helper path use the new name once child 007 lands it, and `grep -n 'cotypist-input-method'` shows only the new path. Keep the SwiftPM exclusion note accurate because the helper is compiled... Met when built: `rg -n 'cotypist-input-method' app/scripts/build_native_app.sh` prints only `native/sources/cotypist-input-method` lines and `rg -n 'cotypist-input-method' app/native/Package.swift` prints no line.
- [ ] CHK-003 R-003: Update the helper path and wiring in `app/native/sources/native-app/cotypist-service.swift`, `cotypist-setup.swift`, `cotypist-socket-server.swift` and `app/scripts/test_packaged_cli.sh` for the moved source folder and intermediate helper names, leaving final helper identity alignment to child 007. Met when built: `rg 'cotypist-input-method'` resolves only to the moved folder and `test_packaged_cli.sh` matches the helper built at this child.
- [ ] CHK-004 R-004: Update the convention checker roots and exclusions: remove `cotypist-input-method` from `APP_ROOTS` and `exclusions.txt` old path, add the new path under the native source root so the C and Objective-C files are checked by `convention_check.py`, and update `expected_spdx_identifiers` and fixtures in `scripts/checks/test_convention_check.py` for any path-s... Met when built: `python3 -I -B scripts/checks/convention_check.py app` reports `violations=0` and `python3 -I -m unittest discover -s scripts/checks -p 'test_*.py'` passes all 119 tests.
- [ ] CHK-005 R-005: Update the 15 referencing files: `app/README.md`, `app/ARCHITECTURE.md` folder tree and links, `app/feature-catalog/typing-suggestions/cotypist-shaping.md`, `app/feature-catalog/typing-suggestions/cotypist-suggestions.md`, `local-skills/local-skilled-transcriber/graph-metadata.json` path markers, `local-skills/local-skilled-transcriber/SKILL.md`, `referen... Met when built: `python3 -I -B scripts/checks/check_catalog_anchors.py --catalog app/feature-catalog --root app --features app/maintenance/features.tsv` reports violations at or below 40 and `check_playbook_scenar....
- [ ] CHK-006 R-006: Prove the bundled input method builds and installs: run `scripts/app.sh build`, confirm the staged app holds the helper at `Contents/Library/Input Methods/` with its Info.plist, executable permission, signature and `InputMethodConnectionName`, and run `test_packaged_cli.sh` against the staged app. Run two full gate runs. Record the helper path, `codesign... Met when built: Build prints its `ok` line, `codesign --verify --deep --strict` on the staged helper exits 0, `test_packaged_cli.sh` exits 0, and both gates print zero failures at equal counts.

## Build, gates and review

- [ ] CHK-201 [P0] Build prints its `ok` line with the stage bundle identity before child 007, no update feed, LocalVQE, maintenance settings and markers and Shortcuts metadata. Met when built: done-check build leg.
- [ ] CHK-202 [P0] Two full gate runs print zero failures and equal counts at or above the recorded baseline. Met when built: done-check gate leg.
- [ ] CHK-203 [P0] All 119 checker tests in `scripts/checks` pass. Met when built: done-check checker leg.
- [ ] CHK-204 [P0] `scripts/done-check.sh` has no automated FAIL and only operator manual rows stay open. Met when built: done-check leg.
- [ ] CHK-205 [P0] Strict validation with `--strict --no-recursive` prints `RESULT: PASSED`. Met when built: validator output.
- [ ] CHK-206 [P0] Code comments explain the durable why only and name no packet, task, requirement or acceptance id. Met when built: convention checker.
- [ ] CHK-207 [P1] Prose, docs, notes and copy contain no em dash and no semicolon. Met when built: prose scan.
- [ ] CHK-208 [P0] No push and no install happen in the lane, and no unrelated file changes. Met when built: `git status --porcelain` and diff inspection.
- [ ] CHK-209 [P0] Operator manual and installed-app checks stay unticked for the operator. Met when built: `scratch/manual.md`.
