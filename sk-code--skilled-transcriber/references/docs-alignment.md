---
title: "Skilled Transcriber Docs Alignment"
description: "The app docs rules: feature catalog anchors, playbook scenarios, the changelog folders, screenshot index, README alignment, checkers and the land DOCS line."
trigger_phrases:
  - "skilled transcriber docs alignment"
  - "feature catalog and playbook scenario rules"
  - "changelog folders and versions"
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

State what every change owes the docs: one catalog entry with anchored source and symbol, one playbook scenario per entry, a changelog bullet in the folder that owns the change, the screenshot index, README alignment, the four land checkers and the land `DOCS` line.

### When to Use

- Landing app behaviour change.
- Editing the feature catalog, manual testing playbook, changelog, README or screenshots.
- Preparing a land note for the current packet `done-check.sh` scripts.

### Source

- `specs/system/010-app-fork-improvements/073-prerelease-version-renumber/spec.md` lines 60, 129-136 and 261-291.
- `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/goal.md` lines 50-54.
- `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/node-check.sh`, a retired record (section 5).
- `app/maintenance/README.md` sections 2 and 3.
- `app/changelog/README.md` lines 20-38.
- `scripts/checks/README.md`.

---

## 2. FEATURE CATALOG AND PLAYBOOK

- The feature catalog at `app/feature-catalog/` has one entry per behaviour, in 15 category folders plus the root `feature-catalog.md`.
- Each entry names its source and test files, an anchored `line <n>: <symbol>` and whether the origin is upstream or a fork feature. The anchor line must hold the symbol.
- The app playbook at `app/manual-testing-playbook/` has one scenario per catalog entry with the same folder and file name. Its root index holds the run rules, fixtures and index. The root playbook's scenarios use the `MUE-` ids.
- The skill catalog and playbook at `sk-cli--skilled-transcriber/feature-catalog/` and `sk-cli--skilled-transcriber/manual-testing-playbook/` cover the operator-facing skill.
- Run the catalog and playbook checkers after a source, catalog or playbook change and keep their baselines.

---

## 3. CHANGELOGS

- The app keeps its changelog in `app/changelog/`, and each `sk-*` skill keeps its own in its `changelog/` folder. All of them started at `0.1.0.0` on the pre-release line per 073 and moved on separately since.
- Each `changelog/README.md` lists every entry from `v0.1.0.0.md` on, and a skill's `SKILL.md` version equals its newest entry.
- The app changelog file names its version and the app changes that landed since the previous entry.
- Check a changelog with `python3 <Skilled>/.skilled/skills/sk-doc/sk-create-changelog/scripts/check_changelog_shape.py <files>` and expect `PASS` with `fail=0`.

---

## 4. SCREENSHOTS AND README ALIGNMENT

- When a page changes, re-take the screenshot reference set with the fixture-only render harness described in `references/testing/screenshots.md`, update `app/assets/screenshots/screens/index.md` and the contact sheet, and run `python3 app/scripts/check_set.py app/assets/screenshots` with plain `python3`.
- Keep the root `README.md`, `app/README.md`, `app/ARCHITECTURE.md`, the skill references, `sk-cli--skilled-transcriber/references/user-guide.md`, `app/database-schema.md` and the `DOCS` line aligned with the change.
- `check_readme_images.py` checks every README image path, index row, moving mark and the index `Head:` commit against the newest UI commit.
- Do not edit `app/LICENSE`, `app/NOTICE`, the root `LICENSE`, `NOTICE`, `THIRD-PARTY-NOTICES` or `DCO` as part of copy cleanup. Keep legal notices byte-identical.

---

## 5. CHECKERS AND THE DOCS LINE

The four land checkers run from the repository root with `python3 -I`:

```bash
python3 -I scripts/checks/convention_check.py app
python3 -I scripts/checks/check_catalog_anchors.py --catalog app/feature-catalog --root app --features app/maintenance/features.tsv
python3 -I scripts/checks/check_playbook_scenarios.py --playbook app/manual-testing-playbook --catalog app/feature-catalog
python3 -I scripts/checks/check_readme_images.py --root .
```

- `convention_check.py` ends with `violations=<n>`. `check_catalog_anchors.py` ends with `entries=<n> anchors=<n> violations=<n>`. `check_playbook_scenarios.py` ends with `scenarios=<n> entries=<n> violations=<n>`. `check_readme_images.py` prints `readme_images=<n> missing=<n> unlisted=<n> moving=<n> stale=<n>` and then `RESULT: PASS` or `RESULT: FAIL`.
- `DOCS` is a line in the land note that names one doc path per line, or `DOCS none <reason>`. Every path it names must be touched by the change. The retired `node-check.sh` checked that in its `check_change_set` function.
- The 059 loop and its `node-check.sh` are retired records kept for history: the script carries a RETIRED header dated 2026-12-18, and ADR-003 in the 059 decision record states that nothing may present them as runnable. A land runs the four checkers listed above (`references/verification.md` section 3) and the packet `done-check.sh` scripts. `scripts/checks/` also holds `check_notice_lines.py` and the shell checker `scripts/checks/check_notes_page.sh`. `scripts/check_licenses.sh` runs `check_notice_lines.py` as `python3 -I scripts/checks/check_notice_lines.py --root .`.
- The retired `check_change_set` also required a changelog bullet under `changelog/` or `app/changelog/`, catalog and playbook updates when `app/.../sources/` changes, and root catalog and playbook updates when a root script other than `scripts/fork.sh` changed. `scripts/fork.sh` no longer exists, which is one reason the check is retired.
