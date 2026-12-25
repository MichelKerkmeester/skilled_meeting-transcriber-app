---
description: "Build, extend or check a private local skill with your own people, folders and meeting names."
argument-hint: "[check] (default: set up or extend)"
allowed-tools: Read, Write, Edit, Bash, Grep, Glob
---

# /transcriber:local-skill

Teach a session your own names and folders, outside the public repository.

---

## 1. PURPOSE

Runs the setup skill, so your facts stay in one git-ignored folder.

---

## 2. CONTRACT

**Inputs:** `$ARGUMENTS`: `check` to only check, or nothing to build or extend.

**Outputs:** A checked local skill, or the findings of the check.

---

## 3. INSTRUCTIONS

Work from the Skilled Transcriber repository root, the folder that holds `sk-cli--skilled-transcriber/`. When the session started above it, find it with `find . -maxdepth 4 -type d -name sk-cli--skilled-transcriber -not -path '*/node_modules/*'` and go there first.

Read `AGENTS.md` there and follow its boundaries and loading order, with the local skill when it exists. Then:

1. Read `sk-setup--skilled-transcriber/SKILL.md`.
2. For `check`, run `python3 -I sk-setup--skilled-transcriber/scripts/check_local_skill.py`, explain each finding and stop.
3. Otherwise follow `sk-setup--skilled-transcriber/references/setup-workflow.md`. Extend an existing `sk-local--skilled-transcriber/` and never scaffold over it.

---

## 4. RULES

- Nothing from the local skill goes into a tracked file.
- Ask before creating a remote or pushing.
