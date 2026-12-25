---
description: "Regenerate many summaries after a template change, with a trial, backups and validation."
argument-hint: "[meeting ids|period] (default: propose a scope)"
allowed-tools: Read, Write, Edit, Bash, Grep, Glob
---

# /transcriber:resummarize

Refresh summaries in bulk.

---

## 1. PURPOSE

Brings older summaries up to the current templates without losing them.

---

## 2. CONTRACT

**Inputs:** `$ARGUMENTS`: meeting ids, a period or nothing. Nothing means propose a scope and wait.

**Outputs:** Counts of applied, skipped and failed, and where the backups are.

---

## 3. INSTRUCTIONS

Work from the Skilled Transcriber repository root, the folder that holds `sk-cli--skilled-transcriber/`. When the session started above it, find it with `find . -maxdepth 4 -type d -name sk-cli--skilled-transcriber -not -path '*/node_modules/*'` and go there first.

Read `AGENTS.md` there and follow its boundaries and loading order, with the local skill when it exists. Then:

1. Read `sk-cli--skilled-transcriber/references/batch-resummarize.md`.
2. List the targets and state their number, because each one is a model call.
3. Generate and validate one meeting first and show it.
4. After a yes, run the rest and apply only what validates.

---

## 4. RULES

- Every summary gets a backup before it changes.
- Leave out meetings with notes the operator edited, unless they are named.
