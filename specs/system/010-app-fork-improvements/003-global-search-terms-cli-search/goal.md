---
title: "Goal: Global search terms and read-only CLI search"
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
    packet_pointer: "system/010-app-fork-improvements/003-global-search-terms-cli-search"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "fixa-lane"
    recent_action: "Closed in the fixA lane on 2026-12-18"
    next_safe_action: "Operator: install, in-app check, commit go-ahead"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-05"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
# Goal: Global search terms and read-only CLI search

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE
<!-- FILL: Write one sentence: what the packet is for, not how. GOOD: Keep only the newest n archives on request. WEAK: Improve the script. -->

**Objective:** Make a multi-word global search match documents that hold every word in any position, offer it through a read-only `transcriber-cli meetings search` command and guard the folder list's use of its chronological index, as fork patch 0005.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Each query term is quoted and required, and a part in double quotes stays one phrase. Operator characters such as `OR`, `*` and `-` read as plain words and never raise an FTS syntax error |
| D2 | The CLI opens the database `SQLITE_OPEN_READONLY`, installs no schema and never builds the index. A missing index is an error whose `fix` tells the user to open Skilled Transcriber once |
| D3 | `DictationStore.swift` gets no hunk, because the existing index already serves the folder order and that research claim is refuted. The guard is a new `ForkQueryPlanTests.swift` |
| D4 | The phase ends with a commit and push of its patch, which waits for the operator's go-ahead for this phase |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA
<!-- FILL: Write one command-checkable criterion per line. GOOD: `--keep 3` leaves 3 archives in `logs/archive` and exits 0. WEAK: The work is done. -->

- [x] `gate 'GlobalSearchTests|GlobalSearchWorkerTests|TranscriberCLITests|ForkQueryPlanTests'` exits 0 with a `passed` line. Observed 2026-12-05 and again in the fixA gate runs of 2026-12-18, where all four suites pass inside the full filter list
- [x] Tests `multiWordQueryMatchesNonAdjacentTerms`, `quotedQueryKeepsPhraseMatch` and `operatorCharactersAreEscaped` pass: both words match in any order, a quoted phrase matches only when adjacent and operator characters raise no error. Observed 2026-12-05 and in the fixA gate runs of 2026-12-18
- [x] Test `titleTierUsesAllTerms` passes: a title holding every term sorts before a body-only match. Observed 2026-12-05 and in the fixA gate runs of 2026-12-18
- [x] Tests `meetingsSearchReturnsBoundedRows`, `meetingsSearchWithoutIndexReportsFix` and `meetingsSearchLeavesDatabaseUntouched` pass: `--limit 2` on three hits gives 2 rows with `ok` true, a missing index gives `ok` false with the fix text and the database file hash is identical before and after. Observed 2026-12-05 and in the fixA gate runs of 2026-12-18
- [x] Test `specListsMeetingsSearch` passes and `grep -c 'meetings search' references/cli-capabilities.md` prints 1 or more. Observed 2026-12-18 in the fixA lane: the test passed in the fixA gate run and the grep printed 1
- [x] Test `folderListUsesChronologicalIndex` passes in `ForkQueryPlanTests.swift` and `grep -c 'DictationStore.swift' transcriber-app/fork/patches/0005-global-search-terms-and-cli-search.patch` prints 0. Observed 2026-12-18 in the fixA lane for the test, which passed in the fixA gate run. The patch grep is superseded: 014-fork-model-switch deleted the patch folder on purpose (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38-40`)
- [ ] `bash scripts/fork.sh build` ends with its `ok` line, and after install point B a two-word query finds a meeting whose words are apart, in the app and through `transcriber-cli meetings search`. Deferred to the operator and blocked: the install and the in-app check are the operator's, and the build at this head stops at the README-images check on a stale screenshot index that predates the fixA lane, recorded in the fixA lane summary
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

### Deviations and findings

| Item | Note |
|------|------|
| Source docs | Amended on 2026-12-05 for the operator's decision of that day that each phase ends with a commit and push on the operator's go-ahead. Amend again if spec, plan, tasks or acceptance criteria change |
<!-- /ANCHOR:log -->
