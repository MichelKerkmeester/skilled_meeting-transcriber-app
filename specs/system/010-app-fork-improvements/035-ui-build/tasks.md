---
title: "Tasks: Phase 35: ui-build"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "ui build tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 35: ui-build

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
| `[S]` | Skipped, with the reason |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`C` is the integration clone `~/transcriber-recovery/035`, cloned from the main repo at `a46e415`. `WA` and `WB` are the two worker clones `~/transcriber-recovery/035-wa` and `035-wb`. `W` is the work folder `~/transcriber-recovery/035-work`, which holds the briefs, the worker logs, the gate logs and the renders. The gate is `W/bin/gate.sh`, which runs `swift test` with the `TEST_FILTERS` of `scripts/fork.sh` in the recovery cache `~/Library/Caches/transcriber-fork-recovery-035`. Workers were DeepSeek V4.1 Flash max through Pi. OpenScale held both slots for the other orchestrator for over an hour, so from phase 3 on every worker ran on the opencode-go route of the same model.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Clone the repo and seed the caches (`C`, `WA`, `WB`). Verify: `git -C C rev-parse --short HEAD` printed `a46e415` before the first change.
- [x] T002 Baseline gate, checkers and renders (`W/logs`, `W/renders/baseline-100`). Verify: `1785 tests in 140 suites passed`, catalog anchors `violations=1` (the `agent-terminal` line), playbook `violations=0`, convention sources `violations=21`, tests `violations=0`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

### Phase 1 of the build: polish small fixes (tag `phase1`)

- [x] T003 Meeting detail controls: Copy tinted, icon buttons and the formatting toolbar on Skilled Transcriber styles, the recording Notes / Live picker as `TranscriberSegmentedSwitch`, the context strip box removed, state text roles, tabular metadata (`meeting-detail-view.swift`).
- [x] T004 System button styles retired in 14 main window sites and 5 `.bordered` sites, `DictionaryPrimaryButtonStyle` deleted (C3, C4).
- [x] T005 Text roles, eyebrows and Insights palette on the theme roles across 17 files (K1, K2, K7, C15, K6, K8).
- [x] T006 `TranscriberEmptyState`, `PageHeader` and the `PageTitle` header trait, stat tile and sidebar weight fixes (C9, C10, C11, L2, L6; new `empty-state.swift`).
- [x] T007 Convention suite `UIPolishConventionTests` (`tests/transcriber-tests/ui-polish-convention-tests.swift`). Verify: 38 issues across 6 tests before the fixes, 0 after, and a mutant in `sidebar-view.swift` failed 2 of its tests.
- [S] T008 K4 selected meeting row. Already done: `meeting-list-item-view.swift:133` carried `.transcriberSelectionOutline(isSelected)` before this packet.
- [S] T009 Notch buttons (`notch-indicator-controller.swift`, `notch-instruction-preview.swift`), `computer-use-question.swift` and the `time-turner-view.swift` glass fallback. Out of the plan's main window scope.
- [S] T010 `models-view.swift` sites and the Models page frame. The Models page is in the parallel 034 work area.
- [S] T011 Accessibility permission guide sites. Permission guides are outside the plan's scope.
- [S] T012 Dictations voice note button move. Dictations uses `DashboardPageHeader`, not `PageHeader`.
- [S] T013 Export menu label fill. AppKit draws a borderless menu label itself, so the fill does not show (renders before and after).

### Phase 2 of the build: the notes bundle (tag `phase2`)

- [x] T014 Check the auto exporter first (`meeting-markdown-auto-exporter.swift`). Verify: `performExport` calls `MeetingExporter.buildMarkdown(meeting:content:speakerNames:)` with no notes override, so it always writes the stored AI notes and the switch cannot change it.
- [x] T015 My notes / AI notes switch (N1, `offersMyNotesSwitch`, `meeting-notes-switch-tests.swift`). Export, Copy and Edit follow the notes on screen. Verify: two mutants failed their tests.
- [x] T016 Template menu, Regenerate and Restore previous notes (N2, N5, `MeetingRegenerateUndo`, `meeting-regenerate-undo-tests.swift`). Regenerate is also disabled when no summary provider is usable.
- [x] T017 Docs and registry: fork feature `meeting-notes-toolbar`, marker, catalog and playbook step 9.

### Phase 3 of the build: capability items (tag `phase3`)

- [x] T018 Day headers and title filter (M1, M2, `MeetingBrowserLogic.dayGroups`, `titleQuery`).
- [x] T019 Empty states that act and time until start (M4, C1, `emptyStateActions`, `timeUntilLabel`). Verify: mutants on accent folding and minute rounding failed their tests.
- [x] T020 Skip, speed and Space on the player through a shared `MeetingPlaybackModel` (P1, new `meeting-playback-model.swift`). Verify: mutants on skip clamping and the Space rule failed their tests.
- [x] T021 Speaker rows with monograms (T1, `startsSpeakerTurn`).
- [x] T022 Find in the transcript on Command F, Shift-Command F to global search (T2, `TranscriptFind`).
- [x] T023 A search hit opens at the match (S1, `MeetingSearchTarget`) and excerpts tint the matched words (S2, `SearchExcerptHighlight`). No per-row hit count: `GlobalSearchResult` carries none.
- [x] T024 Notes and live transcript side by side from 880pt (L1, `usesRecordingSideBySide`).
- [x] T025 Play from a transcript line (T3, `TranscriptPlayback`). The detail view holds the player in `@State`, not `@StateObject`, so the 0.1s clock never re-evaluates the whole view. Verify: mutants on the midnight wrap and the active line failed their tests.
- [x] T026 Mark this moment, Command-Shift-M (L2, `MeetingMark`), recording dot and time on the sidebar Meetings row (L3), People parts on the meetings People list and search person rows (PP1 look).
- [x] T027 Tick action items in finished notes (N3, `MeetingNotesCheckbox`). `collect_meetings.py --open-actions` already reads only `- [ ]` lines, so a ticked item counts as done.
- [x] T028 Docs: four fork features (`meetings-list-review`, `transcript-and-player-review`, `live-meeting-layout`, plus N3 under `meeting-notes-toolbar`), markers, catalog entries, playbook steps. The search work joined `transcript-and-player-review`, because the catalog allows one origin per entry and `global-search.md` already names another feature.
- [S] T029 N4 rich editor for AI notes. The plan's own risk: the editor may drop forms the summary emits, such as tables, and the check it asks for runs on real meeting notes, which this run may not read.
- [S] T030 PP2 listen before naming. It depends on per-channel recording files, which the parallel 034 work is changing.
- [S] T031 M3, C2, PR1, ST1, N6, CH1 and the PP1 cross-links. The plan rates each at a value to effort score of 1 or below.

### Phase 4 of the build: polish M items and sweeps

- [x] T032 One capped page column, `transcriberPage(wide:)` with `pageMaxWidth` 960 and `pageWideMaxWidth` 1240, on every page but Settings, Timeline, Dictations, People and Models. The unused `DictionaryRowMetrics.contentWidth` was removed.
- [x] T033 `TranscriberBadge`, the filter chip and `transcriberCard(inset:)`. Badges truncate inside a narrow column instead of overflowing it.
- [x] T034 11pt text floor and one text ramp, two new convention tests, plus five continuation-line labels the test cannot see.
- [x] T035 Hand-drawn `.plain` buttons moved to Skilled Transcriber styles in six files, with each kept site's reason in the worker logs.
- [x] T036 `spacing6` and the opacity set in the theme, test first. Verify: a mutant on `opacityLight` failed its test.
- [x] T037 Spacing and opacity sweeps in three file groups. Two near-solid fills in `onboarding-view.swift` (0.94 and 0.9) were kept, because the nearest set value made a bar see-through. `settings-view.swift` was left out of the sweep to keep the 034 merge small.
- [S] T038 One field style with a 3:1 edge role. Built, then reverted (`5a9a26b`): the render of the plain fields drew the placeholder in the value color (`W/renders/p4-100/dictionary-light-100-1225x800.png` against `p3-100`), and a styled `prompt:` did not change it.
- [x] T039 `TranscriberColorRolesTests` added to `TEST_FILTERS`. It was never gated, and the strong border test lived there before the revert.

### Phase 5 of the build: verify and refine (working tree of C, uncommitted)

- [x] T046 Verify pass over the diff against both plans, the operator answers and the design rules. Verify: the findings and their evidence are in `implementation-summary.md`, What Was Built.
- [x] T047 One field style again, with a placeholder role (`theme.swift` `textPlaceholder`, `control-styles.swift` `TranscriberFieldStyle` and `transcriberField`, 17 call sites in 11 files). The style draws the placeholder and the resting value in SwiftUI and keeps native fields untitled; the two ad-hoc red error overlays became the style's invalid edge. Verify: `W/logs/refine/field-red.log` failed with 10 issues (placeholder equal to the value in all three themes, a titled field), `field-green.log` passed 25 tests in 2 suites.
- [x] T048 Command F falls back to global search in a meeting that is recording or holds no transcript (`TranscriptFind.offersFind`, `recent-history-window-controller.swift`). Verify: `find-red.log` failed with 3 issues against an always-true stub, `find-green.log` passed.
- [x] T049 Nine labels and glyphs moved from raw state hues or the raw accent to their text roles, and a convention test now judges the whole foreground call. Verify: `hue-red.log` failed with 9 issues, `hue-green.log` passed.
- [x] T050 The live transcript speaker label went from 10 to 11 pt, and the 11 pt rule now reads `m.font` and `metrics.font` as well. Verify: `floor-red.log` failed with 1 issue at `live-transcript-view.swift:55`, `floor-green.log` passed.
- [x] T051 Meeting notes and transcript start at the title's left edge, the meetings day labels sit leading, and the Coming Up hide button reached 28 pt. Verify: `W/renders/refine-100/meeting-detail-light-100-1225x800.png` shows the notes at x 273 under the title, `meetings-*-100-1225x800.png` shows leading day labels.
- [x] T052 `fork-delta.txt` names the 6 upstream files and 14 new files the build changed or added, plus 2 fork files missing since before this packet. Verify: the delta gap script lists no missing file.
- [x] T053 Docs: 44 catalog anchors moved, the Command F sentences in `transcript-view.md` and `dashboard-window.md`, playbook step 14 in `meetings-library/transcript-view.md`, the field and hue rules in `design-system/README.md`, and a dated line in `references/history-and-open-items.md`.
- [x] T056 The player's play and pause button moved from a hand-drawn `.plain` circle to `.Skilled Transcriber(.secondary, shape: .circle)`, like the skip buttons beside it, so it gains hover, press and focus (`meeting-recording-player-view.swift`). Verify: the gate passes; the player is not reachable in the render harness (T043).
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T040 Gate per phase, twice each. Verify: phase 1 `1792 tests in 141 suites` twice, phase 2 `1805 tests in 143 suites` twice, phase 3 `1863 tests in 152 suites` twice, phase 4 before the revert `1881 tests in 153 suites` twice, final `1880 tests in 153 suites` twice (`W/logs/gate-final1.log`, `gate-final2.log`), and `names.sh` prints `missing: 0` every time.
- [x] T041 Build per phase (`TRANSCRIBER_FORK_CACHE=~/Library/Caches/transcriber-fork-recovery-035 scripts/fork.sh build`, `W/logs/build-final.log`). Verify: the log ends with the `ok` line (signature, bundle id, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata). Staged in the cache, nothing installed.
- [x] T042 Checkers on the final state. Verify: anchors `violations=1` (the baseline `agent-terminal` line), playbook `violations=0`, convention sources `violations=21`, tests `violations=0`.
- [x] T043 Renders at 100 percent per phase (`W/renders/p1-100` to `final-100`). The transcript tab, the recording layout and the player are not reachable in the harness, so those were not render checked.
- [x] T044 Patches against the main repo HEAD `a46e415` (`scratch/035-phase1.patch` to `035-phase3.patch`, final `scratch/035.patch` with `scratch/035.patch.files.txt`, 152 files). Verify: `git apply --check` on the main tree exits 0 for each.
- [S] T045 Live check in the running app. Not run: this run may not launch or quit Skilled Transcriber. It is the operator's, after the patch is applied and installed.
- [x] T054 Mutants after the fixes, one per new test, in one run. Verify: `W/logs/refine/mutants.log` failed with 13 issues across the four targeted tests (placeholder color, raw success hue, 10 pt label, find without a transcript).
- [x] T055 Final state of phase 5. Verify: `gate-final1.log` and `gate-final2.log` print `1886 tests in 153 suites passed` and `names.sh` prints `missing: 0` both times; `build.log` ends with the `ok` line; checkers print anchors 1, playbook 0, convention 21 and 0; `scratch/035.patch` holds 156 files and `git apply --check` on the main tree at `a46e415` exits 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] Every task is `[x]` or `[S]` with its reason
- [x] No `[B]` blocked task remains
- [x] The full gate passed twice on the final tree
- [x] Render checks done for the reachable pages; the unreachable views are named in T043
- [x] The verification checklist below is marked with evidence
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Closure**: See `implementation-summary.md` and `acceptance-criteria.md`
- **Plans built**: See `../033-ui-references/ui-polish-plan.md` and `../033-ui-references/ui-improvements-plan.md`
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

- [x] CHK-001 [P0] Requirements documented in spec.md. Evidence: REQ-001 to REQ-007.
- [x] CHK-002 [P0] Technical approach defined in plan.md. Evidence: phases 1 to 5 and the testing strategy.
- [x] CHK-003 [P1] Dependencies identified and available. Evidence: plan.md section 6.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Convention checks pass. Evidence: `convention_check.py` prints 21 for sources and 0 for tests, the baseline.
- [x] CHK-011 [P0] No build errors. Evidence: `W/logs/refine/build.log` ends with the `ok` line.
- [x] CHK-012 [P1] Failure paths handled. Evidence: Command F lands in a search field in every meeting state (T048); an invalid field shows a destructive edge (T047).
- [x] CHK-013 [P1] Code follows project patterns. Evidence: the field reuses the resting-text pattern of the meeting title field; comments carry no packet or task ids.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met. Evidence: `acceptance-criteria.md`.
- [x] CHK-021 [P0] The full gate passes twice. Evidence: `gate-final1.log`, `gate-final2.log`, 1886 tests in 153 suites.
- [x] CHK-022 [P1] Edge cases tested. Evidence: the field test covers Light, Dark and Ultra Dark on the field fill and the page; the find test covers recording, note-only and empty transcripts.
- [x] CHK-023 [P1] Each new test catches a named mutant. Evidence: `mutants.log`, 13 issues across four tests.
- [ ] CHK-024 [P1] Live check in the running app. Not run: this dispatch may not launch or quit Skilled Transcriber (T045).
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secrets or meeting content. Evidence: renders use a synthetic home; no file under `meeting-notes/`, `config.json`, `local-settings.json` or the app data folder was read.
- [x] CHK-031 [P0] Nothing installed or written to the main tree beyond the patch hand-back. Evidence: `/Applications/Skilled Transcriber.app` keeps its 2026-12-10 21:30 date; `git status` of the main tree shows no change under `transcriber-app`, `references` or `scripts`.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan and tasks synchronized. Evidence: phase 5 appears in all three.
- [x] CHK-041 [P1] Catalog, playbook and history updated. Evidence: T053; anchors 1 and playbook 0, the baseline.
- [x] CHK-042 [P2] Design reference updated. Evidence: `design-system/README.md`, field and hue paragraphs.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working files stay out of the source tree. Evidence: logs and renders are under `~/transcriber-recovery/035-work/`; the render harness is copied into the cache only.
- [x] CHK-051 [P1] scratch/ holds only hand-back material. Evidence: the phase checkpoint patches, `035.patch` and its file list.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 10 | 9/10 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-11. The open P1 item is the live check in the running app, which is the operator's.
<!-- /ANCHOR:summary -->
