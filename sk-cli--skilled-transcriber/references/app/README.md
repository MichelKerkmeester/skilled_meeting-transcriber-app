---
title: "Skilled Transcriber App References"
description: "Index of the eight app references: credential storage, cleanup model updates, meeting chat architecture, history skills, meeting screen recording, MedASR, Phonon-2.5 and typography."
trigger_phrases:
  - "Skilled Transcriber app references"
  - "app reference"
  - "Skilled Transcriber app references"
  - "Skilled Transcriber architecture notes"
importance_tier: normal
contextType: general
version: 1.0.0.0
---

# Skilled Transcriber App References

Use this index to find which app note answers a question about Skilled Transcriber's own behaviour, credentials, models, Chat or typography.

---

## 1. OVERVIEW

### Purpose

Gives one entry point for the app topics that once lived under `app/docs/`, so a session loads only the note a request needs.

### When to Use

- A request names the Keychain, cleanup models, Chat architecture, history skills, meeting screen recording, MedASR, Phonon-2.5 or typography.
- A task changes the app's own contract rather than the operator's meeting library.
- No app reference loads for `daily recap`, action items or filing requests; those keep their library routes.

---

## 2. CONTENTS

| File | What it settles | Upstream origin |
| --- | --- | --- |
| [`credential-storage.md`](./credential-storage.md) | Keychain namespace and accounts, migration and failure rules, saved `config.json` holding settings only | `app/docs/credential-storage.md`, 2026-12-04 |
| [`cleanup-model-updates.md`](./cleanup-model-updates.md) | Cleanup slots, releases, signed catalog checks, install, rollback and historical slot ids | `app/docs/cleanup-model-updates.md`, 2026-12-04 |
| [`meeting-chat-architecture.md`](./meeting-chat-architecture.md) | Shared task runner, chat permissions, citation validation, threads, evidence, bounded retrieval, privacy mode and attachments | `app/docs/meeting-chat-architecture.md`, 2026-12-04 |
| [`history-skills.md`](./history-skills.md) | Slash picker, five built-in skills, scopes, tags and the read-only CLI commands for external agents | `app/docs/history-skills.md`, 2026-12-04 |
| [`meeting-screen-recording.md`](./meeting-screen-recording.md) | Starting screen recording, announcement, limits table, storage, playback and deletion | `app/docs/meeting-screen-recording.md`, 2026-12-04 |
| [`medasr.md`](./medasr.md) | MedASR terms acceptance, acknowledgement file, pinned runtime, bounded windows and limits | `app/docs/medasr.md`, 2026-12-04 |
| [`phonon-2-5.md`](./phonon-2-5.md) | Phonon-2.5 pinned revisions, five components, cache, compute policy, warmup and attribution | `app/docs/phonon-2.5.md`, 2026-12-04 |
| [`typography.md`](./typography.md) | Inter faces, token tiers, type roles, page layout, Settings hierarchy, brand spelling and exceptions | `app/docs/typography.md`, 2026-12-04 |

---

## 3. USAGE

Load the single reference a request needs, then follow any app-side source it names in Key Sources. The app's own `AGENTS.md` and `design-system/` documents stay the sources of truth for the app tree.

---

## 4. RELATED RESOURCES

- [`../README.md`](../README.md): the skill reference index.
- [`../system-map.md`](../system-map.md): the base model that loads first.
- [`../../ROUTER.md`](../../ROUTER.md): the `APP` intent and machine router.
- [`../../app/AGENTS.md`](../../../app/AGENTS.md): the app's binding engineering rules.
