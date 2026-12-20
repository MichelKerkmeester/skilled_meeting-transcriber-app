---
title: "Checklist: remove-time-turner-and-vidshots"
description: "The working checklist for phase 119: planning lines ticked from the rm119 lane on 2026-12-20, build lines left unticked until the build lane runs and reads its own evidence."
trigger_phrases:
  - "time turner removal checklist"
  - "remove time turner checklist"
  - "vidshot removal checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: remove-time-turner-and-vidshots

One line per thing that has to be true before this phase is called done. Planning lines are ticked from the rm119 lane on 2026-12-20. Build lines stay unticked until the build lane runs and reads its own evidence.

## Planning

- [x] CHK-001 Packet docs authored: `spec.md`, `plan.md`, `tasks.md`, `inventory.md`, `acceptance-criteria.md`, `implementation-summary.md`, `checklist.md`, `description.json`, `graph-metadata.json`, scaffolded from the repository Level 2 spec templates and verified on disk.
- [x] CHK-002 Inventory accounts for every matched tracked file at head 67286003: 298 product files, 181 historical spec files and 7 deleted render files, with delete, edit or keep and a one-line reason.
- [x] CHK-003 Shared code boundary named with proving call sites for kept screen capture, OCR, accessibility, permission, meeting video, audio, writer, transcriber, search, history, theme, storage and privacy helpers.
- [x] CHK-004 User data handling stated per the operator decision of 2026-12-20 ("for features were deprecating dont backup but permandelete"): on first launch permanently delete `visual-memory/` and `feedback-captures/` with everything in them using FileManager removeItem, never the Trash and never a copy or backup first, drop every database table and index that only Time Turner or Vidshots used, run the purge once and idempotently from one encoded table, record that it ran, log what it removed, never touch another path or table and never fail the launch, drop removed settings keys on launch, and state the permanent deletion with no backup in the pending app changelog.
- [x] CHK-005 117 and 118 overlap files named for the builder, including Insights row, Settings page, sidebar, controller, state, search, shortcuts, templates tests, docs and renders.
- [x] CHK-006 Ordered build tasks with a verify clause per task, expected test count change, acceptance criteria and strict validation recorded.

## Build

- [x] CHK-101 T001 to T005 setup and base counts recorded, 117 and 118 overlap files read, inventory reconciled, and the operator decision of 2026-12-20 is recorded in the packet.
- [x] CHK-102 T010 to T014 feature source files deleted, shared meeting video boundary moved and renamed, shared audio, writer and transcriber code trimmed.
- [x] CHK-103 T020 to T028 app integration cleaned across models, config, state, controller, sidebar, settings, shortcuts, menus, tour, analytics, permissions, activity, search, chat, history, storage, CLI and UI inspection, and the encoded-table first-launch purge runs once, is idempotent, logs what it removed and never fails the launch.
- [x] CHK-104 T030 to T034 feature suites deleted, mixed suites edited, migration tests added, test filters, CI shards, scripts, guard lists and usage strings updated.
- [x] CHK-105 T040 to T046 catalog entries and scenarios deleted, MUE ids contiguous, anchors re-pointed, docs, design system, root skill docs and pending changelog edited, fixture renders re-taken and `check_set.py` PASS.
- [x] CHK-106 T050 zero-term and type-name sweeps clean outside pending changelog removal note, this packet, historical specs and released changelogs.
- [x] CHK-107 T051 dictation, computer use, typing suggestion, meeting screen recording, video store, writer, transcriber, config, sidebar, search, chat, history and CLI suites pass.
- [x] CHK-108 T052 build prints the fork `ok` line and both gate runs pass with zero failures, equal counts and the recorded expected delta.
- [x] CHK-109 T053 four checkers at baseline, strict validation prints `RESULT: PASSED`, git status clean.
- [x] CHK-110 Operator manual checks in the installed app remain listed as operator items and are never ticked by the planning or build lane.

## Planning Verification

- [x] CHK-201 Planning lane changed only the 119 packet folder plus its summary file and ran no build, gate, render or install.
- [x] CHK-202 Strict validation prints `RESULT: PASSED` on this packet.
- [x] CHK-203 Planning commit carries the conventional subject, why body and `Spec: system/010-app-fork-improvements/119-remove-time-turner-and-vidshots` trailer with no attribution.
