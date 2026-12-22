---
title: "Implementation Plan: Generic meeting template names"
description: "Rename the two branded templates to Meeting and Daily across the skill repository, scripts, tests, docs, snapshot, live Skilled Transcriber metadata and exports."
trigger_phrases:
  - "generic template names plan"
  - "template rename plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Generic meeting template names

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Python 3.9+, Bash, Markdown, JSON, SQLite |
| **Framework** | Skilled Transcriber skill scripts and `transcriber-cli` |
| **Storage** | `config.json` custom template names and `meetings.selected_template_name` |
| **Testing** | `unittest`, `status.sh`, `resummarize_meetings.py --list/--validate`, typed doc validators, strict packet validation |

### Overview
Perform exact generic-name replacements in tracked skill files and specs, update script logic and tests, then rename live config and meeting metadata with Skilled Transcriber closed after backups. Refresh exports and verify the live library and documentation.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Operator asked to remove branded template names for external repo users
- [x] Live config, database and export state inspected read-only

### Definition of Done
- [x] Tracked files carry no branded template names, identifiers or output keys
- [x] Scripts and tests pass with generic names
- [x] Live config and database names match Meeting and Daily; backups exist
- [x] Typed doc validators, changelog shape and packet strict validation pass
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Exact, auditable renames at every surface that names a template plus a closed-app metadata migration.

### Key Components
- **Skill source**: `scripts/render_summary.py`, `scripts/resummarize_meetings.py`, `scripts/status.sh`, `scripts/collect_meetings.py`.
- **Public docs and data**: references, catalog, playbook, README files, changelog, snapshot and tracked specs.
- **Live library**: Skilled Transcriber `config.json`, `transcriber.db` `selected_template_name` and `meeting-notes/` exports.

### Data Flow
Snapshot and docs define **Meeting** and **Daily**. Scripts and tests use those names. Live Skilled Transcriber config and database rows carry the same names; exports render the Template header from the database.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Run `python3 -m unittest discover -s tests`, `python3 -I scripts/resummarize_meetings.py --list --exclude 183`, `--validate` against the personal scratch outputs, `bash scripts/status.sh`, typed `validate_document.py` checks, changelog shape check and strict validation for packets 017, 018 and 019.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

Python standard library, `sqlite3`, `transcriber-cli` and the local Skilled Transcriber database. No new package.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Restore `config-backup-2026-12-15-2304-before-template-rename.json` over `config.json` and `transcriber-backup-2026-12-15-2304-before-template-rename.db` over `transcriber.db` with Skilled Transcriber closed, removing stale WAL/SHM files, or revert the tracked changes.
<!-- /ANCHOR:rollback -->
