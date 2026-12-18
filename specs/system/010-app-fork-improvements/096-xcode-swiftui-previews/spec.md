---
title: "Feature Specification: Phase 96: xcode-swiftui-previews"
description: "Xcode's SwiftUI canvas previews the pages the redesign wave rebuilds, drawn from one debug-only invented library that the screenshot render tests share, with a documented one-time Xcode setup and a gate leg that builds the preview code. Closed on 2026-12-18 in the p096 lane, with the manual canvas check deferred to the operator."
trigger_phrases:
  - "xcode swiftui previews"
  - "phase 96 xcode previews"
  - "swiftui preview fixture"
  - "shared sample library"
  - "preview in xcode canvas"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 96: xcode-swiftui-previews

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P2, operator request of 2026-12-17 |
| **Status** | Done: closed on 2026-12-18 in the p096 lane, manual checks in the running app deferred to the operator |
| **Parked** | Closed: 087 to 095 were already in the start tree at `2a15bfa9` |
| **Created** | 2026-12-17 |
| **Branch** | `p096`, cloned at `2a15bfa9`, local commits only, not pushed |
| **Parent Spec** | ../spec.md |
| **Phase** | 96 of 96 |
| **Predecessor** | 095-phosphor-icons |
| **Successor** | None |
| **Depends on** | 087, 088, 089, 090, 091, 092, 093, 094 and 095, all landed |
| **Handoff Criteria** | Every acceptance row is Met, Deferred to the operator or Waived with its reason, the screenshot renders are pixel-identical across the fixture move, `bash scripts/fork.sh build` prints `ok`, both gate runs pass with the preview build leg, and this packet validates with `RESULT: PASSED` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: debug-only preview support in `app/muesli-native`: one shared invented library in the app target, the screenshot render tests rebased on it, `#Preview` blocks for the pages the redesign wave rebuilt, one gate leg that builds the Debug preview code with `xcodebuild`, one `.gitignore` line and one user guide section.

It does **not** change app behavior, release builds, any page's layout, the screenshot PNGs, the build scripts' release path or any other packet. It reads no live library, `config.json`, `local-settings.json` or `~/Library/Application Support/Muesli`.

**Origin**: an uncommitted Onlook worktree session on 2026-12-17 built a first version. Its findings, what applies to `b57d455b` and what the wave breaks are in `research/analysis.md`. This phase reuses its approach, not its files.

**Dependencies**:

- `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift:134-490`: the `Fixture` this phase moves into the app target.
- `app/muesli-native/tests/muesli-tests/test-credential-vault.swift:51`: `makeTestConfigStore`, the test vault the shared builder must accept.
- `scripts/fork.sh:79` `TEST_FILTERS` and `:484` `MUESLI_TRUST_PACKAGE_PLUGINS`, and `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh`, the gate runner.
- `app/fork/conversion/convention_check.py:68`: the `spdx-missing` baseline a new source file must not raise.
- `app/CONTRIBUTING.md:156-172`: DCO sign-off.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request (verbatim, 2026-12-17)

> "Also make a phase for this, but this can be done fully at the end of epic. Make sure to analyze and rescope. But the core desire is true i would look to preview it in xcode"

### Problem Statement

The app target has no `#Preview` blocks, so Xcode's canvas has nothing to draw. Seeing a screen means building and launching the whole app. The Onlook session proved the approach compiles, but its preview fixture is a hand copy of the screenshot test fixture that drifts on the first wave edit, it documents none of the one-time Xcode setup, it leaves `.swiftpm/` unignored, and three of its four surfaces are rebuilt by 087 to 095.

### Purpose

The operator opens `app/muesli-native/Package.swift` in Xcode, picks one of the wave's pages and sees it in the canvas, filled with the same invented library the screenshot reference uses, and the gate keeps that true.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Read on 2026-12-17, planning only, no app run, no build, no Xcode:

```text
# Onlook worktree, HEAD e4669b1, ancestor of b57d455b by 61 commits
preview-fixture.swift                 new, 145 lines, #if DEBUG, no SPDX header
dashboard-root-view.swift             +8 lines at end, one #Preview
sidebar-view.swift                    +8 lines at end, one #Preview
meeting-templates-view.swift          +9 lines at end, one #Preview
muesli-design-system.html             7 h2 ids added
git apply --cached --check vs b57d455b    exit 0, offsets 22, 249 and 1 lines

# Live tree at b57d455b
screenshot-reference-render-tests.swift:134-490   Fixture, the source the preview fixture copied
screenshot-reference-render-tests.swift:15-17,75  CFFIXED_USER_HOME required, pages scan the home folder
ai-elements-showcase.swift:8,49                   two #Preview blocks the gate already compiles
convention_check.py:68                            spdx-missing baseline 1
git check-ignore app/muesli-native/.swiftpm/x     exit 1, not ignored
last 8 commits                                    no Signed-off-by trailer
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- A shared invented library in the app target, behind `#if DEBUG`, that both `#Preview` blocks and `ScreenshotReferenceRenderTests` build on. One source of meetings, folders, people, templates, dictionary words, calendars and dates.
- `#Preview` blocks, each at the end of its own view file, for the sidebar and the pages the wave rebuilt: Meetings with the folder browser, Dictionary, People, Templates, Chat and the Settings window.
- A gate leg that runs a Debug `xcodebuild` build of the `MuesliNativeAppCore` scheme with the same trust flags the release build uses.
- `app/muesli-native/.swiftpm/` in the repository `.gitignore`.
- A one-time Xcode setup section in `references/user-guide.md`.
- The operator's manual canvas check, written in `checklist.md` and `acceptance-criteria.md`.

### Out of Scope

- The design-system anchor ids from the Onlook session. They land as their own tiny `docs(app)` change, independent of this phase (`research/analysis.md` section 6).
- Previews of the notch, the floating indicator, onboarding and the Models page. The Models page scans folders under the home directory.
- Any change to how a page looks or behaves, to release builds or to `app/muesli-xcode/project.yml`.
- Onlook canvas frames.
- Running or scripting Xcode's GUI from an agent.

### Files to Change (planned)

| File | Change |
|------|--------|
| `app/muesli-native/sources/muesli-native-app/sample-library.swift` | New, `#if DEBUG`. The invented content and the controller builder moved from the test `Fixture`, with an SPDX header |
| `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` | `Fixture` builds on the shared library and keeps only its per-shot state and `reset` |
| `meetings-view.swift`, `dictionary-view.swift`, `people-view.swift`, `meeting-templates-view.swift`, `sidebar-view.swift`, `meeting-chat-view.swift` and `settings-window.swift` | One `// MARK: - XCODE PREVIEW` block each at the end |
| `scripts/fork.sh` | A `previews` command that runs the Debug `xcodebuild` into the per-tree cache |
| `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` | Calls the preview build once before the test run and logs its exit |
| `.gitignore` | `app/muesli-native/.swiftpm/` |
| `references/user-guide.md` | One section: preview a screen in Xcode |
| `app/changelog/v0.1.1.0.md` | One line naming Xcode previews |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:design -->
## 4. DESIGN

### 4.1 One shared library

The test `Fixture` is the richer and maintained one, so it is the source. Its static content (titles, people, notes, transcripts, calendars, templates, dictionary words, the fixed `base` date) and its controller construction move into `sample-library.swift` in the app target behind `#if DEBUG`. Tests compile Debug, so the test target sees it through its existing `@testable import MuesliNativeApp`.

The builder takes the credential vault as a parameter. Tests pass their `TestCredentialVault`. Previews pass an in-memory vault defined in the same file. Neither ever reaches the login Keychain.

`Fixture` keeps what is test-only: the per-shot state (`renderSelection`, `templatesRenderState` and the rest), `reset`, and the seeding helpers only a single shot uses. Where it still names the moved constants, it names them through the shared type.

The move is proven by rendering the screenshot reference before and after and comparing pixels. Any difference fails the move.

### 4.2 Previews

Each preview builds its own controller from the shared library, so two previews open side by side never share mutable state. Each sets its page through the same render-state hooks the screenshot tests use, so a preview shows the same state as the matching reference PNG. Sizes follow the screenshot reference window sizes.

A page that reads folders under the home directory is not previewed unless the shared library injects that folder. The canvas runs with the real home and cannot be given `CFFIXED_USER_HOME`.

### 4.3 Gate leg

`fork.sh previews` runs:

```bash
xcodebuild -scheme MuesliNativeAppCore -configuration Debug -destination 'platform=macOS,arch=arm64' -skipPackagePluginValidation -skipMacroValidation -derivedDataPath "${CACHE}/xcodebuild/previews" build
```

The skip flags match the trust `fork.sh build` already grants with `MUESLI_TRUST_PACKAGE_PLUGINS=1`. The gate runner calls it once per run and records its exit and seconds in the log. A cold first run compiles MLX in Debug and takes minutes. Warm runs are measured in the baseline task, and if the warm leg costs more than 60 s the operator decides whether it runs every gate or only at landing.

The gate's `swift test` already compiles the app target in Debug, so `#Preview` bodies type-check there too. The `xcodebuild` leg adds what `swift test` does not cover: Xcode's build system, the scheme and the macro and plugin trust path the canvas uses.

### 4.4 One-time Xcode setup

The user guide section, in operator steps:

1. Open `app/muesli-native/Package.swift` in Xcode.
2. Wait for package resolution to finish.
3. Trust `LLMMacrosImplementation`, `MLXHuggingFaceMacros` and `SwiftTermBuildInfoPlugin` when Xcode asks. Each is asked once.
4. Pick the `MuesliNativeAppCore` scheme. Package resolution resets it to `MuesliNative-Package`, so check it after every resolve.
5. Open a view file and show the canvas. The first preview build compiles the whole package and takes minutes.
6. "Unable to resolve module dependency" means packages are not resolved yet. It is not a code error.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:requirements -->
## 5. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance |
|----|-------------|------------|
| REQ-001 | Previews and screenshot tests share one invented library | No second copy of titles, people, notes or templates exists in the app or test target. `Fixture` builds on the shared type |
| REQ-002 | The fixture move changes no screenshot | A render of the full reference before and after the move shows zero differing pixels |
| REQ-003 | Previews never read or write the real library, config, Keychain or home folders | Temporary support folder, injected vault, empty calendars, no previewed page reads `homeDirectoryForCurrentUser` |
| REQ-004 | Release builds carry none of it | Every addition sits inside `#if DEBUG`. `fork.sh build` prints `ok` |
| REQ-005 | A preview that stops compiling fails the gate | The `xcodebuild` Debug leg runs in `gate.sh` and a broken preview makes the run fail |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance |
|----|-------------|------------|
| REQ-006 | Previews exist for the sidebar, Meetings with folders, Dictionary, People, Templates, Chat and the Settings window | One `#Preview` per surface at the end of its view file |
| REQ-007 | `.swiftpm/` is ignored | `git check-ignore app/muesli-native/.swiftpm/x` exits 0 |
| REQ-008 | The one-time Xcode setup is documented | `references/user-guide.md` carries the six steps in section 4.4 |
| REQ-009 | Each preview draws in the canvas | The operator's manual check in `checklist.md`, Deferred to the operator until done |

### P2 - Optional (defer with a documented reason)

| ID | Requirement | Acceptance |
|----|-------------|------------|
| REQ-010 | Further previews for shared components | Only if the operator asks after the manual check |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 6. SUCCESS CRITERIA

- The operator opens the package, follows the guide once, and each of the seven previews draws in the canvas with the invented library.
- A wave-style edit to the shared library changes the preview and the reference render together.
- Breaking a preview fails the gate.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:nfr -->
## 7. NON-FUNCTIONAL REQUIREMENTS

### Security and Privacy
- Invented content only. No real names, meetings, addresses or emails enter a tracked file.
- No preview touches the login Keychain, calendars, contacts or the home folder.

### Performance
- The warm preview build leg is measured and stated. Over 60 s goes to the operator.

### Compatibility
- Source headers follow the SPDX convention so `convention_check.py` stays at its baseline.
- Commits carry `--signoff` per `app/CONTRIBUTING.md`.
<!-- /ANCHOR:nfr -->

---

<!-- ANCHOR:edge-cases -->
## 8. EDGE CASES

- Two previews open at once: each builds its own controller, so no shared state races.
- A page that requests Contacts or microphone permission on appear: the preview must not trigger a system prompt. Found by the operator check, fixed by injecting the same fake the tests use.
- Xcode version change: macro trust may be asked again. The guide says so.
- A wave packet that lands after this phase starts: this phase rebases its previews on it before landing.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## 9. COMPLEXITY ASSESSMENT

About 300 to 500 lines, most of them moved rather than new: the library move from the test file, seven short preview blocks, one `fork.sh` command, one gate line, one ignore line and one guide section. The risk sits in the move, which REQ-002 pins with a pixel comparison.
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:risks -->
## 10. RISKS & DEPENDENCIES

| Risk | Mitigation |
|------|------------|
| The fixture move shifts a screenshot | Pixel comparison before and after, any difference fails |
| Cold `xcodebuild` Debug compile adds minutes to the first gate | Per-tree DerivedData cache, warm time measured, operator decides past 60 s |
| A page reads the home folder in the canvas | Preview only pages that read none, or inject the folder through the shared library |
| A wave page lands late or changes shape again | Phase starts only after 087 to 095 land, and re-reads every view file at start |
| The canvas cannot be checked headlessly | The operator's manual check, recorded with a date |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 11. OPEN QUESTIONS

None block planning. One decision waits for the baseline: whether the preview build leg runs on every gate or only at landing, if its warm time is over 60 s.
<!-- /ANCHOR:questions -->

---

<!-- ANCHOR:context -->
## 12. CONTEXT

- `research/analysis.md`: what the Onlook work is, that it applies to `b57d455b`, what the wave breaks, sound and fragile parts, and the rescope reasoning.
- Onlook worktree, read only and never landed from: `~/Library/Application Support/Onlook Studio/workspaces/github-com-michelkerkmeester-skilled-meeting-transcriber-app/teal-osprey`.
<!-- /ANCHOR:context -->
