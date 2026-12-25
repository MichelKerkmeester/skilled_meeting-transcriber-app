---
description: "Build, extend or check a private local skill with your own people, folders and meeting names."
argument-hint: "[check]"
allowed-tools: Read, Write, Edit, Bash, Grep, Glob
---

# /transcriber:local-skill

Teach a session your own names and folders, outside the public repository.

---

## 1. PURPOSE

Keeps the facts of one library in one git-ignored folder that every session reads.

---

## 2. CONTRACT

**Inputs:** `check`, or nothing to build or extend. Typed after the command: `$ARGUMENTS`

**Outputs:** The built, extended or checked local skill, with each open finding. The reply ends with one `STATUS=` line.

**Limits:**

- Nothing from the local skill goes into a tracked file.
- A remote or a push needs its own yes.
- Never scaffolds over an existing local skill.

---

## 3. ARGUMENT ROUTING

```text
typed text
    ├─► empty         → build, or extend when one exists
    ├─► check         → check only
    └─► anything else → treat as the fact to add, and confirm it first
```

---

## 4. INSTRUCTIONS

### Step 1: Open The Library Folder

- Work from the folder that holds `sk-cli--skilled-transcriber/`. When the session started above it, find it with `find . -maxdepth 4 -type d -name sk-cli--skilled-transcriber -not -path '*/node_modules/*'` and go there.
- Read `AGENTS.md` and follow its boundaries and loading order, with the local skill when it exists.

### Step 2: Load The Setup Skill

- Read `sk-setup--skilled-transcriber/SKILL.md`.

### Step 3: Build, Extend Or Check

- `check`: skip to the next step.
- No local skill yet: follow `sk-setup--skilled-transcriber/references/setup-workflow.md` from the interview on.
- A local skill exists: ask what to add or correct, then edit its files.

### Step 4: Check The Result

- Run `python3 -I sk-setup--skilled-transcriber/scripts/check_local_skill.py`.
- Explain each `FAIL` and each note in plain words.

### Step 5: Return Status

- No `FAIL` line: `STATUS=OK`
- A `FAIL` line is left: `STATUS=FAIL ERROR="<first finding>"`

---

## 5. EXAMPLES

| Invocation | Result |
|---|---|
| `/transcriber:local-skill` | Interviews you, or extends the skill you have |
| `/transcriber:local-skill check` | Compares the local skill with the library and changes nothing |

---

## 6. RELATED COMMANDS

- `/transcriber:doctor`: runs the same check with the other four
- `/transcriber:share`: uses the sharing rules of the local skill
