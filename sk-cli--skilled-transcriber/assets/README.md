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

`assets/` holds copies of Skilled Transcriber settings a session needs when the app loses them. Nothing here runs, and nothing here is loaded on every request.

---

## 2. STRUCTURE

```text
assets/
└── config-snapshot/    the meeting templates and the custom words
```

---

## 3. RELATED RESOURCES

| Resource | What it is |
| --- | --- |
| [`config-snapshot/README.md`](./config-snapshot/README.md) | What each snapshot holds and when to refresh it |
| [`../references/templates-and-vocabulary.md`](../references/templates-and-vocabulary.md) | How to restore or change the templates and the vocabulary |
