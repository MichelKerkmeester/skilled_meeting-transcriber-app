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
| **Status** | Planned: child planned in the identity lane on 2026-12-19, build not started |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, tests and command outputs named below, all pending the build |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R-001 | Given the tree at the child predecessor head, When the change and its verification run, Then Rename the 9 directory names with `git mv` and intermediate moves where a move is case-only or needs two steps: `app/muesli-native` to `app/native` with `sources/native-app`, `sources/native-app-shell`, `sources/transcriber-core`, `sources/transcriber-cli`, `sources/transcriber-llm`, `tests/transcriber-tests`, and `app/muesli-xcode` to `app/xcode`. Update every `path:` in `Package.swift`, `project.yml`, `scripts/build_native_app.sh`, `scripts/app.sh`, `scripts/check_licenses.sh`, `.gitignore`, `checkers` and docs. | `test -d app/native/sources/native-app && test -d app/native/sources/native-app-shell && test -d app/native/sources/transcriber-core && test -d app/native/sources/transcriber-cli && test -d app/native/sources/transcriber-llm && test -d a... | Unmet | - |
| AC-002 | R-002 | Given the tree at the child predecessor head, When the change and its verification run, Then Rename all 118 tracked file basenames containing `muesli` or `fork` outside `specs/` with the deterministic prefix-strip and explicit exception map. The 96 Swift files strip `muesli-`, the two fork tests become `branding-tests.swift` and `query-plan-tests.swift`, `muesli.icns` to `app.icns`, `muesli_app_icon.png` to `app_icon.png`, `muesli-export-logo.png` to `export-logo.png`, `muesli-github-ss.png` to `github-ss.png`, `muesli-readme-og.jpg` to `readme-og.jpg`, `muesli-design-system.html` to `design-system.html... | `git ls-files \ | Unmet | - |
| AC-003 | R-003 | Given the tree at the child predecessor head, When the change and its verification run, Then Run one deterministic rename generator over the frozen pre-116 tree. Record every old path and new path in `scratch/path-rename-map.tsv`, check collisions on the target basenames inside each directory after Unicode NFC normalization and case folding, including unprefixed names, and write set parity (`old set minus new set` and `new set minus old set` both empty) and collision proof to `scratch/path-rename-parity.md`. Use intermediate `git mv` commits for case-only changes and never rewrite file bodies inside the... | Generator exits 0, parity sets are empty, collision report has 0 rows, and `git diff --summary` on the move commit shows only rename entries | Unmet | - |
| AC-004 | R-004 | Given the tree at the child predecessor head, When the change and its verification run, Then Update every path reference outside `specs/`: `Package.swift` resource names and target paths, `project.yml` package and source paths, `scripts/build_native_app.sh` (package dir, local-vqe, icons, CLI binary, entitlements, app bundle), `scripts/app.sh`, `scripts/check_licenses.sh`, `scripts/checks/exclusions.txt`, `scripts/checks/test_*.py` fixtures, `scripts/spm_cache.sh`, `.gitignore`, `.github/workflows/`, `README.md`, `ROUTER.md`, `AGENTS.md`, `app/README.md`, `app/ARCHITECTURE.md`, `app/docs/`, `app/design-... | `rg -n 'app/muesli-native\ | Unmet | - |
| AC-005 | R-005 | Given the tree at the child predecessor head, When the change and its verification run, Then Check every rename target against case-insensitive and Unicode-normalized namespace collisions and against Swift file name uniqueness in its target folder. The prefix-strip rule has 0 collisions on the measured tree. Record that result and fail the build if a later file introduces one. The two fork tests and all assets get explicit mapping rows so no fallback guess is needed. | The collision check script exits 0 over all 2919 tracked paths outside specs and prints `collisions=0` | Unmet | - |
| AC-006 | R-006 | Given the tree at the child predecessor head, When the change and its verification run, Then Keep the build green after the moves. `app/native/Package.swift` compiles, `app/xcode/project.yml` generates the Xcode project if `xcodegen` is present, `scripts/build_native_app.sh` builds, previews build, and the four checkers run over the new paths at or below the recorded baselines (catalog anchors 40 or fewer, playbook 0, convention 0, README images clean after index Head alignment). Update `exclusions.txt` to the renamed paths (`native/sources/transcriber-core/qwen3-asr/`, `native/sources/transcriber-llm/`... | Build prints its `ok` line, both gates pass at equal counts, and the four checker outputs are recorded in scratch | Unmet | - |
| AC-007 | R-007 | Given the tree at the child predecessor head, When the change and its verification run, Then Verify the final tracked path scan, symlink destination scan and stale path scan. Run the loop `land-116` path expression locally: `git ls-files \ | grep -v '^specs/' \ | Unmet | - |
| AC-008 | R-007 | Given the finished child tree, When strict validation and done-check run, Then strict validation prints `RESULT: PASSED` and `scripts/done-check.sh` has no automated FAIL except operator manual rows | `validate.sh PKT --strict --no-recursive` output and `scratch/done-check.log` | Unmet | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Closeable: No. The packet is planned and every build criterion is Unmet. Manual operator checks stay the operator to run after an install.
<!-- /ANCHOR:closure -->
