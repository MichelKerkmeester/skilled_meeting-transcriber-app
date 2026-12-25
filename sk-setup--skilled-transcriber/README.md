---
title: "sk-setup-skilled-transcriber: Local Skill Setup"
description: "Builds and checks a private local skill for one Skilled Transcriber library: what it makes, how to start and how to check it."
trigger_phrases:
  - "sk-setup-skilled-transcriber"
  - "local skill setup"
  - "private skill for my meetings"
version: 0.1.2.0
---

# sk-setup-skilled-transcriber: Local Skill Setup

Teach your agent your own colleagues, folders and meeting names without putting them in a public repository.

---

## 1. OVERVIEW

The skill interviews you, writes `sk-local--skilled-transcriber/` at the repository root and checks it against your library. Git ignores that folder. A session reads it after the main skill when it exists, and nothing changes when it does not.

---

## 2. QUICK START

Open your agent in this repository and say "set up my local skill", or run `/transcriber:local-skill` in Claude Code. To build it by hand:

```bash
python3 -I sk-setup--skilled-transcriber/scripts/init_local_skill.py
```

Then fill every `{{PLACEHOLDER}}` and run the check:

```bash
python3 -I sk-setup--skilled-transcriber/scripts/check_local_skill.py
```

---

## 3. WHAT IS IN THE PACKAGE

| Path | Holds |
|---|---|
| `SKILL.md`, `ROUTER.md` | The workflow and its routing |
| `references/` | The interview and the contract |
| `assets/templates/` | The files your local skill starts from |
| `scripts/` | The scaffolder, the read-only check and the command linker |
| `tests/` | Tests on an invented library |

---

## 4. TROUBLESHOOTING

| What you see | What to do |
|---|---|
| `already exists` | You have a local skill. Edit it, the scaffolder never overwrites |
| `git does not ignore` | Add `/sk-local--skilled-transcriber/` to `.gitignore` |
| `names 'X', and 0 folders have that name` | You renamed a folder. Update the rule in `local-settings.json` |

---

## 5. RELATED DOCUMENTS

- [Commands](../commands/README.md)
- [Setup workflow](./references/setup-workflow.md)
- [Local skill contract](./references/local-skill-contract.md)
- [Manual testing playbook](./manual-testing-playbook/manual-testing-playbook.md)
