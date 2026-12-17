---
title: "Implementation Plan: Phase 73: prerelease-version-renumber"
description: "How the skill changelog moves to a 0.1.x line: rename the twelve entries in patch order, rewrite each version string, anchor SKILL.md, then the index, the history line, the app decision and the gates."
trigger_phrases:
  - "prerelease version renumber plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 73: prerelease-version-renumber

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Markdown with YAML frontmatter, git, the sk-doc Python checkers |
| **Files** | Twelve `changelog/` entries, `SKILL.md`, `changelog/README.md`, `references/history-and-open-items.md`, and the app changelog on Q1 (a) |
| **Testing** | `check_changelog_shape.py`, `validate_document.py`, `hvr_scan.py`, the folder link check, `validate.sh --strict`, a final grep |

### Overview

The version lives in four places per entry: the filename, the title, the two identity phrases and the `version` key. The body does not hold a version. So one rename and four string edits per file, in ascending order, and the changelog index follows. `SKILL.md` then takes the highest new number. Everything else is a record of the past and stays as it is.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] This packet validates with `RESULT: PASSED`
- [ ] The operator answers Q1 and Q2, and Q1 decides whether the app files are in phase 4
- [ ] The baseline from T001 is captured, including the tag count and the current shape-gate output

### Definition of Done
- [ ] Every row of `acceptance-criteria.md` is `Met`
- [ ] `ls changelog` lists only `README.md` and the twelve `v0.1.*` files from `v0.1.0.0.md` through `v0.1.11.0.md`
- [ ] `rg -n '^version:' SKILL.md` prints `0.1.11.0`
- [ ] The shape gate prints `PASS` for each entry, and the link check reports no broken target
- [ ] `git status --porcelain` names only the intended files, committed under the overnight directive default with the Spec trailer and no tag or push
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- The mapping is the single source of truth: old number to new number, one row per release, ascending (`spec.md` section 3.1).
- Rename first, edit second, so a half-done file is never linked from the index. Each file is renamed to the name it will keep.
- The entry edit touches only the title, the two identity phrases and the `version` key. The H1, the summary, the glance list and the upgrade note are untouched, and the compact shape stays.
- `SKILL.md` takes the highest new number, 0.1.11.0, because the frontmatter versioning standard compares the skill edition with the highest changelog filename.
- The index table is rewritten in one pass, in ascending order, so a reader sees the same order the files have.
- The history gets one dated line that names both older numbers and the mapping. Existing rows are never edited.
- The app changelog is a separate scheme and a separate commit step, gated on Q1, with the upstream base noted once in its README and the bundle flowing from Q2 and Q7. Under the new name Skilled Transcriber its line starts at `0.1.0.0`, now holds `v0.1.0.0.md` and `v0.1.1.0.md`, its folder is `app/changelog/` after 074 and 078, and the bundle default is 0.1.1.0.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Baseline and mapping (owner DeepSeek)
Capture the current tree: the twelve filenames, `SKILL.md:5`, the tag count, the shape-gate output on all twelve entries and the link check. Write the mapping table and the inventory, then check each entry's story order against the table. Records: `W/baseline.txt`, `W/mapping.md`.

### Phase 2: The skill renumber (owner DeepSeek)
Rename the twelve files with `git mv` in ascending order, then edit each one's title, identity phrases and `version` key. Set `SKILL.md:5` to 0.1.11.0. Records: `git status --porcelain`, `rg -n '^version:' changelog/ SKILL.md`.

### Phase 3: The index and the record (owner DeepSeek)
Rewrite the example name and the twelve rows in `changelog/README.md`, check every link, then add the dated history line. Leave every older row and every spec packet's number as written. Records: the link check output, the new history line.

### Phase 4: The app changelog (owner DeepSeek, after Q1 and Q2)
Under (a): rename `v0.8.6-fork.1.md` to `v0.1.0.0.md` and `v0.8.6-fork.2.md` to `v0.1.1.0.md` under the name Skilled Transcriber, set their titles, both identity phrases and H1, rewrite the version scheme section of the app README with upstream `v0.8.6` named once as the base and not in every entry, and apply Q2 and Q7 to the bundle: move it to 0.1.1.0 and its readers. Under (b): change nothing in `app/changelog/` and record the answer. No repin constraint applies: the decision of 2026-12-14 is recorded in the spec and the tooling retirement belongs to 076. Records: the diff, the app README's new section.

### Phase 5: Gates and commit (owner DeepSeek)
Run the shape gate, `validate_document.py` and the voice scan on each renamed entry, the folder link check, and `validate.sh --strict` on this packet. Then read `git status` in this repository and in the AI Systems parent, name every intended file, and commit only on the operator's go-ahead. Records: the gate logs, both status outputs, the commit output.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `python3 .skilled/skills/sk-doc/sk-create-changelog/scripts/check_changelog_shape.py changelog/*.md` prints one `PASS` per file and `fail=0`.
- `python3 .skilled/skills/sk-doc/shared/scripts/validate_document.py` prints no error on each renamed entry and on `changelog/README.md`.
- `python3 .skilled/skills/sk-doc/sk-create-with-human-voice/scripts/hvr_scan.py` reports no hard blocker on each renamed entry.
- The link check over `changelog/` resolves every row's target.
- The four-part check reads the twelve `version:` keys, the twelve filenames and `SKILL.md:5`, and asserts `SKILL.md` equals the highest filename.
- Final grep: `rg -n '1\.1\.[0-9]+\.0|1\.0\.0\.0' changelog/ SKILL.md` prints nothing.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- `060-changelog-tracking`, for the entry shape and the app README wording.
- The sk-doc changelog contract, `sk-create-changelog/SKILL.md`.
- The frontmatter versioning standard, `frontmatter-versioning.md` sections 2 and 3.
- The operator's answer to Q1 and Q2 before phase 4.
- `074-flatten-app-layout` and `078-fork-rebrand-and-sponsor-removal`, which rename the app folder to `app/` and name the product Skilled Transcriber; phase 4 waits for them and writes `app/changelog/` under the new name.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

No branch is created by this packet and no data changes. The work landed in commits `6fe413e`, `2d0cf16`, `8246495` and `f582d21` plus the closing records commit. To undo, revert those commits in reverse order, or run the reverse `git mv` from the mapping table and restore `SKILL.md` and the index from the commit before the renumber. The app entries are renames and text edits, so the revert restores the upstream based names and the bundle default.
<!-- /ANCHOR:rollback -->
