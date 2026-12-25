---
title: "Conversion Checkers: Source, Catalog and Playbook"
description: "Five Python checkers: one checks the source tree against the written code conventions, one checks the feature catalog against the source, one checks the manual testing playbook against the catalog, one checks the README screenshots against the fixture-only screenshot library, and one checks who the licence notices credit and where they point."
trigger_phrases:
  - "conversion checkers"
  - "convention check"
  - "catalog anchor check"
  - "playbook scenario check"
version: 1.0.0.0
---

# Conversion Checkers: Source, Catalog and Playbook

---

## 1. OVERVIEW

`scripts/checks/` holds five Python checkers with their tests, and one shell checker for the notes page. The checkers guard the app tree in `app/` and the records in `app/maintenance/`, which `app/maintenance/README.md` describes. The build wrapper `scripts/app.sh` runs `check_readme_images.py` in `cmd_build` and `run_tests`, but not in `cmd_previews`, and `scripts/gate-config.sh` holds the shared package path and suite filter the gate runs. `convention_check.py` counts header and comment violations in the source tree. `check_catalog_anchors.py` checks that the feature catalog names files, lines and symbols the source holds. `check_playbook_scenarios.py` checks that the manual testing playbook has one well-formed scenario for every catalog entry. `check_readme_images.py` checks that every local image in the root `README.md` and `app/README.md` resolves directly inside the screenshot library, is listed in its index and is not moving. It also checks the index `Head:` commit for staleness. `check_notice_lines.py` checks that no third-party copyright line credits this product and that every recognized path before the Appendix in `THIRD-PARTY-NOTICES` exists. `scripts/check_licenses.sh` runs it. Each checker runs on its own from the command line. `convention_check.py` reads comments with its own small tokenizer.

`exclusions.txt` holds the paths that `convention_check.py` leaves out. Every Python checker runs with `python3 -I` from the repository root.

---

## 2. KEY FILES

| File | Role |
|---|---|
| `convention_check.py` | Counts header and comment violations and exits nonzero on any. |
| `check_catalog_anchors.py` | Checks that each feature catalog entry names files, lines and symbols the tree holds. |
| `check_playbook_scenarios.py` | Checks that the manual testing playbook holds one well-formed scenario per catalog entry. |
| `check_readme_images.py` | Checks README image paths, index rows, moving marks and the index `Head:` commit against the newest UI commit. |
| `check_notice_lines.py` | Checks the copyright lines, paths and section references of the licence notices. |
| `check_notes_page.sh` | Compiles the notes page without the app and runs its named cases, seeded random edits over every command and a time limit for a long list. |
| `test_convention_check.py` | Unit tests for `convention_check.py`, built with `unittest`. |
| `test_check_catalog_anchors.py` | Unit tests for `check_catalog_anchors.py`, built with `unittest`. |
| `test_check_playbook_scenarios.py` | Unit tests for `check_playbook_scenarios.py`, built with `unittest`. |
| `test_check_readme_images.py` | Unit tests for `check_readme_images.py`, built with `unittest` in temporary git repositories. |
| `test_check_notice_lines.py` | Unit tests for `check_notice_lines.py`, built with `unittest` in temporary folders. |
| `exclusions.txt` | Paths that `convention_check.py` leaves out. |

---

## 3. USAGE

All commands run from the repository root, the Python ones with `python3 -I`. Each block gives the exact command lines. The last output line follows the block.

**`convention_check.py`**

```bash
python3 -I scripts/checks/convention_check.py <root>
python3 -I scripts/checks/convention_check.py <root> --scope <file list>
python3 -I scripts/checks/convention_check.py <root> --scope <file list> --verbose
```

The last line is `violations=<n>`.

Only real comments count. A `//` inside a string literal, a raw string, a multi-line string or a regex literal is not a comment. The rules are `header-missing`, `spdx-missing`, `comment-lowercase`, `comment-trailing` and `comment-issue-id`. `spdx-missing` reports a file with no SPDX-License-Identifier comment line, with more than one or with one whose identifier is not the expected one for its path. It is counted in `violations=<n>`. `comment-issue-id` also rejects task, requirement and check ids, packet ids and `specs/` paths. `comment-history` is printed as advice and is not counted. An exempt comment starts with an identifier, a URL or a directive. It can also continue a sentence from the line above. A trailing comment that starts with a directive, such as `// swiftlint:disable:this`, is not counted as `comment-trailing`. A trailing `#` comment in a Python file is not counted either. `--verbose` prints `<path>:<line>: <rule>` before the totals.

Without `--scope` the tool walks `<root>` and takes `.swift`, `.m`, `.h`, `.c`, `.sh` and `.py` files, never under `.git/`, `.build/` or `fork/`. Paths in `exclusions.txt` are skipped. A shell file is checked for its header only. A shell file whose line 1 does not start with `#` is reported as `skipped <path>: line 1 is code`.

**`check_catalog_anchors.py`**

```bash
python3 -I scripts/checks/check_catalog_anchors.py --catalog app/feature-catalog --root app
python3 -I scripts/checks/check_catalog_anchors.py --catalog app/feature-catalog --root app --inventory <tsv> --features <tsv>
```

The last line is `entries=<n> anchors=<n> violations=<n>`.

It prints one line per finding before the totals. It checks that every source and test path of an entry exists under `--root`, that each `line <n>: <symbol>` anchor names a symbol the file holds on that line, that the origin line is `upstream` or names a fork feature, and that every link of `feature-catalog.md` reaches an entry. `--inventory` takes a table with the columns `category` and `name` and reports each row without an entry and each entry without a row. `--features` takes the fork feature table and reports a fork feature that no entry names. Run it after a change to the source, because a changed file moves lines. It never writes a file.

**`check_playbook_scenarios.py`**

```bash
python3 -I scripts/checks/check_playbook_scenarios.py --playbook app/manual-testing-playbook --catalog app/feature-catalog
```

The last line is `scenarios=<n> entries=<n> violations=<n>`.

It prints one line per finding before the totals. It pairs every catalog entry with one scenario in the same folder and file name, and reports an entry without a scenario, a scenario without an entry, two scenarios with one id and a gap in the ids. The root file of the playbook names the ids of removed scenarios, which leave no gap and may not come back. In each scenario it checks the five sections in order, a known `Needs:` value, a preconditions list, the required fields, at least one numbered step, a `FAIL when` sentence, the link back to its catalog entry, an undo line and every relative link. It also reports an email address, a key, a home folder path, a banned word or a leftover placeholder. Run it after a change to the playbook or the catalog. It never writes a file.

**`check_readme_images.py`**

```bash
python3 -I scripts/checks/check_readme_images.py --root .
```

It prints one `readme_images=<n> missing=<n> unlisted=<n> moving=<n> stale=<n>` line and `RESULT: PASS` or `RESULT: FAIL`. A `stale` failure means the index `Head:` commit is older than the newest commit touching `app/native/sources/native-app`, so a UI change landed without a re-render.

**`check_notice_lines.py`**

```bash
python3 -I scripts/checks/check_notice_lines.py --root .
```

The last line is `notice_faults=<n>`.

**`check_notes_page.sh`**

```bash
scripts/checks/check_notes_page.sh
scripts/checks/check_notes_page.sh 50 20000 1000
```

The last line is `cases=<n> failed=<n> steps=<n> exact=<n>/<n> seeds_failed=<n> slow=<n> slash_menus=<n>`.

The arguments are the number of seeds, the steps for each seed and the first seed. Without them it runs 60 seeds of 80 steps from first seed 1. The app tests run the same 60 seeds from the same first seed with 120 steps per seed, because at 80 steps the default seeds never apply a strikethrough mark. It compiles `notes-block-document.swift`, `notes-block-interactions.swift` and `notes-block-page.swift` with `notes-page-run.swift` and `notes-page-cases.swift` in a temporary folder, so it needs no app build, no package and no window. A failure prints its seed, its step, the notes before the step and what they became. A command that never ran fails the check as well, and so does a key or a Duplicate that takes more than 50 milliseconds in 300 lines kept as their source. A pass covers the page alone. The text view and its menus are checked by the app tests.

---

## 4. EXIT CODES

| Tool | 0 | 1 | 2 |
|---|---|---|---|
| `convention_check.py` | `violations=0`. | One or more violations. A root or scope file that cannot be used also returns 1. | A scope list that is empty or names a path that is no file under the root. |
| `check_catalog_anchors.py` | `violations=0`. | One or more findings. | The catalog or root is no folder, the inventory cannot be read or lacks category and name, or the feature table cannot be read. The feature table's columns are not validated. |
| `check_playbook_scenarios.py` | `violations=0`. | One or more findings. | The playbook or catalog is no folder, or an argument is missing. |
| `check_notice_lines.py` | `notice_faults=0`. | One or more faults. | None. A missing notices file stops it with an error. |
| `check_notes_page.sh` | No case and no seed failed, every command and the slash menu ran and nothing was slow. | A failure, a command that never ran, a slow key or command, or a compile error. | None. |
| `check_readme_images.py` | `RESULT: PASS`. | One or more of `missing`, `unlisted`, `moving` or `stale` is nonzero. | None; a missing root fails the summary. |

---

## 5. TESTS

Run from the repository root.

```bash
python3 -I -m unittest discover -s scripts/checks -p "test_*.py"
```

The tests are named `test_<tool>.py`, use `unittest` and build their inputs in a temporary folder. A test never reads a file outside its own folder and the temporary folder. The discovery pattern reads every test module in the folder.

---

## 6. WHAT THE CHECKERS NEVER DO

- They never change program logic or write into the source tree.
- They never use the network.
- They never import a package outside the Python standard library.
- `convention_check.py`, `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `check_readme_images.py` and `check_notice_lines.py` never write a file.
- `convention_check.py` leaves out the paths listed in `exclusions.txt`.
