---
title: "Feature Specification: Phase 22: feature-catalog"
description: "Write a feature catalog for the whole Skilled Transcriber app in transcriber-app/feature-catalog, every entry anchored to a file and line of the converted tree, with fork features marked."
trigger_phrases:
  - "feature catalog"
  - "phase 22 feature catalog"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 22: feature-catalog

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Draft |
| **Created** | 2026-12-06 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 22 of 26 |
| **Predecessor** | 021-readmes-architecture |
| **Successor** | 023-manual-testing-playbook |
| **Handoff Criteria** | The phase's commit is on `main`, `transcriber-app/feature-catalog/feature-catalog.md` exists, `check_catalog_anchors.py` ends with `violations=0`, the sk-doc validator passes, the whole filter list passes and `bash scripts/fork.sh build` ends with its `ok` line |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 22** of the Skilled Transcriber app fork improvements specification. The operator asked on 2026-12-06 for feature catalogs, and answered that coverage is "The whole Skilled Transcriber app": every feature, upstream's and the fork's own from the feature patches, with fork features marked. This phase writes that catalog. It comes before the playbook, because every test scenario links to a catalog entry.

**Scope Boundary**: New Markdown files under `transcriber-app/feature-catalog/`, one checker with its tests under `transcriber-app/fork/conversion/` and two lines in existing documents. No Swift file, no manifest, no patch and no test changes. The root `feature-catalog/`, which describes the skill, is not touched here.

**Dependencies**:
- Phase 015 for the final file names, since every anchor names a kebab-case path
- Phases 016 to 020 for the final line numbers, since comment headers move lines
- Phase 021 for commit order and for the folder READMEs the workers read first
- Phase 014 for `fork-delta.txt` and `features.tsv`, which say which features are the fork's

**Deliverables**:
- `transcriber-app/feature-catalog/feature-catalog.md`, the root file
- 16 category folders with one kebab-case file per feature, 229 files
- `transcriber-app/fork/conversion/check_catalog_anchors.py` with `test_check_catalog_anchors.py`
- `scratch/inventory.tsv`, the feature list derived from code

**Swarm**: 20 workers at most: 7 on `go`, 7 on `vibe`, 6 on `devin` and 0 on `codex`. Work units: about 26 slices, two waves. One slice of at most eight catalog entries per worker, grouped by category. `codex` stays out of the slices and checks a sample of anchors against the code, read-only. The counts follow the independent slices of this phase, one file in exactly one slice and one slice in one worktree, with a cap of 20. No route documents a rate limit, so the first wave starts half the workers.

**Upstream overlap**: None today. Upstream has no `feature-catalog` folder on 2026-12-06.

**Upstream update cost**: Medium. Upstream changes move lines and add features, so anchors go stale. After an upstream update the orchestrator runs `check_catalog_anchors.py`, and a slice repairs each entry it names and adds entries for new features. The cost grows with the number of changed files, not with the catalog.

**User-visible check after install**: None in the app. The catalog is a document. It sits outside the SwiftPM package folder, so it never reaches the app bundle.

**Worth doing**: Yes. The operator asked for it. It is also the list the manual test scenarios are written from, and after a merge it shows which fork features to look at.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Nothing lists what the forked app can do. Upstream's README names the headline features. The fork's feature list names each change in one line. A reader cannot tell which feature lives where in the code, or which ones the fork added or changed.

### Purpose
A reader finds every feature of the app in one catalog, each with the file and line where it starts and a mark that says whether it is upstream's or the fork's.

### Rules Applied
Quoted from the skill files, with their paths.

- `.skilled/skills/sk-doc/sk-create-feature-catalog/SKILL.md` section 3: "Root file is always `feature-catalog.md` in lowercase." and "Per-feature files use kebab-case names such as `feature-name.md` without numeric prefixes."
- Section 5: "Start numbered H2 sections with `## 1. OVERVIEW`." and "Do not include a Table of Contents."
- Section 6: a per-feature file has `## 1. OVERVIEW`, `## 2. HOW IT WORKS`, `## 3. SOURCE FILES` and `## 4. SOURCE METADATA`, "Implementation source tables with `File | Layer | Role` columns." and "At least three trigger phrases matching the H3 heading in the root catalog."
- Section 7: "Catalog prose may describe structural rosters derived from links or source tables, but it must not freeze measured counts or dated snapshots."
- Section 8: "Never use underscores in category folder or per-feature filename path segments."
- Templates: `.skilled/skills/sk-doc/sk-create-feature-catalog/assets/feature-catalog-template.md` and `feature-catalog-snippet-template.md`.
- sk-doc has no rule that an anchor carries a line number. Its anchors are file paths in tables. The `file:line` proof of this phase is this project's own rule, and `check_catalog_anchors.py` enforces it.
- The command `.skilled/commands/create/feature-catalog.md` only routes to the skill. Its package validator looks under a skills root, and its behaviour on `transcriber-app/` was not tried. The first task of this phase tries it.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
group                      entries  fork-added  fork-changed
dictation                       19           0             0
transcription-models            17           0             0
meeting-recording               22           1             1
meeting-detection               20           1             1
meetings-library                15           0             1
summaries-and-templates         18           3             3
meeting-chat                    10           0             1
dictionary                      11           5             4
transcript-cleanup               8           0             0
search-and-insights              8           0             2
screen-memory                   12           0             0
typing-suggestions               5           0             0
computer-use                    10           0             0
export-and-hooks                 7           0             2
command-line                    21           1             0
app-shell                       26           0             0
total                          229          11            15

The counts are the measured inventory of task T005 after its reconciliation and after the gate review moved three entries from upstream to fork-changed, read on 2026-12-08. The planning estimate of 2026-12-06 was about 175 entries.
Settings panes: 5, with 27 `settingsSection(` calls. The exact count of settings features is not known yet.
Existing catalogs: root `feature-catalog/` holds 15 files for the skill. `transcriber-app/feature-catalog` does not exist.
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- The inventory of user-visible features, derived from the code and reconciled from three independent readings
- One catalog entry per feature in the sk-doc shape, in 16 category folders
- An `Origin` line per entry: `upstream`, `fork-added` or `fork-changed`, with the fork feature name for the last two
- A section in the root file that lists the fork's entries by link
- At least one implementation row per entry whose Role cell starts with `line N: <symbol>`
- The checker that proves each such anchor, with tests

### Out of Scope
- The skill's own catalog in the root `feature-catalog/`. Phase 024 adds to it
- Test scenarios. Phase 023
- Any feature description taken from memory or from upstream's marketing text instead of the code
- Screenshots
- Measured counts or dates inside catalog prose, which sk-doc forbids

### Files to Change

Source paths are relative to the system folder. `$S` is `transcriber-app/native/sources` and `$T` is `transcriber-app/native/tests/transcriber-tests`. Counts were measured on 2026-12-06 at commit `dce2325`, with patches 0001 to 0014 applied.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `transcriber-app/feature-catalog/feature-catalog.md` | Create | Root file with one H3 per feature, grouped by category, and the fork index |
| `transcriber-app/feature-catalog/<category>/<feature>.md`, 229 files in 16 folders | Create | Per-feature entries in the sk-doc snippet shape |
| `transcriber-app/fork/conversion/check_catalog_anchors.py` | Create | The file and line checker |
| `transcriber-app/fork/conversion/test_check_catalog_anchors.py` | Create | Its tests, run with `python3 -I -m unittest` |
| `transcriber-app/fork/README.md` | Modify | One line that names the catalog and the checker |
| `references/system-map.md` | Modify | One line that names the catalog |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | `scratch/inventory.tsv` lists every user-visible feature with id, category, name, origin, fork feature and anchor file, and every one of the 21 `transcriber-cli` leaf commands and every row of kind `feature` in `transcriber-app/fork/features.tsv` appears in it. |
| REQ-002 | Each inventory row has exactly one per-feature file and one H3 in the root file. |
| REQ-003 | Each per-feature file has the four numbered sections of the sk-doc shape and passes the sk-doc validator. |
| REQ-004 | Each per-feature file has one or more implementation rows whose Role cell starts with `line N: <symbol>`, where the file exists in the converted tree, line N exists and the symbol stands on that line. |
| REQ-005 | Each entry carries an `Origin` line. A fork entry names a fork feature of `transcriber-app/fork/features.tsv`, and each row of kind `feature` there is named by one or more entries. |
| REQ-006 | No Swift file, manifest, patch or test changes, and the gate and the build pass. |
| REQ-007 | No entry holds a personal name, an email address or meeting content. Examples use invented names. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-008 | The catalog holds no measured count and no dated snapshot in prose. |
| REQ-009 | The checker has tests for a good anchor, a missing file, a line out of range, a symbol on another line and an entry with no anchor. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `python3 -I transcriber-app/fork/conversion/check_catalog_anchors.py --catalog transcriber-app/feature-catalog --root transcriber-app | tail -1` ends with `violations=0`
- **SC-002**: the count of per-feature files equals the count of rows in `scratch/inventory.tsv`
- **SC-003**: the sk-doc validator named in `scratch/validator.txt` passes
- **SC-004**: the gate and the build pass with the catalog in the tree
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A worker describes a feature the code does not have | High | The brief gives the inventory row and the anchor file. The checker proves the anchor. `codex` reads a sample of 30 entries against the code, read-only, and the review reads the rest by category |
| Risk | The inventory misses features | Medium | Three independent readings on three routes are reconciled by the orchestrator. The CLI commands and the patches are counted exactly |
| Risk | The sk-doc package validator refuses a folder outside a skill | Medium | The first task tries it. The fallback is `validate_document.py` per file plus the name rule in the checker |
| Risk | Anchors go stale with the next change | Medium | The checker is cheap and runs in every later phase and after every upstream update |
| Dependency | Final names and line numbers from phases 015 to 020 | High | The phase starts only on the commit of phase 021 |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: A wave of 20 workers finishes its slices in under 45 minutes. The checker reads the whole catalog in under 10 seconds.

### Security
- **NFR-S01**: No dispatch brief holds meeting content, a personal name, an email address or a key. A brief names upstream source paths and convention rules only.

### Reliability
- **NFR-R01**: An entry that fails its check twice is written by the orchestrator in the short form: overview, one anchored row and the origin line.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- A feature that spans many files: the entry anchors the entry point and lists the other files without a line.
- A feature that is a setting: it is one entry in the settings category, anchored at the control.
- A fork feature of kind `docs` or `tests`: it gets no entry, since it is not a feature of the app.
- A feature upstream ships but this setup keeps off: it is in the catalog with a line that says so, since the catalog describes the app and not this install.
- Two features with the same kebab name in two categories: allowed, since the path differs.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 20/25 | About 177 new files |
| Risk | 10/25 | Documents can be wrong. No code changes |
| Research | 16/20 | Every feature must be found in the code |
| **Total** | **46/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Answered on 2026-12-06, N5: one entry per feature. The estimate then was about 175. The measured inventory holds 229, and the operator kept one entry per feature on 2026-12-08: `One per entry, 229`.
- Open, not blocking: should features this setup keeps off be left out? The plan keeps them in.
- Not known: whether `validate_catalog_package.py` accepts `--skills-root . --package transcriber-app`. The first task finds out.
<!-- /ANCHOR:questions -->

---
