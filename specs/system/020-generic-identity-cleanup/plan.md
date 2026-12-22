---
title: "Implementation Plan: Generic identity cleanup"
description: "Replace organization and operator names in public skill prose, snapshots, fixtures, paths and specs while keeping local filing behavior through local settings."
trigger_phrases:
  - "generic identity cleanup plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Generic identity cleanup

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Python 3.9+, Bash, JavaScript, Markdown, JSON |
| **Framework** | Skilled Transcriber skill scripts and docs |
| **Storage** | Git-ignored `local-settings.json` for local folder names |
| **Testing** | `unittest`, `status.sh`, resummarize list/validate, typed doc validators, strict packet validation |

### Overview
Apply exact generic replacements across tracked skill docs, references, playbooks, snapshots, specs and tests. Introduce `company_folder` local setting in the filing hook, genericize workflow script paths, record the change in packet 020 and release notes, then verify.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Operator asked for autonomous whole-repository cleanup
- [x] Tracked occurrences mapped by category

### Definition of Done
- [x] No organization-name mentions remain in tracked files
- [x] Operator-name prose and examples are generic
- [x] Rule 9 behavior preserved through local settings
- [x] Tests, status, doc validators, changelog and packet validation pass
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Exact textual genericization for docs/fixtures plus a local-configuration indirection for machine-specific folder names.

### Key Components
- **Skill text and snapshots**: operator wording, neutral examples, example vocabulary.
- **Filing hook**: `company_folder` / `TRANSCRIBER_COMPANY_FOLDER` for rule 9.
- **Specs and scripts**: generic parent-repo words, neutral fixtures, `~` and `$HOME` paths.

### Data Flow
`local-settings.json` supplies the live rule 9 folder name. Tracked files carry only generic labels, examples and paths.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Run `python3 -m unittest discover -s tests`, `bash scripts/status.sh`, `resummarize_meetings.py --list --exclude 183`, synthetic hook rule checks, typed `validate_document.py` checks, changelog shape check and strict validation for packet 020.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

Python standard library, Bash, Node for workflow script syntax, and the existing skill validators. No new package.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Revert the tracked changes and restore the previous `local-settings.json` value for `company_folder` if needed. Git history keeps the prior state.
<!-- /ANCHOR:rollback -->
