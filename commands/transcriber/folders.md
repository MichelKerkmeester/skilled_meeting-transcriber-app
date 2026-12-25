---
description: "Review whether your folder tree and filing rules still fit the library, and propose changes."
argument-hint: "(no arguments)"
allowed-tools: Read, Bash
---

# /transcriber:folders

Take a second look at the folder structure.

---

## 1. PURPOSE

Finds empty, overfull and overlapping folders, and rules that name a folder that is gone.

---

## 2. CONTRACT

**Inputs:** none. Any argument is refused.

**Outputs:** One proposed structure with the reason for each change. The reply ends with one `STATUS=` line.

**Limits:**

- Changes nothing. A folder change is a separate request, and a delete needs its own yes.

---

## 3. INSTRUCTIONS

### Step 1: Open The Library Folder

- Work from the folder that holds `sk-cli--skilled-transcriber/`. When the session started above it, find it with `find . -maxdepth 4 -type d -name sk-cli--skilled-transcriber -not -path '*/node_modules/*'` and go there.
- Read `AGENTS.md` and follow its boundaries and loading order, with the local skill when it exists.

### Step 2: Review The Tree

- Follow section 4 of `sk-cli--skilled-transcriber/references/filing.md`.
- When a local skill exists, run `python3 -I sk-setup--skilled-transcriber/scripts/check_local_skill.py` too.

### Step 3: Propose

- Recommend one structure and give the reason per change.
- List the folder changes to ask for, and which filing rules change afterwards.

### Step 4: Return Status

- Success: `STATUS=OK CHANGES=<count>`
- Failure: `STATUS=FAIL ERROR="<message>"`

---

## 4. EXAMPLES

| Invocation | Result |
|---|---|
| `/transcriber:folders` | Reviews the tree and proposes changes |

---

## 5. RELATED COMMANDS

- `/transcriber:file`: moves meetings into the folders that exist
- `/transcriber:local-skill`: records the new structure
