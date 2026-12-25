---
title: "Skilled Transcriber Commands"
description: "The slash commands for the meeting library and how to use them in Claude Code, OpenCode and Pi."
trigger_phrases:
  - "transcriber commands"
  - "transcriber doctor"
version: 1.0.0.0
---

# Skilled Transcriber Commands

Short ways to start what the skills can do. Each command points at a skill, which owns the steps.

---

## 1. OVERVIEW

### Purpose

Every common task in one short command, with `/transcriber:doctor` to check the whole setup.

### Commands

| Command | What it does |
|---|---|
| [`/transcriber:doctor`](./transcriber/doctor.md) | Checks the whole setup and names each repair |
| [`/transcriber:local-skill`](./transcriber/local-skill.md) | Builds or checks your private local skill |
| [`/transcriber:recap`](./transcriber/recap.md) | Daily or weekly recap |
| [`/transcriber:actions`](./transcriber/actions.md) | Open action items per owner |
| [`/transcriber:file`](./transcriber/file.md) | Files new meetings by your rules |
| [`/transcriber:folders`](./transcriber/folders.md) | Reviews the folder structure |
| [`/transcriber:improve`](./transcriber/improve.md) | Checks and fixes one meeting |
| [`/transcriber:resummarize`](./transcriber/resummarize.md) | Regenerates many summaries |
| [`/transcriber:vocabulary`](./transcriber/vocabulary.md) | Finds misheard words |
| [`/transcriber:share`](./transcriber/share.md) | Puts a summary on the page you allowed |

You can also ask for any of these in your own words.

---

## 2. USAGE

| Agent | Setup | Example |
|---|---|---|
| Claude Code | None, open it in this folder | `/transcriber:doctor` |
| OpenCode | `python3 -I sk-setup--skilled-transcriber/scripts/link_commands.py --runtime opencode` | `/transcriber/doctor` |
| Pi | `python3 -I sk-setup--skilled-transcriber/scripts/link_commands.py --runtime pi` | `/transcriber-doctor` |

Add `--target DIR` when you start your agent in a folder above this one. The script only makes links. It never replaces a file and refuses a commands folder that itself links somewhere else.

---

## 3. RELATED DOCUMENTS

- [Meeting skill](../sk-cli--skilled-transcriber/SKILL.md)
- [Local skill setup](../sk-setup--skilled-transcriber/README.md)
