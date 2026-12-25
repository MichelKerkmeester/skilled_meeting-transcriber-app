---
description: "File unfiled meetings by your folder rules, with a plan first and a backup."
argument-hint: "[meeting ids] (default: all unfiled)"
allowed-tools: Read, Bash, Grep, Glob
---

# /transcriber:file

Put new meetings in the right folder.

---

## 1. PURPOSE

Applies the filing rules and asks about the unclear ones.

---

## 2. CONTRACT

**Inputs:** `$ARGUMENTS`: meeting ids, or nothing for every unfiled meeting.

**Outputs:** Old and new folder per meeting, and the backup path.

---

## 3. INSTRUCTIONS

Work from the Skilled Transcriber repository root, the folder that holds `sk-cli--skilled-transcriber/`. When the session started above it, find it with `find . -maxdepth 4 -type d -name sk-cli--skilled-transcriber -not -path '*/node_modules/*'` and go there first.

Read `AGENTS.md` there and follow its boundaries and loading order, with the local skill when it exists. Then:

1. Read `sk-cli--skilled-transcriber/references/filing.md`.
2. List them with `python3 -I sk-cli--skilled-transcriber/scripts/collect_meetings.py --unfiled`.
3. Show the folder per meeting and the rule behind it. Ask only about meetings no rule decides.
4. After a yes, follow section 3 of that reference: dry run, close the app, move, reopen, read back.

---

## 4. RULES

- Never close the app while it records.
- Never create, rename or delete a folder.
