---
title: Setup Workflow
description: The interview and the build steps for a local Skilled Transcriber skill.
trigger_phrases:
  - "set up my local skill"
  - "local skill interview"
  - "build a local skill"
importance_tier: normal
contextType: general
version: 0.1.0.0
---

# Setup Workflow

Read the library first, then ask the few things it cannot tell you.

---

## 1. OVERVIEW

### Purpose

A local skill that holds checked facts only, built in one sitting.

### When to Use

- The operator asks for a local skill and none exists.
- A new kind of fact, such as a sharing destination, joins an existing one.

### Core Principle

Look it up, then ask. Never fill a gap with a guess.

---

## 2. LOOK FIRST

1. `bash sk-cli--skilled-transcriber/scripts/status.sh` prints the live folders.
2. `python3 -I sk-cli--skilled-transcriber/scripts/collect_meetings.py --help` lists the reads for ranges, people and folders. Use it to find recurring titles and frequent names.
3. Read the `filing_rules` in `local-settings.json` when the file exists.
4. Check for `sk-local--skilled-transcriber/`. When it exists, skip section 4 and edit its files.

---

## 3. INTERVIEW

Show what you found and ask in one message. Leave out a question the library already answered.

| Topic | Ask |
|---|---|
| People | Which nicknames and roles should a session know? Which names does the app mishear? |
| Folders | Which folders are recurring series and which are topics? Where does a one-off go? |
| Meeting names | Is there a fixed format, such as a date and a title? |
| Sharing | Do summaries go anywhere? Which exact page, and which meetings? |
| Left out | What must never leave the app, such as personnel topics? |
| Backup | Should the skill live in a private repository? |

The sharing answer is a permission. Write down the destination, the meetings it covers and the date. Without a clear yes, delete `sharing.md` and its router entry.

---

## 4. BUILD

1. `python3 -I sk-setup--skilled-transcriber/scripts/init_local_skill.py` writes the package. It refuses when the folder exists or git does not ignore it.
2. Replace every `{{PLACEHOLDER}}`. `grep -rn '{{' sk-local--skilled-transcriber` lists what is left.
3. Fill `assets/folder-map.json`: one entry per app folder. Write paths as `Parent / Child`. Add a page id and link when the folder is shared.
4. Copy the filing rules: `cp local-settings.json sk-local--skilled-transcriber/assets/local-settings.backup.json`. The file at the root stays the one the app hook reads.
5. Delete a reference nobody needs, with its lines in `SKILL.md` and `ROUTER.md`.

---

## 5. CHECK

```bash
python3 -I sk-setup--skilled-transcriber/scripts/check_local_skill.py
```

Fix every `FAIL` line and read each `note`. `/transcriber:local-skill check` runs the same check later. Then ask the operator to open a new session and name one of their own meeting series. The answer should use the local folder and name.

---

## 6. RELATED RESOURCES

- [Local skill contract](./local-skill-contract.md) - what belongs in each file and how to keep it private.
