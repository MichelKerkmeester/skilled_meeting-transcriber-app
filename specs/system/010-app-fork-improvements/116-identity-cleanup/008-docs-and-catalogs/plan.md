---
title: "Implementation Plan: Phase 008: docs and catalogs"
description: "Add the four root and app catalog cross-links, update 358 docs, 280 app catalog entries, 280 playbook scenarios, root references, architecture, changelog and active notice paths for children 001 to 007, fix the stale Lucide notice, retire the old published compatibility map, port stale active checks, and run the intermediate path, content, compiled plist, migration and rollback verification sweep before handing to 009 and 010."
trigger_phrases:
  - "docs and catalogs plan"
  - "identity cleanup docs and catalogs plan"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 008: docs and catalogs

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Markdown, JSON, HTML, Python checkers and Swift docs source |
| **Paths** | `sk-cli--skilled-transcriber/` skill catalogs, playbook and references, app catalogs and playbooks, app docs, notices, `scripts/check_licenses.sh`, `app/maintenance/` |
| **Branch** | `identity-008`, builds sequentially in packet 116 |
| **Gate** | `scripts/app.sh` build, shared `scripts/gate-config.sh`, two full gate runs and child `scripts/done-check.sh` |
| **Freeze** | Pre-116 reference and inventory verified at head `fb96315`, A9 recount at `d0eb685a` |

### Overview

Add the four catalog and playbook cross-links, update 358 docs, 280 app catalog entries and 280 playbook scenarios, update notice paths for children 001 to 007, fix `check_licenses.sh`, retire the old published compatibility map, port stale active checks and run the intermediate path, content, plist, migration and rollback verification sweep, then hand the upstream download hosts to child 009 and the whole-tree scrub and history plan to children 010 and 011.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- [ ] The previous child closed on strict validation, done-check and two gate runs and the tree is clean.
- [ ] Rename map rows for this child are recorded in `scratch/` and rechecked at head.
- [ ] Required tools and fixtures are present and the four checker baselines are recorded before editing.

### Definition of Done

- [ ] Every requirement R-001 to R-010 is met and proven by its verification command with observed exit status and output.
- [ ] Both full gate runs print zero failures and equal counts at or above the recorded baseline.
- [ ] `scripts/done-check.sh` prints no automated FAIL and only operator manual rows stay open.
- [ ] `validate.sh --strict --no-recursive` prints `RESULT: PASSED`.
- [ ] `scratch/remaining-old-name.md` lists the 009 upstream host rows and the 010 scrub rows handed forward.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

Root skill catalogs and native app catalogs stay separate with reciprocal cross-links. Active docs match the final tree for children 001 to 007, every third-party notice stays intact and the intermediate sweep proves the outside-spec path scan and the Identity migration gate conditions. The old compatibility map is retired, the download mirror belongs to 009 and the whole-tree scrub belongs to 010.

### Key Components

- Four catalog and playbook files carry exact scope sentences and resolving reciprocal links.
- App catalog entries and playbook scenarios reflect new paths, symbols, commands and anchors.
- Root docs, `sk-cli--skilled-transcriber/` references, architecture, design-system docs, changelog and history entries updated with dated 2026-12-19 and 2026-12-20 facts.
- Notices, `check_licenses.sh` and `about-acknowledgements` keep every third-party notice, fix Lucide and carry new paths. The inherited attribution reduction and old-name scrub happen in 010.
- No `app/maintenance/identity-compatibility.tsv` is published. The legacy rename map stays in the planning folder.
- `app/maintenance/markers.json` and its five matching source literals are rewritten together so the build marker check stays green and `app/maintenance` carries no old name.

### Data Flow

Docs update after 001 to 007 code and migration rename steps, then checkers confirm anchors and scenarios, notices verify third-party licences, build and gates confirm runtime, and the intermediate scan records path, content, compiled plist and loop contract evidence and hands the rest to 009 and 010.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`, which owns every Setup, Implementation and Verification checkbox and task state.

1. Add four scope sentences and links to root and app feature catalog and manual testing playbook files.
2. Update 280 app feature catalog entries and 280 app playbook scenarios to new paths and commands and run the checkers.
3. Update docs, references, architecture, design-system docs, notices paths, Lucide fix and changelog, rewrite `app/maintenance/markers.json` with the five matching source literals in lockstep, retire the old compatibility map and port active checks.
4. Run build, previews, two full gates and strict validation, record intermediate scope notes and handoff rows in acceptance and scratch.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Docs | Four cross-links, relative links and front matter | custom resolver and checkers |
| Catalog | 280 catalog entries and 280 scenario anchors | check_catalog_anchors and check_playbook_scenarios |
| Notice | check_licenses.sh and notice byte comparison for third-party notices | missing=0 notices=complete |
| Static | NUL-safe path scan, symlink scan, content scan handoff rows, compiled plist and entitlements checks | Python scans, plutil and codesign |
| Gate | Four checkers, check_set.py, build, two gates and migration suite | logs recorded in scratch |
| Manual | Installed app checks and operator rows | Operator only, recorded in scratch, never ticked by a worker |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Children 001 to 007 | all code, path, catalog source, notice path and migration names for this child final | Green before 008 |
| 113 loop contract | plan-116, build-116 and land-116 checks | Present | This child must keep parent plan, tasks, old-path absence, path scan and Identity migration gate conditions satisfied |
| Children 009, 010 and 011 | download mirror, whole-tree scrub and history rewrite plan | Later in order | 008 hands the remaining upstream hosts and old-name rows forward in `scratch/remaining-old-name.md` |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a build, test or check fails outside this child's repair, an invariant is violated or the operator rejects the step.
- **Procedure**: Revert the 008 commits on branch identity to restore prior docs state. No runtime data changed. Keep historical evidence and re-run checkers after revert. Keep the pre-116 reference and scratch evidence. Never push or install from the lane.
<!-- /ANCHOR:rollback -->
