---
title: "Skilled Transcriber Python and Shell Rules"
description: "Repo script rules for Python and shell: header forms, shellcheck, the deferred strict-mode decision and pointers to the shared sk-code-skilled Python and shell references."
trigger_phrases:
  - "skilled transcriber python and shell"
  - "repo script header forms"
  - "shellcheck and strict mode"
  - "sk-code-skilled python and shell pointers"
importance_tier: normal
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber Python and Shell Rules

Open this before adding or changing a Python or shell script in the repository or the fork layer. Generic Python and shell standards live in the shared `sk-code-skilled` surface.

---

## 1. OVERVIEW

### Purpose

State the repo-specific script rules and point at `sk-code-skilled` instead of copying its generic Python and shell references.

### When to Use

- Adding or changing a script under `scripts/`, `app/scripts/` or `scripts/checks/`.
- Checking a script against the convention checker or `shellcheck`.

### Source

Distilled from `references/code-conventions.md` lines 213-252 at commit `2a15bfa9`, `app/maintenance/README.md` section 3 and `specs/system/010-app-fork-improvements/075-sk-code-alignment/spec.md` lines 312-327.

---

## 2. SHARED SK-CODE-SKILLED SURFACE

- Python: `.skilled/skills/sk-code/sk-code-skilled/references/python/style-guide.md`, `quality-standards.md`, `quick-reference.md` and `assets/checklists/python-checklist.md`.
- Shell: `.skilled/skills/sk-code/sk-code-skilled/references/shell/style-guide/`, `quality-standards/`, `quick-reference/` and `assets/checklists/shell-checklist.md`.
- This local file keeps only the repository-specific header form, checker and deferred decisions. No copy of the generic rules is kept here.

---

## 3. REPOSITORY SCRIPT RULES

- Python files open with a shebang and encoding line when present, then three `#` lines: `# ` plus 63 `─` characters, `# MODULE: <Name>` and the same rule line. The name is the stem in title case, such as `Build Native App`.
- During a comment-only conversion, do not add or edit a module docstring because it changes `__doc__`. Ordinary script authoring follows the shared Python docstring rules.
- Shell files open with line 1 unchanged, then three `#` lines: the rule line, `# COMPONENT: <NAME IN CAPITALS>` and the rule line. The header is lines 2 to 4.
- A shell script carries exactly one `# SPDX-License-Identifier: Apache-2.0` line directly under the three-line header. Every script in `scripts/` and `app/scripts/` keeps that line today.
- The checker enforces only a non-empty name after the prefix, so the exceptions below are convention, not checked rule.
- A shell test script may move TEST to the end of the name or shorten the stem: `APP INSTALL TEST` for `test_app_install.sh`, `UPDATE FEED PUBLICATION TEST` for `test_update_feed_publication.sh` and `DEV SEED TEST` for `test_dev_seed_from_prod.sh`.
- A shell wrapper may carry a descriptive name: `APP WRAPPER` for `app.sh` and `TRANSCRIBER SPM CACHE` for `spm_cache.sh`.
- A Python test under `scripts/checks/` uses the `<Name> Tests` form, such as `Convention Check Tests` for `test_convention_check.py`, while the `app/scripts/` test files keep Test first.
- A Python script may carry a descriptive name: `Check Screenshot Set` for `check_set.py`.
- A shell file whose line 1 does not start with `#` is skipped by the checker and reported as `skipped <path>: line 1 is code`.
- Shell dividers use one `#` line in the numbered ALL-CAPS form. No tool writes or checks them.
- The deferred strict-mode decision from `013-code-conventions` stays open. Do not add `set -euo pipefail` to an existing script and do not change its shebang. Six of the original scripts rely on the current behaviour.
- A comment-only conversion pass is a review rule, not a checker rule today: the Python `ast.dump` must stay equal, and the shell old file must stay a subsequence of the new one with only blank or `#` lines inserted. No command in this repository runs that comparison.
- The 075 Track B audit scope covers the root `scripts/`, `app/scripts/` and the checker folder, now `scripts/checks/`. Root Python scripts historically used `# COMPONENT:` where the checker expects `# MODULE:`.

---

## 4. CHECKS

Run from the repository root:

```bash
bash -n scripts/app.sh
shellcheck scripts/app.sh
python3 -I scripts/checks/convention_check.py app
python3 -I -m unittest discover -s scripts/checks -p "test_*.py"
```

- `bash -n` and `shellcheck` print no output when they pass.
- `convention_check.py` ends with `violations=<n>`. The checker checks the header and the SPDX-License-Identifier line of a shell file and none of the comment rules. A shell file without exactly one expected SPDX line fails with spdx-missing.
- The conversion unit tests end with `OK`.
