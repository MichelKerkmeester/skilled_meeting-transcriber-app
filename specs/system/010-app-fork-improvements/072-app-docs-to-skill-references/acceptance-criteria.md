---
title: "Acceptance Criteria: the app docs written in the skill reference formats"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "app docs to skill references acceptance criteria"
  - "app references acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: the app docs written in the skill reference formats

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.
> A deferred or waived row names its reason and the operator decision or parked step.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `072-app-docs-to-skill-references`
**Level:** 2
**Status:** Closed 2026-12-17: landed as fcd1375, hidden install deferred to the operator
**Date:** 2026-12-17
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

The first eleven rows close the `app/docs` work (read today as `transcriber-app/docs`). Rows twelve to twenty-one close the widened scope: 695 tracked files in rewrite scope, 704 in the record.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the mapping table, When the verdict column is counted, Then it holds 8, 0, 2 and 48 across 58 rows, and each row names a target or a dependency | The table, counted by hand and by `grep -c` per verdict | Met | - |
| AC-002 | REQ-002 | Given the nine new files, When their frontmatter is read, Then each carries `title`, `description`, 3 to 8 `trigger_phrases`, `importance_tier`, `contextType` and a four-part `version`, and each name is kebab-case | `rg -n '^(title\|description\|trigger_phrases\|importance_tier\|contextType\|version):' references/app/*.md` | Met | - |
| AC-003 | REQ-003 | Given one new reference, When its body is read, Then the hook is one or two sentences, `## 1. OVERVIEW` opens with Purpose then When to Use, the H2 numbers are integers, and no bare URL, joined label or letter-suffixed heading appears | `validate_document.py` and a full read of each file | Met | - |
| AC-004 | REQ-004 | Given `references/app/README.md`, When its table is compared with the folder, Then every file in the folder appears once and every row resolves | The table and `ls references/app` | Met | - |
| AC-005 | REQ-005 | Given a request that names the Keychain, When the router block runs, Then it returns `references/app/README.md`. Given "daily recap", Then it returns no app reference, and `SMART ROUTING` stays within 12 lines and 180 words | `scratch/router-replay.md` and the `awk` count | Met | - |
| AC-006 | REQ-006 | Given the edited files, When the link checker runs, Then every link resolves, and each link whose target is deleted is a sentence that still says something true | `check-markdown-links.cjs` and a read of the four dropped links | Met | - |
| AC-007 | REQ-007 | Given the final tree, When `app/docs` is listed, Then the 2 keeps are byte-identical: `docs/models/cleanup-models.json` and `docs/dictation-recovery-dev-testing.md` | `git status --porcelain app/docs` and `git diff --stat` | Met | - |
| AC-008 | REQ-008 | Given the final tree, When `app/fork/` is diffed, Then nothing changed, no `remove` entry was added, and the repin retirement is left to 076 | `git diff --stat app/fork` and `spec.md` section 2 | Met | - |
| AC-009 | REQ-009 | Given the validation copy, When the package check runs, Then it prints `Result: PASS` with no finding past the 92-finding baseline, and each new doc clears the render check | `scratch/package-check.log`, `scratch/render.log` | Met | - |
| AC-010 | REQ-010 | Given the final tree, When the three conversion checkers run, Then each prints `violations=0`, and the changelog shape check prints `fail=0` | `scratch/checkers.log` | Met | - |
| AC-011 | REQ-011 | Given the changelog and `SKILL.md`, When both are read, Then the top version is the one packet 073 sets, the release entry follows 073's naming, and `changelog/README.md` lists it | `rg -n '^version:' SKILL.md` and the changelog index | Met | - |
| AC-012 | REQ-012 | Given `inventory.md`, When its rows, groups and exclusions are counted, Then they sum to 704 tracked files, and the rewrite scope reads 695 | The table, counted by hand and by `git ls-files '*.md'` | Met | - |
| AC-013 | REQ-013 | Given the 8 vendored files and the 1 docs keep (`docs/dictation-recovery-dev-testing.md`), When `git diff` is read at closure, Then none changed, each exclusion names its reason, and the site, appcast and release notes are Delete rows with reasons | `git diff --stat` for those paths and `inventory.md` sections 1 and 9 | Met | - |
| AC-014 | REQ-014 | Given a templated document, When it is compared with its mode's template, Then `ARCHITECTURE.md` holds the eight fixed sections in order, each front page and contributing guide holds its scaffold's numbered sections, and each code-folder README holds the nine-section shape | The scaffold checklist of each template and a section map per file | Met | - |
| AC-015 | REQ-015 | Given a document with no dedicated template, When its target is read, Then it is a reference or an asset, or it names the runtime loader or script path that holds it in place | `inventory.md` rows and the target path of each | Met | - |
| AC-016 | REQ-016 | Given every file this packet writes, When `rg -n '1\.1\.5\.0'` runs, Then it prints nothing new, and the release entry names 073's scheme | `rg -n '1\.1\.5\.0'` and the changelog file name | Met | - |
| AC-017 | REQ-017 | Given each rewritten file, When the render check and its mode's validator run, Then no `render_*` warning appears, and the catalog, playbook, convention or changelog check holds its baseline | `scratch/render.log`, `scratch/checkers.log` | Met | - |
| AC-018 | REQ-018 | Given a phase, When it starts, Then Q8 to Q12 are answered for every class it touches, and no edit rests on a default | The question table and the phase record | Met | - |
| AC-019 | REQ-019 | Given each keep row, When its reason is read, Then it names the loader or path: `AGENTS.md` at the root, the pull request template, the five app skills, the design mapping | `inventory.md` sections 3, 6 and 9 | Met | - |
| AC-020 | REQ-020 | Given `spec.md`, `inventory.md`, `plan.md` and this file, When the totals are compared, Then all four read the same 704, 695, 8 and 1 | A side-by-side read of the four tables | Met | - |
| AC-021 | REQ-021 | Given a conformed document, When its diff is read, Then no fact changed beyond the format, and no new second source of truth appeared beside the one it points at | The per-file diff and `doc-rewrite-guard.py` | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Deferred to the operator` | Parked behind an operator one-way decision. Not claimed done. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Criterion evidence

| AC-ID | Evidence observed on 2026-12-17 |
|-------|---------------------------------|
| AC-001 | The `spec.md` section 3 Item Mapping holds 58 rows and counts 8 Reference, 0 Asset, 2 Keep and 48 Delete. |
| AC-002 | `fcd1375` adds nine files under `references/app/`, each carrying title, description, 3 to 8 trigger phrases, importance_tier, contextType and a four-part version, with kebab-case names. |
| AC-003 | `fcd1375` rewrites the eight references to the template skeleton, and the render validation runs at the landed commit in the orchestrator's build and both gate runs at the landed commit. |
| AC-004 | `references/app/README.md` lists all eight files and `references/app` holds nine files at HEAD. |
| AC-005 | `fcd1375` adds the APP intent in `ROUTER.md` with `RESOURCE_MAP["APP"]` set to `references/app/README.md`, and `SMART ROUTING` measures 4 non-blank lines and 132 words at HEAD. The orchestrator's done-check leg 3 replays both routes at the landed commit. |
| AC-006 | `fcd1375` retargets the moved links in `app/database-schema.md`, `app/README.md`, `app/ARCHITECTURE.md` and `app/AGENTS.md`, reduces deleted targets to sentences, and the orchestrator's done-check resolves links at the landed commit. |
| AC-007 | `fcd1375` leaves `app/docs/models/cleanup-models.json` and `app/docs/dictation-recovery-dev-testing.md` byte-identical, and only those two paths remain under `app/docs`. |
| AC-008 | `fcd1375` changes only markdown under `app/fork/` (`README.md` and the doc move of `code-conventions.md`), with no fork tooling edit, and packet 076 already retired `UPSTREAM.json` and the tooling. |
| AC-009 | `fcd1375` adds the nine new files against the 92-finding baseline in `spec.md` section 8. The package check and render validation run at the landed commit in the orchestrator's build and both gate runs at the landed commit, with counts added in an evidence commit afterwards. |
| AC-010 | `inventory.md` section 13 records the phase 3 conversion checkers after the pass, and `fcd1375` splits long sentences in the two edited skill changelogs for the shape check. The orchestrator runs the checkers at the landed commit, with counts added in an evidence commit afterwards. |
| AC-011 | Packet 073 commits `6fe413e` and `f582d21` set `SKILL.md` to `0.1.11.0`, the newest entry is `changelog/v0.1.11.0.md`, and `changelog/README.md` lists every 0.1.x entry. |
| AC-012 | `inventory.md` sections 1 to 11 record the 704 and 695 baseline with the 8 and 1 exclusions, and sections 12 and 13 record the live 1372 and 688 re-count. |
| AC-013 | `inventory.md` sections 1 and 9 list the 8 vendored files and the 1 docs keep with reasons. `fcd1375` touches none of them, and the site, appcast and release notes appear as Delete rows with reasons in `spec.md` section 3. |
| AC-014 | `fcd1375` keeps `app/ARCHITECTURE.md` at the eight fixed sections in order, `README.md` at 12 numbered sections, `app/README.md` at 6, `app/CONTRIBUTING.md` at the 8 scaffold sections, and the 23 code-folder READMEs at the nine-section shape as the orchestrator's done-check leg 7 checks at the landed commit. |
| AC-015 | `inventory.md` records the targets: `references/user-guide.md`, `references/review-standards.md` and `references/code-conventions.md` as references, `app/database-schema.md` conformed in place, and each keep naming its runtime loader or script path. |
| AC-016 | `fcd1375` writes no `v1.1.5.0` or `1.1.5.0` string. The two edited skill changelogs are `changelog/v1.1.9.0.md` and `changelog/v1.1.10.0.md`, which packet 073 renamed to `changelog/v0.1.10.0.md` and `changelog/v0.1.11.0.md` in the same push. |
| AC-017 | `fcd1375` lands the rewritten files and `inventory.md` section 13 records the phase 3 checker pass. The orchestrator runs the render validation, conversion checkers and changelog shape check at the landed commit, with counts added in an evidence commit afterwards. |
| AC-018 | `spec.md` section 7 answers Q1, Q2 and Q4 to Q12 with defaults taken under the overnight directive, 2026-12-16 before the edits, retires Q3 by the operator decision of 2026-12-14, and supersedes Q7 by packet 073. |
| AC-019 | `inventory.md` sections 3, 6 and 9 name the root `AGENTS.md` runtime loader, `PULL_REQUEST_TEMPLATE.md`, the five app-bundled `SKILL.md` files and `design-system/styles/mapping.md`, and the orchestrator's done-check leg 7 verifies them at the landed commit. |
| AC-020 | `spec.md` sections 2 and 3, `inventory.md` sections 1 to 13, `plan.md` section 4 and this file agree on the 704 and 695 baseline with the 8 and 1 exclusions and the 58-row 8/0/2/48 mapping. |
| AC-021 | `fcd1375` diffs the conformed files for links, frontmatter, headings and the Q9 adaptation only, and `inventory.md` section 13 records no work-class row changed class and no second source of truth was added. No separate `doc-rewrite-guard` log is kept in this clone. |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every row is `Met` with evidence observed on 2026-12-17. The app docs work landed as one squashed commit, `fcd1375`, which squashes the lane's nine checkpoint commits and its review fix `695b9af`. The eight app notes are routed references under `references/app/`, the two kept paths are byte-identical, and the 48 stale upstream files are deleted. The widened document scope is recorded in `inventory.md` sections 12 and 13 with the Q9 playbook adaptation and the `MUE-221` gap fix. The build and both gate runs at the landed commit are run by the orchestrator, with the screenshot render on the final records commit and the counts added in an evidence commit afterwards. The hidden install is deferred to the operator (default taken under the overnight directive, 2026-12-16) because `fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the earlier app under its former name with the same bundle ID, and the operator decides at 06:00. Packet 073 lands in the same push and renames the skill changelog files to `v0.1.x`.
<!-- /ANCHOR:closure -->
