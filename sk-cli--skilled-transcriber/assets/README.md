---
title: "Skilled Transcriber Meetings Assets"
description: "Snapshots of Skilled Transcriber settings the skill keeps for restoring them after a reset."
trigger_phrases:
  - "Skilled Transcriber meetings assets"
version: 1.0.0.0
---

# Assets

> Snapshots the skill keeps beside its documents.

---

## 1. OVERVIEW

`assets/` holds copies of Skilled Transcriber settings a session needs when the app loses them. Nothing here runs, but `export-footer.txt` is loaded on every run of `scripts/export_notes.py`, which reads it at module import. Its logo PNG and repository link bytes must stay identical to the app's own export footer. The leading `\n\n---\n\n` rule is not in the file: `scripts/export_notes.py` adds it when writing (`render()`) and `FOOTER_SHAPE` expects it when reading.

---

## 2. STRUCTURE

```text
assets/
├── config-snapshot/    the meeting templates, the custom words and the meeting-recording defaults
└── export-footer.txt   the app's export footer, read by scripts/export_notes.py on every run
```

---

## 3. RELATED RESOURCES

| Resource | What it is |
| --- | --- |
| [`config-snapshot/README.md`](./config-snapshot/README.md) | What each snapshot holds and when to refresh it |
| [`../references/templates-and-vocabulary.md`](../references/templates-and-vocabulary.md) | How to restore or change the templates and the vocabulary |
