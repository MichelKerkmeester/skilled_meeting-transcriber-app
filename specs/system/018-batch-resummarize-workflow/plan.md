---
title: "Implementation Plan: Skilled Transcriber batch resummarize workflow"
description: "Add a batch helper script, workflow reference, route intent, tests, catalog and playbook entry for re-summarizing meetings from updated templates."
trigger_phrases:
  - "batch resummarize workflow plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Skilled Transcriber batch resummarize workflow

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Python 3.9+, Markdown |
| **Framework** | Skilled Transcriber skill scripts and `transcriber-cli` |
| **Storage** | Skilled Transcriber SQLite via CLI for notes; direct DB transaction only for template metadata with app closed |
| **Testing** | `unittest` synthetic suite, `--list` live check, strict spec validator, changelog shape check |

### Overview
The helper isolates deterministic batch operations in `scripts/resummarize_meetings.py`, and the reference explains the end-to-end workflow with operator approvals, content-blind subagent batches, backups and rollback. The route, catalog and playbook expose it to future AI sessions.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Operator asked to investigate and upgrade the skill via sk-create-skill
- [x] Existing scripts/reference/catalog/playbook patterns read

### Definition of Done
- [x] Helper compiles, tests pass and `--list` matches target split
- [x] Reference, router intent, SKILL/AGENTS routing, catalog, playbook, changelog and history updated
- [x] Strict validator and changelog shape check pass
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
CLI mode helper with explicit actions and guarded writes.

### Key Components
- **`scripts/resummarize_meetings.py`**: `--list`, `--generate`, `--validate`, `--apply-notes`, `--apply-templates`, built to the sk-code-skilled Python standards.
- **`references/batch-resummarize.md`**: approvals, workflow, validation checkpoints, subagent batches, rollback, related resources, following the sk-create-skill reference template.
- **Routing surfaces**: `ROUTER.md`, `SKILL.md`, `AGENTS.md`, plus the public README and reference/script indexes.

### Data Flow
Live DB + config templates → `resummarize_meetings.py --generate` → `generated/<id>.md` → validate → apply backups + `update-notes` → closed-app metadata transaction → `render_summary.py` → `export_notes.py --all`.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Run `python3 -m unittest discover -s tests`, `python3 -I scripts/resummarize_meetings.py --list --exclude <id>`, `python3 -I scripts/resummarize_meetings.py --validate --out-dir <personal-scratch> --exclude <id>`, `validate_document.py` with explicit types on the new and updated docs, changelog shape check, and strict validation of packet 018.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

Python standard library, `transcriber-cli`, optional `claude` or `opencode` executable for generation. No new package.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Revert the scoped skill doc/script/test changes; the helper is inert unless called. This change modifies no Skilled Transcriber data or template config.
<!-- /ANCHOR:rollback -->
