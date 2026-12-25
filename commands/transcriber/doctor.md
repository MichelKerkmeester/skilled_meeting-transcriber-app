---
description: "Check the library, app, skills, local skill and commands, and name the repair for each failure."
argument-hint: "[library|app|skills|local|commands]"
allowed-tools: Read, Bash
---

# /transcriber:doctor

Run one read-only health check over the whole setup.

---

## 1. PURPOSE

Shows what is healthy and names the one step that repairs each failure.

---

## 2. CONTRACT

**Inputs:** One target, or nothing for all five. Typed after the command: `$ARGUMENTS`

**Outputs:** One line per target, with a repair for each failure. The reply ends with one `STATUS=` line.

**Limits:**

- Changes nothing. A repair runs only after a separate yes.
- Never prints a key or a line from `config.json`.
- A check that could not run is `SKIP` with its reason, never a pass.

---

## 3. ARGUMENT ROUTING

```text
typed text
    ├─► empty                                     → all targets
    ├─► library | app | skills | local | commands → that target
    └─► anything else                             → list the targets and stop
```

| Target | Check | Repair |
|---|---|---|
| `library` | `bash sk-cli--skilled-transcriber/scripts/status.sh` | The area it names, per `sk-cli--skilled-transcriber/references/system-map.md` |
| `app` | `bash scripts/app.sh status` | `bash scripts/app.sh build`, then `bash scripts/app.sh install`, never while recording |
| `skills` | `python3 -I -m unittest discover -s sk-cli--skilled-transcriber/tests` and the same with `sk-setup--skilled-transcriber/tests` | The failing test names the file to look at |
| `local` | `python3 -I sk-setup--skilled-transcriber/scripts/check_local_skill.py` | `/transcriber:local-skill` |
| `commands` | `python3 -I sk-setup--skilled-transcriber/scripts/link_commands.py --check` | `python3 -I sk-setup--skilled-transcriber/scripts/link_commands.py --runtime NAME` |

A missing local skill passes, because it is optional.

---

## 4. INSTRUCTIONS

### Step 1: Open The Library Folder

- Work from the folder that holds `sk-cli--skilled-transcriber/`. When the session started above it, find it with `find . -maxdepth 4 -type d -name sk-cli--skilled-transcriber -not -path '*/node_modules/*'` and go there.
- Read `AGENTS.md` and follow its boundaries and loading order, with the local skill when it exists.

### Step 2: Run The Checks

- Run the checks of the chosen targets from section 3. They do not depend on each other, so start them together.
- Read each exit status and each `FAIL` line.

### Step 3: Report

- Name a failed database check or a missing recording first.
- Give one line per target, then the repair for each failure.

### Step 4: Return Status

- Every target passes: `STATUS=OK RESULT=healthy`
- A target fails: `STATUS=FAIL ERROR="<targets>"`
- Unknown target: `STATUS=FAIL ERROR="unknown target: <word>"`

---

## 5. EXAMPLES

| Invocation | Result |
|---|---|
| `/transcriber:doctor` | All five checks |
| `/transcriber:doctor library` | Only the database, recordings, folders and settings |
| `/transcriber:doctor everything` | Refused, with the list of targets |

---

## 6. RELATED COMMANDS

- `/transcriber:local-skill`: repairs a failing `local` target
- `/transcriber:folders`: reviews the folder tree itself
