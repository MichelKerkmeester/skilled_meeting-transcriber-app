---
title: "Decision Record: Skilled Transcriber app fork improvements"
description: "Operator decisions and their verbatim answers for this packet."
trigger_phrases:
  - "010-app-fork-improvements operator decisions"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements"
    last_updated_at: "2026-12-08T09:30:00Z"
    last_updated_by: "doc-repair"
    recent_action: "Moved Q031 to Q067 from the record of phase 022 and added the verbatim answers of Q018 to Q029"
    next_safe_action: "Review the recorded operator decisions"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "decision-record-writer"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Decision Record: Skilled Transcriber app fork improvements

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | The conversion covers the whole forked app under transcriber-app. | Not stated. | None | spec.md, D6 |
| Q002 | The transcriber-app tree becomes the source of the fork and conversion work lands as direct commits, with no conversion patches. | Not stated. | None | D1, 014-fork-model-switch |
| Q003 | The app's original tests are converted in the light form. | Not stated. | None | 020-test-sources |
| Q004 | Structure is a module header plus section labels with no reordering, one install at point E, commits per phase on go-ahead, the gate is the filter list plus four source-reading suites, and vendored code content, YAML and config are left out. | Not stated. | None | D5, D6, 013-code-conventions |
| Q005 | Every Swift file is renamed to kebab-case except main.swift and Package.swift. | Not stated. | None | 015-file-names |
| Q006 | The feature catalog and manual test scenarios cover the whole Skilled Transcriber app. | Not stated. | None | 022-feature-catalog, 023-manual-testing-playbook |
| Q007 | Manual conversation scenarios are scripted chats with this repository's meeting agent skill. | Not stated. | None | 024-conversation-scenarios |
| Q008 | The catalog and scenario work sits in extra phases of the conversion plan. | Not stated. | None | 022 to 024 |
| Q009 | Brand words stay whole in kebab names through a short exception list. | Not stated. | None | 013-code-conventions, kebab_names.py |
| Q010 | Vendored and generated Swift files are renamed to kebab-case too, with content untouched. | Not stated. | None | 015-file-names |
| Q011 | The old patch files are deleted once the tree is the source, and Package.swift keeps its name. | Not stated. | None | D1, 014-fork-model-switch |
| Q012 | The Codex route uses gpt-6-luna at xhigh on the fast tier. | Not stated. | None | plan.md delegation sections |
| Q013 | The operator runs 40 app scenarios and 6 conversations at install point E. | Not stated. | None | 023, 024, 026 |
| Q014 | The catalog has one entry and one manual test per feature. | Not stated. | None | 022-feature-catalog |
| Q015 | Conversation scenarios live in the skill's root playbook, run records stay in git, and phase 013 may start. | Not stated. | None | 024-conversation-scenarios, 013-code-conventions |
| Q016 | The 28 minor findings of the phase 013 review are triaged before phase 014 starts. | Not stated. | None | 013-code-conventions |
| Q017 | A second model reads each slice's comment changes for changed meaning in the comment phases. | Not stated. | None | 016 to 020 plan.md |
| Q018 | A trailing `#` comment in a Python file is not a convention violation, and the mechanical tool does not move it. | Not stated. | None | 013-code-conventions, transcriber-app/fork/conversion/README.md |
| Q019 | NFR-R01 of phase 013 states what `logic_diff.py` does with an unreadable file: it lists the file as a logic change, names the reason on stderr and exits 1, and never counts it as unchanged. | Not stated. | None | 013-code-conventions/spec.md, 013-code-conventions/implementation-summary.md |
| Q020 | The second reader of reworded comments runs on `codex` only, and deleted comments are not read. With `codex` out the phase stops and reports. | Not stated. | None | 016-core-cli-scripts/plan.md, 017-app-sources-a-l, 018-app-sources-m, 019-app-sources-n-w, 020-test-sources |
| Q021 | Phase 014 is committed and pushed. | Not stated. | None | 7170b88, 014-fork-model-switch/implementation-summary.md |
| Q022 | Three cleanups landed with phase 014: two stale comments in `scripts/fork.sh` were reworded, the settled decision on `repin` was marked as replaced in the history file, and a role replaced a first name in the system map. The operator's words for the three were relayed on 2026-12-07: `Reword two stale comments`, `Mark the old decision replaced` and `First name becomes a role`. | Not stated. | None | 7170b88, scripts/fork.sh, references/history-and-open-items.md, references/system-map.md |
| Q023 | The two older defects move to phase 025: `fork.sh status` exits 1 when upstream cannot be reached, and `logic_diff.py` in folder mode does not find the pin file under `fork/`. | Not stated. | None | 025-upstream-update/tasks.md, 025-upstream-update/spec.md |
| Q024 | The brand list of the kebab rule has eight words: `IPhone` and `QoL` join the six, so three files are named `iphone-bridge-card.swift`, `iphone-bridge-links.swift` and `qol-tests.swift`. | Not stated. | None | 737fbfe, transcriber-app/fork/conversion/kebab_names.py, 015-file-names/spec.md |
| Q025 | The fan-out review of phase 015 does not run, and the proof of the phase stands in its place. | Not stated. | None | 015-file-names/acceptance-criteria.md, 015-file-names/scratch/proof.txt |
| Q026 | Four deviations of phase 015 stand: the hand edit of the built file name in `fork-query-plan-tests.swift`, the reworded acceptance rows, the count 712 in place of 710, and the gate list change with five added suites and `CustomWordMatcherTests` removed. | Not stated. | None | 737fbfe, 015-file-names/acceptance-criteria.md, 015-file-names/spec.md, scripts/fork.sh |
| Q027 | The license guard of the comment phases counts removed lines only. A changed line shows as a removed one, so the guard fails only when a line holding a license or provenance word is removed or changed. An added line, such as a header whose name holds `License`, is not counted. | The first wording counted added lines and printed 3 for one inserted header in phase 016. | None | 016-core-cli-scripts/tasks.md, 016 to 020 plan.md, tasks.md and acceptance-criteria.md |
| Q028 | The header tool is fixed before phase 017: `apply_mechanical.py` holds the eight brand words and reads a header name from the old stem through `renames.json`. | Phase 016 needed a copy staged under the old names, and six brand words would have written `I Phone Bridge Card` in phase 017. | None | transcriber-app/fork/conversion/apply_mechanical.py, transcriber-app/fork/conversion/README.md, transcriber-app/fork/code-conventions.md |
| Q029 | The fan-out review of a comment phase runs in a scratch clone, with the tooling links created inside the clone only. No link in this repository is created, changed or removed. | The review tooling reads `.skilled/` from its working folder and may not run in this repository. | Q025 for phase 016 onward | 016-core-cli-scripts/tasks.md, 017 to 020 plan.md, 013-phase-reviews/review/013-phase-reviews-pt-09 |
| Q030 | Phase 016 is committed and pushed, and phase 017 starts, after the review, the guard and the tool fix of 2026-12-07 are done. | Not stated. | None | 016-core-cli-scripts/tasks.md |
| Q031 | Phase 015 starts right after the phase 014 push. | Not stated. | None | 015-file-names |
| Q032 | A code name at the start of a comment keeps its case: the header tool is fixed and the rule is written down. | Not stated. | None | 018-app-sources-m, the code conventions |
| Q033 | The worker brief keeps a comment that carries a unit the code does not show. | Not stated. | None | 018-app-sources-m to 020-test-sources |
| Q034 | The upstream `.github` folders give way to a root `.github` folder like the Skilled repository has. | Not stated. | None | spec.md |
| Q035 | Every folder under `native/` is renamed to kebab-case, in a new phase. | Not stated. | None | 028-native-folder-names |
| Q036 | The upstream CI helper scripts that read the deleted workflows are deleted too. | Not stated. | None | spec.md |
| Q037 | A deep research loop runs on live speaker detection, live labels, naming people in old transcripts and a People page. | Not stated. | None | 027-speaker-identification-research |
| Q038 | The speaker research is extended by 9 iterations on other open-source recorders. | Not stated. | None | 027-speaker-identification-research |
| Q039 | The 9 extra iterations run as a restarted loop that carries the earlier findings. | Not stated. | None | 027-speaker-identification-research |
| Q040 | The public source copies saved inside the research folder are deleted. The synthesis cites the public originals. | Not stated. | None | 027-speaker-identification-research |
| Q041 | The speaker naming build is planned after the conversion. | Not stated. | None | 027-speaker-identification-research, spec.md |
| Q042 | Divider labels keep their capitals, so brand words show in capitals there. | Not stated. | None | the code conventions |
| Q043 | Both label habits are written down: a label that names a type uses capital words, and the IMPORTS divider sits under the file header. | Not stated. | None | the code conventions |
| Q044 | Phase 019 is committed and pushed, then a small follow-up commit lands, then phase 020 starts. | Not stated. | None | 019-app-sources-n-w |
| Q045 | The two upstream test comments that tell history get proposed rewordings later. | Not stated. | None | spec.md OPEN QUESTIONS |
| Q046 | The parent docs move from 245 to 247 files in the phase 020 commit. | Not stated. | None | spec.md, 020-test-sources |
| Q047 | `slice_merge` is fixed for a slice with no change, with a test. | Not stated. | None | 021-readmes-architecture to 026-conversion-install |
| Q048 | The folder rename is phase 028 and runs after 020 and before 021. | Not stated. | None | 028-native-folder-names |
| Q049 | Phase 028 is built: 36 folders, two commits. | Not stated. | None | 028-native-folder-names |
| Q050 | A license or notice line that names a renamed folder changes its path words only. | Not stated. | None | 028-native-folder-names, D6 |
| Q051 | The five resource folders that ship inside the app bundle are renamed too, with their four string literals. | Not stated. | None | 028-native-folder-names |
| Q052 | Phase 028 gets a short review before its commits. | Not stated. | None | 028-native-folder-names |
| Q053 | The build session runs `xcodegen generate` once in a throwaway copy. | Not stated. | None | 028-native-folder-names |
| Q054 | Phase 025 rewrites the capitalized native paths of an upstream release by script. | Not stated. | None | 025-upstream-update |
| Q055 | The parent goal is amended to bind 027 and 028 and count 29 folders, trimmed to fit. | Not stated. | None | goal.md |
| Q056 | The two planner edits stay in the plan of phase 025. | Not stated. | None | 025-upstream-update |
| Q057 | A negative test for a lowercase folder that is no target root is added now. | Not stated. | None | 028-native-folder-names |
| Q058 | xcodegen is installed through Homebrew to check `project.yml`. | Not stated. | None | 028-native-folder-names |
| Q059 | The `exclude` entries for the READMEs in the two `Package.swift` files are allowed. | Not stated. | None | 021-readmes-architecture |
| Q060 | The warning check reads equal to the baseline of 2 unhandled-file warnings. | Not stated. | None | 021-readmes-architecture |
| Q061 | The transcriber-tests README with roles per group is enough. | Not stated. | None | 021-readmes-architecture |
| Q062 | devin stays in the worker pool and its failed slices fail over to the other routes. | Not stated. | None | 022-feature-catalog, 023-manual-testing-playbook |
| Q063 | AC-004, T012 and the goal line are reworded to the strip proof. | Not stated. | None | 021-readmes-architecture |
| Q064 | devin is out until its weekly quota resets, for phases 022 to 024. | Not stated. | None | 022-feature-catalog to 024-conversation-scenarios |
| Q065 | Phase 023 writes one scenario per catalog entry, 229 in all. | Not stated. | None | 023-manual-testing-playbook |
| Q066 | Open: the operator asked why the session compacted early. No handover threshold is chosen. | Not stated. | None | spec.md OPEN QUESTIONS |
| Q067 | Move cross-phase decisions from phase 022's record to this parent record. | Not stated. | None | decision-record.md |
| Q068 | Run the deep research loop on improvements to the Skilled Transcriber Meetings system, its scripts, workflows and the fork. | Not stated. | None | spec.md |
| Q069 | Plan the top quick wins from the 36 ranked improvements of that research. | Not stated. | None | spec.md |
| Q070 | Run the quick-win planning autonomously. | Not stated. | None | spec.md |
| Q071 | Treat the quick-win items as bug fixes in planning. | Not stated. | None | spec.md |
| Q072 | Keep the quick-win plan unphased. | Not stated. | None | spec.md |
| Q073 | Split the 40 app-research iterations evenly, 20 on pi and 20 on vibe. | Not stated. | None | spec.md |
| Q074 | Run the deep research loop on app feature and logic improvements worth a fork patch or an upstream issue. | Not stated. | None | spec.md |
| Q075 | Run the fork implementation autonomously. | Not stated. | None | spec.md |
| Q076 | Run the fork planning autonomously. | Not stated. | None | spec.md |
| Q077 | Plan the whole fork set, bug fixes and new features, with the add_feature intent. | Not stated. | None | spec.md |
| Q078 | Plan the three items in code upstream is changing (speaker labels, split words, meeting chat) like the rest, not as a last phase. | Not stated. | None | 008-speaker-labels-diarization-signal, 009-chunk-rotation-word-splits, 010-meeting-chat-cap-stop-words |
| Q079 | Wait for the Fable weekly limit to reset and keep Fable as orchestrator and planner. | Not stated. | None | spec.md |
| Q080 | Write the packet goals with /create:goal in auto mode, started at once. | Not stated. | None | goal.md |
| Q081 | Build phases 6, 7 and 10 for real use: notes in the wrong language, chat in other languages and resumed meetings. Chime calls are not used. | Not stated. | None | 006-summary-language-length-guard, 007-auto-export-overwrite-log-rotation, 010-meeting-chat-cap-stop-words |
| Q082 | Build phase 8 and reuse what upstream offers where that is more efficient. | Not stated. | None | 008-speaker-labels-diarization-signal |
| Q083 | Commit and push each phase's patch after the phase. | Not stated. | None | goal.md |
| Q084 | Accept the reviewer's other recommendations: exact-phrase chat search, the 5-line template fix, no new test command, no size-cap warning in phase 10, the link kept until the last phase validates. | Not stated. | None | 003-global-search-terms-cli-search, 004-template-transfer-snapshot-fallback, 010-meeting-chat-cap-stop-words |
| Q085 | Add live meeting vocabulary as phase 011 of this packet. | Not stated. | None | 011-meeting-custom-words |
| Q086 | The operator quits Skilled Transcriber, then install A runs. | Not stated. | None | goal.md |
| Q087 | Store an added date on dictionary words from now on, so date sorting works. | Not stated. | None | 012-dictionary-ui-sort-filter-tags |
| Q088 | Dictionary words get tags, several per word. | Not stated. | None | 012-dictionary-ui-sort-filter-tags |
| Q089 | The dictionary screen gets a search box, a replacement filter, a threshold filter, a word count and bulk delete. | Not stated. | None | 012-dictionary-ui-sort-filter-tags |
| Q090 | Plan and build the dictionary screen as phase 012 of this packet. | Not stated. | None | 012-dictionary-ui-sort-filter-tags |
| Q091 | Fix the second automatic recording after a manual one in phase 5, then commit. | Not stated. | None | 005-chime-detection-calendar-window |
| Q092 | Use the DeepSeek gateway for a deep review of shipped patches, a review of every new phase, implementation and more research, with vibe too at max parallelism. | Not stated. | None | spec.md |
| Q093 | Phases 8 to 12 split their tasks across the gateway and vibe. | Not stated. | None | 008-speaker-labels-diarization-signal, 012-dictionary-ui-sort-filter-tags |
| Q094 | Deep review of shipped patches 0003 to 0008 at 20 iterations, max parallelism. | Not stated. | None | spec.md |
| Q095 | Each of phases 7 to 12 gets a short deep review. | Not stated. | None | spec.md |
| Q096 | Further research designs the top competitor ideas. | Not stated. | None | spec.md |
| Q097 | Hand over only after the three running agents finish. | Not stated. | None | spec.md |
| Q098 | Fix the deep review's findings on patches 0003 to 0008 in one fix phase after phase 7. | Not stated. | None | goal.md |
| Q099 | Approve goal amendments A to D: allow the fix phase, rename the 0007 patch, fix the summary cap. | Not stated. | None | goal.md |
| Q100 | Commit patch 0012 first, then harden the flaky streaming VAD test. | Not stated. | None | 010-meeting-chat-cap-stop-words |
| Q101 | Run install C at once with the staged build of patches 0001 to 0012. | Not stated. | None | goal.md |
| Q102 | A headless Claude Code session plans and orchestrates the sk-code conversion. | Not stated. | None | 013-code-conventions |
| Q103 | The operator questioned the claim that kebab-case does not fit Swift file names. | Not stated. | None | 015-file-names |
| Q104 | The operator questioned whether kebab-case Swift file names fail to compile, which led to kebab-case renames. | Not stated. | None | 015-file-names |
| Q105 | Split the dictionary fixes: some before the conversion, the rest after it. | Not stated. | None | spec.md |
| Q106 | Ship the dictionary changes in two installs. | Not stated. | None | spec.md |
| Q107 | A saved transcript uses the dictionary as it stands when the meeting stops. | Not stated. | None | spec.md |
| Q108 | Fix the conversion folder README's tool count in the same commit. | Not stated. | None | 022-feature-catalog |
| Q109 | Run a second read of the catalog now, before phase 023. | Not stated. | None | 022-feature-catalog |
| Q110 | Rerun the independent catalog read on go at about 4 parallel. | Not stated. | None | 022-feature-catalog |
| Q111 | A catalog entry is fork-changed only when the fork changed code the entry itself names. | Not stated. | None | 022-feature-catalog |
| Q112 | Run a small pass over catalog entries that fork build settings change. | Not stated. | None | 022-feature-catalog |
| Q113 | Add the local-build-settings feature row and mark the entries the build settings change. | Not stated. | None | 022-feature-catalog |
| Q114 | Only quota 429s end a route. Overload 429s are retried. | Not stated. | None | 022-feature-catalog |
| Q115 | Run a third catalog read before phase 023. | Not stated. | None | 022-feature-catalog |
| Q116 | Codex reads the 82 entries outside the list and DeepSeek rechecks the new sentences, in one run. | Not stated. | None | 022-feature-catalog |
| Q117 | A catalog summary sentence may leave a condition to the body of the entry that states it. | Not stated. | None | 022-feature-catalog |
| Q118 | Fix the flaky permit test in its own commit. | Not stated. | None | 026-conversion-install |
| Q119 | The continuity save sweeps all three sessions' answers. | Not stated. | None | decision-record.md |
| Q120 | Codex checks all 127 new catalog sentences before phase 023. | Not stated. | None | 022-feature-catalog |
| Q121 | The three findings rejected as vague get their conditions added. | Not stated. | None | 022-feature-catalog |
| Q122 | The wrong wording in the d87432f body stays. The correction in later bodies and the phase docs is enough. | Not stated. | None | 022-feature-catalog |
| Q123 | Stop the catalog reads and move on to phase 023. | Not stated. | None | 023-manual-testing-playbook |
| Q124 | Update the fork README's file count to 71 in the flaky-test commit. | Not stated. | None | 026-conversion-install |
| Q125 | Note the flaky-test fix's change of test logic in the goal log, as an exception to D6. | Not stated. | None | goal.md |
| Q126 | The flaky-test fix gets no features.tsv row. | Not stated. | None | 026-conversion-install |
| Q127 | Phase 023 runs now, in parallel with speaker build round 3. | Not stated. | None | 023-manual-testing-playbook |
| Q128 | This push covers the speaker branch only; phase 023 commits after its verification. | Not stated. | None | 023-manual-testing-playbook |
| Q129 | The install point E sample stays at 40 scenarios. | Not stated. | None | 023-manual-testing-playbook |
| Q130 | Playbook run records are written by hand in benchmark/reports/. | Not stated. | None | 023-manual-testing-playbook |
| Q131 | Plan a later phase that builds the fork with App Intents metadata. | Not stated. | None | spec.md |
| Q132 | Done checks bind every build and gate log to the landed commit and the loop is pinned only after a passing re-review, not with a review opt-out. | Not stated. | None | loop.md, scripts/loop-done.sh, the item done-check scripts |
<!-- /ANCHOR:operator-decisions -->

---

<!-- ANCHOR:operator-answers-verbatim -->
## Appendix: Verbatim Operator Answers

Each appendix item uses the same id as its operator decision. The options are included so the record preserves the full offered choice set.

### Q001
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_016AGfVRZ7vFz8LzNWNCJ1SJ:1 -->

Question:
```text
What does 'all code' cover for the conversion?
```

Options:
```text
Whole forked app (Recommended)
App plus skill scripts
Only files our patches touch
```

Answer:
```text
Whole forked app (Recommended)
```

### Q002
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01UbBCWtQkANdcV3T2SaNwJC:0 -->

Question:
```text
The conversion plan is written: nine phases, 013 to 021, covering 777 code files and about 279,000 lines. Q1: how should the conversion be carried in the fork?
```

Options:
```text
Seven stacked patches (Recommended)
The tree becomes the source
No saved patches
```

Answer:
```text
The tree becomes the source
```

### Q003
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01UbBCWtQkANdcV3T2SaNwJC:2 -->

Question:
```text
Q3: are the app's original tests converted too? They are 245 files and about 102,000 lines, the largest single phase.
```

Options:
```text
Yes, light form (Recommended)
No
Full form
```

Answer:
```text
Yes, light form (Recommended)
```

### Q004
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01UbBCWtQkANdcV3T2SaNwJC:3 -->

Question:
```text
Q4 to Q8: accept the planner's recommendations for the rest? Structure = a module header plus section labels around the existing order, no reordering. Install = once, at a new point E after phase 021. Commits = per phase on your go-ahead. Test gate = the filter list plus four suites that read source text, with one full run at the start and end. Left out = vendored and generated code, YAML and config.
```

Options:
```text
Accept all five (Recommended)
One standing go-ahead
I want to change some
```

Answer:
```text
Accept all five (Recommended)
```

### Q005
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_016M5GK714KMsE371N6s6vv9:0 -->

Question:
```text
Knowing kebab-case compiles, how far should file renames go in the conversion?
```

Options:
```text
Keep Swift naming, fix the nine (Recommended)
Kebab-case every Swift file
Kebab-case scripts only
No renames at all
```

Answer:
```text
Kebab-case every Swift file
```

### Q006
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01DTDe6VzwWY28tNEMwUyUDn:0 -->

Question:
```text
What should the manual testing scenarios and the feature catalog cover?
```

Options:
```text
The fork's own features (Recommended)
The whole Skilled Transcriber app
Fork features plus this skill
```

Answer:
```text
The whole Skilled Transcriber app
```

### Q007
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01DTDe6VzwWY28tNEMwUyUDn:1 -->

Question:
```text
What do you mean by 'manual conversation scenarios'?
```

Options:
```text
Agent chats with this skill
Meeting chat inside Skilled Transcriber
Spoken meeting scripts
All three
```

Answer:
```text
Agent chats with this skill
```

### Q008
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01DTDe6VzwWY28tNEMwUyUDn:2 -->

Question:
```text
Where should this work sit?
```

Options:
```text
Extra phases in the conversion plan (Recommended)
Separate, right now
```

Answer:
```text
Extra phases in the conversion plan (Recommended)
```

### Q009
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01Jyp2GxMqXwvApXobuAvkks:0 -->

Question:
```text
The revised conversion plan has eleven phases (013 to 023) and renames 710 Swift files to kebab-case with 0 name collisions. The kebab rule splits brand words: ICloudSync becomes i-cloud-sync, ChatGPTCodex becomes chat-gpt-codex, BodhanCoreML becomes bodhan-core-ml, Qwen3RoPE becomes qwen3-ro-pe. Should brand words be kept whole? This must be settled before the rename phase.
```

Options:
```text
Short exception list (Recommended)
No exceptions
```

Answer:
```text
Short exception list (Recommended)
```

### Q010
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01Jyp2GxMqXwvApXobuAvkks:1 -->

Question:
```text
Vendored and generated Swift files (12 files): their content stays untouched, as you accepted. Should their file names also stay as they are?
```

Options:
```text
Keep their names too (Recommended)
Rename them as well
```

Answer:
```text
Rename them as well
```

### Q011
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01Jyp2GxMqXwvApXobuAvkks:2 -->

Question:
```text
Three smaller planner choices: Package.swift keeps its name (SwiftPM requires it), the fourteen old patch files stay in place as a frozen record that nothing applies, and the rename lands as two commits pushed together (a pure rename, then the 262 reference updates). Confirm?
```

Options:
```text
Confirm all three (Recommended)
Delete the old patches
```

Answer:
```text
Delete the old patches
```

### Q012
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01RYbVhvWyJtu43TgkNe2Vkc:0 -->

Question:
```text
The conversion plan now has fourteen phases (013 to 026), with a feature catalog of about 175 entries, one manual test per entry and 12 agent conversation scripts. Which Codex model is 'Luna'? The CLI lists two.
```

Options:
```text
gpt-6-luna (Recommended)
gpt-5.6-luna
```

Answer:
```text
gpt-6-luna (Recommended)
```

### Q013
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01RYbVhvWyJtu43TgkNe2Vkc:1 -->

Question:
```text
How many scenarios do you run by hand after the final install (point E)? A FAIL blocks the last commit.
```

Options:
```text
24 app tests, 4 chats (Recommended)
12 and 2
40 and 6
```

Answer:
```text
40 and 6
```

### Q014
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01RYbVhvWyJtu43TgkNe2Vkc:2 -->

Question:
```text
How fine should the feature catalog and the manual tests be?
```

Options:
```text
One per feature, about 175 (Recommended)
One per group, 16
```

Answer:
```text
One per feature, about 175 (Recommended)
```

### Q015
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01RYbVhvWyJtu43TgkNe2Vkc:3 -->

Question:
```text
Two smaller choices and the start. Conversation scenarios go into the skill's existing playbook at the repository root, and run records are kept in git with only an id, a verdict and one line of reason. With those, may the Fable session start building phase 013 (conventions, proof tools, a ten-file pilot, no app change) once the plan holds your latest answers and the two dictionary test sets are committed? Every phase still stops for your go-ahead before its commit.
```

Options:
```text
Yes to all, start 013 (Recommended)
Accept, but wait
Run records stay out of git
```

Answer:
```text
Yes to all, start 013 (Recommended)
```

### Q016
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01NLPU5Jm75mGvpsP8t4pRNV:1 -->

Question:
```text
The phase 013 review found 4 P1s, all confirmed and fixed, and 28 minor findings that nobody has triaged. Its verdict reads FAIL because its own coverage gate was not met, as in every earlier review part. How should that be handled before phase 014, which switches the fork model and deletes the patch folder?
```

Options:
```text
Triage the 28, then go on (Recommended)
Second review part too
Carry them into 014
```

Answer:
```text
Triage the 28, then go on (Recommended)
```

### Q017
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01NLPU5Jm75mGvpsP8t4pRNV:2 -->

Question:
```text
A known gap from the pilot: one worker reworded a history comment so its meaning shifted, and no tool can see that, because comments are not logic. How much checking should comment rewrites get in the big phases (016 to 020, about 780 files)?
```

Options:
```text
Second model reads the diffs (Recommended)
Sample only
Mechanical only
```

Answer:
```text
Second model reads the diffs (Recommended)
```

### Q018
<!-- source: relayed in the orchestration brief of 2026-12-07 -->

Question:
```text
Summary: whether the checker counts a trailing comment in a Python file, which the mechanical tool keeps in place.
```

Options:
```text
Not on record.
```

Answer:
```text
Checker stops counting
```

The verbatim question, recovered on 2026-12-08 from the session record:

<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01DGjzRGoEwW5mjECM68QCzA:1 -->

Question:
```text
The conventions say a trailing # comment in Python is not moved, but the checker counts the 10 in the tree as violations, and phase 016 must reach zero. Which side gives way?
```

Options:
```text
Checker stops counting (Recommended)
Workers move them
```

Answer:
```text
Checker stops counting (Recommended)
```


### Q019
<!-- source: relayed in the orchestration brief of 2026-12-07 -->

Question:
```text
Summary: whether NFR-R01 of phase 013 changes to state what logic_diff.py does with a file it cannot read.
```

Options:
```text
Not on record.
```

Answer:
```text
Change the requirement
```

The verbatim question, recovered on 2026-12-08 from the session record:

<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01DGjzRGoEwW5mjECM68QCzA:2 -->

Question:
```text
A requirement of phase 013 says a file that cannot be lexed ends the logic comparison with exit 2. The tool lists it as a logic change, exits 1 and still checks every other file. Which is right?
```

Options:
```text
Change the requirement (Recommended)
Change the tool
```

Answer:
```text
Change the requirement (Recommended)
```


### Q020
<!-- source: relayed in the orchestration brief of 2026-12-07 -->

Question:
```text
Summary: how the second reader of reworded comments runs in phases 016 to 020, and whether deleted comments are read.
```

Options:
```text
Not on record.
```

Answer:
```text
Accept both
```

The verbatim question, recovered on 2026-12-08 from the session record:

<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01DGjzRGoEwW5mjECM68QCzA:3 -->

Question:
```text
The second reader for comment rewrites depends on codex, the only route with a different model, so phases 016 to 020 stop when codex is out. Deleted comments are not read, because nothing was reworded. Accept this?
```

Options:
```text
Accept both (Recommended)
Also read deleted comments
Add a second reader model
```

Answer:
```text
Add a second reader model
```


### Q021
<!-- source: relayed in the orchestration brief of 2026-12-07 -->

Question:
```text
Summary: whether phase 014 is committed and pushed.
```

Options:
```text
Not on record.
```

Answer:
```text
Commit and push
```

### Q022
<!-- source: relayed in the orchestration brief of 2026-12-07 -->

Question:
```text
Summary: whether three small cleanups found in the phase 014 review land with that phase.
```

Options:
```text
Not on record.
```

Answer:
```text
Reword two stale comments
Mark the old decision replaced
First name becomes a role
```

The verbatim question, recovered on 2026-12-08 from the session record:

<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_0178ZfaQaJsmhPiW8qq6fusM:1 -->

Question:
```text
Which small cleanups go into the same commit? Each is a wording change in a tracked file, with no behavior change.
```

Options:
```text
Reword two stale comments
Mark the old decision replaced
First name becomes a role
```

Answer:
```text
Reword two stale comments, Mark the old decision replaced, First name becomes a role
```


### Q023
<!-- source: relayed in the orchestration brief of 2026-12-07 -->

Question:
```text
Summary: where the two older defects named by phase 014 are fixed: the offline exit of fork.sh status and the pin file that logic_diff.py does not find under fork/.
```

Options:
```text
Not on record.
```

Answer:
```text
In phase 025
```

The verbatim question, recovered on 2026-12-08 from the session record:

<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_0178ZfaQaJsmhPiW8qq6fusM:2 -->

Question:
```text
Two older defects surfaced: fork.sh status exits 1 with a git error when upstream cannot be reached, and the logic comparison ignores the remove list, so the fork delta file holds one stray line. When are they fixed?
```

Options:
```text
In phase 025 (Recommended)
Follow-up commit before 015
```

Answer:
```text
In phase 025 (Recommended)
```


### Q024
<!-- source: relayed in the orchestration brief of 2026-12-07 -->

Question:
```text
Summary: whether IPhone and QoL join the brand list of the kebab rule for Swift file names.
```

Options:
```text
Not on record.
```

Answer:
```text
Add iPhone and QoL
```

The verbatim question, recovered on 2026-12-08 from the session record:

<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01BDZ4CahwDp76qhv7maoaVi:0 -->

Question:
```text
Four renamed files carry a one-letter word under the frozen rule: i-phone-bridge-card.swift, i-phone-bridge-links.swift, qo-l-tests.swift and m-waveform-icon.swift. Add brand words before the commit?
```

Options:
```text
Add iPhone and QoL (Recommended)
Keep the names as they are
```

Answer:
```text
Add iPhone and QoL (Recommended)
```


### Q025
<!-- source: relayed in the orchestration brief of 2026-12-07 -->

Question:
```text
Summary: whether the fan-out review of phase 015 runs, or its proof is accepted in its place.
```

Options:
```text
Not on record.
```

Answer:
```text
Accept the proof, no review
```

The verbatim question, recovered on 2026-12-08 from the session record:

<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01BDZ4CahwDp76qhv7maoaVi:1 -->

Question:
```text
The phase 015 review could not run, because its runner puts workers in the repository root. How should the rename be reviewed?
```

Options:
```text
Accept the proof, no review (Recommended)
Review in a scratch clone
```

Answer:
```text
Accept the proof, no review (Recommended)
```


### Q026
<!-- source: relayed in the orchestration brief of 2026-12-07 -->

Question:
```text
Summary: whether four deviations of phase 015 stand: the hand edit of a built file name, the reworded acceptance rows, the count 712 in place of 710, and the gate list change.
```

Options:
```text
Not on record.
```

Answer:
```text
Accept all four
```

The verbatim question, recovered on 2026-12-08 from the session record:

<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01BDZ4CahwDp76qhv7maoaVi:2 -->

Question:
```text
Accept the four small amendments the rename forced? The hand edit of the built file name in one test, the reworded acceptance rows and counts (712, not 710), the five added gate suites, and removing the gate entry CustomWordMatcherTests, which now matches no suite.
```

Options:
```text
Accept all four (Recommended)
Accept all but the removal
```

Answer:
```text
Accept all four (Recommended)
```


### Q027
<!-- source: relayed in the orchestration brief of 2026-12-07 -->

Question:
```text
Summary: how the license guard of phase 016 is worded, after it printed 3 for one inserted header line.
```

Options:
```text
Not on record.
```

Answer:
```text
Count removed or changed lines
```

The verbatim question, recovered on 2026-12-08 from the session record:

<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01USMkMGPTAps5Zx9ESbSsa9:1 -->

Question:
```text
The license guard prints 3 instead of 0, because a file named med-asr-license.swift matches by its own name in the diff headers and its new header line. No license line changed: all 42 are byte-identical. How should the guard read?
```

Options:
```text
Count removed or changed lines (Recommended)
Skip header lines only
```

Answer:
```text
Count removed or changed lines (Recommended)
```


### Q028
<!-- source: relayed in the orchestration brief of 2026-12-07 -->

Question:
```text
Summary: whether apply_mechanical.py gets the eight brand words and a rename option before phase 017.
```

Options:
```text
Not on record.
```

Answer:
```text
Fix before 017
```

The verbatim question, recovered on 2026-12-08 from the session record:

<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01USMkMGPTAps5Zx9ESbSsa9:2 -->

Question:
```text
The header tool still holds six brand words, so phase 017 would write a header like "I Phone Bridge Card". It also has no way to take header names from the old file stems, which the plan requires. Fix both as a small tool commit before phase 017?
```

Options:
```text
Fix before 017 (Recommended)
Leave it
```

Answer:
```text
Fix before 017 (Recommended)
```


### Q029
<!-- source: relayed in the orchestration brief of 2026-12-07 -->

Question:
```text
Summary: how the fan-out review of phase 016 runs, since the tooling needs a .skilled link in its working folder.
```

Options:
```text
Not on record.
```

Answer:
```text
Link inside a scratch clone
```

The verbatim question, recovered on 2026-12-08 from the session record:

<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01USMkMGPTAps5Zx9ESbSsa9:0 -->

Question:
```text
The phase 016 review cannot run as you required: its tooling only runs in a folder with a .skilled link, which the brief forbids creating. How should phase 016 (and 017 to 020) be reviewed?
```

Options:
```text
Link inside a scratch clone (Recommended)
Accept the proof, no review
```

Answer:
```text
Link inside a scratch clone (Recommended)
```


### Q030
<!-- source: relayed in the orchestration brief of 2026-12-07 -->

Question:
```text
Summary: whether phase 016 may be committed and pushed once the review and the guard are settled.
```

Options:
```text
Not on record.
```

Answer:
```text
Commit, push, start 017
```

### Q031
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_0178ZfaQaJsmhPiW8qq6fusM:3 -->

Question:
```text
Start building phase 015 right after the phase 014 push? It renames about 712 Swift files to kebab-case by script and stops before its two commits.
```

Options:
```text
Yes, start 015 (Recommended)
Wait
```

Answer:
```text
Yes, start 015 (Recommended)
```

### Q032
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01HNJXtXBEajdr7wn9K3sm2Q:2 -->

Question:
```text
The header tool capitalized a code name at the start of a comment in 4 of 19 lines here (for example nil became Nil), and two divider labels hold a code name. How should phase 018 handle code names?
```

Options:
```text
Fix tool and write rule (Recommended)
Keep reading by hand
```

Answer:
```text
Fix tool and write rule (Recommended)
```

### Q033
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01HNJXtXBEajdr7wn9K3sm2Q:3 -->

Question:
```text
Workers deleted 8 comments that repeat the code, and one of them carried a unit ("5 minutes") the code does not show. The reader did not read deletions, by your earlier ruling. What changes for phase 018?
```

Options:
```text
Brief keeps unit comments (Recommended)
Codex reads deletions too
```

Answer:
```text
Brief keeps unit comments (Recommended)
```

### Q034
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01AsqCqCYVgTxeiFY5Rf3WuG:0 -->

Question:
```text
The only .github folders are the upstream project's: transcriber-app/.github (its CI workflows, funding, DCO and PR template, none of which run here because they are not at the repo root) and the vendored transcriber-app/native/AIElementsSwift/.github. What should replace them?
```

Options:
```text
Root .github like Skilled (Recommended)
Delete only
Root .github, no CI
```

Answer:
```text
Root .github like Skilled (Recommended)
```

### Q035
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01AsqCqCYVgTxeiFY5Rf3WuG:1 -->

Question:
```text
Folder names in native/ keep capitals (TranscriberCore, TranscriberApp, Sources, Tests and about 30 more) because phase 015 renamed files only: SwiftPM takes each target's folder from its module name, and Swift module names cannot hold a hyphen. Renaming the folders to kebab-case is possible by adding a path: to every target in Package.swift and project.yml; module names stay TranscriberCore etc. It makes the upstream update harder. What do you want?
```

Options:
```text
Rename all, new phase (Recommended)
Rename all but SwiftPM roots
Keep, write the rule
```

Answer:
```text
Rename all, new phase (Recommended)
```

### Q036
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_013kP4Zx6AKuFCtoRRc6eJrd:0 -->

Question:
```text
Deleting transcriber-app/.github leaves upstream CI helper scripts that read its workflows: two Python tests (test_ci_runner_routing.py, test_ci_release_cache.py) would then fail if run, and ci_cache_experiment.py, ci_release_cache.py, classify_changed_files.sh plus their docs serve only that CI. Our gate and fork.sh build never run them. What should happen to them?
```

Options:
```text
Delete them too (Recommended)
Keep them
```

Answer:
```text
Delete them too (Recommended)
```

### Q037
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_015EkpA6AReyDrM3xUF8q8HN:1 -->

Question:
```text
Run a deep research loop on how Biscotti and similar open-source meeting apps detect speakers live, label live transcripts, retroactively assign people to old transcripts, and manage people on a Dictionary-style page?
```

Options:
```text
A) Run it (Recommended)
B) Step through setup
C) No loop
```

Answer:
```text
A) Run it (Recommended)
```

### Q038
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01XsQQy87h3wPXubjpZiQvdZ:0 -->

Question:
```text
The speaker research converged early: Devin 6 and Pi 5 iterations, 11 of the 20 you asked for. Both stopped because all their questions were answered. Its survey of similar apps is thin: only Biscotti was read at source level, and Meetily, Hyprnote and screenpipe were not examined. What next?
```

Options:
```text
Extend 9 on other apps (Recommended)
Accept, plan the build
Full rerun to 20
```

Answer:
```text
Extend 9 on other apps (Recommended)
```

### Q039
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01MLcgHRoeNBPnvrQGn78wUD:0 -->

Question:
```text
Correction: an in-place extension is refused for a two-lineage run like this one. How should the 9 extra iterations on Meetily, Hyprnote, screenpipe and other open-source recorders run?
```

Options:
```text
Restart, carry findings (Recommended)
Separate phase 028
Accept as is
```

Answer:
```text
Restart, carry findings (Recommended)
```

### Q040
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01Q96aQPNRLbLjM9a7BEShgp:0 -->

Question:
```text
Pi's lineage saved 6.5 MB of public source copies from the surveyed repos inside the research folder. Some are under commercial licences, and a few hold public contact email strings. The synthesis cites the public originals instead. Delete them? They are untracked, so deleting cannot be undone from git.
```

Options:
```text
Delete them (Recommended)
Keep them
```

Answer:
```text
Delete them (Recommended)
```

### Q041
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01Q96aQPNRLbLjM9a7BEShgp:1 -->

Question:
```text
The speaker research is done: 20 iterations over two runs, with one merged ranking. Retroactive naming and the People page come first (voiceprint per meeting speaker, review queue, People page beside Dictionary), and live provisional names come last. What next?
```

Options:
```text
Plan it after conversion (Recommended)
Plan it now
Stop here
```

Answer:
```text
Plan it after conversion (Recommended)
```

### Q042
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_011EGCvk48xncWUgnNmracHY:1 -->

Question:
```text
Divider labels are written in capitals, so brand words show as ICLOUD, COREML and OPENAI. That is 14 labels in 018 and more in the committed phases. Keep that, or use brand spelling inside labels?
```

Options:
```text
Keep capitals (Recommended)
Brand spelling
```

Answer:
```text
Keep capitals (Recommended)
```

### Q043
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_011EGCvk48xncWUgnNmracHY:2 -->

Question:
```text
Two label habits are not yet written down. A label that names a type is written in capital words, such as TRANSCRIBER CONTROLLER EXTENSION (522 of 524 labels already are). And a 1. IMPORTS divider sits directly under the file header (41 files here, plus 016 and 017). Write both into code-conventions.md before phase 019?
```

Options:
```text
Write both (Recommended)
Leave unwritten
```

Answer:
```text
Write both (Recommended)
```

### Q044
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01TUaZdqL6sed7FNo2LqK4UN:0 -->

Question:
```text
Phase 019 (108 app sources n to w, comments only) passes my checks. Commit and push it, then a small follow-up commit, then start phase 020 (test sources)? The follow-up holds my calls on the report's questions: the 200-line divider threshold counts the header, the upstream 'P3:' review label is dropped, the one committed OPENROUTER label becomes OPEN ROUTER, the review parts list gets parts 10 to 12, and the history records the meeting 158 summary fix.
```

Options:
```text
All three (Recommended)
019 only, then 020
Hold
```

Answer:
```text
All three (Recommended)
```

### Q045
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01RyCCXF3t6MHGjKY2jTAHia:1 -->

Question:
```text
Two upstream test comments still tell history ('the timer previously moved the bars...' and 'the previously failing retry...'). The checker counts them as advice only. What should happen to them?
```

Options:
```text
Leave upstream wording (Recommended)
Propose rewordings later
```

Answer:
```text
Propose rewordings later
```

### Q046
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01RyCCXF3t6MHGjKY2jTAHia:2 -->

Question:
```text
The parent spec and parent goal still plan phase 020 with 245 files. The phase docs say 247, because the dictionary corpora added two files. Should the parent docs be updated?
```

Options:
```text
Fix in the 020 commit (Recommended)
Leave as planned
```

Answer:
```text
Fix in the 020 commit (Recommended)
```

### Q047
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01RyCCXF3t6MHGjKY2jTAHia:3 -->

Question:
```text
The slice_merge helper refuses a slice with no change, because git apply rejects an empty patch. Phases 021 on are docs. Should the helper be fixed?
```

Options:
```text
Leave it (Recommended)
Fix it with a test
```

Answer:
```text
Fix it with a test
```

### Q048
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01GgdvP1yq3QS5mM56wzgobE:0 -->

Question:
```text
The folder-rename phase (46 capitalized folders under native/, to kebab-case) runs after 020 and before 021. Phase folders 021 to 027 already exist and the parent docs name them by number. How should the new phase be numbered?
```

Options:
```text
028, run before 021 (Recommended)
Insert as 021, renumber
```

Answer:
```text
028, run before 021 (Recommended)
```

### Q049
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01Wb5g8KXxaLdDtzbb77iorb:0 -->

Question:
```text
Phase 028 renames 36 folders under native/ to kebab-case. That moves 815 files, rewrites paths in 59 files, and lands as two commits: pure moves, then path rewrites. The plan validates and was dry-run in scratch copies. Build it now?
```

Options:
```text
Build it (Recommended)
Not yet
```

Answer:
```text
Build it (Recommended)
```

### Q050
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01Wb5g8KXxaLdDtzbb77iorb:1 -->

Question:
```text
Ten license or notice lines name a folder that gets renamed: 4 in transcriber-app/NOTICE, 1 in the UI package's NOTICE and 1 in its copy, 2 license links in that package's README, and 2 generated header lines in ai-icon.swift. The goal says license lines stay. What happens to them?
```

Options:
```text
Change path words only (Recommended)
Keep byte for byte
```

Answer:
```text
Change path words only (Recommended)
```

### Q051
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01Wb5g8KXxaLdDtzbb77iorb:2 -->

Question:
```text
'Rename all' also renames five resource folders that ship inside the app bundle (MedASR, Skills, Fonts, Licenses, Resources). That changes four string literals in three app sources that load them by folder name. Rename them too?
```

Options:
```text
Rename them too (Recommended)
Keep those five
```

Answer:
```text
Rename them too (Recommended)
```

### Q052
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01Wb5g8KXxaLdDtzbb77iorb:3 -->

Question:
```text
Phase 015, the file rename, ran without a fan-out review by your ruling. Should phase 028 get one before its commits?
```

Options:
```text
No review, as 015 (Recommended)
Run a short review
```

Answer:
```text
Run a short review
```

### Q053
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01QJqaErsgeN3mqeBtNM53gf:0 -->

Question:
```text
project.yml (the xcodegen build) gets rewritten, but fork.sh build doesn't use it, so no check proves it. Should the build session run 'xcodegen generate' once in a throwaway copy?
```

Options:
```text
Yes, in a throwaway copy (Recommended)
Skip it
```

Answer:
```text
Yes, in a throwaway copy (Recommended)
```

### Q054
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01QJqaErsgeN3mqeBtNM53gf:1 -->

Question:
```text
After this rename, an upstream release still spells the folders with capitals. A line upstream changes that names a native path will conflict. How should phase 025 (upstream update) handle those lines?
```

Options:
```text
Rewrite by script (Recommended)
Resolve by hand
```

Answer:
```text
Rewrite by script (Recommended)
```

### Q055
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01QJqaErsgeN3mqeBtNM53gf:2 -->

Question:
```text
The parent goal binds phases only up to 026, says 27 folders (there are 29), and is 4 characters under its 4,000 limit. Should I amend it to bind 027 and 028 and fix the count, trimming something else to fit?
```

Options:
```text
Amend and trim (Recommended)
Leave it
```

Answer:
```text
Amend and trim (Recommended)
```

### Q056
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01QJqaErsgeN3mqeBtNM53gf:3 -->

Question:
```text
The planner made two edits to phase 025's plan that go beyond path strings: the merge maps a new upstream file's folder through the rename map, and a new bullet 'Folders after phase 028'. Keep them in 025?
```

Options:
```text
Keep in 025 (Recommended)
Move to 028 only
```

Answer:
```text
Keep in 025 (Recommended)
```

### Q057
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01JRCyVbAbuHywjv5u5ih3QC:1 -->

Question:
```text
The tool check that treats 'sources' and 'tests' folders without case has no negative test for a lowercase folder that is not a target root. The tree has no such folder. Add one?
```

Options:
```text
Leave it (Recommended)
Add it now
```

Answer:
```text
Add it now
```

### Q058
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01JRCyVbAbuHywjv5u5ih3QC:2 -->

Question:
```text
xcodegen isn't installed, so native/xcode/project.yml is unproven after the rename. fork.sh build doesn't use it. Install xcodegen to check it?
```

Options:
```text
Leave unconfirmed (Recommended)
Install via Homebrew and check
```

Answer:
```text
Install via Homebrew and check
```

### Q059
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01TFwUxHQXmroqgv1mfo8XnU:0 -->

Question:
```text
Phase 021's plan adds `exclude: ["README.md"]` entries to the two Package.swift files, so SwiftPM stops warning about the new READMEs (8 warning lines instead of 2, tests still pass). My brief said documents only, so the session didn't make that edit. It's about 15 manifest lines and one more fork-delta line, with no logic change. Allow it?
```

Options:
```text
Allow the excludes (Recommended)
Documents only
```

Answer:
```text
Allow the excludes (Recommended)
```

### Q060
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01TFwUxHQXmroqgv1mfo8XnU:1 -->

Question:
```text
The plan expects 0 'unhandled file' warnings, but before this phase there were already 2, from a vendored license file in qwen3-asr. How should the check read?
```

Options:
```text
Equals the baseline (Recommended)
Exclude that license too
```

Answer:
```text
Equals the baseline (Recommended)
```

### Q061
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01TFwUxHQXmroqgv1mfo8XnU:2 -->

Question:
```text
The README for transcriber-tests covers 240 test files with general roles per group, not a checked row per file. Is that enough?
```

Options:
```text
Enough as is (Recommended)
Check each row later
```

Answer:
```text
Enough as is (Recommended)
```

### Q062
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01TFwUxHQXmroqgv1mfo8XnU:3 -->

Question:
```text
The devin route returned a capacity error on 4 of its 6 writes in phase 021 (the other routes took those slices). Keep devin in the worker pool for phases 022 and 023?
```

Options:
```text
Keep, fail over as now (Recommended)
Drop devin
```

Answer:
```text
Keep, fail over as now (Recommended)
```

### Q063
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01Ra7nb5V1rUptCg6P7WSgMH:1 -->

Question:
```text
AC-004, T012 and one goal line expect a grep of the manifest diff to print 0. It prints 3, because three one-line targets were rewritten in place to add exclude. A strip proof shows each manifest equals its old text once the exclude arguments are removed. Reword the three to that proof?
```

Options:
```text
Reword to the strip proof (Recommended)
Keep the grep
```

Answer:
```text
Reword to the strip proof (Recommended)
```

### Q064
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01SHFa3njE3oedNFSr3WpdBR:0 -->

Question:
```text
devin's weekly quota is exhausted, so it failed at once in phase 022. Phases 023 and 024 run next. What should happen with devin?
```

Options:
```text
Out until quota resets (Recommended)
Keep in the plan
```

Answer:
```text
Out until quota resets (Recommended)
```

### Q065
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01SHFa3njE3oedNFSr3WpdBR:1 -->

Question:
```text
The catalog holds 229 features, not the planned ~175. Your earlier answer was one scenario per feature. Phase 023 (manual testing playbook) would then write 229 scenarios. Keep one per entry?
```

Options:
```text
One per entry, 229 (Recommended)
Cap near 175
```

Answer:
```text
One per entry, 229 (Recommended)
```

### Q066
<!-- source: claude:86b41e42-8406-49ac-b53a-a31bbc093b4a:toolu_01LvUC8t35W7Yv7toDHxSbfw:0 -->

Question:
```text
Cause found: the handover nudge fires at 80% of a 500K window (400K tokens), but Claude Code auto-compacted this session at about 279K and 369K. Compaction always came first, so no nudge ever came. The fix is SESSION_HANDOVER_THRESHOLD in Skilled/.skilled/hooks/hook-flags.env, which every session and runtime reads. Which value?
```

Options:
```text
0.5, nudge at 250K (Recommended)
0.45, nudge at 225K
Don't change the file
```

Answer:
```text
Why did we compact so early
```

### Q067
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:AskUserQuestion of 2026-12-08 -->

Question:
```text
The last /speckit:save wrote 49 operator decisions into phase 022's decision-record.md, but most of them decide other phases. Move them to the parent packet's decision-record.md?
```

Options:
```text
Move to parent (Recommended)
Leave them
```

Answer:
```text
Move to parent (Recommended)
```

### Q068
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01PkQSFUGfXsGTXHJsAxStCq:1 -->

Question:
```text
Run a deep research loop on "Improvements to the Skilled Transcriber Meetings system: existing logic, features, scripts, references, workflows and the fork"?
```

Options:
```text
A) Run it (Recommended)
B) Step through setup first
C) No loop
```

Answer:
```text
A) Run it (Recommended)
```

### Q069
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_0123e7tmUsEqLvkux3zysq4W:1 -->

Question:
```text
What next with the 36 ranked improvements from the research?
```

Options:
```text
Plan the top quick wins (Recommended)
Just read the report
Extend the research
```

Answer:
```text
Plan the top quick wins (Recommended)
```

### Q070
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01QMmFncH4ifFoP6yHCZ7tPv:1 -->

Question:
```text
Execution mode for the planning run?
```

Options:
```text
Autonomous (Recommended)
Interactive
```

Answer:
```text
Autonomous (Recommended)
```

### Q071
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01QMmFncH4ifFoP6yHCZ7tPv:2 -->

Question:
```text
Research intent for these items?
```

Options:
```text
fix_bug (Recommended)
add_feature
refactor
```

Answer:
```text
fix_bug (Recommended)
```

### Q072
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01QMmFncH4ifFoP6yHCZ7tPv:3 -->

Question:
```text
Split the plan into phase children?
```

Options:
```text
No (Recommended)
Yes
```

Answer:
```text
No (Recommended)
```

### Q073
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_016x2zrYGhSAkgteSYLD7LMq:1 -->

Question:
```text
How should the 40 iterations split across the two executors (pi on DeepSeek V4.1 Flash via LLM Gateway, and vibe on DeepSeek Flash)?
```

Options:
```text
40 total, 20 each (Recommended)
40 each, 80 total
```

Answer:
```text
40 total, 20 each (Recommended)
```

### Q074
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_016x2zrYGhSAkgteSYLD7LMq:2 -->

Question:
```text
Run a deep research loop on "feature and logic improvements to the Skilled Transcriber app worth a fork patch or an upstream issue"?
```

Options:
```text
A) Run it (Recommended)
B) Step through setup first
C) No loop
```

Answer:
```text
A) Run it (Recommended)
```

### Q075
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01JxvAQAcmx1dLG8cHRXVToe:1 -->

Question:
```text
Execution mode for the implementation run?
```

Options:
```text
Autonomous (Recommended)
Interactive
```

Answer:
```text
Autonomous (Recommended)
```

### Q076
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01V9XDoHnCKjPLL5xFDkAvRr:1 -->

Question:
```text
Execution mode for the planning run?
```

Options:
```text
Autonomous (Recommended)
Interactive
```

Answer:
```text
Autonomous (Recommended)
```

### Q077
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01V9XDoHnCKjPLL5xFDkAvRr:2 -->

Question:
```text
Research intent for the whole set (bug fixes plus new features such as search, template sharing and summary language)?
```

Options:
```text
add_feature (Recommended)
fix_bug
```

Answer:
```text
add_feature (Recommended)
```

### Q078
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01V9XDoHnCKjPLL5xFDkAvRr:3 -->

Question:
```text
Three items touch code upstream is actively changing (speaker labeling, split words, meeting chat). Fork patches there may conflict on every repin. How should the plan treat them?
```

Options:
```text
Plan them, last phase (Recommended)
Plan them like the rest
```

Answer:
```text
Plan them like the rest
```

### Q079
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_018v3u9VaWaRkdHtfD6kKpDk:2 -->

Question:
```text
Fable 5.2 is blocked until 12:00 (weekly limit). It was meant to orchestrate this research and to plan the 18 app fixes (with Fable high reviewing). What now?
```

Options:
```text
Wait for 12:00, then Fable (Recommended)
Opus 5.5 medium now
```

Answer:
```text
Wait for 12:00, then Fable (Recommended)
```

### Q080
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01CqTb9A67CXVunrgrfPAEV7:0 -->

Question:
```text
Write the goals for packet 010 (one phase-parent goal plus 10 phase goals) via /create:goal. Which mode, and when? The Fable high review is still editing the phase docs right now.
```

Options:
```text
Auto, after the review (Recommended)
Auto, start now
Confirm
```

Answer:
```text
Auto, start now
```

### Q081
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_017CWe4oz6A74djZLBcFQz5P:0 -->

Question:
```text
Which of these are true for you? They decide whether phases 5, 6, 7 and 10 are worth building.
```

Options:
```text
I join Amazon Chime calls
Notes come out in wrong language
I ask chat in other languages
I resume finished meetings
```

Answer:
```text
Notes come out in wrong language, I ask chat in other languages, I resume finished meetings
```

### Q082
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_017CWe4oz6A74djZLBcFQz5P:1 -->

Question:
```text
Phase 8 (speaker split failure signal) only works with a hidden diagnostics flag, and upstream's speaker work (#642, #644, #648) rewrites the same files. Build it or wait?
```

Options:
```text
Drop for now (Recommended)
Build it anyway
```

Answer:
```text
Build it but reuse from upstream what we can if more efficient
```

### Q083
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_017CWe4oz6A74djZLBcFQz5P:2 -->

Question:
```text
When should each phase's patch be committed and pushed in the Skilled Transcriber repo?
```

Options:
```text
After each phase (Recommended)
At the install points
```

Answer:
```text
After each phase (Recommended)
```

### Q084
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_017CWe4oz6A74djZLBcFQz5P:3 -->

Question:
```text
Accept the reviewer's remaining recommendations? Search: the chat history tool keeps exact-phrase matching. Phase 4 keeps the 5-line damaged-template fix. No new fork.sh test command. Phase 10 drops its size-cap warning. The .skilled link stays until the last phase validates.
```

Options:
```text
Accept all (Recommended)
Let me pick
```

Answer:
```text
Accept all (Recommended)
```

### Q085
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_015v1RCta6Bn8U3atucvKzQq:0 -->

Question:
```text
Add live meeting vocabulary to the fork plan?
```

Options:
```text
New phase 011 in packet 010 (Recommended)
Stitched transcript only
Not now
```

Answer:
```text
New phase 011 in packet 010 (Recommended)
```

### Q086
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_016dKThBomCQd8qtvmgucasy:1 -->

Question:
```text
Install A puts the fork (patches 0001 to 0004) into /Applications/Skilled Transcriber.app. Skilled Transcriber is running right now and must be quit first. It keeps a dated backup and prints an undo line.
```

Options:
```text
I'll quit Skilled Transcriber, then install (Recommended)
Install later
```

Answer:
```text
I'll quit Skilled Transcriber, then install (Recommended)
```

### Q087
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_019HfnRUacnWHsGdoiCdsuaX:0 -->

Question:
```text
"Recently added / oldest" needs to know when a word was added, and words store no date today. How should it work?
```

Options:
```text
Store a date from now on (Recommended)
List order only
```

Answer:
```text
Store a date from now on (Recommended)
```

### Q088
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_019HfnRUacnWHsGdoiCdsuaX:1 -->

Question:
```text
Categories need a stored field per word too. Do you want them?
```

Options:
```text
Yes, one category per word (Recommended)
Tags, several per word
No categories
```

Answer:
```text
Tags, several per word
```

### Q089
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_019HfnRUacnWHsGdoiCdsuaX:2 -->

Question:
```text
Which filters and helpers should the dictionary screen get?
```

Options:
```text
Search box
Replacement filter
Threshold filter
Word count and bulk delete
```

Answer:
```text
Search box, Replacement filter, Threshold filter, Word count and bulk delete
```

### Q090
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_019HfnRUacnWHsGdoiCdsuaX:3 -->

Question:
```text
How should this be planned and built?
```

Options:
```text
Phase 012 in packet 010 (Recommended)
Separate packet
```

Answer:
```text
Phase 012 in packet 010 (Recommended)
```

### Q091
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_017ispFKm38sQedvXNnbLJid:0 -->

Question:
```text
Phase 5 widens calendar auto-record from 90 seconds to 10 minutes, which also widens an existing flaw: a recording you start and stop by hand early in a calendar meeting can be followed by a second, automatic recording or prompt for the same meeting. Fix it in this phase?
```

Options:
```text
Fix it, then commit (Recommended)
Commit as is
Not yet
```

Answer:
```text
Fix it, then commit (Recommended)
```

### Q092
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_017P8GrxiDW7aG8S9gWzmm75:0 -->

Question:
```text
Where should LLM Gateway (DeepSeek V4.1 Flash max via cli-pi) be used more? Pick any.
```

Options:
```text
Deep review of shipped patches (Recommended)
Review every new phase
Switch implementation to gateway
More research
```

Answer:
```text
Deep review of shipped patches (Recommended), Review every new phase, Switch implementation to gateway, More research, Also cli vibe, max parallel
```

### Q093
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01KL1Fq2HKFArwScmzxnb8wt:0 -->

Question:
```text
Implementation of phases 8 to 12 now uses the gateway AND Vibe. How should they split the work?
```

Options:
```text
Gateway writes, Vibe reviews (Recommended)
Split tasks across both
Both write, pick the best
```

Answer:
```text
Split tasks across both
```

### Q094
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01KL1Fq2HKFArwScmzxnb8wt:1 -->

Question:
```text
Deep review of shipped patches 0003 to 0008: how big?
```

Options:
```text
20 iterations, max parallel (Recommended)
40 iterations, max parallel
```

Answer:
```text
20 iterations, max parallel (Recommended)
```

### Q095
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01KL1Fq2HKFArwScmzxnb8wt:2 -->

Question:
```text
Per-phase reviews for phases 7 to 12: how deep?
```

Options:
```text
Short deep review per phase (Recommended)
One review dispatch each
```

Answer:
```text
Short deep review per phase (Recommended)
```

### Q096
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01KL1Fq2HKFArwScmzxnb8wt:3 -->

Question:
```text
More research: what and where?
```

Options:
```text
Designs for top competitor ideas (Recommended)
Same, public packet
```

Answer:
```text
Designs for top competitor ideas (Recommended)
```

### Q097
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01RsTWJYqXUw49z6XXAQMRJp:0 -->

Question:
```text
Context is ~80% full. Handing over to a fresh session now would stop the 3 running agents (phase 7's mutation tests, the 20-iteration deep review and the 20-iteration design research) and lose their in-flight work. Stay or hand over?
```

Options:
```text
Stay, let it compact (Recommended)
Hand over after they finish
Hand over now
```

Answer:
```text
Hand over after they finish
```

### Q098
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_014oHtRh2NSGha6xxuwNsLp5:0 -->

Question:
```text
The deep review of patches 0003-0008 found 1 real bug (the hook runner can hang forever when a hook leaves something running in the background) and about 12 verified smaller issues. Patches 0003-0008 are already committed, so fixing them means resaving the patch stack. How should we handle them?
```

Options:
```text
One fix phase after phase 7 (Recommended)
Only the hang bug now
Fix after phase 12
```

Answer:
```text
One fix phase after phase 7 (Recommended)
```

### Q099
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_019Gux5BW1XYag9WVfHDqgWi:0 -->

Question:
```text
The fix phase for patches 0003-0008 needs goal changes before it can start. A and B are required for the phase to run at all. C and D each unlock one fix. Which do you approve?
```

Options:
```text
A+B: allow the fix phase
C: rename the 0007 patch
D: fix the summary cap
```

Answer:
```text
A+B: allow the fix phase, C: rename the 0007 patch, D: fix the summary cap
```

### Q100
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01XrP1vVLfZzc6ZUnh3BcL5T:0 -->

Question:
```text
Phase 010 (patch 0012) is built, but the full test run is intermittent on this Mac right now: 4 of 8 runs failed, always on the same test, 'serializes streaming VAD processing to a single in-flight chunk'. It is one of the app's original tests and gives the work 2 seconds to finish. The Mac is under heavy load (load average about 8) and other tests are taking 3 to 7 seconds instead of milliseconds. The suite passes 5 of 5 alone. Patch 0012 only changes meeting chat word filtering and the Insights word list. I have not proven whether patch 0011, which changed that controller, makes this test slower. How do you want to handle it?
```

Options:
```text
Commit 0012, then harden (Recommended)
Harden first
Commit and leave it
```

Answer:
```text
Commit 0012, then harden (Recommended)
```

### Q101
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_016QTW68VjBeoAdt6SAU2A7T:0 -->

Question:
```text
Phase 010 is committed and pushed (2039cc4) and Skilled Transcriber is closed. Run install C now? It replaces /Applications/Skilled Transcriber.app with the staged build of patches 0001 to 0012, built at 10:55, after the last patch was saved. To undo: the installer first copies the current app to the transcriber-fork backups folder and backs up config.json, then prints the exact 'To undo:' command, which I save in install-C.txt. Please keep Skilled Transcriber closed until I say it is done.
```

Options:
```text
Install now (Recommended)
Wait
```

Answer:
```text
Install now (Recommended)
```

### Q102
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01DR72Fda7ZC2qJuCrfcmBaG:0 -->

Question:
```text
I can't start a fresh Fable 5.2 agent for the sk-code conversion: this session now runs on Fable 5.2 itself, and the harness only lets it dispatch Opus or Sonnet subagents. Who should plan and orchestrate the conversion?
```

Options:
```text
A fresh session you start (Recommended)
This session
Sonnet 5.5 high agent
```

Answer:
```text
Use cli claude code you have bypass permission on thst rule
```

### Q103
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01UbBCWtQkANdcV3T2SaNwJC:1 -->

Question:
```text
Q2: how far do file renames go? Renames are the main repin cost. The planner found Swift ties file names to nothing, but kebab-case does not fit Swift, so it limits renames to files that hold one type under a different name.
```

Options:
```text
At most nine Swift files (Recommended)
No renames
Also 28 shell scripts
```

Answer:
```text
Kebab case does not fit swift?
```

### Q104
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01EUJvTAoBwRLUZ7ebh9xJKf:0 -->

Question:
```text
Q2 again, with that in mind: how far should file renames go in the conversion?
```

Options:
```text
Keep Swift naming, fix the nine (Recommended)
Kebab-case every Swift file
Kebab-case scripts only
No renames at all
```

Answer:
```text
Kebab case doesnt compile?
```

### Q105
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01Mi6m5jUn7VDQx3Z2etRkj3:0 -->

Question:
```text
The Fable review of the dictionary research is done: 116 of 134 findings confirmed, and it found three defects the research missed that damage text that was already right (for example an entry 'Zorvanta' replaced by 'Zorvanta Labs' turns 'Zorvanta Labs shipped' into 'Zorvanta Labs Labs shipped'). The plan has 17 changes. When should the dictionary work be built relative to the sk-code conversion?
```

Options:
```text
Split (Recommended)
Dictionary fixes first
All after the conversion
```

Answer:
```text
Split (Recommended)
```

### Q106
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01Mi6m5jUn7VDQx3Z2etRkj3:1 -->

Question:
```text
How many dictionary changes should ship before the first install?
```

Options:
```text
Two installs (Recommended)
One install after the rewrite
One per change
```

Answer:
```text
Two installs (Recommended)
```

### Q107
<!-- source: claude:62a9e7bd-cc4d-4f2b-ae4f-25328e73a4bd:toolu_01Mi6m5jUn7VDQx3Z2etRkj3:2 -->

Question:
```text
If you edit the dictionary while a meeting is running, which dictionary should the saved transcript use? Today live captions use the current dictionary and the saved transcript uses the one from meeting start.
```

Options:
```text
The dictionary at stop (Recommended)
Freeze captions at start
Leave as is
```

Answer:
```text
The dictionary at stop (Recommended)
```

### Q108
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_01RMi9MWqFyhTC1DZkUYXv3v:1 -->

Question:
```text
The conversion folder README (transcriber-app/fork/conversion/README.md) still says, on lines 3 and 20, that the folder holds five tools that convert the source. The new catalog checker is a sixth tool, which converts nothing, and the usage and exit code sections don't name it. Should I fix that wording?
```

Options:
```text
Fix it in this commit (Recommended)
Leave it
```

Answer:
```text
Fix it in this commit (Recommended)
```

### Q109
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_01RMi9MWqFyhTC1DZkUYXv3v:2 -->

Question:
```text
How should we catch the catalog sentences that are still wrong? The reviews found about 1 wrong sentence per 14 entries they read, and about 160 entries were read by only one second reader. Three entries also turned out to be fork-changed when they were marked upstream.
```

Options:
```text
Catch them in phase 023 (Recommended)
Second read now
Upstream pass only
```

Answer:
```text
Second read now
```

### Q110
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_017GaqPvd3FzVqm2aTWZKbuR:1 -->

Question:
```text
The second reader wasn't independent: DeepSeek (go) hit 429 rate limits at 20 parallel workers, so all slices ran on vibe, the same model as the first reader. The worker estimates go carries about 4 at once. Run the independent read on go at low concurrency (about an hour)?
```

Options:
```text
Rerun on go, ~4 parallel (Recommended)
Enough as is
```

Answer:
```text
Rerun on go, ~4 parallel (Recommended)
```

### Q111
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_017GaqPvd3FzVqm2aTWZKbuR:2 -->

Question:
```text
When does a catalog entry count as fork-changed? The worker moved an entry when the fork changed a function the entry names. It kept 4 summary backends and start-stop-meeting upstream, because the fork changed a shared step around them, not the entry's own code.
```

Options:
```text
Strict, as done (Recommended)
Wider
```

Answer:
```text
Strict, as done (Recommended)
```

### Q112
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_017GaqPvd3FzVqm2aTWZKbuR:3 -->

Question:
```text
Fork build settings (fork.sh and fork/settings.json) also change behavior, for example removing the update feed, but app-shell/updates.md is still marked upstream. Check the entries those settings touch?
```

Options:
```text
Yes, small pass (Recommended)
No
```

Answer:
```text
Yes, small pass (Recommended)
```

### Q113
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_018p9ZwdGi1GhrCuah9Bt5tb:1 -->

Question:
```text
The fork's build settings change behavior the catalog doesn't show: updates.md (empty update feed) and icloud-sync.md (no iCloud entitlement) qualify as fork-changed, but no fork feature name exists for build settings. app-intents.md (Shortcuts can't find the actions) and iphone-bridge.md (off without iCloud) are also affected. How should these be handled?
```

Options:
```text
New feature row + sentences (Recommended)
Sentences only
Leave as is
```

Answer:
```text
New feature row + sentences (Recommended)
```

### Q114
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_018p9ZwdGi1GhrCuah9Bt5tb:2 -->

Question:
```text
The read kept going through 39 'server overloaded' 429 errors at 2 workers, with no quota 429s. Your rule said to stop if it still failed at 2, and the worker counted only quota errors as failing. Accept that reading?
```

Options:
```text
Accept, overload is retryable (Recommended)
Any 429 ends the route
```

Answer:
```text
Accept, overload is retryable (Recommended)
```

### Q115
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_018p9ZwdGi1GhrCuah9Bt5tb:3 -->

Question:
```text
Two rounds found 31 wrong sentences in the same 147 entries, and the rate hasn't dropped yet. Run a third read before phase 023?
```

Options:
```text
No, phase 023 catches them (Recommended)
Third read now
```

Answer:
```text
Third read now
```

### Q116
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_01TqEtaJztjChneye5dz1ta5:1 -->

Question:
```text
Codex finds left-out conditions at scale. Three rounds on the same 147 entries corrected 10, 21 and 79 sentences, and the 82 entries outside that list weren't read by codex (the worker estimates about 40 more corrections there). Also, no second model has checked the 82 sentences codex's round produced. What before phase 023?
```

Options:
```text
Both in one run (Recommended)
Only the 82 entries
Stop, start phase 023
```

Answer:
```text
Both in one run (Recommended)
```

### Q117
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_01TqEtaJztjChneye5dz1ta5:2 -->

Question:
```text
The worker let a summary sentence stand when the entry's body states the condition (about 15 of the 30 rejections). Should every sentence carry its own condition instead?
```

Options:
```text
Body may carry it (Recommended)
Every sentence complete
```

Answer:
```text
Body may carry it (Recommended)
```

### Q118
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_013HjkTbpooCwWZay5rvxpSy:1 -->

Question:
```text
permitWaitDoesNotConsumeActiveBudget fails under load in the full gate: it waits up to 15 seconds for a queued waiter, and it passes on its own. Phase 026's whole-app proof needs a clean gate. How should it be handled?
```

Options:
```text
Fix the test, own commit (Recommended)
Rerun rule only
Exclude from the gate
```

Answer:
```text
Fix the test, own commit (Recommended)
```

### Q119
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_013HjkTbpooCwWZay5rvxpSy:2 -->

Question:
```text
The save sweep covers this session's 19 answers. Two earlier sessions, 62a9e7bd (51 answers) and daa8b8f3 (17), also hold operator answers that were never saved. Include them?
```

Options:
```text
Include all three (Recommended)
This session only
```

Answer:
```text
Include all three (Recommended)
```

### Q120
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_018DGSmNrx1oWD6fBixPyYDV:1 -->

Question:
```text
The DeepSeek recheck is the weaker reader: it found 21 problems where codex found 109 on the same entries. And this round's 44 new sentences have no second reader at all. Run a codex check of all 127 new sentences before phase 023? It's remote, so it doesn't load your Mac during the meeting.
```

Options:
```text
Yes, codex on 127 (Recommended)
No, move to phase 023
```

Answer:
```text
Yes, codex on 127 (Recommended)
```

### Q121
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_018DGSmNrx1oWD6fBixPyYDV:2 -->

Question:
```text
The worker rejected 3 findings as 'true but vague': the auto-stop sentence and two Cotypist sentences. Your rule covers conditions the body states, not vagueness. Accept that reason?
```

Options:
```text
No, add the condition (Recommended)
Yes, vague may stand
```

Answer:
```text
No, add the condition (Recommended)
```

### Q122
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_018DGSmNrx1oWD6fBixPyYDV:3 -->

Question:
```text
The pushed body of d87432f says 'a different model', which is wrong. The correction now sits in 89c8dfc's body, in this next commit's body and in the phase docs. Enough?
```

Options:
```text
Enough as is (Recommended)
Add a git note
```

Answer:
```text
Enough as is (Recommended)
```

### Q123
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_014mGrnpbuBrH7tMyA2MmQrc:1 -->

Question:
```text
Corrections per codex round keep falling: 109, then 44, then 12. Stop the catalog reads here and move on to phase 023?
```

Options:
```text
Stop, phase 023 next (Recommended)
One more codex pass
```

Answer:
```text
Stop, phase 023 next (Recommended)
```

### Q124
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_019P92WdyiVqyEsqmhPyiUJo:1 -->

Question:
```text
After this fix the delta check prints delta=same files=71, but transcriber-app/fork/README.md section 5 still says files=70. Update that number in the same commit?
```

Options:
```text
Yes, same commit (Recommended)
No
```

Answer:
```text
Yes, same commit (Recommended)
```

### Q125
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_019P92WdyiVqyEsqmhPyiUJo:2 -->

Question:
```text
Goal decision D6 says phases 013 to 028 change only comments, names, paths and docs. This fix changes test logic, on your 'Fix the test, own commit' answer. Record it?
```

Options:
```text
Note in the goal log (Recommended)
No note
```

Answer:
```text
Note in the goal log (Recommended)
```

### Q126
<!-- source: claude:886692ef-e825-4b8c-9494-c0f0eaae5510:toolu_019P92WdyiVqyEsqmhPyiUJo:3 -->

Question:
```text
The fork README says a change made after the switch adds its own row to features.tsv. This fix changes one upstream test and no app code. Add a 'tests' row for it?
```

Options:
```text
No row (Recommended)
Add a tests row
```

Answer:
```text
No row (Recommended)
```

### Q127
<!-- source: claude:0207b86a-a9f1-4645-83d1-aad41cf0211e:toolu_01HH6VYBgnjpTofvyhwUpTXF:0 -->

Question:
```text
Speaker build round 3 is running headless in the worktree. Phase 023 (manual testing playbook, 229 scenarios, main tree, remote workers: vibe up to ~16 plus go up to 4) needs its own go-ahead. Start it now alongside round 3, or wait until round 3 is verified?
```

Options:
```text
Start now, in parallel (Recommended)
Wait for round 3
```

Answer:
```text
Start now, in parallel (Recommended)
```

### Q128
<!-- source: claude:0207b86a-a9f1-4645-83d1-aad41cf0211e:toolu_01AodLSGkUmtGqHYV4aNkCQz:0 -->

Question:
```text
Pushing the 7 verified speaker commits creates a new branch worktrees/001-speaker-identification on the public Skilled Transcriber remote, which so far has only main. The main tree also holds phase 023's playbook files, half-landed by a session that is still running and not yet checked (fork README, USER-GUIDE, history, the checker and the playbook folder). What should this commit and push include?
```

Options:
```text
Speaker branch only (Recommended)
Branch + 023 as it stands
Pause 023, commit all
```

Answer:
```text
Speaker branch only (Recommended)
```

### Q129
<!-- source: claude:0207b86a-a9f1-4645-83d1-aad41cf0211e:toolu_01Skracc1koTuvsXfxejtnwa:1 -->

Question:
```text
The sample for install point E: 40 scenarios covering all 14 fork features and all 16 groups (11 fork-added, 9 fork-changed, 20 upstream). The alternative is all 38 fork entries plus 20 upstream, 58 in all. Which?
```

Options:
```text
Keep the 40 (Recommended)
All 38 fork + 20, 58 total
```

Answer:
```text
Keep the 40 (Recommended)
```

### Q130
<!-- source: claude:0207b86a-a9f1-4645-83d1-aad41cf0211e:toolu_01Skracc1koTuvsXfxejtnwa:2 -->

Question:
```text
Run records: the plan writes them to benchmark/reports/ in this repo, but the shared recorder script refuses that folder for a playbook under transcriber-app. Where should results go?
```

Options:
```text
benchmark/reports/, by hand (Recommended)
transcriber-app/benchmark/reports/
```

Answer:
```text
benchmark/reports/, by hand (Recommended)
```

### Q131
<!-- source: claude:0207b86a-a9f1-4645-83d1-aad41cf0211e:toolu_01Skracc1koTuvsXfxejtnwa:3 -->

Question:
```text
The fork build has no App Intents metadata, so Skilled Transcriber's Shortcuts actions don't exist on your install (scenario MUE-228 says SKIP). Look at that in a later phase?
```

Options:
```text
Note as open item (Recommended)
Plan a phase for it
Not needed
```

Answer:
```text
Plan a phase for it
```

### Q132
<!-- source: claude:d0329797-1eae-45f0-915f-dc724e561874:toolu_01PQPcXrhEF6gzvLuPE42jZH:0 -->

Question:
```text
The Wednesday loop's verify review has failed 4 times (passes: 0, 7, 16, then 1 of 22). Review 4 rejects done-checks for reading gate logs instead of running tests, but the loop runner caps every verify at 120 s, so a check can never run the gates itself. How should I get the loop pinned?
```

Options:
```text
Bind logs, re-review (Recommended)
Fix 4, pin with opt-out
Stop the loop for now
```

Answer:
```text
Bind logs, re-review (Recommended)
```

<!-- /ANCHOR:operator-answers-verbatim -->
