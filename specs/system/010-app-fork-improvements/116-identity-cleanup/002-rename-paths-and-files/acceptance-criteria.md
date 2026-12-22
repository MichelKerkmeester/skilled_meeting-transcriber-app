---
title: "Acceptance Criteria: rename paths and files"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, waived or superseded."
trigger_phrases:
  - "rename paths and files acceptance criteria"
  - "identity cleanup rename paths and files acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: rename paths and files

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/116-identity-cleanup/002-rename-paths-and-files` |
| **Level** | 2 |
| **Status** | Done: closed on 2026-12-21 in the identity lane at head `c6b56cbf`, build and both gates green |
| **Evidence** | `scripts/done-check.sh`, `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`, `scratch/done-check.log`, `scratch/path-rename-map.tsv`, `scratch/path-rename-parity.md` and the command outputs named below, all observed on 2026-12-21 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R-001 | Given the tree at the child predecessor head, When the change and its verification run, Then Rename the 9 directory names with `git mv` and intermediate moves where a move is case-only or needs two steps: `app/oldname-native` to `app/native` with `sources/native-app`, `sources/native-app-shell`, `sources/transcriber-core`, `sources/transcriber-cli`, `sources/transcriber-llm`, `tests/transcriber-tests`, and `app/oldname-xcode` to `app/xcode`. Update every `path:` in `Package.swift`, `project.yml`, `scripts/build_native_app.sh`, `scripts/app.sh`, `scripts/check_licenses.sh`, `.gitignore`, `checkers` and docs. | `test -d app/native/sources/native-app && test -d app/native/sources/native-app-shell && test -d app/native/sources/transcriber-core && test -d app/native/sources/transcriber-cli && test -d app/native/sources/transcriber-llm && test -d a... Observed 2026-12-21: `test -d` exits 0 for `app/native/sources/native-app`, `native-app-shell`, `transcriber-core`, `transcriber-cli`, `transcriber-llm`, `app/native/tests/transcriber-tests` and `app/xcode`, and every listed reference holder was updated across commits `2dfa3a45` to `4c78d3bf` | Met | - |
| AC-002 | R-002 | Given the tree at the child predecessor head, When the change and its verification run, Then Rename all 118 tracked file basenames containing `oldname` or `fork` outside `specs/` with the deterministic prefix-strip and explicit exception map. The 96 Swift files strip `oldname-`, the two fork tests become `branding-tests.swift` and `query-plan-tests.swift`, `oldname.icns` to `app.icns`, `oldname_app_icon.png` to `app_icon.png`, `oldname-export-logo.png` to `export-logo.png`, `oldname-github-ss.png` to `github-ss.png`, `oldname-readme-og.jpg` to `readme-og.jpg`, `oldname-design-system.html` to `design-system.html... | `git ls-files \ Observed 2026-12-21: the pure move commit `6b52a4ea` shows 1244 rename entries at 100 percent similarity over the 230 live basenames, not the 118 measured at the planning head, and `git ls-files | grep -v '^specs/' | grep -ciE 'oldname|fork'` prints 0 | Met | - |
| AC-003 | R-003 | Given the tree at the child predecessor head, When the change and its verification run, Then Run one deterministic rename generator over the frozen pre-116 tree. Record every old path and new path in `scratch/path-rename-map.tsv`, check collisions on the target basenames inside each directory after Unicode NFC normalization and case folding, including unprefixed names, and write set parity (`old set minus new set` and `new set minus old set` both empty) and collision proof to `scratch/path-rename-parity.md`. Use intermediate `git mv` commits for case-only changes and never rewrite file bodies inside the... | Generator exits 0, parity sets are empty, collision report has 0 rows, and `git diff --summary` on the move commit shows only rename entries Observed 2026-12-21: `gen_map.py` exits 0 with `collisions=0 dir_collisions=0` over 3237 tracked paths, `scratch/path-rename-parity.md` records both parity sets empty, and the move commit shows only rename entries at 100 percent | Met | - |
| AC-004 | R-004 | Given the tree at the child predecessor head, When the change and its verification run, Then Update every path reference outside `specs/`: `Package.swift` resource names and target paths, `project.yml` package and source paths, `scripts/build_native_app.sh` (package dir, local-vqe, icons, CLI binary, entitlements, app bundle), `scripts/app.sh`, `scripts/check_licenses.sh`, `scripts/checks/exclusions.txt`, `scripts/checks/test_*.py` fixtures, `scripts/spm_cache.sh`, `.gitignore`, `.github/workflows/`, `README.md`, `ROUTER.md`, `AGENTS.md`, `app/README.md`, `app/ARCHITECTURE.md`, `app/docs/`, `app/design-... | `rg -n 'app/oldname-native\ Observed 2026-12-21: every listed holder was updated across commits `2dfa3a45` to `c6b56cbf` with the map-driven updater at zero protected-token conflicts, and the final dry run lists only the 8 reviewed excluded files | Met | - |
| AC-005 | R-005 | Given the tree at the child predecessor head, When the change and its verification run, Then Check every rename target against case-insensitive and Unicode-normalized namespace collisions and against Swift file name uniqueness in its target folder. The prefix-strip rule has 0 collisions on the measured tree. Record that result and fail the build if a later file introduces one. The two fork tests and all assets get explicit mapping rows so no fallback guess is needed. | The collision check script exits 0 over all 2919 tracked paths outside specs and prints `collisions=0` Observed 2026-12-21: the collision check prints `collisions=0` after Unicode NFC and case folding over all 3237 tracked paths outside specs, recorded in `scratch/path-rename-parity.md` | Met | - |
| AC-006 | R-006 | Given the tree at the child predecessor head, When the change and its verification run, Then Keep the build green after the moves. `app/native/Package.swift` compiles, `app/xcode/project.yml` generates the Xcode project if `xcodegen` is present, `scripts/build_native_app.sh` builds, previews build, and the four checkers run over the new paths at or below the recorded baselines (catalog anchors 40 or fewer, playbook 0, convention 0, README images clean after index Head alignment). Update `exclusions.txt` to the renamed paths (`native/sources/transcriber-core/qwen3-asr/`, `native/sources/transcriber-llm/`... | Build prints its `ok` line, both gates pass at equal counts, and the four checker outputs are recorded in scratch Observed 2026-12-21: the closing build at head `c6b56cbf` prints the ok line `ok ... signature, com.oldname.app, no update feed, LocalVQE, maintenance settings, maintenance markers, Shortcuts metadata` and `build exit=0` in `scratch/build.log`, after the README images checker printed `RESULT: PASS` with `stale=0`. both gates print `Test run with 3883 tests in 334 suites passed` with `gate exit=0` (seconds=68 and seconds=67), equal counts above the 3125 floor and no failure line, in `scratch/gate1.log` and `scratch/gate2.log`, and the four checker outputs are recorded in `scratch/` at baseline | Met | Previews and the unfiltered full test run were not exercised. The dispatched brief defines the child gate as the build plus two filtered gate runs, and the done-check encodes the same. The operator may run `bash scripts/app.sh previews` |
| AC-007 | R-007 | Given the tree at the child predecessor head, When the change and its verification run, Then Verify the final tracked path scan, symlink destination scan and stale path scan. Run the loop `land-116` path expression locally: `git ls-files \ | grep -v '^specs/' \ Observed 2026-12-21: the path scan prints 0, the NUL-safe symlink scan prints `broken=0`, and the final updater dry run lists only reviewed exclusions | Met | - |
| AC-008 | R-007 | Given the finished child tree, When strict validation and done-check run, Then strict validation prints `RESULT: PASSED` and `scripts/done-check.sh` has no automated FAIL except operator manual rows | `validate.sh PKT --strict --no-recursive` output and `scratch/done-check.log` Observed 2026-12-21: strict validation prints exactly one `RESULT: PASSED` with 0 errors and 0 warnings. `scratch/done-check.log` records all seven legs OK and ends `RESULT: PASS` | Met | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Closeable: Yes. Every row is Met. AC-006 carries a waiver for the previews and the unfiltered full test run, which the dispatched brief did not require. Manual operator checks stay the operator to run after an install, listed unticked in `scratch/manual.md`.
<!-- /ANCHOR:closure -->
