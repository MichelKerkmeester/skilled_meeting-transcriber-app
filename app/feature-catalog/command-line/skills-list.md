---
title: "List skills"
description: "The skills list command prints the built-in history tasks and the meeting templates that a caller can run over local history."
trigger_phrases:
  - "list skills"
  - "transcriber-cli skills list"
  - "list meeting templates"
  - "discover history tasks"
version: 1.0.0.0
---

# List skills (transcriber-cli skills list)

## 1. OVERVIEW

The skills list command prints the built-in history tasks and the meeting templates that a caller can run over local history.

A caller uses it to find the identifier that `transcriber-cli skills get` expects.

---

## 2. HOW IT WORKS

`transcriber-cli skills list` prints one row per entry with `id`, `version`, `title`, `summary` and `requiresQuery`. `requiresQuery` is true only for the project brief task.

The rows come from `TranscriberHistoryTask.catalog`, which holds the built-in tasks plus one row for each meeting template. A template row takes the id `template-` followed by the template id. Its summary is the template's own summary when it has one. Without one the fallback names the template: "A <category> meeting template." with the category lowercased for a built-in template that has a category, "A meeting template." for a built-in without one, "A template you made." for a personal template and "Imported from a SKILL.md file." for an imported one.

`skillCatalog` reads `config.json` in the support directory for `custom_meeting_templates`. A missing file yields the built-in catalog alone. A file that cannot be decoded raises a database error with the message "Could not read skill preferences:". The envelope carries no database path.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/transcriber-cli/history-command.swift` | Handler | line 112: SkillsList declares the command and the preference lookup |
| `native/sources/transcriber-core/history-skill.swift` | Shared | Declares the built-in tasks and builds the catalog that adds the meeting templates |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/history-skill-tests.swift` | Automated test | Checks the task catalog and that the spec payload lists the skills commands |

---

## 4. SOURCE METADATA

- Group: Command line
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `command-line/skills-list.md`
- Origin: upstream

Related references:
- [skills-get.md](skills-get.md) - Reads the instructions of one skill
- [history-sample.md](history-sample.md) - Samples an interval across the selected sources
