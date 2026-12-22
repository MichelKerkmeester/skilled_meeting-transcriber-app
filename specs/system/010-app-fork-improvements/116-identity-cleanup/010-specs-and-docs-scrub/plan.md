---
title: "Implementation Plan: Phase 010: specs and docs scrub"
description: "Rename the three spec folders and 26 tracked spec paths carrying the inherited name, rewrite every mention across specs, changelogs, notices, licence files, READMEs, catalogs, playbooks, assets, root scripts, .gitignore files, app/maintenance and tests with the shared deterministic map, reduce the inherited attribution in NOTICE, THIRD-PARTY-NOTICES and both LICENSE files to the MIT copyright line Copyright (c) 2026 Pranav Hari plus the full permission text with no project name and no Oldname-HQ link, keep every other third-party notice intact, scrub local working folder names and close with a done-check running both whole-tree zero-hit commands with only the named A10 blocked model source table exception."
trigger_phrases:
  - "specs and docs scrub plan"
  - "spec folder rename plan"
  - "licence notice reduction plan"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 010: specs and docs scrub

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Markdown, JSON, HTML, TSV, Swift tests, shell and Python checkers |
| **Spec renames** | 3 folders, 26 files |
| **Content scope** | 50578 occurrences in 2911 files at head `d0eb685a`, specs 22489 in 1167 files and outside specs 28089 in 1744 files |
| **Licence rule** | MIT copyright line `Copyright (c) 2026 Pranav Hari` plus full permission text, no project name, no `Oldname-HQ` link, every other third-party notice intact |
| **Branch** | `identity-010`, builds sequentially after 009 in packet 116 |
| **Gate** | `scripts/app.sh` build, two full gate runs, four checkers, `check_licenses.sh`, `check_set.py`, strict validation and both whole-tree zero-hit commands |

### Overview

Rename the three spec folders and their 26 paths, rewrite every mention in specs, changelogs, notices, licence files, READMEs, catalogs, playbooks, skill assets and benchmark docs, repository and skill scripts, `.gitignore` files, `app/maintenance` and tests, reduce the inherited attribution without touching other third-party notices, scrub the local working folder names cited in spec docs, rerun the full build and check suite and prove both whole-tree zero-hit commands in the done-check with only the named A10 model source table exception allowed and listed by name.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- [ ] The previous child closed on strict validation, done-check and two gate runs and the tree is clean.
- [ ] The shared scrub map, the licence redaction plan and the orchestrator local folder map are recorded in `scratch/`.
- [ ] The child predecessor baseline content and path counts are recorded before the first edit.

### Definition of Done

- [ ] Every requirement R-001 to R-007 is met and proven by its verification command with observed exit status and output.
- [ ] Both whole-tree zero-hit commands return only the named A10 exception (the 7 blocked model groups' upstream Hugging Face repository IDs in the one model source table, listed by name) and no other output, `specs/` included.
- [ ] Every renamed spec folder validates strictly and the 116 parent and all twelve children pass strict validation.
- [ ] `NOTICE` and `THIRD-PARTY-NOTICES` carry only the MIT copyright line plus permission text for the inherited credit, `app/LICENSE` and root `LICENSE` are clean, and every other third-party notice is intact.
- [ ] Both gates pass with equal counts and `Suite "Identity migration" passed`, the four checkers, `check_licenses.sh` and `check_set.py` pass.
- [ ] `scripts/done-check.sh` prints no automated FAIL and strict validation prints `RESULT: PASSED`.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

One shared deterministic name map applies to every remaining file class in ordered batches, spec folders move first with `git mv`, derived metadata is repaired and validated, notices are reduced block by block with a diff proof, and a self-safe done-check builds the old token from fragments and reruns both whole-tree scans.

### Key Components

- `scratch/scrub-map.tsv` holds every old token to new token row, shared with 002, 003, 007 and 009.
- Three renamed spec folders with repaired `description.json` and `graph-metadata.json` and strict validation.
- Rewritten specs, changelogs, READMEs, catalogs, playbooks, `sk-cli--skilled-transcriber/` references, script docs and tests with anchors, links and facts preserved.
- `NOTICE`, `THIRD-PARTY-NOTICES`, `app/LICENSE`, root `LICENSE`, `app/NOTICE`, retained licence texts, `about-acknowledgements.swift` and `scripts/check_licenses.sh` reduced or updated per the credit rule.
- `scratch/local-folder-map.tsv` and `scratch/orchestrator-folder-renames.md` for local working folder names.
- `scripts/done-check.sh` with fragment-built old token, the named A10 blocked model source table exception filter and both whole-tree zero-hit commands.

### Data Flow

The scrub reads the shared map and baseline, renames spec folders, rewrites file batches in order, validates and repairs derived metadata, reduces notices with a block diff, scrubs its own folder and the legacy map last, reruns build and gates and writes `scratch/final-sweep.md`. The done-check then runs the two whole-tree scans and fails on any output.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`, which owns every Setup, Implementation and Verification checkbox and task state.

1. Record the baseline counts, the shared scrub map and the local folder map.
2. Rename the three spec folders and their 26 paths with `git mv`, repair derived metadata and validate.
3. Rewrite tests and fixtures, repository and skill scripts and GitHub files, docs, catalogs, playbooks, changelogs, notices, licence texts and specs under `sk-cli--skilled-transcriber/`, `sk-code--skilled-transcriber/` and the repository root, then this child folder and the legacy rename map last.
4. Reduce the inherited attribution with a block diff proof, update `check_licenses.sh` and acknowledgements, rerun build, checkers, gates and strict validation, record the final sweep and close on both zero-hit commands.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Zero-hit path and content | Whole tree including specs, path scan and case-insensitive content scan | fragment-built pattern in done-check, `git grep -i`, `git ls-files` |
| Spec validation | Renamed spec folders, 116 parent and all twelve children | `validate.sh --strict --no-recursive`, `repair-derived.cjs --apply` |
| Checkers and docs | Catalog anchors, playbook scenarios, convention, README images, link check, `check_set.py` | four checkers and Python checks |
| Licences and notices | Reduced credit, no project name or link, other third-party blocks unchanged | `check_licenses.sh` and `scratch/licence-redaction-diff.md` |
| Tests and gates | Build, previews, 119 checker tests, all native suites, mirror and Identity migration suites, two gates | `scripts/app.sh`, gate logs in scratch |
| Manual | Operator manual checks and the orchestrator local folder rename confirmation | Operator only, recorded in scratch, never ticked by a worker |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Children 001 to 009 | code, paths, identity, legacy table, mirror and active docs scrubbed or ready | Green before 010 | Scrub the remaining mentions only |
| Orchestrator local folder mapping | External | Pending confirmation | Use the section 7 defaults and record the mapping, then the orchestrator renames the real folders at the end |
| Operator root LICENSE interpretation | Operator | Pending confirmation | Default keeps the Apache-2.0 root LICENSE unchanged because it has no old name or link. The operator may direct the MIT text before build |
| 113 loop contract | Internal | Present | The whole-tree proof lives in 010 done-check and the orchestrator may widen `land-116` at landing |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a build, test, validator, link, checker or licence check fails outside this child's repair, a third-party notice is altered, or the operator rejects the scrub.
- **Procedure**: Revert the 010 commits on branch identity in reverse order to restore the pre-scrub docs, specs, tests and notices. Spec folder moves revert with `git mv` and derived metadata is refreshed again. No app runtime data changes. Keep the baseline counts, map and redaction diff in scratch. Never push or install from the lane.
<!-- /ANCHOR:rollback -->
