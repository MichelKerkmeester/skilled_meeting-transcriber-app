---
title: "Goal: Summary output language and length guard"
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
    packet_pointer: "system/010-app-fork-improvements/006-summary-language-length-guard"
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
# Goal: Summary output language and length guard

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE
<!-- FILL: Write one sentence: what the packet is for, not how. GOOD: Keep only the newest n archives on request. WEAK: Improve the script. -->

**Objective:** Add a config key that fixes the language of meeting notes and a second key, off by default, that caps the transcript characters sent to the summary model, as fork patch 0008.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Both keys are config only, with no settings screen and no entry in `transcriber-app/fork/settings.json`. `meeting_summary_output_language` is an empty string by default. `meeting_summary_max_transcript_characters` is 0 by default, and 0 or a negative value means no cap |
| D2 | The change sits once in `summarize` in `MeetingSummaryClient.swift`, not in the two prompt builders, and with both keys at their defaults the prompts are byte-identical to today's |
| D3 | A cap sends at most the cap characters. The line `[... N characters omitted ...]` counts inside the cap and the kept text is 60 percent leading and 40 percent trailing around it. The cap writes one stderr line that states N and ends the notes with one line that states N |
| D4 | The phase ends with a commit and push of its patch, which waits for the operator's go-ahead for this phase |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA
<!-- FILL: Write one command-checkable criterion per line. GOOD: `--keep 3` leaves 3 archives in `logs/archive` and exits 0. WEAK: The work is done. -->

- [x] `gate 'MeetingSummaryClientTests|AppConfigTests'` exits 0 with a `passed` line. Evidence: tasks.md T015 recorded `Test run with 152 tests in 2 suites passed` and `gate exit=0`, at HEAD the suites are listed at `scripts/fork.sh:112,80`
- [x] Test `defaultConfigLeavesPromptsUnchanged` passes: with both keys at their defaults the system prompt and the user prompt equal those built before the patch. Evidence: `meeting-summary-client-tests.swift:2062` and the AC-001 row
- [x] Test `outputLanguageAppendsOneSentence` passes: the key set to `Dutch` makes the system prompt end with `Write the notes in Dutch.`. Evidence: `meeting-summary-client-tests.swift:2077`, AC-002 row, and `meeting-summary-client.swift:242-253,307`
- [x] Tests `transcriptCapKeepsHeadAndTail` and `transcriptAtCapIsUnchanged` pass: a cap of 1,000 on a 5,000 character transcript sends 579 leading and 386 trailing characters with a marker naming 4035, 1,000 characters in all, and a 1,000 character transcript is sent unchanged. Evidence: AC-004 row, `meeting-summary-client-tests.swift:2111,2122`, and `meeting-summary-client.swift:255-271`
- [x] `AppConfigTests` passes with the new asserts in `ModelsTests.swift`: a config without the keys decodes to an empty language and a cap of 0, and both keys survive an encode and decode round trip. Evidence: `models-tests.swift:1233-1234,1475-1476,1571-1572,1795-1796` and `models.swift:2433-2434,2660-2661,2981-2982`
- [x] After `bash scripts/fork.sh build` ends with its `ok` line, `grep -caF meeting_summary_output_language "$HOME/Library/Caches/transcriber-fork/stage/Skilled Transcriber.app/Contents/MacOS/Transcriber"` and the same for `meeting_summary_max_transcript_characters` each print 1 or more. Evidence: tasks.md T017 and T018 recorded the build ok line and both greps printing 1
- [ ] After install point B and a backed-up `config.json`, a re-summarize with the language key set returns notes in that language, and with the key empty the notes come out as before. Operator item: the running-app check stays unticked in `scratch/user-check.txt`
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
| Patch 0008 implemented | Done | Gate printed `Test run with 152 tests in 2 suites passed` and `gate exit=0`, the whole list 456 tests in 18 suites, `bash scripts/fork.sh build` printed its `ok` line and both key names are in the staged binary. The install point B check and the commit wait |
| D3 amended | The fix phase of packet 011 counts the marker inside the cap and ends capped notes with a notice line. Amended 2026-12-06 on the operator's approval D |
| Packet records closed | Done | recC lane, 2026-12-18: six of seven completion boxes hold at HEAD (keys at `app/native/sources/native-app/models.swift:2433-2434,2660-2661,2981-2982`, language sentence and cap at `meeting-summary-client.swift:242-271,307,341`, feature record `app/fork/features.tsv:9`). The unchecked box is the operator's installed-app re-summarize check. Patch file `0008` was retired by `014-fork-model-switch` and the feature survives |

### Deviations and findings

| Item | Note |
|------|------|
| Source docs | Amended on 2026-12-05 for the operator's decision of that day that each phase ends with a commit and push on the operator's go-ahead. Amend again if spec, plan, tasks or acceptance criteria change |
<!-- /ANCHOR:log -->
