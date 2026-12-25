---
title: "sk-setup-skilled-transcriber Changelog"
description: "Release notes for the local skill setup, one file per version on the pre-release line."
trigger_phrases:
  - "sk-setup-skilled-transcriber changelog"
  - "local skill setup release notes"
version: 0.1.3.0
---

# Changelog

> Release notes for `sk-setup-skilled-transcriber`, one file per version.

---

## 1. OVERVIEW

Each release gets one file named after its version on the pre-release `0.1.x` line. `SKILL.md` version equals the newest entry. The files follow the compact format of `sk-create-changelog`.

---

## 2. CONTENTS

| File | Release |
| --- | --- |
| [`v0.1.3.0.md`](./v0.1.3.0.md) | Test scenarios for every command |
| [`v0.1.2.0.md`](./v0.1.2.0.md) | Stricter commands |
| [`v0.1.1.0.md`](./v0.1.1.0.md) | Ten slash commands and a linker for OpenCode and Pi |
| [`v0.1.0.0.md`](./v0.1.0.0.md) | The first release: interview, templates, scaffolder and check |

---

## 3. USAGE

Check the shape from the repository root:

```bash
python3 <Skilled>/.skilled/skills/sk-doc/sk-create-changelog/scripts/check_changelog_shape.py sk-setup--skilled-transcriber/changelog/*.md
```

Expected output: one `PASS` line per file and `fail=0`.

---

## 4. RELATED

- [`../SKILL.md`](../SKILL.md): the workflow and its rules.
- [`../README.md`](../README.md): the at-a-glance page.
