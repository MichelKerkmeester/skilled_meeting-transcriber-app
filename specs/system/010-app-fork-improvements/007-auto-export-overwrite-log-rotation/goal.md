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
    last_updated_at: "2026-12-05T15:30:00Z"
    last_updated_by: "scaffold"
    recent_action: "Amended the durable directive"
    next_safe_action: "Execute against the completion criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-05"
      parent_session_id: null
    completion_pct: 0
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

- [ ] `gate 'MeetingMarkdownAutoExporterTests'` exits 0 with a `passed` line, the existing content tests pass unchanged and `grep -c 'repeated exports do not overwrite' muesli-app/native/MuesliNative/Tests/MuesliTests/MeetingMarkdownAutoExporterTests.swift` prints 0
- [ ] Tests `secondExportOfSameMeetingReplacesFile` and `differentMeetingsNeverOverwrite` pass: one meeting exported twice leaves 1 Markdown file holding the new notes, and two meetings with the same title and date leave 2 files
- [ ] Tests `movedFileFallsBackToNewFile` and `unreadableIndexIsTreatedAsEmpty` pass: a missing indexed file gets a new file that the index then points to, and an unreadable index acts as empty with one log line
- [ ] Test `exportLogRotatesPastOneMegabyte` passes: a `meeting-markdown-export.log` of 1,048,577 bytes becomes `meeting-markdown-export.log.1` and the fresh log holds one line
- [ ] Test `indexRecordsIDAndPathOnly` passes and `grep -c 'MeetingExporter.swift' muesli-app/fork/patches/0009-auto-export-overwrite-and-log-rotation.patch` prints 0
- [ ] Install point B is reached once the operator has quit Muesli: `bash scripts/fork.sh build` ends with its `ok` line, then `bash scripts/fork.sh install` prints `Installed. Backups:` and a `To undo:` line, saved in `scratch/install-B.txt`
- [ ] After the operator's go-ahead for this phase, `git status --short -- muesli-app scripts/fork.sh` prints nothing and `git log @{u} --oneline -- muesli-app/fork/patches/0009-auto-export-overwrite-and-log-rotation.patch | wc -l` prints 1 or more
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

### Deviations and findings

| Item | Note |
|------|------|
| Source docs | Amended on 2026-12-05 for the operator's decisions of that day, after the final review. Amend again if spec, plan, tasks or acceptance criteria change |
<!-- /ANCHOR:log -->
