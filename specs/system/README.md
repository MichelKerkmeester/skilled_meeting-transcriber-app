---
title: "Skilled Transcriber Meetings System Spec Track"
description: "Spec folders that build and maintain the Skilled Transcriber Meetings system itself. They ship with the repository."
trigger_phrases:
  - "system spec track"
  - "Skilled Transcriber meetings system specs"
---

# System

> The system's own spec track, shipped with the repository.

---

## 1. OVERVIEW

`system/` is for work on the Skilled Transcriber Meetings system itself: the Skilled Transcriber app fork, the skill, its scripts and references, and the research behind them. The 16 packets sit directly under `system/`, numbered in chronological order of creation from `001-skilled-transcriber-meetings-skill` to `016-speaker-identification`. The track ships with the repository. Each packet's heavy evidence, such as logs, patches, screenshots and review lineages, stays on the machine, so only the packet documents are tracked.

| Path | Tracked by git | Purpose |
| --- | --- | --- |
| `README.md` | ✅ Yes | Explains the track |
| `.gitkeep` | ✅ Yes | Keeps the empty track in the repository |
| `privacy-scan.md` | ✅ Yes | Records the privacy scan over the tracked packet documents |
| `z_archive/` | ✅ Yes | Finished system spec folders |
| A numbered spec folder | ✅ Yes, documents only | One piece of work on the system |

### Tracks

| Folder | Created | Work |
| --- | --- | --- |
| `001-skilled-transcriber-meetings-skill/` | 2026-11-28 | Skilled Transcriber Meetings system and operator skill |
| `002-skill-upgrade-cli-and-workflows/` | 2026-12-01 | Skill upgrade: CLI capabilities and improvement workflows |
| `003-library-open-items/` | 2026-12-01 | Library open items |
| `004-external-style-readme/` | 2026-12-02 | External-style README |
| `005-library-optimize-and-export/` | 2026-12-03 | Library optimize and export |
| `006-slack-call-auto-record/` | 2026-12-04 | Slack call auto record |
| `007-fork-in-repo-and-repin/` | 2026-12-04 | Fork in repo and repin |
| `008-improvement-research/` | 2026-12-04 | Improvement research |
| `009-app-improvement-research/` | 2026-12-04 | App improvement research |
| `010-app-fork-improvements/` | 2026-12-05 | App fork improvements (phase parent) |
| `011-fork-patch-deep-review/` | 2026-12-05 | Fork patch deep review |
| `012-competitor-idea-designs/` | 2026-12-05 | Competitor idea designs |
| `013-phase-reviews/` | 2026-12-05 | Phase reviews |
| `014-competitor-research/` | 2026-12-05 | Competitor research |
| `015-dictionary-meeting-vocabulary-research/` | 2026-12-06 | Dictionary and meeting vocabulary research |
| `016-speaker-identification/` | 2026-12-08 | Speaker identification |

---

## 2. USAGE

Create one numbered folder per piece of work, for example `specs/system/017-new-check/`. Move it into `z_archive/` when the work is finished, so the track lists only live work. A packet's documents are tracked; the `.gitignore` rules under `specs/system/` keep its logs, patches, screenshots and review lineages on the machine.

---

## 3. RELATED RESOURCES

| Resource | What it is |
| --- | --- |
| [`z_archive/README.md`](./z_archive/README.md) | Where finished system spec folders go |
| [`privacy-scan.md`](./privacy-scan.md) | Privacy scan over the tracked packet documents |
| [`../personal/README.md`](../personal/README.md) | Your own track |
