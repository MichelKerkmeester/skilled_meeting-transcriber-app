---
title: "Document Inventory: every tracked markdown file and its sk-doc target"
description: "One row per markdown file or folder group in this repository, with its current kind, the sk-doc mode and template that fits it, whether it conforms today, and the work it needs."
trigger_phrases:
  - "document inventory"
  - "markdown inventory"
  - "sk doc template mapping"
  - "which template applies"
importance_tier: "important"
contextType: "implementation"
version: 1.0.0.0
---

# Document Inventory: every tracked markdown file and its sk-doc target

Measured 2026-12-14 with `git ls-files '*.md'`. Counts are tracked files only. `meeting-notes/` is untracked and was not read. Nothing was moved, edited or deleted outside this packet. Paths under `transcriber-app/` are the pre-rename paths read on 2026-12-14; after 074 and 078 the app is Skilled Transcriber and the app folder is `app/` with the packages flattened, so the rows are re-counted on the settled tree before phase 1.

---

## 1. SCOPE AND EXCLUSIONS

| Class | Count | In scope |
|-------|-------|----------|
| Tracked `.md` files, repository history not counted | 1267 | - |
| `specs/` (packet documents) | 563 | No, excluded by instruction |
| `meeting-notes/` | 0 tracked | No, never read |
| `transcriber-app/native/**/.build` | 0 tracked | No, excluded by instruction |
| Vendored or third-party trees | 8 | No, excluded by instruction |
| The one remaining docs keep (`dictation-recovery-dev-testing.md`) | 1 | No, excluded by instruction, listed in section 9 |
| **Rewrite scope** | **695** | **Yes** |

Vendored or third-party, excluded: `transcriber-app/native/ai-elements-swift/` (5 files, an adapted port of a third-party chat component library) and `transcriber-app/native/cotypist-input-method/README.md` (1 file), plus `transcriber-app/design-system/styles/raycast/DESIGN.md` and `source.md` (2 files, an extracted third-party style capture).

The remaining 695 are reached by the operator's rule of 2026-12-14: a dedicated sk-doc template where one exists, and the sk-create-skill reference or asset format where none does. The 11 upstream release notes moved from excluded to Delete after the operator decision of 2026-12-14 that upstream is an ideas reference only.

---

## 2. THE TARGET SET

Every row is an existing tracked file. A destination this packet creates is not counted, because it does not exist yet.

| Target | Mode | Template source | Files |
|--------|------|-----------------|-------|
| Skill package core | `sk-create-skill` | `assets/skill/skill-md-template.md`, `skill-router-template.md` | 2 |
| Skill references in place | `sk-create-skill` | `assets/skill/skill-reference-template.md` | 14 (9 under `references/`, 5 converted from a no-template document) |
| Skill references moved from `docs/` | `sk-create-skill` | same | 8 source rows, producing 8 new files and an index |
| Skill assets | `sk-create-skill` | `assets/skill/skill-asset-template.md` | 4 |
| Repository and app front pages | `sk-create-readme` | `assets/readme-template.md` section 7 | 2 |
| Code-folder README | `sk-create-readme` | `assets/readme-code-template.md` | 23 |
| General README (no dedicated template by design) | `sk-create-readme` | `assets/readme-template.md` section 6 | 1 |
| Contributing guide | `sk-create-readme` | `assets/contributing-template.md` | 1 |
| Architecture | `sk-create-readme` | `assets/architecture-template.md` | 1 |
| Changelog | `sk-create-changelog` | `assets/changelog-template.md` | 9 |
| Feature catalog | `sk-create-feature-catalog` | `feature-catalog-template.md`, `feature-catalog-snippet-template.md` | 289 |
| Manual testing playbook | `sk-create-manual-testing-playbook` | `manual-testing-playbook-template.md`, snippet templates | 301 |
| Repo rule | `sk-create-repo-rule` | `assets/repo-rule-template.md` | 1, proposed |
| Keep in place (no fitting template) | - | - | 10 |
| Delete | - | - | 29 |
| Excluded, listed | - | - | 9 |
| **Total** | | | **704** |

To create beyond the 704: 9 files under `references/app/` (the 8 moved references and the index), and one changelog entry after packet 073.

`ARCHITECTURE.md` has a dedicated template, confirmed at `sk-create-readme/assets/architecture-template.md`: eight fixed sections in a fixed order. The rest of the readme family is a front page, a code-folder README, a contributing guide and a security policy. A release guide and a folder map have no template on purpose (`readme-template.md` section 1, closing note), so the one release guide here is written as a general README.

---

## 3. SKILL ROOT AND SUPPORT (21 files)

| Path | Kind now | Mode and template | Conforms | Work |
|------|----------|-------------------|----------|------|
| `SKILL.md` | skill entry point, 1584 words, 163 lines | `sk-create-skill` `skill-md-template.md` | Yes: frontmatter, size limits, SMART ROUTING at 6 lines | none |
| `ROUTER.md` | intent model plus machine block | `sk-create-skill` `skill-router-template.md` | Yes: intent model, machine block last | none |
| `README.md` | public front page | `sk-create-readme` `readme-template.md` section 7 | Partial: numbered H2s, but every title carries an emoji, and sections 4 to 8 of the scaffold are absent | conform: strip the emoji prefix from each H2, map the sections onto the scaffold |
| `USER-GUIDE.md` | operator guide, plain H2s and a table | No dedicated template. Proposed: skill reference | No: no frontmatter, no numbered sections | rewrite as `references/user-guide.md`, open question Q8 |
| `AGENTS.md` | runtime bootstrap, four rule blocks | No template. `sk-create-repo-rule` owns rule cards, not the bootstrap file | Not applicable | keep in place. The runtime loads this path and the text is the operator's |
| `references/README.md`, 8 references | skill references | `sk-create-skill` `skill-reference-template.md` | Mostly: all 9 carry frontmatter, and the 8 references carry a four-part `version`. The index has no `version` | conform: add the index `version`, spot check sections |
| `assets/README.md` | index of the asset folder | `sk-create-skill` `skill-reference-template.md` | Partial: no `version` | conform: add `version` |
| `assets/config-snapshot/README.md` | index of the settings snapshot | `sk-create-skill` `skill-reference-template.md` | Partial: no `version` | conform: add `version` |
| `scripts/README.md` | script folder orientation | `sk-create-readme` `readme-code-template.md` | Partial: frontmatter present, no `version`, un-numbered sections | conform |
| `benchmark/README.md`, `benchmark/reports/README.md` | run-folder index and rules | `sk-create-skill` `skill-reference-template.md` (index shape) | Partial: no `version` | conform |
| `.github/workflows/README.md` | workflow folder orientation | `sk-create-readme` `readme-code-template.md` | Partial: un-numbered sections | conform |
| `.github/PULL_REQUEST_TEMPLATE.md` | hosting form | No template | Not applicable | keep in place |

---

## 4. SKILL CHANGELOG (7 files)

| Path group | Kind now | Mode and template | Conforms | Work |
|------------|----------|-------------------|----------|------|
| `changelog/v1.0.0.0.md` to `v1.1.4.0.md` (6 entries) | compact release notes | `sk-create-changelog` `changelog-template.md` compact format | Yes: frontmatter, one summary, a glance list, an upgrade note | none now. The renumber is packet 073's decision, see section 10 |
| `changelog/README.md` | changelog index | `sk-create-changelog` | Partial: no `version`, no `importance_tier` or `contextType` | conform, after 073 settles the file names |

---

## 5. SKILL CATALOG AND PLAYBOOK TREES (46 files, grouped)

| Folder | Files | Mode and template | Conforms | Work |
|--------|-------|-------------------|----------|------|
| `feature-catalog/feature-catalog.md` | 1 | `sk-create-feature-catalog` `feature-catalog-template.md` section 4 | Yes: root frontmatter with `last_updated` and `version`, numbered categories, per-feature H3 links | none |
| `feature-catalog/<category>/*.md` | 16 | `feature-catalog-snippet-template.md` | Yes: title, description, 3 to 5 trigger phrases, `version`; `importance_tier` omitted, which the template allows | none |
| `manual-testing-playbook/manual-testing-playbook.md` | 1 | `sk-create-manual-testing-playbook` `manual-testing-playbook-template.md` section 5 | Partial: sections 1 to 6 match the scaffold. It declares the split-document adaptation, which the scaffold does not name | conform or record the adaptation, open question Q9 |
| `manual-testing-playbook/<category>/*.md` | 28 | `manual-testing-playbook-template.md` section 7 | Partial: every contract label is present (`Exact Prompt`, `Exact Command Sequence`, `Expected Signals`, `Evidence`, `Pass/Fail Criteria`, `Failure Triage`) as bullets, not as the 9-column table | conform to the 9-column row, or record the bullet contract as the accepted form, open question Q9 |

The two roots and 43 leaves carry frontmatter and a four-part `version`. No file was rewritten by this packet.

---

## 6. APP ROOT AND SUPPORT (21 files)

| Path | Kind now | Mode and template | Conforms | Work |
|------|----------|-------------------|----------|------|
| `transcriber-app/README.md` | upstream app front page, un-numbered H2s | `sk-create-readme` `readme-template.md` section 7 | No: plain upstream headings, no frontmatter (allowed), no numbered sections | rewrite to the front-page scaffold, keeping the install and model sections |
| `transcriber-app/ARCHITECTURE.md` | package architecture, 242 lines | `sk-create-readme` `assets/architecture-template.md` | Yes: the eight fixed sections in order, frontmatter with `version: 1.0.0.0` | none, read once against section 2 of the template |
| `transcriber-app/CONTRIBUTING.md` | upstream contributing guide | `sk-create-readme` `assets/contributing-template.md` | No: un-numbered sections, no overview, no validation checklist | rewrite to the 8-section scaffold |
| `transcriber-app/AGENTS.md` | app agent contract | No template | Not applicable | keep in place. Packet 072 already edits line 112 only |
| `transcriber-app/REVIEW.md` | review standards, 365 lines | No dedicated template. Proposed: skill reference | No frontmatter, no numbered sections | rewrite as a reference, or keep in the app tree, open question Q10 |
| `transcriber-app/database-schema.md` | schema reference, 1297 lines | No dedicated template. Proposed: skill reference conformed in place | No frontmatter, no numbered section model | conform in place, open question Q10 |
| `transcriber-app/scripts/README.md`, `scripts/fixtures/README.md`, `scripts/indic_mel_parity/README.md` | code-folder READMEs | `readme-code-template.md` | Yes: frontmatter with `version`, numbered sections | none |
| `transcriber-app/scripts/RELEASE_CHECKLIST.md` | maintainer release guide | No template by design (`readme-template.md` section 1) | No: no frontmatter, un-numbered | conform as a general README |
| `transcriber-app/fork/README.md`, `fork/conversion/README.md` | code-folder READMEs | `readme-code-template.md` | Partial: `fork/README.md` has no `version` | conform: add `version` to `fork/README.md` |
| `transcriber-app/fork/code-conventions.md` | coding convention contract | `sk-create-repo-rule` `assets/repo-rule-template.md`, proposed | No frontmatter | conform as a repo rule, or keep as a reference, open question Q10 |
| `transcriber-app/changelog/v0.8.6-fork.1.md`, `changelog/README.md` | app changelog | `sk-create-changelog` | Partial: entry present, index lacks `version` | conform after 073 decides the app scheme, section 10 |
| `transcriber-app/design-system/README.md` | design reference, 671 lines | `sk-create-readme` `readme-template.md` section 6 | No: un-numbered sections, no frontmatter | rewrite to the general README shape, or record it as a style reference owned by sk-design, open question Q11 |
| `transcriber-app/design-system/styles/mapping.md` | style token map, 274 lines | sk-design Style Reference, not an sk-doc kind | Yes for its own owner: frontmatter with `version: 3.0.0.0` | keep in place, open question Q11 |
| `transcriber-app/design-system/styles/raycast/DESIGN.md`, `source.md` | extracted third-party style capture | Excluded, third-party | - | none. Counted in this section's 21 and not repeated in section 9 |
| `transcriber-app/assets/screenshots/components/index.md`, `screens/index.md` | image index tables | `sk-create-skill` `skill-asset-template.md` | Yes: frontmatter with `version`, a table per folder | none |

The two `transcriber-app/assets/screenshots/*/index.md` files are indexes of images rather than explanations, so the asset format fits them and both already follow it.

---

## 7. APP CATALOG AND PLAYBOOK TREES (544 files, grouped)

| Folder | Files | Mode and template | Conforms | Work |
|--------|-------|-------------------|----------|------|
| `transcriber-app/feature-catalog/feature-catalog.md` | 1 | `sk-create-feature-catalog` section 4 | Yes: root frontmatter, `last_updated`, numbered categories, one H3 per feature | none |
| `transcriber-app/feature-catalog/<category>/*.md` | 271 | `feature-catalog-snippet-template.md` | Yes: every file carries title, description, trigger phrases and `version`, and an origin line the app's own checker reads | none. `check_catalog_anchors.py` stays the validator |
| `transcriber-app/manual-testing-playbook/manual-testing-playbook.md` | 1 | `sk-create-manual-testing-playbook` section 5 | Partial: sections 1 to 6 match, then 22 category sections. The split-document layout is an adaptation | conform or record the adaptation, open question Q9 |
| `transcriber-app/manual-testing-playbook/<category>/*.md` | 271 | `manual-testing-playbook-template.md` section 7 | Partial: all six contract labels present as bullets, not the 9-column row | same as the skill tree, open question Q9 |

Both trees are machine checked today: `check_catalog_anchors.py`, `check_playbook_scenarios.py` and `convention_check.py` read them. Any conformance edit reruns those three and holds their baseline.

---

## 8. `transcriber-app/docs` (38 files, grouped by the packet's existing mapping)

| Group | Files | Verdict | Work |
|-------|-------|---------|------|
| Eight notes to move | 8 | Reference, into `references/app/` | rewrite from `skill-reference-template.md`, already planned in `spec.md` section 3 |
| Plans, benchmarks, screenshots, superpowers, product, reports, four root notes | 18 | Delete | already planned, and the operator's "Move 8, delete 26" stands for the whole folder |
| Release notes 0.8.1 to 0.8.6 | 11 | Delete | upstream release history read only by upstream's `release.sh`; the fork has no Sparkle release flow, so the operator decision of 2026-12-14 marks them DELETE |
| `dictation-recovery-dev-testing.md` | 1 | Keep in place | excluded from rewrite, `transcriber-app/README.md` links it for the Dev C lane; it is the only docs markdown keep |

The 58-item mapping in `spec.md` section 3 remains the authority for this folder. This inventory adds no verdict and changes none.

---

## 9. NATIVE TREE AND EXCLUDED TREES

| Group | Files | Mode and template | Conforms | Work |
|-------|-------|-------------------|----------|------|
| `transcriber-app/native/README.md` and 15 folder READMEs | 16 | `readme-code-template.md` | 13 carry frontmatter with `version`, 3 have none: `sources/gemma-audio-evaluation`, `sources/transcriber-llm`, `sources/native-app/resources/fonts` | conform the 3, spot check the 13 |
| `transcriber-app/native/sources/transcriber-core/resources/skills/*/SKILL.md` | 5 | No fitting sk-doc template: these are skills the app ships to its own users, not documents of this skill | 6 to 17 lines each | keep in place, open question Q12 |
| `transcriber-app/native/ai-elements-swift/**` | 5 | Excluded, vendored | - | none |
| `transcriber-app/native/cotypist-input-method/README.md` | 1 | Excluded, vendored | - | none |

The 2 `transcriber-app/design-system/styles/raycast/` captures are the rest of the vendored 8. They are listed once, in section 6, so the section totals add to 704 without a double count.

Section totals: 21 plus 7 plus 46 plus 21 plus 544 plus 38 plus 27 is 704.

---

## 10. WHAT THIS INVENTORY RECORDS AS FIXED

- The operator's decision of 2026-12-14, "Move 8, delete 26", still stands for the original 26 deletes. The later decision of the same day, "I do not expext to ever repin from source and only take ideas / logic from upstream if they improve a feature we use or add something new we want too", re-judges the 22 keeps that existed only for upstream merges or the upstream website to Delete. The two remaining keeps are `docs/models/cleanup-models.json` (a Swift test and scripts resolve it) and `docs/dictation-recovery-dev-testing.md` (the app README links it). Repin tooling retirement is packet 076.
- Changelogs follow packet 073, `073-prerelease-version-renumber`. That packet renumbers the skill line to 0.1.x, so this packet writes no `v1.1.5.0.md` and no `v1.1.5.0` version string of its own. The changelog phase here waits on 073's decision and then writes one entry in whatever scheme 073 sets. The 9 changelog files in sections 4 and 6 are the whole set.
- The two catalog trees and the two playbook trees are already in the mode's frontmatter format, so their work is conformance of the leaf body form, not authoring from scratch.

---

## 11. COUNTS FOR THE CLOSING REPORT

| Work | Files |
|------|-------|
| none (already conforms) | 326 |
| conform (shape or frontmatter) | 317 |
| rewrite to a template | 5 |
| move (source rows in `transcriber-app/docs`) | 8 |
| keep in place with a reason | 10 |
| delete | 29 |
| excluded, listed | 9 |
| **total tracked in the record** | **704** |
| to create (not counted above) | 9 references, plus one changelog entry after 073 |

`none` is 326 files: the 272 app catalog files, the 17 skill catalog files, the 13 native READMEs already in shape, the 6 changelog entries that wait on 073, `SKILL.md`, `ROUTER.md`, `ARCHITECTURE.md`, the 2 screenshot indexes, the 3 `transcriber-app/scripts` READMEs, the fork conversion README, the app changelog entry and the 8 existing references.

`conform` is 317 files: the 272 app playbook files and the 29 skill playbook files pending Q9, the 3 native READMEs without frontmatter, the 2 asset indexes, the root README, `scripts/README.md`, the 2 benchmark indexes, the workflows README, the 2 changelog indexes, the references index, `database-schema.md`, `RELEASE_CHECKLIST.md` and the fork README.

`rewrite` is 5 files: `transcriber-app/README.md`, `transcriber-app/CONTRIBUTING.md`, `USER-GUIDE.md`, `transcriber-app/REVIEW.md` and `transcriber-app/fork/code-conventions.md`. `keep` is 10: the two `AGENTS.md` files, the pull request template, the five app-bundled skills, the design-system README and the design mapping. The design-system README also takes a shape pass inside phase 2, and it stays counted as a keep because its path does not move.

The class totals were checked against the group totals: 326 plus 317 plus 5 plus 8 plus 10 plus 29 plus 9 is 704. The 29 delete rows are the 18 earlier markdown deletes plus the 11 upstream release notes. The 9 excluded are the 8 vendored or third-party trees and `docs/dictation-recovery-dev-testing.md`.

---

## 12. RE-COUNT ON 2026-12-17

The 2026-12-14 survey above is the packet baseline: 704 tracked markdown files outside `specs/`, 695 in rewrite scope after the 8 vendored trees and the 1 docs keep, with these commands and observed values:

| Baseline item | Value | Command or derivation |
|---------------|-------|-----------------------|
| Tracked markdown outside `specs/` | 704 | `git ls-files '*.md' \| grep -vc '^specs/'` on 2026-12-14 |
| Rewrite scope | 695 | 704 minus 8 vendored and 1 docs keep |
| Vendored or third-party trees | 8 | listed in section 1 |
| Docs keep | 1 | `docs/dictation-recovery-dev-testing.md`, listed in section 9 |

The tree moved on before phase 1. On the clone base `da53176` the same commands printed:

| Live item | Value | Command |
|-----------|-------|---------|
| Tracked markdown files | 1400 | `git ls-files '*.md' \| wc -l` |
| Outside `specs/` | 716 | `git ls-files '*.md' \| grep -vc '^specs/'` |
| Inside `specs/` | 684 | `git ls-files '*.md' \| grep -c '^specs/'` |

After lane A (phases 1A to 1E) the re-count is:

| Live item | Value | Command |
|-----------|-------|---------|
| Tracked markdown files | 1372 | `git ls-files '*.md' \| wc -l` |
| Outside `specs/` | 688 | `git ls-files '*.md' \| grep -vc '^specs/'` |
| Tracked `app/docs` entries | 2 | `git ls-files app/docs` (one markdown keep and `cleanup-models.json`) |
| New files under `references/app/` | 9 | `git ls-files references/app` (eight references and the index) |

The delta is arithmetic: 716 on the clone base minus 37 markdown files removed from `app/docs` (8 Reference source notes moved to `references/app/`, plus 29 markdown files among the 48 Delete rows; the other 19 Delete rows are non-markdown assets) plus 9 new files under `references/app/` equals 688. `USER-GUIDE.md`, `app/REVIEW.md` and `app/fork/code-conventions.md` moved into `references/` without changing the count. The 704/695 baseline and the section 2-11 target tables stay the packet record; this section records the live re-count required by T034 and the later T074 pass reconciles any further change.

---

## 13. RE-COUNT AND PLAYBOOK ADAPTATION AFTER PHASE 3 (2026-12-17)

The 2026-12-14 survey and the lane A re-count in section 12 stay the packet record. This section records the live tree after the flattened layout, packets 074, 076, 078 and 081, and phases 2 and 3 of this packet. Phases 2 and 3 edited existing markdown only: no markdown file was added or deleted, so the overall count stays at 1372 tracked markdown files and 688 outside `specs/`.

| Live tree | Command | Files | Shape |
|-----------|---------|-------|-------|
| Skill feature catalog | `find feature-catalog -name '*.md' \| wc -l` | 19 | 1 root + 18 leaves in 5 category folders |
| App feature catalog | `find app/feature-catalog -name '*.md' \| wc -l` | 271 | 1 root + 270 leaves in 16 category folders |
| Skill manual testing playbook | `find manual-testing-playbook -name '*.md' \| wc -l` | 31 | 1 root + 30 leaves in 6 category folders |
| App manual testing playbook | `find app/manual-testing-playbook -name '*.md' \| wc -l` | 271 | 1 root + 270 leaves in 16 category folders |
| Tracked markdown, repository | `git ls-files '*.md' \| wc -l` | 1372 | includes `specs/` |
| Tracked markdown outside `specs/` | `git ls-files '*.md' \| grep -vc '^specs/'` | 688 | rewrites only |

The live counts reconcile with the 2026-12-14 baseline in section 2 and `spec.md` section 3. The target table reads 289 catalog files and 301 playbook files, which is 17 skill catalog files plus 272 app catalog files and 29 skill playbook files plus 272 app playbook files. Packet 078 removed the app `analytics-opt-out` catalog leaf and its playbook scenario, so each app tree is one file smaller (271 each). Later packets added 2 skill catalog leaves (17 to 19 files) and 2 skill playbook leaves (29 to 31 files). Net, catalog files move from 289 to 290 and playbook files from 301 to 302. The 704-file baseline total in sections 1 to 11 stays the packet record checked by the completion gate; the live 688 is the clone's current tracked markdown count, with the arithmetic in section 12. No work-class row in section 11 changed class in phase 2 or phase 3: the catalog leaves changed anchor line numbers and a few stale descriptions, and the playbook roots gained the adaptation note below.

### Playbook layout and contract adaptation (Q9)

Default taken under the overnight directive, 2026-12-16. The two playbook trees keep the split-document layout: a root playbook file plus one scenario file per feature catalog entry under the category folders. The per-feature files keep the bullet contract for the scenario fields and the named test execution headings as an accepted adaptation of the playbook template's 9-column row in root section 7. The 270 app leaves use the bullet contract throughout; the 30 skill leaves use the bullet contract and keep their existing supplemental 9-column table where it is present. No leaf is half converted, and `app/fork/conversion/check_playbook_scenarios.py` stays the validator. Both playbook roots carry the adaptation paragraph in their section 1.

The app playbook scenario for the capture-mode feature was renumbered from `MUE-271` to `MUE-221` so the playbook ids are the contiguous range `MUE-001` through `MUE-270` with no gap. This is a numbering correction to the only scenario outside the range, not a change to any other published id. The catalog and playbook checkers print `violations=0` after the pass.
