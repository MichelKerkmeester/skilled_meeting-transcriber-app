---
title: "Skilled Transcriber Docs Alignment"
description: "The app docs rules: feature catalog anchors, playbook scenarios, both changelog folders at 0.1.0.0, screenshot index, README alignment, checkers and the land DOCS line."
trigger_phrases:
  - "skilled transcriber docs alignment"
  - "feature catalog and playbook scenario rules"
  - "changelog at 0.1.0.0"
  - "DOCS line and checkers"
importance_tier: important
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber Docs Alignment

Open this when a change alters behaviour or documentation and must leave the catalog, playbook, changelog, screenshots and READMEs aligned.

---

## 1. OVERVIEW

### Purpose

State what every change owes the docs: one catalog entry with anchored source and symbol, one playbook scenario per entry, a changelog bullet in both changelog folders, the screenshot index, README alignment, the four checkers and the land `DOCS` line.

### When to Use

- Landing app behaviour change.
- Editing the feature catalog, manual testing playbook, changelog, README or screenshots.
- Preparing the land note for the 059 loop.

### Source

- `specs/system/010-app-fork-improvements/073-prerelease-version-renumber/spec.md` lines 60, 129-136 and 261-291.
- `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/goal.md` lines 50-54.
- `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/node-check.sh` lines 155-169 and 199-256.
- `app/fork/README.md` lines 41, 193-224.
- `app/changelog/README.md` lines 20-38.
- `app/fork/conversion/README.md`.

---

## 2. FEATURE CATALOG AND PLAYBOOK

- The feature catalog at `app/feature-catalog/` has one entry per behaviour, in 16 category folders plus the root `feature-catalog.md`.
- Each entry names its source and test files, an anchored `line <n>: <symbol>` and whether the origin is upstream or a fork feature. The anchor line must hold the symbol.
- The app playbook at `app/manual-testing-playbook/` has one scenario per catalog entry with the same folder and file name. Its root index holds the run rules, fixtures and index. The root playbook's scenarios use the `MUE-` ids.
- The skill catalog and playbook at `feature-catalog/` and `manual-testing-playbook/` cover the operator-facing skill.
- Run the catalog and playbook checkers after a source, catalog or playbook change and keep their baselines.

---

## 3. CHANGELOGS AT 0.1.0.0

- Both changelogs start at `0.1.0.0` on the pre-release line per 073: the skill changelog at `changelog/` and the app changelog at `app/changelog/`.
- A scan of `changelog/README.md` shows `v0.1.0.0.md` as the first entry and `SKILL.md` version equals the newest entry.
- The app changelog file names its version and the app changes that landed since the previous entry.
- The three changelog folders elsewhere, such as the local mode, keep the same pre-release line.
- Check a changelog with `python3 <Skilled>/.skilled/skills/sk-doc/sk-create-changelog/scripts/check_changelog_shape.py <files>` and expect `PASS` with `fail=0`.

---

## 4. SCREENSHOTS AND README ALIGNMENT

- When a page changes, re-take the screenshot reference set with the fixture-only render harness described in `references/testing/screenshots.md`, update `app/assets/screenshots/screens/index.md` and the contact sheet, and run `python3 app/scripts/check_set.py app/assets/screenshots` with plain `python3`.
- Keep the root `README.md`, `app/README.md`, `app/ARCHITECTURE.md`, the skill references, `references/user-guide.md`, `app/database-schema.md` and the `DOCS` line aligned with the change.
- `check_readme_images.py` checks every README image path, index row, moving mark and the index `Head:` commit against the newest UI commit.
- Do not edit `app/LICENSE`, `app/NOTICE`, the root `LICENSE`, `NOTICE` or `DCO` as part of copy cleanup. Keep legal notices byte-identical.

---

## 5. CHECKERS AND THE DOCS LINE

The four checkers run from the repository root with `python3 -I`:

```bash
python3 -I app/fork/conversion/convention_check.py app
python3 -I app/fork/conversion/check_catalog_anchors.py --catalog app/feature-catalog --root app --features app/fork/features.tsv
python3 -I app/fork/conversion/check_playbook_scenarios.py --playbook app/manual-testing-playbook --catalog app/feature-catalog
python3 -I app/fork/conversion/check_readme_images.py --root .
```

- `convention_check.py` ends with `violations=<n>`. `check_catalog_anchors.py` ends with `entries=<n> anchors=<n> violations=<n>`. `check_playbook_scenarios.py` ends with `scenarios=<n> entries=<n> violations=<n>`. `check_readme_images.py` ends with `readme_images=<n> missing=<n> unlisted=<n> moving=<n> stale=<n>`.
- `DOCS` is a line in the land note that names one doc path per line, or `DOCS none <reason>`. Every path it names must be touched by the change. `node-check.sh` checks that at lines 219-223.
- `check_change_set` requires a changelog bullet under `changelog/` or `app/changelog/`, catalog and playbook updates when `app/.../sources/` changes, and root catalog and playbook updates when a root script other than `scripts/fork.sh` changes.
