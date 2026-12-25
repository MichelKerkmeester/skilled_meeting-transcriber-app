---
title: "sk-code-skilled-transcriber Changelog"
description: "Release notes for the Skilled Transcriber sk-code surface, one file per version on the pre-release line."
trigger_phrases:
  - "sk-code-skilled-transcriber changelog"
  - "transcriber surface release notes"
version: 0.1.4.0
---

# Changelog

> Release notes for `sk-code-skilled-transcriber`, one file per version.

---

## 1. OVERVIEW

Each release gets one file named after its version on the pre-release `0.1.x` line. `SKILL.md` version equals the newest entry. The files follow the compact format of `sk-create-changelog`.

---

## 2. CONTENTS

| File | Release |
| --- | --- |
| [`v0.1.0.0.md`](./v0.1.0.0.md) | The first release: detection, references, checklists, playbook and benchmark layout |
| [`v0.1.1.0.md`](./v0.1.1.0.md) | The rename to `sk-code-skilled-transcriber` and the move to `sk-code--skilled-transcriber/` at the repository root |
| [`v0.1.2.0.md`](./v0.1.2.0.md) | The references and templates repaired against the current app code |
| [`v0.1.3.0.md`](./v0.1.3.0.md) | The folder command surface, its synthetic suite and the open-app relay |
| [`v0.1.4.0.md`](./v0.1.4.0.md) | Playbook and docs in step |

---

## 3. USAGE

Check the shape from the repository root:

```bash
python3 <Skilled>/.skilled/skills/sk-doc/sk-create-changelog/scripts/check_changelog_shape.py sk-code--skilled-transcriber/changelog/v0.1.4.0.md
```

Expected output: `PASS` with `fail=0` for this entry. `README.md` and the dated earlier entries `v0.1.0.0.md` and `v0.1.1.0.md` keep their historical shape and are not shape-checked as entries.

---

## 4. RELATED

- [`../SKILL.md`](../SKILL.md): the surface contract and routing map.
- [`../README.md`](../README.md): the at-a-glance page.
