---
title: "Checklist: own download mirror"
description: "The working checklist for packet 116 child 009: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "own download mirror checklist"
importance_tier: "important"
contextType: "general"
---

# Checklist: own download mirror

One line per thing that must be true before packet 009 closes. A line is ticked only when the command or check beside it ran and its output was read. The packet is planned and every box starts open. The work lands locally on the build lane, is never pushed, uploaded or installed, and operator manual checks and the release upload stay for the operator.

## Requirements

- [ ] CHK-001 R-001: Record the upstream inventory in `PKT/scratch/download-inventory.tsv` under the ignored packet scratch root with path:line, size, checksum source, licence and redistribution verdict, bare `muesli.works` and `pHequals7.github.io/muesli` rows, and the Hugging Face `Muesli-HQ` repo list split into cleared repos and the 7 blocked groups. Met when built: row counts include 9 manifests, 4 catalog and feed rows, 27 DMG rows, 2 bare hosts rows, 1 pHequals7 row, cleared repo rows and 21 repo rows, the 7 groups are named and every path:line resolves.
- [ ] CHK-002 R-002: Record the licence audit in `PKT/scratch/licence-audit.md`, clearing the 9 key mirror manifests and every cleared Hugging Face repo, and naming the 7 blocked model groups kept upstream under A10 with evidence. Met when built: audit lists allowed manifests, cleared repo mirror destinations and every blocked group by name, and no blocked model is staged or mirrored.
- [ ] CHK-003 R-003: Stage the mirror release files under `PKT/scratch/mirror-release/` with new format key manifests, flattened key model files, cleared Hugging Face repo assets and manifests, checksum manifest and cleared cleanup catalog with our own signature. Met when built: checksum manifest verifies every asset, key model bytes total 4843962785, cleared repo assets verify and no staged manifest carries an upstream host, old format or blocked model asset.
- [ ] CHK-004 R-004: Point code, catalog, release scripts and tests at the operator repo mirror with renamed artifacts, empty local feed and the one model source table holding cleared mirror destinations and the 7 blocked upstream IDs as the named exception. Met when built: upstream host scan including bare hosts is clean outside the named blocked rows in the model source table, build ok line shows no update feed and release and catalog tests pass with the catalog key at `cleanup-model-catalog.swift:21`.
- [ ] CHK-005 R-005: Add `mirror-host-tests.swift` with encoded needle patterns including bare `muesli.works` and `pHequals7.github.io`, mirror base checks, manifest URL checks, format and checksum verification, the 7 blocked group report and register it in `TEST_FILTERS`. Met when built: suite passes in both gates, a planted fixture fails, the 7 group names are listed and needles hold no readable old token.
- [ ] CHK-006 R-006: Stage the operator upload command in `PKT/scratch/upload-command.txt`, make no upload, tag or push, and require the operator fresh yes in `PKT/scratch/operator-yes.md`. Met when built: upload command names operator repo and tag, no automatic upload path exists and no lane log records a push or tag.
- [ ] CHK-007 R-007: Run build, previews, tests, two gates and strict validation and record outputs in `PKT/scratch/mirror-evidence.md`. Met when built: gate logs pass with equal counts and suite line, validate passes and evidence holds exits and excerpts.

## Build, gates and review

- [ ] CHK-201 [P0] Build prints its `ok` line with new signature, bundle ID, no update feed, LocalVQE, maintenance settings and markers and Shortcuts metadata. Met when built: done-check build leg.
- [ ] CHK-202 [P0] Two full gate runs print zero failures and equal counts at or above the recorded baseline. Met when built: done-check gate leg.
- [ ] CHK-203 [P0] All 119 checker tests in `scripts/checks` pass. Met when built: done-check checker leg.
- [ ] CHK-204 [P0] `scripts/done-check.sh` has no automated FAIL and only operator manual rows stay open. Met when built: done-check leg.
- [ ] CHK-205 [P0] Strict validation with `--strict --no-recursive` prints `RESULT: PASSED`. Met when built: validator output.
- [ ] CHK-206 [P0] Code comments explain the durable why only and name no packet, task, requirement or acceptance id. Met when built: convention checker.
- [ ] CHK-207 [P1] Prose, docs, notes and copy contain no em dash and no semicolon. Met when built: prose scan.
- [ ] CHK-208 [P0] No push, upload, tag or install happens in the lane, and no unrelated file changes. Met when built: `git status --porcelain`, diff inspection and done-check.
- [ ] CHK-209 [P0] Operator manual checks and the release upload stay unticked for the operator. Met when built: `PKT/scratch/manual.md`.
- [ ] CHK-210 [P0] Blocked models are excluded and named in the audit and every mirror file has a verified pinned SHA-256. Met when built: audit review and checksum verification.
