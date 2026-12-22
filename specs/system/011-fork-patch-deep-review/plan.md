---
title: "Implementation Plan: Deep review of the shipped Skilled Transcriber fork patches 0003 to 0008"
description: "The review run is done. This plan covers the fix phase: one P1 and the verified P2 findings, fixed inside patches 0003 to 0008 with a failing test first and saved by a restack of the authoring clone."
trigger_phrases:
  - "fork patch deep review plan"
  - "fork patch review fix plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Deep review of the shipped Skilled Transcriber fork patches 0003 to 0008

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6 package `transcriber-app/native/TranscriberNative`, bash for `scripts/fork.sh` |
| **Framework** | Swift Testing through the `gate` function, the authoring clone of packet 010 |
| **Storage** | Patch files in `transcriber-app/fork/patches/`, no database and no settings change |
| **Testing** | `gate` on the clone and on the tree, a shell harness for `fork.sh`, scratch mutants, one short deep review |

### Overview
The review run finished with one P1 and 32 P2 findings. The fix phase repairs F-001 and the verified P2 findings in the authoring clone, test first, then folds each fix into the patch that owns the lines and writes the stack again. Seven workstreams are written in parallel by `cli-pi` on the gateway and by `cli-mistral-vibe`. The main session runs every gate, the mutants, the restack and the build.

### Landing Decision

**The fixes are amended into patches `0003` to `0008`. No fix patch is added.**

| Point | Amend in place (chosen) | One new fix patch |
|-------|-------------------------|-------------------|
| Patch count in the goal of packet 010 | Holds: twelve patches `0003` to `0014`, fourteen applied. No count changes | Breaks: thirteen patches. The objective and criteria 1, 2 and 4 need an amendment |
| Number order (D1) | No number moves | The fix patch is built before phase 008, so it takes `0010`. The five planned patches `0010` to `0014` move up by one: 146 file name references in 37 documents of phases 008 to 012 and the five child goals that name them. A name such as `0009a-review-fixes.patch` would sort in place and move no number, but the build criterion of the goal still counts fourteen applied patches |
| D1 wording | `save_patch` refuses an existing file and `resave_patch` reaches only the newest patch, so the restack needs one added sentence in D1 | A thirteenth patch from a packet outside the phase list also breaks "one patch per phase", so D1 needs an amendment here too |
| Next repin | Each fix sits in the patch it repairs, so a conflict in that patch is resolved once and the fix comes along. Only `TranscriberController.swift` gains a hunk in a patch that did not touch it (`0004`) | Every hunk of the fix patch sits on a file an earlier patch already changed. It keeps its three-way base while the six patches apply unchanged, because the three-way apply of the earlier patch writes the blob the later one needs. A scratch test in the final review showed this. It loses that base when one of the six is resolved again after a conflict or is dropped, and then the same lines need a second resolution in the fix patch |
| Dropping one patch later | A dropped patch takes its own fixes with it | The fix patch must be saved again whenever one of the six is dropped |
| Churn on `0009` | The restack writes `0009` again. No fix touches its two files, so the file must come out byte for byte the same. Task T035 proves it with `git diff --quiet` | None |
| Review of the change | A diff of six patch files reads badly. The delta `fix-delta.patch` in the cache is the readable form and the short deep review reads that | One patch, easy to read |
| Closed phase records | Byte sizes and test counts in the six closed child packets go stale. `scratch/restack-ledger.txt` records old and new size and hash per patch, and the child packets are left as history | Untouched |

Amending in place costs one sentence in D1 and one ledger. A new patch costs a renumbering of five reviewed phase plans or an odd file name, couples six features in one patch and adds a second place to resolve whenever one of the six conflicts at a repin. The first is cheaper and keeps each patch whole.

### Goal Amendments

Four goals forbid parts of this phase as written today. Task T010 applies the amendments through `/create:goal` with the operation `amend` before any edit. The operator's choice "One fix phase after phase 7" backs the timing of amendment A. That the phase lives in this packet rewrites D4 of this goal, so T010 puts A, B, C and D to the operator in one question. A and B block the phase. C gates only the rename. D gates only F-027 and F-028.

**A. Goal of this packet, `goal.md`.** The objective, D1, D3 and D4 describe a read-only run.

- Objective, new text: `Produce one ranked, evidence-backed list of defects in the six shipped Skilled Transcriber fork patches 0003 to 0008, then fix the one P1 and the verified P2 findings that need no operator decision inside those six patches and scripts/fork.sh, each proven by a test that fails without the fix, and record every other finding as a note.`
- D1, new text: `The review run was read-only. The fix phase changes only patches 0003 to 0008 and the tree files they own, scripts/fork.sh, transcriber-app/fork/README.md, transcriber-app/fork/markers.json and two documents in references/`
- D3, new text: `Four lineages ran five iterations each, two on LLM Gateway through cli-pi and two on Mistral Vibe through cli-mistral-vibe. The review run ran neither fork.sh nor swift test. The fix phase runs both, one fork command at a time`
- D4, new text: `Each finding is ranked P0, P1 or P2 and carries its patch, file:line evidence and a fix proposal. By the operator's decision of 2026-12-05 the fix phase lives in this packet, starts after phase 007 of packet 010 is committed and saves its fixes into the six patches, so no patch is added`
- Criterion 5, new text: `git status --short lists no path outside this packet, transcriber-app/, scripts/fork.sh and references/ that a snapshot of before the fix phase did not list`
- New criteria: `Every row of acceptance-criteria.md is Met`, `gate "$(gate_list)" ends in passed with gate exit=0`, `bash scripts/fork.sh build ends with its ok line` and `ls transcriber-app/fork/patches | wc -l prints the count of before the fix phase`

**B. Goal of packet 010, decision D1.** Needed because the restack saves into committed patches.

- Old text: `One patch per phase, in number order, saved with save_patch on every lower patch. transcriber-app/ takes no hand edit`
- New text: `One patch per phase, in number order, saved with save_patch on every lower patch. A review fix adds no patch: it is saved into the patch it repairs, and every patch from 0003 on is then written again from one authoring clone, so each still sits on every lower patch. transcriber-app/ takes no hand edit`
- Source first: a goal is amended from its source documents. T010 therefore first adds step 6 to the PATCH AUTHORING PROCEDURE of `../010-app-fork-improvements/spec.md`: `**To change a committed patch** for a review fix: commit the fix in the clone as a fixup of the patch it repairs, squash the fixups, write every patch file again from the clone and apply the difference to the tree. The tasks of packet 011 hold the functions.`
- Log row: `D1 amended | The fix phase of packet 011 saves review fixes into patches 0003 to 0008 by the operator's decision of 2026-12-05. The patch count and every criterion stay as they are`

Each goal file has a 4,000 character budget on its durable part. This amendment adds about 170 characters and amendment A about 900, so T010 checks `packet_budget=ok` for every amended goal before it sends a slice.

**C. Goal of phase 005 of packet 010, decision D3 and two criteria.** Needed only for the rename of F-026.

- D3, old ending: `The folder and the patch keep their names`
- D3, new ending: `The folder keeps its name. The patch file is 0007-late-calendar-auto-record.patch since the review fix of packet 011`
- Criteria on lines 65 and 67: replace `0007-chime-detection-and-late-calendar-auto-record.patch` with `0007-late-calendar-auto-record.patch`

Without amendment C the file keeps its name, task T037 stays unchecked and F-026 stays a note.

**D. Goal of phase 006 of packet 010, decision D3 and one criterion.** Needed for F-027 and F-028. D3 freezes the cap arithmetic and names stderr as the one place that states the omitted count. The final review found this collision.

- D3, old text: `A cap keeps the first 60 percent and the last 40 percent of the cap characters with one [... N characters omitted ...] line between them, and writes one stderr line that states N`
- D3, new text: `A cap sends at most the cap characters. The line [... N characters omitted ...] counts inside the cap and the kept text is 60 percent leading and 40 percent trailing around it. The cap writes one stderr line that states N and ends the notes with one line that states N`
- Criterion on the tests `transcriptCapKeepsHeadAndTail` and `transcriptAtCapIsUnchanged`: replace `sends 600 leading and 400 trailing characters with a marker naming 4000` with `sends 579 leading and 386 trailing characters with a marker naming 4035, 1,000 characters in all`
- Log row: `D3 amended | The fix phase of packet 011 counts the marker inside the cap (F-027) and ends capped notes with a notice line (F-028)`

Without amendment D the workstream WS-F is not dispatched, patch `0008` gets no fixup, mutants M20 to M22 are not run and F-027 and F-028 stay notes. T045 then creates `decision-record.md` with one record that waives AC-018 and AC-019.

**Child criteria that stay true without an amendment.** The design keeps four frozen lines of closed child goals as they are:

- Phase 001, open criterion: the five upstream runner tests pass unchanged. The fix phase edits none of them.
- Phase 002, checked criterion: the existing codec tests pass unchanged. The merge fix keeps the explicit empty replacement that `preservesExplicitEmptyReplacement` pins.
- Phase 003, D3 and its open criterion: `grep -c 'DictationStore.swift'` on patch `0005` prints 0. The new source check builds the file name in two parts.
- Phase 004, D3 and its open criterion: patch `0006` holds no hunk of `TranscriberController.swift`. The seam lands in patch `0004`.

### Unknowns

- Whether `swift test --filter ModelsTests` selects the tests of `ModelsTests.swift` or nothing. T014 measures it and decides what G2 adds.
- Whether an existing test can drive `MeetingSummaryClient.summarize` through a stubbed backend. T015 reads the suite. If none can, the wiring mutant of F-028 is recorded as a survivor.
- Whether a testing seam can make `isMeetingRecording()` true. If none can, the wiring mutant of F-024 is recorded as a survivor.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified
- [ ] Phase 007 of packet 010 is committed, goal amendments A and B are applied and the operator has answered C and D

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `gate "$(gate_list)"` passes from the tree and `bash scripts/fork.sh build` prints its `ok` line
- [ ] The short deep review reports no P0 and no P1
- [ ] `validate.sh --strict` prints `RESULT: PASSED`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Fixup commits, one restack.

### Key Components
- **Authoring clone `$A`**: the pinned tag with patches `0001` to `0009` as nine commits. Every source edit of this phase is made here.
- **`fix_commit`**: commits named files as a fixup of the patch commit that owns them.
- **`restack_patches`**: squashes the fixups into their patches, proves that the final tree did not move and writes every patch file again.
- **`apply_fixes`**: applies the difference between the old and the new clone tip to `transcriber-app/`, so the tree takes no hand edit.

### Data Flow
Executors write tests, stubs and fixes into `$A`. The main session gates the clone, commits fixups, runs the mutants, restacks, applies the delta to the tree and gates the tree.

### Design Contract

Names and wording below are binding. Log lines and messages that are not named stay as they are.

**WS-A, hook runner, patch 0003, `MeetingHookRunner.swift`.**

- `static func groupKillTarget(pid: pid_t, processGroup: pid_t) -> pid_t` returns `-pid` when `processGroup == pid` and `pid > 1`, and `pid` in every other case. `terminate` keeps its `guard process.isRunning` and runs only on a timeout, so the leader is alive when the target is computed, once, as `groupKillTarget(pid: pid, processGroup: getpgid(pid))`. It sends `SIGTERM` to the target and waits up to 1 second for the leader. Then a group target always gets `SIGKILL`, so a child that ignores `SIGTERM` does not survive, and a single pid gets it only while the leader still runs, as today. After a `SIGKILL` of a leader that still ran it waits up to 1 more second for the leader, as today.
- The stderr pipe is never read with `readToEnd()`. The readability handler stays installed, appends every chunk and signals a semaphore when it reads an empty chunk. `drainStandardError` waits for that semaphore for at most `stderrDrainSeconds`, which is 1, then clears the handler and closes the read end. A child that the hook left behind and that still holds stderr gets a broken pipe on its next write to it.
- Timeout path, in this order: group kill, the `timed out` line with the stderr collected so far, bounded drain.
- Exit path, in this order: bounded drain, then the `completed` or `failed` line. The drain comes first here because the `failed` line carries the stderr text and the existing tests assert it. A hook that exits and leaves a child is not killed.
- The payload is written on `DispatchQueue.global(qos: .utility)` after `fcntl(fd, F_SETNOSIGPIPE, 1)` on the write end, and the write end is closed there. The wait on the termination semaphore starts without waiting for the write. A failed write logs the existing `stdin write failed` line and nothing else. It no longer terminates the hook or returns early.
- Tests in `MeetingHookRunnerTests`: `backgroundChildDoesNotBlockTheOutcomeLine` (hook runs `sleep 30 &` then `exit 0`, the dispatch returns within 3 seconds and the log holds `completed: id=` and `exit=0`), `timeoutKillsTheHookProcessGroup` (hook writes `$$` and the pid of a backgrounded `(trap '' TERM; sleep 30)` to a file and waits, so the child ignores `SIGTERM`, timeout 1, the dispatch returns within 5 seconds, the log holds `timed out: id=` and `kill(pid, 0)` fails for both pids within 2 seconds), `groupKillTargetsOnlyAGroupTheHookLeads` (pure function: `(500, 500)` gives `-500`, `(500, 77)` gives `500`, `(1, 1)` gives `1`, `(0, 0)` gives `0`), `hookThatNeverReadsStdinStillTimesOut` (title of 300,000 characters, hook runs `sleep 30`, timeout 1, returns within 5 seconds with `timed out: id=`) and `hookThatClosesStdinStillLogsItsExitStatus` (same title, hook runs `exec 0<&-`, `sleep 1`, `exit 3`, the log holds `exit=3`).
- F-008: the upstream test `timeoutLogsAndTerminatesProcess` stays as it is. An open criterion of the goal of phase 001 says the five upstream runner tests pass unchanged, and a changed upstream test is one more place to conflict at a repin. `timeoutKillsTheHookProcessGroup` asserts what the finding asks for: both pids are gone and the dispatch took less than 5 seconds. One test in `MeetingHookIntegrationTests` asserts the `details` the spy recorded. `nonZeroExitLogsReportedStatus` stays, because the acceptance row AC-001 of phase 001 names it.
- The `stdin write failed` line comes from the writer queue. After a timeout it can land before or after the `timed out` line, and no test asserts their order.
- Every test that starts a `sleep` kills the recorded pids in a `defer`. A test waits for the dispatch with its own deadline and records an issue when the deadline passes, so a red run ends instead of hanging.

**WS-B, dictionary import, patch 0004.**

- Shared seam, written first and alone: `TranscriberController.updateConfig` becomes `@discardableResult` and returns the `Bool` of `configStore.save(config)`. No caller changes. The function has 192 call sites in `Sources`, so T016 proves that claim with a build of the whole package and a check for new warnings.
- `CustomWordDictionaryCodec.merge`: for an existing entry the result keeps `existingWord.replacement` when the import has none, which means `nil`. An empty string is an explicit replacement and still replaces the existing one, because the upstream test `preservesExplicitEmptyReplacement` pins the empty string as the way to delete a word. The threshold rule does not change.
- `importDictionary`: when `updateConfig` returns `false` the message is `Could not save the imported dictionary to config.json. The entries stay active until Skilled Transcriber quits.`
- Tests: `mergeKeepsTheExistingReplacement` in `CustomWordDictionaryTests`, which also asserts that an import with an empty string replaces the existing replacement, and `importReportsAFailedSave` in `DictionaryFileOperationsTests`, which makes the support folder read-only after the controller is built and restores it in a `defer`.

**WS-C, CLI search, patch 0005.**

- `MeetingsSearchCommand.rows`: a missing database file throws `CLIError.databaseUnavailable("No Skilled Transcriber database exists at <path>.", fix: "Check the --db path, or open Skilled Transcriber once so it creates the library.")`. The index error and every other path stay as they are.
- `ForkQueryPlanTests`: the `WHERE` and `ORDER BY` text of the folder list becomes two constants. The `EXPLAIN` statement is built from them. The test reads the store's source through `#filePath`, finds the one line that holds the `WHERE` constant, with `folder_id = f.id` as the store writes it, and expects the next line, trimmed, to equal the `ORDER BY` constant. A plain search for the `ORDER BY` text is not enough, because the store holds that text three times. The test builds the file name from `DictationStore` and the extension `swift`, so the string `DictationStore.swift` stays out of patch `0005` and the criterion of phase 003 that greps for it still prints 0. No production file changes. `DictationStore.swift` is left alone because upstream pull request 648 rewrites it, which is why phase 003 put this guard in its own file.
- Tests: `meetingsSearchReportsAMissingDatabase` in `TranscriberCLITests`. `folderListUsesChronologicalIndex` gains the source check.

**WS-D, template import, patch 0006.**

- `CustomMeetingTemplateCodec.MergeResult` gains `updatedNames: [String]`, the existing names of the replaced templates in file order. Its initializer takes the new parameter with the default `[]`.
- `importTemplates`: when names were replaced the message gains the sentence ` Replaced the prompt or icon of: <names>.` with at most five names joined by `, ` and then ` and <N> more`. When `updateConfig` returns `false` the message is `Could not save the imported templates to config.json. They stay active until Skilled Transcriber quits.`
- `importTemplates` returns `Task<Void, Never>?` and is `@discardableResult`. It returns `nil` and calls no completion while an import of the same controller runs. The flag is a `@MainActor` private static set of `ObjectIdentifier` in `MeetingTemplateFileOperations.swift`, cleared in a `defer`. `AppState.swift` gets no hunk.
- Tests: `mergeReportsTheNamesItReplaced` in `CustomMeetingTemplateCodecTests`, `importNamesTheReplacedTemplates`, `secondImportWhileOneRunsIsRefused` (a third import after the first ends is accepted) and `templateImportReportsAFailedSave` in `MeetingTemplateFileOperationsTests`. `importNamesTheReplacedTemplates` covers one replaced name and six, where the message ends with `and 1 more.`
- Existing tests of `MeetingTemplateFileOperationsTests`: each one that awaits an import unwraps the optional task first, and `importTemplatesReportsCounts` expects `Imported 1 new, updated 1, skipped 0 templates. Replaced the prompt or icon of: Weekly.` The criterion of phase 004 on that test still holds, because the message still states the three counts.

**WS-E, late calendar window, patch 0007.**

- `TranscriberController`: lines 4855 to 4859 move into `func markLateAutoRecordEventsHandled(now: Date)`, called from the same place with `Date()`. `autoRecordedCalendarEventIDs` becomes `private(set)`. Behavior does not change.
- Test: `runningRecordingMarksLateEventsHandled` in `MeetingNotificationControllerTests`. An event that started 300 seconds ago is marked, one that started 60 seconds ago is not.
- F-025 gets no code. The 0007 row of the README gains: `The set of handled events lives in memory, so a relaunch inside the ten minutes can record the same meeting again.`

**WS-F, summary cap, patch 0008, `MeetingSummaryClient.swift`.**

- `static let minimumTranscriptCap = 200`, used wherever the floor is applied.
- `static func transcriptCap(_ transcript: String, maxCharacters: Int) -> (text: String, omittedCharacters: Int)`. With a cap of 0 or less, or a transcript within the cap, it returns the transcript and 0. Otherwise the marker `\n[... N characters omitted ...]\n` counts inside the cap. The marker length is taken with as many digits as the transcript length has. The budget is the cap minus that length, the head holds `budget * 60 / 100` characters in integer division, the tail holds the rest of the budget and N is the transcript length minus head and tail. `text.count` then never exceeds the cap and falls short of it only when N has fewer digits than the transcript length. A cap of 1,000 on 5,000 characters gives 579 leading and 386 trailing characters and a marker that names 4035. `cappedTranscript` returns `.text`.
- `summarize` calls `transcriptCap` once. The stderr line prints `omittedCharacters`.
- `static func notesWithCapNotice(_ notes: String, omittedCharacters: Int) -> String` returns the notes unchanged for 0 and otherwise appends `\n\n> Summary made from a capped transcript: N characters were not sent to the model.` Before it appends, it drops every line of the notes that starts with `> Summary made from a capped transcript:`, so a re-summary whose model repeats an old notice never ends with two. `summarize` returns its result through it. With the cap key at its default nothing changes.
- Tests: `cappedTranscriptNeverExceedsTheCap`, `markerNamesTheCharactersNotSent` and `cappedSummaryEndsWithANotice`. The second compares `omittedCharacters` with the number in the marker and with the count of characters that are missing. The third also feeds notes that already hold a notice line. Three tests of phase 006 take the new counts: `transcriptCapKeepsHeadAndTail`, `transcriptAtCapIsUnchanged` and `transcriptCapBelowTwoHundredIsRaised`.
- When T015 finds a way to drive `summarize` through a stubbed backend, WS-F also writes `summarizeEndsCappedNotesWithTheNotice`, and the wiring survivor of T034 becomes mutant M27.
- WS-F is built only after goal amendment D.

**WS-G, `scripts/fork.sh`, no new command.**

- G1, line 84: `cmd_repin` refuses with exit 2, next to its dirty check and before the `Already pinned` return, when `git ls-files --others --exclude-standard --deleted -- transcriber-app/fork/patches` prints a path. The message reads `patch folder differs from the committed set` and lists the paths. The committed set is the expected set, so no second list needs upkeep. A changed patch file is still allowed, because resolving a conflict saves one. `cmd_build` gets no such check, because every phase builds before it commits its new patch.
- G2, line 104: when T014 shows that the filter `ModelsTests` selects tests, add `ModelsTests`. When it selects none, add `AppConfigAppearanceTests`, `MeetingSummaryBackendTests`, `MeetingResummarizationPolicyTests` and `MeetingTemplateResolutionTests`, each only when it selects one test or more and passes at the baseline of T014. `ModelsTests.swift` holds no suite whose name contains `ModelsTests`, so the second case is the likely one.
- G3, line 155: `transcriber-app/fork/markers.json` maps a patch file name to one string literal of 16 bytes or more that only that patch adds. `verify_markers <app> <file>` dies when a marker is in no file of `Contents/MacOS/`. `verify_app` calls it and its `ok` line ends with `, fork markers`. A patch with no entry is skipped. `0007` gets no entry, because it adds constants and no literal.
- G4, line 252: `swap_tree <new> <dest> <aside>` moves the old tree to `<aside>`, moves the new tree into place and moves the old one back when that fails. `cmd_repin` calls it with `${work}/previous-tree`. No `rm -rf` runs on `transcriber-app/`.
- Harness `scratch/forksh-harness.sh`: it takes the path of the script under test as its first argument, with `scripts/fork.sh` as the default. It writes that script without its last line to `<temp>/scripts/fork.sh` and sources the copy, so `SKILL_ROOT` points at the temp folder. `source <(sed '$d' scripts/fork.sh)` is not used: the final review ran it under bash 3.2.57, the only bash on this Mac, and it loaded nothing. The harness uses a temp folder as `TRANSCRIBER_FORK_CACHE` and runs every check in a subshell, because `die` and `refuse` exit. For G1 it clones this repository into the temp folder, copies the script under test over the clone's `scripts/fork.sh` and runs `bash <clone>/scripts/fork.sh repin <pinned tag>`, which needs no network. A stray file and a deleted patch file must each give exit 2 and a changed patch file must reach `Already pinned`. It prints one `ok` line per check and removes the temp folder at exit.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `MeetingHookRunner.executeIfConfigured` | Runs the hook after every meeting | update | The five new hook tests and the stronger timeout test |
| Hook log format | Read by the operator. No script of this repository parses it | unchanged, except that a failed stdin write no longer ends the dispatch: its line and the outcome line both appear, in no fixed order after a timeout | The existing hook tests pass unchanged |
| A child the hook leaves behind | Could keep writing to stderr for as long as it lived, while the runner waited | update: it loses stderr 1 second after the hook ends. The operator's filing hook is not affected, because `scripts/file_new_meeting.py` line 390 starts its export child in a session of its own with a log file as stderr | `backgroundChildDoesNotBlockTheOutcomeLine` and the README row of T038 |
| `TranscriberController.updateConfig` | 192 call sites in `Sources`, saves the config | update: returns the save result, callers unchanged | The build and the `new_warnings` check of T016, then the whole gate list |
| Upstream tests `timeoutLogsAndTerminatesProcess` and `preservesExplicitEmptyReplacement` | Pin upstream behavior, named by criteria of phases 001 and 002 | unchanged | Both pass in the gate of T032 with no edit |
| `CustomWordDictionaryCodec.merge` | Producer of the merged dictionary. Patch `0014` of phase 012 will change the same function | update | Two merge tests. Phase 012 reads its anchors again by text |
| `MeetingsSearchCommand.rows` | Producer of the CLI search rows | update | `meetingsSearchReportsAMissingDatabase` |
| `references/cli-capabilities.md` | Documents `meetings search` | update: the missing database error | `grep -c 'No Skilled Transcriber database' references/cli-capabilities.md` prints 1 |
| `importTemplates` call in `MeetingTemplatesManagerView.swift:445` | Consumer, ignores the returned task | unchanged | The package builds |
| `MeetingSummaryClient.summarize` | Producer of every summary | update | Three tests, defaults unchanged by `defaultConfigLeavesPromptsUnchanged` |
| `transcriber-cli transcribe --summarize` | Separate path | unchanged | It never calls `MeetingSummaryClient.summarize` |
| `fork.sh` `verify_app` | Runs in `build` and `install` | update | Harness and `fork.sh build` |
| Phases 008 to 012 of packet 010 | Build on this stack | unchanged: no patch number moves and a patch with no marker is skipped | `ls transcriber-app/fork/patches` |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup checks that phase 007 is committed, applies the goal amendments, rebuilds the clone and records the baselines. Implementation writes failing tests and stubs in parallel, proves them red, writes the fixes in parallel, proves them green, runs the mutants and restacks. Verification gates the tree, builds, runs the short deep review and waits for the operator's commit go-ahead.

### Executor Split

| Workstream | Findings | Files, one owner each | Executor |
|------------|----------|-----------------------|----------|
| Seam | F-010 | `TranscriberController.swift`, the `updateConfig` hunk only | Main session, before the wave |
| WS-A | F-001, F-002, F-008 | `MeetingHookRunner.swift` and the two hook test files | `cli-pi`, `llmgateway/deepseek-v4.1-flash-1017` at max |
| WS-B | F-009, F-010 | `CustomWordDictionary.swift`, `DictionaryFileOperations.swift` and their two test files | `cli-mistral-vibe`, `deepseek-flash` |
| WS-C | F-019, F-022 | `TranscriberCLI.swift`, `TranscriberCLITests.swift`, `ForkQueryPlanTests.swift` | `cli-mistral-vibe`, `deepseek-flash` |
| WS-D | F-015, F-016, F-010 | `CustomMeetingTemplateCodec.swift`, `MeetingTemplateFileOperations.swift` and their two test files | `cli-pi`, gateway at max |
| WS-E | F-024 | `TranscriberController.swift` after the seam, `MeetingNotificationControllerTests.swift` | `cli-pi`, gateway at max |
| WS-F | F-027, F-028 | `MeetingSummaryClient.swift`, `MeetingSummaryClientTests.swift` | `cli-mistral-vibe`, `deepseek-flash`, only after goal amendment D |
| WS-G | F-032 | `scripts/fork.sh`, `transcriber-app/fork/markers.json`, `scratch/forksh-harness.sh` | `cli-mistral-vibe`, `deepseek-flash` |

The seven workstreams share no file, so each wave dispatches all seven at once. Executors write files and never run `swift`, `gate` or `fork.sh`, because those share one cache. The main session runs them, one at a time, and sends compile errors back to the owning workstream.

### Notes, not built

Findings the report does not mark verified, and parts of verified findings that need a decision, stay notes by decision D4 of packet 010.

| Finding | Note |
|---------|------|
| F-003 | Descendants outlive a timeout. Closed by the group kill of F-001 for every child that stays in the hook's group |
| F-004 | A worker thread waits on a semaphore per dispatch. Not verified. The payload writer of F-002 adds one short task per dispatch |
| F-005, F-006 | Hook environment, working folder and stderr escaping. F-005 is verified at line 126 but a minimal environment could break the operator's hook, so it needs a decision |
| F-007 | The launch failure path leaves the input pipe open. Read in the final review: the pipe objects are released when the function returns and Foundation closes a pipe's handles on release, so nothing stays open. No fix |
| F-008, rest | The upstream timeout test is left as it is and the duplicate `nonZeroExitLogsReportedStatus` stays. The new group test carries the missing assertions |
| F-009, rest | An existing entry's threshold still takes the imported or default value, because `CustomWord` cannot tell a missing threshold from the default one and its type is upstream's and is reworked on upstream `main`. The claim that an empty replacement should become none is refuted: the upstream test `preservesExplicitEmptyReplacement` pins it as the way to delete a word |
| F-011 to F-014 | Import size cap, adjusted count after the merge, security scope and replacement validation. Not verified |
| F-015, rest | No confirmation step and no backup. A backup would be a new file beside the operator's settings |
| F-017, F-018 | Prompt review before saving and one shared import skeleton. Not verified in full |
| F-019, rest | A busy database still reads `The search index is not available`. `GlobalSearchIndex` throws one opaque error, and typing it is a change no verified finding covers |
| F-020 | Read at the line. The guard is upstream's and patch `0005` shows it as context. The phase 003 test `meetingsSearchQueryByteLimit` pins the empty result on purpose, so changing it needs a decision |
| F-021 | Ordering duplicates and the dropped unavailability. Not verified |
| F-023 | The 4097 byte test pins F-020's behavior, not F-019's. The F-019 fix does not touch it |
| F-024, rest | Whether a recording should mark late events without a notice is the operator's decision |
| F-025 | Not built. A stored set would also stop auto-record from resuming after a crash in the first ten minutes. One README sentence states the limit |
| F-026 | Built only after goal amendment C |
| F-027, rest | The cap bounds the transcript only, one of five prompt inputs. By design of phase 006 |
| F-029, F-030 | Settings control, validated range and the transcript in the guard sentence. Not verified |
| F-031 | Closed only if T015 finds a way to drive `summarize` in a test |
| F-032, line 188 | The dirty check leaves the patch folder out on purpose, as the README states. G1 narrows it to changed files |
| F-033 | Folded into the README row of F-019 |
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The command that counts is `gate "$(gate_list)"` from the tree after the restack. It must print a result line that ends in `passed` and then `gate exit=0`, with the test count `scratch/baseline.txt` predicts.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit, red first | 16 planned tests across eight suites, each failing before its fix. A test that needs a new symbol is written against a stub that keeps the old behavior | Swift Testing through `gate '<suites>' "$A"` |
| Mutants | One scratch mutant per new guard, listed in `tasks.md`. Each must fail a named test and is reverted with `ag checkout` | `gate '<suite>' "$A"` |
| Shell | G1, G3 and G4 of `fork.sh` | `scratch/forksh-harness.sh`, `bash -n`, `shellcheck` |
| Whole list | Every suite in `TEST_FILTERS` from the tree | `gate "$(gate_list)"` |
| Build | Release build, signature, feed, LocalVQE, settings and markers | `bash scripts/fork.sh build` |
| Review | The delta and the six patches, one gateway and one vibe lineage, three iterations each | `/deep:review` fan-out |
| Manual | None in this phase. The operator's checks follow install point C | N/A |

A red run of the two stdin tests can end the test process with signal 13, which hides every other result of that run. T024 therefore runs them alone and skips them in the main red run. `swift test` reports such an end as exit 1 with no result line, and the log holds `exited with unexpected signal code 13`. That counts as red. After the fix the same run must pass. The final review confirmed in a scratch package that `--skip` works for Swift Testing and how a signal 13 end reads in the log.

A warning count is valid only from a log that compiled the file. The final review measured this in a scratch package: a second run with no change compiles nothing and prints no warning, and a file whose time changed is compiled again. The baseline log therefore comes from the first gate of the fresh clone, whose file times all differ from the build copy.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Phase 007 of packet 010 committed with patch `0009` | Internal | Open, another session is building it | The phase cannot start |
| Goal amendments A, B, C and D | Internal | Open | A and B block the phase. C blocks only the rename. D blocks only WS-F |
| Swift toolchain and the fork cache | External | Green | No gate can run |
| Network access to `github.com/the upstream project` for `author_clone` | External | Green | The clone cannot be rebuilt |
| `pi` on LLM Gateway and `vibe` | External | Green in the review run | Move a workstream to the other executor and record it |
| "Apple Development" signing identity | Internal | Green | `fork.sh build` refuses with exit 2 |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a gate fails after the restack and cannot be repaired, `0009` comes out changed or the short deep review finds a P0.
- **Inside the clone**: a failed `restack_patches` writes no patch file. `ag rebase --abort` ends a stopped rebase and `ag reset --hard pre-restack` returns to the fixups. `ag reset --hard pre-fix` drops every fix. The clone lives in the cache and holds nothing else.
- **Procedure before the commit**: T009 proved that `transcriber-app/` and `scripts/fork.sh` held no uncommitted change, so the committed state is the state of before. If the rename ran, move the file back first. Then run `git checkout -- transcriber-app/native transcriber-app/fork/patches transcriber-app/fork/README.md scripts/fork.sh` and delete `transcriber-app/fork/markers.json`. This holds after a second fix round too, where `$C/fix-delta.patch` carries only the last round. In `references/` take back the two edits of T038 and T044 by hand, because another session may hold lines in those files. Then `author_clone` rebuilds the clone from the committed patches.
- **Procedure after the commit**: revert the one commit of this phase and run `bash scripts/fork.sh build`.
- **Installed app**: this phase installs nothing, so no undo line is needed. The staged build in the cache is replaced by the next `fork.sh build`.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Phase 007 of packet 010 committed, goal amendments A and B | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Phase 008 of packet 010, which starts after this phase's commit |
<!-- /ANCHOR:phase-deps -->

---

## Final review (Fable 5.2 high)

**Date:** 2026-12-05. **Verdict: PASS WITH CHANGES.**

The design holds: fixes amended into the six patches, fixup commits with one restack, a group kill behind a leader check and a bounded stderr read. Probes and a rehearsal in the session scratchpad confirmed the claims it rests on. The first plan also held defects that would have stopped the build or broken upstream behavior. Each one is corrected in `spec.md`, `plan.md`, `tasks.md` and `acceptance-criteria.md` and listed below. No goal file was edited. Nothing was built in the repository or the fork cache, and nothing was staged or committed.

### What was measured

| Check | Result |
|-------|--------|
| Foundation `Process` and the child's group | Confirmed. The child had pid 30586 and pgid 30586 while the probe ran in pgid 27376 |
| `kill(-pid, SIGTERM)` and a backgrounded child | It reaches the child and stderr ended after 0.00 seconds. With a kill of the single pid the child lived and stderr stayed open past 3 seconds |
| A child that ignores `SIGTERM` | It died from the `SIGKILL` sent to the group after the leader had gone, return code 0 |
| A child that leaves the group through `set -m` | It survives and holds stderr. Only the bounded read lets the runner return |
| Clear the handler, then close the read end | 800 rounds against a child that writes without pause, no crash |
| Payload write with `F_SETNOSIGPIPE` | A blocked write of 300,000 bytes came back as an error the moment the group was killed. A hook that closed stdin gave the error at once and its exit status 3 was still read. Without the flag the process died with exit 141 |
| Restack rehearsal | Scratch clone of `v0.8.6`, the nine patch files, seven fixups shaped like the planned ones, git 2.50.1. The rebase ended clean with ten commits in the old order. `0001`, `0002` and `0009` came out byte for byte the same and `0003` to `0008` changed. A fresh clone built from the nine new files had the same tree |
| A fix patch stacked on an earlier patch | It applied through a three-way merge after upstream changed the same file. The Landing Decision said the opposite and is corrected |
| `source <(sed '$d' scripts/fork.sh)` under bash 3.2.57 | It loads nothing. Sourcing a temp file works |
| `swift test --skip` with Swift Testing on Swift 6.3.3 | It works. A test process ended by signal 13 gives exit 1, no result line and `exited with unexpected signal code 13` |
| Warnings in a second run without a change | None are printed, so a warning baseline from such a run reads 0 for every file |

### Answers to the seven questions

1. **Are the fixes correct and complete?** F-001 is. The group kill reaches every descendant that stays in the hook's group, and the check `getpgid(pid) == pid` keeps it from any group the hook does not lead. If Foundation ever stops making the child a leader, the code falls back to today's single kill. On the timeout path the outcome line is written before the drain, at most 2 seconds after the timeout. On the exit path the drain comes first and is bounded at 1 second. The read is bounded in time by the wait and in size by the 4,096 byte buffer. Two leftovers are accepted and named: a child outside the group lives on, and a child outside the group that holds stdin parks the writer task until it ends. F-002, F-010, F-015, F-016, F-019 and F-024 are correct as designed. F-008, F-009, F-022, F-027 and F-028 needed the changes below.
2. **Can the restack corrupt the stack?** Not silently. Autosquash moves only fixup commits, the subjects are unique and the grep of `fix_commit` is anchored. A lost or moved hunk shows in the tree comparison, the commit count, the check for a left fixup or the fresh clone of T036. Patch files are written only after every check has passed. What was missing is now in: a `pre-restack` tag, the abort and reset lines, a stop when any of the three untouched patches differs and a rule for a second fix round.
3. **The goal amendments.** A and B are necessary and small. A's objective promised every verified P2 and now names the limit. B now says `the patch it repairs`, because the seam lands on upstream lines no patch owned, and it gets its source sentence in the parent `spec.md` first. C is cosmetic and stays optional. A fourth amendment, D, was missing: decision D3 of phase 006 freezes the cap arithmetic that F-027 changes. Amending in place is the right choice against one new patch. It keeps each patch whole and droppable, leaves every number and count alone and needs one resolution per conflict at a repin. The table argued one point with a rehearsal it misread, and a file name such as `0009a` would have avoided the renumbering, so both cells are corrected.
4. **Tests.** Every fix has a test that is red first, except the source check of F-022 and the `details` assertion of F-008, which pass at once and are proven by mutants. Four gaps are closed: a signal 13 in the red run hid every other result, `markerNamesTheCharactersNotSent` was green against its own stub, mutant M14 survived a plain text search and no test covered a child that ignores `SIGTERM`. The gates run one at a time in one cache and executors never run them, which is sound. The warning baseline was not: it came from a run that compiles nothing.
5. **D2.** The plan adds no `fork.sh` command, and T031 proves it on the usage line. G1 to G4 change existing commands and add one file to the fork layer. Nothing touches the database, a stored meeting or the operator's settings. **F-028 is inside D2.** D2 guards what the operator already holds against the work of the packet. The notice is one line the app adds to notes it is about to write, only when the operator set the cap key and a transcript went over it. Patch `0008` already changes what later notes say under the same D2, and the planned patch `0013` will change what later transcripts say. F-028 is outside decision D3 of phase 006 though, so it is built only with amendment D.
6. **The notes.** The deferred items are defensible and none should be built now. F-025 is right as a note: a stored set would stop auto-record from resuming after a crash. F-005 changes upstream lines and can break the operator's hook. The threshold half of F-009 needs a change of upstream's entry type. Two rows were wrong: F-020 was called unverified although the report read it at the line, and the empty replacement half of F-009 was planned as a fix although an upstream test pins the opposite. F-007 was read in this review: the pipe objects are released when the function returns, which closes their handles, so it stays a note.
7. **Executor split.** The seven workstreams share no file. `TranscriberController.swift` is shared only in time, seam first and WS-E after, and the tasks order that. WS-D now also owns `MeetingTemplateFileOperations.swift` in wave 1, which was already its file in wave 2.

### Changes made

1. **Goal amendment D added** and WS-F gated on it, with a waiver route for AC-018 and AC-019. Reason: decision D3 and one open criterion of phase 006 freeze the 60 and 40 percent split and the numbers 600, 400 and 4000.
2. **F-009 cut to its confirmed half.** `mergeMapsAnEmptyReplacementToNone` and its mutant are gone. Reason: the upstream test `preservesExplicitEmptyReplacement` pins the empty string as the way to delete a word, and a checked criterion of phase 002 says the existing codec tests pass unchanged.
3. **F-008 no longer edits the upstream timeout test.** The new group test carries the assertions and mutant M7 points at it. Reason: an open criterion of phase 001 says the five upstream runner tests pass unchanged.
4. **F-022 source check tightened.** The `ORDER BY` line must follow the `WHERE` line, and the file name is built in two parts. Reason: the store holds the `ORDER BY` text three times, and a criterion of phase 003 greps patch `0005` for `DictationStore.swift`.
5. **WS-D names the existing tests it must touch.** Reason: the optional return type breaks every test that awaits an import, and `importTemplatesReportsCounts` compares the whole message.
6. **WS-F arithmetic made exact,** with the numbers 579, 386 and 4035 for the amended criterion, a stub that returns 0, three existing tests that take new counts, one notice per notes on a re-summary and a wiring test when T015 finds a seam. Reason: head, tail and marker length depended on each other. Tests and fix are written in separate dispatches and must reach the same numbers.
7. **WS-A:** the backgrounded child of the group test ignores `SIGTERM`, with mutant M26. The wait after a `SIGKILL`, the free order of the two log lines and the lost stderr of a leftover child are written down.
8. **WS-G harness:** loads the script from a temp file, takes the script path as an argument and runs G1 through the real script in a scratch clone. G1 sits before the `Already pinned` return. G2 adds a suite only when it passes at the baseline.
9. **T015** expects 6 lines with `configStore.save(config)`, not 5, and confirms the upstream test of change 2.
10. **T012** no longer expects silence from `author_clone`. Reason: git prints one line per applied file.
11. **T024** proves red in two runs, and `gate` takes a skip pattern and prints the signal line.
12. **Warning checks** use `new_warnings` against a baseline log from the fresh clone, in T013, T016, T032 and T040. T014 runs on the clone.
13. **T016** checks the 192 call sites of `updateConfig` for new warnings.
14. **Restack and rollback:** `pre-restack` tag, abort and reset lines, a stop when any untouched patch differs, a second round that starts with T012 again and a rollback that no longer depends on `fix-delta.patch` and takes back `references/` by hand. CHK-013 and CHK-032 read `git diff HEAD`.
15. **Landing Decision** corrected in two cells and its closing line.
16. **Amendments A, B and C:** objective of A reworded, B reworded with its source step in the parent `spec.md`, the derived `graph-metadata.json` of phase 005 regenerated instead of edited by hand.
17. **Notes:** rows for F-008, F-009 and F-020 corrected.
18. **Smaller corrections:** 16 planned tests in eight suites, three harness checks in REQ-014, the install wording, AC-005, AC-009, AC-010 and AC-019.

### Decisions that are the operator's

- Amendments A, B, C and D, asked in one question at T010. A and B block the phase. Without C the patch keeps its name. Without D the cap and the notes stay as they are.
- Whether F-001 may wait for install point C. The operator's own filing hook does not trigger the stall, because its export child runs in a session of its own with a log file as stderr.
- F-024 and F-025, the two behavior questions of the late calendar window.
- F-005, the environment and working folder a hook runs in.
- The commit and push of T048.

### Left as it is, with the reason

- The seam stays a returned `Bool`. A read-only property on the controller would touch no call site, but both need one controller hunk in patch `0004`, and the build with the warning check now proves the 192 call sites.
- The pid of a hook that has just exited could in theory be reused by a new group leader before the group `SIGKILL`. That needs a full turn of the pid counter within microseconds and is accepted.
- The rename of F-026 stays optional. It touches nine files for a name.
