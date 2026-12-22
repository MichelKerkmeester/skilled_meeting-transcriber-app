---
title: "Goal: Auto-export overwrite and log rotation"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
  - "goal binding"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/007-auto-export-overwrite-log-rotation"
    last_updated_at: "2026-12-18T12:00:00Z"
    last_updated_by: "worker"
    recent_action: "Closed packet records in the recC lane on 2026-12-18"
    next_safe_action: "Operator runs the installed app check and proves the original push"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-05"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions: []
---
# Goal: Auto-export overwrite and log rotation

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE
<!-- FILL: Write one sentence: what the packet is for, not how. GOOD: Keep only the newest n archives on request. WEAK: Improve the script. -->

**Objective:** Make a second export of the same meeting replace its export file instead of adding a numbered copy, and rotate `meeting-markdown-export.log` past 1 MiB, as fork patch 0009.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | An index `meeting-markdown-export-index.json` in the support directory maps `<meeting id>.<ext>` to the path last written, the content kind and the size and modification time of that file. It holds no title or meeting text and is written atomically |
| D2 | The bytes of a first Markdown or PDF export do not change. `MeetingExporter.swift` gets no hunk and no marker is added to the exported file, because the operator's filing script reads it |
| D3 | Log rotation is a private helper in `MeetingMarkdownAutoExporter.swift`, shared with no other file, so the patch applies without 0003 |
| D4 | The overwrite rule is a deliberate divergence from upstream, kept because the operator resumes finished meetings. The patch rewrites the upstream tests `collisionAppendsSuffix` and `concurrentExportsReserveDistinctDestinations` on purpose |
| D5 | The phase ends with a commit and push of its patch, which waits for the operator's go-ahead for this phase |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA
<!-- FILL: Write one command-checkable criterion per line. GOOD: `--keep 3` leaves 3 archives in `logs/archive` and exits 0. WEAK: The work is done. -->

- [x] `gate 'MeetingMarkdownAutoExporterTests'` exits 0 with a `passed` line, the existing content tests pass unchanged and `grep -c 'repeated exports do not overwrite' transcriber-app/native/TranscriberNative/Tests/TranscriberTests/MeetingMarkdownAutoExporterTests.swift` prints 0. Evidence: tasks.md T016 recorded 57 tests in 1 suite passed and `gate exit=0`, at HEAD the suite at `app/native/tests/transcriber-tests/meeting-markdown-auto-exporter-tests.swift` holds 57 `@Test` cases, is listed at `scripts/fork.sh:113` and the old display name grep prints 0
- [x] Tests `secondExportOfSameMeetingReplacesFile` and `differentMeetingsNeverOverwrite` pass: one meeting exported twice leaves 1 Markdown file holding the new notes, and two meetings with the same title and date leave 2 files. Evidence: `meeting-markdown-auto-exporter-tests.swift:114,143` rewritten on purpose, AC-001 and AC-002 rows, and the replace guard at `app/native/sources/native-app/meeting-markdown-auto-exporter.swift:217-337`
- [x] Tests `movedFileFallsBackToNewFile` and `unreadableIndexIsTreatedAsEmpty` pass: a missing indexed file gets a new file that the index then points to, and an unreadable index acts as empty with one log line. Evidence: AC-004 row, `meeting-markdown-auto-exporter.swift:260-282,341-390`, and the 57-case suite listed at `scripts/fork.sh:113`
- [x] Test `exportLogRotatesPastOneMegabyte` passes: a `meeting-markdown-export.log` of 1,048,577 bytes becomes `meeting-markdown-export.log.1` and the fresh log holds one line. Evidence: AC-005 row, `meeting-markdown-auto-exporter.swift:71,503-533`, and the suite listed at `scripts/fork.sh:113`
- [x] Test `indexRecordsIDAndPathOnly` passes and `grep -c 'MeetingExporter.swift' transcriber-app/fork/patches/0009-auto-export-overwrite-and-log-rotation.patch` prints 0. Evidence: AC-006 row and `meeting-markdown-auto-exporter.swift:15-51,89-95`. The saved patch was retired with the patch workflow by `014-fork-model-switch` (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38,40`) and the feature lives at `app/fork/features.tsv:10`
- [ ] Install point B is reached once the operator has quit Skilled Transcriber: `bash scripts/fork.sh build` ends with its `ok` line, then `bash scripts/fork.sh install` prints `Installed. Backups:` and a `To undo:` line, saved in `scratch/install-B.txt`. Operator item: the install and its git-ignored record stay unticked
- [ ] After the operator's go-ahead for this phase, `git status --short -- transcriber-app scripts/fork.sh` prints nothing and `git log @{u} --oneline -- transcriber-app/fork/patches/0009-auto-export-overwrite-and-log-rotation.patch | wc -l` prints 1 or more. Operator item: the code is in the fresh public history and the push stays unticked
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG
<!-- FILL: Record each step with its command output. Keep this table current. GOOD: T001 Done. `ls logs/archive | wc -l` printed 3. WEAK: Progress is good. -->

Everything below is VOLATILE. It is not part of the directive, it is not copied
into the objective, and it is expected to grow. Progress, evidence, deviations
and findings belong here.

### Progress

| Item | State | Evidence |
|------|-------|----------|
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-05 from this phase's spec.md, acceptance-criteria.md, plan.md and tasks.md |
| Goal amended | Done | `create-goal-auto.yaml` run 2026-12-05 with operation `amend`, from the amended spec.md, plan.md, tasks.md and acceptance-criteria.md |
| Patch 0009 built | Done | `gate 'MeetingMarkdownAutoExporterTests'` printed `Test run with 31 tests in 1 suite passed`, the whole list `487 tests in 19 suites passed` and `bash scripts/fork.sh build` its `ok` line on 2026-12-05. Install point B, the operator check and the commit are open |
| Packet records closed | Done | recC lane, 2026-12-18: five of seven completion boxes hold at HEAD (exporter at `app/native/sources/native-app/meeting-markdown-auto-exporter.swift:15-51,71,89-95,217-390,503-557`, 57 tests at `app/native/tests/transcriber-tests/meeting-markdown-auto-exporter-tests.swift`, feature record `app/fork/features.tsv:10`, README row `app/fork/README.md:58`). The two unchecked boxes are operator items: install point B and the original push. Patch file `0009` was retired by `014-fork-model-switch` and the feature survives |

### Deviations and findings

| Item | Note |
|------|------|
| Source docs | Amended on 2026-12-05 for the operator's decisions of that day, after the final review. Amend again if spec, plan, tasks or acceptance criteria change |
<!-- /ANCHOR:log -->
