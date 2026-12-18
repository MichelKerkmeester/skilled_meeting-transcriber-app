---
title: "local-skilled-transcriber Changelog"
description: "Release notes for the private Skilled Transcriber sk-code surface, one file per version on the pre-release line."
trigger_phrases:
  - "local-skilled-transcriber changelog"
  - "transcriber surface release notes"
version: 0.1.0.0
---

# Changelog

> Release notes for `local-skilled-transcriber`, one file per version.

---

## 1. OVERVIEW

Each release gets one file named after its version on the pre-release `0.1.x` line. `SKILL.md` version equals the newest entry. The files follow the compact format of `sk-create-changelog`.

---

## 2. CONTENTS

| File | Release |
| --- | --- |
| [`v0.1.0.0.md`](./v0.1.0.0.md) | The first release: detection, references, checklists, playbook and benchmark layout |

---

## 3. USAGE

Check the shape from the repository root:

```bash
python3 <Skilled>/.skilled/skills/sk-doc/sk-create-changelog/scripts/check_changelog_shape.py local-skills/local-skilled-transcriber/changelog/*.md
```

Expected output: one `PASS` line per file and `fail=0`.

---

## 4. RELATED

- [`../SKILL.md`](../SKILL.md): the surface contract and routing map.
- [`../README.md`](../README.md): the at-a-glance page.
