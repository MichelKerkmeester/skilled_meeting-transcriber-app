---
description: "File unfiled meetings by your folder rules, with a plan first and a backup."
argument-hint: "[meeting-id ...]"
allowed-tools: Read, Edit, Bash
---

# /transcriber:file

Put new meetings in the right folder.

---

## 1. PURPOSE

Applies your filing rules and asks only about the meetings no rule decides.

---

## 2. CONTRACT

**Inputs:** Meeting ids. Empty means every unfiled meeting. Typed after the command: `$ARGUMENTS`

**Outputs:** The filing plan, then what moved after your yes. The reply ends with one `STATUS=` line.

**Limits:**

- Never closes the app while it records.
- Never creates, renames or deletes a folder.
- Moves nothing before a yes on the plan.

---

## 3. INSTRUCTIONS

### Step 1: Open The Library Folder

- Work from the folder that holds `sk-cli--skilled-transcriber/`. When the session started above it, find it with `find . -maxdepth 4 -type d -name sk-cli--skilled-transcriber -not -path '*/node_modules/*'` and go there.
- Read `AGENTS.md` and follow its boundaries and loading order, with the local skill when it exists.

### Step 2: Load The Rules

- Read `sk-cli--skilled-transcriber/references/filing.md`.

### Step 3: Plan

- List the meetings with `python3 -I sk-cli--skilled-transcriber/scripts/collect_meetings.py --unfiled --format json`.
- Pick a folder per meeting by the rules, and name the rule.
- Rehearse with `transcriber-cli folders file ID --folder FOLDER-ID --dry-run`. When the installed app does not know `folders` yet, use `python3 -I sk-cli--skilled-transcriber/scripts/move_meetings.py --dry-run --to FOLDER ID`.

### Step 4: Ask Before Writing

- Show the folder and rule per meeting, with the undecided ones apart.
- Ask one question for the whole plan and wait. Without a yes, write nothing.

### Step 5: Move And Read Back

- Follow section 3 of that reference for the path you rehearsed, and read each folder back. Only the script needs the app closed.
- To undo, move the meetings back to where they were, or follow the rollback in that section.

### Step 6: Return Status

- Success: `STATUS=OK MOVED=<count> BACKUP=<path>`
- Nothing to file: `STATUS=OK MOVED=0`
- Declined at the question: `STATUS=CANCELLED ACTION=cancelled`
- Failure: `STATUS=FAIL ERROR="<message>"`

---

## 4. EXAMPLES

| Invocation | Result |
|---|---|
| `/transcriber:file` | Plans every unfiled meeting |
| `/transcriber:file 212 214` | Plans only these two |

---

## 5. RELATED COMMANDS

- `/transcriber:folders`: reviews the folders themselves
- `/transcriber:doctor library`: shows how many are unfiled
