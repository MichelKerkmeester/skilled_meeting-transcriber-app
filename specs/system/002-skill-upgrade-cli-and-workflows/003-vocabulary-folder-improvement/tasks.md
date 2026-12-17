---
title: "Tasks: Phase 3: vocabulary-folder-improvement"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "vocabulary folder improvement tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 3: vocabulary-folder-improvement

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`V` is `python3 -I scripts/vocabulary.py`. `PKG` is the Skilled repository's `validate_skill_package.py`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Copy the files this phase edits into the phase scratch folder (`scratch/`). Verify: `ls scratch` listed `templates-and-vocabulary.md` and `filing.md`. The copies now sit in `context/spec-scratch/` (git-ignored).
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T002 Write the vocabulary helper (`scripts/vocabulary.py`). Verify: `$V --help` lists `export` and `scan`.
- [x] T003 Correct the vocabulary scope and add the review workflow (`references/templates-and-vocabulary.md`). Verify: `rg -n '#414' references/templates-and-vocabulary.md` prints a line.
- [x] T004 Add the folder structure review (`references/filing.md`). Verify: `rg -n 'STRUCTURE REVIEW' references/filing.md` prints a line.
- [x] T005 Add vocabulary and structure keywords (`ROUTER.md`). Verify: the router selects `references/filing.md` for "review my folder structure".
- [x] T006 Add the catalog entries (`feature-catalog/`). Verify: `rg -c 'cli-capabilities|improving-meetings|vocabulary.py' feature-catalog/feature-catalog.md` prints at least 3.
- [x] T007 Add the playbook scenarios (`manual-testing-playbook/`). Verify: `ls manual-testing-playbook/improvement` lists the new scenarios.
- [x] T008 Write the release note and bump the version (`changelog/v1.1.2.0.md`). Verify: `rg -n '^version: 1.1.2.0' SKILL.md` prints a line.
- [x] T009 Update the guides and the history (`README.md`). Verify: `rg -c 'vocabulary.py|improving-meetings' README.md` and `rg -c 'label the speakers|review my vocabulary' USER-GUIDE.md` each print a count above 0.
- [x] T010 Regenerate the leaf manifest (`leaf-manifest.json`). Verify: `ci-skill-root-metadata.cjs` reports no drift.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T011 Run the scan against the live library (`scripts/vocabulary.py`). Verify: `$V scan --from 2026-11-29 --to 2026-12-01` reports the misheard name 28 times.
- [x] T012 Check the export holds no key (`scripts/vocabulary.py`). Verify: every entry has exactly `word`, `replacement`, `matching_threshold` keys and a grep for api, key or token prints 0.
- [x] T013 Run the skill package validator (`SKILL.md`). Verify: `$PKG . --strict` exits 0.
- [x] T014 Run the live status check (`scripts/status.sh`). Verify: exit 0 and no `FAIL` line.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] T011 to T014 printed what they expect
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
<!-- /ANCHOR:cross-refs -->

---
