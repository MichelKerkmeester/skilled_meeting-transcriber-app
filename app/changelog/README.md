---
title: "Skilled Transcriber App Changelog"
description: "Release notes for the Skilled Transcriber app in app/, one file per release."
trigger_phrases:
  - "Skilled Transcriber app changelog"
  - "Skilled Transcriber app release notes"
---

# Changelog

> Release notes for the Skilled Transcriber app in `app/`, one file per release.

---

## 1. OVERVIEW

Each app release gets one file named after its version, such as `v0.1.0.0.md`. The file lists the app changes since the last entry. The skill in `sk-cli--skilled-transcriber/` keeps its own notes in [`../../sk-cli--skilled-transcriber/changelog/`](../../sk-cli--skilled-transcriber/changelog/).

The files follow the format of `sk-create-changelog` in the Skilled repository. A small release uses the compact shape: a short summary, `What's New at a Glance` and `Upgrade`. A large one uses the expanded shape, with topical sections, `How It Was Checked` and `Upgrade Notes`.

`v0.1.0.0.md` closes with `How It Was Checked` and `Upgrade Notes`. The newest entry, `v0.1.1.0.md`, is written before its packet build. It carries the topical sections and the glance list and ends in `Upgrade`. Its `How It Was Checked` section is still owed. The pending entry also carries the `transcriber-cli folders` commands, their private backups, confirmed delete and open-app relay.

The upstream project keeps its own release history. These files cover only what the app changes.

---

## 2. VERSION SCHEME

Skilled Transcriber has its own pre-release version line, starting at `v0.1.0.0`. The build script sets the bundle version from `DEFAULT_APP_VERSION` in `app/scripts/build_native_app.sh`. Each release file carries the same number. About, `status` and the diagnostics report the version in the file name.

Each release raises the third segment and resets the fourth: `v0.1.0.0`, `v0.1.1.0`, `v0.1.2.0` and so on. The fourth segment is a build step for a hotfix.

The app builds on upstream `v0.8.6` as its historical base, noted here once. The upstream project is an ideas reference only and is never merged into the app source.

---

## 3. CONTENTS

| File | Release |
| --- | --- |
| [`v0.1.0.0.md`](./v0.1.0.0.md) | Skilled Transcriber v0.1.0.0, the Raycast redesign: Dark only, keyboard-first lists, an action panel on every screen and a new sidebar |
| [`v0.1.1.0.md`](./v0.1.1.0.md) | Skilled Transcriber v0.1.1.0, public README and docs marketing, microphone bleed filtering and transcript repair, Models row fields, the Meeting now overlay, Today card action buttons, one merged meetings browser with people on every row, the chat in a compact separate window and call-end detection, split recording, item context menus, finished meetings folded in the Today band and a structured templates page: the root front page, screenshot library wiring, the stale-image check, rebranded docs, and the status column and Language and Precision chips on each Models row, and the full-window meeting prompt, plus the design system foundation: the shared search highlight, chart roles and warning tokens, `DESIGN.md`, one component folder per component and the extended catalog tests, and the Insights redesign with the bklit chart components and motion tokens, plus cards a person can arrange, hide and restore, and the approved onboarding redesign: eight steps in seven views at 800 by 560 with the Setup rail, model compare cards and download progress, shortcut keyboard preview, shared Permissions and Meetings view, live practice and Finish quick reference, and the sheets and global search wave: Granola export steps, All history and Search filters in global search, Meeting templates empty state, speaker cues, older meeting review identity and the cleanup, contact and pairing polish, and the meetings area design review: role-aware browser columns, title-first rows, the shared search highlight adoption, recording ownership, the shared Stats line and Privacy explanation, the empty library and the global search route, and the chat window redesign: fresh draft identity, docked and overlay settings, ranked slash search, Manage skills, the Terminal faces and the shared search highlight in chat |

Changes from before the Raycast redesign are not listed here. They live in the history table of [`../maintenance/README.md`](../maintenance/README.md) and in the git log.

---

## 4. USAGE

Add a file for each app release, with the frontmatter block first. Check the shape from the Skilled repository root:

```bash
python3 .skilled/skills/sk-doc/sk-create-changelog/scripts/check_changelog_shape.py "<path to this folder>"/*.md
```

The check reports `FAIL` for `README.md`, `v0.1.0.0.md` and `v0.1.1.0.md`, with `SUMMARY files=3 pass=0 fail=3`. Every file breaks at least one shape rule, so no file passes yet.

---

## 5. RELATED RESOURCES

| Resource | What it is |
| --- | --- |
| [`../README.md`](../README.md) | The app's front page |
| [`../maintenance/README.md`](../maintenance/README.md) | The maintenance records: the app features, markers and `app.sh` |
| [`../../sk-cli--skilled-transcriber/changelog/README.md`](../../sk-cli--skilled-transcriber/changelog/README.md) | The skill's own release notes |
| [Skilled](https://github.com/MichelKerkmeester/skilled-agent-harness_spec-driven-loops) | The framework whose changelog standard these files follow |
