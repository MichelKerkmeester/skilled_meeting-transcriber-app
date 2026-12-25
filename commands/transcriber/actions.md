---
description: "List open action items across your meetings, grouped by owner."
argument-hint: "[person] [period]"
allowed-tools: Read, Bash, Grep, Glob
---

# /transcriber:actions

Everything still open, in one list.

---

## 1. PURPOSE

Gathers unticked items so nothing stays behind in one meeting.

---

## 2. CONTRACT

**Inputs:** `$ARGUMENTS`: a person, a period, both or neither. Nothing means everyone over the last two weeks.

**Outputs:** A list per owner.

---

## 3. INSTRUCTIONS

Work from the Skilled Transcriber repository root, the folder that holds `sk-cli--skilled-transcriber/`. When the session started above it, find it with `find . -maxdepth 4 -type d -name sk-cli--skilled-transcriber -not -path '*/node_modules/*'` and go there first.

Read `AGENTS.md` there and follow its boundaries and loading order, with the local skill when it exists. Then:

1. Read `sk-cli--skilled-transcriber/references/recaps-and-actions.md`.
2. Run `python3 -I sk-cli--skilled-transcriber/scripts/collect_meetings.py --open-actions --from DATE --to DATE`.
3. Group by owner, with the meeting and date of each item. Mark an item without an owner as unassigned.

---

## 4. RULES

- Tick nothing off unless the operator names the item.
