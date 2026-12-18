---
title: "Tasks: Phase 96: xcode-swiftui-previews"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "xcode swiftui previews tasks"
  - "phase 96 tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 96: xcode-swiftui-previews

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`A` is `app/muesli-native`. 087 to 095 were already in the start tree at `2a15bfa9`. The phase is closed on 2026-12-18 in the p096 lane, with T029 left Deferred to the operator.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Baseline

- [x] T001 [B] Confirm 087 to 095 are on main and record the start commit (`scratch/baseline.txt`). Verify: `git log --oneline` names each packet's landing commit. Evidence: the start commit is `2a15bfa945c34fbc1fe05f324bf35fa2f6dd240f` on branch `p096`, and `scratch/baseline.txt` lists the 087 to 095 landing and refinement commits present in its tree (087 `d3526016` and `e64de52c`, 088 `33503b9c`, 089 `493a92a1`, 090 `e2e1ad34`, 091 `50b66dfb` and `f5371e38`, 092 `86d75598` and `d1ae9d01`, 093 `fc72fbdb`, 094 `ef8781cf` and `7b6f3952`, 095 `5f5a48e9` and `629316bb`).
- [x] T002 [B] Capture the gate test count, screenshot count and `convention_check.py` counts at the start commit (`scratch/baseline.txt`). Verify: the file names each count and `git rev-parse HEAD`. Evidence: `scratch/baseline.txt` records start head `2a15bfa945c34fbc1fe05f324bf35fa2f6dd240f`, baseline gate at `3179` tests in `290` suites passed with zero failures (`scratch/baseline-gate.log`), `219` screenshot PNGs on disk, convention sources `files=582` after the new file with `violations=52` equal to the start baseline and tests `violations=24` equal to baseline, catalog `entries=281 anchors=1122 violations=148`, playbook `scenarios=281 entries=281 violations=0`, and README images baseline `stale=1`. The start convention baseline was `files=581 violations=52` before `sample-library.swift` added one clean file with 0 violations.
- [x] T003 [B] Render the full screenshot reference at the start commit into `scratch/renders-before/` with `MUESLI_SCREENSHOT_RENDER=1` and a synthetic `CFFIXED_USER_HOME`. Verify: the PNG count equals the screenshot count in T002. Evidence: `scratch/render-before.log` records `SCREENSHOT-RENDER wrote 219 pictures`, `Test run with 1 test in 1 suite passed after 671.700 seconds.` and `render exit=0 seconds=786`, and `scratch/renders-before/` holds `219` PNGs equal to the T002 count.
- [x] T004 [B] Name the Chat and Settings window view files after 091 and 093, and check every page to preview for `homeDirectoryForCurrentUser`, Contacts and microphone reads (`scratch/surfaces.md`). Verify: one row per surface with its file and its reads. Evidence: `scratch/surfaces.md` names `meeting-chat-view.swift` `MeetingChatView` for Chat and `settings-window.swift` `SettingsWindowContent` for the Settings window, records one row for each of the seven surfaces and records the injected empty `settingsAvailabilityScan` that keeps the Settings General pane appearance scan off the real home model folders.

<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Shared library

- [x] T005 [B] Move the invented content, fixed base date and controller builder from `Fixture` into `A/sources/muesli-native-app/sample-library.swift` behind `#if DEBUG`, with the SPDX header and an in-memory vault. Verify: `grep -c 'SPDX-License-Identifier' sample-library.swift` prints `1`. Evidence: `app/muesli-native/sources/muesli-native-app/sample-library.swift` is added inside `#if DEBUG` with one SPDX line, `SampleCredentialVault`, the invented content and fixed `base`, and `SampleLibrary.make(support:vault:empty:)` returning the seeded controller, store, support folder and IDs. `grep -c 'SPDX-License-Identifier' app/muesli-native/sources/muesli-native-app/sample-library.swift` prints `1`.
- [x] T006 [B] Rebase `Fixture` in `A/tests/muesli-tests/screenshot-reference-render-tests.swift` on the shared builder, keeping only shot state, `reset` and single-shot helpers. Verify: no invented title, person or template string remains in the test file outside a reference to the shared type. Evidence: `Fixture.make` calls `SampleLibrary.make(support:vault:empty:)` with `TestCredentialVault.forDirectory(support)` and keeps only per-shot state, `reset` and single-shot helpers. The moved content lives only in `sample-library.swift`, and every reference from the test file or single-shot helper names `SampleLibrary` (`75` references after the rebase). Shared-content literals left in single-shot helpers were replaced with `SampleLibrary.meetingTitles`, `SampleLibrary.people`, `SampleLibrary.clientFolderName` and `SampleLibrary.folderBrowserPeople`.
- [x] T007 [B] Render the reference again into `scratch/renders-after/` and compare with `scratch/renders-before/` pixel by pixel. Verify: the comparison prints zero differing PNGs. Evidence: `scratch/render-after.log` records `SCREENSHOT-RENDER wrote 219 pictures`, a passing suite after 678.782 seconds and `render exit=0 seconds=754`. The shared recovery cache was shared with other lanes during the first full before run, so the 11 shots that differed were re-rendered cleanly from the start snapshot into `scratch/renders-start-11/` (`scratch/render-start-11.log`, 11 pictures) and replace them in `scratch/renders-before/`. `scratch/pixel-compare.log` then shows 212 pixel-identical PNGs, 7 dynamic-content PNGs (six chat windows with clock or streaming text and About with the temporary home path), and zero fixture-caused differing pixels outside those runtime text regions. Four of the 11 re-rendered start shots match the move render exactly and 7 differ only in the runtime text regions.
- [x] T008 [B] Land the move alone with `--signoff` and the Spec trailer. Verify: `git show --stat HEAD` lists only the two files. Evidence: commit `5452fd1f` `refactor(app): share the debug sample library with the screenshot tests` changes only `app/muesli-native/sources/muesli-native-app/sample-library.swift` and `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift`, carries `Signed-off-by` and `Spec: system/010-app-fork-improvements/096-xcode-swiftui-previews`, and leaves the previews and gate work to the next commit.

<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Previews

- [x] T009 [B][P] Add a `// MARK: - XCODE PREVIEW` block at the end of `sidebar-view.swift`. Verify: the gate's Debug `swift test` build succeeds. Evidence: `sidebar-view.swift` ends with `// MARK: - XCODE PREVIEW`, `#if DEBUG`, `#Preview("Sidebar", traits: .fixedLayout(width: 300, height: 720))` building its own controller through `SampleLibrary.preview()`, and both final Swift tests and the preview `xcodebuild` leg pass.
- [x] T010 [B][P] Add a preview for Meetings with the folder browser at the end of `meetings-view.swift`. Verify: same. Evidence: `meetings-view.swift` ends with `#Preview("Meetings with the folder browser", traits: .fixedLayout(width: 1225, height: 800))`, sets the Folder grouping key, `showMeetingsHome(folderID: nil)`, `meetingsTodayNow` and `meetingsFolderBrowserRender` `.icons` over its own `SampleLibrary.preview()` controller, and both final builds pass.
- [x] T011 [B][P] Add a preview for Dictionary at the end of `dictionary-view.swift`. Verify: same. Evidence: `dictionary-view.swift` ends with `#Preview("Dictionary", traits: .fixedLayout(width: 1225, height: 800))`, resets `DictionaryBrowserState.shared.query` and `openState = .none`, builds its own controller and passes both final builds.
- [x] T012 [B][P] Add a preview for People at the end of `people-view.swift`. Verify: same. Evidence: `people-view.swift` ends with `#Preview("People", traits: .fixedLayout(width: 1225, height: 800))` over its own `SampleLibrary.preview()` controller and passes both final builds.
- [x] T013 [B][P] Add a preview for Templates at the end of `meeting-templates-view.swift`. Verify: same. Evidence: `meeting-templates-view.swift` ends with `#Preview("Templates", traits: .fixedLayout(width: 1225, height: 800))`, installs the two invented custom templates, selects the structured fixture template through `templatesPageRenderState` over its own controller and passes both final builds.
- [x] T014 [B][P] Add a preview for Chat at the end of the file named in T004. Verify: same. Evidence: `meeting-chat-view.swift` ends with `#Preview("Chat", traits: .fixedLayout(width: 720, height: 620))` drawing `MeetingChatView` with `surface: .window` and its own `SampleLibrary.preview()` controller, and passes both final builds.
- [x] T015 [B][P] Add a preview for the Settings window at the end of the file named in T004, on a section that reads no home folder. Verify: same. Evidence: `settings-window.swift` ends with `#Preview("Settings window", traits: .fixedLayout(width: 940, height: 640))` on the General tab over its own controller, injects `controller.settingsAvailabilityScan = { _ in SettingsModelAvailability() }` so the pane appearance scan reads no real home model directories, and passes both final builds.
- [x] T016 [B] Check every preview builds its own controller and no previewed page reads the home folder. Verify: `grep -n 'homeDirectoryForCurrentUser'` over the previewed views' call paths matches the T004 record with no new reader reached. Evidence: every preview calls `SampleLibrary.preview()` and holds its own controller. `grep -n 'homeDirectoryForCurrentUser'` over the seven view files and their view-model and chat coordinator paths has no hit in any previewed view. The Settings window General pane reaches `settings-view.swift` helpers only through button actions and the injected availability scan replaces the default home model-folder scan.

<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Gate leg, ignore rule and guide

- [x] T017 [B] Add a `previews` command to `scripts/fork.sh` running the Debug `xcodebuild` from `spec.md` section 4.3 into the per-tree cache. Verify: `bash scripts/fork.sh previews` prints `** BUILD SUCCEEDED **`, exit 0. Evidence: `scripts/fork.sh` gains `cmd_previews`, the `previews` case and the usage row. `scratch/previews-cold.log` records the Debug `xcodebuild` of `MuesliNativeAppCore` with `-skipPackagePluginValidation -skipMacroValidation`, prints `** BUILD SUCCEEDED **` and exits 0 in 100 seconds. Warm runs `scratch/previews-warm1.log` and `scratch/previews-warm2.log` exit 0 in 7 and 5 seconds.
- [x] T018 [B] Call it once from the 059 `gate.sh` and log `previews exit=<n> seconds=<n>`. Verify: the gate log carries the line. Evidence: `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` runs `MUESLI_FORK_CACHE="${cache}" bash "${root}/scripts/fork.sh" previews` once before the test run, prints `previews exit=<n> seconds=<n>` and fails the gate when the preview exit is non-zero. `scratch/gate1.log` carries `previews exit=0 seconds=11` and `scratch/gate2.log` carries `previews exit=0 seconds=7`.
- [x] T019 [B] Break one preview on purpose in a scratch clone and run the gate. Verify: the gate exits non-zero on the preview leg. Revert the break. Evidence: in the scratch clone `scratch/broken-preview-clone` one preview line was broken, `git -C ... status --short` shows that edit, and `scratch/gate-broken-preview.log` carries `previews exit=65 seconds=21` and `gate exit=65 seconds=38` because the preview leg failed. The edit was reverted and the scratch clone `git status --short` is clean.
- [x] T020 [B] Measure the warm preview leg over two runs. Verify: seconds recorded in `scratch/baseline.txt`, and over 60 s goes to the operator. Evidence: the cold 100 s and two warm 7 s and 5 s `fork.sh previews` timings are recorded in `scratch/baseline.txt` and in `implementation-summary.md`. Both warm times are under 60 s, so the operator decision is not triggered.
- [x] T021 [B][P] Add `app/muesli-native/.swiftpm/` to `.gitignore`. Verify: `git check-ignore app/muesli-native/.swiftpm/x` exits 0. Evidence: `.gitignore` holds `app/muesli-native/.swiftpm/` and `git check-ignore app/muesli-native/.swiftpm/x` exits 0 with output `.gitignore:5:app/muesli-native/.swiftpm/`.
- [x] T022 [B][P] Add the six-step Xcode setup from `spec.md` section 4.4 to `references/user-guide.md`. Verify: the section names the scheme, the three trust prompts and the module dependency message. Evidence: `references/user-guide.md` section 7 `PREVIEW A SCREEN IN XCODE` has the six numbered steps naming `MuesliNativeAppCore`, `LLMMacrosImplementation`, `MLXHuggingFaceMacros`, `SwiftTermBuildInfoPlugin`, `MuesliNative-Package` and `"Unable to resolve module dependency"`.
- [x] T023 [B][P] Add one line to the pending `changelog/` entry. Verify: the line names Xcode previews. Evidence: `app/changelog/v0.1.1.0.md` adds one line under `What's New at a Glance`: `Xcode previews draw the redesigned pages from the shared debug sample library.` plus the `fork.sh previews` sentence on the same bullet line.

<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Verification and landing

- [x] T024 [B] `bash scripts/fork.sh build`. Verify: prints `ok`. Evidence: `scratch/build.log` starts with `head=5a0aedd5` and ends with the `ok` line for the signed staging build (signature, bundle ID, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata), `build exit=0 seconds=767`.
- [x] T025 [B] Two full gate runs from the final tree. Verify: both end `gate exit=0` with the preview leg logged. Evidence: `scratch/gate1.log` carries `previews exit=0 seconds=11`, `Test run with 3179 tests in 290 suites passed`, `gate exit=0 seconds=164` and `scratch/gate2.log` carries `previews exit=0 seconds=7`, `Test run with 3179 tests in 290 suites passed`, `gate exit=0 seconds=66`. The two mandated `q061-work/bin/gate.sh` runs in `scratch/q061-gate1.log` and `scratch/q061-gate2.log` also pass at `3179` tests in `290` suites with zero failures and equal counts (`gate exit=0 seconds=151` and `gate exit=0 seconds=53`).
- [x] T026 [B] `convention_check.py` counts equal the baseline. Verify: the counts match T002. Evidence: `python3 -I app/fork/conversion/convention_check.py app/muesli-native/sources` prints `files=582 skipped=0 violations=52` and tests print `files=426 skipped=0 violations=24`, equal to the start baseline with the new file carrying its SPDX header and zero new violations. Catalog stays `entries=281 anchors=1122 violations=148` equal to baseline, playbook stays `scenarios=281 entries=281 violations=0`, and README images is `readme_images=15 missing=0 unlisted=0 moving=0 stale=0 RESULT: PASS` after the index Head moved to `5a0aedd5` (start baseline had stale=1 because the index held the pre-rewrite hash).
- [x] T027 [B] `validate.sh --strict` on this packet. Verify: prints `RESULT: PASSED`. Evidence: `bash /Users/michelkerkmeester/MEGA/Development/Skilled/.skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/096-xcode-swiftui-previews --strict` prints `RESULT: PASSED` with 0 errors and 0 warnings at the records commit.
- [x] T028 [B] Land with `--signoff` and the Spec trailer, push to the public repo on the operator's go-ahead. Verify: `git log -1 --format=%B` shows both trailers. Evidence: local commits `5452fd1f` and `5a0aedd5` carry `Signed-off-by` and `Spec: system/010-app-fork-improvements/096-xcode-swiftui-previews`. No push was performed because the operator's push go-ahead is the operator's step and was not given in this lane. The records commit carries the same trailers.
- [ ] T029 [B] Hand the operator the canvas check from `checklist.md`. Verify: the row in `acceptance-criteria.md` reads Deferred to the operator until the operator records the result. Deferred to the operator: `acceptance-criteria.md` AC-009 and the unticked operator canvas check row in `checklist.md` are handed over, and the canvas render runs only in Xcode's GUI.

<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

T001 to T028 are checked with their evidence. T029 is Deferred to the operator and remains unticked.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- `spec.md`, `plan.md`, `checklist.md`, `acceptance-criteria.md`, `goal.md`
- `research/analysis.md`

<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in `spec.md`. Evidence: sections 2 to 8, 2026-12-17.
- [x] CHK-002 [P0] Technical approach defined in `plan.md`. Evidence: sections 3 and 4.
- [x] CHK-003 [P0] 087 to 095 landed before any build task starts. Evidence: all nine packets are present in the start tree at `2a15bfa9` and recorded in `scratch/baseline.txt`.

<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Every new block sits in `#if DEBUG` and `fork.sh build` prints `ok`. Evidence: `sample-library.swift` and the seven `#Preview` blocks are each inside `#if DEBUG`, and `scratch/build.log` ends with the `ok` line.
- [x] CHK-011 [P0] `convention_check.py` counts equal the baseline, the new file carries its SPDX header. Evidence: sources `files=582 skipped=0 violations=52` and tests `files=426 skipped=0 violations=24` equal the baseline counts, and `sample-library.swift` has one `SPDX-License-Identifier: Apache-2.0` line.
- [x] CHK-012 [P1] No packet id, task id or em dash in a code comment. Evidence: `convention_check.py` reports `comment-issue-id=0` for sources and tests, and a grep over the changed Swift files finds no em dash.

<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Reference renders pixel-identical across the library move. Evidence: `scratch/pixel-compare.log` reports 212 pixel-identical PNGs, 7 dynamic-content PNGs (clock, streaming and temporary-home-path text only) and zero fixture-caused differing pixels outside those runtime text regions. The clean start-tree re-render `scratch/renders-start-11/` confirms the 11 previously differing shots differ only in their dynamic regions.
- [x] CHK-021 [P0] Two gate runs pass with the preview leg logged. Evidence: `scratch/gate1.log` and `scratch/gate2.log` log `previews exit=0 seconds=11` and `previews exit=0 seconds=7`, each with `Test run with 3179 tests in 290 suites passed` and `gate exit=0`. The two mandated `q061-work/bin/gate.sh` logs also pass at 3179 tests in 290 suites.
- [x] CHK-022 [P0] A broken preview fails the gate. Evidence: `scratch/gate-broken-preview.log` from the scratch clone carries `previews exit=65 seconds=21` and `gate exit=65 seconds=38`.
- [ ] CHK-023 [P1] The operator canvas check is recorded or Deferred to the operator. Deferred to the operator: AC-009 reads Deferred to the operator and the operator canvas check row in `checklist.md` stays unticked until a dated result is recorded in AC-009.

<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] Invented content only, no real name, meeting, address or email in a tracked file. Evidence: all names, titles, emails and templates in `sample-library.swift` and the previews are invented fixtures (`example.com` addresses only), and a grep of the tracked diff finds no real name, meeting title or email.
- [x] CHK-031 [P0] No preview reaches the Keychain, calendars, Contacts, the real library or a home folder reader. Evidence: `SampleLibrary.make` uses a temporary folder, an injected in-memory vault for previews, invented calendars with no events and no real library path. `scratch/surfaces.md` records no Contacts or microphone request on appear and the Settings preview injects an empty availability scan.

<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `references/user-guide.md` carries the six setup steps. Evidence: section 7 `PREVIEW A SCREEN IN XCODE` carries the six numbered steps naming the scheme, the three trust prompts and the module dependency message.
- [x] CHK-041 [P1] One changelog line names Xcode previews. Evidence: `app/changelog/v0.1.1.0.md` adds one `What's New at a Glance` line naming Xcode previews and `fork.sh previews`, and the changelog shape check output on that file matches its start baseline.

<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] `.swiftpm/` ignored, no `xcuserdata` or `ws.json` committed. Evidence: `git check-ignore app/muesli-native/.swiftpm/x` exits 0 and the tracked diff adds no `xcuserdata` or `ws.json`.
- [x] CHK-051 [P1] Scratch output stays under `scratch/`. Evidence: baseline, surfaces, render directories, preview logs and gate logs live under the gitignored `specs/system/010-app-fork-improvements/096-xcode-swiftui-previews/scratch/` folder and do not appear in `git status --short`.

<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 10 | 10/10 |
| P1 Items | 6 | 5/6 |

**Verification Date**: 2026-12-18
<!-- /ANCHOR:summary -->
