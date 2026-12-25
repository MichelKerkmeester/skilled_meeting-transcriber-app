---
description: "Review whether your folder tree and filing rules still fit the library. Proposes only."
argument-hint: "(no arguments)"
allowed-tools: Read, Bash, Grep, Glob
---

# /transcriber:folders

A second look at the folder structure.

---

## 1. PURPOSE

Finds empty, overfull and overlapping folders, and rules that name a folder that is gone.

---

## 2. CONTRACT

**Inputs:** `$ARGUMENTS`: none. Refuse any argument.

**Outputs:** A proposal the operator can carry out in the app.

---

## 3. INSTRUCTIONS

Work from the Skilled Transcriber repository root, the folder that holds `sk-cli--skilled-transcriber/`. When the session started above it, find it with `find . -maxdepth 4 -type d -name sk-cli--skilled-transcriber -not -path '*/node_modules/*'` and go there first.

Read `AGENTS.md` there and follow its boundaries and loading order, with the local skill when it exists. Then:

1. Read section 4 of `sk-cli--skilled-transcriber/references/filing.md` and follow the structure review.
2. When a local skill exists, also run `python3 -I sk-setup--skilled-transcriber/scripts/check_local_skill.py`.
3. Give one recommended structure with the reason for each change.

---

## 4. RULES

- Change nothing. The operator changes folders in the app.
