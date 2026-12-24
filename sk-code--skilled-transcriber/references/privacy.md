---
title: "Skilled Transcriber Privacy and Public Repo Boundaries"
description: "Fixtures only, forbidden paths and reads, public repository rules, telemetry boundaries and test data rules for the Skilled Transcriber app."
trigger_phrases:
  - "skilled transcriber privacy rules"
  - "forbidden paths and fixtures only"
  - "public repo meeting content boundary"
  - "anonymous telemetry rule"
importance_tier: important
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber Privacy and Public Repo Boundaries

Open this before touching app data, tests, fixtures, screenshots, logs or any tracked file that might carry user content.

---

## 1. OVERVIEW

### Purpose

State the privacy boundaries: synthetic fixtures only, the paths a session must never read, the public repository content rules and the telemetry limits.

### When to Use

- Writing tests, fixtures, screenshots, catalog entries or playbook scenarios.
- Checking a diff, commit or screenshot for private content.
- Touching persistence, logs or telemetry.

### Source

- `AGENTS.md` lines 13-35.
- `SKILL.md` lines 82-88.
- `app/AGENTS.md` lines 38-44 and 92-109 before the app contract became a pointer.
- `app/CONTRIBUTING.md` lines 81-85, 104-123 and 142-148 before the slimmed dev setup.
- `scripts/checks/check_playbook_scenarios.py` banned-content checks.

---

## 2. FIXTURES ONLY

- Use synthetic fixtures for tests, provider requests, screenshots and playbook scenarios. Invent names, titles, notes and audio.
- Never commit database files, private transcripts, note text or query results containing user content.
- Never put a real meeting title, colleague name, email address, API key or other secret in a tracked file, commit message, screenshot or fixture.
- Write roles rather than names in tracked files. A rule that needs a local name or folder reads it from the git-ignored `local-settings.json`.

---

## 3. FORBIDDEN PATHS AND READS

Never read, print, copy or commit these while working on app code:

- `meeting-notes/`
- `local-settings.json`
- `config.json` (can still hold API keys from an older app, read named settings only and never print the file or a key)
- `~/Library/Application Support/Skilled Transcriber` and its database, recordings, backups and logs
- Any live database, recording or transcript from the operator's library

Use synthetic fixtures instead. A migration or schema check reads schema metadata and integrity checks only.

---

## 4. TELEMETRY AND NETWORK

- The fork sends no network telemetry. `TranscriberTelemetry` is local-only and the local word counts in Insights come from the on-device database.
- Build scripts carry no analytics identifiers or channel settings.
- Do not add a network analytics vendor or event sender without an operator decision.
- Local diagnostics stay on the Mac and never include audio, transcripts, meeting or calendar titles, call addresses or meeting numbers, clipboard or screen contents, API keys, auth tokens, local file paths, raw logs, database content, raw localized error messages or other user-provided text.
- The one allowed outbound call is Skilled Transcriber's own summary call to the backend the operator set. A session never adds another.

---

## 5. DATABASE AND TEST SAFETY

- Inspect user databases read-only with schema metadata and integrity checks.
- Use SQLite's backup API for live snapshots rather than copying a database and its WAL separately.
- Do not repair user data through ad hoc SQL writes. Store APIs maintain tombstones, sync bookkeeping, source invalidation, derived indexes and media cleanup.
- Chat history, memory and retrieval indexes are local-only. A new field does not implicitly belong in CloudKit, telemetry, exports or CLI output.
- Test databases live in temporary support folders.
- Never delete a dev support folder or reset permissions unless the operator asks.

---

## 6. CHECKLIST BEFORE COMMIT

- Scan the changed files for email addresses, real names, meeting titles, keys and local paths.
- Confirm every test and screenshot uses invented fixtures.
- Confirm no forbidden path was read or staged.
- Run `python3 -I scripts/checks/check_playbook_scenarios.py --playbook app/manual-testing-playbook --catalog app/feature-catalog` and keep its baseline.
