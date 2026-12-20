---
title: "Checklist: docs and catalogs"
description: "The working checklist for packet 116 child 008: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "docs and catalogs checklist"
  - "identity cleanup docs and catalogs checklist"
importance_tier: "important"
contextType: "general"
---

# Checklist: docs and catalogs

One line per thing that must be true before packet 008 closes. A line is ticked only when the command or check beside it ran and its output was read. The packet is planned and every box starts open. The work lands locally on the build lane, is never pushed or installed, and operator manual and installed-app checks stay for the operator.

## Requirements

- [ ] CHK-001 R-001: Add the four catalog scope sentences after front matter and title, keeping front matter and titles intact. Met when built: resolver checks all four links, `rg` finds each sentence once and anchors and scenario counts match.
- [ ] CHK-002 R-002: Update all 280 app feature catalog entries and 280 app playbook scenarios to new paths, symbols, commands and anchors from 001 to 007. Met when built: catalog checker reports entries=280 and violations at or below 40, playbook checker reports scenarios=280 entries=280 violations=0.
- [ ] CHK-003 R-003: Update all remaining active docs and references among the 358 files with new names, architecture, changelog and dated timeline entries, retiring the old compatibility map and recording remaining 009 host and 010 scrub rows in `scratch/remaining-old-name.md`. Met when built: active doc scan returns only handoff rows and every relative link resolves.
- [ ] CHK-004 R-004: Update design-system docs, manifest, component folders, symlinks and renders. Met when built: design-system tests and `check_set.py` pass.
- [ ] CHK-005 R-005: Update notice paths, licence paths, pin count, `check_licenses.sh` and `about-acknowledgements`, remove the stale Lucide credit and keep every third-party notice and licence body intact. Met when built: `check_licenses.sh` prints missing=0 notices=complete, Vercel and Phosphor notices pass, `LICENSE` and `app/LICENSE` match 007 and the attribution reduction is a 010 handoff row.
- [ ] CHK-006 R-006: Retire the old published compatibility map, do not create `app/maintenance/identity-compatibility.tsv` and keep no old-value keep map in `app/`. Met when built: file absent and every rename map row maps to a named test in 007 or 009.
- [ ] CHK-007 R-007: Port active stale checks and done-checks without changing intent or historical receipts and exercise the 119 checker tests and ported AI Elements suites explicitly. Met when built: done-checks reference existing paths and suites, 119 tests pass, ported suites appear in both gate logs and receipts unchanged.
- [ ] CHK-008 R-008: Run the intermediate static sweep for children 001 to 007 and record counts and handoff rows. Met when built: path scan 0 outside specs, broken=0, plutil and codesign show new values and LocalOnly, handoff file lists remaining rows.
- [ ] CHK-009 R-009: Run the four checkers, renders, `check_licenses.sh`, `check_set.py`, build, previews, tests and two gates with `Suite "Identity migration" passed`. Met when built: logs recorded in scratch with expected lines.
- [ ] CHK-010 R-010: Record the intermediate scope notes and process evidence in acceptance. Met when built: one Met row per scope note with commands, outputs and readable evidence paths.
- [ ] CHK-011 R-011: Rewrite the 5 old-name strings in `app/maintenance/markers.json` and the five matching source literals in lockstep, record the writes in `scratch/markers-rewrite.md` and name `app/maintenance/markers.json` as scrubbed in `scratch/remaining-old-name.md`. Met when built: `git grep -i muesli -- app/maintenance/markers.json` returns no line, the build prints its `ok` line with `verify_markers` passing and the handoff names the file.

## Build, gates and review

- [ ] CHK-201 [P0] Build prints its `ok` line with new signature, bundle ID, no update feed, LocalVQE, maintenance settings and markers and Shortcuts metadata. Met when built: done-check build leg.
- [ ] CHK-202 [P0] Two full gate runs print zero failures and equal counts at or above the recorded baseline. Met when built: done-check gate leg.
- [ ] CHK-203 [P0] All 119 checker tests in `scripts/checks` pass. Met when built: done-check checker leg.
- [ ] CHK-204 [P0] `scripts/done-check.sh` has no automated FAIL and only operator manual rows stay open. Met when built: done-check leg.
- [ ] CHK-205 [P0] Strict validation with `--strict --no-recursive` prints `RESULT: PASSED`. Met when built: validator output.
- [ ] CHK-206 [P0] Code comments explain the durable why only and name no packet, task, requirement or acceptance id. Met when built: convention checker.
- [ ] CHK-207 [P1] Prose, docs, notes and copy contain no em dash and no semicolon. Met when built: prose scan.
- [ ] CHK-208 [P0] No push and no install happen in the lane, and no unrelated file changes. Met when built: `git status --porcelain` and diff inspection.
- [ ] CHK-209 [P0] Operator manual and installed-app checks stay unticked for the operator. Met when built: `scratch/manual.md`.
- [ ] CHK-210 [P0] Handoff rows for 009 upstream hosts and 010 whole-tree scrub and attribution reduction are recorded. Met when built: `scratch/remaining-old-name.md`.
