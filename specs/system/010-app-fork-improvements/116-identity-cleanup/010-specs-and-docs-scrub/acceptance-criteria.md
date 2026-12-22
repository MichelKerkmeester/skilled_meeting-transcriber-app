---
title: "Acceptance Criteria: specs and docs scrub"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, waived or superseded."
trigger_phrases:
  - "specs and docs scrub acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: specs and docs scrub

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/116-identity-cleanup/010-specs-and-docs-scrub` |
| **Level** | 2 |
| **Status** | Done: closed on 2026-12-22 in the identity lane at head `6261b280` |
| **Evidence** | `scripts/done-check.sh` and the logs and records in `scratch/` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R-001 | Given the child predecessor head, When the three spec folders rename, Then 26 tracked paths move to `001-skilled-transcriber-meetings-skill`, `058-transcriber-cli-ui-inspection` and `077-sk-code-transcriber-local-mode`, path metadata and references update, derived metadata refreshes and each renamed folder validates | `git ls-files specs | grep -i oldname | wc -l` prints 0, old folders are gone, new folders exist and each validates with `RESULT: PASSED`. Observed 2026-12-22: commit daabe04d moved the three folders and each prints RESULT: PASSED | Met | - |
| AC-002 | R-002 | Given the child predecessor head, When the spec rewrite runs, Then every mention in `specs/` including the 116 planning docs, the legacy rename map and closed packets becomes the new names with facts, anchors, template headers and links intact | `git grep -i oldname -- specs` returns nothing, the 116 parent and all twelve children validate strictly and no new broken relative link exists. Observed 2026-12-22: commit daabe04d. The scan over specs without the loop record folder returns no line and the parent and twelve children validate | Met | - |
| AC-003 | R-003 | Given the child predecessor head, When the docs, catalog, playbook, changelog, repository and skill scripts, skill assets, ignore-file, benchmark and app maintenance rewrite runs, Then every remaining mention becomes the new names with anchors, scenario ids, counts and reciprocal links intact | The old token scan over those paths returns no file, catalog checker reports entries=280 and violations at or below 40, playbook checker reports scenarios=280 entries=280 violations=0, convention reports violations=0 and `check_set.py` prints `RESULT: PASS`. Observed 2026-12-22: the scan finds no former name. convention, catalog, playbook and licence checks report no violation, README images stale=0 and the 119 checker tests print OK | Met | - |
| AC-004 | R-004 | Given the child predecessor head, When the licence and notice reduction runs, Then `NOTICE` and `THIRD-PARTY-NOTICES` carry only the MIT copyright line `Copyright (c) 2026 Pranav Hari` plus the full permission text for the inherited credit with no project name and no old link, `app/LICENSE` and root `LICENSE` are clean, and every other third-party notice stays intact | `check_licenses.sh` exits 0 with missing=0 and notices=complete, the copyright and permission lines are present, Vercel and Phosphor notices pass, `cmp` shows both `LICENSE` files byte-identical to the predecessor head and `scratch/licence-redaction-diff.md` proves every other notice block unchanged. Observed 2026-12-22: scratch/licence-redaction-diff.md shows every changed line, check_licenses.sh prints notices=complete missing=0 and both LICENSE files keep their blob | Met | - |
| AC-005 | R-005 | Given the child predecessor head, When the local folder scrub runs, Then every cited local working folder path is rewritten under the orchestrator map and the mapping and rename status are recorded | `rg -l -i oldname -- specs` and `rg -l 'oldname-recovery' -- .` return no file, and `scratch/local-folder-map.tsv` and `scratch/orchestrator-folder-renames.md` are present and complete. Observed 2026-12-22: the scan for the former recovery folder returns no file outside the loop record folder | Met | - |
| AC-006 | R-006 | Given the child predecessor head, When tests and fixtures are rewritten, Then no readable old literal remains in tests including `sk-cli--skilled-transcriber/tests/`, migration and mirror needles use encoded bytes or fragments, no test is deleted, and build, previews, 119 checker tests, native suites, two gates and strict validation pass | Test scan returns no line, test count is at or above baseline, both gates end `gate exit=0 seconds=<n>` with zero failures and equal counts and the `Identity migration` and mirror host suite lines appear in both logs. Observed 2026-12-22: the scan over tests, scripts and .github finds no former name and no test was deleted | Met | - |
| AC-007 | R-007 | Given the finished child tree, When the final sweep and done-check run, Then both whole-tree zero-hit commands return only the named A10 blocked model rows in the one model source table and list the 7 group names, the static and compiled checks are clean and `scratch/final-sweep.md` records every command and exit | `PKT/scripts/done-check.sh` exits 0 with `RESULT: PASS`, both zero-hit legs list the 7 group names and print no hit outside the named exception, `git grep -i oldname` and `git ls-files | grep -i oldname` return only the named exception at the committed head and strict validation prints `RESULT: PASSED` for the parent and all twelve children. Observed 2026-12-22: scratch/done-check.log ends RESULT: PASS | Met | - |
| AC-008 | R-007 | Given the finished child tree, When strict validation and done-check run, Then strict validation prints `RESULT: PASSED` and `scripts/done-check.sh` has no automated FAIL except operator manual rows | `validate.sh PKT --strict --no-recursive` output and `scratch/done-check.log`. Observed 2026-12-22: scratch/done-check.log ends RESULT: PASS | Met | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Closeable: Yes. Every row is Met at head `6261b280`. The rename of the local folders stays with the orchestrator.
<!-- /ANCHOR:closure -->
