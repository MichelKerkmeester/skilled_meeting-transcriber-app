---
title: "Implementation Plan: Phase 31: cli-dictionary"
description: "Move the dictionary browser, the transcript line rule and a reporting matcher to TranscriberCore, add a config file writer that replaces only custom_words with backup and compare and swap, add an app relay that reloads the dictionary on a notice, then add transcriber-cli dictionary on top. Each suite is written red first and each behavior test is checked by one mutant."
trigger_phrases:
  - "cli dictionary plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 31: cli-dictionary

<!-- SPECKIT_LEVEL: 3 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftPM package `transcriber-app/native` |
| **Framework** | Swift Argument Parser for the CLI, Foundation in core, one AppKit-free relay in the app target |
| **Storage** | The `custom_words` key of `<support-dir>/config.json`, and dated backups beside it. The meeting database is read only by `apply --meeting` |
| **Testing** | Swift Testing suites run by the fork gate, one mutant per behavior test, an external review through cli-pi |

### Overview
The CLI needs four things the app target keeps internal or does not have: the browser, the transcript line rule, a matcher that reports what it replaced and a safe way to write one config key. The first three move to `TranscriberCore` unchanged or with one added entry point. The fourth is a new core file plus an app relay that takes the CLI's words into the app's memory, so the app's next save carries them. The CLI commands sit on top and add parsing, output and the verify-and-retry step.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] P4 has finished and T001 recorded its gate count and test names in `scratch/baseline.txt`
- [ ] `git log -1 --format=%h` is recorded as the start commit in `goal.md` section 4
- [ ] Open questions 1 to 5 of `spec.md` are decided and recorded in `decision-record.md`

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `swift test --package-path transcriber-app/native --filter 'DictionaryCLIReadTests|DictionaryCLIWriteTests|DictionaryConfigFileTests|DictionaryApplyReportTests|DictionaryExternalChangeTests'` exits 0, and the whole gate exits 0 with the baseline count plus the new tests and 0 baseline names missing
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Shared core, thin shells.

### Key Components
- **Dictionary browser** (`transcriber-core/dictionary-browser.swift`, moved): the sort, the three filters, the tag filter, the query, the visible list, the tag counts and the bulk edits. Without the move the CLI would need a second copy of the screen's filter rules.
- **Reporting matcher** (`transcriber-core/custom-word-matcher.swift`): `applyReporting(text:customWords:)` returns the text and one record per replacement. `apply` returns its text, so there is one matcher. Without it `apply` cannot say what it changed.
- **Transcript line rule** (`transcriber-core/meeting-transcript-dictionary.swift`): `splitSpeakerPrefix`, `apply` and a reporting variant. `MeetingVocabulary` calls it. Without it the CLI would copy a regular expression that must match the app's.
- **Config file** (`transcriber-core/dictionary-config-file.swift`): reads the bytes of `config.json` and decodes `custom_words`, or takes the default list when the key is absent. It applies a change and encodes and decodes the result. Then it writes the backup, re-reads and compares the bytes and swaps the file atomically with mode 0600. Every other key is carried over from the bytes read.
- **Notice name** (`transcriber-core/paths.swift`): `com.skilled.transcriber.dictionaryChanged` beside `com.skilled.transcriber.dataChanged`.
- **Relay** (`native-app/dictionary-external-change-relay.swift`): observes the notice on the main queue, reads `custom_words` from disk and, when it differs from `config.customWords`, applies it with `updateConfig`. One line in `controller.swift` starts it beside the existing `dataDidChange` observer (line 1346).
- **Commands** (`transcriber-cli/dictionary-command.swift`): the eight subcommands, the envelope, the two refusal codes and the verify-and-retry step after a write.

### Data Flow

**List and search.** `list` reads `config.json` through the config file reader, builds a `DictionaryQuery` from the flags (`--sort az` maps to `alphabetical`, `za` to `reverseAlphabetical`, `--replacement with` to `withReplacement`), calls `DictionaryBrowser.visible` and `tagCounts` and returns the words with replacement, threshold percent, tags and added date, plus the shown and total counts. `show` finds one word by id or by normalized text.

**Add, edit and remove.** The command reads the bytes and the words. It validates every argument before any change: threshold 70 to 95, a word already present and `--rename` with one target. It builds the new list with `DictionaryEdits` or a new `CustomWord` and prints the before and after. With `--dry-run` it stops there. Otherwise the config file writer encodes and decodes the result, writes the backup, re-reads, compares and swaps. The CLI posts `com.skilled.transcriber.dictionaryChanged`. When a Skilled Transcriber process runs it waits 1.5 s, reads again and compares. A miss is written once more and checked once more, and a second miss is `config_overwritten`.

**Import and export.** `import` decodes the file with `CustomWordDictionaryCodec.decodeReportingAdjustments`, merges with `CustomWordDictionaryCodec.merge` into the current words and writes through the same path as `add`, reporting added, updated, skipped and adjusted counts. `export` encodes the current words with `CustomWordDictionaryCodec.encode` and writes the file with `--output`, or returns the array in `data.words`.

**Apply.** `apply` reads the words, takes the text from `--text`, from stdin or from the transcript of the meeting `--meeting <id>`, runs the reporting line rule and returns each replacement with line number, heard, entry matched, written, similarity and exact or fuzzy. It writes nothing to the config and nothing to the database.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

This phase is a feature, and it touches persistence and a public output, so the surfaces are listed here.

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `config.json` writer in core | None today. The app's `ConfigStore.save` is the only writer | update: new writer for one key | `DictionaryConfigFileTests` |
| `ConfigStore.save` and `updateConfig` | Write the whole config from memory on any setting change | unchanged, fed by the relay | `DictionaryExternalChangeTests` with the relay mutant |
| `MeetingVocabulary` callers (`meeting-session.swift:1070`, `controller.swift:7221`, `audio-file-import-controller.swift:224`) | Apply the dictionary to a saved transcript | unchanged, the rule moves under them | `MeetingVocabularyTests`, `MeetingVocabularyCorpusTests` |
| Browser consumers (`dictionary-view.swift`, `dictionary-browser-views.swift`, `dictionary-browser-tests.swift`) | Use the internal browser types | update: import from `TranscriberCore` | `swift build`, `DictionaryBrowserTests` |
| `transcriber-cli spec` and the CLI README | List every command for agents | update: eight entries | `DictionaryCLIReadTests` reads `specPayload()` |
| `transcriber-cli transcribe --dictionary` | Reads a dictionary file through the codec | not a consumer | `TranscriberCLITests` stays green |
| `scripts/vocabulary.py` | Reads and exports three fields of `custom_words` | not a consumer | no change, no test |

Required inventories:
- Same-class producers: `rg -n 'config.json|configURL' $S --glob '*.swift'` lists every writer of the file before T005.
- Consumers of changed symbols: `rg -n 'DictionaryBrowser|DictionaryEdits|DictionaryQuery|splitSpeakerPrefix|MeetingVocabulary.apply' transcriber-app/native` before T003 and T004.
- Matrix axes: four. Skilled Transcriber running or not. Key present, absent or malformed. `--dry-run` or not. File changed between read and swap or not.
- Algorithm invariant: after a write that exits 0, the `custom_words` decoded from disk equals the list the command printed as `after`, and every other key decodes to its value before the write.
<!-- /ANCHOR:affected-surfaces -->


---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup records P4's end state as the baseline and validates this packet. Implementation writes each suite red first, then moves the core logic, adds the config file writer, the relay and the CLI commands, then the spec entries and the README. Verification runs one mutant per behavior test, the external review, the bookkeeping, the whole gate and build, the checkpoint patch and the report.

Each task's verification is on its line in `tasks.md`. In short: T003 and T004 keep the dictionary and corpus suites at their baseline counts. T005 to T009 each turn a red suite green. T011 catches every mutant. T014 runs the whole gate with `names.sh` and the build. T015 rebuilds the tree in a scratch clone with 0 differing files.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

**Test-first rule.** Each new suite is written before its code and must fail first, by a build error for a missing symbol or by an assertion. The red run is logged in `scratch/runs.txt`. Then the code turns it green. After green, each behavior test gets one mutant: a one-line change in the code under test that must make that test fail. The mutant is reverted and the file compared with `cmp` against its copy before the mutant. A mutant no test catches is a missing test.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Config file: other keys kept, atomic swap, mode 0600, backup made and named, compare and swap refusal, decode refusal before the swap, absent key gives the default. Matcher report and line rule: records match the text change, timestamp and speaker kept, the corpus text unchanged | Swift Testing, `DictionaryConfigFileTests`, `DictionaryApplyReportTests`, the existing corpus suites |
| Integration | An `AppConfig` in memory, a CLI write, an app save, with and without the relay. The CLI commands are called through `@testable import TranscriberCLI`, as `TranscriberCLITests` does, against a temporary support folder, with an injected overwrite for the retry path | `DictionaryExternalChangeTests`, `DictionaryCLIReadTests`, `DictionaryCLIWriteTests` |
| Gate | Whole `TEST_FILTERS` list, `names.sh` against the baseline names, `bash scripts/fork.sh build` | `scripts/fork.sh` |
| Manual | SC-001 in the Agent terminal with Skilled Transcriber open, by the operator after an install the operator chooses | The built app |

No test reads the operator's `config.json` or `~/Library/Application Support/Skilled Transcriber`. Every test uses a temporary folder.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| P4 end state (`016-speaker-identification/004-cli-speaker-assignment`) | Internal | Yellow: in progress | No baseline. T001 stays open and nothing else starts |
| Swift Argument Parser, already a dependency of `TranscriberCLI` | External | Green | None. No new package |
| cli-pi with `opencode-go/deepseek-v4.1-flash` | External | Yellow: not run for this phase | T012 has no review. The phase cannot close without it or the operator's waiver |
| `xcodegen` and full Xcode on the build Mac | External | Green: required since phase 029 | `fork.sh build` cannot run |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: A dictionary write left the wrong words on disk. Or the gate fails and a fix is not in reach. Or the operator wants the phase gone.
- **Procedure**: Two levels.
  - Restore the dictionary of one write: quit Skilled Transcriber, copy the backup the command printed over the live file with `cp -p "<support-dir>/config-backup-<stamp>.json" "<support-dir>/config.json"`, relaunch Skilled Transcriber and read the words back with `transcriber-cli dictionary list`. The backup is the whole file as it was before that write, so a restore also undoes any setting the app saved after it. Pick the newest backup older than the write to undo.
  - Remove the phase: `git revert` its commit or commits. That removes the commands, the relay, the core files and the bookkeeping rows. It puts the browser and the line rule back in the app target. Words the CLI wrote stay in `config.json` as normal entries, which the app reads like any other. A build without the relay installs only by the operator's choice through `fork.sh install`.
<!-- /ANCHOR:rollback -->

---


---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | P4 finished, the open questions decided | Implementation |
| Implementation | the baseline in `scratch/baseline.txt` | Verification |
| Verification | every new suite green | the commit, on the operator's go-ahead |
<!-- /ANCHOR:phase-deps -->

---


---

<!-- ANCHOR:dependency-graph -->
## L3: DEPENDENCY GRAPH

```
T001 baseline ─► T003 browser move ─┐
                 T004 matcher + line rule ─┼─► T007 read ─┐
                 T005 config file ─► T006 relay ─► T008 write ─► T009 import, export, apply ─► T010 spec, README
                                                                                 │
                 T011 mutants ─► T012 review ─► T013 bookkeeping ─► T014 gate ─► T015 patch ─► T016 report
```

### Dependency Matrix

| Component | Depends On | Produces | Blocks |
|-----------|------------|----------|--------|
| Core browser | baseline | public browser types | read commands |
| Reporting matcher and line rule | baseline | `applyReporting` and the core line rule | apply |
| Config file and relay | baseline | safe single-key write, app reload | write commands, import |
| CLI commands and spec | the three above | eight commands and their spec entries | review, gate, patch |
<!-- /ANCHOR:dependency-graph -->

---

<!-- ANCHOR:critical-path -->
## L3: CRITICAL PATH

1. **T005 config file and T006 relay** - about one working session - CRITICAL
2. **T008 write commands with verify and retry** - about one working session - CRITICAL
3. **T011 mutants and T012 review** - about half a session, plus the review's run time - CRITICAL
4. **T014 gate and build** - about 15 minutes idle, longer under load - CRITICAL

**Total Critical Path**: about three working sessions, an estimate from the size of phase 012 and phase 030.

**Parallel Opportunities**:
- T003 browser move and T004 matcher and line rule touch different files and can run together after T001
- T010 README and the catalog drafts of T013 can start once the command surface of `scratch/cli-surface.md` is frozen
<!-- /ANCHOR:critical-path -->

---

<!-- ANCHOR:milestones -->
## L3: MILESTONES

| Milestone | Description | Success Criteria | Target |
|-----------|-------------|------------------|--------|
| M1 | Core moved | The dictionary, browser and corpus suites pass at their baseline counts after T003 and T004 | After T004 |
| M2 | Safe write proven | `DictionaryConfigFileTests` and `DictionaryExternalChangeTests` pass, and the relay mutant fails a test | After T006 |
| M3 | Commands done | The three CLI suites pass and `specPayload()` holds eight `dictionary` names | After T010 |
| M4 | Ready to commit | The gate, `names.sh`, the build, the checkers and the patch rebuild all pass | After T015 |
<!-- /ANCHOR:milestones -->

---

## L3: ARCHITECTURE DECISION RECORD

The full records are in `decision-record.md`. In short:

### ADR-001: Shared dictionary logic moves to TranscriberCore

**Status**: Accepted for this plan

**Context**: The CLI cannot reach the app target's internal browser, line rule or bulk edits.

**Decision**: Move them to core with public members and add a reporting matcher entry point.

**Consequences**:
- One rule for the screen and the CLI, guarded by the existing suites
- A larger fork delta in core. Mitigation: the moved logic is unchanged and only access levels change

**Alternatives Rejected**:
- A CLI copy of the rules: two rules drift apart

### ADR-002: Write while the app runs, with a relay and a check after

**Status**: Accepted for this plan

**Context**: The app saves its whole config from memory and never re-reads the file.

**Decision**: Replace one key with backup and compare and swap, post a notice the app reloads on, then verify and retry once.

**Consequences**:
- Writes work from the Agent terminal inside the app
- A 1.5 s wait when Skilled Transcriber runs. Mitigation: no wait when it does not

**Alternatives Rejected**:
- Refuse every write while Skilled Transcriber runs: the Agent terminal runs inside the app

### ADR-003: The command surface

**Status**: Accepted for this plan

**Context**: Agents need the screen's four groups of actions with no hidden change.

**Decision**: Eight subcommands, `--dry-run` on every write, a threshold outside 70 to 95 refused.

**Consequences**:
- An agent can show the operator the exact change first
- More flags to document. Mitigation: `transcriber-cli spec` and the README carry them

**Alternatives Rejected**:
- Clamping a threshold as `CustomWord.init` does: it stores a value nobody typed

### ADR-004: The operator's boundary

**Status**: Accepted for this plan

**Context**: `AGENTS.md` says a settings change waits until Skilled Transcriber is closed.

**Decision**: The agent reference asks for `--dry-run` and then the operator's yes for each write. Amending the boundary text stays the operator's open item.

**Consequences**:
- Each write is approved
- The boundary text and the tool disagree until the operator decides. Mitigation: the report names it

**Alternatives Rejected**:
- Amending `AGENTS.md` in this phase: not the implementer's call

---
