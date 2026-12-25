---
description: "List open action items across your meetings, grouped by owner."
argument-hint: "[person] [YYYY-MM-DD..YYYY-MM-DD]"
allowed-tools: Read, Bash
---

# /transcriber:actions

List everything still open, grouped by owner.

---

## 1. PURPOSE

Gathers unticked items so none stays behind in one meeting.

---

## 2. CONTRACT

**Inputs:** A person, a range, both or neither. Empty means everyone over the last 14 days. Typed after the command: `$ARGUMENTS`

**Outputs:** The open items per owner, each with its meeting. The reply ends with one `STATUS=` line.

**Limits:**

- Ticks nothing off. That needs the item named and a yes.
- An item without an owner is listed as unassigned.

---

## 3. INSTRUCTIONS

### Step 1: Open The Library Folder

- Work from the folder that holds `sk-cli--skilled-transcriber/`. When the session started above it, find it with `find . -maxdepth 4 -type d -name sk-cli--skilled-transcriber -not -path '*/node_modules/*'` and go there.
- Read `AGENTS.md` and follow its boundaries and loading order, with the local skill when it exists.

### Step 2: Load The Procedure

- Read `sk-cli--skilled-transcriber/references/recaps-and-actions.md`.

### Step 3: Collect The Items

- Run `python3 -I sk-cli--skilled-transcriber/scripts/collect_meetings.py --open-actions --from DATE --to DATE`.
- Filter by the owner of the item, not by who attended.

### Step 4: Group By Owner

- Put the operator first, then the others, then unassigned.

### Step 5: Return Status

- Success: `STATUS=OK ITEMS=<count>`
- Failure: `STATUS=FAIL ERROR="<message>"`

---

## 4. EXAMPLES

| Invocation | Result |
|---|---|
| `/transcriber:actions` | Everyone, last 14 days |
| `/transcriber:actions Robin` | Only items Robin owns |
| `/transcriber:actions 2026-12-01..2026-12-05` | Everyone in that range |

---

## 5. RELATED COMMANDS

- `/transcriber:recap`: adds the decisions around the items
