---
description: "Write a daily or weekly recap from your meetings, with decisions, owners and sources."
argument-hint: "[daily|weekly|YYYY-MM-DD|YYYY-MM-DD..YYYY-MM-DD]"
allowed-tools: Read, Bash, Grep, Glob
---

# /transcriber:recap

A decision-first recap of a day, a week or a range.

---

## 1. PURPOSE

Turns the meetings of a period into one short recap.

---

## 2. CONTRACT

**Inputs:** `$ARGUMENTS`: a period. Nothing means the last working day.

**Outputs:** The recap in the chat.

---

## 3. INSTRUCTIONS

Work from the Skilled Transcriber repository root, the folder that holds `sk-cli--skilled-transcriber/`. When the session started above it, find it with `find . -maxdepth 4 -type d -name sk-cli--skilled-transcriber -not -path '*/node_modules/*'` and go there first.

Read `AGENTS.md` there and follow its boundaries and loading order, with the local skill when it exists. Then:

1. Read `sk-cli--skilled-transcriber/references/recaps-and-actions.md`.
2. Collect the period with `python3 -I sk-cli--skilled-transcriber/scripts/collect_meetings.py --from DATE --to DATE`.
3. Write the recap by the procedure in that reference.

---

## 4. RULES

- Read only. Writing a recap back to a meeting needs a separate yes.
- Name the meeting each point came from.
