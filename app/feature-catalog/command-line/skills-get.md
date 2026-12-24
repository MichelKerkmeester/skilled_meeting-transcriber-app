---
title: "Get a skill"
description: "The skills get command prints the instructions of one history skill or one meeting template."
trigger_phrases:
  - "get a skill"
  - "transcriber-cli skills get"
  - "export a skill markdown"
  - "read skill instructions"
version: 1.0.0.0
---

# Get a skill (transcriber-cli skills get)

## 1. OVERVIEW

The skills get command prints the instructions of one history skill or one meeting template.

A caller uses it to load the instructions for a task before running that task with its own model.

---

## 2. HOW IT WORKS

`transcriber-cli skills get` looks the id up in the catalog that `skills list` prints. The id `transcriber-history` returns `TranscriberHistorySkill.markdown`.

A built-in task returns the text of `loadInstructions` joined with `TranscriberHistorySkill.guide`. A meeting template returns a front matter block with `name` and `description` followed by the template prompt.

`--markdown` writes that text to standard output. Without the flag the payload holds `id` and `instructions`. An unknown id raises a not-found error with the message "Unknown skill:". The command does not install or run the skill.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/transcriber-cli/history-command.swift` | Handler | line 119: SkillsGet declares the id argument, the markdown flag and the instruction selection |
| `native/sources/transcriber-core/history-skill.swift` | Shared | Loads the task instructions and holds the shared guide and the markdown export |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/history-skill-tests.swift` | Automated test | Parses skill ids, checks the exported markdown and checks the error for a malformed preferences file |

---

## 4. SOURCE METADATA

- Group: Command line
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `command-line/skills-get.md`
- Origin: upstream

Related references:
- [skills-list.md](skills-list.md) - Lists the skills and meeting templates
- [history-read.md](history-read.md) - Reads one current text record
