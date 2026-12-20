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

- [ ] CHK-001 R-001: Record the upstream inventory in `scratch/download-inventory.tsv` with path:line, size, checksum source, licence and redistribution verdict plus the separate Hugging Face `Muesli-HQ` repo list. Met when built: row counts are 9 manifests, 4 catalog and feed rows, 27 DMG rows and 21 repo rows and every path:line resolves.
- [ ] CHK-002 R-002: Record the licence audit in `scratch/licence-audit.md`, clearing the 9 mirror manifests and naming the 7 blocked or unconfirmed groups with evidence. Met when built: audit lists allowed manifests and every blocked group and no blocked model enters the mirror.
- [ ] CHK-003 R-003: Stage the mirror release files with new format manifests, flattened model files, checksum manifest and cleared cleanup catalog with our own signature. Met when built: checksum manifest verifies every asset, model bytes total 4843962785 and no staged manifest carries an upstream host or old format.
- [ ] CHK-004 R-004: Point code, catalog, release scripts and tests at the operator repo mirror with renamed artifacts and empty local feed. Met when built: upstream host scan is clean over app sources, scripts and tests, build ok line shows no update feed and release and catalog tests pass.
- [ ] CHK-005 R-005: Add `mirror-host-tests.swift` with encoded needle patterns, mirror base checks, manifest URL checks, format and checksum verification and register it in `TEST_FILTERS`. Met when built: suite passes in both gates, a planted fixture fails and needles hold no readable old token.
- [ ] CHK-006 R-006: Stage the operator upload command, make no upload, tag or push, and require the operator fresh yes in `scratch/operator-yes.md`. Met when built: upload command names operator repo and tag, no automatic upload path exists and no lane log records a push or tag.
- [ ] CHK-007 R-007: Run build, previews, tests, two gates and strict validation and record outputs in `scratch/mirror-evidence.md`. Met when built: gate logs pass with equal counts and suite line, validate passes and evidence holds exits and excerpts.

## Build, gates and review

- [ ] CHK-201 [P0] Build prints its `ok` line with new signature, bundle ID, no update feed, LocalVQE, maintenance settings and markers and Shortcuts metadata. Met when built: done-check build leg.
- [ ] CHK-202 [P0] Two full gate runs print zero failures and equal counts at or above the recorded baseline. Met when built: done-check gate leg.
- [ ] CHK-203 [P0] All 119 checker tests in `scripts/checks` pass. Met when built: done-check checker leg.
- [ ] CHK-204 [P0] `scripts/done-check.sh` has no automated FAIL and only operator manual rows stay open. Met when built: done-check leg.
- [ ] CHK-205 [P0] Strict validation with `--strict --no-recursive` prints `RESULT: PASSED`. Met when built: validator output.
- [ ] CHK-206 [P0] Code comments explain the durable why only and name no packet, task, requirement or acceptance id. Met when built: convention checker.
- [ ] CHK-207 [P1] Prose, docs, notes and copy contain no em dash and no semicolon. Met when built: prose scan.
- [ ] CHK-208 [P0] No push, upload, tag or install happens in the lane, and no unrelated file changes. Met when built: `git status --porcelain`, diff inspection and done-check.
- [ ] CHK-209 [P0] Operator manual checks and the release upload stay unticked for the operator. Met when built: `scratch/manual.md`.
- [ ] CHK-210 [P0] Blocked models are excluded and named in the audit and every mirror file has a verified pinned SHA-256. Met when built: audit review and checksum verification.
