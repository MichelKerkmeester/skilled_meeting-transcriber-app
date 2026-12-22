---
title: "Decision Record: Phase 31: cli-dictionary"
description: "The four design decisions the implementer made for this plan and the operator decisions of 2026-12-09 that opened the CLI dictionary phase."
trigger_phrases:
  - "cli dictionary decision record"
  - "031-cli-dictionary operator decisions"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/031-cli-dictionary"
    last_updated_at: "2026-12-09T15:21:48Z"
    last_updated_by: "plan-author"
    recent_action: "Recorded the design decisions and the operator decisions"
    next_safe_action: "Decide open questions 1 to 5 of spec.md before the tasks that need them"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "plan-031-cli-dictionary"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Decision Record: Phase 31: cli-dictionary

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

`$S` is `transcriber-app/native/sources`. Line numbers were read in the working tree of 2026-12-09 on `main` at `02883c7`. ADR-001 to ADR-004 are design records the implementer decided for this plan, from decisions D1 to D4 of `scratch/state.md`. They are not operator answers. The operator's answers are in the Operator Decisions table below.

---

<!-- ANCHOR:adr-001 -->
## ADR-001: Shared dictionary logic moves to TranscriberCore

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted for this plan |
| **Date** | 2026-12-09 |
| **Deciders** | The implementer, for this plan (design decision D1) |

---

<!-- ANCHOR:adr-001-context -->
### Context

`transcriber-cli dictionary list` must give the Dictionary screen's answer, and `apply` must split a transcript line the way the app does. The rules live in the app target as internal types: `DictionaryBrowser`, its query, sort and filters and `DictionaryEdits` in `$S/native-app/dictionary-browser.swift`, and `MeetingVocabulary.splitSpeakerPrefix` and `apply` in `$S/native-app/meeting-vocabulary.swift:18` and `29`. The matcher in core, `CustomWordMatcher.apply` (`$S/transcriber-core/custom-word-matcher.swift:103`), returns text only, so it cannot say what it replaced.

The CLI target already depends on and imports `TranscriberApp` (`transcriber-app/native/Package.swift:117-124`, `$S/transcriber-cli/captures-command.swift:8`). It cannot reach an internal symbol there.

### Constraints

- The screen, the meetings and the CLI must match words with one rule
- The moved code must not change what the app matches, which the corpus suites guard
- `dictionary-browser.swift` imports only `Foundation` and `TranscriberCore`, so it moves without new dependencies
<!-- /ANCHOR:adr-001-context -->

---

<!-- ANCHOR:adr-001-decision -->
### Decision

**We chose**: Move the browser file to `TranscriberCore` with public members. Add `CustomWordMatcher.applyReporting(text:customWords:)` with `apply` calling it. Put the transcript line rule in a new core file that `MeetingVocabulary` calls.

**How it works**: `$S/transcriber-core/dictionary-browser.swift` holds the same types under the same names. The app's views and the browser tests import them from core. `applyReporting` returns the text and one record per replacement: the words heard, the entry matched, the replacement written, the similarity and exact or fuzzy. `apply` returns its text. `$S/transcriber-core/meeting-transcript-dictionary.swift` holds `splitSpeakerPrefix`, `apply` and a reporting variant, and the two `MeetingVocabulary` functions become one-line calls. A new `dictionary-config-file.swift` in core reads, changes and writes the dictionary of a config file (ADR-002).

**What would change it**: Upstream moving the browser or the vocabulary rule itself at a repin, or a measured difference in a corpus suite after the move.
<!-- /ANCHOR:adr-001-decision -->

---

<!-- ANCHOR:adr-001-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Move to core, public** | One rule for screen, meetings and CLI. Pure data logic sits with the other dictionary types | A larger fork delta in core at the next repin | 8/10 |
| A CLI copy of the browser and the line rule | No app file changes | Two rules drift apart, and nothing tests that they agree | 2/10 |
| Make the app types public in place | Small diff. The CLI already imports `TranscriberApp` | The CLI would depend on the app target for pure data logic, and the app target carries AppKit and model runtimes the logic does not need | 5/10 |

**Why this one**: The CLI must give the screen's answer, and only one shared rule makes that true by construction.
<!-- /ANCHOR:adr-001-alternatives -->

---

<!-- ANCHOR:adr-001-consequences -->
### Consequences

**What improves**:
- `dictionary list` and the screen return the same words in the same order for the same query
- `apply` lists each replacement, and the app keeps one matcher

**What it costs**:
- More fork lines in core at the next repin. Mitigation: the moved logic is unchanged, and only access levels and imports change

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| The move changes matching for meetings | M | The corpus suites keep their baseline counts, and T011 runs a mutant per new behavior test |
| A consumer of the browser types is missed | L | `rg -n 'DictionaryBrowser\|DictionaryEdits\|DictionaryQuery'` before T003, and `swift build` |
<!-- /ANCHOR:adr-001-consequences -->

---

<!-- ANCHOR:adr-001-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The CLI cannot reach the internal types, and `apply` cannot report today |
| 2 | **Beyond Local Maxima?** | PASS | Three options compared |
| 3 | **Sufficient?** | PASS | One moved file, one new entry point, one new core file |
| 4 | **Fits Goal?** | PASS | The operator asked for list, search and apply through the CLI |
| 5 | **Open Horizons?** | PASS | Any later tool that needs the dictionary reads the same core rule |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-001-five-checks -->

---

<!-- ANCHOR:adr-001-impl -->
### Implementation

**What changes**:
- `$S/transcriber-core/dictionary-browser.swift` created, `$S/native-app/dictionary-browser.swift` deleted
- `$S/transcriber-core/custom-word-matcher.swift` gains `applyReporting`
- `$S/transcriber-core/meeting-transcript-dictionary.swift` created, `$S/native-app/meeting-vocabulary.swift` calls it

**How to roll back**: Revert the phase commit. The browser and the line rule return to the app target unchanged.
<!-- /ANCHOR:adr-001-impl -->
<!-- /ANCHOR:adr-001 -->

---

<!-- ANCHOR:adr-002 -->
## ADR-002: Write while the app runs, with backup, compare and swap, a reload relay and a check after

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted for this plan |
| **Date** | 2026-12-09 |
| **Deciders** | The implementer, for this plan (design decision D2) |

---

<!-- ANCHOR:adr-002-context -->
### Context

The dictionary is the `custom_words` key of `config.json`. The app loads the file once at launch (`$S/native-app/controller.swift:1066`) and holds the config in memory. `updateConfig` saves on any setting change (`controller.swift:2265`, save at `2374`), and `ConfigStore.save` writes the whole config atomically with mode 0600 (`$S/native-app/config-store.swift:126-127`). Nothing watches the file. So a dictionary edit written while the app runs is lost at the app's next save of any setting.

The config decoder reads the key with `try?` and falls back to the one-word default (`$S/native-app/models.swift:2941`, default at `2429-2431`). A malformed write would therefore reset the operator's dictionary in silence.

The Agent terminal of phase 030 runs inside the app, so the commands an agent runs there always meet a running Skilled Transcriber.

### Constraints

- No operator edit may be lost without a loud failure
- Every other setting keeps its value
- The file keeps mode 0600
- `fork.sh install` already names a config backup `config-backup-<stamp>.json` beside `config.json` (`scripts/fork.sh:664-666`)
<!-- /ANCHOR:adr-002-context -->

---

<!-- ANCHOR:adr-002-decision -->
### Decision

**We chose**: The CLI replaces only `custom_words`, with a dated backup, a compare and swap, an atomic write with mode 0600 and a decode check. It posts a notice that the app reloads the dictionary on, then verifies the file and retries once.

**How it works**: The CLI reads the bytes, decodes the dictionary, applies the change, encodes the result and decodes it again. A result that does not decode is refused before anything is written. It saves `config-backup-<stamp>.json` with mode 0600 beside `config.json` and prints its path. There is no `--no-backup`. It compares the bytes it read with the file right before the swap and stops with `config_changed` when they differ. It swaps the file atomically with mode 0600, keeping every other key. Then it posts the distributed notice `com.skilled.transcriber.dictionaryChanged`. A new app file, `dictionary-external-change-relay.swift`, observes it, reads `custom_words` from disk and, when it differs from the app's copy, applies it with `updateConfig`, so the app's next save carries the CLI's words. One line in `controller.swift` starts the relay. When a Skilled Transcriber process runs, the CLI waits 1.5 s, reads the file again and compares. On a miss it writes once more and checks again. A second miss is `config_overwritten` with the fix "Close Skilled Transcriber, then run the command again". The command either confirms the words are on disk or fails loudly, and the backup holds the earlier file.

As built (2026-12-09): the check after the write asks whether this command's change is on disk, matched by word id, not whether the whole file equals the command's list, so a word the operator adds in the app during the wait is not taken for a lost write. A retry reads the file as the app left it and applies the same change to those words, so an edit the app saved in between is kept, and a change that no longer applies there answers with its own refusal. The retry makes a second backup, and `config_overwritten` names both. A `config.json` that is a symbolic link is followed, so the link stays, and a leading byte order mark is kept. These come from the independent review (`scratch/review.md`).

The residual window is an app save in the milliseconds between the compare and the swap, which the verify and retry closes, or a Skilled Transcriber build older than this one with no relay. The second cannot happen with the bundled CLI, because the CLI and the app ship in one bundle.

**Proof by test**: an `AppConfig` in memory, a CLI write, then an app save. Without the relay (the mutant) the save drops the words. With the relay they stay. Plus the compare and swap refusal, the backup, mode 0600, every other key unchanged and a malformed result refused before the swap.

**What would change it**: Three things. A test or a field report of a lost word despite the relay. A relay read path that cannot avoid the default-list fallback (open question 3 of `spec.md`). The operator ruling that no setting is written while Skilled Transcriber runs.
<!-- /ANCHOR:adr-002-decision -->

---

<!-- ANCHOR:adr-002-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Single-key write, relay, verify and retry** | Works from the Agent terminal inside the app. Every write is confirmed or fails loudly | A new app file and a 1.5 s wait when Skilled Transcriber runs | 8/10 |
| Refuse every write while Skilled Transcriber runs | Simple. Matches the `AGENTS.md` boundary text | The Agent terminal runs inside the app, so every dictionary command from it would be refused and the feature would not exist where the operator uses it | 3/10 |
| Write the whole config from the CLI | One write path | Overwrites settings the CLI never read, and races the app on every key | 1/10 |
| Write and hope the app does not save | No app change | An app save of any setting drops the words in silence | 0/10 |

**Why this one**: It is the only option that works inside the app and never loses a word without saying so.
<!-- /ANCHOR:adr-002-alternatives -->

---

<!-- ANCHOR:adr-002-consequences -->
### Consequences

**What improves**:
- A word added from the Agent terminal shows in the open Dictionary screen and survives the app's next save
- A refused or failed write leaves `config.json` byte-identical and names why

**What it costs**:
- One backup per write beside `config.json`. Mitigation: each is a small file with mode 0600, and pruning is the operator's call
- A 1.5 s wait after a write while Skilled Transcriber runs. Mitigation: no wait when it does not

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| The relay reads through `ConfigStore.loadForReading()`, whose decode falls back to the default list | H if it applied the default | Open question 3: decode `custom_words` with the strict codec and apply nothing when that fails |
| Two writes in one minute collide on the backup name | M | Open question 2: never overwrite a backup |
<!-- /ANCHOR:adr-002-consequences -->

---

<!-- ANCHOR:adr-002-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | Without it the app's next save drops every CLI write |
| 2 | **Beyond Local Maxima?** | PASS | Four options compared |
| 3 | **Sufficient?** | PASS | One core writer, one app file, one line in the controller |
| 4 | **Fits Goal?** | PASS | The operator wants agents to use the dictionary, and agents run inside the app |
| 5 | **Open Horizons?** | PASS | Another single-key setting could reuse the writer and the relay pattern later |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-002-five-checks -->

---

<!-- ANCHOR:adr-002-impl -->
### Implementation

**What changes**:
- `$S/transcriber-core/dictionary-config-file.swift` and `$S/transcriber-core/paths.swift`: the writer and the notice name
- `$S/native-app/dictionary-external-change-relay.swift` and one line in `controller.swift`: the relay

**How to roll back**: For one write, quit Skilled Transcriber and copy the printed backup over `config.json`. For the phase, revert its commit. Words already written stay as normal entries.
<!-- /ANCHOR:adr-002-impl -->
<!-- /ANCHOR:adr-002 -->

---

<!-- ANCHOR:adr-003 -->
## ADR-003: The command surface

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted for this plan |
| **Date** | 2026-12-09 |
| **Deciders** | The implementer, for this plan (design decision D3) |

---

<!-- ANCHOR:adr-003-context -->
### Context

The operator asked for four groups: (1) list and search (2) add, edit and remove (3) import and export (4) apply to text. An agent must be able to show the operator the exact change before it happens. `CustomWord.init` clamps a threshold into 0.70 to 0.95 without a word (`$S/transcriber-core/custom-word-matcher.swift:29`, `66-69`), and the Dictionary screen's slider cannot leave that range.

### Constraints

- The output follows the existing JSON envelope and error codes of `transcriber-cli`
- `transcriber-cli spec` lists every command with usage and examples
- A word is found by id or by its text
<!-- /ANCHOR:adr-003-context -->

---

<!-- ANCHOR:adr-003-decision -->
### Decision

**We chose**: `transcriber-cli dictionary` with `list`, `show`, `add`, `edit`, `remove`, `import`, `export` and `apply`, as `scratch/cli-surface.md` states.

**How it works**: Every write takes `--dry-run`, which prints what would change and writes nothing. `add` and `edit` reject a threshold outside 70 to 95 percent instead of clamping it. `add` refuses a word already present by normalized key and says to use `edit`. When the key is absent the CLI shows the app's built-in default list, and the first write stores it. `apply` never saves.

As built (2026-12-09): `config_changed` exits 7 and `config_overwritten` exits 8, the next free codes, so exit 6 stays `database_error` alone (open question 1). The backup is `config-backup-<yyyy-MM-dd-HHmmss>.json` in local time, beside `config.json`, mode 0600, created exclusively, with `-2`, `-3` and so on when two writes share a second (open question 2). A stored `custom_words` value that does not decode is listed as the built-in default with a warning, and every write is refused until it is restored; a missing `config.json` is `not_found`, never an invented dictionary (open question 5). A word is found by id, or by the key an import merges on, and a text two stored words share is refused with both ids (open question 4). An import clamps a threshold outside the range and counts it in `adjustedThresholdCount`, as the screen's import does; only a typed `--threshold` is refused. `export` takes `--dry-run` too and never overwrites a file. A command that changes nothing writes nothing.

**What would change it**: The operator asking for a command outside these four groups, or upstream adding its own dictionary CLI at a repin.
<!-- /ANCHOR:adr-003-decision -->

---

<!-- ANCHOR:adr-003-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Eight subcommands, dry run on every write, refuse out-of-range thresholds** | Each action is one command. The agent shows the change first | More flags to document | 8/10 |
| Clamp a threshold as `CustomWord.init` does | Never refuses | Stores a value the operator did not type | 3/10 |
| One `dictionary set` that takes a whole list | One write command | An agent would rewrite the whole dictionary to change one word | 2/10 |

**Why this one**: It maps one to one onto the operator's four groups, and nothing changes without a preview.
<!-- /ANCHOR:adr-003-alternatives -->

---

<!-- ANCHOR:adr-003-consequences -->
### Consequences

**What improves**:
- An agent can show the operator the exact before and after of any write
- A typo in a threshold fails instead of landing as a different number

**What it costs**:
- Eight `spec` entries and a README section to keep current. Mitigation: a test reads `specPayload()` for the eight names

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A caller reads a refusal as `database_error` | L | Decided: `config_changed` exits 7 and `config_overwritten` exits 8, so each refusal has its own exit code |
<!-- /ANCHOR:adr-003-consequences -->

---

<!-- ANCHOR:adr-003-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | No dictionary command exists today |
| 2 | **Beyond Local Maxima?** | PASS | Three options compared |
| 3 | **Sufficient?** | PASS | One command per action the operator named |
| 4 | **Fits Goal?** | PASS | The four groups are the operator's answer |
| 5 | **Open Horizons?** | PASS | The surface follows the `meetings` and `speakers` command shape |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-003-five-checks -->

---

<!-- ANCHOR:adr-003-impl -->
### Implementation

**What changes**:
- `$S/transcriber-cli/dictionary-command.swift`: the eight subcommands
- `$S/transcriber-cli/cli.swift`: registration, the two refusal codes and eight `specPayload` entries

**How to roll back**: Revert the phase commit. No stored data depends on the commands.
<!-- /ANCHOR:adr-003-impl -->
<!-- /ANCHOR:adr-003 -->

---

<!-- ANCHOR:adr-004 -->
## ADR-004: The operator's boundary on settings writes

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted for this plan |
| **Date** | 2026-12-09 |
| **Deciders** | The implementer, for this plan (design decision D4). Amending the boundary text is the operator's |

---

<!-- ANCHOR:adr-004-context -->
### Context

The project `AGENTS.md` says a settings change waits until Skilled Transcriber is closed and a dated backup exists. The dictionary commands of ADR-002 write while the app runs, with the backup made by the command itself.

### Constraints

- The implementer does not amend the operator's boundary text
- Each write must still have the operator's consent
<!-- /ANCHOR:adr-004-context -->

---

<!-- ANCHOR:adr-004-decision -->
### Decision

**We chose**: The agent reference in the skill says to run `--dry-run` first, then a write only on the operator's yes for that change. Amending the boundary text stays an open item in the report.

**How it works**: `references/cli-capabilities.md` states the rule in its dictionary section. The phase report names the gap between the boundary text and the tool, and the operator decides whether to amend `AGENTS.md`.

**What would change it**: The operator amending the boundary to allow dictionary writes while Skilled Transcriber runs, or ruling that the commands must refuse while it runs, which would reopen ADR-002.
<!-- /ANCHOR:adr-004-decision -->

---

<!-- ANCHOR:adr-004-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Dry run, then a write on the operator's yes, boundary left to the operator** | Each write is approved. The operator keeps the boundary | The boundary text and the tool disagree until the operator decides | 8/10 |
| Amend `AGENTS.md` in this phase | Text and tool agree | Not the implementer's call | 2/10 |
| Let an agent write without asking | Fast | Breaks the boundary and the operator's control | 0/10 |

**Why this one**: It keeps every write approved and leaves the boundary with its owner.
<!-- /ANCHOR:adr-004-alternatives -->

---

<!-- ANCHOR:adr-004-consequences -->
### Consequences

**What improves**:
- The operator sees and approves each dictionary change

**What it costs**:
- One question per write. Mitigation: one command can change many words

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| An agent skips the dry run | M | The skill reference states the rule, and every write prints its backup path for a restore |
<!-- /ANCHOR:adr-004-consequences -->

---

<!-- ANCHOR:adr-004-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The tool writes settings while the app runs, which the boundary text does not allow |
| 2 | **Beyond Local Maxima?** | PASS | Three options compared |
| 3 | **Sufficient?** | PASS | One rule in one reference |
| 4 | **Fits Goal?** | PASS | The operator keeps control of the settings |
| 5 | **Open Horizons?** | PASS | The operator can amend the boundary later without a code change |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-004-five-checks -->

---

<!-- ANCHOR:adr-004-impl -->
### Implementation

**What changes**:
- `references/cli-capabilities.md`: the dry-run-then-yes rule in the dictionary section
- The phase report: the open item on the boundary text

**How to roll back**: Remove the rule with the rest of the phase docs.
<!-- /ANCHOR:adr-004-impl -->
<!-- /ANCHOR:adr-004 -->

---

<!-- ANCHOR:adr-005 -->
## ADR-005: The checkpoint-patch proof is superseded by the fork-model switch

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted for closure, recorded in the fixA lane |
| **Date** | 2026-12-18 |
| **Deciders** | The fixA lane worker, recording a supersession that later packets already decided. Amending it is the operator's |

---

<!-- ANCHOR:adr-005-context -->
### Context

AC-018 and T015 ask for a checkpoint patch of the whole phase, rebuilt in a scratch clone at the start commit with 0 differing files. The proof ran on 2026-12-09 against P4's end state, not the bare start commit, and found 1 differing file of 107, the `agent-terminal` marker line in `transcriber-app/fork/markers.json`, which another phase changed. The packet's `scratch/` records are gitignored and absent from this checkout, so the proof cannot be re-run here.

The deliverable the criterion proofs has been retired on purpose. 014-fork-model-switch deleted the patch folder and made the tree the source (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38-40`), and `app/fork/README.md:18-20` states that nothing applies the patches and nobody edits them. 076-retire-upstream-repin retired the remaining repin tooling. A checkpoint patch of this phase can no longer be produced or applied, so the criterion as written cannot be met by anyone.
<!-- /ANCHOR:adr-005-context -->

---

<!-- ANCHOR:adr-005-decision -->
### Decision

**We chose**: AC-018 is `Superseded`, not `Met` and not `Waived`. The phase's changes are carried by the commits on `main` in the tree, which is what the fork model switched to, and the gate at the closing head re-proves the behavior the patch used to carry.

**How it works**: The waiver cell of AC-018 names this ADR. T015 and the goal box that asked for the patch rebuild stay unticked with a supersession note, because no agent may fabricate a patch proof for a deliverable that no longer exists.

**What would change it**: The operator restoring a patch-based fork model, which would reopen the proof obligation.
<!-- /ANCHOR:adr-005-decision -->
<!-- /ANCHOR:adr-005 -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | Add command line features so an AI agent can use the dictionary properly | The operator asked for it on 2026-12-09 | None | spec.md, REQ-007, REQ-008, REQ-009, REQ-010 |
| Q002 | Document the work in a new phase, P31 | The operator's answer to the planner on 2026-12-09 | None | spec.md, tasks.md |
| Q003 | Build all four dictionary command groups: (1) list and search (2) add, edit and remove, one or many (3) import and export with the Dictionary screen's JSON file (4) apply to a text or a meeting transcript without saving | The operator's answer to the planner on 2026-12-09 | None | REQ-007, REQ-008, REQ-009, REQ-010, ADR-003 |
| Q004 | The playbook root rule is amended so a step may create a synthetic folder. | Tests must never touch the real library, so synthetic folders are required. | None | scratch/loop/convergence.md |
| Q005 | After the reboot the lost loop fixes were rebuilt by replaying the recorded file edits from the session transcripts, not rerun fresh. | The per-iteration notes and the transcripts survived the reboot, holding about 54 recorded file edits plus shell edits. | None | scratch/loop/convergence.md |
| Q006 | The replay recovery decision is added to the decision record by hand, as Q005. | Not stated. | None | decision-record.md |
<!-- /ANCHOR:operator-decisions -->

---

<!-- ANCHOR:operator-answers-verbatim -->
## Appendix: Verbatim Operator Answers

Each appendix item uses the same id as its operator decision. The planner's question text and its offered options are not on file in this packet. The answers below are quoted as the planning brief of 2026-12-09 gave them.

### Q001

Request:
```text
also add command line features so ai can use dictioanry properly
```

### Q002

Answer:
```text
docs in this new phase P31
```

### Q003

Answer:
```text
all four dictionary command groups: (1) list and search (words with replacement, threshold and tags; filter by text or tag; show one word); (2) add, edit, remove (one or many); (3) import and export (the same portable JSON file the Dictionary screen uses); (4) apply to text (run the dictionary matcher on a given text or a meeting transcript and show what it would replace, without saving)
```

### Q004
<!-- source: claude:71283804-784e-44b8-aa38-7af3b7cd352c:toolu_01EA5tWQQjTNzxNTZkSMYnP9:2 -->

Question:
```text
The P31 dictionary loop added playbook steps that run shell commands to set up synthetic test folders. The playbook's root rule says each step is one app action or one transcriber-cli command, so those steps break it. How should that be resolved?
```

Options:
```text
Amend the rule (Recommended)
Move setup into a script
Leave as is
```

Answer:
```text
Amend the rule (Recommended)
```

### Q005
<!-- source: claude:71283804-784e-44b8-aa38-7af3b7cd352c:toolu_01LhhNAQTkVSjcfVuAaCijV7:0 -->

Question:
```text
The Mac rebooted at about 12:07 and wiped /private/tmp, which killed all three workers. Most of the work survived. The P4 loop finished: its patch was saved in the packet folder and proved byte-identical at 12:02. The zoom and people UI code is in the main tree and passed the full gate (1575 tests). The P31 dictionary loop's fixes are lost. That covers iterations 1 to 4 plus most of iteration 5, and they lived only in a clone under /private/tmp. The per-iteration notes survived, and so did the session transcripts, which hold about 54 recorded file edits plus shell edits. How should I recover P31?
```

Options:
```text
Replay from transcripts (Recommended)
Re-run the fixes fresh
Ship pre-loop P31
```

Answer:
```text
Replay from transcripts (Recommended)
```

### Q006
<!-- source: claude:71283804-784e-44b8-aa38-7af3b7cd352c:toolu_01LrzoQb3aqBNz2a3nKBt74v:1 -->

Question:
```text
The P31 recovery choice "Replay from transcripts" (how the dictionary loop was rebuilt after the reboot) never appeared in the decision queue, so it isn't in the 031 decision record. Should I add it by hand?
```

Options:
```text
Add it by hand (Recommended)
Leave it out
```

Answer:
```text
Add it by hand (Recommended)
```

<!-- /ANCHOR:operator-answers-verbatim -->
