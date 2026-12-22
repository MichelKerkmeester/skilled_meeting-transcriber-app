---
title: "Feature Specification: Phase 005: move input method into native sources"
description: "Move main.m, CotypistController.m and README.md from app/cotypist-input-method to app/native/sources/cotypist-input-method, update the clang build step, helper path and bundle wiring, convention checker exclusion, app README and architecture, the two typing suggestion catalog entries, local skill graph metadata and history reference, and prove the bundled helper builds."
trigger_phrases:
  - "move input method"
  - "cotypist native sources"
  - "input method relocation"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 005: move input method into native sources

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator amendment A3 "move app/cotypist-input-method into oldname-native sources" |
| **Status** | Done: closed on 2026-12-21 in the identity lane at head `5033fad3`, build and both gates green, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-19 |
| **Branch** | `identity-005` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | `system/010-app-fork-improvements/116-identity-cleanup` |
| **Phase** | 005 of 008, builds after 004-fold-ai-elements |
| **Predecessor** | 004-fold-ai-elements |
| **Successor** | 006-rename-local-code-skill |
| **Handoff Criteria** | `app/cotypist-input-method` is gone, the three files live at `app/native/sources/cotypist-input-method/`, the clang step in `scripts/build_native_app.sh` compiles them into the staged helper, the convention checker exclusion and all 15 referencing files point there, the helper builds and signs with the app, the catalog anchor check passes and strict validation prints `RESULT: PASSED` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

The Cotypist input method source sits at `app/cotypist-input-method/` outside the native source tree even though it is app code compiled by clang for the app bundle. Its three files, `main.m`, `CotypistController.m` and `README.md`, are referenced from `app/scripts/build_native_app.sh:437` and `:438`, the convention checker's app roots and exclusions, `app/README.md`, `app/ARCHITECTURE.md`, the two typing suggestion catalog entries, `local-skills/local-skilled-transcriber/graph-metadata.json`, `SKILL.md` and `references/history-and-open-items.md`. After the path rename and before the identity migration, the helper must sit in the native sources at a path the final tree can keep without `oldname` or `fork`. The loop `land-116` check explicitly requires `app/*/sources/cotypist-input-method/CotypistController.m`.

### Purpose

Move the three files to `app/native/sources/cotypist-input-method/`, update the clang build step and helper wiring, the checker exclusion and every reference, and prove the bundled input method still builds into the app bundle and installs with a valid signature and connection name.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At planning head fb963158 and before this child
$ find app/cotypist-input-method -type f | sort
app/cotypist-input-method/CotypistController.m
app/cotypist-input-method/README.md
app/cotypist-input-method/main.m
$ rg -n 'cotypist-input-method' app/scripts/build_native_app.sh
437:    "$ROOT/cotypist-input-method/main.m" "$ROOT/cotypist-input-method/CotypistController.m" \
$ rg -l 'cotypist-input-method|OldnameCotypist|CotypistController|cotypist\.sock|cotypistPreviousInputSourceID' app scripts local-skills references .github README.md ROUTER.md AGENTS.md | wc -l
15
$ rg -l '^import AIElementsSwift' app --glob '*.swift' -g '!ai-elements-swift/**' | wc -l
22 (before child 004)
```

Live re-measurement at the child start head 14b282a9 on 2026-12-21 matched the planning counts exactly, so no deviation is recorded: three files in `app/cotypist-input-method`, the clang sources at `app/scripts/build_native_app.sh` line 439 (the planning note named line 437 before later children shifted lines), 15 files matching the broad reference pattern and 10 matching the literal `cotypist-input-method` path. The map of the move and every reference update is in `scratch/rename-map.md`.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- `git mv` the three files `main.m`, `CotypistController.m` and `README.md` from `app/cotypist-input-method/` to `app/native/sources/cotypist-input-method/`. The folder name `cotypist-input-method` carries no old token and stays.
- Update `app/scripts/build_native_app.sh` line 437 to `$ROOT/native/sources/cotypist-input-method/main.m` and `$ROOT/native/sources/cotypist-input-method/CotypistController.m`, line 438 output binary, lines 432 and 565 and 768 helper bundle path, and the staged helper Info.plist keys that carry `OldnameSupportDirectoryName`, `OldnameCotypist` and the connection name. The final helper identity values are finalized in child 007, this child updates paths and uses the renamed source folder so the compile path and helper references do not break.
- Update the convention checker `scripts/checks/convention_check.py` app roots and `expected_spdx_identifiers` handling so the input method sources under `native/sources/cotypist-input-method` are checked, and update `exclusions.txt` only if a generated or vendored file enters the path. Remove the old root entry `cotypist-input-method` from the app roots list.
- Update `app/README.md`, `app/ARCHITECTURE.md`, the two catalog entries `app/feature-catalog/typing-suggestions/cotypist-shaping.md` and `cotypist-suggestions.md` with their updated anchors, the local skill `graph-metadata.json` path markers and `SKILL.md`, and `references/history-and-open-items.md` timeline with a dated entry.
- Update the helper path constants in `app/native/sources/native-app/cotypist-service.swift` (`Contents/Library/Input Methods/...` and executable name), `cotypist-setup.swift` and `test_packaged_cli.sh` for the moved source folder and helper location using the intermediate helper names that exist before child 007. The final helper identity names (`TranscriberCotypist.app`, executable `TranscriberCotypist`, `com.skilled.transcriber.inputmethod.Cotypist`) are applied by child 007 as an explicit helper alignment task.
- Verify the helper compiles and signs inside the staged app and that the packaged CLI test expects the new helper path.

**Ordering:** This child builds before child 006. At this child's head the agent skill still lives at the repository root (`SKILL.md`, `ROUTER.md`, `references/` and the library scripts) and the code skill at `local-skills/local-skilled-transcriber/`. The paths `local-skills/local-skilled-transcriber/graph-metadata.json`, `local-skills/local-skilled-transcriber/SKILL.md`, root `SKILL.md` and `references/history-and-open-items.md` in this child name those pre-006 locations. Child 006 moves the agent skill to `sk-cli--skilled-transcriber/` and the code skill to `sk-code--skilled-transcriber/` at the repository root and carries these references to the new paths.

### Out of Scope

- Renaming the helper bundle identifier `com.skilled.transcriber.inputmethod.Cotypist`, executable and Info.plist identity keys. Child 007 owns all on-disk and bundle identity strings.
- Editing `CotypistController.m` logic or changing the `cotypist.sock` protocol. Child 007 changes the peer requirement and support directory key as part of the identity migration.
- Any other app source or design-system change.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/cotypist-input-method/{main.m,CotypistController.m,README.md}` to `app/native/sources/cotypist-input-method/` | Move | Three files move with `git mv` |
| `app/scripts/build_native_app.sh` | Modify | Clang source paths and helper references to the new folder |
| `scripts/checks/convention_check.py`, `scripts/checks/exclusions.txt` | Modify | App root and exclusion paths |
| `app/native/sources/native-app/cotypist-service.swift`, `cotypist-setup.swift`, `cotypist-socket-server.swift` | Modify | Helper path and queue label path references at moved source folder, intermediate helper names, final identity names left to child 007 |
| `app/scripts/test_packaged_cli.sh` | Modify | Packaged helper path |
| `app/README.md`, `app/ARCHITECTURE.md` | Modify | Folder table and architecture input method path |
| `app/feature-catalog/typing-suggestions/cotypist-shaping.md`, `cotypist-suggestions.md` | Modify | Source file paths and anchors |
| `local-skills/local-skilled-transcriber/graph-metadata.json`, `SKILL.md`, `references/history-and-open-items.md` | Modify | Path markers and dated timeline entry |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement | Verification | Priority |
|----|-------------|--------------|----------|
| R-001 | Move `main.m`, `CotypistController.m` and `README.md` from `app/cotypist-input-method/` to `app/native/sources/cotypist-input-method/` with `git mv`. The old folder is gone, the three files keep executable mode and content except the `README.md` path text updated to the new folder. `ls app/*/sources/cotypist-input-method/CotypistController.m` resolves from repository root. | `test ! -e app/cotypist-input-method` exits 0, `test -f app/native/sources/cotypist-input-method/CotypistController.m` exits 0 and `ls app/*/sources/cotypist-input-method/CotypistController.m` prints the path | P0 |
| R-002 | Update `app/scripts/build_native_app.sh`: the `xcrun clang` line compiles `$ROOT/native/sources/cotypist-input-method/main.m` and `CotypistController.m`, the output and helper path use the new name once child 007 lands it, and `grep -n 'cotypist-input-method'` shows only the new path. Keep the SwiftPM exclusion note accurate because the helper is compiled by clang and is not a SwiftPM target, and no `Package.swift` target points at `sources/cotypist-input-method`. | `rg -n 'cotypist-input-method' app/scripts/build_native_app.sh` prints only `native/sources/cotypist-input-method` lines and `rg -n 'cotypist-input-method' app/native/Package.swift` prints no line | P0 |
| R-003 | Update the helper path and wiring in `app/native/sources/native-app/cotypist-service.swift`, `cotypist-setup.swift`, `cotypist-socket-server.swift` and `app/scripts/test_packaged_cli.sh` for the moved source folder and helper location using the intermediate helper names that exist before child 007. This child does not apply the final helper identity names: child 007 owns the final-name alignment to `com.skilled.transcriber.inputmethod.Cotypist`, `TranscriberCotypist.app` and executable `TranscriberCotypist` in the same change as the rest of the `com.skilled.transcriber` identity. | `rg 'cotypist-input-method'` in app native sources and scripts resolves only to the moved folder, the staged helper path in `test_packaged_cli.sh` matches the helper built at this child, and no final helper name assertion is required before child 007 | P0 |
| R-004 | Update the convention checker roots and exclusions: remove `cotypist-input-method` from `APP_ROOTS` and `exclusions.txt` old path, add the new path under the native source root so the C and Objective-C files are checked by `convention_check.py`, and update `expected_spdx_identifiers` and fixtures in `scripts/checks/test_convention_check.py` for any path-specific spdx expectation. | `python3 -I -B scripts/checks/convention_check.py app` reports `violations=0` and `python3 -I -m unittest discover -s scripts/checks -p 'test_*.py'` passes all 119 tests | P1 |
| R-005 | Update the 15 referencing files: `app/README.md`, `app/ARCHITECTURE.md` folder tree and links, `app/feature-catalog/typing-suggestions/cotypist-shaping.md`, `app/feature-catalog/typing-suggestions/cotypist-suggestions.md`, `local-skills/local-skilled-transcriber/graph-metadata.json` path markers, `local-skills/local-skilled-transcriber/SKILL.md`, `references/history-and-open-items.md` with a dated 2026-12-19 line recording the move and its proof, and the `README.md` link if present. Update catalog anchors to the new line positions. | `python3 -I -B scripts/checks/check_catalog_anchors.py --catalog app/feature-catalog --root app --features app/maintenance/features.tsv` reports violations at or below 40 and `check_playbook_scenarios.py` reports violations 0 | P1 |
| R-006 | Prove the bundled input method builds and installs: run `scripts/app.sh build`, confirm the staged app holds the helper at `Contents/Library/Input Methods/` with its Info.plist, executable permission, signature and `InputMethodConnectionName`, and run `test_packaged_cli.sh` against the staged app. Run two full gate runs. Record the helper path, `codesign -dv` team and plist keys in `scratch/input-method-build.md`. | Build prints its `ok` line, `codesign --verify --deep --strict` on the staged helper exits 0, `test_packaged_cli.sh` exits 0, and both gates print zero failures at equal counts | P0 |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The three input method files live at `app/native/sources/cotypist-input-method/` and `app/cotypist-input-method` is gone.
- **SC-002**: The clang build step compiles from the new path and no `Package.swift` target points at it.
- **SC-003**: The convention checker exclusion, app README, architecture, two catalog entries, local skill metadata and history reference point at the new path.
- **SC-004**: The staged app carries the signed helper and the packaged CLI test passes.
- **SC-005**: Both gates and strict validation pass with the helper present.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Build script path typo breaks helper compilation | High | Update both source paths and output in one change, build and inspect the staged Info.plist and codesign output |
| Risk | Convention checker walks the moved C files and reports header violations | Medium | Keep the existing licence headers and verify `convention_check.py app` reports `violations=0`. Add exclusion only for a proven generated or vendored file |
| Risk | Swift and Objective-C peer constants diverge on the support directory key | High | Child 007 updates both sides and the migration test covers the bundled helper. This child keeps the rename aligned |
| Risk | Old helper bundle or socket is copied during install | High | Never copy a socket, re-register and re-enable deliberately after install, check Unix path length under the new support folder in child 007 |
| Dependency | Child 002 path rename and child 007 identity migration | Green after 002, 007 pending | Build the move after 002, align final helper names when 007 lands, and record the intermediate helper name |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

### Compilation flow

`app/scripts/build_native_app.sh` runs `xcrun clang` with Cocoa, InputMethodKit and Security frameworks over `app/native/sources/cotypist-input-method/main.m` and `CotypistController.m`, writes the helper executable into `Contents/Library/Input Methods/<Helper>.app/Contents/MacOS/<Executable>`, writes the `en.lproj/InfoPlist.strings` and Info.plist with `InputMethodConnectionName`, `TISInputSourceID`, component input mode dictionary, `TranscriberSupportDirectoryName` and `LSBackgroundOnly`, signs it with the app identity and deep-verifies the bundle. The helper is not a SwiftPM target and SwiftPM must not discover it as one. The socket lives in the new support directory as `cotypist.sock`. The helper never touches a socket in the old support directory.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive planning run:

1. The three files keep their names `main.m`, `CotypistController.m` and `README.md` and move under `app/native/sources/cotypist-input-method/`.
2. Child 005 wires the moved helper with its intermediate names and child 007 aligns the final identity names `com.skilled.transcriber.inputmethod.Cotypist`, `TranscriberCotypist.app`, executable `TranscriberCotypist` and connection `${COTYPIST_ID}_Connection`.
3. The socket file name stays `cotypist.sock` inside the new support folder, and no old socket is copied or removed.
4. The convention checker checks the moved C files. No exclusion is added unless a file is proven generated or vendored.
5. Update the two typing suggestion catalog entries and their anchors, even if only paths change.

Open questions for the operator: none blocking.
<!-- /ANCHOR:questions -->
