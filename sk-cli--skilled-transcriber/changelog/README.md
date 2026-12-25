---
title: "Skilled Transcriber Changelog"
description: "Release notes for the Skilled Transcriber meeting skill, one file per version."
trigger_phrases:
  - "Skilled Transcriber changelog"
  - "Skilled Transcriber release notes"
version: 1.0.0.0
---

# Changelog

> Release notes for the Skilled Transcriber meeting skill (`sk-cli-skilled-transcriber`), one file per version.

---

## 1. OVERVIEW

Each release gets one file named after its version, such as `v0.1.3.0.md`. The files follow the compact format of `sk-create-changelog` in the Skilled repository. Each holds a short summary, a list of changes and an upgrade note.

---

## 2. CONTENTS

| File | Release |
| --- | --- |
| [`v0.1.0.0.md`](./v0.1.0.0.md) | The first release: system map, filing rules, guarded move, recaps, templates and status check |
| [`v0.1.1.0.md`](./v0.1.1.0.md) | The feature catalog, with a playbook scenario for every feature |
| [`v0.1.2.0.md`](./v0.1.2.0.md) | The skill moves to the folder root, and status gets its own route |
| [`v0.1.3.0.md`](./v0.1.3.0.md) | The CLI reference, the improvement workflows, the vocabulary helper and the filing hook |
| [`v0.1.4.0.md`](./v0.1.4.0.md) | The notes export tree, the export move in the hook and the re-transcribe route |
| [`v0.1.5.0.md`](./v0.1.5.0.md) | The forked app and its build script, the fork's speaker and dictionary commands and a public repository |
| [`v0.1.6.0.md`](./v0.1.6.0.md) | The canonical Meeting summary renderer, the updated default template and the post-meeting formatter waiter |
| [`v0.1.7.0.md`](./v0.1.7.0.md) | The batch resummarize helper, workflow reference, router intent and NOTE-004 |
| [`v0.1.8.0.md`](./v0.1.8.0.md) | Generic meeting template names: **Meeting** and **Daily** across the skill and live metadata |
| [`v0.1.9.0.md`](./v0.1.9.0.md) | Generic operator wording, neutral examples, local rule 9 folder setting and home-relative paths |
| [`v0.1.10.0.md`](./v0.1.10.0.md) | Skilled Transcriber naming, sponsor removal, no network analytics and legal attribution kept |
| [`v0.1.11.0.md`](./v0.1.11.0.md) | Public README and docs marketing: house hero, screenshot library wiring, stale-image check and rebranded user-facing docs |
| [`v0.1.12.0.md`](./v0.1.12.0.md) | One name for the skill, the app and the command line, with the library under the app's own identity |
| [`v0.1.13.0.md`](./v0.1.13.0.md) | Docs that match the code: the model count, the meeting allowlist, the connector and the corrected claims |
| [`v0.1.14.0.md`](./v0.1.14.0.md) | An optional local skill, read when it exists |
| [`v0.1.15.0.md`](./v0.1.15.0.md) | Commands in the guide and catalog |
| [`v0.1.16.0.md`](./v0.1.16.0.md) | Asked meeting folder management through `transcriber-cli folders`, with private backups, confirmed delete and an open-app relay |
| [`v0.1.17.0.md`](./v0.1.17.0.md) | Safer meeting workflows and clear Daily folder choice |

---

## 3. USAGE

Add a file for each release. Keep the frontmatter block, a short summary, `What's New at a Glance` and `Upgrade`. Check the shape of the entry being added from the Skilled repository root:

```bash
python3 .skilled/skills/sk-doc/sk-create-changelog/scripts/check_changelog_shape.py "<path to this folder>/v<new>.md"
```

Expected output for the new entry: one `PASS` line and `SUMMARY files=1 pass=1 fail=0`. The entries before v0.1.13.0 predate the current shape and stay as released. The v0.1.13.0 and v0.1.14.0 entries use the current shape.

---

## 4. RELATED RESOURCES

| Resource | What it is |
| --- | --- |
| [`../../README.md`](../../README.md) | The front page |
| [Skilled](https://github.com/MichelKerkmeester/skilled-agent-harness_spec-driven-loops) | The framework whose changelog standard these files follow |
