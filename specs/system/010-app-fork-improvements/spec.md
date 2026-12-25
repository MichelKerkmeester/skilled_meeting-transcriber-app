---
title: "Feature Specification: Skilled Transcriber app fork improvements"
description: "Phase parent for the Skilled Transcriber app improvements from the app research, each group shipped as one fork patch in transcriber-app/fork/patches/."
trigger_phrases:
  - "app fork improvements phase parent spec"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements"
    last_updated_at: "2026-12-06T19:00:00Z"
    last_updated_by: "template-author"
    recent_action: "Added the catalog, playbook and conversation phases and four worker routes to phases 013 to 026"
    next_safe_action: "Operator go-ahead, then phase 013 starts"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "template-session"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: phase-parent-spec | v2.3 -->

<!-- SPECKIT_LEVEL: 2 -->

# Feature Specification: Skilled Transcriber app fork improvements

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Draft |
| **Created** | 2026-12-05 |
| **Branch** | `main` |
| **Parent Spec** | None. This is a top-level packet in the `system` track |
| **Parent Packet** | system/010-app-fork-improvements |
| **Predecessor** | 009-app-improvement-research |
| **Successor** | None |
| **Handoff Criteria** | Each child hands over when its patch is saved and applied, its gate filter passes and `bash scripts/fork.sh build` prints its `ok` line. Its commit is pushed on the operator's go-ahead for that phase |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The app research in packet 009 ranked 15 improvements to the Skilled Transcriber macOS app and named three more: speaker labeling, words split mid-transcript and meeting chat's hidden excerpt cap with English-only stop words. None is in the fork today. The fork carries two patches, `0001-auto-record-detected-meetings.patch` and `0002-drop-link-to-removed-agent-skill.patch`, and its only test gate is `swift test --filter AppConfigTests`. The research also states that several of its anchors were never re-read against the source, so a patch written straight from it could fix a bug that is not there.

### Purpose
Each item is planned as part of a fork patch with its own tests, its own rollback and a check the operator can see in the installed app, after each research claim has been read against the pinned source. The operator dropped two parts on 2026-12-05: Amazon Chime detection, which was item 9, and the excerpt cap half of the meeting chat item. 17 of the 18 items remain in ten patches. On the same day the operator added an eleventh phase from the competitor research: the personal dictionary in meeting transcripts and live captions, with a Whisper vocabulary prompt. Later that day the operator added a twelfth phase, an upgrade of the Dictionary screen: sorting, search, filters, tags, a word count and a bulk delete.

On 2026-12-06 the operator added a second block of work: convert all code of the forked app to the sk-code conventions, with its comment style, structure, file names, a README in every code folder and an architecture document, without changing the forked logic. The operator accepted that this makes an upstream update harder and slower. The same day the operator answered the eight questions of the first plan. Two answers changed it. The tree under `transcriber-app/` becomes the source of the fork, so the conversion is no longer carried as patches. Every Swift file is renamed to kebab-case. Fourteen phases, 013 to 026, plan the work as commits on `main`, each proven to change no logic. Section CODE CONVENTION CONVERSION below holds the design.

> **Phase-parent note:** This spec.md is the ONLY authored document at the parent level. All detailed planning, task breakdowns, checklists and decisions live in the child phase folders listed in the Phase Documentation Map below.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Twelve child phases, one fork patch each, numbered `0003` to `0014` in `transcriber-app/fork/patches/`
- 17 of the 18 items: the 15 ranked ideas without item 9, speaker labeling, words split mid-transcript and the stop-word half of the meeting chat item
- Meeting vocabulary, added by the operator on 2026-12-05: ideas 1 and 4 of `specs/system/014-competitor-research/research/research.md`, built as phase 011
- The Dictionary screen upgrade, added by the operator on 2026-12-05 and built as phase 012. It gives a dictionary entry two optional fields, `added_at` and `tags`, by the operator's amendment of goal decision D2. No other part of the operator's settings changes
- A test filter per phase, added to the gate in `scripts/fork.sh`, which phase 001 turns from one filter into a list
- A patch row per phase in `transcriber-app/fork/README.md`
- Four install points, each with dated backups and the checks of its phases
- A commit and push at the end of every phase, on the operator's go-ahead for that phase
- A record of every research claim the source does not confirm
- Fourteen more child phases, 013 to 026, for the code convention conversion of everything under `transcriber-app/`: Swift sources and tests, the CLI and the build scripts. They save no patch. Each lands as one or two commits on `main`
- The switch of the fork model in phase 014: `transcriber-app/` becomes the source, the patch files are deleted and stay in git history and `scripts/fork.sh` changes where that model forces it
- A kebab-case name for every Swift file but `main.swift` and `Package.swift`, with a rename map
- A conventions file and the conversion tools in the fork layer, `transcriber-app/fork/code-conventions.md` and `transcriber-app/fork/conversion/`
- A new `fork.sh repin` that takes an upstream release by three-way merge, and a drill of it against upstream `main`
- A feature catalog and a manual testing playbook for the whole app under `transcriber-app/`, and conversation scenarios for the meeting agent skill in the root playbook, in phases 022 to 024
- A fifth install point, E, after phase 026, where the operator runs a sample of 40 app scenarios and 6 conversations by hand

### Out of Scope
- Upstream issues or pull requests - the research recommends filing several, and that is a separate step the operator decides
- A repin to a newer upstream tag - the pin stays at `v0.8.6`
- A new `fork.sh` command, for authoring patches or for running the test list - the procedure below uses plain git and the `gate` function. The operator confirmed on 2026-12-05 that this packet adds no `fork.sh test` command
- Speaker renaming, owner recognition and speaker names in notes - upstream #638 and PRs #642, #644 and #648 own them
- Amazon Chime detection and the excerpt cap disclosure in meeting chat - dropped by the operator on 2026-12-05
- Any change to meeting content, the database or the operator's settings during planning
- In the conversion: any logic change, any API change, any renamed identifier, any moved declaration and any split file
- In the conversion: the repo's own `scripts/` folder as a conversion target, by the operator's answer of 2026-12-06. `scripts/fork.sh` changes only in its `TEST_FILTERS` list and where the source-tree model forces it, which the operator put in scope
- In the conversion: the content of vendored and generated files, YAML workflows and config files, by the operator's answer to question Q8. Their Swift files are renamed with the rest
- In the conversion: taking an upstream release. The base stays at `v0.8.6`

### Files to Change
This table is the audit trail across all phases. Each child's `plan.md` and `tasks.md` carry the line ranges. `$S` is `transcriber-app/native/TranscriberNative/Sources` and `$T` is `transcriber-app/native/TranscriberNative/Tests/TranscriberTests`.

| File Path | Change Type | Phase | Description |
|-----------|-------------|-------|-------------|
| `$S/TranscriberApp/MeetingHookRunner.swift` | Modify | 001-hook-runner-status-log-payload | Lines 4-14 payload and protocol, 66-78 dispatch, 128-133 and 158-173 exit status, 214-232 log rotation |
| `$S/TranscriberApp/TranscriberController.swift` | Modify | 001-hook-runner-status-log-payload | Lines 8779-8783 and 10058-10062 pass the meeting details to the dispatcher |
| `$T/MeetingHookRunnerTests.swift` | Modify | 001-hook-runner-status-log-payload | New tests for exit status, signal reason, rotation and payload fields |
| `$T/MeetingHookIntegrationTests.swift` | Modify | 001-hook-runner-status-log-payload | Update the dispatcher test double to the new signature |
| `scripts/fork.sh` | Modify | 001-hook-runner-status-log-payload | Lines 103-108, a `TEST_FILTERS` array and a `run_tests` that joins it |
| `transcriber-app/fork/README.md` | Modify | 001-hook-runner-status-log-payload | Lines 33-36, 59 and 67, patch row, patch count and gate wording |
| `$S/TranscriberCore/CustomWordMatcher.swift` | Modify | 002-dictionary-threshold-import-diagnostics | Lines 44-46, a public `thresholdRange` the clamp uses |
| `$S/TranscriberApp/DictionaryView.swift` | Modify | 002-dictionary-threshold-import-diagnostics | Line 518 bounds and lines 589-593 end label |
| `$S/TranscriberCore/CustomWordDictionary.swift` | Modify | 002-dictionary-threshold-import-diagnostics | Lines 25-45, specific error cases and an adjusted-threshold count |
| `$S/TranscriberApp/DictionaryFileOperations.swift` | Modify | 002-dictionary-threshold-import-diagnostics | Lines 11-37, import result carries the count and the message reports it |
| `$T/CustomWordDictionaryTests.swift` | Modify | 002-dictionary-threshold-import-diagnostics | Tests for each error case and the count |
| `$T/CustomWordMatcherTests.swift` | Modify | 002-dictionary-threshold-import-diagnostics | Test that the range is 0.70 to 0.95 |
| `$T/DictionaryFileOperationsTests.swift` | Modify | 002-dictionary-threshold-import-diagnostics | Test for the import message and the changed `read` closure type |
| `scripts/fork.sh` | Modify | 002-dictionary-threshold-import-diagnostics | Three suites added to the test filter list |
| `transcriber-app/fork/README.md` | Modify | 002-dictionary-threshold-import-diagnostics | Patch row and patch count |
| `$S/TranscriberCore/GlobalSearchIndex.swift` | Modify | 003-global-search-terms-cli-search | Lines 46-53 read-only open that installs no schema, 215 and 260 schema install skipped when read-only, 285 match expression. The `historyIDs` bind at 226 stays a literal phrase |
| `$S/TranscriberCore/GlobalSearchService.swift` | Modify | 003-global-search-terms-cli-search | Lines 112-117 title tier by all terms. No read-only switch and no excerpt change |
| `$S/TranscriberCLI/TranscriberCLI.swift` | Modify | 003-global-search-terms-cli-search | New spec row after the `meetings get` row at line 412, line 463 subcommand list, new `MeetingsSearchCommand` after line 502 |
| `$T/GlobalSearchTests.swift` | Modify | 003-global-search-terms-cli-search | Tests for terms, quoted phrase and escaping |
| `$T/TranscriberCLITests.swift` | Modify | 003-global-search-terms-cli-search | Tests for the command, the spec row and the read-only open |
| `$T/ForkQueryPlanTests.swift` | Create | 003-global-search-terms-cli-search | Query plan guard for the folder list. A new file, because `DictationStoreTests.swift` is in upstream PR #648 |
| `references/cli-capabilities.md` | Modify | 003-global-search-terms-cli-search | Document `meetings search` |
| `scripts/fork.sh` | Modify | 003-global-search-terms-cli-search | Four suites added to the test filter list |
| `transcriber-app/fork/README.md` | Modify | 003-global-search-terms-cli-search | Patch row and patch count |
| `$S/TranscriberCore/CustomMeetingTemplateCodec.swift` | Create | 004-template-transfer-snapshot-fallback | Codec with `decode`, `encode` and `merge`, shaped like `CustomWordDictionaryCodec` |
| `$S/TranscriberApp/MeetingTemplateFileOperations.swift` | Create | 004-template-transfer-snapshot-fallback | `TranscriberController` extension with `importTemplates(from:)` and `exportTemplates(to:)` |
| `$S/TranscriberApp/MeetingTemplatesManagerView.swift` | Modify | 004-template-transfer-snapshot-fallback | Lines 63-80, two buttons, two file panels and a message alert |
| `$S/TranscriberCore/MeetingTemplates.swift` | Modify | 004-template-transfer-snapshot-fallback | Lines 368-389, keep a stored prompt when the name is missing |
| `$T/CustomMeetingTemplateCodecTests.swift` | Create | 004-template-transfer-snapshot-fallback | Round trip, config shape, merge counts and bad input |
| `$T/MeetingTemplateFileOperationsTests.swift` | Create | 004-template-transfer-snapshot-fallback | Import and export messages through the controller |
| `$T/MeetingTemplatesDefaultFallbackTests.swift` | Modify | 004-template-transfer-snapshot-fallback | Test for a stored prompt without a name |
| `scripts/fork.sh` | Modify | 004-template-transfer-snapshot-fallback | Three suites added to the test filter list |
| `transcriber-app/fork/README.md` | Modify | 004-template-transfer-snapshot-fallback | Patch row and patch count |
| `$S/TranscriberApp/ScheduledMeetingNotificationPolicy.swift` | Modify | 005-chime-detection-calendar-window | Lines 21-22 new constant, 55-71 grace parameter, 83-91 end-date bound |
| `$S/TranscriberApp/TranscriberController.swift` | Modify | 005-chime-detection-calendar-window | Lines 4876-4880 and 4897-4899 pass the auto-record window |
| `$T/MeetingNotificationControllerTests.swift` | Modify | 005-chime-detection-calendar-window | Tests for the late window, the end bound and the unchanged prompt window |
| `scripts/fork.sh` | Modify | 005-chime-detection-calendar-window | Three suites added to the test filter list. `MeetingCandidateResolverTests` stays as a guard that detection is left alone |
| `transcriber-app/fork/README.md` | Modify | 005-chime-detection-calendar-window | Patch row and patch count |
| `$S/TranscriberApp/Models.swift` | Modify | 006-summary-language-length-guard | Lines 2386, 2583 and 2865, two properties, two coding keys, two decode lines |
| `$S/TranscriberApp/MeetingSummaryClient.swift` | Modify | 006-summary-language-length-guard | Lines 230-262, apply the language sentence and the cap once in `summarize` |
| `$T/MeetingSummaryClientTests.swift` | Modify | 006-summary-language-length-guard | Tests for the sentence, the cap and unchanged defaults |
| `$T/ModelsTests.swift` | Modify | 006-summary-language-length-guard | `AppConfigTests` defaults and round trip for both keys |
| `scripts/fork.sh` | Modify | 006-summary-language-length-guard | `MeetingSummaryClientTests` added to the test filter list |
| `transcriber-app/fork/README.md` | Modify | 006-summary-language-length-guard | Patch row, patch count and the two config keys |
| `$S/TranscriberApp/MeetingMarkdownAutoExporter.swift` | Modify | 007-auto-export-overwrite-log-rotation | Lines 54-103 index read and write, 107-134 and 155-180 replace rule, 247-267 log rotation |
| `$T/MeetingMarkdownAutoExporterTests.swift` | Modify | 007-auto-export-overwrite-log-rotation | Tests for replace, no cross-meeting overwrite, moved file, bad index and rotation. The upstream tests `collisionAppendsSuffix` and `concurrentExportsReserveDistinctDestinations` are rewritten on purpose |
| `scripts/fork.sh` | Modify | 007-auto-export-overwrite-log-rotation | `MeetingMarkdownAutoExporterTests` added to the test filter list |
| `transcriber-app/fork/README.md` | Modify | 007-auto-export-overwrite-log-rotation | Patch row and patch count |
| `$S/TranscriberApp/MeetingSession.swift` | Modify | 008-speaker-labels-diarization-signal | Lines 934-940, catch the error, log it and record it. One hunk |
| `$S/TranscriberApp/SystemDiarizationFailureLog.swift` | Create | 008-speaker-labels-diarization-signal | An extension of `MeetingSessionDiagnostics` that appends the failure reason to `meeting-diarization-failures.log`, with no diagnostics flag. `MeetingSessionDiagnostics.swift` itself gets no hunk |
| `$T/MeetingSessionDiagnosticsTests.swift` | Modify | 008-speaker-labels-diarization-signal | Three tests of the failure log, added to the existing suite |
| `scripts/fork.sh` | Modify | 008-speaker-labels-diarization-signal | Two suites added to the test filter list |
| `transcriber-app/fork/README.md` | Modify | 008-speaker-labels-diarization-signal | Patch row and patch count |
| `$S/TranscriberApp/StreamingVadController.swift` | Modify | 009-chunk-rotation-word-splits | Lines 17-25 state, 32-60 hard limit value, 139-153 deferred cut, 196-218 speech tracking and cut at speech end |
| `$T/StreamingVadControllerTests.swift` | Modify | 009-chunk-rotation-word-splits | Tests for the deferred cut, the hard limit, the silent case and speech tracking |
| `scripts/fork.sh` | Modify | 009-chunk-rotation-word-splits | `StreamingVadControllerTests` added to the test filter list |
| `transcriber-app/fork/README.md` | Modify | 009-chunk-rotation-word-splits | Patch row and patch count |
| `$S/TranscriberCore/MeetingChatRetrieval.swift` | Modify | 010-meeting-chat-cap-stop-words | Lines 32-34 become two static functions, stop words by language. No other hunk |
| `$S/TranscriberCore/InsightsWordAnalyzer.swift` | Modify | 010-meeting-chat-cap-stop-words | Lines 5-13, a Dutch stop-word list in the table |
| `$T/MeetingChatRetrievalTests.swift` | Modify | 010-meeting-chat-cap-stop-words | Tests for byte-identical English tokens and stop words by language |
| `$T/InsightsTests.swift` | Modify | 010-meeting-chat-cap-stop-words | Test that Dutch function words are left out of word frequencies |
| `scripts/fork.sh` | Modify | 010-meeting-chat-cap-stop-words | Three suites added to the test filter list |
| `transcriber-app/fork/README.md` | Modify | 010-meeting-chat-cap-stop-words | Patch row and patch count |
| `$S/TranscriberApp/MeetingVocabulary.swift` | Create | 011-meeting-custom-words | The line-wise dictionary replacement, the live caption line, the Whisper hint terms and their token budget |
| `$S/TranscriberApp/MeetingSession.swift` | Modify | 011-meeting-custom-words | Lines 1025-1031, the formatted transcript of a live meeting passes through the replacement. One hunk |
| `$S/TranscriberApp/TranscriberController.swift` | Modify | 011-meeting-custom-words | Lines 7149 and 9000 set the hint terms, line 7193 replaces after re-transcription, line 9072 builds the live caption line |
| `$S/TranscriberApp/AudioFileImportController.swift` | Modify | 011-meeting-custom-words | Line 171 sets the hint terms, lines 215-217 replace after import |
| `$S/TranscriberApp/TranscriptionRuntime.swift` | Modify | 011-meeting-custom-words | Lines 478-483 hint state, lines 1568 and 1640 bind the hint around the two meeting routes. No signature changes |
| `$S/TranscriberApp/WhisperCppBackend.swift` | Modify | 011-meeting-custom-words | Line 131, the decode options take the prompt tokens when a hint is bound |
| `$T/MeetingVocabularyTests.swift` | Create | 011-meeting-custom-words | Eleven tests for replacement, labels, live line, hint terms, budget and the meeting-only binding |
| `scripts/fork.sh` | Modify | 011-meeting-custom-words | Three suites added to the test filter list. `TranscriptReconcilerTests` and `MeetingRecordingTranscriberTests` guard that stitching is left alone |
| `transcriber-app/fork/README.md` | Modify | 011-meeting-custom-words | Patch row with the MIT attribution for the ported prompt budget. Patch count raised |
| `$S/TranscriberCore/CustomWordMatcher.swift` | Modify | 012-dictionary-ui-sort-filter-tags | Lines 5-31, the entry type gains the optional fields `addedAt` and `tags`, a lenient decode and an own encoder. The matcher gets no hunk |
| `$S/TranscriberCore/CustomWordMetadata.swift` | Create | 012-dictionary-ui-sort-filter-tags | Tag normalization, the date format and the stamp |
| `$S/TranscriberCore/CustomWordDictionary.swift` | Modify | 012-dictionary-ui-sort-filter-tags | Lines 121-212, the import merge and the export shape carry date and tags |
| `$S/TranscriberApp/DictionaryBrowser.swift` | Create | 012-dictionary-ui-sort-filter-tags | Sort, search, filters, labels, selection and the tag and delete edits as pure functions |
| `$S/TranscriberApp/DictionaryBrowserViews.swift` | Create | 012-dictionary-ui-sort-filter-tags | The session state object, three controller functions and five views |
| `$S/TranscriberApp/DictionaryView.swift` | Modify | 012-dictionary-ui-sort-filter-tags | Six hunks: state, confirmation, list, header, add row and word row |
| `$S/TranscriberApp/TranscriberController.swift` | Modify | 012-dictionary-ui-sort-filter-tags | Line 5289, an accepted suggestion gets its added date. One changed line |
| `$T/CustomWordMetadataTests.swift` | Create | 012-dictionary-ui-sort-filter-tags | Twelve tests for decode, encode, export, import, the matcher guard and the stamp |
| `$T/DictionaryBrowserTests.swift` | Create | 012-dictionary-ui-sort-filter-tags | Twelve tests for sort, search, filters, labels, selection, tag edits and the controller functions |
| `references/cli-capabilities.md` | Modify | 012-dictionary-ui-sort-filter-tags | One sentence on the two optional fields in a dictionary file |
| `references/templates-and-vocabulary.md` | Modify | 012-dictionary-ui-sort-filter-tags | One sentence that an entry may carry `added_at` and `tags` |
| `scripts/fork.sh` | Modify | 012-dictionary-ui-sort-filter-tags | Two suites added to the test filter list |
| `transcriber-app/fork/README.md` | Modify | 012-dictionary-ui-sort-filter-tags | Patch row, which says that upstream drops the two fields. Patch count raised |
| `transcriber-app/fork/code-conventions.md` | Create | 013-code-conventions | The Swift, shell, Python and C form of each sk-code rule that applies, with the kebab rule |
| `transcriber-app/fork/conversion/` (five tools, `exclusions.txt`, one test file, README) | Create | 013-code-conventions | `logic_diff.py`, `convention_check.py`, `apply_mechanical.py`, `plan_slices.py` and `kebab_names.py` |
| `scripts/fork.sh` | Modify | 013-code-conventions | Up to four suites that read source files added to the test filter list |
| `scripts/fork.sh` | Modify | 014-fork-model-switch | Header text, `cmd_repin` refuses, `swap_tree` removed, `cmd_status` wording, two marker messages, two comments, usage |
| `transcriber-app/fork/UPSTREAM.json` | Modify | 014-fork-model-switch | Keys `model`, `source_since`, `last_generated_commit` and `patches_last_commit` added |
| `transcriber-app/fork/patches/` | Delete | 014-fork-model-switch | Every patch file, after the last proof that reads them. The content stays in git history |
| `transcriber-app/fork/markers.json`, `transcriber-app/fork/features.tsv` | Modify and create | 014-fork-model-switch | Marker keys become feature names with the literals unchanged, and the fork features get a list |
| `transcriber-app/fork/conversion/fork-delta.txt`, `renames.json` | Create | 014-fork-model-switch | The code files whose logic differs from the upstream base, and an empty rename map |
| `transcriber-app/fork/README.md`, `references/system-map.md` | Modify | 014-fork-model-switch | The source-tree model, the fork features as a table, the hand procedure for an upstream release |
| 710 Swift files under `transcriber-app/native` and `transcriber-app/scripts` | Rename | 015-file-names | Kebab-case names, content identical, one commit |
| `Package.swift`, 13 Swift files, 8 scripts, 2 workflows, 14 documents, `renames.json`, `exclusions.txt` | Modify | 015-file-names | 262 references to a file by name, in a second commit |
| `$S/TranscriberCore`, `$S/TranscriberCLI`, the small targets, `transcriber-app/native/AIElementsSwift` and `transcriber-app/scripts` (170 files) | Modify | 016-core-cli-scripts | Header, section labels and comment rules |
| `$S/TranscriberApp/[a-l]*.swift` (148 files) | Modify | 017-app-sources-a-l | Header, section labels and comment rules |
| `$S/TranscriberApp/m*.swift` (106 files) | Modify | 018-app-sources-m | Header, section labels and comment rules |
| `$S/TranscriberApp/[n-z]*.swift` and the app shell (108 files) | Modify | 019-app-sources-n-w | Header, section labels and comment rules |
| `$T/*.swift` and the other test targets (247 files) | Modify | 020-test-sources | Header and comment rules in the light form, no section labels |
| 815 tracked files under `transcriber-app/native` | Move | 028-native-folder-names | Into 36 kebab-case folders, content identical, one commit. From this phase on `$S` is `transcriber-app/native/sources` and `$T` is `transcriber-app/native/tests/transcriber-tests` |
| Two `Package.swift` files, `project.yml`, 6 test files, 3 app sources, 18 scripts, 17 documents, `.gitignore`, `scripts/fork.sh`, `renames.json`, `fork-delta.txt`, `exclusions.txt`, `kebab_names.py` with its test | Modify | 028-native-folder-names | Every native path, `path:` for every target, 857 map entries and 69 delta lines, in a second commit |
| `README.md` in 19 code folders under `transcriber-app/`, `transcriber-app/ARCHITECTURE.md` | Create | 021-readmes-architecture | Code-folder READMEs in the sk-doc shape and the eight fixed sections for the whole app |
| `transcriber-app/native/TranscriberNative/Package.swift`, `transcriber-app/native/AIElementsSwift/Package.swift` | Modify | 021-readmes-architecture | `exclude` entries for the new READMEs |
| `transcriber-app/feature-catalog/` (root file, 16 category folders, 229 entries) | Create | 022-feature-catalog | One entry per feature of the app in the sk-doc shape, each with a `line N: <symbol>` anchor and an origin mark that names the fork feature |
| `transcriber-app/fork/conversion/check_catalog_anchors.py`, `check_playbook_scenarios.py` and their tests | Create | 022 and 023 | The file and line check of the catalog and the coverage and safety check of the playbook |
| `transcriber-app/manual-testing-playbook/` (root file, 16 category folders, about 175 scenarios) | Create | 023-manual-testing-playbook | One scenario per catalog entry with needs, preconditions, steps, expected result and a fail sentence |
| `manual-testing-playbook/conversations/` (12 scenarios), `manual-testing-playbook/manual-testing-playbook.md`, `feature-catalog/` | Create and modify | 024-conversation-scenarios | Scripted conversations with the meeting agent in the skill's own playbook, linked to the skill's catalog |
| `transcriber-app/fork/conversion/upstream_merge.py`, `test_upstream_merge.py` | Create | 025-upstream-update | Three-way merge of upstream's changes through the rename map |
| `scripts/fork.sh` | Modify | 025-upstream-update | New `cmd_repin`, `swap_tree` back, one `cmd_status` line |
| `scripts/fork.sh` | Modify | 029-app-intents-build | `cmd_build` uses the xcodebuild path with DerivedData in the fork cache, a new `verify_shortcuts` called from `verify_app`, the `ok` line names `Shortcuts metadata` and the comment about the SwiftPM path is replaced |
| `transcriber-app/fork/README.md`, `transcriber-app/ARCHITECTURE.md`, the playbook entry MUE-228 and the catalog entry `app-shell/app-intents.md` | Modify | 029-app-intents-build | The statements that the fork build ships without Shortcuts metadata, and one row for the phase. ADR-010 is superseded by ADR-012 |
| `transcriber-app/fork/README.md`, `USER-GUIDE.md` | Modify | 025 and 026 | The update procedure and its measured cost |
| `references/history-and-open-items.md` | Modify | 013 to 026 | One dated timeline line per phase |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:phase-map -->
## PHASE DOCUMENTATION MAP

> This spec uses phased decomposition. Each phase is an independently executable child spec folder. All implementation details (plan, tasks, checklist, decisions, continuity) live inside the phase children.

| Phase | Folder | Focus | Status |
|-------|--------|-------|--------|
| 1 | 001-hook-runner-status-log-payload/ | Hook exit status read without a shared variable, hook log rotation and a richer hook payload | Done, 9d2a4aa |
| 2 | 002-dictionary-threshold-import-diagnostics/ | One threshold range for the slider and the model, plus import errors that name the cause | Done, 676216e |
| 3 | 003-global-search-terms-cli-search/ | Term search in the global index, a read-only `transcriber-cli meetings search` and a query plan guard for the folder list | Done, 894d601 |
| 4 | 004-template-transfer-snapshot-fallback/ | Export and import of custom templates, and a stored template prompt that survives a missing name | Done, c19495c |
| 5 | 005-chime-detection-calendar-window/ | Calendar auto-record that still starts when the app opens late. Amazon Chime detection was dropped by the operator | Done, a475be8 |
| 6 | 006-summary-language-length-guard/ | A config key for the language of meeting notes and an optional cap on the transcript sent to the summary model | Done, 99562c2 |
| 7 | 007-auto-export-overwrite-log-rotation/ | A second export of the same meeting replaces its file, which is a deliberate divergence from upstream. The export log rotates | Done, 163ddd5 |
| 8 | 008-speaker-labels-diarization-signal/ | A recorded reason when speaker labeling of the other side fails, in a log the app always writes, with the label rules left as upstream ships them | Done, b354c05 |
| 9 | 009-chunk-rotation-word-splits/ | A forced audio chunk cut that waits for the end of speech, so words are not cut in half | Done, 8888d38, ac95720 |
| 10 | 010-meeting-chat-cap-stop-words/ | Stop words for the language of a chat question, with English left exactly as it is. The excerpt cap half was dropped by the operator | Done, 2039cc4 |
| 11 | 011-meeting-custom-words/ | The personal dictionary applied to the meeting transcript and the live captions after all stitching, plus a Whisper vocabulary prompt of at most 32 tokens. Parakeet boosting is recorded and not built | Done, f94d2ac |
| 12 | 012-dictionary-ui-sort-filter-tags/ | A Dictionary screen that sorts, searches, filters, tags and bulk deletes, with an optional added date and tags on each entry. Matching is unchanged | Done, dce2325 |
| 13 | 013-code-conventions/ | The Swift form of the sk-code rules with the kebab rule, five tools with tests, the baselines, a pilot of ten files and a merge spike. The app tree does not change | Done, 5b973c9, c5f9dd3 |
| 14 | 014-fork-model-switch/ | The tree becomes the source of the fork. `fork.sh repin` refuses, the patches become a record and the fork's logic delta goes on file | Done, 7170b88 |
| 15 | 015-file-names/ | 710 Swift files renamed to kebab-case with `git mv` in a rename-only commit, 262 references updated in a second commit, with a rename map | Done, 37f1289, 737fbfe |
| 16 | 016-core-cli-scripts/ | Conventions applied to the core library, the CLI, the small targets, the UI package and the build scripts: 170 files | Done, 9fbc5af, 7bb6259 |
| 17 | 017-app-sources-a-l/ | Conventions applied to the app sources a to l: 148 files | Done, 7beb1fe, e393fbb |
| 18 | 018-app-sources-m/ | Conventions applied to the app sources m, `controller.swift` among them: 106 files | Done, 9034197 |
| 19 | 019-app-sources-n-w/ | Conventions applied to the app sources n to w and the app shell: 108 files | Done, dddc925 |
| 20 | 020-test-sources/ | Conventions applied to the test sources in the light form: 247 files | Done, 8bb16c7 |
| 21 | 021-readmes-architecture/ | A README in each of 19 code folders and `transcriber-app/ARCHITECTURE.md` | Done, 6ac175b |
| 22 | 022-feature-catalog/ | A feature catalog of the whole app in `transcriber-app/feature-catalog/`, 229 entries, each anchored to a file and line and marked upstream or fork | Done, e5ec3d2, f2bc2c2, d87432f, 89c8dfc, e46f495, 71a5e9c |
| 23 | 023-manual-testing-playbook/ | A manual test scenario for every catalog entry in `transcriber-app/manual-testing-playbook/`, and the sample of 40 for install point E | Done |
| 24 | 024-conversation-scenarios/ | 12 scripted conversations with the meeting agent skill in `manual-testing-playbook/conversations/`, and the sample of 6 for install point E | Done |
| 25 | 025-upstream-update/ | `upstream_merge.py` and a new `fork.sh repin` that takes an upstream release by three-way merge through the rename map. The app tree does not change | Superseded |
| 26 | 026-conversion-install/ | Whole-app proof, a drill of the merge against upstream `main`, the measured cost and install point E | Done |
| 27 | 027-speaker-identification-research/ | Research: automatic person detection in live meetings and transcripts, retroactive assignment and a People page | Done, research only |
| 28 | 028-native-folder-names/ | 36 folders under `transcriber-app/native` renamed to kebab-case in a rename-only commit of 815 files, with `path:` set in the manifests, the references and the rename map updated in a second commit. Module, target and file names stay. It runs after phase 020 and before phase 021 | Done, 61fbac7, 8d62359 |
| 29 | 029-app-intents-build/ | `fork.sh build` always uses the xcodebuild path, so the staged app holds `Metadata.appintents` and the Shortcuts app lists the six Skilled Transcriber actions. `verify_app` fails when the metadata is missing or lacks an action. It runs after phase 025 and before phase 026 | Done |
| 30 | 030-agent-terminal/ | An Agent terminal tab beside the meeting chat that opens a login shell in a prepared folder with the Skilled Transcriber skill linked. A phase parent with three children: 001 proves the skill loads in claude, opencode and pi with no Swift, 002 builds the screen, 003 adds the start-only-on-click, visible-notice and off-in-private-mode guardrails and states the amendment to the meeting-content rule. Its order against the conversion phases is not set by the operator | Done |
| 31 | 031-cli-dictionary/ | `transcriber-cli dictionary` commands to list, show, add, edit, remove, import, export and apply dictionary words, writing only `custom_words` with a dated backup, compare and swap and an app reload relay so a running Skilled Transcriber never saves over them. It runs after P4 of `016-speaker-identification` | Done |
| 32 | 032-design-pass/ | Lands the design pass built and gated in clones: the People page and person voice detail redesign, the Dictionary page redesign and a shared `TranscriberSegmentedSwitch` used by the Chat / Terminal switch, the Dictations record-source filter and 11 former stock segmented pickers. Adds the design-pass lines to `fork-delta.txt` and corrects the catalog and playbook text the redesign made stale. Reopened on 2026-12-10 for browser-style rem zoom of the main window and the approved People UI patch. Nothing installed | Done |
| 36 | 036-merge-and-land/ | Merge 034 and 035, gate, land in both repos and install | Done |
| 37 | 037-screenshot-reference/ | [Phase 37 scope] | Complete |
| 64 | 064-meeting-now-overlay/ | A full-window Meeting now overlay inside the Skilled Transcriber window for a due calendar meeting, with title, time, people, countdown, split join or transcribe action, capture mode switch, Dismiss with Escape and Snooze 1 minute, a lead time setting, once-per-occurrence reveal, scheduled-meeting panel suppression, tests, render pages, catalog entry, MUE-273 playbook scenario and changelog note | Closed on 2026-12-17 |
| 65 | 065-meetings-folders-navigation/ | Group by Date or Folder toggle in the scope chip and the action panel View section, Date default and remembered as a view preference, folder sections with flat full-path headers and Unfiled last, the path accessory hidden in its own section, selection reconcile and the action panel query applied to the list | Done: `fe9c22a7` `feat(app): group the Meetings list by date or folder`, carried onto the tree that holds the earlier pre-release packets with the catalog anchors moved to the merged code. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator. Hidden install and manual checks deferred to the operator, with the fixture-only checklist in `scratch/manual.md` A fresh UI review on 2026-12-17 was fixed in `e1200e8b`, recorded under UI review fixes in `implementation-summary.md`. |
| 66 | 066-mic-bleed-transcript/ | Microphone bleed filter on by default with a threshold menu, 600 character and 90 second line cap, host-time anchored echo reference and active-processor delay, default-off voice-processing experiment, guarded transcript repair in the app and `transcriber-cli`, and In person mic diarization per meeting | Done: `573d5d87`. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on the records commit. Hidden install and manual checks deferred to the operator. Voice-processing listening verdict open as item 20 |
| 67 | 067-call-end-detection/ | Per-source call-end detection for every call source with a reliable stop plus Undo, a countdown for corroborated or unreliable sources, the silence safety net, call-boundary split, stored recording repair through MeetingSplitService and transcriber-cli meetings split, and meetings signals diagnostics | Done: `63d3cd60` one commit. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on the closing records commit with counts added in an evidence commit afterwards. The hidden install and manual app checks are deferred to the operator. Four dedicated notice renders were not added and the in-app split action has no progress row, recorded in `implementation-summary.md` A fresh UI review on 2026-12-17 was fixed in `e45069f2`, recorded under UI review fixes in `implementation-summary.md`. |
| 68 | 068-today-card-click-actions/ | The Today band action row is a real button on both card types with hover and pressed feedback: Stop on a live card asks one warning that names the meeting before the recording is finalized, and an upcoming card runs its armed join or Add to meetings action, while the card body stays selection and the capture mode control keeps its own hit area | Done: `fa1ae82d` one commit carried onto the combined head with the catalog anchors moved to the merged code. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on the records commit with counts added in an evidence commit afterwards. Hidden install and manual checks deferred to the operator. Closing records in `implementation-summary.md` A fresh UI review on 2026-12-17 was fixed in `d494ad5b`, recorded under UI review fixes in `implementation-summary.md`. |
| 69 | 069-item-context-menus/ | Right-click, Control-click, Shift-F10 or the context-menu key opens an item's actions in one shared panel anchored below the item, flipped above near the bottom edge and clamped inside the window, with Command K naming the item group after the item and the ten native list context menus gone | Closed on 2026-12-17 |
| 70 | 070-chat-popover-redesign/ | The meeting chat becomes one compact Raycast-style surface in the floating Ask panel and a separate non-modal window: shared 44 point header, gray question pill on plain streaming text, 44 point composer that grows to six lines behind a plus menu, the Chat page retired and its history moved into the window's sidebar, and Terminal opening the same window in terminal mode | Closed on 2026-12-17 |
| 71 | 071-models-list-row-fields/ | The Models list row is restated with the status pill in a fixed 96 point column before the glyph, Language, Precision and Output setting chips after the name that change the setting in place, and the size trailing at the 36 point row height. The detail pane keeps the Precision label on one line in a 64 point column and the Download button at `rem(28)`. Q1 to Q6 take their defaults recorded as default taken under the overnight directive, 2026-12-17 | Landed in 91a8fce3 |
| 72 | 072-app-docs-to-skill-references/ | Eight app notes become routed references under `references/app/` with an `APP` intent and retargeted links, 48 stale upstream files are deleted, two keeps stay byte-identical, and the widened document inventory conforms by sk-doc mode, with Q1, Q2 and Q4 to Q12 defaults recorded, Q3 retired and Q7 superseded | Closed |
| 73 | 073-prerelease-version-renumber/ | Both changelogs moved to pre-release 0.1.x lines: skill 12 entries v0.1.0.0 through v0.1.11.0 with `SKILL.md` 0.1.11.0, app entries v0.1.0.0 and v0.1.1.0 under Skilled Transcriber with bundle default 0.1.1.0 | Closed on 2026-12-17 |
| 74 | 074-flatten-app-layout/ | The app folder is renamed from `transcriber-app/` to `app/` and the four packages move from `native/` to the `app/` root in rename-only move commit `67502b8`, a reference commit `81c61c3`, relative path climbs in four Swift test files and two README links in `47c3169`, and a stale path comment fix in `34ae7a7`; the Swift test changes were relative path climbs only and the design system stays beside the packages | Done: build and both gates passed with 2320 tests in 213 suites, checkers equal baseline, screenshot set 191 pictures PASS, hidden install 2026-12-17 stamped 2026-12-17-0036, closure recorded |
| 78 | 078-fork-rebrand-and-sponsor-removal/ | Tier 1 rebrand to Skilled Transcriber and removal of upstream sponsor, donation and network telemetry material, with legal attribution kept, the repointed fork support links, the 2026-12-16 recorded defaults, the re-rendered screenshots and the recorded notch truncation limit | Done for tier 1: 427d132, f4446f6, 98741ac, cd2439b and 952f28e; build at 98741ac prints its ok line, render at 98741ac exits 0 with 149 pictures, quick gate shortcut-row issue fixed in cd2439b; the build and both gate runs at the landed commit are run by the orchestrator; hidden install deferred to the operator; parked one-way steps listed in implementation-summary.md A fresh UI review on 2026-12-17 was fixed in `57ead1ac`, recorded under UI review fixes in `implementation-summary.md`. |
| 81 | 081-public-readme-and-docs-marketing/ | The public face of Skilled Transcriber: root README in the house hero style with direct fixture-only screenshot library embeds, the stale-image checker and its tests wired into the build check and CI, the About tagline, rebranded user-facing docs, the roadmap, the changelog entries and the prepared GitHub metadata | Done for the public README and docs |
| 82 | 082-today-finished-meetings-collapse/ | Finished meetings fold behind one quiet Finished (N) disclosure in the Today band, expanded into compact single-line rows capped at five with an overflow line, while live, upcoming, processing and failed cards keep full size and Command-T reaches the next meeting before the latest finished row, with selection order, focus return, accessibility, fixture renders, catalog, playbook and changelog | Done: `41b688d2`. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on the records commit. Hidden install deferred to the operator. Manual keyboard and VoiceOver checks are the operator's and stay unticked in `scratch/manual.md`. Closing alignment waived by the overnight directive default, 2026-12-17 A fresh UI review on 2026-12-17 was fixed in `25cb3fdf`, recorded under UI review fixes in `implementation-summary.md`. |
| 83 | 083-meeting-templates-page/ | The dedicated Templates page under Library, structured output skeletons with validated placeholders, versioned v2 template export and import, and the nullable `selected_template_skeleton` snapshot column, with read-only starters and custom templates that duplicate, reorder, delete, set default, preview, export and import | Done: `0198e971`. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on the closing records commit. Hidden install deferred to the operator. Manual checks in the running app deferred to the operator A fresh UI review on 2026-12-17 was fixed in `b5bf94c9` and integration fix `20a57328`, recorded under UI review fixes in `implementation-summary.md`. |
| 84 | 084-sidebar-shortcut-renumber/ | The sidebar keys Command-1 to Command-9 count the rows from the top in the saved order, and the View menu renumbers when a drag saves a new order. Operator request 2026-12-16 | Done |
| 85 | 085-gate-test-diet/ | The fork gate's four flaky tests get deterministic fixes, the VAD suite gets an injected clock and timer, the speaker suite gets the capturing notification fake, the overengineered checks go and the build cache is per source tree. Operator decision 2026-12-16, lands before q074 moves the test files | Done |
| 86 | 086-veil-feature-port/ | The Veil feature inventory, the UI/UX token mapping onto our design system, the gap table against our app, the conflicts and the ten-phase port plan, with file:line evidence from both trees. Operator request 2026-12-17 | Done: research closed 2026-12-18 in the r086 lane, port phases 097 to 106 open for build |
| 97 | 097-veil-port-foundation/ | Provenance and licence record for ported Veil code, the Q2 token mapping written into the design system, motion and artwork tokens, the per-file provenance line and test scaffolding | Done |
| 98 | 098-veil-port-calendar-accounts/ | Microsoft Graph calendar read, a multi-account model with dedupe, optional write scopes behind consent and the event editing popovers | Done |
| 99 | 099-veil-port-theme-engine/ | A theme model with tiers, an Appearance page, .veiltheme import and export, and per-theme flags that keep chrome on our tokens | Done: closed on 2026-12-19 in the veil lane, the written licence grant from the Veil owner before any push and manual checks in the running app deferred to the operator |
| 100 | 100-veil-port-overlay-artwork/ | Animated backgrounds, Metal shader effects, the ported overlay compositions and urgency motion inside our existing overlay window | Done: closed on 2026-12-19 in the veil lane, the written licence grant from the Veil owner before any push and manual checks in the running app deferred to the operator |
| 101 | 101-veil-port-widget-system/ | A widget data feed, the widget kinds, the widget editor and user-owned placement, in-app first with WidgetKit left for a later operator decision | Done: closed on 2026-12-20 in the veil lane, the written licence grant from the Veil owner before any push and manual checks in the running app deferred to the operator |
| 102 | 102-veil-port-notes-board/ | The notes board: masonry notes with colours and labels, rich text, markdown and the task rail with parsing and due chips | Withdrawn by the operator on 2026-12-22: the whole Board was removed again in `131-remove-board`. Built and closed on 2026-12-20 in the veil lane |
| 103 | 103-veil-port-sounds-and-music/ | A chime synthesizer, system sounds, custom sound files, Spotify and Music now-playing, and an optional music pause when the overlay opens | Done: closed on 2026-12-20 in the veil lane, the written licence grant from the Veil owner before any push, the operator-held Spotify app registration and manual checks in the running app deferred to the operator |
| 104 | 104-veil-port-cross-app-panel/ | The summonable full-screen cross-app menu, the double-Option hotkey, the three-finger swipe down and the space-swipe blocker. Droppable behind the operator decision | Superseded: dropped per the 086 research recommendation, the meeting overlay stays inside the app window as settled in 064, closed on 2026-12-19 |
| 105 | 105-veil-port-connector-and-cloud/ | A local MCP server for themes on Veil's tool shape, with optional theme library sync off by default behind the operator decision | Done: closed on 2026-12-20 in the veil lane, the written licence grant from the Veil owner before any push and manual checks in the running app deferred to the operator |
| 106 | 106-bluetooth-audio-widget/ | The Bluetooth audio widget: paired devices, connected and output state, click to switch, permission on Allow, plus the final integration pass over all port phases | Done: closed on 2026-12-20 in the veil lane, the written licence grant from the Veil owner before any push, the real-hardware Bluetooth runtime check and manual checks in the running app deferred to the operator |
| 113 | 113-loop-finish-all-open-and/ | The finish loop that lands every open lane, packets 110 and 111, the Veil port and two review and fix passes onto the integration branch, verified per item by its verify script | Complete |
| 115 | 115-design-review-wave/ | The design review wave: eleven planned child phases for the 60 approved design boards, the bklit chart look and motion, the Mobbin onboarding patterns, the eight audit finding groups and one shared design-system search highlight | Done |
| 116 | 116-identity-cleanup/ | The identity cleanup widened by amendments A9 and A10: twelve sequential planned child phases that relocate the fork layer and its checkers, rename every tracked path, module and Swift identifier off the inherited Skilled Transcriber and fork names, fold ai-elements-swift into the design system, move the input method into the native sources, rename the local code skill and root agent skill, migrate every on-disk identifier and former compatibility value to com.skilled.transcriber with a tested non-destructive first-launch migration and rollback, drop cloud sync identifiers, mirror every cleared upstream download and cleared Hugging Face repo in the operator's GitHub releases with pinned SHA-256 checksums while the 7 blocked model groups keep their upstream Hugging Face repository IDs in one model source table as the named zero-hit exception, scrub every mention from specs, docs, notices, licences and tests, plan the public history rewrite, and delete the one-time migration code, encoded legacy table and tests in final child 012 after the operator confirms the migrated library | Planned: parent authored in the identity lane on 2026-12-19, widened on 2026-12-20 to eleven child plans then amended for A10 and both 116 audits with final child 012, validates, build not started |
| 130 | 130-app-performance/ | A performance budget in the gate, a paused recording that costs nothing and the further items of the checked plan | In progress: the budget is written for the tree of packet 129, not compiled and not run |
| 131 | 131-remove-board/ | The whole Board leaves the app: tasks, notes, their editor, the sidebar row and their code, with the stored data deleted once | Built, not installed |
| 132 | 132-research-app-speed-and-memory/ | Deep research into slow window resizing, memory, energy use and Rust per part, read only on app code | Complete: ten ranked findings, no proven leak, no part that needs Rust. The repairs become tasks of packet 130 |
| 134 | 134-settings-section-headings-and-conflict-button/ | Section names that stand out in Models and Shortcuts, and a conflict button that acts | Planned on 2026-12-25, not built |
| 135 | 135-see-through-meeting-notice/ | The full screen meeting notice shows the dimmed desktop also with Reduce transparency on | Planned on 2026-12-25, not built |
| 136 | 136-remove-widgets/ | The Widgets page, its editor and all nine kinds leave the app with their stored settings | Built on 2026-12-25, in test |
| 137 | 137-insights-editable-dashboard/ | The cards of Insights are dragged, hidden and added back on the page itself | In progress since 2026-12-25 |
| 138 | 138-sidebar-sections-draggable/ | Library, Capture and App are dragged as a whole to another place in the sidebar | In progress since 2026-12-25 |
| 139 | 139-cli-meeting-folders/ | transcriber-cli lists, makes, renames, moves, orders and deletes meeting folders | In progress since 2026-12-25 |
| 140 | 140-drag-hand-cursor/ | An open hand over every drag handle and a closed hand while dragging | In progress since 2026-12-25 |

### Phase Transition Rules

- Each phase MUST pass `validate.sh` independently before the next phase begins
- Parent spec tracks aggregate progress via this map
- Use `/speckit:resume [parent-folder]/[NNN-phase]/` to resume a specific phase
- Run `validate.sh --recursive` on parent to validate all phases as integrated unit
- Phases run in number order, because each patch is saved on top of every patch with a lower number
- One exception to number order: phase 028 runs right after phase 020 and before phase 021, by the operator's answer of 2026-12-07 `028, run before 021`. It got its number because it was added last
- A second exception: phase 029 runs after phase 025 and before phase 026, by the operator's answer of 2026-12-08 `Before 026 (Recommended)`. It got its number because it was added last. Install point E at phase 026 then carries Shortcuts, and the sample of phase 026 may run MUE-228, which `023-manual-testing-playbook/scratch/sample.txt` already lists. Phase 029 changes the logic of `scripts/fork.sh`, which D6 of `goal.md` does not cover, because D6 names phases 013 to 028
- A third exception: phase 030 is a phase parent with its own children and is a feature phase, not a conversion phase. The operator named no place for it in the order. It is planned to run after phase 029, it does not block phase 026, and nothing of it installs until the operator has applied the stated amendment to line 13 of the root `AGENTS.md`. It got its number because it was added last
- Each phase ends with a commit and push of its patch, on the operator's go-ahead for that phase. The next phase starts after that commit
- Phases 013 to 026 save no patch. From phase 014 on the tree is the source, and each of these phases ends with a commit and push of its change on the operator's go-ahead for that phase

### Phase Handoff Criteria

| From | To | Criteria | Verification |
|------|-----|----------|--------------|
| 001-hook-runner-status-log-payload | 002-dictionary-threshold-import-diagnostics | Patch 0003 saved and applied, hook suites green | `gate 'MeetingHookRunnerTests\|MeetingHookIntegrationTests'` exits 0 and `bash scripts/fork.sh build` prints its `ok` line |
| 002-dictionary-threshold-import-diagnostics | 003-global-search-terms-cli-search | Patch 0004 saved and applied, dictionary suites green, install point A reached | `gate 'CustomWordDictionaryTests\|CustomWordMatcherTests\|DictionaryFileOperationsTests'` exits 0 and `bash scripts/fork.sh build` prints its `ok` line |
| 003-global-search-terms-cli-search | 004-template-transfer-snapshot-fallback | Patch 0005 saved and applied, search and CLI suites green | `gate 'GlobalSearchTests\|GlobalSearchWorkerTests\|TranscriberCLITests\|ForkQueryPlanTests'` exits 0 and `bash scripts/fork.sh build` prints its `ok` line |
| 004-template-transfer-snapshot-fallback | 005-chime-detection-calendar-window | Patch 0006 saved and applied, template suites green | `gate 'CustomMeetingTemplateCodecTests\|MeetingTemplateFileOperationsTests\|MeetingTemplatesDefaultFallbackTests'` exits 0 and `bash scripts/fork.sh build` prints its `ok` line |
| 005-chime-detection-calendar-window | 006-summary-language-length-guard | Patch 0007 saved and applied, calendar suites green | `gate 'MeetingCandidateResolverTests\|MeetingNotificationControllerTests\|GoogleCalendarTests'` exits 0 and `bash scripts/fork.sh build` prints its `ok` line |
| 006-summary-language-length-guard | 007-auto-export-overwrite-log-rotation | Patch 0008 saved and applied, summary suite and `AppConfigTests` green | `gate 'MeetingSummaryClientTests\|AppConfigTests'` exits 0 and `bash scripts/fork.sh build` prints its `ok` line |
| 007-auto-export-overwrite-log-rotation | 008-speaker-labels-diarization-signal | Patch 0009 saved and applied, exporter suite green, install point B reached | `gate 'MeetingMarkdownAutoExporterTests'` exits 0 and `bash scripts/fork.sh build` prints its `ok` line |
| 008-speaker-labels-diarization-signal | 009-chunk-rotation-word-splits | Patch 0010 saved and applied, diagnostics and formatter suites green | `gate 'MeetingSessionDiagnosticsTests\|TranscriptFormatterTests'` exits 0 and `bash scripts/fork.sh build` prints its `ok` line |
| 009-chunk-rotation-word-splits | 010-meeting-chat-cap-stop-words | Patch 0011 saved and applied, VAD controller suite green | `gate 'StreamingVadControllerTests'` exits 0 and `bash scripts/fork.sh build` prints its `ok` line |
| 010-meeting-chat-cap-stop-words | 011-meeting-custom-words | Patch 0012 saved and applied, chat suites green, install point C reached | `gate 'MeetingChatRetrievalTests\|MeetingChatContextBudgetTests\|InsightsTests'` exits 0 and `bash scripts/fork.sh build` prints its `ok` line |
| 011-meeting-custom-words | 012-dictionary-ui-sort-filter-tags | Patch 0013 saved and applied, vocabulary and stitching suites green | `gate 'MeetingVocabularyTests\|TranscriptReconcilerTests\|MeetingRecordingTranscriberTests'` exits 0 and `bash scripts/fork.sh build` prints its `ok` line |
| 012-dictionary-ui-sort-filter-tags | 013-code-conventions | Patch 0014 committed, install point D reached and questions Q1 to Q8 answered | `ls transcriber-app/fork/patches/*.patch \| wc -l` prints the `patches=` value of `013-code-conventions/scratch/counts.txt` and `grep -c '^- Answered, question Q[1-8]' spec.md` prints 8 |
| 013-code-conventions | 014-fork-model-switch | Conventions file and tools committed, tool tests green, baselines, pilot and merge spike recorded and reported | `python3 -I -m unittest discover -s transcriber-app/fork/conversion -p 'test_*.py'` ends with `OK` and `gate "$(gate_list)"` exits 0 and `bash scripts/fork.sh build` prints its `ok` line |
| 014-fork-model-switch | 015-file-names | The tree is the source: provenance proven, delta on file, `repin` refuses, build unchanged | `bash scripts/fork.sh repin latest` exits 2, `delta_check` prints `delta=same` and `gate "$(gate_list)"` exits 0 and `bash scripts/fork.sh build` prints its `ok` line |
| 015-file-names | 016-core-cli-scripts | Two commits: 710 pure renames, then the references. No old name left | `git show -M100% --name-status` of commit 1 lists only `R100` lines, `logic_diff.py --renames` prints `logic_changes=0` and `gate "$(gate_list)"` exits 0 and `bash scripts/fork.sh build` prints its `ok` line |
| 016-core-cli-scripts | 017-app-sources-a-l | One commit with no logic change, whole list green | `logic_diff.py` prints `logic_changes=0`, `delta_check` prints `delta=same` and `gate "$(gate_list)"` exits 0 and `bash scripts/fork.sh build` prints its `ok` line |
| 017-app-sources-a-l | 018-app-sources-m | One commit with no logic change, whole list green | `logic_diff.py` prints `logic_changes=0`, `delta_check` prints `delta=same` and `gate "$(gate_list)"` exits 0 and `bash scripts/fork.sh build` prints its `ok` line |
| 018-app-sources-m | 019-app-sources-n-w | One commit with no logic change, whole list green | `logic_diff.py` prints `logic_changes=0`, `delta_check` prints `delta=same` and `gate "$(gate_list)"` exits 0 and `bash scripts/fork.sh build` prints its `ok` line |
| 019-app-sources-n-w | 020-test-sources | One commit with no logic change, whole list green | `logic_diff.py` prints `logic_changes=0`, `delta_check` prints `delta=same` and `gate "$(gate_list)"` exits 0 and `bash scripts/fork.sh build` prints its `ok` line |
| 020-test-sources | 028-native-folder-names | One commit with no logic change, whole list green with the baseline test count. Phase 028 is next in the order | `logic_diff.py` prints `logic_changes=0`, `delta_check` prints `delta=same` and `gate "$(gate_list)"` exits 0 and `bash scripts/fork.sh build` prints its `ok` line |
| 028-native-folder-names | 021-readmes-architecture | Two commits: 815 pure moves, then the references and the rename map. No capitalized folder under `transcriber-app/native` | `git show -M100% --name-status` of commit 1 lists only `R100` lines, `LC_ALL=C find transcriber-app/native -type d -name '*[A-Z]*'` prints nothing, `delta_check` prints `delta=same files=69` and `gate "$(gate_list)"` exits 0 with the same test names and `bash scripts/fork.sh build` prints its `ok` line |
| 022-feature-catalog | 023-manual-testing-playbook | One commit: the catalog with every anchor proven and every patch named | `check_catalog_anchors.py` ends with `violations=0`, the sk-doc validator passes and `gate "$(gate_list)"` exits 0 and `bash scripts/fork.sh build` prints its `ok` line |
| 023-manual-testing-playbook | 024-conversation-scenarios | One commit: one scenario per catalog entry and the sample list | `check_playbook_scenarios.py` ends with `violations=0` and `scratch/sample.txt` holds 40 ids |
| 024-conversation-scenarios | 025-upstream-update | One commit: 12 conversation scenarios in the skill's playbook, app and skill files untouched | `validate-playbook-package.cjs --coverage` ends with `violations=0` on the root playbook |
| 021-readmes-architecture | 022-feature-catalog | One commit: 19 READMEs and the architecture document validated, `exclude` entries only in the manifests | `validate_document.py` reports no blocking error for each and `gate "$(gate_list)"` exits 0 and `bash scripts/fork.sh build` prints its `ok` line |
| 025-upstream-update | 029-app-intents-build | Merge tool and new `repin` committed, tool tests green, no upstream release taken. Phase 029 is next in the order | `bash scripts/fork.sh repin v0.8.6` prints `Already at v0.8.6.`, the tool tests end with `OK` and `gate "$(gate_list)"` exits 0 and `bash scripts/fork.sh build` prints its `ok` line |
| 029-app-intents-build | 026-conversion-install | One commit: `fork.sh build` uses xcodebuild and the staged app holds `Metadata.appintents` with the six actions. Signature and entitlements equal the build before, and no file under `transcriber-app/native` or `transcriber-app/scripts` changed | `bash scripts/fork.sh build` ends with an `ok` line that names `Shortcuts metadata`, `gate "$(gate_list)"` exits 0 with 906 tests in 43 suites and `scratch/negative.txt` of phase 029 holds three failing checks |
| 029-app-intents-build | 030-agent-terminal | None: the numbers do not give the order here. Phase 030 is a feature phase beside the conversion and runs after phase 029 by this plan | The row for phase 030 in the phase map above and `validate.sh --recursive` on its folder printing `RESULT: PASSED` for the parent and the three children |
| 026-conversion-install | 027-speaker-identification-research | None: the research runs beside the conversion | `research/research.md` exists |
| 027-speaker-identification-research | 028-native-folder-names | None: the numbers do not give the order here. Phase 027 is research beside the conversion, and phase 028 follows phase 020 | The two rows for phase 028 above |
| 030-agent-terminal | 031-cli-dictionary | [Criteria TBD] | [Verification TBD] |
| 031-cli-dictionary | 032-design-pass | None: phase 032 lands on the tree that holds phase 031 uncommitted and leaves its files as they are | `validate.sh --strict` on `032-design-pass` printing `RESULT: PASSED` and `git apply -R --check` of its `scratch/032.patch` exiting 0 |
| 035-ui-build | 036-merge-and-land | Both patches closed and applying to `a46e415` | `git apply --check` of each, then the merged gate |
| 036-merge-and-land | 037-screenshot-reference | [Criteria TBD] | [Verification TBD] |
| 083-meeting-templates-page | 084-sidebar-shortcut-renumber | None: 084 is an operator bug fix outside the Wednesday queue order | `validate.sh --strict` on `084-sidebar-shortcut-renumber` printing `RESULT: PASSED`, the sidebar suites green and the gate passing twice |
| 084-sidebar-shortcut-renumber | 085-gate-test-diet | None: 085 is an operator decision of 2026-12-16 outside the Wednesday queue order and lands before q074 moves the test files | `validate.sh --strict` on `085-gate-test-diet` printing `RESULT: PASSED`, the four flaky suites green, two full gate runs passing at normal priority, `bash scripts/fork.sh build` printing `ok` and the hidden install passing after the no-recording check |
| 112-merged-meetings-browser | 113-loop-finish-all-open-and | 112 landed on the integration branch | `verify.sh land-112` in the 113 packet printing `OK after112` |
| 131-remove-board | 132-research-app-speed-and-memory | None: 132 is research the operator asked for on 2026-12-24 | `validate.sh --strict` on `132-research-app-speed-and-memory` printing `RESULT: PASSED` |
<!-- /ANCHOR:phase-map -->

---

## PHASE LIST WITH PATCH, SIZE AND OVERLAP

Size S is under 30 changed source lines in one or two files. M is 30 to 100 lines or touches UI. L is larger or touches a file the upstream speaker stack rewrites. Line counts are estimates of source plus tests.

| Folder | Research items | Patch file | Size | Upstream overlap | Repin risk | Worth patching |
|--------|----------------|------------|------|------------------|------------|----------------|
| 001-hook-runner-status-log-payload | 1, 5 (hook log half) and 6 | `0003-harden-meeting-hook-runner.patch` | S to M, about 60 source lines and 70 test lines in 3 source files | None for the hook runner. `TranscriberController.swift` is in #642, #644 and #648 | Low, medium for 2 call-site hunks | Yes. Exit status half is hardening only |
| 002-dictionary-threshold-import-diagnostics | 2 and 4 | `0004-dictionary-threshold-and-import-diagnostics.patch` | S to M, about 50 source lines and 60 test lines in 4 source files | None | Low | Yes |
| 003-global-search-terms-cli-search | 3, 11 and 12 | `0005-global-search-terms-and-cli-search.patch` | M to L, about 110 source lines and 110 test lines in 3 source files plus one new test file | None. #167 is nearby and not overlapped | Low | Yes. Item 12 is refuted, test only |
| 004-template-transfer-snapshot-fallback | 7 and 8 | `0006-template-transfer-and-snapshot-fallback.patch` | M, about 150 source lines and 110 test lines in 2 changed and 2 new source files | None of the seven. Complements #790 | Low | Yes. Snapshot half is low value |
| 005-chime-detection-calendar-window | 10. Item 9 was dropped by the operator | `0007-late-calendar-auto-record.patch` | S, about 15 source lines and 55 test lines in 2 source files | None of the seven. Near #801 and #218 | Medium, stacks on 0001 in `TranscriberController.swift` | Yes |
| 006-summary-language-length-guard | 13 | `0008-summary-output-language-and-length-guard.patch` | M, about 55 source lines and 60 test lines in 2 source files the upstream speaker stack also changes | #526 (timeout half). Files in #644 and #648 | High, all three files are in #644 and #648 | Language: operator's call. Guard: low |
| 007-auto-export-overwrite-log-rotation | 15 and 5 (auto-export log half) | `0009-auto-export-overwrite-and-log-rotation.patch` | M, about 70 source lines and 60 test lines in 1 source file | None of the seven. Interacts with #619. Diverges from upstream on purpose | Low for the source. Medium for `MeetingMarkdownAutoExporterTests.swift`, where the patch rewrites the upstream tests `collisionAppendsSuffix` and `concurrentExportsReserveDistinctDestinations` | Yes. The operator resumes finished meetings |
| 008-speaker-labels-diarization-signal | 14 and the speaker labeling item | `0010-system-diarization-failure-signal.patch` | S, about 35 source lines and 50 test lines, one hunk in `MeetingSession.swift` and one new fork file | #638, #642, #644, #648 and #611 | High for the one hunk, which #648 deletes. No hunk in `MeetingSessionDiagnostics.swift` | Built by the operator's decision, with upstream shapes reused |
| 009-chunk-rotation-word-splits | the words split mid-transcript item | `0011-defer-forced-chunk-rotation-to-speech-end.patch` | M, about 45 source lines and 65 test lines in 1 source file | #413 and #526 (word half) | Medium, an upstream fix for #413 would replace it | Yes, cause inferred and tested first |
| 010-meeting-chat-cap-stop-words | the stop-word half of the meeting chat item | `0012-meeting-chat-excerpt-cap-and-stop-words.patch` | S, about 25 source lines and 55 test lines in 2 source files | #644 and #648 via `MeetingChatClient.swift`, avoided | Low | Yes. The operator asks chat questions in Dutch and other languages |
| 011-meeting-custom-words | ideas 1 and 4 of the competitor research, added by the operator on 2026-12-05 | `0013-meeting-custom-words.patch` | L, about 100 source lines and 170 test lines in 5 changed source files, 1 new source file and 1 new test file | #414. By file #642, #644 and #648 via `MeetingSession.swift`, `TranscriberController.swift`, `AudioFileImportController.swift` and `TranscriptionRuntime.swift` | High. Ten small hunks in four files of the stack, with all logic in a new fork file | Yes. The operator asked for it and the meeting model `parakeet-v3` gets the replacement |
| 012-dictionary-ui-sort-filter-tags | the Dictionary screen upgrade, added by the operator on 2026-12-05 | `0014-dictionary-sort-filter-tags.patch` | L, about 700 source lines and 350 test lines in 4 changed source files, 3 new source files and 2 new test files. 575 source lines are in the new files | No open issue or pull request. Upstream `main` has reworked the three dictionary files since the pin, unreleased | High at the next repin, shared with 0004. Six hunks in `DictionaryView.swift` and 35 added lines in the two core files, with all logic and every new view in fork files. One line in `TranscriberController.swift` | Yes. The operator asked for it |
| 013-code-conventions | none. The operator's request of 2026-12-06 | none | M, about 900 lines of Python with tests and one conventions file, all in the fork layer | None. Upstream ships no fork layer | None | Yes. The later phases need a proof tool |
| 014-fork-model-switch | none | none. One commit | S: about 110 lines of shell removed, about 25 changed, one README | None | Ends the old repin. Updates are by hand until phase 025 | The operator's answer to question Q1 |
| 015-file-names | none | none. Two commits | XL by file count: 710 renames and 262 reference edits | Every Swift file upstream changes has another name here | High, through the rename map | The operator's answer to question Q2 |
| 016-core-cli-scripts | none | none. One commit | XL: 170 files with 35,292 lines. Comment and header lines only | Every file upstream changes | Medium. A three-way merge conflicts only next to a changed line | The operator asked for it |
| 017-app-sources-a-l | none | none. One commit | XL: 148 files with 50,631 lines | Every file upstream changes | Medium | The operator asked for it |
| 018-app-sources-m | none | none. One commit | XL: 106 files with 56,562 lines, of which `controller.swift` holds 15,555 | Every file upstream changes. The speaker stack changes many of these | Medium | The operator asked for it |
| 019-app-sources-n-w | none | none. One commit | XL: 108 files with 34,373 lines | Every file upstream changes | Medium | The operator asked for it |
| 020-test-sources | none | none. One commit | XL: 247 files with 103,127 lines, in the light form | Every test file upstream changes | Medium | The operator's answer to question Q3 |
| 021-readmes-architecture | none | none. One commit | M: 20 new documents and about 15 manifest lines | Low for the new files. `Package.swift` is changed upstream | Low for the documents, medium for two manifests. The documents need a refresh | Yes. The operator asked for it |
| 022-feature-catalog | none | none. One commit | L: about 179 new files, no code line | None. Upstream has no catalog | Medium. Anchors go stale, and the checker names each one | The operator asked for it on 2026-12-06 |
| 023-manual-testing-playbook | none | none. One commit | L: about 179 new files, no code line | None | Low to medium | The operator asked for it |
| 024-conversation-scenarios | none | none. One commit | S: 12 new files and at most 8 others, outside `transcriber-app/` | None | None | The operator asked for it |
| 025-upstream-update | none | none. One commit | M: about 300 lines of Python, 250 of tests and 110 of shell | None of its own | It is the tool for it | Yes. Without it the fork cannot follow upstream |
| 026-conversion-install | none | none. One commit | S: checks, one drill and two documentation edits | None of its own | Measures it | Yes. It tells a harder update from a broken one |
| 028-native-folder-names | none. The operator's decision of 2026-12-07 | none. Two commits | XL by file count: 815 moved files in 36 renamed folders and path edits in 59 files. It runs after 020 and before 021 | Every file under `native/` that upstream changes sits in another folder here | High, through the rename map. A line upstream changes that names a native path conflicts | The operator's answer `Rename all, new phase` |
| 029-app-intents-build | none. The operator's decision of 2026-12-08 | none. One commit | S: about 40 lines of shell in `scripts/fork.sh` and five document edits, no file under `transcriber-app/native` or `transcriber-app/scripts`. It runs after 025 and before 026 | None. `build_native_app.sh` is not edited | None for the code. A slower build is measured | The operator's answers `Plan a phase for it` and `Always xcodebuild (Recommended)` |

---

## BUILD AND INSTALL ORDER

Phases run in number order. Each patch is saved in the authoring clone on top of every patch with a lower number, so its blob ids match what a repin rehearsal will see.

| Step | When | Command | Needs Skilled Transcriber closed | Who |
|------|------|---------|---------------------|-----|
| Gate | End of every phase | `gate '<phase filter>'`, then the whole filter list | No | Session |
| Build | End of every phase | `bash scripts/fork.sh build` | No | Session |
| Commit | End of every phase | Commit and push of the phase's patch and files | No | Session, only on the operator's go-ahead for that phase |
| Install A | After phase 002 | `bash scripts/fork.sh install` | Yes | Operator quits Skilled Transcriber and runs the install. No agent runs it |
| Install B | After phase 007 | `bash scripts/fork.sh install` | Yes | Operator quits Skilled Transcriber and runs the install. No agent runs it |
| Install C | After phase 010 | `bash scripts/fork.sh install` | Yes | Operator quits Skilled Transcriber and runs the install. No agent runs it |
| Install D | After phase 012 | `bash scripts/fork.sh install` | Yes | Operator quits Skilled Transcriber and runs the install. No agent runs it |
| Install E | After phase 026 | `bash scripts/fork.sh install` | Yes | Operator quits Skilled Transcriber and runs the install. No agent runs it |

- **Handoff inside a phase.** An implementing agent does every task of its phase except the `Wait for install point` tasks, the `Operator step` tasks and the commit task, the timeline and validate tasks included, then stops and reports. The commit task runs on the operator's go-ahead for that phase. Phases 001, 003 to 006, 008, 009 and 011 therefore stay open until their install point, with only the install and operator tasks unchecked.
- **Build after every phase.** `fork.sh build` works from a copy in `~/Library/Caches/transcriber-fork/src` and stages the signed app in `~/Library/Caches/transcriber-fork/stage/`. It proves the release build, the signature, the empty update feed, the LocalVQE runtime and the fork settings. The running app is not touched.
- **Install A, after phases 001 and 002.** These are the two collision-free patches the research says to write first. This install also proves the new gate list and the authoring procedure on a small change. Checks: the hook log after one test recording, the dictionary slider and two imports.
- **Install B, after phases 003 to 007.** Search and the CLI command, template transfer, the late calendar window, the summary keys and the export rule. Checks: a two-word search, one CLI search, a template export and import, a late app start, a Slack huddle, one re-summarize and one resumed meeting.
- **Install C, after phases 008 to 010.** The three items that overlap upstream work: speaker labeling, word splits and meeting chat. They install together, so a regression in recording or transcription points at this batch and the undo line of install C returns to the state of install B.
- **Install D, after phases 011 and 012.** The two dictionary phases install together, by the operator's decision of 2026-12-05: meeting vocabulary and the Dictionary screen. Phase 012 needs no install of its own. Its patch shares no file with patch 0013 besides one line in `TranscriberController.swift`, its checks are in another screen than those of phase 011 and the operator tunes the dictionary for meetings in the very screen it improves. Patch 0013 changes the text every meeting saves, and a wrong dictionary match stays in the saved transcript. The undo line of install D returns to the state of install C and so takes both patches back. To drop one of the two, reverse that patch, build and install again. The operator checks the word splits of phase 009 at install C first, because a split word cannot match a dictionary entry. Checks for phase 011: one recorded meeting with a dictionary term in the live captions and in the saved transcript, then one re-transcription. Checks for phase 012: sort, search, filters, tags, a bulk delete and an export in the Dictionary screen, with the word count of before the install.
- **Install E, after phases 013 to 026.** The conversion changes no behavior, so it installs once, at the end, by the operator's answer to question Q5. It adds no setting and no data, so the undo line of install E returns to the state of install D. Checks: the app starts, one dictation types its text and one recorded meeting saves its transcript and notes, as before.
- **Gate for phases 013 to 026.** These phases add no test filter but the four guard suites of phase 013. Their gate is the whole filter list, `gate "$(gate_list)"`, with the test count that phase 013 records, plus `logic_diff.py` on the change and `delta_check` on the tree. Each still ends with `bash scripts/fork.sh build` and a commit on the operator's go-ahead.
- **Phase 028 in the order.** It runs after phase 020 and before phase 021 and follows the gate rule of phases 013 to 026. Its gate command names the new folders: the rsync filter protects `native/local-vqe/lib/` and the package path is `native`. It installs with the rest at point E.
- **Phase 029 in the order.** It runs after phase 025 and before phase 026 and keeps the gate of phases 013 to 026 unchanged. From it on `fork.sh build` always uses xcodebuild and needs `xcodegen` and full Xcode on the build Mac. The staged app holds `Metadata.appintents`, so the app that install point E puts in place lists the six Skilled Transcriber actions in the Shortcuts app. The checks at point E gain MUE-228, which is in the sample of 40 already. Nothing installs at phase 029.
- **Install D and the config.** Patch 0014 lets the app write `added_at` and `tags` into dictionary entries. A build without that patch reads such entries and writes them back without the two fields, and so does the upstream project. The install's dated config backup holds the dictionary of before.
- **Each install** refuses while Skilled Transcriber runs. Quitting Skilled Transcriber and running `bash scripts/fork.sh install` are the operator's steps, because the install reads and writes `config.json` in the Skilled Transcriber support folder. The checks after an install are the operator's too, wherever they read the hook log or run `transcriber-cli` against the real library. The install writes `~/Library/Application Support/transcriber-fork/backups/Skilled Transcriber-<stamp>.app` and a dated config backup, then prints a one-line undo. The operator hands that line over and the session that closes the phase saves it in `scratch/install-<point>.txt`.
- **Commits.** Each phase ends with a commit and push of its patch, the tree files under `transcriber-app/`, `scripts/fork.sh`, the README and the timeline line, on the operator's go-ahead for that phase. This is the operator's decision of 2026-12-05 and replaces the earlier rule of one commit per install point. A go-ahead covers one phase. The last task of every child's `tasks.md` is this step. The next phase starts after the commit, so the shared tree never holds more than one uncommitted patch. `fork.sh repin` refuses while `transcriber-app/` holds uncommitted changes, so no repin runs between a patch and its commit.
- **Phase 001 and the commit rule.** Phase 001 was being implemented when the decision came, so its `tasks.md` holds no commit task. The session that closes phase 001 follows the rule above and adds that task then.
- **Install points.** Installs A, B and C stay after phases 002, 007 and 010. Phase 011 added install D after itself, and phase 012 moved it one phase later, so install D now follows phase 012 and closes phases 011 and 012. Phase 011's own docs still say `install point D`, which stays true. An install point is no longer a commit point.
- **Dropping one patch later.** Reverse it from the tree, delete the file, remove its filters and rebuild. Seven files are shared between patches: `TranscriberController.swift` by 0001, 0003, 0007, 0013 and 0014, `Models.swift` by 0001 and 0008, `ModelsTests.swift` by 0001 and 0008, `MeetingSession.swift` by 0010 and 0013 and the three dictionary files `CustomWordMatcher.swift`, `CustomWordDictionary.swift` and `DictionaryView.swift` by 0004 and 0014. The hunks are far apart: 0003 changes the controller near lines 8779 and 10058, 0007 near lines 4876 and 4897, 0014 one line near 5289, 0013 near lines 7149, 7193, 9000 and 9072 and 0001 at six other places. In `MeetingSession.swift` 0010 changes lines 934 to 940 and 0013 lines 1025 to 1031. In the dictionary files 0004 changes the threshold range, the import decoder with its error cases and the slider, and 0014 changes the entry type above that range, the merge and the export shape below that decoder and the list part of the view. Patch 0014 leaves `CustomWord.thresholdRange` and the import messages of 0004 as they are, and one of its tests calls `decodeReportingAdjustments`, which 0004 adds. So 0004 cannot be dropped while 0014 stays without changing that test and saving 0014 again. The hunks of the two patches do not overlap: in the scratch tree of the phase 012 review, patch 0004 reversed cleanly with 0014 applied. When an earlier patch of such a pair is dropped, run `author_clone` again, which then skips the deleted file, and save the later patch again from that clone so its blob ids stay current. A rehearsal on 2026-12-05 showed that the later patch still applies when this is forgotten, through git's fallback to a plain apply, but without a three-way base for the next repin.

---

## PATCH AUTHORING PROCEDURE

This section holds for phases 001 to 012. From phase 014 on the tree is the source and no patch is authored. Section CODE CONVENTION CONVERSION says how a change lands then.

The tree under `transcriber-app/` is generated: upstream at the pin plus the patches. `fork.sh repin` rebuilds it, and it answers `Already pinned` when the pin does not move. A new patch at the same pin is therefore written in a clone of the pinned tag and then applied to the tree, so the tree and the patches never disagree.

1. **Clone.** `author_clone` clones the pinned tag into `~/Library/Caches/transcriber-fork/author/src`, applies each saved patch in sorted order with `git apply --3way` and commits it. This is what a repin rehearsal does.
2. **Edit and test in the clone.** `gate '<filter>' "$A"` syncs the clone into the build copy and runs `swift test` there.
3. **Save.** `save_patch <file>` writes `git diff --cached --full-index HEAD` to `transcriber-app/fork/patches/<file>`, commits in the clone and applies the patch to the tree with `git apply --directory=transcriber-app`. It runs once per patch: it refuses an empty change and an existing patch file, because a second run would overwrite the patch with an empty diff.
4. **Gate from the tree.** `gate '<filter>'` runs the same sync and `swift test` call as `run_tests` in `scripts/fork.sh`. This is the run that counts. `gate` keeps the output in `~/Library/Caches/transcriber-fork/gate-last.log` and prints the failure lines, the result line and `gate exit=<code>`. A filter that selects nothing exits 0 with `0 tests`, so every gate task names the test count it expects. `gate "$(gate_list)"` runs the list that `scripts/fork.sh` really holds.
5. **To change a saved patch** before it is committed here: edit the clone, run the clone gate and run `resave_patch <file>`. It reverses the old patch from the tree, amends the clone's last commit, writes the patch again and applies it. It works for the newest patch only.
6. **To change a committed patch** for a review fix: commit the fix in the clone as a fixup of the patch it repairs, squash the fixups, write every patch file again from the clone and apply the difference to the tree. The tasks of packet 011 hold the functions.

The functions are defined in the notation block of every child's `tasks.md`, together with the rules for the implementing agent. `scripts/fork.sh` runs its test list only inside `repin`, so between repins the `gate` function is the only gate. The clone and the build copy live in the cache, outside this repository. Run one fork command at a time, because they share that cache.

---

## RESEARCH CLAIMS CHECKED AGAINST THE SOURCE

Every anchor of ideas 1 to 15 and of the three extra items was re-read in the pinned source on 2026-12-05. Each child's `spec.md` holds the detail under Research Claims Checked.

| Item | Research claim | Result | Evidence |
|------|----------------|--------|----------|
| 1 | The hook exit status is a data race, so a failed hook can be logged as success | NOT CONFIRMED | `MeetingHookRunner.swift:158-169`: the status is read only after the semaphore wait returned, the handler writes before it signals, the timeout path never reads it and the start value is -1. Planned as hardening |
| 3 | The literal phrase bind is a gap | Confirmed as behavior, but stated upstream design | `GlobalSearchIndex.swift:244` calls it `Bounded, literal phrase search` |
| 8 | A partial template snapshot re-summarizes with the current default | PARTLY CONFIRMED | `MeetingTemplates.swift:321-339`: only an empty or `auto` id reaches the default. A deleted id resolves to Auto. The loss is a stored prompt ignored when the name is missing |
| 9 | Chime extends patch 0001 | WRONG ROUTE, then DROPPED | Chime needs `MeetingCandidateResolver.swift` and `MeetingNotificationController.swift`, which 0001 does not touch. The operator does not join Chime calls and dropped the item on 2026-12-05 |
| 10 | One 90 second window | Confirmed, one site missed | The controller checks the window a second time at `TranscriberController.swift:4897-4899` |
| 11 | The CLI search belongs in `HistoryCommand.swift` | WRONG ANCHOR | The meetings command is at `TranscriberCLI.swift:462-503` |
| 12 | The folder list's `ORDER BY julianday(start_time)` defeats the existing index | REFUTED | `DictationStore.swift:414-417` creates an expression index on exactly that order, and `EXPLAIN QUERY PLAN` names it. No source change is planned |
| 14 | Diarization failure is swallowed | Confirmed | `MeetingSession.swift:937` |
| 15 | Re-export creates a duplicate | Confirmed in code, trigger INFERRED | Never overwrites at `MeetingMarkdownAutoExporter.swift:107-134,155-180`. That a resumed meeting exports twice is read from `TranscriberController.swift:10048-10066` and not run |
| Speaker labeling | A single-label result short-circuiting timing is a defect | NOT ADOPTED | `TranscriptFormatterTests.swift:269-287` asserts that behavior. It is upstream's tested design |
| Speaker labeling | The speaker cap aborts the job | Confirmed, not worth a change | The cap is 128 speakers at `MeetingRecordingTranscriber.swift:172` |
| Word splits | The chunker was never located | LOCATED | `StreamingVadController.swift:38-47,139-153` forces a cut every 5 seconds. That it causes the splits is INFERRED |
| Word splits | The join helper is duplicated in two types | Three types | `TranscriptReconciler.swift:332`, `TranscriptFormatter.swift:186`, `MicTurnNormalizer.swift:174` |
| Meeting chat | 12 KB excerpt cap, undisclosed | Confirmed, left as it is | `MeetingChatRetrieval.swift:81,93`, and the same limit at `MeetingChatClient.swift:141,157`. The operator dropped the disclosure on 2026-12-05 |
| Meeting chat | English-only stop words | Confirmed, existing table missed | `MeetingChatRetrieval.swift:32`. `InsightsWordAnalyzer.swift:45-49` already holds seven languages |

Ideas 2, 4, 5, 6, 7 and 13 are confirmed as the research states them.

**Phase 012 has no research source.** It comes from the operator's request of 2026-12-05. Its facts were read in the tree that day and its codec and logic were compiled and run in a scratch build. The final review then built the whole contract in a scratch copy of the tree and ran its 24 tests. Phase 012's `spec.md` holds them under Facts Checked Against the Source and Measured Behavior.

**Phase 011 has another source.** Its two ideas come from the competitor research in `specs/system/014-competitor-research/research/research.md`, not from packet 009. Their anchors were read in the pinned source on 2026-12-05:

| Item | Research claim | Result | Evidence |
|------|----------------|--------|----------|
| Vocabulary 1 | Dictation applies the dictionary and meetings skip it | Confirmed, three save sites found | `TranscriptionRuntime.swift:1539,1567,1626`. A meeting transcript is saved at `MeetingSession.swift:1025-1031`, `TranscriberController.swift:7193` and `AudioFileImportController.swift:195-215` |
| Vocabulary 1 | Apply the dictionary after chunk reconciliation | Confirmed, one step later | The formatter joins segments into lines at `TranscriptFormatter.swift:97-125`. The plain matcher on a whole transcript loses line breaks and timestamps, measured in a scratch run |
| Vocabulary 4 | The Whisper decode options carry no prompt | Confirmed, anchor moved | The decode call is at `WhisperCppBackend.swift:131`. The research cites line 244, which is the options builder |
| Parakeet boosting | Only a competitor has it | NOT CONFIRMED | FluidAudio 0.17.3 at the pin ships `VocabularyBoostingSession.rescore`. Recorded in phase 011's `decision-record.md` ADR-003 and not built |

**Items judged low in value, with the operator's answers of 2026-12-05**

- **Item 12, folder list ordering.** Refuted. Phase 003 adds a guard test and changes no source line.
- **Item 1, hook exit status.** No wrong status is reachable. Phase 001 still removes the shared variable, which is a few lines in a file the phase edits anyway.
- **Item 15, export overwrite.** Kept. The operator resumes finished meetings, so the overwrite rule stays as a deliberate divergence from upstream. The filing hook still moves each notes export away, so the rule acts while the first file is in the export folder.
- **Item 14 and speaker labeling.** Kept. The patch reuses two upstream shapes from the pinned tree and writes the reason to a log the app always writes. It has one hunk in a file that upstream PRs #642, #644 and #648 rewrite.
- **Item 9, Chime.** Dropped. The operator does not join Chime calls.
- **Item 13, length guard half.** Kept with the language key, because notes sometimes come out in the wrong language. The guard is off by default.
- **Meeting chat.** The stop-word half is kept, because the operator asks chat questions in Dutch and other languages. The cap disclosure is dropped.

---

## CODE CONVENTION CONVERSION

The operator asked for this block on 2026-12-06 and answered two setup questions that day: the scope is the whole forked app under `transcriber-app/`, and the build runs as a swarm of DeepSeek V4.1 Flash at max thinking through `cli-mistral-vibe` and through `cli-opencode` on opencode-go, with no LLM Gateway. In a third brief that day the operator added `cli-devin` on the same model and `cli-codex` on Luna at xhigh on the fast tier, and allowed up to 20 workers at once. Later that day the operator answered questions Q1 to Q8, and this section was written again for the answers. Nothing in it has been built: the planning sessions changed no source file, no patch and no script.

### What "no logic change" means here

A conversion commit may change comments, blank lines, section labels, file names and documents. It may not change a code token, a string literal, the order of declarations, an identifier, a signature or an access level. The one allowed change to a string is a Swift file name that phase 015 renamed. `logic_diff.py` of phase 013 checks this by machine for every commit: Swift, Objective-C and C by comparing the token lists with comments and whitespace removed, Python by comparing `ast.dump` and shell by requiring that every changed line is an inserted comment or blank line outside a heredoc. Every phase still runs the whole filter list and `bash scripts/fork.sh build`.

### Measured size

Counted on 2026-12-06 at commit `dce2325`, with the patches applied.

| What | Files | Lines |
|------|-------|-------|
| Tracked files under `transcriber-app/` | 1,045 | |
| Swift | 713 | 273,225 |
| All code files: Swift, shell, Python, Objective-C and C | 789 | 284,496 |
| Excluded from content changes as vendored or generated | 12 | 5,335 |
| In scope for the comment and structure phases | 777 | 279,161 |
| Swift files that get a new name | 710 | |

The comments today: 3,630 doc comment lines and 3,798 line comments in Swift, of which 1,233 start lowercase and 226 trail a code line. 257 `// MARK:` lines. 12 comment lines name an upstream issue or PR number and 89 hold a history word. 134 Swift files have 500 lines or more and 7 have 3,000 or more. Upstream configures no formatter and no linter. 25 folders hold code and 3 of them have a README.

### Which sk-code rules apply to Swift

sk-code names no Swift surface: `.skilled/skills/sk-code/shared/references/universal/code-quality-standards.md` section 6 says sk-code does not own Swift. The Swift form below is derived from the universal rules, and phase 013 writes it into `transcriber-app/fork/code-conventions.md`. File paths in the Source column are under `.skilled/skills/sk-code/` unless they start with `sk-create-readme`, which is under `.skilled/skills/sk-doc/`.

| Rule | Source | Verdict for Swift | Swift form |
|------|--------|-------------------|------------|
| Component header | `universal-checklist.md` section 2 | Applies, adapted | Three comment lines at the top: a rule line, `// MODULE: <Name>`, a rule line. `Package.swift` keeps `// swift-tools-version` as line 1 and takes the header below it. Existing license and provenance lines stay directly below the header, byte-identical |
| Numbered ALL-CAPS section dividers | `organization-security-and-examples.md` section 2 | Applies, adapted | One line, `// MARK: - 1. IMPORTS`, so the Xcode jump bar keeps working. Only in files of 200 lines or more. The 257 existing `// MARK:` lines take this form |
| Universal section order | `organization-security-and-examples.md` section 2 | Does not apply as an order | The dividers label the order a file already has. Moving a stored property, an enum case or an extension can change memberwise initializers, `CaseIterable` order and layout |
| WHY not WHAT | `code-style-guide.md` section 4 | Applies as written | A comment that repeats the code is deleted. A reason is never invented |
| Capital first letter | `naming-and-commenting.md` section 3 | Applies as written | 1,233 lines today. A comment that starts with an identifier or a directive is left alone |
| Comment on the line before | `naming-and-commenting.md` section 3 | Applies as written | 226 trailing comments move up |
| No commented-out code | `code-quality-standards.md` rule `floor.commented-out-code` | Applies as written | Deleted |
| No ephemeral pointers | `code-style-guide.md` section 4 | Applies as written | 12 lines name an upstream issue or PR number. The number goes and the reason stays |
| Current behavior, not history | `code-style-guide.md` section 4 | Applies as written | 89 candidate lines |
| Three comments per ten lines | `naming-and-commenting.md` section 3 | Applies as an upper bound only | The app holds about 3 comment lines per 100. No comment is added to reach a count |
| Doc comment form | `code-quality-standards.md` rule `floor.documentation` | Left to the surface | The 3,630 `///` lines stay. No doc comment is added in bulk |
| Identifier naming | `naming-and-commenting.md` section 2 | Does not apply | Swift already uses camelCase and PascalCase. A renamed identifier is an API change, and `UPPER_SNAKE` constants are not Swift |
| File names in kebab-case | `typescript/style-guide/overview-strict-and-naming.md` and the shell quick reference | Applies to Swift, by the operator's answer to question Q2 | Every Swift file is renamed to kebab-case in phase 015. `main.swift` and `Package.swift` keep their names, because the toolchain looks for them. Type names do not change |
| Split a file past 500 lines | `organization-security-and-examples.md` section 2 | Does not apply | 134 Swift files pass 500 lines and 7 pass 3,000. A split moves `private` and `fileprivate` members, which changes an interface |
| Formatter and line length | `code-style-guide.md` section 5 | Does not apply | Upstream configures no formatter. None is run |
| Tests under a `tests/` tree, no `__x__` folders | `directory-and-test-conventions.md` section 3 | Already met | SwiftPM keeps tests under `Tests/`. No such folder exists |
| README in every code folder | `sk-create-readme/SKILL.md` section 6 and `directory-and-test-conventions.md` section 3 | Applies as written | Phase 021. 19 folders lack one |
| Architecture document | `sk-create-readme/assets/architecture-template.md` | Applies, adapted | The template is for a skill package. Its eight fixed sections are used for `transcriber-app/ARCHITECTURE.md` |
| Shell header, dividers and strict mode | `shell/style-guide/overview-structure-and-naming.md` section 2 | Header and dividers apply. Strict mode and the shebang do not | A comment is inserted. `set -euo pipefail` and a changed shebang would change what 6 of the 41 scripts do |
| Python header and docstring | `python/style-guide.md` | The header applies. The docstring does not | A new docstring changes `__doc__`, which a script can print |

### The fork model from phase 014 on

By the operator's answer to question Q1, `The tree becomes the source`.

- `transcriber-app/` is the source of the fork. It is edited directly, and every change is a commit on `main`.
- `transcriber-app/fork/UPSTREAM.json` keeps `tag` and `commit`. They now name the upstream base: the release the tree last took in, and the base of every later three-way merge. Four keys are added: `model`, `source_since`, `last_generated_commit` and `patches_last_commit`.
- The patch folder `transcriber-app/fork/patches/` is deleted in phase 014, after the last proof that reads it. The patch files stay in git history as the record of the feature changes against `v0.8.6`, and `UPSTREAM.json` names the last commit that holds them as `patches_last_commit`.
- `settings.json` stays as it is. `markers.json` keeps every literal and is keyed by feature name, the patch file name without its number and ending. `transcriber-app/fork/features.tsv` lists the fork features with their old patch numbers. The build still reads the built app for every marker and every setting, so the marker check still proves that each fork feature is in the binary.
- The authoring clone is retired. A phase works in a throwaway work copy seeded from the tree, under `~/Library/Caches/transcriber-fork/work/`, and `land` applies its proven diff to the tree.
- `transcriber-app/fork/conversion/fork-delta.txt` lists the code files whose logic differs from the upstream base. It says what the fork changes, which the patches said before, and `delta_check` compares the tree with it at any time.
- `scripts/fork.sh` keeps its four commands. `repin` refuses from phase 014 and becomes a three-way merge in phase 025.
- Goal decisions D1 and D2 were amended for this on 2026-12-06. D1 no longer says that `transcriber-app/` takes no hand edit. D2 no longer freezes `fork.sh`.

### What changes in `scripts/fork.sh`

`scripts/` is out of scope as a conversion target. The operator put the changes that the source-tree model forces in scope and asked that they be named. Phase 014 makes the first set and phase 025 the second.

- **`scripts/fork.sh`, the changes this model forces.** Nothing else in the script changes.
  1. The header comment. `Edit a patch, never the tree` goes. The new text says that `transcriber-app/` is the source of the fork, that `UPSTREAM.json` names the upstream release it was last merged with and that the patch files were deleted and live in git history.
  2. `cmd_repin`. Its body is replaced by one refusal with exit 2: `the tree is the source of the fork. Rebuilding it from upstream and the patches would delete every change made since. To take an upstream release, see transcriber-app/fork/README.md section 4.` The old body would regenerate the tree and destroy the conversion, so it cannot stay. Phase 025 gives `repin` its new body, a three-way merge.
  3. `swap_tree`. Removed, because only the old `repin` called it. Phase 025 adds what the new one needs.
  4. `cmd_status`. The first line becomes `base      <tag> (<commit>), tree is the source, <n> fork feature marker(s), <m> removed path(s)`, where `<n>` is the number of keys of `markers.json`. The line for a newer release becomes `upstream  <tag> available: see transcriber-app/fork/README.md section 4`.
  5. `verify_markers`. The check is unchanged. Two messages change their wording from `patch` to `fork feature`: the empty-map message and the missing-marker message.
  6. The comment above `TEST_FILTERS` and the comment above `MARKERS_FILE` say `change` and `fork feature` where they said `patch`.
  7. The usage line and the exit code list in the header say what `repin` does now.
  8. `PATCH_DIR` and `patch_files` are removed. After changes 2 to 4 nothing calls them: the old `repin` and the old status line were their only readers.
  9. The comment inside `verify_markers` that says an entry counts `whether or not its patch sits in the folder` says that the built app is the evidence for each fork feature.
- **The patch folder is deleted in this phase.** The operator answered on 2026-12-06: `Delete the old patches`. `git rm -r transcriber-app/fork/patches` runs after the provenance check and the cross-check of the delta file, since both read the patches one last time. The number of patch files is read at run time. It was 14 on 2026-12-06, and the dictionary corpora that land before phase 013 add more. The commit before this phase's commit is the last one that holds the files. Its id goes into `UPSTREAM.json` as `patches_last_commit`, and `git show <id>:transcriber-app/fork/patches/<name>` prints any of them.
- **`transcriber-app/fork/features.tsv`.** Written before the deletion, one row per patch file, in file order, with three tab-separated columns: `name`, `number` and `kind`. `name` is the patch file name without its number and without `.patch`, so `0003-harden-meeting-hook-runner.patch` gives `harden-meeting-hook-runner`. `number` is the old four-digit number, kept as a historical id. `kind` is `feature`, `docs` or `tests`. It is the list of what the fork carries. The fork README shows it as its feature table, and a change that lands after this phase adds its own row with `-` as number.
- **`markers.json` is keyed by feature name.** Each key loses its number and its `.patch` ending by the same rule, and each literal stays byte for byte. The rewrite is one `python3` command, and a second one proves that the list of literals is identical to the one of the commit before and that every key is a `name` of `features.tsv`. `verify_markers` reads a name and a literal from the file and never looked at the patch folder, so its code does not change: for every key it still requires the literal in a file of the built app's `Contents/MacOS/`, and the build still ends with `fork markers`. A patch that only adds tests or docs has no marker, as before.
- **What stays byte-identical in `fork.sh`.** `sync_build_src`, `run_tests`, `verify_app`, `cmd_build` and `cmd_install`, and the `ok` line of the build: `signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers`.
- **What the build's checks mean now.** Signature, bundle id, empty update feed, LocalVQE runtime and fork settings read the built app and never read a patch, so their meaning is unchanged. The marker check proved that each patch landed in the binary. It now proves that each fork feature is still in the binary, which is the same test on the same literals and matters most after an upstream merge. The keys of `markers.json` stay the patch file names, as labels of the features.
- **The equal check for what is lost.** Under the patch model the patches said what the fork changes. `transcriber-app/fork/conversion/fork-delta.txt` takes that place: the code files whose logic differs from the upstream base, written by `logic_diff.py` in folder mode. `delta_check` compares the tree with it at any time, through the rename map, and comments do not show in it.
- **The new `cmd_repin`.** `fork.sh repin [latest|<tag>] [--no-test] [--resume]`. It keeps the old shape: a rehearsal outside the repository first, and this repository changes only after the rehearsal is clean.
  1. Refuse with exit 2 when `git status --porcelain -- transcriber-app` prints anything.
  2. Resolve the target. When it equals `tag` in `UPSTREAM.json`, print `Already at <tag>.` and return 0.
  3. Rehearsal folder `${CACHE}/repin-<target>`: a shallow clone of upstream at the target with the base tag fetched, and a copy of the whole tree, `fork/` included.
  4. Run `upstream_merge.py` on the copy. With conflicts: print the report, print `Nothing in this repo changed.` and the line `Resolve the markers in <copy>, then run: fork.sh repin <target> --resume`, and exit 1.
  5. With `--resume`: skip steps 3 and 4, and refuse when a file of the report still holds a line that starts with a conflict marker.
  6. Run `apply_mechanical.py` on the added Swift files, so each has its header, and `kebab_names.py rewrite` on the files upstream changed, so an upstream line that names a file by its upstream name gets the name it has here.
  7. Fidelity check. `logic_diff.py --old-dir <upstream at the target> --new-dir <copy> --renames <new map> --write <rehearsal>/delta-after.txt`. Every line of that list must be in `fork-delta.txt` or be a file of the report. Any other line means an upstream change was lost or mangled, and the run dies with the path. Lines that left the list are printed: upstream took in what the fork had changed.
  8. In the copy: move `tag`, `commit` and `pinned_on` in `UPSTREAM.json`, save the new `renames.json` and save `delta-after.txt` as `fork-delta.txt`.
  9. Swap the copy into `transcriber-app/` with `swap_tree`, which comes back for this.
  10. Run the gate list unless `--no-test` was given. Print the next steps: `convention_check.py` for the count of new comment lines to convert, `fork.sh build`, `fork.sh install` with Skilled Transcriber closed, then commit.
- **What does not change in `fork.sh`.** `sync_build_src`, `run_tests`, `verify_app`, `verify_markers`, `cmd_build`, `cmd_install` and `cmd_status` but for one line: a newer release prints `fork.sh repin latest` again.
- **What the build proves after an update.** The marker check reads the built binary for the literal of each fork feature. After a merge it is the proof that no feature was merged away. The settings check does the same for the fork's settings.

### File names in kebab-case

By the operator's answer to question Q2, `Kebab-case every Swift file`. Phase 015 does it, before any comment phase, so the swarm of the later phases works on final paths and never holds a file that is being renamed.

- **Kebab rule.** It works on the stem. The `.swift` ending stays.
  1. `main.swift` and `Package.swift` keep their names. The compiler treats `main.swift` as the entry point and SwiftPM looks for `Package.swift`.
  2. A `+` splits the stem into parts. Each part is converted alone and the `+` stays: `TranscriberController+DictationFormatting` becomes `transcriber-controller+dictation-formatting`.
  3. An underscore becomes a hyphen: `benchmark_dictation_startup` becomes `benchmark-dictation-startup`.
  4. A run of capitals is one word. When a lowercase letter follows the run, its last capital starts the next word: `TranscriberCLITests` becomes `transcriber-cli-tests`, `AIActivityRow` becomes `ai-activity-row`, `MedASRFrontend` becomes `med-asr-frontend` and `LLM` becomes `llm`.
  5. A capital after a lowercase letter or a digit starts a new word: `AppState` becomes `app-state` and `Qwen3AsrConfig` becomes `qwen3-asr-config`.
  6. A digit never starts a word. It stays with the letters before it: `Nemotron35ModelStore` becomes `nemotron35-model-store` and `TranscriberCleanupV2Prompt` becomes `transcriber-cleanup-v2-prompt`.
  7. Everything is lowercased. A stem of one word only changes case: `Models` becomes `models`.
  8. Six brand words stay whole. Before the stem is split, each is read as one word: `ICloud` as `icloud`, `ChatGPT` as `chatgpt`, `CoreML` as `coreml`, `OpenAI` as `openai`, `LiteRT` as `litert` and `RoPE` as `rope`. So `ICloudSyncCallbackDeadlineTests` becomes `icloud-sync-callback-deadline-tests`, `ChatGPTCodexTransportTests` becomes `chatgpt-codex-transport-tests`, `BodhanCoreML` becomes `bodhan-coreml`, `OpenAIAPISettings` becomes `openai-api-settings`, `Gemma4LiteRTBackend` becomes `gemma4-litert-backend` and `Qwen3RoPE` becomes `qwen3-rope`. The list is exact and matches by case. The operator chose a short list on 2026-12-06. These six are the words whose capitals split a name wrongly: without the list the results are `icloud`, `chatgpt`, `core-ml`, `open-aiapi`, `lite-rt` and `ro-pe`. A brand word that splits at its own word border, such as `OpenRouter` or `FluidAudio`, is not on the list. The list stands in `transcriber-app/fork/code-conventions.md` and in `kebab_names.py` as one constant, and a test holds the twelve file names it changes.

Measured on 2026-12-06 with the rule above over all 713 tracked Swift files:

| What | Count |
|------|-------|
| Files renamed | 710 |
| Files that keep their name: `main.swift` once and `Package.swift` twice | 3 |
| Two files with one name in a folder, compared without case | 0 |
| Two files with one base name in a SwiftPM target | 0 |
| A new name that another tracked file holds | 0 |
| Renames that change case only: `LLM.swift` and `Models.swift` | 2 |
| Mentions of an old file name outside the frozen patches | 262, in about 45 files |

- **It compiles.** A scratch SwiftPM package with the files `qwen3-asr-config.swift` and `controller+dictation-formatting.swift` built and ran on this Mac on 2026-12-06, with a private type of one name in both files, a `#Preview` and an `exclude` entry. The whole app was not built in planning.
- **`Package.swift` keeps its name**, next to `main.swift`. The operator named `main.swift`. SwiftPM finds a package by the exact name `Package.swift`, so planning added it.
- **Vendored and generated Swift files are renamed too**, since the answer says every Swift file. Their content stays untouched, by the answer to question Q8.
- **History stays readable.** The files are moved with `git mv` in one commit that changes no content, so git records each as a pure rename and `git log --follow` reads through it. The references change in a second commit. The first commit does not build on its own, and both are pushed together.
- **Case-only renames.** This disk does not tell case apart. `kebab_names.py apply` moves such a file in two steps, and the build copy's source folders are emptied once so the copy holds the new names. A scratch test on this disk showed git recording `Models.swift` to `models.swift` as `R100`.
- **References.** The test list in `Package.swift`, four test suites that open source files, build scripts that compile single files, CI workflows and documents. `kebab_names.py rewrite` replaces a name only as a whole word. Two read-only workers hunt for names a search cannot see. The 19 uses of `#filePath` take a folder or read their own file, and folders are not renamed.

**Folder names under `native/`, phase 028.** On 2026-12-07 the operator decided that no folder under `transcriber-app/native` may hold a capital letter, with the answer `Rename all, new phase`. Phase 028 does it after phase 020 and before phase 021. What the paragraph above says about folders describes phase 015 and stays as its record.

- **Rule.** A folder name that holds a capital gets the name the kebab rule gives it: `TranscriberNative` becomes `transcriber-native`, `Sources` becomes `sources`, `TranscriberCore` becomes `transcriber-core` and `Qwen3ASR` becomes `qwen3-asr`. 36 of the 46 folders are renamed, with no exception, and 815 tracked files move. Swift module, target, product and package names stay, and so does every file name.
- **Manifests.** Every SwiftPM target names its folder with `path:`. SwiftPM takes the identity of a local package from its folder name, so the one product line names `package: "ai-elements-swift"`. `project.yml` follows.
- **No case-only rename.** Each of the four top folders gains a hyphen, so every file moves into a folder that does not exist yet.
- **Two commits**, as in phase 015: 815 pure moves, then the references.
- **Rename map.** `renames.json` grows from 712 to 857 entries: every tracked file under `native/` and every renamed folder. `logic_diff.py` then accepts a path that differs only by folder names. `fork-delta.txt` grows from 68 to 69 lines, by the manifest of the UI package.
- **Bundled folders.** Six renamed folders ship inside resource bundles, and four string literals in three app sources follow them.
- **Notice lines.** Ten license and notice lines name a renamed folder. By the operator's answer of 2026-12-07 only the folder path in them changes, and license text stays byte for byte. That adds three `NOTICE` files and `ai-icon.swift` to the rewrite, 63 files in all.
- **Rehearsed in planning** in a throwaway copy: `applied=815`, `rewritten=59 replacements=197 hand=42`, `path_only=ok files=59`, `logic_changes=0 files_checked=815` for the moves and `delta=same files=69`. The main package was not built in planning.

### Phases, slices and workers

Sizes are measured. Slice counts are estimates at about 3,000 lines per slice, and phase 013 measures the real pace in a pilot.

| Phase | Carried as | Size | `go` | `vibe` | `devin` | `codex` | Work units |
|-------|------------|------|------|--------|---------|---------|------------|
| 013 | 1 commit, fork layer only | 9 new fork-layer files | 1 | 1 | 1 | 1 | 2 pilot slices and 5 tool files |
| 014 | 1 commit | `fork.sh`, pin file, README | 1 | 1 | 0 | 1 | 2 scratch files |
| 015 | 2 commits | 710 renamed, about 45 with references | 1 | 1 | 1 | 0 | no edit slice |
| 016 | 1 commit | 170 files, 35,292 lines | 5 | 4 | 4 | 0 | about 13 slices, one wave |
| 017 | 1 commit | 148 files, 50,631 lines | 6 | 6 | 6 | 0 | about 18 slices, one wave |
| 018 | 1 commit | 106 files, 56,562 lines | 6 | 6 | 6 | 0 | about 19 slices, one wave plus the long file |
| 019 | 1 commit | 108 files, 34,373 lines | 4 | 4 | 4 | 0 | about 12 slices, one wave |
| 020 | 1 commit | 247 files, 103,127 lines | 7 | 7 | 6 | 0 | about 35 slices, two waves |
| 028 | 2 commits | 815 moved, 59 with path edits | 2 | 2 | 2 | 0 | no edit slice, three read-only hunts by two routes each. Runs after 020 |
| 021 | 1 commit | 20 new documents | 7 | 6 | 6 | 1 | 20 documents, one wave after the first README |
| 022 | 1 commit | about 179 new files | 7 | 7 | 6 | 0 | about 26 slices, two waves |
| 023 | 1 commit | about 179 new files | 7 | 7 | 6 | 0 | about 26 slices, two waves |
| 024 | 1 commit | 12 new files | 2 | 1 | 1 | 1 | 4 slices of 3 scenarios |
| 025 | 1 commit | 2 new tool files, `fork.sh` | 1 | 1 | 1 | 1 | 3 scratch files |
| 029 | 1 commit | `fork.sh` and 5 documents | 0 | 0 | 0 | 0 | no worker. Builds share one cache and the edit is small. Runs after 025 |
| 026 | 1 commit, docs only | checks and a drill | 1 | 1 | 1 | 0 | 3 drill files |

Why these counts. Workers follow the independent slices of a phase, with a cap of 20 by the operator's word of 2026-12-06. Phases 013 to 015, 025 and 026 have two to four units of work, so more workers would only wait. Phases 016 to 019 have 12 to 19 slices and run them in one wave. Phases 020, 022 and 023 have 26 to 35 slices and run two waves of 20. `codex` writes the tools where a logic error costs most and reads other workers' output. It takes no bulk slice, since its prose needs a second reader. In phases 016 to 020 it is that second reader for the other routes: the 0 in its column counts writers. No route documents a rate limit, so the first wave of a phase starts half its workers.


How two workers never touch the same file:

- `plan_slices.py` assigns every file of a phase to exactly one slice and every slice to one route. `plan_slices.py verify` prints `slices-ok` only when that holds.
- Each slice gets its own git worktree of the work copy, under `~/Library/Caches/transcriber-fork/work/wt/`. A worker sees only that worktree, never this repository.
- `slice_merge` refuses a slice that changed a file outside its list.
- `controller.swift` is one slice of its own. Its six runs go one after another from the same worker.
- Phases never overlap in time. The next phase starts after the commit of the one before, so the tree never holds the uncommitted work of two phases.
- The renames come first and are made by a script, not by the swarm. No comment worker ever holds a file that is being renamed.

How the build stays green: a worker runs no shell command. The orchestrator runs `slice_check` on every slice, has a different model read its reworded comments in phases 016 to 020, merges it into the work copy, runs the whole filter list against the work copy, lands the change in the tree, runs the whole list from the tree and then `bash scripts/fork.sh build`. A slice that fails its check is retried once on another route. A second failure leaves its files with the mechanical layer only.

Proof per phase: `logic_diff.py` prints `logic_changes=0` for the change, `delta_check` prints `delta=same` for the tree against the upstream base, the whole-list `swift test` passes with the baseline counts and `bash scripts/fork.sh build` ends with its `ok` line.

Rollback per phase: before the commit, `git restore --staged --worktree -- transcriber-app` and the removal of new untracked files. After the commit, `git revert` of the commit ids in the phase's `scratch/commit.txt`, on the operator's go-ahead, newest phase first. The comment phases change disjoint files and revert alone. The renames of phase 015 revert after them. A revert of phase 014 brings the patch model back and is safe only while no later phase has landed.

### Dispatch contracts

The operator named four routes on 2026-12-06: DeepSeek Flash at max through `cli-opencode` on opencode-go, through `cli-mistral-vibe` and through `cli-devin`, and Luna at xhigh on the fast tier through `cli-codex`. The LLM Gateway stays out. Every model id below was read from the CLI's own model list that day.

- `go`: `opencode --version` printed `opencode v2.4.5`. `opencode models --standalone` lists `opencode-go/deepseek-v4.1-flash`. Read-only canary and edit canary passed.
- `vibe`: `vibe --version` printed `vibe 3.2.1`. The alias `deepseek-flash` resolves to `deepseek-v4-1-flash-1017`. Read-only canary and edit canary passed.
- `devin`: `devin 3000.16.16`. `devin models list` shows one DeepSeek id, `deepseek-v4-1-flash-1017-max`, with the max tier in the id. The read-only canary exited 0 and replied `CANARY-DEVIN-OK`. It needs `--respect-workspace-trust false`. The edit shape was read and not run.
- `codex`: `codex-cli 0.174.0`. `codex debug models` lists two Lunas, `gpt-6-luna` and `gpt-5.6-luna`. The operator chose `gpt-6-luna`, the pin of the skill, on 2026-12-06. The read-only canary exited 0 and replied `CANARY-CODEX-OK`, with effort `xhigh` and service tier `priority` in its session record. The edit shape was read and not run.
- No canary prompt held a file of this repository.
- Each phase's `plan.md` has a section Orchestration and Delegation with its own worker split. The rules below are the same in every phase.

**Who orchestrates.** One orchestrating session, the model the operator named for planning and orchestration. It owns the slice plan, every check, every merge, `land` and the report. It delegates edits and read-only hunts. It never delegates a judgement about scope.

**How a handback is verified.** The rule file says in section 5: "Do not read the exit status as the verdict." For every slice the orchestrator reads the completion mark of the route, then `git -C "$W/<slice>" status --porcelain` for files outside the list, then the diff, then the check of the phase: `slice_check` for code, the validator and the name check for documents. A worker's own claim of success counts for nothing.

**Retry and reassignment.** Section 5 again: "Re-dispatch with the brief corrected for what the failure revealed, or record the failure as the finding". A slice that fails its check is reset and dispatched once more on another route, with the checker's lines in the brief. A second failure is recorded: code files keep the mechanical layer only, and a document is written by the orchestrator in its short form. When a route runs out of quota or stalls, its open slices go back into the queue and the other DeepSeek routes take them in turn, in the order `go`, `vibe`, `devin`. A route counts as out when it prints `402`, prints `429` twice or writes nothing to `stdout.log` for ten minutes, since `opencode` retries a `429` without a word. That worker is stopped by its own PID. When all three DeepSeek routes are out the phase stops and reports. `codex` takes an overflow slice only under the review rule below. The LLM Gateway is never used.

**Codex and prose.** Any comment, README, catalog entry or scenario text that `codex` wrote is read by a worker on a DeepSeek route, read-only, before the slice is merged. Its findings go back into one corrected dispatch. Every Codex dispatch passes `-c service_tier="fast"`.

**Second reader.** A worker can reword a comment so that it says something else, and neither `logic_diff.py` nor `convention_check.py` sees that. The pilot of phase 013 showed it. By the operator's answer of 2026-12-06, in phases 016 to 020 the reworded comments of every slice are read by a different model than the one that wrote them, for changed meaning only. `go`, `vibe` and `devin` run the same model, so a slice from one of them is read on `codex`, and a slice `codex` wrote is read on `go`. The read comes after `slice_check` and before `slice_merge`. The reader gets the comment-only diff of the slice and a list of its reworded comments in a fresh folder. It returns one line per comment: `same`, or `changed` with what differs. The orchestrator does not trust the reader's exit status. It checks that every listed comment has one verdict, that a control comment whose meaning it changed itself came back as `changed` and that the slice is untouched. A `changed` comment is rewritten once by its writer's route and read again. A second `changed` puts it back to its original wording. Each of those five plans carries the full rule under the same heading, and `scratch/reader.tsv` of the phase is the record.

**Parallelism on this Mac.** Up to 20 workers may run at once, by the operator's word of 2026-12-06. Workers only read and edit text, so they are cheap here. The slice checks are Python and run up to 8 at once. A whole-list `swift test` and a release build are heavy and share `$C/src` and `$C/spm`, so exactly one of them runs at a time, always by the orchestrator, never while another fork command runs. No route has a documented rate limit, so the wave size is a starting value: the first wave of a phase starts half its workers, and the rest follow when no route reports a limit in the first five minutes.

**Never delegated.** Commits, pushes, installs, `bash scripts/fork.sh` in any form, `land`, the gate, the build, the delta check, the review verdict and every decision that is the operator's. Section 7 of the rule file: "The delegate inherits your frozen scope and cannot widen it." and "Widening scope is the operator's call, and delegating did not transfer that." 

**Dispatch shapes, one per route.** `$SLICE` is the slice id, `$PROMPT_FILE` holds the brief and `$RUN` is a fresh folder from `mktemp -d` outside every checkout. Every dispatch reads `</dev/null`, runs in the background and has its PID and run folder written to `scratch/dispatch.tsv`.

Route `go`, DeepSeek V4.1 Flash at max through `cli-opencode` on opencode-go:

```bash
cd "$W/$SLICE" && PWD="$W/$SLICE" SYSTEM_SPEC_GATE_ENFORCE=0 AI_SESSION_CHILD=1 opencode run --standalone -m 'opencode-go/deepseek-v4.1-flash#max' --format json "$(cat "$PROMPT_FILE")" </dev/null > "$RUN/stdout.log" 2> "$RUN/stderr.log"
```

Route `vibe`, the same model through `cli-mistral-vibe`:

```bash
R="$(dirname "$(cd .vibe && pwd -P)")"
mkdir -p "$RUN/.vibe-home" && cp "$R/.vibe/config.toml" "$RUN/.vibe-home/config.toml" && cd "$RUN" && node "$R/.vibe/plugins/repo-guards/render-home-hooks.cjs" "$RUN/.vibe-home" && MISTRAL_API_KEY="$(/usr/bin/security find-generic-password -s ai.mistral.vibe -a MISTRAL_API_KEY -w)" AI_SESSION_CHILD=1 VIBE_HOME="$RUN/.vibe-home" vibe -p "$(cat "$PROMPT_FILE")" --model deepseek-flash --add-dir "$W/$SLICE" --output-dir "$RUN/out" </dev/null > "$RUN/stdout.log" 2> "$RUN/stderr.log"
```

Route `devin`, the same model through `cli-devin`:

```bash
cd "$W/$SLICE" && AI_SESSION_CHILD=1 SYSTEM_SPEC_GATE_ENFORCE=0 devin -p --model deepseek-v4-1-flash-1017-max --permission-mode accept-edits --respect-workspace-trust false -- "$(cat "$PROMPT_FILE")" </dev/null > "$RUN/stdout.log" 2> "$RUN/stderr.log"
```

Route `codex`, `gpt-6-luna` at xhigh on the fast service tier through `cli-codex`:

```bash
codex exec --model gpt-6-luna -c model_reasoning_effort="xhigh" -c service_tier="fast" -c approval_policy=never --sandbox workspace-write -C "$W/$SLICE" --skip-git-repo-check --json -o "$RUN/last.txt" "$(cat "$PROMPT_FILE")" </dev/null > "$RUN/stdout.log" 2> "$RUN/stderr.log"
```

What was run on 2026-12-06 and what was only read:

- `go` and `vibe`: a read-only canary and a one-line edit in a throwaway git folder each. Both finished.
- `devin`: `devin 3000.16.16`. A read-only canary with `--permission-mode auto` exited 0 and replied `CANARY-DEVIN-OK`. `devin models list` shows `deepseek-v4-1-flash-1017-max`. The max thinking tier is part of that id. The edit shape above, with `accept-edits`, was read from the skill and not run. The skill warns that this mode can exit 0 having written nothing.
- `codex`: `codex-cli 0.174.0`. A read-only canary exited 0 and replied `CANARY-CODEX-OK`, and its session record shows `gpt-6-luna`, effort `xhigh` and service tier `priority`, which is the fast tier. The CLI lists two models named Luna, `gpt-6-luna` and `gpt-5.6-luna`. The skill pins the first, and the operator chose `gpt-6-luna` on 2026-12-06, answer N1 of `../spec.md`. The `workspace-write` shape above was read and not run. Codex cannot be kept from the shell. Its sandbox limits where it writes.
- Before `devin` or `codex` joins a wave, phase 013 runs one edit canary on each in a throwaway git folder. A route that fails it stays out and its share goes to the others.

Completion marks: `go` exits 0 and the last `step_finish` event reads `reason` `stop`. `vibe` records `exit_code` 0 and `outcome` `finished` in `$RUN/out/export.json`. `devin` exits after one turn. `codex` exits and emits `turn.completed`. For every route the exit status is not the verdict: the orchestrator reads the diff of the slice.

**The brief.** Every worker prompt has these parts in this order, as `.skilled/repo-rules/delegation-and-orchestration.md` section 3 asks: "the files and symbols to read, with paths", "the constraint that must hold" and "the format of the return".

1. The child preamble of `.skilled/skills/cli-external-orchestration/shared/references/child-dispatch-preamble.md`, with the slice worktree as the repository root.
2. A role block of six lines. It says: you work in a throwaway copy of a Swift app, you change no logic, you run no shell command and you ignore the build instructions of that copy's own `AGENTS.md`. This replaces the inlined agent persona. The reason is declared here as the skill asks: the task is a mechanical conversion in a throwaway copy outside this repository.
3. The task text: what to change and what a finished file looks like.
4. The file list of the slice under the literal heading `ALLOWED WRITE PATHS`. Section 2.2 of the rule file: "Bind the write authority. Say where the delegate may write before it starts."
5. The convention rules, named by path and inlined whole, because the worker sees only its slice worktree: `transcriber-app/fork/code-conventions.md` for code, or the sk-doc template of the phase for documents.
6. The verify command the orchestrator will run on the handback, so the worker knows the bar: the `slice_check` line or the validator line of the phase. The worker does not run it.
7. The literal heading `BANNED OPERATIONS` with: shell commands, renames, new files outside the list, deleted files, moved declarations, changed code tokens, changed string literals, changed license or attribution lines, commits, pushes and network calls.
8. The return format: the list of files read, the list of files changed and the single word DONE. The brief holds no preferred conclusion and no private data.

**Short deep review.** Before the commit question the phase gets one fan-out review in `specs/system/013-phase-reviews`, as the earlier phases did: two lineages with three iterations each, in a new `review/013-phase-reviews-pt-<NN>` part. The lineages are `cli-opencode` on `opencode-go/deepseek-v4.1-flash` at max and `cli-mistral-vibe` on `deepseek-flash`. The config line is `{"executors":[{"kind":"cli-opencode","model":"opencode-go/deepseek-v4.1-flash","reasoningEffort":"max","iterations":3,"count":1,"label":"go"},{"kind":"cli-mistral-vibe","model":"deepseek-flash","iterations":3,"count":1,"label":"vibe"}],"concurrency":2}`. Earlier reviews ran `cli-pi` on the LLM Gateway as the first lineage. The operator ruled that route out for this work, so the first lineage moves to `cli-opencode`. The review reads the landed diff of the phase, `git diff HEAD -- transcriber-app scripts/fork.sh` before the commit, and changes no file. Its focus is a logic change by accident, a lost license or attribution line, a comment that now says something the code does not do and a file a worker skipped. A diff of this size is reviewed by sample: every file the checker printed a warning for, every file with a license line and one file in ten picked with a fixed seed.

### Feature catalog, manual testing playbook and conversation scenarios

The operator asked for these on 2026-12-06: "Also we need manual testing scenario's, manual conversation scenarios, and feature catalogs". The answers that day: coverage is the whole Skilled Transcriber app, a conversation scenario is a chat with this repository's meeting agent skill, and the work is placed as extra phases after the READMEs.

| Artifact | Where | Why there |
|----------|-------|-----------|
| App feature catalog | `transcriber-app/feature-catalog/` | It describes app code and is checked against it by a relative path. It moves with the tree in a merge |
| App manual testing playbook | `transcriber-app/manual-testing-playbook/` | Next to the catalog it links to, with the same folders and file names |
| Conversation scenarios | `manual-testing-playbook/conversations/`, in the skill's playbook at the root | They test the skill. sk-doc defines a conversation as a style of scenario inside a playbook, and the skill already has a playbook and a catalog |
| Run records | `benchmark/reports/<dated-run-label>/` at the root | The sk-doc rule names that folder, and the skill's playbook uses it today. A record holds an id, a verdict and one line of reason |

What sk-doc gives and what it does not:

- A contract for catalogs, `.skilled/skills/sk-doc/sk-create-feature-catalog/SKILL.md`, and one for playbooks, `.skilled/skills/sk-doc/sk-create-manual-testing-playbook/SKILL.md`. The commands under `.skilled/commands/create/` only route to them.
- A contract for conversation scenarios. It is not a skill of its own. It is the second scenario style of the playbook skill, in `references/conversation-scenarios.md`, with its own template.
- No rule that an anchor names a line. The `file:line` proof is this project's own, through `check_catalog_anchors.py`.
- Validators that were written for a skill folder. Whether they accept `transcriber-app/` was not tried. Phases 022 and 023 try first and fall back to `validate_document.py` per file plus the project checkers.

Size. A reading of the code on 2026-12-06 found about 175 user-visible features in 16 groups: dictation 10, transcription models 16, meeting recording 12, detection and calendar 11, meetings library 10, summaries and templates 14, meeting chat 10, dictionary 9, transcript cleanup 8, search and insights 9, screen memory 9, typing suggestions 4, computer use 4, export and hooks 8, the 21 `transcriber-cli` leaf commands and app shell and settings 20. The fork touched 20 of them: 10 added and 10 changed. The numbers are an estimate. Phase 022 builds the real inventory from three independent readings before any entry is written.

Slices. The catalog comes first, since every scenario links to an entry. Each takes about 26 slices of at most eight files of one category, in two waves of 20 workers. The conversation scenarios take 4 slices of 3.

Every app scenario states its needs, from `recording`, `calendar-event`, `network-backend`, `api-key`, `model-download`, `permission` or `none`, then its preconditions, steps, expected result and one sentence or more that says what counts as a fail. Fixtures are invented. No scenario uses an existing meeting, and no step writes the database other than through the app or `transcriber-cli`. Every conversation script answers no where the skill asks for a yes, so no run changes the library.

Proof. The sk-doc validators, `check_catalog_anchors.py` at `violations=0`, `check_playbook_scenarios.py` at `violations=0` and a sample the operator runs by hand at install point E: 40 app scenarios, which are every fork-added and every fork-changed feature, 20 by the planning count, and 20 upstream ones from all 16 groups, plus 6 conversations. A `FAIL` blocks the last commit until it is known whether the scenario or the app is wrong.

The upstream part of the sample: one scenario from each of the 16 groups, and a second one from transcription models, summaries and templates, the `transcriber-cli` commands and app shell and settings. The six conversations are status, the daily recap, filing, the notes edit and both refusals.

### Taking an upstream release afterwards

Plainly: an upstream update gets harder and slower. It does not break.

- **The procedure, as the fork README states it in section 4.**
  1. Commit everything under `transcriber-app/`. Run `bash scripts/fork.sh repin latest`.
  2. On conflicts, open each file of the report in the rehearsal copy. A conflict in a comment or a header takes upstream's code and the converted comment. A conflict in a fork feature is solved as it was under the patch model: keep the feature, take upstream's change around it. The frozen patch of that feature shows what the feature changed.
  3. Run `bash scripts/fork.sh repin <tag> --resume`. It names the new files, rewrites file names in upstream's new lines, runs the fidelity check, moves the base and swaps the tree in.
  4. Convert the comments upstream brought: `convention_check.py` counts them, `apply_mechanical.py` does the mechanical layer and one swarm slice does the rest, proven by `logic_diff.py`.
  5. Write the READMEs of folders whose files changed again.
  6. `bash scripts/fork.sh build`, then quit Skilled Transcriber and `bash scripts/fork.sh install`, then commit.
- **What stays manual.** Resolving conflict hunks. Upstream documents and scripts that mention a file in a way the rewrite cannot see. A new upstream target in `Package.swift`, which needs its README and its `exclude` entry. An upstream change to a vendored file whose license line moved.

Measured in planning on 2026-12-06, with a shallow clone of upstream at `v0.8.6` and at `main`:

| What | Count |
|------|-------|
| Files upstream changed since the base | 332: 240 modified, 78 added, 13 renamed, 1 deleted |
| Modified Swift files, all of which the tree holds | 201 |
| Of those, untouched by the fork today | 178 |
| Three-way merge conflicts with the tree as it is today | 14 files, 34 hunks |
| Conflicts with a simulated conversion: header, capital, trailing comment and numbered labels | 39 files, 67 hunks |
| New upstream Swift files that need a kebab-case name and a header | 41 |
| Upstream renames of Swift files to replay through the map | 11 |

- **What the conversion adds.** About 25 more conflicted files, most with one hunk in a comment. The simulation leaves out the swarm's comment rewrites, so the real number is somewhat higher. The 14 files with 34 hunks are the fork's feature conflicts, which exist today under the patch model as well.
- **What the renames add.** No conflict of their own, because the map finds each file. They add the naming of new files, the replay of upstream renames and the rewrite of file names in upstream's new lines, all by script. What stays by hand is in the procedure above.
- **What the folder renames of phase 028 add.** Upstream still spells the folders with capitals. A changed file is found through the map, which holds every tracked file under `native/`. An added file takes the longest folder entry above it, and the kebab rule for any new folder and for a Swift file name. A new upstream target needs a `path:` argument. A line upstream changes in a manifest, a script or a document that names a native path conflicts with the rewritten line here. That number is not measured. The drill of phase 026 measures it.
- **Estimated cost.** Half a day to one day for an update of this size: two to four hours for the feature conflicts, as today, one to two hours for the comment conflicts, about an hour for the comment pass on upstream's new lines and the README refresh, and one to two hours for the gate, the build and a review. Today the same update costs the feature conflicts and the build. This is an estimate from a simulation. Phase 013 runs a spike on really converted files and phase 026 runs the real tool against upstream `main` and writes the measured cost into the fork README.
- **Between phase 014 and phase 025** an upstream release can only be taken by hand, with `git merge-file` per file. No release newer than `v0.8.6` existed on 2026-12-06.
- **Way back.** Revert the conversion commits newest first, down to the renames. The source-tree model can stay. Going back to the patch model means going back to `last_generated_commit`, which loses every later change to the tree.

### Risks of the conversion

| Risk | Impact | Mitigation |
|------|--------|------------|
| The tree is the only copy of the source, and nothing regenerates it | High | Every change is a commit on `main`. The provenance check of phase 014 records the last generated state. `fork-delta.txt` says what differs from upstream |
| The old `repin` regenerates the tree and deletes the conversion | High | Phase 014 deletes its body before any tree edit. `repin` refuses with exit 2 until phase 025 |
| An upstream update costs half a day to a day | High, accepted by the operator | A merge tool, a fidelity check, a written procedure, a spike in phase 013 and a drill in phase 026 |
| A missed reference to a renamed file breaks a build path | High | A scripted whole-word rewrite, two read-only reference hunters, four guard suites in the gate, a check of names that point nowhere |
| A missed native path or a wrong `path:` breaks a build path after the folder renames | High | A scripted path rewrite with a hand list, a proof that each changed file changed in paths only, six read-only hunters, the guard suites in the gate and a list of every folder mention that is left |
| A worker changes logic by accident | High | `logic_diff.py` on every slice and on every commit, with ten mutant tests of its own. `delta_check`, the whole filter list and the build after every phase. A review of two lineages |
| A worker rewords a comment so that its meaning changes | Medium | No check sees it. In phases 016 to 020 a different model reads every reworded comment before the slice is merged, with a control comment in every read. A comment judged `changed` twice goes back to its original wording |
| The checker itself is wrong | High | Mutant tests for strings, raw strings, multi-line strings, nested comments and regex literals. A pilot on ten real files before any phase trusts it |
| Two phases or two workers conflict | Medium | One file in one slice, one worktree per slice, phases in sequence with a commit between them, renames before comments |
| A comment rule deletes a license or attribution header | High | The header goes above existing license lines, which stay byte-identical. Vendored files are excluded from content changes. The review reads every file with a license line |
| The rename-only commit does not build on its own | Medium | It is pushed together with the reference commit, and the fork README says so for anyone who bisects |
| The diff is very large in a public repository | Medium | About 780 files change. The commits hold names, comments and labels only. Each phase is committed on the operator's go-ahead, with no name, no email address and no meeting content |
| A README or the architecture document states something untrue | Medium | A worker may name only files on disk. A name check and the sk-doc validator run on every document |
| The opencode-go executor differs from what the skill pins | Low | The skill pins `opencode` 2.3.2 and this Mac runs 2.4.5. Both canaries passed. Each phase runs the preflight first |

---

## UPSTREAM OVERLAP AND REPIN RISK

This section was written for the patch model of phases 001 to 012. The overlaps it lists stay true for the files. From phase 014 on a conflict shows in a three-way merge of the tree, not in a patch.

Upstream state was read with `gh` on 2026-12-05. #638 is an open roadmap issue, `Roadmap: speaker identity in meetings`. #642, #644 and #648 are open pull requests with 40, 97 and 105 changed files. #611, #413 and #526 are open bug issues.

| Upstream | What it is | Phases it overlaps | How |
|----------|-----------|--------------------|-----|
| #638 | Roadmap issue for speaker identity | 008 | Owns the speaker data model this packet does not build |
| #642 | PR: speaker editing and sample playback | 008. By file also 001, 005 and 011 | Changes `MeetingSession.swift`, `TranscriptFormatter.swift`, `TranscriberController.swift` and `AudioFileImportController.swift` |
| #644 | PR: recognize the enrolled owner on a shared microphone | 008 and 006. By file also 001, 005, 010 and 011 | Changes `MeetingSession.swift`, `MeetingSummaryClient.swift`, `Models.swift`, `TranscriberController.swift`, `MeetingChatClient.swift`, `AudioFileImportController.swift` and `TranscriptionRuntime.swift` |
| #648 | PR: attribute action items to resolved speakers | 008 and 006. By file also 001, 005, 010 and 011 | Same files as #644 plus `MeetingSessionDiagnostics.swift`, `DictationStore.swift`, `AppState.swift` and `MeetingExporter.swift` |
| #611 | Bug: system audio goes silent mid-meeting with no warning | 008 | Same class of silent failure in the recording session |
| #413 | Bug: chunk boundaries split words mid-token | 009 | The same symptom. A fix would land in or near `StreamingVadController.swift` |
| #526 | Bug: spaces inside words in long meetings, plus summary timeout | 009 and 006 | Word half matches phase 009, timeout half matches the length guard of phase 006 |
| #414 | Open enhancement issue: more control over meeting transcription, the dictionary in meetings among it | 011 | Asks for what phase 011 builds. An upstream answer would replace patch 0013 |

**Repin order of concern.** At the first repin after the speaker stack lands, expect conflicts in this order: 0010 (phase 008, one hunk on lines that #648 deletes), 0008 (phase 006, all three files in the stack), then 0013 (phase 011, ten small hunks in four files of the stack), then the `TranscriberController.swift` hunks of 0001, 0003, 0007 and 0014. Patch 0009 touches no file of the stack, but it rewrites the upstream tests `collisionAppendsSuffix` and `concurrentExportsReserveDistinctDestinations` in `MeetingMarkdownAutoExporterTests.swift` and conflicts when upstream edits them. Patches 0004, 0005, 0006, 0011 and 0012 touch no file in the stack's lists as read today, and of patch 0014 only its one controller line does. The research notes that 0001 already collides with the stack at two hunks and needs a rebase whatever this packet adds.

**Upstream reuse in patch 0010.** The operator asked on 2026-12-05 to reuse from upstream what is more efficient. PRs #642, #644 and #648 and issue #638 were read again that day. Two shapes that the pinned tree already holds are ported: the catch of the microphone branch (PR #636, commits `4070432da3` and `8206adba74`) and the log append of `MeetingHookRunner.writeLog` (PR #67, commit `50a4963120`). Nothing is ported from the three open PRs: their failed state for speaker labeling, commit `83163f7158` of #648, builds on a speaker model the pin lacks. Upstream is MIT licensed and the fork README row for patch 0010 carries the attribution. Phase 008's `spec.md` holds the table per piece.

**Stacked patches keep their three-way base.** Three patches share files with earlier ones. A scratch test on 2026-12-05 with git 2.50.1 showed that `git apply --3way` writes the result blob of the earlier patch, so the later patch finds its base and a non-adjacent upstream change is combined cleanly, where a plain `git apply` fails. `fork.sh repin` uses `--3way` for every patch, so no change to it is needed for stacking. The final review repeated this on 2026-12-05 with three simulated patches on the three shared files: the tree after `git apply --directory` equalled the clone, a fresh clone took all five patches with `--3way`, an upstream change elsewhere in the same files merged cleanly and the first simulated patch could be reversed from the tree while the later two stayed applied.

**The dictionary files on upstream `main`.** Read with `gh` on 2026-12-05 for phase 012: upstream `main` stands 207 commits past `v0.8.6` and no newer release exists. It has reworked the dictionary since the pin. `CustomWord` gained `kind` and `aliases` with an own encoder, the list is split into Words and Shortcuts, a word is edited in a sheet and vocabulary is applied to meetings. The compare view counts 364 changed lines in `CustomWordMatcher.swift`, 130 in `CustomWordDictionary.swift` and 521 in `DictionaryView.swift`. No open issue or pull request adds sorting, search, tags or dates. At the first repin onto a release with that rework, patches 0004 and 0014 conflict in those three files whatever the speaker stack does, and upstream's own meeting vocabulary would replace patch 0013. Patch 0014 keeps its logic and its views in three fork files, so its part of that repin is a list of placements, which phase 012's `decision-record.md` ADR-005 holds. Upstream's fixed coding keys also mean that the upstream project drops `added_at` and `tags` from an entry when it saves the config.

**If upstream ships #801**, the auto-record setting, the fork README says to return to the signed upstream app. Patches 0003 to 0014 would then need their own decision: keep the fork for them, or let them go. The dates and tags of patch 0014 would be lost with that return, and an export made before it keeps them.

---

<!-- ANCHOR:questions -->
## 4. OPEN QUESTIONS

The operator answered all ten questions of `review/final-review.md` on 2026-12-05 and the eight questions of the conversion plan on 2026-12-06. The operator answered questions N1 to N5 and the five decisions of the second report the same day. No phase carries a decision gate.

- Answered, question 1: the overwrite half of phase 007 stays, because the operator resumes finished meetings. The patch rewrites two upstream tests on purpose and the spec records the divergence from upstream.
- Answered, question 2: phase 008 is built, with upstream code reused where the pinned tree holds it. The reason goes to a log the app always writes.
- Answered, question 3: phase 010 keeps the stop words, because chat questions are asked in other languages, Dutch among them. The cap half is dropped. English tokens stay byte-identical, with a test.
- Answered, question 4: the chat history tool and the recap search keep literal-phrase matching in phase 003.
- Answered, question 5: the snapshot half of phase 004 stays.
- Answered, question 6: each phase ends with a commit and push that waits for the operator's go-ahead for that phase.
- Answered, question 7: the operator does not join Amazon Chime calls. The Chime half of phase 005 is dropped and the late calendar window stays, at both 90 second sites.
- Answered, question 8: no `fork.sh test` command in this packet.
- Answered, question 9: phase 006 stays, because notes sometimes come out in the wrong language. The language value is the operator's to set after install point B.
- Answered, question 10: the `.skilled` link stays in the system folder until the last phase is validated.
- Decided on 2026-12-05: the operator added phase 011 for the personal dictionary in meeting transcripts and live captions, with a check of Parakeet word boosting and a Whisper prompt hint. It is built after phases 002 and 009 and installs at its own point D.
- Decided on 2026-12-05: the operator added phase 012 for the Dictionary screen: sorting by letter and by added date, a search box, a replacement filter, a threshold filter, tags with several per word, a word count and a multi-select bulk delete. A date is stored from now on and existing words sort by their list order. The operator approved optional fields on dictionary entries for it, which amends goal decision D2. It is built after phase 011 and installs with it at point D.
- Still open, from the plan of phase 012: which sort the screen opens with, whether the sort should survive a restart and whether the tag filter should take several tags. None blocks the build. Phase 012's `spec.md` holds the planned answer and the recommended one for each. The final review agreed with every planned answer, in section 10 of `review/final-review.md`.
- Still open: should Parakeet vocabulary boosting become a phase of its own? The pinned engine supports it. Phase 011's `decision-record.md` ADR-003 lists what it needs.
- Still open, from the review of phase 011: should the Whisper hint be checked on a Whisper model at install point D, and are recordings retained while patch 0013 is new? Neither blocks the build. Phase 011's `spec.md` and section 9 of `review/final-review.md` hold the recommended answers.
- Still open: does the operator mean renaming speakers by speaker labeling? Phase 008 does not include it. Upstream PR #642 adds it.
- Decided on 2026-12-06: the operator added the code convention conversion of the whole forked app and accepted a harder upstream update. Scope and executors were answered that day. The first plan asked eight questions. The operator answered all eight the same day, and phases 013 to 026 follow the answers.
- Answered, question Q1: `The tree becomes the source`. A real fork. No conversion patches. `transcriber-app/` is edited directly from phase 014 on. The plan recommended stacked patches, so the fork model, goal decisions D1 and D2 and every phase were written again.
- Answered, question Q2: `Kebab-case every Swift file`. All Swift files are renamed except `main.swift`, every reference is updated and a rename map is kept. The operator asked twice whether kebab-case compiles and chose it knowing that it does and that it is the costliest option for later upstream merges. The plan recommended at most nine renames.
- Answered, question Q3: `Yes, light form`. Upstream's tests get the header and the comment rules and no section labels.
- Answered, question Q4: a header and numbered section labels around the order a file already has. No declaration moves.
- Answered, question Q5: one install, at point E after the last phase.
- Answered, question Q6: one commit and push per phase on the operator's go-ahead for that phase. Phase 015 makes two commits on one go-ahead.
- Answered, question Q7: the gate is the filter list plus the four suites that read source text, with one full unfiltered run at the start, in phase 013, and one at the end, in phase 026.
- Answered, question Q8: vendored and generated code, YAML workflows and config files are left out of content changes.
- Answered on 2026-12-06, the five decisions of the second report: a short brand-word list, vendored and generated Swift files are renamed as well with their content untouched, `Package.swift` keeps its name, the rename lands as two commits pushed together, and `Delete the old patches`.
- Decided for the patch deletion: it happens in phase 014, after the last proof that reads the patches. `markers.json` is keyed by feature name with its literals unchanged, `transcriber-app/fork/features.tsv` lists the fork features, `fork.sh` loses `PATCH_DIR` and `patch_files`, and its status line counts marker keys. The proof that nothing reads the folder is in phase 014 and runs again in phase 026.
- **Patch paths in the docs of phases 001 to 012 are historical.** Those docs name files under `transcriber-app/fork/patches/`. They are not edited. From phase 014 on the folder does not exist. The files live in git history: phase 014 writes the id of the last commit that holds them into `transcriber-app/fork/UPSTREAM.json` as `patches_last_commit`, and `git show <id>:transcriber-app/fork/patches/<name>` prints any of them. On 2026-12-06 commit `dce2325` holds patches 0001 to 0014. The patch files of the dictionary corpora are added by a later commit, so the recorded id is the one to use.
- Recorded on 2026-12-06: the dictionary work of packet `015-dictionary-meeting-vocabulary-research` is split. Two test-only corpora land before phase 013 under the stacked-patch model, and every dictionary source fix lands after the conversion. That day the working tree held two more patch files, two more test files and a changed `scripts/fork.sh`, none committed. Phase 013 records its baseline and its counts after that commit, in `013-code-conventions/scratch/counts.txt`. Phase 014 proves the tree against every patch file that exists then and deletes them all. No count of patches or Swift files is fixed in the plan.
- Decided in planning on 2026-12-06 and reported to the operator: `Package.swift` keeps its name next to `main.swift`, because SwiftPM requires it. Vendored and generated Swift files are renamed with the rest, by the wording of the answer to Q2, and their content stays untouched, by the answer to Q8. The fourteen patch files stay in place as a record.
- Decided on 2026-12-06, third brief: the operator added feature catalogs, manual testing scenarios and manual conversation scenarios, answered `The whole Skilled Transcriber app`, `Agent chats with this skill` and `Extra phases in the conversion plan`, and widened the executor pool to four routes with up to 20 workers at once.
- Answered, question N1: `gpt-6-luna (Recommended)`. `cli-codex` runs `gpt-6-luna` at xhigh on the fast tier.
- Answered, question N2: `40 and 6`. At install point E the operator runs 40 app scenarios and 6 conversations by hand. The 40 hold every fork-added and every fork-changed feature and upstream features from all 16 groups.
- Answered, question N3: the conversation scenarios live in the skill's existing root playbook and catalog.
- Answered, question N4: run records are kept in git with only an id, a verdict and one line of reason.
- Answered, question N5: `One per feature, about 175 (Recommended)`.
- Answered on 2026-12-06: `Short exception list`. Six brand words stay whole: `ICloud`, `ChatGPT`, `CoreML`, `OpenAI`, `LiteRT` and `RoPE`. Measured with the list: 710 renamed, 12 names differ from the plain rule and 0 collisions.
- Decided in planning on 2026-12-06, at the operator's word that it is the planner's call: `fork.sh repin` takes release tags only. A base must be a fixed point that `UPSTREAM.json` can name and a drill can repeat, and a branch moves. Following upstream `main` between releases stays a hand merge.
- Still open, for after the drill of phase 026: is the measured cost of an upstream update acceptable?
- Answered on 2026-12-08, during phase 022: `Out until quota resets`. `devin` reported an exhausted weekly quota. Phases 023 and 024 run on `go` and `vibe`, and `devin` returns when a canary answers again. `One per entry, 229`: the catalog holds 229 entries, not about 175, and phase 023 writes one scenario per entry. The hand-run sample at install point E stays 40 scenarios and 6 conversations. `Allow them`: the catalog checker and its tests, which the phase 022 spec names, are in that phase's commit. `Add the two rows`: `transcriber-app/fork/conversion/README.md` lists the checker and its tests.
- Fixed on 2026-12-08: `slice_merge` listed a new folder as one path, so a slice that adds a file in a new folder was refused. Phases 022 to 026 now call `git status --porcelain -uall`. `021-readmes-architecture/scratch/test-slice-merge.sh` gained a fifth slice, a new file in a new folder, and passes on phases 022 to 026. Phase 021 is committed and keeps its old function as a record.
- Decided on 2026-12-07: the operator asked to raise DeepSeek parallelism. The orchestrator caps of phases 018 to 020, at most 3 workers on `go` and 18 in all, no longer apply. From phase 028 on a phase uses the up to 20 workers the operator allowed on 2026-12-06, spread over `go`, `vibe` and `devin`. Phase 021 dispatches its 18 READMEs in one wave. Phase 020 ran 2 `go` lanes with no `429`. The out rule stays as the brake: a route that prints `429` twice is out and its slices go to the other routes.
- Answered on 2026-12-07, after phase 020: `Propose rewordings later`. Two upstream test comments still tell history, the timer line in `qol-tests.swift` and the retry line in `computer-use-settings-tests.swift`. A later phase proposes a rewording for each, read by a second model for changed meaning. One present-tense rewording in phase 020 changed the meaning and went back.
- Answered on 2026-12-07: `Fix it with a test`. `slice_merge` in the tasks of phases 021 to 026 now stages the slice worktree first, so a new file is part of the patch, and skips an empty patch. Before, a slice with no change failed, and so did a slice whose only change was a new file. `021-readmes-architecture/scratch/test-slice-merge.sh` runs the function from each tasks file against four slices.
- Answered on 2026-12-07, after the wave of phase 021: `Keep, fail over as now`. `devin` printed a capacity error for 4 of its 6 README writes in phase 021. It stays in the pool for later phases, and the out rule moves its slices to the other routes when it errors.
- Answered on 2026-12-07, in phase 021: `Allow the excludes`, `Equals the baseline` and `Enough as is`. The two `Package.swift` files get the README `exclude` entries. The count of `unhandled` lines must equal the baseline before the phase, 2, and the vendored `qwen3-asr` license file stays as it is. The README of `transcriber-tests` keeps general roles per file group.
- Decided on 2026-12-07: folders under `transcriber-app/native` must not have capital letters.
- Answered on 2026-12-07: `Rename all, new phase`. Every capitalized folder under `native/` goes to kebab-case, `path:` is set in `Package.swift` and `project.yml`, and the Swift module and target names stay as they are.
- Answered on 2026-12-07: `028, run before 021`. The new phase is folder `028-native-folder-names`, and it runs right after phase 020 and before phase 021.
- Answered on 2026-12-07, the eight questions of the plan of phase 028: `Change path words only` for the ten license and notice lines that name a renamed folder, with license text byte for byte. `Rename them too` for the five folders that ship inside resource bundles. `package: "ai-elements-swift"` for the package identity. `Yes, in a throwaway copy` for an `xcodegen generate` run, recorded as not confirmed where `xcodegen` is not installed. `Rewrite by script` for native paths in upstream's lines, written into the docs of phase 025. `Run a short review` of two lineages before the commit. `Amend and trim` for the parent goal, which holds binding rows 027 and 028. The two edits to the plan of phase 025 stay. Phase 028's `spec.md` section 10 holds each answer.
- Answered on 2026-12-08, about the Shortcuts actions that the fork build does not carry (MUE-228 says `SKIP`): `Plan a phase for it`. The phase is folder `029-app-intents-build`. It changes `scripts/fork.sh` and five documents and no file of the app tree.
- Answered on 2026-12-08: `Before 026 (Recommended)`. Phase 029 runs after phase 025 and before phase 026, so install point E at phase 026 carries Shortcuts and the sample of phase 026 may run MUE-228.
- Answered on 2026-12-08: `Always xcodebuild (Recommended)`. `fork.sh build` always uses the xcodebuild path, and `verify_app` fails when `Metadata.appintents` is missing. That needs `xcodegen` on any Mac that builds the fork. Phase 029's `spec.md` section 10 holds each answer and two questions that stay open for the operator.
- The level helper scored this work at Level 2 with a phase score of 30 and did not recommend phases, because Level 3 was not reached. Phases were created on the operator's bound setup answer.
<!-- /ANCHOR:questions -->

---

## RELATED DOCUMENTS

- **Phase children**: See sub-folders `[0-9][0-9][0-9]-*/` for per-phase spec.md, plan.md, tasks.md and acceptance-criteria.md
- **Research input**: `../009-app-improvement-research/research/research.md`. For phase 011: `specs/system/014-competitor-research/research/research.md`, relative to the system folder
- **Fork mechanics**: `transcriber-app/fork/README.md` and `scripts/fork.sh`
- **Convention sources**: `.skilled/skills/sk-code/` for the code rules and `.skilled/skills/sk-doc/sk-create-readme/` for the README and architecture shapes
- **Final review**: `review/final-review.md`, with a verdict per phase, the findings, the ten questions the operator answered on 2026-12-05, the review of phase 011 in its section 9 and the review of phase 012 in its section 10
- **Graph Metadata**: See `graph-metadata.json` for `derived.last_active_child_id` pointer
