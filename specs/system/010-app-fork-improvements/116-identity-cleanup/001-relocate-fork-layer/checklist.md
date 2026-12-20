---
title: "Checklist: relocate fork layer"
description: "The working checklist for packet 116 child 001: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "relocate fork layer checklist"
  - "identity cleanup relocate fork layer checklist"
importance_tier: "important"
contextType: "general"
---

# Checklist: relocate fork layer

One line per thing that must be true before packet 001 closes. A line is ticked only when the command or check beside it ran and its output was read. The packet is planned and every box starts open. The work lands locally on the build lane, is never pushed or installed, and operator manual and installed-app checks stay for the operator.

## Requirements

- [ ] CHK-001 R-001: Move the four checkers `convention_check.py`, `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `check_readme_images.py`, the four `test_*.py` files, `exclusions.txt` and `README.md` from `app/fork/conversion/` to `scripts/checks/` with `git mv`, preserving every CLI flag, exit code and output line. `python3 -I -m unittest discover -s scripts/che... Met when built: `test -d scripts/checks && test ! -e app/fork && python3 -I -m unittest discover -s scripts/checks -p 'test_*.py'` exits 0 with 119 tests passing.
- [ ] CHK-002 R-002: Move `app/fork/features.tsv`, `settings.json` and `markers.json` to `app/maintenance/` preserving exact bytes, 50 feature rows after the header, 32 markers and settings keys `auto_record_detected_meeting_platforms` and `meeting_recording_file_format` with values `["slack"]` and `wav`. The SHA-256 hashes stay `e1cdaa4c...` for features, `8c5b0bbf...` for m... Met when built: `cmp` against `git show fb963158:app/fork/<file>` exits 0 for all three files, `tail -n +2 app/maintenance/features.tsv \.
- [ ] CHK-003 R-003: Rename `scripts/fork.sh` to `scripts/app.sh` with `git mv`. Change its component header, usage text, error prefix, `refuse` messages, status line and comments to `app.sh` and remove all `fork` naming from the wrapper. Update all 65 referencing files outside `specs/`. `rg -n 'scripts/fork\\.sh\ Met when built: app/fork'` outside `specs/` and outside the reviewed historical and compatibility records returns no active reference..
- [ ] CHK-004 R-004: Replace the wrapper's hardcoded cache and backup defaults: `MUESLI_FORK_CACHE` path `~/Library/Caches/muesli-fork/<tree>` becomes `TRANSCRIBER_CACHE` at `~/Library/Caches/transcriber/<tree>`, `MUESLI_FORK_BACKUP_DIR` at `~/Library/Application Support/muesli-fork/backups` becomes `TRANSCRIBER_BACKUP_DIR` at `~/Library/Application Support/Skilled Transcribe... Met when built: `bash -n scripts/app.sh` exits 0, `rg -n 'muesli-fork\.
- [ ] CHK-005 R-005: Add one shared package and filter definition that names the package path (`app/native` after 002, `app/muesli-native` until then) and the 299 suite names in `TEST_FILTERS`. `scripts/app.sh` reads it, `scripts/checks` tests can source it, and external runners read it. Reject an empty filter with a nonzero exit and a clear message. Reject any suite name in... Met when built: Sourcing the definition with an empty filter exits nonzero, a deliberately missing suite name exits nonzero with the missing name, and `scripts/app.sh status` prints the suite count.
- [ ] CHK-006 R-006: Update every path reference outside `specs/` to the moved checkers, wrapper and data: `.github/workflows/conversion-tools.yml`, `docs-check.yml`, `doc-checks.yml`, `.github/PULL_REQUEST_TEMPLATE.md`, `scripts/README.md`, `scripts/check_licenses.sh`, `README.md`, `ROUTER.md`, `AGENTS.md`, `app/README.md`, `app/ARCHITECTURE.md`, `references/system-map.md`,... Met when built: `rg` for old paths returns only reviewed historical and compatibility entries. All workflows parse with `python3 -c 'import yaml'` or `ruby -ryaml` if available, otherwise syntax review recorded.
- [ ] CHK-007 R-007: Update external active runners `~/muesli-recovery/land/integ-check.sh` and `~/muesli-recovery/q061-work/bin/gate.sh` to call `scripts/app.sh` and read the shared package and filter definition, with no fallback to a stale package path when `app/muesli-native` disappears. Replace stale install-when-idle assumptions about PID, WAV, bundle, cache and recorded... Met when built: `rg -n 'fork\\.sh\.
- [ ] CHK-008 R-008: Record that repin-only tooling is already absent (`UPSTREAM.json`, `upstream_merge.py`, `fork-delta.txt`, `renames.json`, `patches/`), delete any that reappears, run a full build, previews, filtered and full tests in isolation with a temporary cache, and prove the checker and licence checks stay green. Run `bash -n` and `shellcheck` when present on `scrip... Met when built: `bash scripts/app.sh build` prints its `ok` line, both gates print zero failures at equal counts at or above baseline, `dry-run` install or isolated staging leaves the installed app untouched.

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
