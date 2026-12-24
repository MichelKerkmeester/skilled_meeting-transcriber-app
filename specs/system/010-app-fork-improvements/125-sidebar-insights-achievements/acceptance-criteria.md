---
title: "Acceptance Criteria: Sidebar, Insights and achievements"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator, waived with a reason, or left open with the next step named."
trigger_phrases:
  - "sidebar insights achievements acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Sidebar, Insights and achievements

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `system/010-app-fork-improvements/125-sidebar-insights-achievements`
**Level:** 2
**Status:** Complete
**Date:** 2026-12-22
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver | Verified-At |
|-------|-----|---------------------|--------------|--------|--------|-------------|
| AC-001 | REQ-001 | Given any page, When the sidebar shows, Then a full-width Start meeting button sits under the header, starts a meeting in the selected folder on Meetings and no folder elsewhere, is disabled while recording or starting, and Command-N works on every page | `app/native/sources/native-app/design-system/organisms/sidebar-view.swift:202` and `:1819`, `dashboard-root-view.swift:380`, tests `sidebar-layout-tests.swift:188` and `:379`, render `01-meetings-list` | Met | - | bee69c2a1d8b12a2e7590d2563ca5c07c121d022 |
| AC-002 | REQ-002 | Given a recording or processing meeting, When the sidebar shows, Then a live pill with title, dot, state and timer opens it beside Stop, a processing meeting keeps the Start meeting button above its pill, and the rail draws both icon-only | `sidebar-view.swift:181` and `:231`, test `sidebar-layout-tests.swift:188`, renders `23h-sidebar-live-meeting`, `09-meeting-recording-paused`, `10-meeting-processing` and `23p-sidebar-live-rail` | Met | - | bee69c2a1d8b12a2e7590d2563ca5c07c121d022 |
| AC-003 | REQ-003 | Given library totals, When the ledger scans, Then the first scan is silent, later scans celebrate only the highest new tier once per launch until it is answered, and unlock dates survive deletions | `app/native/sources/transcriber-core/achievements.swift:11` and `:149`, `controller.swift:2319` and `:2348`, tests `achievement-tests.swift:42`, `:73`, `:91` | Met | - | bee69c2a1d8b12a2e7590d2563ca5c07c121d022 |
| AC-004 | REQ-004 | Given Insights, When it opens, Then the Achievements gallery lists every track and a tile opens the detail with share and support, and the celebration offers View in Insights and Later | `design-system/organisms/achievement-card.swift:112` and `:246`, `insights-view.swift:335`, test `achievement-tests.swift:98`, renders `21f-insights-achievements`, `21g-achievement-celebration`, `21h-achievement-detail` | Met | - | bee69c2a1d8b12a2e7590d2563ca5c07c121d022 |
| AC-005 | REQ-005 | Given the Insights overview, When charts draw, Then bars use the colour ramp, figures carry sparklines with a hover tooltip, donut hover dims other legend rows and every colour is a token | `theme.swift:477` and `:484`, `bar-chart.swift:64`, `sparkline.swift:40` and `:89`, `insights-view.swift:320`, `donut-chart.swift:70`, tests `insights-bklit-chart-tests.swift:731`, `:756`, `:776`, `:793`, `:804`, renders `21b-insights-board-wide`, `21k-insights-meetings`, `bar-chart`, `sparkline`, `donut-chart` | Met | - | bee69c2a1d8b12a2e7590d2563ca5c07c121d022 |
| AC-006 | REQ-006 | Given the final tree, When the build and two gate runs execute, Then the build prints its ok line and both gates pass with zero failures and equal counts at or above 3800 tests | `ok ... signature, com.skilled.transcriber, no update feed, LocalVQE, maintenance settings, maintenance markers, Shortcuts metadata` and `build exit=0` at `bee69c2a`. Both gates at `bee69c2a`: `Test run with 3927 tests in 335 suites passed`, `gate exit=0` | Met | - | bee69c2a1d8b12a2e7590d2563ca5c07c121d022 |
| AC-007 | REQ-007 | Given the d1220 sidebar boards, When a meeting or folder is dragged, moved or ordered, Then the destination, blocked level and insertion side show, the result card offers Undo or Try again, the compact overlay opens on the selected row and keeps the keyboard, and every other board state is drawn | `FolderDropDelegate` in `sidebar-view.swift`, `reorderFolders` and `moveMeeting` in `controller.swift`, `meetings-list-layout.swift:2010`, tests in `folder-sections-tests.swift`, `dashboard-root-view.swift:197`, test `responsive-sidebar-tests.swift:174`, renders `01t`, `01ta`, `23i` to `23o`, `21i`, `21j`, `21m`, `21n` | Met | - | bee69c2a1d8b12a2e7590d2563ca5c07c121d022 |
| AC-008 | REQ-008 | Given the final docs, When the checkers run, Then convention, catalog anchors and playbook print `violations=0` and unit tests pass | convention violations=0, catalog entries=264 anchors=1139 violations=0, playbook scenarios=264 entries=264 violations=0, unittest 119 OK | Met | - | bee69c2a1d8b12a2e7590d2563ca5c07c121d022 |
| AC-009 | REQ-009 | Given the final renders, When `check_set.py` and `check_readme_images.py` run, Then both pass | pngs=379 linked=379 RESULT: PASS and readme_images=15 stale=0 RESULT: PASS | Met | - | bee69c2a1d8b12a2e7590d2563ca5c07c121d022 |
| AC-010 | REQ-010 | Given the folder tree, When the arrows are pressed or a row is dragged, Then the focus walks, folds and unfolds the tree while the page keeps still until it is pressed, the menu keys and the grip open the focused row, Space reaches a focused Start meeting, every folder names its path, and the drag type is one the bundle exports | `sidebar-view.swift:140`, `:1000`, `:1066`, `:1698`, `:1874`, `:1931` and `:1960`, `list-keyboard.swift:102` and `:109`, `build_native_app.sh:382`, tests `sidebar-layout-tests.swift:209`, `:243`, `:253`, `:279`, `:289` and `:324`, `folder-sections-tests.swift:130`, renders `23q`, `23r`, `23s`, `23t`, `23u` | Met | - | bee69c2a1d8b12a2e7590d2563ca5c07c121d022 |
| AC-012 | REQ-012 | Given a live meeting, When Stop in the sidebar or the rail is pressed, Then the stop question opens and Cancel leaves the recording running | `app/native/sources/native-app/design-system/organisms/sidebar-view.swift:251` calls `requestStopMeetingRecording`, test `stopAlwaysAsks` in `app/native/tests/transcriber-tests/sidebar-layout-tests.swift` | Met | - | 8df951fb |
| AC-011 | REQ-011 | Given app zoom at 150 percent, When Insights draws, Then text, glyphs and gaps are 1.5 times their size at 100, the convention rule counts no double scale in Insights and its parts, and the page matches the Overview board shape | `DesignSystemConventionTests.insightsScalesOnce` and `doubleScaleCaught`, renders `21-insights-150`, `21d-insights-board-first-dictation-150`, `21e-insights-board-narrow-150`, `21f-insights-achievements-150`, `21i-insights-first-use-150`, `21m-insights-loading-150`, `21n-insights-error-150`, `21r-insights-hover-150` | Met | - | c4b5f4d1354829ba8b879ab19a2f140e712595ea |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes. Every criterion is Met with the evidence above. The operator walks MUE-146 and the sidebar scenario after an install.
<!-- /ANCHOR:closure -->
