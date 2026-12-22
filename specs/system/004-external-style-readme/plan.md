---
title: "Implementation Plan: Skilled Transcriber external-style README"
description: "Write the README from the Media Editor and Product Owner front-page layout, keep every private fact in the references, then scan, validate and check each command it names."
trigger_phrases:
  - "Skilled Transcriber external-style readme plan"
importance_tier: "normal"
contextType: "documentation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Skilled Transcriber external-style README

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Markdown |
| **Framework** | sk-doc front-page register (`sk-create-readme`, `assets/readme-template.md`) |
| **Storage** | None |
| **Testing** | `validate_document.py`, a privacy scan, each script's `--help` |

### Overview
One file is rewritten. Its sections follow the three public READMEs: badges, overview with what's inside, what you get, quick start, how it works, make it yours, safety, checks, structure, FAQ, troubleshooting and related documents. Facts about the operator's own library stay in the references, which the README links to without quoting.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] The operator chose "Prepare a public repo" and packet 004
- [x] The three reference READMEs read for their section order and register

### Definition of Done
- [x] `validate_document.py` reports no error
- [x] The privacy scan prints no match
- [x] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Front-page README.

### Key Components
- **`README.md`**: the public front page.

### Data Flow
None. The README is read by people.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Run `validate_document.py` on the README. Scan it case-insensitively for the team's names, `@`, the company name, `Biscotti`, the operator's folder names and meeting ids. Run each script's `--help` and confirm each relative link resolves.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

`validate_document.py` from the Skilled repository. No new package.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

The previous README is kept as `context/spec-scratch/004-external-style-readme/scratch/README-before.md` (git-ignored). Copy it back over `README.md`.
<!-- /ANCHOR:rollback -->

---
