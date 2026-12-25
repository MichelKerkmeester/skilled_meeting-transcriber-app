---
title: "Slash commands"
description: "Ten /transcriber commands that start the skill's procedures, with a read-only doctor for the whole setup."
trigger_phrases:
  - "transcriber commands"
  - "transcriber doctor"
  - "slash commands for my meetings"
version: 1.0.0.0
---

# Slash commands

## 1. OVERVIEW

Ten `/transcriber` commands that start the skill's procedures, with a read-only doctor for the whole setup.

A command is a short way in. The procedure stays in the skill, so asking in plain words gives the same result.

---

## 2. HOW IT WORKS

### Running A Command

Each file in `commands/transcriber/` states its inputs, limits, steps and examples. `improve` and `share` stop until a meeting is named. `file`, `improve`, `resummarize` and `vocabulary` show a plan and write only after a yes. `share` writes only where the local skill allows it. Every command ends with one `STATUS=` line.

### Finding The Commands

Claude Code reads `.claude/commands/transcriber`, a tracked link to `commands/transcriber/`. `link_commands.py` makes the same links for OpenCode and Pi, or in a folder above the repository. It never replaces a file.

### The Doctor

`/transcriber:doctor` runs five checks: library, app, skills, local skill and commands. It names a repair per failure and changes nothing.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `commands/transcriber/` | Shared | The ten command files |
| `commands/README.md` | Shared | The list and the setup per agent |
| `sk-setup--skilled-transcriber/scripts/link_commands.py` | Script | Links the commands into an agent and checks the links |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `sk-setup--skilled-transcriber/tests/test_link_commands.py` | Automated test | The linker, every path a command names and the command contract |
| `manual-testing-playbook/operations/doctor-command.md` | Manual playbook | OPS-004 |

---

## 4. SOURCE METADATA

- Group: Operations
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `operations/slash-commands.md`

Related references:
- [library-status-check.md](library-status-check.md) - the library part of the doctor
