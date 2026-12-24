---
title: "Skilled Transcriber Meetings Config Snapshot"
description: "Copies of the meeting templates, the example custom words and the meeting-recording defaults for Skilled Transcriber's config.json, without any key, for restoring after a reset."
trigger_phrases:
  - "Skilled Transcriber config snapshot"
  - "restore meeting templates"
version: 1.0.0.0
---

# Config Snapshot

## 1. OVERVIEW

These files copy three parts of Skilled Transcriber's `config.json`. Each one holds only its own fields and a `snapshot_date`. The saved `config.json` holds settings only and secrets live in the login Keychain; none of them is copied here.

The live copies in Skilled Transcriber are the ones that work. A session reads these files to restore a template or to copy the custom-word shape after an update or a reset; the custom-word entries are generic examples.

---

## 2. KEY FILES

| File | What it holds |
| --- | --- |
| [`meeting-templates.json`](./meeting-templates.json) | The two meeting templates, Meeting and Daily, and which one is the default. Taken on 2026-12-16 |
| [`custom-words.json`](./custom-words.json) | The 15 example custom words, each with its id, word and matching threshold. 8 carry a replacement, 7 of them for a misheard form. Taken on 2026-12-15 |
| [`meeting-recording.json`](./meeting-recording.json) | The microphone bleed filter switch and overlap threshold defaults. Taken on 2026-12-16 |

---

## 3. USAGE

Restore a snapshot with Skilled Transcriber closed and a dated backup taken, as [`../../references/templates-and-vocabulary.md`](../../references/templates-and-vocabulary.md) explains. Refresh a snapshot whenever you change a template or a word in Skilled Transcriber, and update its `snapshot_date`.

To make the skill yours, replace these files with your own templates, words and recording defaults. The example custom words are placeholders; export your live words to replace them. `sk-cli--skilled-transcriber/scripts/status.sh` checks for the template names, so change them there too.

---

## 4. VALIDATION

Run from the system folder:

```bash
python3 -m json.tool sk-cli--skilled-transcriber/assets/config-snapshot/meeting-templates.json >/dev/null && python3 -m json.tool sk-cli--skilled-transcriber/assets/config-snapshot/custom-words.json >/dev/null && python3 -m json.tool sk-cli--skilled-transcriber/assets/config-snapshot/meeting-recording.json >/dev/null && echo ok
```

Expected output: `ok`.

---

## 5. RELATED

| Resource | What it is |
| --- | --- |
| [`../../scripts/vocabulary.py`](../../scripts/vocabulary.py) | Exports the live vocabulary without any key |
| [`../../scripts/status.sh`](../../scripts/status.sh) | Reports whether the templates are still in place |
