---
title: "Checklist: rename paths and files"
description: "The working checklist for packet 116 child 002: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "rename paths and files checklist"
  - "identity cleanup rename paths and files checklist"
importance_tier: "important"
contextType: "general"
---

# Checklist: rename paths and files

One line per thing that must be true before packet 002 closes. A line is ticked only when the command or check beside it ran and its output was read. The packet is planned and every box starts open. The work lands locally on the build lane, is never pushed or installed, and operator manual and installed-app checks stay for the operator.

## Requirements

- [ ] CHK-001 R-001: Rename the 9 directory names with `git mv` and intermediate moves where a move is case-only or needs two steps: `app/muesli-native` to `app/native` with `sources/native-app`, `sources/native-app-shell`, `sources/transcriber-core`, `sources/transcriber-cli`, `sources/transcriber-llm`, `tests/transcriber-tests`, and `app/muesli-xcode` to `app/xcode`. Update... Met when built: `test -d app/native/sources/native-app && test -d app/native/sources/native-app-shell && test -d app/native/sources/transcriber-core && test -d app/native/sources/transcriber-cli && test -d app/nat....
- [ ] CHK-002 R-002: Rename all 118 tracked file basenames containing `muesli` or `fork` outside `specs/` with the deterministic prefix-strip and explicit exception map. The 96 Swift files strip `muesli-`, the two fork tests become `branding-tests.swift` and `query-plan-tests.swift`, `muesli.icns` to `app.icns`, `muesli_app_icon.png` to `app_icon.png`, `muesli-export-logo.png... Met when built: `git ls-files \.
- [ ] CHK-003 R-003: Run one deterministic rename generator over the frozen pre-116 tree. Record every old path and new path in `scratch/path-rename-map.tsv`, check collisions on the target basenames inside each directory after Unicode NFC normalization and case folding, including unprefixed names, and write set parity (`old set minus new set` and `new set minus old set` both... Met when built: Generator exits 0, parity sets are empty, collision report has 0 rows, and `git diff --summary` on the move commit shows only rename entries.
- [ ] CHK-004 R-004: Update every path reference outside `specs/`: `Package.swift` resource names and target paths, `project.yml` package and source paths, `scripts/build_native_app.sh` (package dir, local-vqe, icons, CLI binary, entitlements, app bundle), `scripts/app.sh`, `scripts/check_licenses.sh`, `scripts/checks/exclusions.txt`, `scripts/checks/test_*.py` fixtures, `scr... Met when built: `rg -n 'app/muesli-native\.
- [ ] CHK-005 R-005: Check every rename target against case-insensitive and Unicode-normalized namespace collisions and against Swift file name uniqueness in its target folder. The prefix-strip rule has 0 collisions on the measured tree. Record that result and fail the build if a later file introduces one. The two fork tests and all assets get explicit mapping rows so no fall... Met when built: The collision check script exits 0 over all 2919 tracked paths outside specs and prints `collisions=0`.
- [ ] CHK-006 R-006: Keep the build green after the moves. `app/native/Package.swift` compiles, `app/xcode/project.yml` generates the Xcode project if `xcodegen` is present, `scripts/build_native_app.sh` builds, previews build, and the four checkers run over the new paths at or below the recorded baselines (catalog anchors 40 or fewer, playbook 0, convention 0, README images... Met when built: Build prints its `ok` line, both gates pass at equal counts, and the four checker outputs are recorded in scratch.
- [ ] CHK-007 R-007: Verify the final tracked path scan, symlink destination scan and stale path scan. Run the loop `land-116` path expression locally: `git ls-files \ Met when built: grep -v '^specs/' \.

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
