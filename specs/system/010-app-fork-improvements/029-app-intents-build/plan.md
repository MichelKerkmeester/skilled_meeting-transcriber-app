---
title: "Implementation Plan: Phase 29: app-intents-build"
description: "Measure the xcodebuild path on the fork's inputs in a probe folder, then switch fork.sh build to it with DerivedData in the fork cache, add an app check for the Shortcuts metadata, prove the check on doctored copies and update the documents that state the old behavior."
trigger_phrases:
  - "app intents build plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 29: app-intents-build

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | bash in `scripts/fork.sh`, Python 3 for the JSON read, Xcode 26.6 (`xcodebuild`), `xcodegen` 2.49.0 and the existing `transcriber-app/scripts/build_native_app.sh` |
| **Framework** | The xcodebuild path of `build_native_app.sh`, selected by `TRANSCRIBER_USE_XCODE_BUILD=1`. The phase adds no tool |
| **Storage** | None. DerivedData goes to `~/Library/Caches/transcriber-fork/xcodebuild/release` |
| **Testing** | The whole filter list, the release build with its `ok` line, doctored copies for the new check and one by-hand run of MUE-228 |

### Overview
First the new path runs once in a probe, with the inputs of `cmd_build` and a separate stage folder, so nothing in `fork.sh` changes before the numbers are known. The probe answers four questions: what `Metadata.appintents` holds, where the fork markers and settings land, whether signature and entitlements equal the build of today and how long a build takes. Then `cmd_build` switches path, `verify_shortcuts` is written from the measured contents and the documents follow. The proofs are the whole gate, the real build and the new check on doctored copies. The last tasks are the operator's by-hand run of MUE-228 and the commit.

### Carried Artifact
- **Artifact**: one commit on `main`, made by the last task on the operator's go-ahead. No patch is saved
- **Files**: the six files of the scope table in `spec.md`
- **The app tree**: unchanged in this phase

### Unknowns
Each claim below is not confirmed by source. Each has a test, and none is a task.

| Claim | Test that settles it | Where the answer goes |
|-------|----------------------|-----------------------|
| `xcodebuild` builds the fork's package set, with its macros, plugins and MLX Metal shaders, in release | `xcode_probe` exits 0 and the product exists | `scratch/probe.txt` |
| `extract.actionsdata` lists the six actions, and by which key | The probe reads its `actions` and `autoShortcuts` keys | `scratch/probe.txt`, then the list in `verify_shortcuts` |
| The fork markers and settings strings are in `Contents/MacOS/Transcriber` and not in a framework | `grep -c` of both folders for the first marker and the first setting | `scratch/probe.txt` |
| The designated requirement and the entitlements equal those of the build of today | `codesign -d -r-` and `codesign -d --entitlements -` of both bundles, compared with `diff -q` | `scratch/probe.txt` |
| The Contents/Frameworks layout still loads at run time, including Sparkle with an empty feed | Not testable by an agent. The by-hand run starts the app | `scratch/lane-check.txt` |
| The Shortcuts app lists the actions after the staged app runs, and after install | MUE-228 by hand | `scratch/lane-check.txt`, then phase 026 |
| How long a cold and a warm xcodebuild build take | `date +%s` before and after each run | `scratch/build-time.txt` |
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/025-upstream-update/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok`. Evidence: tasks.md T001 records `prev-ok` on 2026-12-09. The 2026-12-17 fresh-history rewrite orphaned the old commit ids, so the command cannot re-run in this clone
- [x] `git status --short -- transcriber-app scripts/fork.sh references` prints nothing. Evidence: tasks.md T001 records a clean status on 2026-12-09
- [x] `which xcodegen` prints a path and `xcodebuild -version | head -n 1` prints `Xcode 26.6` or newer. Evidence: tasks.md T002 records Xcode 26.6 and xcodegen 2.49.0 on 2026-12-09

### Definition of Done
- [ ] All acceptance criteria met. Open at the recB head: AC-009 is Deferred to the operator (the MUE-228 hand run). AC-001 to AC-008 are Met
- [x] `gate "$(gate_list)"` prints `Test run with 906 tests in 43 suites passed` and `gate exit=0`. Evidence: tasks.md T022 records 906 tests in 43 suites passed, `gate exit=0`, names equal on 2026-12-09
- [x] `bash scripts/fork.sh build` ends with a line that starts with `ok` and ends with `Shortcuts metadata`. Evidence: tasks.md T023 records `fork-build-warm seconds=19 exit=0` and the `ok` line ending `Shortcuts metadata` on 2026-12-09
- [x] Docs updated (spec/plan/tasks). Evidence: this closure of 2026-12-18 in the recB lane updates spec.md, plan.md, tasks.md, goal.md, acceptance-criteria.md and implementation-summary.md
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Measure on a probe, then switch the path, then prove the new check can fail

### Key Components
- **`xcode_probe`**: a shell function in the notation block of `tasks.md`. It runs `build_native_app.sh` from the build copy with the variables of `cmd_build`, with the xcodebuild switch on and a stage folder of its own.
- **`cmd_build`** in `scripts/fork.sh`: two environment lines change and one comment is replaced.
- **`verify_shortcuts`** in `scripts/fork.sh`: the new app check, called from `verify_app`.
- **`fork_lib`**: a shell function that makes a copy of `fork.sh` without its last line, so a function can be called alone on a doctored app copy.

### Data Flow
Probe, then the measured contents, then `cmd_build`, then `verify_shortcuts`, then the documents, then the proofs, then the operator's run, then the commit.

### Design Contract

The names and the wording below are binding. Where a value waits for the probe, the contract says so and the task writes the value into `scratch/probe.txt` first.

- **Probe inputs.** Same as `cmd_build` at lines 262 to 270 of `scripts/fork.sh`, except `TRANSCRIBER_INSTALL_DIR="$C/stage-probe"`, `TRANSCRIBER_USE_XCODE_BUILD=1` and `TRANSCRIBER_XCODEBUILD_DERIVED_DATA="$C/xcodebuild/release"`. The signing identity is read the same way `cmd_build` reads it, and its text goes into no file. The probe's log is saved after the line that prints the identity is removed. The probe runs twice, cold and warm, and nothing else builds in between. The stage folder of `fork.sh` is not touched, so the build of today stays as the "before" bundle.
- **`cmd_build` after the change.** The two lines `TRANSCRIBER_USE_XCODE_BUILD=1 \` and `TRANSCRIBER_XCODEBUILD_DERIVED_DATA="${CACHE}/xcodebuild/release" \` replace the one line `TRANSCRIBER_USE_XCODE_BUILD=0 \`. Every other line stays, so identity, `TRANSCRIBER_SKIP_SIGN=1`, the entitlements file, the LocalVQE settings, the empty feed and the SwiftPM scratch path are as today. The SwiftPM scratch path stays because the script still builds `transcriber-cli` with SwiftPM (lines 178 to 187).
- **Comment at line 260.** It reads: `The xcodebuild path needs xcodegen and full Xcode. It is the only path that makes Metadata.appintents, which the Shortcuts app needs to find the actions.` The line above it stays.
- **No preflight.** `build_native_app.sh` stops with `TRANSCRIBER_USE_XCODE_BUILD=1 requires xcodegen. Install with: brew install xcodegen` and exit 1 (lines 113 to 117). A second check in `fork.sh` would name the requirement in two places.
- **`verify_shortcuts <app>`.** A new function, placed between `verify_markers` and `verify_app`, called once in `verify_app` after `verify_markers` and before the `echo`. It uses `die`, as the other checks do. It does three things in order. It fails when `<app>/Contents/Resources/Metadata.appintents` is not a folder, with a message that says the Shortcuts app would list no Skilled Transcriber action. It fails when `extract.actionsdata` in that folder is missing or does not parse as JSON. It fails when one of the six actions is missing, with the message `Shortcuts action <name> is missing from <path>`. The parse follows the rule already written in `verify_markers`: read into a variable first, so a failing parser cannot end a loop with no entry, and fail when the parser fails or the list is empty.
- **The six names.** One list in `fork.sh`, in the form of `TEST_FILTERS`. The probe decides what the entries are. Candidate checks, none confirmed:
  - The keys of `actions` equal the six struct names `StartDictationIntent`, `StopDictationIntent`, `StartMeetingIntent`, `StopMeetingIntent`, `GetLastDictationIntent` and `GetLastMeetingIntent`. A system app's file uses the type name as the key, for example `CreateFolderAction` in `Shortcuts.app`.
  - The six titles `Start Dictation`, `Stop Dictation`, `Start Meeting Recording`, `Stop Meeting Recording`, `Get Last Dictation` and `Get Last Meeting Notes` appear as strings in the file. A title may be stored as a nested value, so a plain search could match a larger text than the action.
  - `autoShortcuts` holds six entries, one per `AppShortcut(` in `app-shortcuts.swift`. It may group them in a way the probe will show.
  - Existence of the folder alone. This is the fallback and does not prove six actions, so it is used only if the file has no readable list.
  The list that is read by key is chosen over a text search, because a key names one action.
- **The `ok` line.** It reads `ok    ${app}: signature, ${BUNDLE_ID}, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata`. The tail changes from `fork markers` to `Shortcuts metadata`. Older tasks that say the line ends with `fork markers` are dated records. Later tasks say that it starts with `ok` and names `fork settings`.
- **Marker location.** If the probe finds a marker or a setting string only in `Contents/Frameworks`, `verify_markers` and the settings loop in `verify_app` read that folder too, and the line and the check that name `Contents/MacOS` as the only place change with them. If the strings are in `Contents/MacOS/Transcriber`, nothing changes there.
- **Doctored copies.** `ditto` copies of the staged app go to `$C/work/doctored`. A copy of a signed bundle fails `codesign --verify` as soon as a file is removed, so `verify_app` would fail on the signature and prove nothing. The negative tests call `verify_shortcuts` alone through `fork_lib`. Three copies: no `Metadata.appintents`, an `extract.actionsdata` that is not JSON and one with a single action removed. Each must fail with its own message. The untouched copy must pass. A fourth test, `grep -c 'verify_shortcuts "${app}"' scripts/fork.sh` printing 1, shows that `verify_app` calls the check.
- **Documents.** `transcriber-app/fork/README.md`: the `local-build-settings` row names `TRANSCRIBER_USE_XCODE_BUILD=1`, the DerivedData folder, the need for `xcodegen` and full Xcode and the new check, and a row `029 app-intents-build` goes into the change table after the row of the last phase that ran. `transcriber-app/ARCHITECTURE.md`: ADR-010 gets the status `Superseded by ADR-012` and a new ADR-012 says that the build runs with `TRANSCRIBER_USE_XCODE_BUILD=1`, so the bundle holds Shortcuts metadata. `transcriber-app/manual-testing-playbook/app-shell/app-intents.md`: the second precondition says that a build made with `TRANSCRIBER_USE_XCODE_BUILD=0` carries no metadata and records `SKIP`, and that the fork build carries it. `transcriber-app/feature-catalog/app-shell/app-intents.md`: the sentence on line 27 says the fork build runs through xcodebuild and so carries the metadata file. `references/history-and-open-items.md`: one dated line.
- **Catalog and playbook checks.** The catalog anchors point at source lines, and no source line moves, so `check_catalog_anchors.py` must still end with `violations=0`. `check_playbook_scenarios.py` must too.
- **Build time.** `scratch/build-time.txt` holds four lines: `before-warm`, `xcodebuild-cold`, `xcodebuild-warm` and the exit code of each, in seconds from `date +%s`. Phase 007 recorded one SwiftPM build of 3 minutes 15 seconds in its summary. That is a different cache state and not the baseline.
- **Install.** No agent runs it. Install point E at phase 026 replaces `/Applications/Skilled Transcriber.app` with the staged app of this phase's build or a later one. The permission grants are checked there.

### Orchestration and Delegation

**Orchestration and delegation.** This section applies `.skilled/repo-rules/delegation-and-orchestration.md`.

| Route | CLI and model | Workers here |
|-------|---------------|--------------|
| `go` | `cli-opencode`, `opencode-go/deepseek-v4.1-flash#max` | 0 |
| `vibe` | `cli-mistral-vibe`, `deepseek-flash` | 0 |
| `devin` | `cli-devin`, `deepseek-v4-1-flash-1017-max` | 0 |
| `codex` | `cli-codex`, `gpt-6-luna` at xhigh, fast tier | 0 |

**Why no worker.** The edit is under 40 lines of shell and five short document changes. The proofs are builds that share one cache and run one at a time. A worker would add a handoff to verify and save no time. The main session writes and proves everything.

**Never delegated.** Commits, pushes, installs, `bash scripts/fork.sh` in any form, the gate, the build, the probe and every decision that is the operator's.

**Prose check.** The new document text is read once by the main session against the Human Voice rules of the repository before the validate task. No second reader is planned, since no prose is bulk-written.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `scripts/fork.sh` `cmd_build` (lines 244 to 272) | Builds with SwiftPM, signs locally, stages and verifies | two lines change, one comment is replaced | `bash -n` and `shellcheck` exit 0 and the build ends with its `ok` line |
| `scripts/fork.sh` `verify_app` (lines 189 to 207) | Checks signature, bundle id, feed, LocalVQE, settings and markers | one call and the `ok` tail | The doctored copies fail by message and the real build passes |
| `scripts/fork.sh` `TEST_FILTERS` (lines 101 to 145) | The gate list | unchanged | `git diff -U0 HEAD -- scripts/fork.sh` shows no line inside that block |
| `scripts/fork.sh` `cmd_install` (line 278) | Calls `verify_app` on the staged app | unchanged, now refuses a staged app with no metadata | The staged app of this phase passes it |
| `transcriber-app/scripts/build_native_app.sh` | Holds both build paths | unchanged | `git diff --quiet HEAD -- transcriber-app/scripts` exits 0 |
| `transcriber-app/native/xcode/project.yml` | Names the package and the app shell for xcodegen | unchanged | `git diff --quiet HEAD -- transcriber-app/native` exits 0 |
| `~/Library/Caches/transcriber-fork/xcodebuild/release` | Does not exist yet | created by the first xcodebuild build | `ls` shows `Build` and `SourcePackages` after the probe |
| `~/Library/Caches/transcriber-fork/spm/release` | SwiftPM scratch, 5.1 GB on 2026-12-08 | still used for `transcriber-cli` | The log of the build names it |
| Six documents | State the old behavior | updated | `grep -rn 'without Shortcuts metadata\|carries none' transcriber-app scripts` prints no live statement |
| Install point E and `/Applications/Skilled Transcriber.app` | The installed fork, with no actions | replaced by the operator at phase 026 | MUE-228 in the sample of phase 026 |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup confirms phase 025, the tools and the baselines, then runs the probe twice and writes down what it measured. Implementation changes `scripts/fork.sh` and the five documents from those numbers. Verification runs the doctored copies, the whole gate, the real build and the checkers, then the operator runs MUE-228. The phase ends with a commit and push on the operator's go-ahead.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The gate does not exercise the build path, so it cannot show this change works. Three runs count: the probe, `bash scripts/fork.sh build` and the doctored copies. The gate stays as the proof that nothing else moved.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Measure | The xcodebuild path on the fork's inputs, cold and warm | `xcode_probe`, `date +%s` |
| Measure | The signature, the entitlements and the bundle layout against the build of today | `codesign`, `diff -q`, `find` |
| Negative | The new check fails on a missing folder, a bad file and a missing action | `fork_lib`, `verify_shortcuts`, `ditto` copies |
| Static | The shell syntax and the shell lint | `bash -n`, `shellcheck` |
| Regression | The whole filter list with the same test names | Swift Testing |
| Build | Release build, signature, feed, LocalVQE, settings, markers and metadata | `bash scripts/fork.sh build` |
| Static | Catalog anchors, playbook coverage and the tool tests | `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `unittest discover` |
| Manual | MUE-228 on the staged build, then in the sample of phase 026 | The operator |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Phase 025 committed | Internal | Pending on 2026-12-08 | The phase cannot start, because both phases edit `scripts/fork.sh` |
| Xcode 26.6 at `/Applications/Xcode.app` and `xcodegen` 2.49.0 | External | Present on 2026-12-08 | The probe cannot run and the phase stops |
| Network access for SwiftPM packages in the first xcodebuild build | External | Not tested | The cold probe fails and the phase stops with the log |
| "Apple Development" signing identity for `fork.sh build` | Internal | Green | The build refuses with exit 2 |
| The operator, to run MUE-228 | Internal | Operator step | The by-hand check stays open |

<!-- /ANCHOR:dependencies -->

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: The xcodebuild build fails or runs far too long on the operator's Mac, the markers cannot be found, or the operator wants the old build back.
- **Procedure**: Before the commit, on the operator's go-ahead: `git restore -- scripts/fork.sh transcriber-app references`, then `bash -n scripts/fork.sh` prints nothing and `bash scripts/fork.sh build` ends with its old `ok` line. After the commit, on the operator's go-ahead: `git revert --no-edit <the commit>`, then the same build. The SwiftPM path returns. The folder `~/Library/Caches/transcriber-fork/xcodebuild` can stay or be deleted, since it is rebuildable. Nothing was installed by this phase. If the app was installed at point E with the new build, the undo line of `026-conversion-install/scratch/install-E.txt` restores the dated app backup and the config backup.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Phase 025 for a clean `scripts/fork.sh`, phase 028 for the kebab-case paths | Implementation |
| Implementation | Setup, because the check is written from the probe | Verification |
| Verification | Implementation | Phase 026, which installs the build and runs MUE-228 in its sample |
<!-- /ANCHOR:phase-deps -->

---
