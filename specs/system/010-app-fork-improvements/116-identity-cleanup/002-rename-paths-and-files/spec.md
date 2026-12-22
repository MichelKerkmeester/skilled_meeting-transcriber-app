---
title: "Feature Specification: Phase 002: rename paths and files"
description: "Rename the package tree, modules folders, Xcode spec, 118 file basenames, design-system and app assets, the design-system HTML, the SPM cache script and entitlements off oldname and fork with one deterministic collision-checked map, intermediate git moves and parity proof, and update every path reference."
trigger_phrases:
  - "rename paths and files"
  - "oldname prefix removal"
  - "path rename map"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 002: rename paths and files

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator amendment A2 "get rid of the oldname- prefix on every file asset, code, etc" and A7 path scope |
| **Status** | Done: closed on 2026-12-21 in the identity lane at head `c6b56cbf`, build and both gates green, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-19 |
| **Branch** | `identity-002` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | `system/010-app-fork-improvements/116-identity-cleanup` |
| **Phase** | 002 of 008, builds after 001-relocate-fork-layer |
| **Predecessor** | 001-relocate-fork-layer |
| **Successor** | 003-rename-code-identifiers |
| **Handoff Criteria** | All 9 directory names and 118 file basenames with `oldname` or `fork` outside `specs/` are renamed with a deterministic map and parity proof, 0 tracked paths outside `specs/` match `oldname` or `fork` case-insensitively, no collision exists after Unicode NFC and case folding, and every path reference in code, manifests, scripts, docs and catalogs resolves. Build and both gates pass and strict validation prints `RESULT: PASSED` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

At head `fb963158`, 1119 tracked paths outside `specs/` contain `oldname` or `fork`, 1104 with `oldname`, 17 with `fork` and 2 both. 118 files have an old token in the basename. Nine directory names carry the old tokens: `fork`, `oldname-native`, `oldname-native-app`, `oldname-native-app-shell`, `oldname-core`, `oldname-cli`, `oldname-llm`, `oldname-tests` and `oldname-xcode`. Assets and files add `oldname.icns`, `oldname_app_icon.png`, `oldname-export-logo.png`, `oldname-github-ss.png`, `oldname-readme-og.jpg`, 10 brand assets, `oldname-design-system.html`, `oldname_spm_cache.sh`, `Oldname.entitlements`, `OldnameLocalOnly.entitlements`, two fork test files and 96 Swift files. The `land-116` loop check fails any tracked path outside `specs/` that still carries either token, with no exception list.

### Purpose

Apply one deterministic, collision-checked rename across the frozen tree, move every old path to its new path with `git mv` using intermediate commits for case-only moves, update every reference in code, configs, scripts, docs and catalogs, and prove set parity, zero collisions and zero old tracked paths.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At planning head fb963158
$ git ls-files | grep -v '^specs/' | grep -icE 'oldname|fork'
1119
$ git ls-files | grep -v '^specs/' | grep -ic oldname
1104
$ git ls-files | grep -v '^specs/' | grep -ic fork
17
$ git ls-files | grep -v '^specs/' | awk -F/ '{for(i=1;i<NF;i++){s[$i]=1}} END{for(k in s) if(tolower(k) ~ /oldname|fork/) print k}' | sort
fork
oldname-cli
oldname-core
oldname-llm
oldname-native
oldname-native-app
oldname-native-app-shell
oldname-tests
oldname-xcode
$ git ls-files | grep -v '^specs/' | awk -F/ '{b=$NF} tolower(b) ~ /oldname|fork/ {print}' | wc -l
118
$ git ls-files 'app/**/*.swift' | awk -F/ '{if (tolower($NF) ~ /oldname/) print}' | wc -l
96
```

Deviation recorded at execution on 2026-12-21: the block above measured the planning head `fb963158`. The rename map was generated against the live tree at `e757bf2e`, where the same commands print 1244 tracked paths outside `specs/` carrying `oldname` or `fork` and 230 renamed basenames, because later work landed between planning and the lane. The pure move commit `6b52a4ea` shows exactly 1244 rename entries at 100 percent similarity, the collision check prints 0 collisions after Unicode NFC and case folding over 3237 tracked paths, and 88 symlink targets were retargeted because eight links keep their name but point into a renamed directory. The task, checklist and acceptance evidence name the live counts.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Rename directories with `git mv` on the frozen tree: `app/oldname-native` to `app/native`, `app/native/sources/oldname-native-app` to `app/native/sources/native-app`, `oldname-native-app-shell` to `native-app-shell`, `oldname-core` to `transcriber-core`, `oldname-cli` to `transcriber-cli`, `oldname-llm` to `transcriber-llm`, `app/native/tests/oldname-tests` to `app/native/tests/transcriber-tests`, and `app/oldname-xcode` to `app/xcode`.
- Rename the 118 basenames with a deterministic map: 96 Swift files strip `oldname-` or `oldname` where safe (`oldname-theme.swift` to `theme.swift`, `oldname-controller.swift` to `controller.swift`, `oldname-cli.swift` to `cli.swift`, `oldname-zoom-tests.swift` to `zoom-tests.swift`), 2 fork tests (`fork-branding-tests.swift` to `branding-tests.swift`, `fork-query-plan-tests.swift` to `query-plan-tests.swift`), assets (`oldname.icns` to `app.icns`, `oldname_app_icon.png` to `app_icon.png`, `oldname-export-logo.png` to `export-logo.png`, `oldname-github-ss.png` to `github-ss.png`, `oldname-readme-og.jpg` to `readme-og.jpg`, brand `oldname-*.svg` and `oldname-icon.png` stripped of `oldname-`), `oldname-design-system.html` to `design-system.html`, `scripts/oldname_spm_cache.sh` to `scripts/spm_cache.sh`, `Oldname.entitlements` to `App.entitlements`, and `OldnameLocalOnly.entitlements` to `LocalOnly.entitlements`.
- Write the generated path map to `scratch/path-rename-map.tsv` and the parity report to `scratch/path-rename-parity.md`.
- Update all path references in `app/native/Package.swift`, `app/xcode/project.yml`, `app/scripts/*.sh`, `scripts/app.sh`, `scripts/gate-config.sh`, `scripts/check_licenses.sh`, `scripts/checks/exclusions.txt`, `scripts/checks/test_*.py`, `.gitignore`, `.github/workflows/`, docs, references, feature catalog entries and playbook scenarios.
- Move the files tracked under `app/fork/conversion` to `scripts/checks` only where child 001's paths land, and ensure no other `app/fork` path remains.

**Ordering:** This child builds before child 006. At this child's head the agent skill still lives at the repository root (`SKILL.md`, `ROUTER.md`, `references/`, `feature-catalog/`, `manual-testing-playbook/`) and the code skill at `local-skills/local-skilled-transcriber/`. The root skill paths in this child name those pre-006 locations. Child 006 moves the agent skill to `sk-cli--skilled-transcriber/` and the code skill to `sk-code--skilled-transcriber/` at the repository root and carries these references to the new paths.

### Out of Scope

- Changing Swift symbol, module, product or type names. Child 003 owns those, including imports and target names. This child changes `path:` entries and file paths only.
- Changing on-disk bundle identifiers, defaults keys, database name or Keychain strings. Child 007 owns those.
- Changing file content beyond path references and physical file names. No file body may change semantics.
- Deleting `app/ai-elements-swift/` or moving `app/cotypist-input-method/`. Children 004 and 005 own those folders.
- Editing specs. The path scan excludes `specs/`.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/oldname-native/**` to `app/native/**` | Move | Directory move plus target source and test directory moves |
| `app/oldname-xcode/project.yml` to `app/xcode/project.yml` | Move | Paths updated to `../native` and `../native/sources/native-app-shell` |
| `app/scripts/oldname_spm_cache.sh` to `app/scripts/spm_cache.sh` | Move and modify | Script name and internal path references |
| `app/scripts/Oldname.entitlements` to `App.entitlements`, `OldnameLocalOnly.entitlements` to `LocalOnly.entitlements` | Move | Entitlement file names and all build script references |
| `app/assets/oldname*`, `app/design-system/assets/brand/oldname*`, `app/design-system/oldname-design-system.html` | Move | Asset and HTML renames |
| `app/native/sources/**/oldname-*.swift`, `app/native/tests/transcriber-tests/oldname-*.swift`, `fork-*-tests.swift` | Move | 98 Swift source and test basenames |
| `app/native/sources/native-app/resources/oldname-export-logo.png` | Move | Resource renamed and `Package.swift` resource copy list updated |
| `app/native/Package.swift`, `app/scripts/build_native_app.sh`, `app/scripts/*.sh`, `scripts/app.sh`, `scripts/check_licenses.sh` | Modify | Path references |
| `app/feature-catalog/**/*.md`, `app/manual-testing-playbook/**/*.md`, `references/**/*.md`, `app/ARCHITECTURE.md`, `app/README.md`, `README.md`, `.github/**` | Modify | Path references updated mechanically |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement | Verification | Priority |
|----|-------------|--------------|----------|
| R-001 | Rename the 9 directory names with `git mv` and intermediate moves where a move is case-only or needs two steps: `app/oldname-native` to `app/native` with `sources/native-app`, `sources/native-app-shell`, `sources/transcriber-core`, `sources/transcriber-cli`, `sources/transcriber-llm`, `tests/transcriber-tests`, and `app/oldname-xcode` to `app/xcode`. Update every `path:` in `Package.swift`, `project.yml`, `scripts/build_native_app.sh`, `scripts/app.sh`, `scripts/check_licenses.sh`, `.gitignore`, `checkers` and docs. | `test -d app/native/sources/native-app && test -d app/native/sources/native-app-shell && test -d app/native/sources/transcriber-core && test -d app/native/sources/transcriber-cli && test -d app/native/sources/transcriber-llm && test -d app/native/tests/transcriber-tests && test -d app/xcode` exits 0 and `rg 'oldname-native\|oldname-xcode'` in live code and manifests returns no unresolved path | P0 |
| R-002 | Rename all 118 tracked file basenames containing `oldname` or `fork` outside `specs/` with the deterministic prefix-strip and explicit exception map. The 96 Swift files strip `oldname-`, the two fork tests become `branding-tests.swift` and `query-plan-tests.swift`, `oldname.icns` to `app.icns`, `oldname_app_icon.png` to `app_icon.png`, `oldname-export-logo.png` to `export-logo.png`, `oldname-github-ss.png` to `github-ss.png`, `oldname-readme-og.jpg` to `readme-og.jpg`, `oldname-design-system.html` to `design-system.html`, `oldname_spm_cache.sh` to `spm_cache.sh`, `Oldname.entitlements` to `App.entitlements`, `OldnameLocalOnly.entitlements` to `LocalOnly.entitlements`, and the 10 brand assets lose `oldname-` or `oldname-`. Verify with the generated map that 118 old basenames map to 118 new basenames. | `git ls-files \| grep -v '^specs/' \| awk -F/ '{b=$NF} tolower(b) ~ /oldname\|fork/' \| wc -l` prints 0 and `wc -l scratch/path-rename-map.tsv` prints at least 118 plus directory rows | P0 |
| R-003 | Run one deterministic rename generator over the frozen pre-116 tree. Record every old path and new path in `scratch/path-rename-map.tsv`, check collisions on the target basenames inside each directory after Unicode NFC normalization and case folding, including unprefixed names, and write set parity (`old set minus new set` and `new set minus old set` both empty) and collision proof to `scratch/path-rename-parity.md`. Use intermediate `git mv` commits for case-only changes and never rewrite file bodies inside the rename commit. | Generator exits 0, parity sets are empty, collision report has 0 rows, and `git diff --summary` on the move commit shows only rename entries | P0 |
| R-004 | Update every path reference outside `specs/`: `Package.swift` resource names and target paths, `project.yml` package and source paths, `scripts/build_native_app.sh` (package dir, local-vqe, icons, CLI binary, entitlements, app bundle), `scripts/app.sh`, `scripts/check_licenses.sh`, `scripts/checks/exclusions.txt`, `scripts/checks/test_*.py` fixtures, `scripts/spm_cache.sh`, `.gitignore`, `.github/workflows/`, `README.md`, `ROUTER.md`, `AGENTS.md`, `app/README.md`, `app/ARCHITECTURE.md`, `app/docs/`, `app/design-system/README.md`, `app/design-system/DESIGN.md`, `references/`, `app/feature-catalog/` and `app/manual-testing-playbook/`. Keep historical changelog and history entries as reviewed evidence. | `rg -n 'app/oldname-native\|app/oldname-xcode\|oldname-native/\|oldname-xcode/\|oldname-.*\\.swift\|oldname\\.icns\|oldname-design-system\|oldname_spm_cache\|OldnameLocalOnly\|Oldname\\.entitlements'` outside `specs/` returns only the reviewed compatibility and historical exception rows | P0 |
| R-005 | Check every rename target against case-insensitive and Unicode-normalized namespace collisions and against Swift file name uniqueness in its target folder. The prefix-strip rule has 0 collisions on the measured tree. Record that result and fail the build if a later file introduces one. The two fork tests and all assets get explicit mapping rows so no fallback guess is needed. | The collision check script exits 0 over all 2919 tracked paths outside specs and prints `collisions=0` | P1 |
| R-006 | Keep the build green after the moves. `app/native/Package.swift` compiles, `app/xcode/project.yml` generates the Xcode project if `xcodegen` is present, `scripts/build_native_app.sh` builds, previews build, and the four checkers run over the new paths at or below the recorded baselines (catalog anchors 40 or fewer, playbook 0, convention 0, README images clean after index Head alignment). Update `exclusions.txt` to the renamed paths (`native/sources/transcriber-core/qwen3-asr/`, `native/sources/transcriber-llm/`, `native/sources/gemma-audio-evaluation/`, `native/sources/native-app/whisper-preview-segment-seeker.swift`). | Build prints its `ok` line, both gates pass at equal counts, and the four checker outputs are recorded in scratch | P0 |
| R-007 | Verify the final tracked path scan, symlink destination scan and stale path scan. Run the loop `land-116` path expression locally: `git ls-files \| grep -v '^specs/' \| grep -i -E 'oldname\|fork' \| wc -l` prints 0. Run a NUL-safe scan over every symlink target and prove every link resolves to a real file. Update `scripts/check_licenses.sh` expected paths for renamed directories, keeping its Lucide cleanup for child 004 or closing it here if it is the only caller. | Path scan prints 0, symlink scan prints `broken=0`, and `bash scripts/check_licenses.sh` reports no missing renamed path | P0 |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: 9 directory names and 118 file basenames are renamed with a recorded deterministic map and parity proof.
- **SC-002**: `git ls-files` outside `specs/` shows 0 paths matching `oldname` or `fork` case-insensitively.
- **SC-003**: 0 collisions exist after Unicode NFC and case folding, including unprefixed files.
- **SC-004**: Every path reference in code, manifests, scripts, docs and catalogs resolves and the build, both gates and the four checkers pass at or below baseline.
- **SC-005**: Symlink destinations resolve and no old path remains outside reviewed history and the compatibility map.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Prefix stripping collides with an existing file in the same folder | High | Run the collision check over the whole tree before moving. Abort and choose a reviewed explicit name on any collision |
| Risk | Moving 1085 files under `app/oldname-native` while 003 renames symbols on top | High | Land 002 as pure moves plus path reference updates, no symbol changes, and build from that frozen clean commit before 003 |
| Risk | `scripts/checks/test_*.py` fixtures hardcode old `oldname-native` sample paths | Medium | Update all fixtures in this child and run the 119 tests |
| Risk | Historical changelog and `references/history-and-open-items.md` mention old paths | Medium | Keep historical text as evidence, list it in the reviewed exception list, never rewrite history text |
| Dependency | Child 001 moves `scripts/fork.sh` and `app/fork` data first | Green | Build after 001 and use `scripts/app.sh` and `scripts/checks` in path updates |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

### Path map targets

| Old | New |
|-----|-----|
| `app/oldname-native/` | `app/native/` |
| `app/native/sources/oldname-native-app/` | `app/native/sources/native-app/` |
| `app/native/sources/oldname-native-app-shell/` | `app/native/sources/native-app-shell/` |
| `app/native/sources/oldname-core/` | `app/native/sources/transcriber-core/` |
| `app/native/sources/oldname-cli/` | `app/native/sources/transcriber-cli/` |
| `app/native/sources/oldname-llm/` | `app/native/sources/transcriber-llm/` |
| `app/native/tests/oldname-tests/` | `app/native/tests/transcriber-tests/` |
| `app/oldname-xcode/` | `app/xcode/` |
| `scripts/oldname_spm_cache.sh` | `scripts/spm_cache.sh` |
| `app/assets/oldname.icns` | `app/assets/app.icns` |
| `app/assets/oldname_app_icon.png` | `app/assets/app_icon.png` |
| `app/design-system/oldname-design-system.html` | `app/design-system/design-system.html` |
| `app/scripts/Oldname.entitlements` | `app/scripts/App.entitlements` |
| `app/scripts/OldnameLocalOnly.entitlements` | `app/scripts/LocalOnly.entitlements` |

Every other old basename follows prefix stripping with an explicit exception row in the map. Product names, module names, Swift symbols, bundle identifiers and on-disk data names are deliberately left for children 003 and 007 so each commit has one reviewable purpose.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive planning run:

1. Target directory names follow the advisor suggestion `native/` and `sources/native-app/`, with the matching module names in child 003.
2. Files strip `oldname-` or `oldname_` from the basename without a replacement prefix where the stripped name is collision-free, which holds for all 118 measured files.
3. Exception file names are `app.icns`, `app_icon.png`, `LocalOnly.entitlements`, `App.entitlements`, `design-system.html` and `spm_cache.sh`.
4. Historical records stay unchanged as evidence. All live docs and current catalog entries update to the new paths.
5. `app/cotypist-input-method` and `app/ai-elements-swift` stay at their old paths until children 004 and 005 move or delete them.

Open questions for the operator: none blocking.
<!-- /ANCHOR:questions -->
