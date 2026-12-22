---
title: "GitHub Workflows: Repository CI Gates"
description: "GitHub Actions workflows of this repository. They check the fork's own tooling, never build the app."
trigger_phrases:
  - "GitHub Actions workflows"
  - "repository CI gates"
  - "conversion checker tests"
  - "convention and license checks"
version: 1.0.0.0
---

# GitHub Workflows: Repository CI Gates

---

## 1. OVERVIEW

`.github/workflows/` holds this repository's GitHub Actions definitions. They check the fork's own checkers, source conventions and licence layout under `app/`, `scripts/` and the root licence and notice files. None of them builds or tests the Skilled Transcriber app, because that needs macOS and runs on the operator's Mac through `scripts/app.sh`.

The workflows of the upstream project are not kept. They built and released upstream's app and never ran from `app/`.

---

## 2. CONTENTS

| Workflow | Responsibility |
|---|---|
| `conversion-tools.yml` | Runs the unit tests of the checkers in `scripts/checks/` on every change under `scripts/checks/`. |
| `docs-check.yml` | Runs `check_readme_images.py` on README, docs and screenshot changes, so a UI change without a re-render fails as stale. |
| `doc-checks.yml` | Runs the checker tests, the convention checker and the licence layout check (including the top-level `THIRD-PARTY-NOTICES` file) on changes under `app/`, `LICENSE`, `THIRD-PARTY-NOTICES`, `scripts/check_licenses.sh` and the workflow file. |
