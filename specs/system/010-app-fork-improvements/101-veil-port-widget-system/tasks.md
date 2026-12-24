---
title: "Tasks: Phase 101: veil-port-widget-system"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "veil port widget system tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 101: veil-port-widget-system

<!-- SPECKIT_LEVEL: 1 -->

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

`S` is `app/native/sources/native-app/`. `C` is `app/native/sources/transcriber-cli/`. `T` is `app/native/tests/transcriber-tests/`. `D` is `app/design-system/`. `R` is `specs/system/010-app-fork-improvements/086-veil-feature-port/research/research.md`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Confirm every path and line named in `spec.md` and `R` with `rg` before editing (`S/`, `T/`). Verify: each cited file and line resolves in this tree and in the Veil tree. Verified `Widgets.swift:8-315`, `WidgetKinds.swift:7-741`, `HomeWidgetEditor.swift:15-371`, `MyWidgets.swift:5-166`, `Scene.swift:193-532`, `RemindersSource.swift:9-190` and `SystemStats.swift:8-269`; the provenance lines cite the ported ranges and the secondary sources sit in the file doc comments.
- [x] T002 Confirm the WidgetKit decision is recorded as open in `R` section 6 decision 4. Verify: `rg` prints the decision row. The operator direction of 2026-12-18 keeps widgets in-app only, with no WidgetKit target, recorded in `app/design-system/styles/veil-provenance.md` section 2 and answered in `spec.md` section 7.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Add the data feed at `S/widgets/widget-data.swift` with tests at `T/widget-data-tests.swift`. Verify: `swift test --filter WidgetDataTests` passes against sample data. `WidgetDataTests` passes all 6 tests: sample feed and day queries, live calendar mapping without emails, weather fixture and cache, music fixture and not-configured state, placement persistence and adaptation, grid maths and sanitising.
- [x] T004 Add the widget kinds at `S/widgets/widget-kinds.swift` with render tests. Verify: each kind renders with live and sample data. The port ships the seven kinds the packet lists (clock, calendar, up next, reminders, system stats, weather, music) on the design tokens and shared components; `WidgetLayoutTests.everyKindRenders` and `everyLookAndSizeRenders` render every kind and look with sample and live fixtures and print 49 `WIDGET-RENDER` lines per gate log.
- [x] T005 Add the editor at `S/widgets/widget-editor.swift` with persist tests. Verify: gallery, inspector and resize work and persist. The editor session ports `HomeWidgetEditor.swift` lines 15-371 and the gallery, board preview and inspector views are built on the design tokens in the Appearance pane's Widgets section; `WidgetLayoutTests.galleryAddsEveryKind`, `inspectorResizeAndPersistence` and `editorViewsRender` pass.
- [x] T006 Add placement storage at `S/widgets/my-widgets.swift` with adaptation tests at `T/widget-layout-tests.swift`. Verify: placement survives relaunch and adapts across window sizes. `MyWidgets` stores boards, style and pages under the `myWidgets` default, and `WidgetDataTests.placementAndAdaptation` and `WidgetLayoutTests.adaptationAcrossWindowSizes` prove relaunch persistence per screen and adaptation while keeping each widget near its edge.
- [x] T007 Register the new suites in TEST_FILTERS in `scripts/fork.sh` per D3. Verify: `rg` prints both suite names inside the filter list. `WidgetDataTests` and `WidgetLayoutTests` sit in `scripts/fork.sh` after `CalendarAccountLoopTests`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T008 Run the focused suites, then the full gate twice at normal priority. Verify: both logs end `gate exit=0`. Focused run passed 67 tests in 10 suites; gate run 1 and gate run 2 each passed 3284 tests in 308 suites with zero failures and `gate exit=0`.
- [x] T009 Run `bash scripts/fork.sh build`. Verify: the last line reads `ok`. The staged app printed the signed staging `ok` line covering signature, bundle id, no update feed, LocalVQE, fork settings, fork markers and Shortcuts metadata, and `build exit=0`.
- [x] T010 Re-take the widget page renders. Verify: the render log names the widget rows. `29-settings-appearance`, `29-settings-appearance-full` (now 940x1560), `57-widgets-editor`, `57b-widgets-editor-inspector` and `57c-widgets-editor-home` were re-taken, all stable, and the render log reports `SCREENSHOT-RENDER wrote 5 pictures`; the index rows are named for widgets.
- [x] T011 Record the result in `implementation-summary.md` and run `validate.sh --strict` on this packet. Verify: it prints `RESULT: PASSED`. The validator output is recorded in `implementation-summary.md`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] Manual verification passed, or its deferral recorded with the operator
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Research**: See `R`, the 086 Veil port research this phase plans
<!-- /ANCHOR:cross-refs -->

---
