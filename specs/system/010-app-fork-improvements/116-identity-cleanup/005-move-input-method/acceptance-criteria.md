---
title: "Acceptance Criteria: move input method into native sources"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, waived or superseded."
trigger_phrases:
  - "move input method into native sources acceptance criteria"
  - "identity cleanup move input method into native sources acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: move input method into native sources

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/116-identity-cleanup/005-move-input-method` |
| **Level** | 2 |
| **Status** | Planned: child planned in the identity lane on 2026-12-19, build not started |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, tests and command outputs named below, all pending the build |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R-001 | Given the tree at the child predecessor head, When the change and its verification run, Then Move `main.m`, `CotypistController.m` and `README.md` from `app/cotypist-input-method/` to `app/native/sources/cotypist-input-method/` with `git mv`. The old folder is gone, the three files keep executable mode and content except the `README.md` path text updated to the new folder. `ls app/*/sources/cotypist-input-method/CotypistController.m` resolves from repository root. | `test ! -e app/cotypist-input-method` exits 0, `test -f app/native/sources/cotypist-input-method/CotypistController.m` exits 0 and `ls app/*/sources/cotypist-input-method/CotypistController.m` prints the path | Unmet | - |
| AC-002 | R-002 | Given the tree at the child predecessor head, When the change and its verification run, Then Update `app/scripts/build_native_app.sh`: the `xcrun clang` line compiles `$ROOT/native/sources/cotypist-input-method/main.m` and `CotypistController.m`, the output and helper path use the new name once child 007 lands it, and `grep -n 'cotypist-input-method'` shows only the new path. Keep the SwiftPM exclusion note accurate because the helper is compiled by clang and is not a SwiftPM target, and no `Package.swift` target points at `sources/cotypist-input-method`. | `rg -n 'cotypist-input-method' app/scripts/build_native_app.sh` prints only `native/sources/cotypist-input-method` lines and `rg -n 'cotypist-input-method' app/native/Package.swift` prints no line | Unmet | - |
| AC-003 | R-003 | Given the tree at the child predecessor head, When the change and its verification run, Then Update the helper path and wiring in `app/native/sources/native-app/cotypist-service.swift`, `cotypist-setup.swift`, `cotypist-socket-server.swift` and `app/scripts/test_packaged_cli.sh` to the final helper location and names after child 007 sets `com.skilled.transcriber.inputmethod.Cotypist` and `TranscriberCotypist.app` with `TranscriberCotypist` executable. No reference to `MuesliCotypist`, `MuesliSupportDirectoryName` or old helper ID remains except in the reviewed migration compatibility map. | `rg 'MuesliCotypist\ | Unmet | - |
| AC-004 | R-004 | Given the tree at the child predecessor head, When the change and its verification run, Then Update the convention checker roots and exclusions: remove `cotypist-input-method` from `APP_ROOTS` and `exclusions.txt` old path, add the new path under the native source root so the C and Objective-C files are checked by `convention_check.py`, and update `expected_spdx_identifiers` and fixtures in `scripts/checks/test_convention_check.py` for any path-specific spdx expectation. | `python3 -I -B scripts/checks/convention_check.py app` reports `violations=0` and `python3 -I -m unittest discover -s scripts/checks -p 'test_*.py'` passes all 119 tests | Unmet | - |
| AC-005 | R-005 | Given the tree at the child predecessor head, When the change and its verification run, Then Update the 15 referencing files: `app/README.md`, `app/ARCHITECTURE.md` folder tree and links, `app/feature-catalog/typing-suggestions/cotypist-shaping.md`, `app/feature-catalog/typing-suggestions/cotypist-suggestions.md`, `local-skills/local-skilled-transcriber/graph-metadata.json` path markers, `local-skills/local-skilled-transcriber/SKILL.md`, `references/history-and-open-items.md` with a dated 2026-12-19 line recording the move and its proof, and the `README.md` link if present. Update catalog anchors to the... | `python3 -I -B scripts/checks/check_catalog_anchors.py --catalog app/feature-catalog --root app --features app/maintenance/features.tsv` reports violations at or below 40 and `check_playbook_scenarios.py` reports violations 0 | Unmet | - |
| AC-006 | R-006 | Given the tree at the child predecessor head, When the change and its verification run, Then Prove the bundled input method builds and installs: run `scripts/app.sh build`, confirm the staged app holds the helper at `Contents/Library/Input Methods/` with its Info.plist, executable permission, signature and `InputMethodConnectionName`, and run `test_packaged_cli.sh` against the staged app. Run two full gate runs. Record the helper path, `codesign -dv` team and plist keys in `scratch/input-method-build.md`. | Build prints its `ok` line, `codesign --verify --deep --strict` on the staged helper exits 0, `test_packaged_cli.sh` exits 0, and both gates print zero failures at equal counts | Unmet | - |
| AC-007 | R-006 | Given the finished child tree, When strict validation and done-check run, Then strict validation prints `RESULT: PASSED` and `scripts/done-check.sh` has no automated FAIL except operator manual rows | `validate.sh PKT --strict --no-recursive` output and `scratch/done-check.log` | Unmet | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Closeable: No. The packet is planned and every build criterion is Unmet. Manual operator checks stay the operator to run after an install.
<!-- /ANCHOR:closure -->
