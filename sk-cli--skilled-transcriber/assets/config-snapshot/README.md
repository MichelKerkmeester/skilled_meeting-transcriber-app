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

To make the skill yours, replace the prompts, skeletons and recording defaults in these files, keeping the two template ids 7B1E6A52-3C4D-4E8F-9A10-BA57E2000001 (Meeting) and 7B1E6A52-3C4D-4E8F-9A10-BA57E2000002 (Daily). `scripts/resummarize_meetings.py` matches the templates by those ids (`MEETING_TEMPLATE_ID`, `DAILY_TEMPLATE_ID`), requires both, and validates against `DAILY_HEADINGS` only for the template named `Daily` (`DAILY_TEMPLATE_NAME`). `scripts/status.sh` checks the names `Meeting` and `Daily`. `scripts/render_summary.py` treats only the `CANONICAL_TEMPLATES` names `""`, `"auto"`, `"meeting"` and `"daily"` as canonical. A different id or name needs those constants and name checks changed too. The example custom words are placeholders. Replace entries under `custom_words` with your own, keeping each entry's id and the file's `snapshot_date` (`scripts/vocabulary.py export` writes the portable array for `transcriber-cli transcribe --dictionary`, not this snapshot's wrapped shape).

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
