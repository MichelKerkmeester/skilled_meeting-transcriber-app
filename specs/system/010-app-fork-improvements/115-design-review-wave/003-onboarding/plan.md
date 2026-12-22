---
title: "Implementation Plan: Phase 3: onboarding"
description: "How the approved onboarding redesign lands: pure step and view-state models, the shared TranscriberSetupSteps rail and extended design-system components, the six approved views at 800 by 560, updated tests registered in the gate, six re-taken renders with board checks, aligned docs, build, two gates and done-check."
trigger_phrases:
  - "onboarding redesign plan"
  - "setup steps rail plan"
  - "speech model download plan"
  - "shortcut preview plan"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 3: onboarding

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6, SwiftUI and AppKit on macOS, Swift Testing, JSON, Markdown and HTML |
| **Package** | `app/native`, targets `TranscriberCore` and `TranscriberApp` |
| **Storage** | `onboarding-progress.json` under Application Support, `config.json` through the existing config update path, packet records and screenshots |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`, run twice through `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` with a bound head |
| **Clone** | `design-003` lane on branch `design-003` from base head `bb70798c`, consuming the shared foundation landed by child 011 on the integration branch |
| **Baseline** | 3234 tests in 298 suites from the newest closed component-library evidence at this tree, plus the onboarding suites this child registers in `TEST_FILTERS` |

### Overview

The build replaces the old one-view-per-step onboarding with the six approved boards. Pure logic goes in `OnboardingFlow`, `OnboardingProgress` and a small view-state model so the tests need no running window. Shared visuals go in the design system first: `TranscriberSetupSteps` for the 196 point rail with its brand, step rows and privacy block, an enlarged and pressed `TranscriberKeyCap` preview, a trailing status and action accessory on `TranscriberListRow`, and the setup header and action bar variants where the shared header or bar cannot express the board. Each new or changed component gets its A1 component folder with `README.md`, relative Swift and gallery symlinks and a dedicated gallery render. `OnboardingView` then composes the six views from those shared pieces and the approved copy in `spec.md` section 7.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] The six approved boards, `DESIGN-NOTES.md` and `mobbin-onboarding-research.md` are read, and `spec.md` section 7 carries their copy, sizes and structure.
- [ ] Child 011 has landed the shared design-system foundation, the chart roles and `app/design-system/DESIGN.md`, and the baseline gate count and checker outputs are read at the build branch head.
- [ ] The current onboarding sources, tests, catalog entries, playbook scenario and renders are read before editing.

### Definition of Done
- [ ] Every P0 and P1 requirement in `spec.md` is met, with the Mistral review of component architecture, code style and comments recorded and its findings resolved.
- [ ] The fork build prints its `ok` line and `build exit=0`, and two full gate runs pass with zero failures and equal counts at or above the baseline.
- [ ] Six onboarding renders at 800 by 560 are re-taken, pass `check_set.py` with plain `python3`, each has a side-by-side check against its approved board recorded, and the six board ledger rows for Welcome, Model, Shortcut, Access, Try and Done are complete in `../board-ledger.json` and set equal to the six approved source boards.
- [ ] Every onboarding action is a visible native button, no action is reachable only through a shortcut menu, no native dropdown or shortcut menu is added, Command-K stays the power path and Return stays reserved for typing.
- [ ] The design-system manifest, A1 component folders with README pages, relative Swift and gallery symlinks and dedicated gallery renders, README, HTML catalogue and DESIGN.md are updated and the manifest, catalog, token export and convention tests pass.
- [ ] The catalog, playbook, convention and README image checkers keep their baselines and moved anchors are re-pointed.
- [ ] `tasks.md` checkboxes are ticked with evidence, `checklist.md` lines state their proof, `acceptance-criteria.md` rows are Met (with operator manual rows deferred), `implementation-summary.md` exists, `validate.sh --strict --no-recursive` prints `RESULT: PASSED`, and `scripts/done-check.sh` passes every automated leg.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Pure step coordinator and view-state model plus shared design-system views. `OnboardingFlow` and `OnboardingProgress` own the step order, shared view grouping, counts, advance and resume rules with no views. `OnboardingView` owns the six composed views and delegates every shared visual to a design-system component. The window controller keeps its existing zoom, focus and restart behavior.

### Key Components
- **`OnboardingFlow`**: the new step set (`welcome`, `model`, `hotkey`, `permissions`, `meetings`, `dictationTest`, `finish`), ordered steps per use case, active step count and `N of M` labels including the `4–5 of 7` shared Permissions and Meetings pair, Back and `Set up later` rules, advance past the shared view, model-gated and permission-gated resume, and the Finish destination through `completionTab`.
- **`OnboardingProgress`**: schema bump with migration from the old step raw values to the new equivalents, preserved grants, model download progress and the persisted meeting start choice (through the existing config path). `OnboardingPermissionGate` stays the single permission source.
- **`OnboardingSetupState` (pure view state)**: the values the six boards show and test: use-case card selection and Everything toggle, model card comparison and download snapshot formatting into percentage, byte line and time left, keyboard preview modifier mapping and pressed cap state, permission row status and action label, Meeting setup selection, practice view phase (idle, listening, processing, result, unavailable, error) and finish quick-reference rows per selected workflow. Keeping this pure lets the view and render fixtures drive every state without a microphone or prior grant.
- **`TranscriberSetupSteps`**: the shared Setup rail in `design-system/molecules/setup-steps.swift` with its pure model `TranscriberSetupStepsLogic`, brand mark and wordmark, `Setup` header and count, seven named rows with completed, current, shared-current and upcoming states, and the pinned privacy block. Manifest entry `Setup steps` is tier 2 with the model, slots and docs.
- **`TranscriberKeyCap` / `TranscriberShortcutHint`**: extended with the enlarged keyboard preview size and pressed state, glyph and modifier name, preserving the inline cap and VoiceOver behavior. The finish quick reference uses the same shared cap.
- **`TranscriberListRow`**: extended with the trailing action and status accessory used by permission rows and quick-reference rows, keeping the existing row metrics for list screens and adding the setup row variant where the board differs.
- **`TranscriberPaneHeader` / `TranscriberActionBar`**: use the shared header and 71 point action bar directly, or add the documented setup variant to the shared component if their current sizes cannot express the board. No page-local header or footer copies.
- **Existing lifecycle reuse**: model selection maps to `BackendOption` and the existing download, preparation and `continueModelPreparationAfterOnboarding` paths. Shortcut recording reuses `HotkeyConfig`, `label(for:)`, key codes and the existing local `NSEvent` monitor. Permissions reuse the native prompts, `AccessibilityPermissionGuideController`, System Settings yield behavior and the one-second poll. Try it reuses the dictation test lifecycle callbacks (`dictationTestCallback`, `dictationTestFailureCallback`, `cancelTestDictation`, start and stop monitor) and the live microphone level source the app already uses.

### Data Flow
`OnboardingWindowController` supplies initial progress, config and selected use case to `OnboardingView`. `OnboardingView` asks `OnboardingFlow` for the active ordered steps and current count, renders the rail through `TranscriberSetupSteps`, renders the active view from the pure view state and calls `OnboardingFlow` transitions. Model selection and download snapshots flow from the existing controller download callbacks into the model card and progress block. Permission snapshots flow from the system poll and native prompts into the permission rows. The dictation test callbacks and microphone level flow into the practice phase and waveform. `finishOnboarding` calls `controller.completeOnboarding` with the selected model, shortcut, use case and default summary backend, then opens `OnboardingFlow.completionTab`.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Setup reads the six boards, `DESIGN-NOTES.md`, the Mobbin research, child 011's landed design system and `DESIGN.md`, and the current onboarding sources and tests. Implementation adds `TranscriberSetupSteps` and the shared component changes, rewrites the onboarding flow, progress migration and six views to the approved copy and structure, and updates the tests. Verification runs the focused suites, build, two full gates, the six re-taken renders with side-by-side checks, the six board ledger rows written to `../board-ledger.json`, the four checkers, strict validation, the done-check and the Mistral review of component architecture, code style and comments. The ordered task checkboxes live in `tasks.md`.

The plan has three phases only because the work fits one packet: Setup, Implementation and Verification.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification ──► Mistral review
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Child 011 foundation landed and source read | Implementation |
| Implementation | Setup and design-system components | Verification |
| Verification | Implementation complete | Done-check and Mistral review |
| Mistral review | Verification evidence recorded | Packet closure |
<!-- /ANCHOR:phase-deps -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | `OnboardingFlow` step order, active count, shared view pair and `4–5 of 7`, Back, Set up later, Finish destination, model-gated and permission-gated resume and progress schema migration | Swift Testing, `OnboardingFlowTests` and `OnboardingProgressTests` in `scripts/fork.sh` `TEST_FILTERS` |
| Unit | Pure view state for the six boards, card selection and Everything toggle, model cards and download snapshot formatting and states, key mapping and Esc cancel, permission row status and action, meeting start choice, practice phases and discard, finish quick-reference rows per workflow, rail and window metrics | Swift Testing, new `OnboardingRedesignTests` in `TEST_FILTERS` |
| Component and manifest | `TranscriberSetupSteps` model and rendering, enlarged pressed key cap, shortcut hint, list row accessory, pane header and action bar setup metrics, manifest parity and unlisted views, A1 component folders with symlinks and dedicated galleries, token export golden, convention ratchet and mode style checks | `DesignSystemComponentsTests`, `DesignSystemAtomTests`, `DesignSystemMoleculeTests`, `DesignSystemOrganismTests`, `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignTokenExportTests`, `DesignSystemConventionTests`, `TranscriberModeStyleTests` |
| Render | Six onboarding screens at 800 by 560 from deterministic fixture states, screenshot index and contact sheet, `check_set.py` with plain `python3`, side-by-side check against each board | `ScreenshotReferenceRenderTests` under the synthetic home and `check_set.py` |
| Gate and build | Focused suites, `scripts/fork.sh build` ok line, two full gate runs with equal counts at or above the baseline with the onboarding suites passing | `fork.sh` and the gate script |
| Manual | Installed-app verification of the six views, keyboard, VoiceOver, real permission prompts, live microphone and model download | Operator rows, deferred and left unticked |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Child 011 shared foundation, design-system tokens, chart roles and `app/design-system/DESIGN.md` | Internal, design wave | Lands first by parent build order | This child consumes the landed shared names and does not duplicate them. Escalate if 011 has not landed when the build lane starts |
| Current onboarding sources and lifecycle (`onboarding-view.swift`, `onboarding-flow.swift`, `onboarding-progress.swift`, `onboarding-window-controller.swift`, controller download, permission and dictation test paths) | Internal | Present at base head | Planning and file map would need a rebase read before editing |
| Existing model catalog, download snapshot and preparation lifecycle | Internal | Present | Model cards and background download block cannot show real values |
| Existing permission snapshot, native prompts, accessibility permission guide and system audio check | Internal | Present | Permission rows cannot show real status or grant flow |
| Approved boards, `DESIGN-NOTES.md`, `mobbin-onboarding-research.md` | External reference outside the clone | Read and copied into `spec.md` section 7 | The build lane still reads the source boards for visual comparison |
| Design-system manifest, A1 component folders with README pages, relative symlinks, dedicated gallery renders, README, HTML catalogue and DESIGN.md | Internal | Present, DESIGN.md created by 011 | Manifest, catalog and convention tests fail until new and changed entries are documented |
| Screenshot render harness and `check_set.py` | Internal | Present | Six renders and the side-by-side board check cannot be produced |
| `scripts/fork.sh` gate and the gate script | Internal | Present | Build and two-gate evidence cannot be bound to the code head |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: the redesign breaks onboarding completion, the permission gate, model download continuation or an existing onboarding test in a way that cannot be repaired inside one build pass, or the operator amends a default in `spec.md` section 8 before the build closes.
- **Procedure**: revert the child's build commits on the branch with `git revert`, which restores the prior onboarding views, flow and window size and drops the new component files and renders. The progress schema bump is safe to leave behind because older code discards an unknown schema and starts setup fresh. No live library, installed app, config default or remote state is touched by the build lane.
<!-- /ANCHOR:rollback -->
