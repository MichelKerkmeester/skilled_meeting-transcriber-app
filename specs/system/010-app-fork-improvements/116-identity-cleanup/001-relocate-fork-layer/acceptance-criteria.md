---
title: "Acceptance Criteria: relocate fork layer"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, waived or superseded."
trigger_phrases:
  - "relocate fork layer acceptance criteria"
  - "identity cleanup relocate fork layer acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: relocate fork layer

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/116-identity-cleanup/001-relocate-fork-layer` |
| **Level** | 2 |
| **Status** | Planned: child planned in the identity lane on 2026-12-19, build not started |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, tests and command outputs named below, all pending the build |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R-001 | Given the tree at the child predecessor head, When the change and its verification run, Then Move the four checkers `convention_check.py`, `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `check_readme_images.py`, the four `test_*.py` files, `exclusions.txt` and `README.md` from `app/fork/conversion/` to `scripts/checks/` with `git mv`, preserving every CLI flag, exit code and output line. `python3 -I -m unittest discover -s scripts/checks -p 'test_*.py'` passes all 119 tests (71 convention, 19 catalog anchors, 23 playbook, 6 README images). | `test -d scripts/checks && test ! -e app/fork && python3 -I -m unittest discover -s scripts/checks -p 'test_*.py'` exits 0 with 119 tests passing | Unmet | - |
| AC-002 | R-002 | Given the tree at the child predecessor head, When the change and its verification run, Then Move `app/fork/features.tsv`, `settings.json` and `markers.json` to `app/maintenance/` preserving exact bytes, 50 feature rows after the header, 32 markers and settings keys `auto_record_detected_meeting_platforms` and `meeting_recording_file_format` with values `["slack"]` and `wav`. The SHA-256 hashes stay `e1cdaa4c...` for features, `8c5b0bbf...` for markers and `49506439...` for settings. Update every reader and checker flag default to `app/maintenance/`. | `cmp` against `git show fb963158:app/fork/<file>` exits 0 for all three files, `tail -n +2 app/maintenance/features.tsv \ | Unmet | - |
| AC-003 | R-003 | Given the tree at the child predecessor head, When the change and its verification run, Then Rename `scripts/fork.sh` to `scripts/app.sh` with `git mv`. Change its component header, usage text, error prefix, `refuse` messages, status line and comments to `app.sh` and remove all `fork` naming from the wrapper. Update all 65 referencing files outside `specs/`. `rg -n 'scripts/fork\\.sh\ | app/fork'` outside `specs/` and outside the reviewed historical and compatibility records returns no active reference. | Unmet | - |
| AC-004 | R-004 | Given the tree at the child predecessor head, When the change and its verification run, Then Replace the wrapper's hardcoded cache and backup defaults: `MUESLI_FORK_CACHE` path `~/Library/Caches/muesli-fork/<tree>` becomes `TRANSCRIBER_CACHE` at `~/Library/Caches/transcriber/<tree>`, `MUESLI_FORK_BACKUP_DIR` at `~/Library/Application Support/muesli-fork/backups` becomes `TRANSCRIBER_BACKUP_DIR` at `~/Library/Application Support/Skilled Transcriber Backups`, and `MUESLI_SIGN_IDENTITY` usage moves to `TRANSCRIBER_SIGN_IDENTITY`. The env renames are completed with child 003, and the old backup directory st... | `bash -n scripts/app.sh` exits 0, `rg -n 'muesli-fork\ | Unmet | - |
| AC-005 | R-005 | Given the tree at the child predecessor head, When the change and its verification run, Then Add one shared package and filter definition that names the package path (`app/native` after 002, `app/muesli-native` until then) and the 299 suite names in `TEST_FILTERS`. `scripts/app.sh` reads it, `scripts/checks` tests can source it, and external runners read it. Reject an empty filter with a nonzero exit and a clear message. Reject any suite name in the list that no Swift test declaration in the package provides. Keep the count equal to or above 299 across the packet and add every new suite. | Sourcing the definition with an empty filter exits nonzero, a deliberately missing suite name exits nonzero with the missing name, and `scripts/app.sh status` prints the suite count | Unmet | - |
| AC-006 | R-006 | Given the tree at the child predecessor head, When the change and its verification run, Then Update every path reference outside `specs/` to the moved checkers, wrapper and data: `.github/workflows/conversion-tools.yml`, `docs-check.yml`, `doc-checks.yml`, `.github/PULL_REQUEST_TEMPLATE.md`, `scripts/README.md`, `scripts/check_licenses.sh`, `README.md`, `ROUTER.md`, `AGENTS.md`, `app/README.md`, `app/ARCHITECTURE.md`, `references/system-map.md`, `references/code-conventions.md`, `references/upstream-ideas.md`, `app/design-system/README.md`, `app/docs/`, `app/feature-catalog/feature-catalog.md`, `app/man... | `rg` for old paths returns only reviewed historical and compatibility entries. All workflows parse with `python3 -c 'import yaml'` or `ruby -ryaml` if available, otherwise syntax review recorded | Unmet | - |
| AC-007 | R-007 | Given the tree at the child predecessor head, When the change and its verification run, Then Update external active runners `~/muesli-recovery/land/integ-check.sh` and `~/muesli-recovery/q061-work/bin/gate.sh` to call `scripts/app.sh` and read the shared package and filter definition, with no fallback to a stale package path when `app/muesli-native` disappears. Replace stale install-when-idle assumptions about PID, WAV, bundle, cache and recorded SHA with the new wrapper checks and new bundle identity. Never alter historical receipts under the recovery root. Record before and after command excerpts in `... | `rg -n 'fork\\.sh\ | Unmet | - |
| AC-008 | R-008 | Given the tree at the child predecessor head, When the change and its verification run, Then Record that repin-only tooling is already absent (`UPSTREAM.json`, `upstream_merge.py`, `fork-delta.txt`, `renames.json`, `patches/`), delete any that reappears, run a full build, previews, filtered and full tests in isolation with a temporary cache, and prove the checker and licence checks stay green. Run `bash -n` and `shellcheck` when present on `scripts/app.sh`, `scripts/gate-config.sh`, `scripts/check_licenses.sh`, and run both gate runs. | `bash scripts/app.sh build` prints its `ok` line, both gates print zero failures at equal counts at or above baseline, `dry-run` install or isolated staging leaves the installed app untouched | Unmet | - |
| AC-009 | R-008 | Given the finished child tree, When strict validation and done-check run, Then strict validation prints `RESULT: PASSED` and `scripts/done-check.sh` has no automated FAIL except operator manual rows | `validate.sh PKT --strict --no-recursive` output and `scratch/done-check.log` | Unmet | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Closeable: No. The packet is planned and every build criterion is Unmet. Manual operator checks stay the operator to run after an install.
<!-- /ANCHOR:closure -->
