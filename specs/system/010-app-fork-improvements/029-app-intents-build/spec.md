---
title: "Feature Specification: Phase 29: app-intents-build"
description: "The fork build is made with SwiftPM and ships without Metadata.appintents, so the Shortcuts app lists none of Skilled Transcriber's six actions. By the operator's decisions of 2026-12-08 this phase makes fork.sh build use xcodebuild always and makes verify_app fail when the metadata is missing."
trigger_phrases:
  - "app intents build"
  - "phase 29 app intents build"
  - "shortcuts metadata fork build"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 29: app-intents-build

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the recB lane, the MUE-228 hand run and the Metal toolchain decision deferred to the operator |
| **Created** | 2026-12-08 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 29 of 29 by number. It runs after phase 025 and before phase 026 |
| **Predecessor** | 025-upstream-update |
| **Successor** | 026-conversion-install |
| **Handoff Criteria** | One commit is on `main`. `bash scripts/fork.sh build` ends with an `ok` line that names `Shortcuts metadata`, the staged app holds `Contents/Resources/Metadata.appintents` with the six actions, the whole filter list passes with 906 tests in 43 suites and the same test names, `delta_check` prints the line it printed before the phase and `scratch/build-time.txt` holds the build time before and after |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 29** of the Skilled Transcriber app fork improvements specification. It makes the fork build carry the App Intents metadata, so the Shortcuts app can list the six Skilled Transcriber actions. The phase has the number 29 because it was added last. It runs right after phase 025 and before phase 026, so install point E at phase 026 carries Shortcuts and the sample run of phase 026 can run scenario MUE-228.

**Scope Boundary**: `scripts/fork.sh` (the build command, the app check and one comment) and five documents that state the old behavior. No file under `transcriber-app/native` or `transcriber-app/scripts` changes. `build_native_app.sh` already has the xcodebuild path, and this phase only selects it. No Swift source, test, filter or setting changes.

**Dependencies**:
- Phase 025 committed, because both phases edit `scripts/fork.sh`
- Phase 028 for the kebab-case paths in `transcriber-app/native/xcode/project.yml`
- Xcode 26.6 and `xcodegen` 2.49.0 on the build Mac, both present on 2026-12-08

**Deliverables**:
- One commit on `main` with the changes to `scripts/fork.sh` and the five documents, made on the operator's go-ahead
- `scratch/probe.txt` with the measured contents of `Metadata.appintents`, where the fork markers and settings land, and the signature comparison
- `scratch/build-time.txt` with the build time before and after, cold and warm
- `scratch/negative.txt` with the output of the app check on doctored copies
- No new test suite and no change to `TEST_FILTERS`

**Swarm**: 0 workers. The change is one script and five documents, and the proofs need one build at a time on this Mac. The main session does the work. No read-only hunt is planned, because the sources named below were read in full.

**Upstream overlap**: None. Upstream builds with xcodebuild already, and `transcriber-app/scripts/build_native_app.sh` is not edited. The fork only stops opting out of that path.

**Upstream update cost**: None added. No file of the merge changes. A later upstream line in `build_native_app.sh` or `project.yml` merges as before.

**User-visible check after install**: After install point E the Shortcuts app lists six actions under Skilled Transcriber: Start Dictation, Stop Dictation, Start Meeting Recording, Stop Meeting Recording, Get Last Dictation and Get Last Meeting Notes. Scenario MUE-228 runs in the sample of phase 026.

**Worth doing**: The operator's call of 2026-12-08, `Plan a phase for it`. The fork is the only install, and today it has no Shortcuts or Siri entry point at all.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
`scripts/fork.sh build` sets `TRANSCRIBER_USE_XCODE_BUILD=0`, so `build_native_app.sh` compiles the app with `swift build`. The App Intents metadata extraction runs only for a real Xcode application target, so the staged app has no `Contents/Resources/Metadata.appintents` and the Shortcuts app lists none of the actions. Scenario MUE-228 tells the tester to record `SKIP` for this fork. The intents are in the source and compile, but nothing in the bundle announces them.

### Purpose
The fork build holds `Metadata.appintents`, and `verify_app` fails when it is missing or lacks the six actions, so a later change cannot take the actions away without a red build.

### Rules Applied
- The operator's decisions of 2026-12-08, quoted from the brief of this phase. `Plan a phase for it` is the go-ahead to plan, recorded as Q131 in `../decision-record.md`. `Before 026 (Recommended)` puts this phase after phase 025 and before phase 026. `Always xcodebuild (Recommended)` means `fork.sh build` always uses the xcodebuild path and `verify_app` fails when `Metadata.appintents` is missing. That needs `xcodegen` on any Mac that builds the fork.
- Goal decision D4 of `../goal.md`: a claim the source does not confirm is a test or a note, never a patch. Section 3 of `plan.md` lists each unconfirmed claim with the test that settles it.
- Goal decision D6 of `../goal.md` names phases 013 to 028 and covers comments, labels, names, paths and docs only. This phase changes the logic of a build script, so D6 does not cover it. The operator's answers above are the authority, and the log of `../goal.md` records the gap.
- Signing and entitlements stay as `cmd_build` sets them. "Local signing keeps a stable identity, so macOS permission grants survive rebuilds." (`scripts/fork.sh` line 259)
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
Read on 2026-12-08 at commit `10cea73`, with the tree clean for `scripts/fork.sh` and `transcriber-app`. Nothing was built.

```text
transcriber-app/scripts/build_native_app.sh
  43-51   comment and default: USE_XCODE_BUILD="${TRANSCRIBER_USE_XCODE_BUILD:-0}". "Only the xcodebuild path generates Contents/Resources/Metadata.appintents"
  52-53   XCODE_PROJECT_DIR="$ROOT/native/xcode", XCODE_PRODUCT_NAME="Skilled Transcriber"
  113-117 with the switch on and no xcodegen: "TRANSCRIBER_USE_XCODE_BUILD=1 requires xcodegen. Install with: brew install xcodegen", exit 1
  125-131 DerivedData is TRANSCRIBER_XCODEBUILD_DERIVED_DATA, or <spm cache root>/release/xcodebuild/Skilled Transcriber-release
          the default cache root is $HOME/Library/Caches/transcriber-spm (spm_cache.sh lines 23-30), not the fork cache
  133-134 xcodegen generate, run in native/xcode of the build copy
  146-152 xcodebuild build -scheme Skilled Transcriber -configuration Release -destination 'platform=macOS' -skipMacroValidation -derivedDataPath
  161-165 the product is <DerivedData>/Build/Products/Release/Skilled Transcriber.app, or the script exits 1
  178-187 the CLI is still built with swift build, into the SwiftPM scratch path, so the xcodebuild path builds twice
  192-193 APP_BIN is <product>/Contents/MacOS/Transcriber, copied to Contents/MacOS/$APP_EXECUTABLE_NAME (line 201)
  211-227 SwiftPM frameworks and loose dylibs go to Contents/MacOS on the SwiftPM path only
  239-253 xcodebuild path: Contents/Frameworks is copied whole, thinned to arm64, and the Resources/*.bundle folders are copied
  256-261 Metadata.appintents is copied, or "xcodebuild succeeded but Metadata.appintents was not produced." and exit 1
  268-336 LocalVQE: copied from TRANSCRIBER_LOCALVQE_LIB_DIR into Contents/MacOS, with no reference to the build path. REQUIRE_LOCALVQE=1 fails a bundle without it
  373-437 Info.plist is written by the script, so the intermediate plist of the Xcode product does not ship
  538-742 signed with Developer ID, used only when TRANSCRIBER_SKIP_SIGN is not 1
  742-807 TRANSCRIBER_SKIP_SIGN=1: frameworks and dylibs in Contents/MacOS and Contents/Frameworks, transcriber-cli, the Cotypist helper, then the bundle with TRANSCRIBER_ENTITLEMENTS and TRANSCRIBER_SIGN_IDENTITY
  USE_XCODE_BUILD appears on 8 lines, the last at line 239. No line after 262 uses it, so signing is the same on both paths

transcriber-app/native/xcode/project.yml (58 lines)
  23, 31  paths ../transcriber-native and ../native/sources/native-app-shell, the kebab-case names of phase 028
  34      the product TranscriberAppCore, which Package.swift line 18 declares as .library with no type
  47-48   CODE_SIGNING_ALLOWED: NO, ENABLE_HARDENED_RUNTIME: NO. The script signs, the project does not
  58      ENABLE_DEBUG_DYLIB: NO

scripts/fork.sh
  101-145 TEST_FILTERS, 43 names
  95      sync_build_src: rsync -a --delete into the cache copy, so a generated Xcode project there is removed on each build and made again
  177     verify_markers reads only Contents/MacOS/*. Line 203 reads only Contents/MacOS/Transcriber. Line 199 reads LocalVQE from Contents/MacOS
  189-207 verify_app, with the ok line at 206
  244-272 cmd_build: line 260 is the comment "The SwiftPM build path needs no xcodegen" and line 262 is TRANSCRIBER_USE_XCODE_BUILD=0
  271 and 278 verify_app runs after the build and again in cmd_install, so install refuses a staged app that fails the new check

$ transcriber-app/native/sources/native-app-shell/app-intents/app-shortcuts.swift
  7       struct TranscriberAppShortcuts: AppShortcutsProvider, with six AppShortcut( entries at lines 9, 15, 21, 27, 33 and 39
  six intent structs: StartDictationIntent, StopDictationIntent, StartMeetingIntent, StopMeetingIntent, GetLastDictationIntent, GetLastMeetingIntent
  their titles are the six action names of MUE-228

$ ls ~/Library/Caches/transcriber-fork/stage/Skilled Transcriber.app/Contents/Resources | grep -c appintents
0
$ ls /Applications/Skilled Transcriber.app/Contents/Resources | grep -c appintents
0
$ xcode-select -p
/Applications/Xcode.app/Contents/Developer
$ xcodebuild -version
Xcode 26.6 / Build version 17F113
$ xcodegen --version
Version: 2.49.0    # /opt/homebrew/bin/xcodegen
$ bash -n scripts/fork.sh && shellcheck scripts/fork.sh
both exit 0
$ ls ~/Library/Caches/transcriber-fork/xcodebuild
No such file or directory   # no DerivedData of the fork exists, so the first xcodebuild build is cold
$ grep -c '^MUE-228$' specs/system/010-app-fork-improvements/023-manual-testing-playbook/scratch/sample.txt
1   # line 40 of the 40 sampled scenarios, so the sample of phase 026 already holds it
$ ls /System/Applications/Shortcuts.app/Contents/Resources/Metadata.appintents
extract.actionsdata  version.json   # a built example. extract.actionsdata is JSON with the keys actions, autoShortcuts, entities, queries, version and others
```

Not measured. Phase 028 ran `xcodegen generate` on a copy of the renamed tree and it printed `Created project` (goal log of `../028-native-folder-names/goal.md`). `xcodebuild` has never run on this tree. The sections below list what it may show.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Measure the xcodebuild path on the fork's inputs first: contents of `Metadata.appintents`, where the fork markers and settings land, signature and entitlement equality with the build of today, and the build time cold and warm
- Switch `cmd_build` to the xcodebuild path with DerivedData under `~/Library/Caches/transcriber-fork`, with signing, identity, entitlements and LocalVQE settings as today
- Add `verify_shortcuts` to `scripts/fork.sh`, call it from `verify_app` and name it in the `ok` line
- Replace the comment at line 260 of `scripts/fork.sh`
- Prove the new check fails on a copy with no `Metadata.appintents` and on a copy that lacks one action
- Update the five documents that state the old behavior
- Record the build time before and after, and the operator's by-hand check of MUE-228

### Out of Scope
- `transcriber-app/scripts/build_native_app.sh` and `transcriber-app/native/xcode/project.yml` - the xcodebuild path exists and is selected by an environment variable
- The SwiftPM path for other callers - `dev-test.sh` and the release scripts keep their own settings
- Any Swift source or test change, including a test for the intents. The catalog says no test names the symbols, and a new test needs its own decision
- A way to switch back to SwiftPM from `fork.sh build`. The operator chose `Always xcodebuild`, so rollback is a revert
- The install. Install point E belongs to phase 026, and no agent runs `bash scripts/fork.sh install`
- Any `xcodegen` install on another Mac, and any change to the signing identity

### Files to Change

Source paths are relative to the system folder. Line numbers were read on 2026-12-08 at commit `10cea73`.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `scripts/fork.sh` | Modify | `cmd_build` sets `TRANSCRIBER_USE_XCODE_BUILD=1` and `TRANSCRIBER_XCODEBUILD_DERIVED_DATA="${CACHE}/xcodebuild/release"`. Line 260 gets a new comment. New function `verify_shortcuts`, one call in `verify_app` and the `ok` line names `Shortcuts metadata` |
| `transcriber-app/fork/README.md` | Modify | The `local-build-settings` row (line 66) no longer says `TRANSCRIBER_USE_XCODE_BUILD=0`. A row in the change table for this phase. The check line names the new `ok` tail |
| `transcriber-app/ARCHITECTURE.md` | Modify | ADR-010 (line 208) says the build runs with `TRANSCRIBER_USE_XCODE_BUILD=0`. It is rewritten for the new rule |
| `transcriber-app/manual-testing-playbook/app-shell/app-intents.md` | Modify | The second precondition (line 22) says the build of this fork carries none and records `SKIP` there |
| `transcriber-app/feature-catalog/app-shell/app-intents.md` | Modify | Line 27 says the fork build makes the app without the metadata file |
| `references/history-and-open-items.md` | Modify | One new dated line. Old lines stay |

`transcriber-app/AGENTS.md` line 36 already says shipped builds use xcodebuild and names `TRANSCRIBER_USE_XCODE_BUILD=0` as the escape hatch. It stays true and is not edited.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | `bash scripts/fork.sh build` uses the xcodebuild path with DerivedData under `~/Library/Caches/transcriber-fork/xcodebuild/release`. It ends with an `ok` line that names `Shortcuts metadata`, and the staged app holds `Contents/Resources/Metadata.appintents`. |
| REQ-002 | `verify_app` fails with a message that names the cause when `Metadata.appintents` is missing, when `extract.actionsdata` is missing or not JSON and when one of the six actions is missing. The checks are run on doctored copies, with the signature check not in the way. |
| REQ-003 | Signing, identity and entitlements are as before. The staged app passes `codesign --verify --deep --strict`, its designated requirement and its entitlements equal those of the build of today, and `transcriber_localvqe_runtime_is_complete` holds for `Contents/MacOS`. |
| REQ-004 | The gate is unchanged. The whole filter list passes with 906 tests in 43 suites and the same test names, and the `TEST_FILTERS` block of `scripts/fork.sh` is identical to the commit before. |
| REQ-005 | No file under `transcriber-app/native` or `transcriber-app/scripts` changes, and `delta_check` prints the line it printed before the phase. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-006 | `scratch/build-time.txt` holds the build time of today, warm, and of the xcodebuild path, cold and warm, each with its exit code. |
| REQ-007 | The six documents name the new rule. No file still says that the fork build ships without Shortcuts metadata, except the dated records. |
| REQ-008 | The commit holds only the six files of the scope table. |
| REQ-009 | The operator ran scenario MUE-228 by hand, and the result is `PASS`, or `SKIP` with a named blocker. The sample of phase 026 holds MUE-228. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `ls ~/Library/Caches/transcriber-fork/stage/Skilled Transcriber.app/Contents/Resources | grep -c appintents` prints 1 after the build.
- **SC-002**: `bash scripts/fork.sh build 2>&1 | tail -n 1` prints a line that starts with `ok` and ends with `Shortcuts metadata`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | `xcodebuild` fails where `swift build` passes, for example on a package plugin, a macro or a Metal shader of the MLX packages | High | The measure tasks run the xcodebuild path first in a probe folder, with the log kept. A failure stops the phase before `fork.sh` changes. The first build also resolves packages over the network, since no DerivedData exists |
| Risk | A signing difference resets macOS permission grants | High | Source says no. Signing runs after staging and does not read the build path (lines 538 to 807). The probe compares the designated requirement and the entitlements with the build of today. The operator checks the grants at install point E. Not confirmed by source: how macOS treats the changed binary |
| Risk | The fork markers and settings are not in `Contents/MacOS/Transcriber` on this path, because `TranscriberAppCore` is a library with no declared type and may become a framework in `Contents/Frameworks`. `verify_app` reads only `Contents/MacOS` | High | The probe greps both folders. If the strings are only in `Contents/Frameworks`, `verify_markers` and the settings check read that folder too, and that change is part of this phase |
| Risk | The build is slower. It compiles the app target with xcodebuild and the CLI again with SwiftPM | Medium | The time is measured before and after, cold and warm, and written down. The operator accepted a cost with `Always xcodebuild`, and the number goes to the operator |
| Risk | Another Mac has no `xcodegen` or no full Xcode | Medium | The build script stops with its install line (lines 113 to 117). The fork README names both as requirements. The phase adds no preflight, because the script's own message is clear |
| Risk | The Shortcuts app does not list the actions after install, for a reason outside the bundle, such as registration or an app outside `/Applications` | Medium | MUE-228 is the by-hand test. Its triage step reopens the Shortcuts app. The result is recorded either way |
| Risk | The app check passes on a doctored copy for the wrong reason, because the signature check fails first | Medium | The negative tests call `verify_shortcuts` alone. A doctored copy of a signed bundle breaks `codesign --verify` before any new check runs |
| Dependency | Phase 025 committed, Xcode 26.6 and `xcodegen` 2.49.0 | Phase waits | Both tools were present on 2026-12-08 |
| Dependency | The operator, for the by-hand check of MUE-228 | The check waits | Every other task is done first and the phase reports what is left |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: The new check reads one JSON file and finishes in under 2 seconds. The slower build is measured, not capped, and the operator reads the number.

### Security
- **NFR-S01**: No document, log copy or brief holds the name of the signing identity, meeting content, a personal name, an email address or a key. The probe compares signatures by `diff` and prints only `same` or `different`.

### Reliability
- **NFR-R01**: The phase never reads `~/Library/Application Support/Skilled Transcriber`, `meeting-notes/`, `local-settings.json` or `config.json`. It never runs `bash scripts/fork.sh install` and never opens an installed app.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: a staged app made by the old SwiftPM build holds no `Metadata.appintents`. `verify_app` refuses it, and so does `fork.sh install`, until the build is made again.
- Maximum input: the first xcodebuild build has no DerivedData, so it resolves and compiles every package. It is the slow case and is timed.
- Failure path: if the probe shows that the markers are in `Contents/Frameworks` only, the phase widens the two readers in `fork.sh` before it changes `cmd_build`. If the probe build fails, the phase stops and reports the log.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 6/25 | One script and five documents |
| Risk | 16/25 | A new build path for the only install, and nothing measured on it yet |
| Research | 12/20 | The metadata contents, the marker location and the signature are unmeasured |
| **Total** | **34/70** | **Level 2** |

Level 2 was used because the phase changes the build path of the only install and the closure gate `acceptance-criteria.md` starts at Level 2.
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Answered on 2026-12-08: `Plan a phase for it`. Planning this phase is the go-ahead. The brief for the question is Q131 of `../decision-record.md`.
- Answered on 2026-12-08: `Before 026 (Recommended)`. The phase runs after phase 025 and before phase 026, so install point E carries Shortcuts and the sample of phase 026 may run MUE-228.
- Answered on 2026-12-08: `Always xcodebuild (Recommended)`. `fork.sh build` always uses the xcodebuild path, and `verify_app` fails when `Metadata.appintents` is missing. This needs `xcodegen` on any Mac that builds the fork.
- Open for the operator: by "a lane check" this plan reads one by-hand run of MUE-228 on the staged build before install point E. If a dev lane install was meant, say so. A lane is a second app in `/Applications` and needs its own approval.
- Open for the operator: the `plan.md` and `tasks.md` of phase 026 still check phase 025 as their predecessor (plan line 48, tasks T001 and CHK-003). They stay true, and adding phase 029 there is a one-line edit each, outside this brief.

Decided on 2026-12-09 during the build. Each one was taken as recommended under the operator's overnight instruction.

- **The xcodebuild path did not build as planned, and the phase did not stop.** The probe failed twice, which task T008 says stops the phase. Both causes were removed inside `scripts/fork.sh`, with a settings file named by `XCODE_XCCONFIG_FILE` and no change to a frozen file.
- **The app shell READMEs are left out of the Xcode build.** The two READMEs of phase 021 in `native-app-shell/` both copy to `Resources/README.md`. The fix at the source is an `excludes` line in `project.yml`, which D5 freezes. Proposed for a later phase: add it there and drop the pattern from `fork.sh`. `dev-test.sh` and the release scripts fail on this tree for the same reason today.
- **The Metal Toolchain was not installed.** An install needs the operator. The MLX `.metal` files are left out, so the app carries no MLX shader library, as every earlier build of this fork carried none. Adding the toolchain and removing `*.metal` is the operator's call.
- **The build unregisters Xcode's intermediate app.** xcodebuild registers `com.skilled.transcriber.build.intermediate`, which holds the same six actions, with Launch Services.
- **The review is the short deep review of the parent**, because this plan names none. The `go` lineage ran through `cli-pi`, which this run's brief names for that route.
- **A lane check** is read as one by-hand run of MUE-228 on the staged build. No dev lane was installed.
- **Phase 026 documents were not edited.** The run is limited to this phase's folder.
- **Two verification commands were wrong and are corrected here.** `grep -c 'Skilled Transcriber.app'` also counts `Skilled Transcriber.app.dSYM`. The search for the old statement also finds `transcriber-app/AGENTS.md`, which this spec keeps unchanged.
- **Task T021 ran after T023**, because its checks need a staged app that holds the metadata.
<!-- /ANCHOR:questions -->

---
