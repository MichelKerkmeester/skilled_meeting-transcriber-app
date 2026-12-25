---
description: "Check the library, app, skills, local skill and commands, and name the repair for each failure."
argument-hint: "[library|app|skills|local|commands] (default: all)"
allowed-tools: Read, Bash, Grep, Glob
---

# /transcriber:doctor

One read-only health check for the whole setup.

---

## 1. PURPOSE

Shows what is healthy and, for each failure, the one step that repairs it.

---

## 2. CONTRACT

**Inputs:** `$ARGUMENTS`: one target or nothing for all. Refuse any other word and list the targets.

**Outputs:** A line per target and a repair per failure.

---

## 3. INSTRUCTIONS

Work from the Skilled Transcriber repository root, the folder that holds `sk-cli--skilled-transcriber/`. When the session started above it, find it with `find . -maxdepth 4 -type d -name sk-cli--skilled-transcriber -not -path '*/node_modules/*'` and go there first.

Read `AGENTS.md` there and follow its boundaries and loading order, with the local skill when it exists. Then:

1. Run the checks of the chosen targets from the table below. They do not depend on each other, so run them in one call.
2. Read each exit status and each `FAIL` line. A check that could not run is `SKIP` with its reason, never a pass.
3. Report one line per target: `PASS`, `FAIL` or `SKIP`, then the repair for each failure.

---

## 4. RULES

- Change nothing, also when the repair is one command. Offer it and wait for a yes.
- Never print a key or a line from `config.json`.
- Stop at a failed database check or a missing recording, and say so first.

---

## 5. TARGETS

| Target | Check | Repair |
|---|---|---|
| `library` | `bash sk-cli--skilled-transcriber/scripts/status.sh` | The area it names, per `sk-cli--skilled-transcriber/references/system-map.md` |
| `app` | `bash scripts/app.sh status` | `bash scripts/app.sh build`, then `install`, never while recording |
| `skills` | `python3 -I -m unittest discover -s sk-cli--skilled-transcriber/tests` and the same for `sk-setup--skilled-transcriber/tests` | Report the failing test. A changed skill file is the usual cause |
| `local` | `python3 -I sk-setup--skilled-transcriber/scripts/check_local_skill.py` | `/transcriber:local-skill` |
| `commands` | `python3 -I sk-setup--skilled-transcriber/scripts/link_commands.py --check` | The same script with `--runtime NAME` |

No local skill is a `PASS`, because it is optional.
