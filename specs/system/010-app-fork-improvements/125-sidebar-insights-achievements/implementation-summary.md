---
title: "Implementation Summary"
description: "Sidebar, Insights and achievements: a pinned Start meeting control and live pill, the sidebar tree boards, a colourful Insights overview with sparklines and a donut, and tiered achievements in Insights replacing the contribution milestone prompt. Meeting moves and folder ordering show their destination and answer with Undo. Not pushed or installed."
trigger_phrases:
  - "sidebar insights achievements implementation summary"
importance_tier: "normal"
contextType: "implementation"
status: "complete"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/125-sidebar-insights-achievements"
    last_updated_at: "2026-12-22T11:00:00Z"
    last_updated_by: "w125-session"
    recent_action: "Fixed the third review and verified build, renders, checkers and two gates"
    next_safe_action: "Rebase the branch onto the identity head and land it"
    blockers: []
    key_files:
      - "app/native/sources/transcriber-core/achievements.swift"
      - "app/native/sources/native-app/design-system/organisms/achievement-card.swift"
      - "app/native/sources/native-app/insights-view.swift"
      - "app/native/sources/native-app/design-system/organisms/sidebar-view.swift"
      - "app/native/sources/native-app/design-system/molecules/sparkline.swift"
      - "app/native/sources/native-app/design-system/organisms/donut-chart.swift"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "w125-2026-12-21"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 125-sidebar-insights-achievements |
| **Completed** | 2026-12-22 |
| **Level** | 2 |
| **Branch** | `w125` from `1cdab970` |
| **Status** | Complete, not pushed or installed |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

### Sidebar capture control

A full-width primary Start meeting button sits under the sidebar header on every page and in the rail. It starts a quick note meeting in the selected folder on Meetings and in no folder elsewhere, is disabled while a meeting records or starts, and owns Command-N on every page. Dictionary and Templates use Shift-Command-N for their own new row. While a meeting records it becomes a live pill beside Stop, which asks before it ends the recording: the title over a dot, the state in words and the timer. A meeting that only processes leaves the button in place and adds its pill under it. Command-N hangs on the window, so it works where a narrow window hides the sidebar.

### Sidebar tree boards

Meetings always shows New folder and drops the chevron without folders. A folded parent carries a plate with a chevron between its name and its count, names the selected folder it holds, and the Meetings row takes the plate while the whole tree is folded. Folders gain Move up and Move down in the folder action panel. A rename draws the shared outlined field, its warnings take one line under it, and Return and Escape give the keyboard back to the row. The arrow keys walk, fold and unfold the tree, and each folder names its whole path in its tooltip and to VoiceOver. Shift-F10 and the Menu key open the focused row's panel, and a press in the page gives the list keys back to it. Any focused control of the column holds those keys, so Space reaches Start meeting and Stop. A focused folder without subfolders shows its grip, which opens the same panel.

The compact overlay opens with the keyboard on the selected row and an esc key cap beside a close mark. The rail and the page behind it are disabled, so Tab stays in the panel, and closing gives the keyboard back to the toggle unless a destination was chosen.

### Moving and ordering

A drag carries a type the app bundle exports, without which no row accepted it. A dragged meeting outlines its target folder, names it in a chip and unfolds a closed parent after a pause. A dragged folder shows a line before or after a sibling's whole subtree, and a drop across parents is refused with a dashed edge and the reason. The Move picker leaves the current folder out. Every move and reorder ends in one result card: Undo for twelve seconds and in the window's undo history, or Try again after a failed write. A vanished destination opens the picker again, and the next row takes the selection.

### Insights overview

The range pop-up, Refresh and Copy summary sit in the overview row. Figures carry hover sparklines that shrink, then drop, in tight cells. Word bars take the calendar's own word band for their words a day, sparklines draw a smoothed trend of one width with a tooltip that stays inside the card, app rows use tinted meters, meeting types use a donut whose hover dims the other legend rows, and a quiet period with earlier history offers Show all time. The overview row stays through first use, loading and errors, a press pins a day until Clear selection or Escape, a tick label the date pill would cut fades whole, the pointer and the arrow keys share one cursor, meeting bars climb from blue to violet and a narrow window stacks the breakdowns.

### One scale and the approved page shape

Text on Insights and in the parts it draws scales once, through the type roles. Page metrics hold lengths only, and the chart axis size is handed to the font unscaled. Before this, a scaled length inside a font size grew by the zoom twice, so at 150 percent text was 2.25 times its size beside controls at 1.5 times. A convention rule now counts both forms, through a named constant too: Insights and its parts stand at 0 and 126 older places in notes, the meeting page, the board and a widget are the baseline.

The page takes one header bar with Save image, Ask and Actions, loses its breadcrumb and Back and Forward buttons, ends with the lock line, keeps a 24 point gutter and equal card insets and heights, loads as a calendar shape without a status card, shows the trend under a sparkline value and wraps the overview row where one row cannot hold it.

### Achievements

Eight tracks with six tiers each live in the core. The ledger in the app config records unlock dates, backfills silently on the first scan and celebrates only the highest new tier once per launch. The celebration waits in the ledger until it is answered, so one that no window showed comes back on a later launch. The old milestone kinds, policy and alert are gone. The celebration card offers star and coffee asks, View in Insights and Later. Insights lists every track in an Achievements gallery with a detail sheet that shares through the existing save image.

### Files Changed

| File | Change |
|------|--------|
| `transcriber-core/achievements.swift` | New tracks, tiers, achievement and ledger |
| `transcriber-core/dictation-store.swift` | `achievementTotals()` |
| `design-system/organisms/achievement-card.swift` | New badge, card, presentation and gallery, with three design system entries |
| `list-keyboard.swift`, `scripts/build_native_app.sh` | List keys stay with a focused sidebar control, Space with a focused page button, exported drag type |
| `native-app/insights-view.swift` | Overview redesign, quiet notice, achievements |
| `native-app/controller.swift`, `app-state.swift`, `models.swift`, `dashboard-root-view.swift`, `contribution-milestone-prompt.swift` | Achievement refresh, celebration, ledger, old prompt removed |
| `design-system/molecules/sparkline.swift`, `design-system/organisms/donut-chart.swift` | New components |
| `design-system/molecules/stat-strip.swift`, `list-row.swift`, `organisms/bar-chart.swift`, `calendar-heatmap.swift`, `tokens/palette.swift`, `tokens/theme.swift` | Trends, tinted meter, ramp, tokens |
| `design-system/organisms/sidebar-view.swift` | Capture control, live pill, tree boards, drag feedback, folder order |
| `design-system/molecules/notice.swift`, `folder-sections.swift`, `meetings-view.swift`, `meetings-list-layout.swift`, `meeting-detail-view.swift` | Result card, Move picker and next selection |
| `app/design-system/`, `app/feature-catalog/`, `app/manual-testing-playbook/`, `README.md`, user guide | Docs |
| `design-system/organisms/action-bar.swift`, `molecules/notice.swift`, `tests/design-system-convention-tests.swift` | Filled primary button in the bar, type roles, double-scale rule |
| `insights-view.swift`, `list-row.swift`, `donut-chart.swift`, `tests/insights-layout-tests.swift` | Stable loading shapes, gutter beside the scroll bar, flush app rows and the smallest window |
| `app/assets/screenshots/` | Re-taken sidebar, Insights and component renders and 15 new ones |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Silent first scan, one celebration per launch | An existing library would otherwise open a burst of modals |
| Command-N starts a meeting on every page | The finding asks for it app-wide. Dictionary and Templates moved to Shift-Command-N, default pending operator |
| The pace line skips days without a timed dictation | A drop to zero would read as slow speech |
| The word bars follow the calendar's fixed bands | One ramp with two meanings side by side misread, and the bands were settled on the approved boards |
| Start meeting is the one name of the action, and page copies are secondary | The sidebar keeps the primary button in view on every page |
| One result card for moves instead of a toast | A toast gave no way back |
| Insights takes the one header bar of the newer approved board and drops the breadcrumb | It replaces the earlier choice to keep the breadcrumb for Back. Escape still goes back, default pending operator |
| Insights keeps its breadcrumb header with Save image | Back navigation lives there, the range moved to the overview row |
| Sidebar start meeting stays under the existing sidebar feature | The catalog allows one origin per entry |
| A covered page is disabled but keeps its look | SwiftUI has no other way to take a page out of the key loop, and disabled styles would redraw every row under the scrim |
| Keep the earlier picture where only drift changed | A few levels of display profile drift and the live clock are not a visual change |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:how-delivered -->
## How Was Delivered

Code, tests, docs and renders on branch `w125` in focused commits. Build, gates and renders ran through the shared heavy slot with the lane cache `~/Library/Caches/transcriber-w125`. The lane never pushes or installs.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Build | At the packet head, whose sources are those of `bee69c2a`: `ok` line with signature, `com.skilled.transcriber`, no update feed, LocalVQE, maintenance settings, maintenance markers and Shortcuts metadata, `build exit=0` |
| Gate 1 and 2 | Both at `bee69c2a`: `Test run with 3927 tests in 335 suites passed`, `gate exit=0` |
| Checkers | convention `violations=0`, catalog `entries=264 anchors=1139 violations=0`, playbook `scenarios=264 entries=264 violations=0`, checker unittest `Ran 119 tests` OK |
| Renders | `check_set.py` `pngs=379 linked=379 RESULT: PASS`, `check_readme_images.py` `readme_images=15 stale=0 RESULT: PASS`. a full render at `f04ba73a` and the changed screens again at `5461e03a` and `251253b6`, 119 pictures copied and 15 new, commit `0572293d`. A full render after the review fixes: 66 re-taken and 7 new, commits `e5ad959c` and `2fe99ab7`. The second review: 9 re-taken and 1 new, commit `a017a1c9`. The third: 3 re-taken and 2 new, commit `cf9d8eff` |
| Strict validation | `RESULT: PASSED` |
| One-scale round tests | At `c4b5f4d1`: affected suites with the convention and token tests `Test run with 223 tests in 22 suites passed`. The full filtered run of 3924 tests in 335 suites never ran clean: 1 to 30 issues per run, in zoom readers beside zoom setters and in terminal, export and sheet timing tests. The last run had 1 issue, in a suite that passes on its own |
| One-scale round checkers | convention `violations=0`, catalog `violations=0`, playbook `violations=0`, checker unittest `Ran 119 tests` OK, `check_set.py` `pngs=386 linked=386 RESULT: PASS`, `stale=0 RESULT: PASS` |
| Review fix round tests | At `162f0623`: affected suites with the layout, convention and token tests `Test run with 141 tests in 16 suites passed`. The layout test failed with 4 issues when the scroll bar room and the flexible streak width were taken out again. The full filtered run was not run this round |
| Review fix round checkers | convention `violations=0`, catalog `entries=264 anchors=1139 violations=0`, playbook `violations=0`, checker unittest `Ran 119 tests` OK, `check_set.py` and `check_readme_images.py` `RESULT: PASS` |
| Second review round tests | On the tree of `c2d5f1a2`: affected suites with the layout, header, convention and token tests `Test run with 142 tests in 16 suites passed`. The full gate is not run in a lane |
| Second review round checkers | convention `violations=0`, catalog `entries=264 anchors=1139 violations=0` after one anchor moved, playbook `violations=0`, checker unittest `Ran 119 tests` OK, `check_set.py` `contact_sheet_images=387` and `check_readme_images.py` `RESULT: PASS` |
| Third review round tests | On the tree of `0fdfaf0f`: affected suites with the layout, header, convention and token tests `Test run with 143 tests in 16 suites passed`. Before the fix the layout test failed at width 390 with shapes 320 points high in a card of 200 |
| Third review round checkers | convention `violations=0`, catalog `entries=264 anchors=1139 violations=0` after two anchors moved, playbook `violations=0`, checker unittest `Ran 119 tests` OK, `check_set.py` `contact_sheet_images=389` and `check_readme_images.py` `RESULT: PASS` |
| Fourth review round tests | On the tree of `15d0669f`: the Insights, design system convention, token tier and UI polish suites `Test run with 111 tests in 6 suites passed`. The open row was drawn at 100 and 150 percent as one card. The full gate is not run in a lane |
| Fourth review round checkers | convention `violations=0`, catalog `entries=264 anchors=1139 violations=0`, playbook `violations=0` |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Live drag** The renders draw each drag state from a set session. A real drag, the dwell pause and Escape are the operator's walk in the installed app.
2. **Live pill timer in the renders** The clock is a fixed text in the fixtures. The app reads the session start time, and a unit test covers its format.
3. **Focus in the installed app** The key hand-overs need the macOS Keyboard navigation setting. Tests drive the real SwiftUI focus of the overlay layout with stand-in controls, the press monitor and the menu lookup. The buttons themselves were not walked with that setting on.
4. **Operator scenarios** MUE-146 and the sidebar scenario in the installed app are the operator's after an install.

5. **Double scale elsewhere** Notes, the meeting page, the board and the Bluetooth audio widget still scale some text twice. The rule holds them at 126 places until they are repaired.

6. **Board items left** The sidebar overlay elevation and numeric duration motion wait for their shared tokens, and no 1920 by 1080 picture is drawn yet.

7. **Zoom state in the gate** Tests that set the live zoom run beside tests that read it, so a full run can fail in suites that expect actual size.
<!-- /ANCHOR:limitations -->
