---
title: "Goal: Dictionary screen with sorting, search, filters and tags"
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
    packet_pointer: "system/010-app-fork-improvements/012-dictionary-ui-sort-filter-tags"
    last_updated_at: "2026-12-05T17:30:00Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the durable directive"
    next_safe_action: "Operator runs the deferred manual checks in the running app"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-05"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
# Goal: Dictionary screen with sorting, search, filters and tags

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE
<!-- FILL: Write one sentence: what the packet is for, not how. GOOD: Keep only the newest n archives on request. WEAK: Improve the script. -->

**Objective:** Give the Dictionary screen sorting, search, filters, tags, a word count and a bulk delete, and give each new dictionary word an added date, with matching left exactly as it is, as fork patch 0014.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | An entry gains two optional keys: `added_at`, an ISO 8601 UTC string with whole seconds, and `tags`, a list of strings. Both decode without ever throwing and are left out when empty, so an entry without them is written as before |
| D2 | Matching is unchanged. The matcher reads neither field, and the patch has no hunk in the matching code or in an existing test file |
| D3 | A date is stored from now on. The add row, an accepted suggestion and an import stamp a new word. An undated word counts as older than every dated word and keeps its list order |
| D4 | Sort and filter choices live in memory for the app session. The patch adds no config key and no `UserDefaults` key, and has no hunk in `Models.swift` or `AppState.swift` |
| D5 | Logic lives in the new files `CustomWordMetadata.swift` and `DictionaryBrowser.swift` and the new views in `DictionaryBrowserViews.swift`. `TranscriberController.swift` gets one changed line. A bulk action touches shown words only |
| D6 | The phase needs patches 0004 and 0013 in the tree, installs at point D together with phase 011 and ends with a commit and push that waits for the operator's go-ahead for this phase |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA
<!-- FILL: Write one command-checkable criterion per line. GOOD: `--keep 3` leaves 3 archives in `logs/archive` and exits 0. WEAK: The work is done. -->

- [x] `gate 'CustomWordMetadataTests|DictionaryBrowserTests|CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests'` prints `Test run with 65 tests in 6 suites passed` and then `gate exit=0`. Observed 2026-12-06: 67 tests in 6 suites passed. The recA lane gate covers the tree at HEAD
- [x] Test `legacyEntryEncodesAsBefore` passes: a `CustomWord` with the id `00000000-0000-0000-0000-000000000001` and the word `a` encodes with sorted keys to `{"id":"00000000-0000-0000-0000-000000000001","matching_threshold":0.85,"word":"a"}`. Test `badMetadataNeverFailsDecoding` passes: `{"word":"a","added_at":12,"tags":"client"}` decodes with no date and no tags
- [x] Test `sortByDateTreatsUndatedWordsAsOldest` passes: of five words, the undated `zebra` and `Caivex` and the dated `beacon deal`, `éclair` and `Beacon`, Oldest first gives `zebra`, `Caivex`, `beacon deal`, `éclair`, `Beacon` and Recently added gives `Beacon`, `éclair`, `beacon deal`, `Caivex`, `zebra`
- [x] Test `matcherIgnoresMetadata` passes: `we talked to caivex, Kvex and museli native today.` becomes `we talked to Caivex, Kvex and Skilled Transcriber Native today.` with and without a date and tags on its dictionary entries `Caivex` and `Skilled Transcriber native`
- [x] Superseded on purpose by packet 014: the patch file is gone, and the feature is verified at `app/native/sources/transcriber-core/custom-word-matcher.swift:14`, `app/native/sources/transcriber-core/custom-word-metadata.swift:19` and `app/native/sources/native-app/dictionary-browser.swift:60`
- [ ] Operator item: the feature landed in the fresh history published by packet 108, and the push stays with the operator. Deferred to the operator on 2026-12-18
- [ ] Operator item: install point D was retired on purpose by packet 014. The recA lane gates pass at HEAD and the build command stops at the baseline README image stale check, and the manual checks in the running app stay with the operator. Deferred to the operator on 2026-12-18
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
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-05 with operation `phase-add`, from this phase's spec.md, acceptance-criteria.md, plan.md and tasks.md |

### Deviations and findings

| Item | Note |
|------|------|
| Source docs | Authored on 2026-12-05 with the phase. Amend if spec, plan, tasks or acceptance criteria change |
| Parent amendment | Decision D1 rests on the parent's decision D2 as amended on 2026-12-05. The parent was amended first |
<!-- /ANCHOR:log -->
