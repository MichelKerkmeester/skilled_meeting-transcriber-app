---
title: "Feature Specification: Sidebar, Insights and achievements"
description: "A pinned Start meeting control and live pill in the sidebar, the sidebar tree boards, a colourful bklit-style Insights overview with sparklines and a donut, and an achievement system in Insights that replaces the contribution milestone prompt."
trigger_phrases:
  - "sidebar insights achievements"
  - "start meeting sidebar button"
  - "sidebar live meeting pill"
  - "insights overview redesign"
  - "achievement system"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Sidebar, Insights and achievements

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator boards and two open findings |
| **Status** | Complete on branch `w125`, not pushed or installed |
| **Created** | 2026-12-21 |
| **Branch** | `w125`, from the identity head `1cdab970` |
| **Parent** | `specs/system/010-app-fork-improvements` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request

Build the d1220 sidebar boards and the r1221 Insights overview boards, replace the contribution milestone modal with an achievement system that lives in Insights, and pin a full-width Start meeting button to the top of the sidebar on every page.

### Problem Statement

Starting a meeting needs a trip to the Meetings page, and a running meeting has no persistent handle outside it. The Insights overview reads as grey, its bars and streak share one neutral ramp and its figures carry no trend. The contribution milestone modal only counts words and meetings, has its own prompt path and never shows progress anywhere in the app.

### Purpose

One pinned capture control starts or opens a meeting from anywhere. Insights uses a wider chart palette, hover sparklines, a donut with legend dimming and a quiet-period notice. Eight achievement tracks backfill silently and celebrate at most one new tier per launch, with progress and sharing in Insights.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At the base 1cdab970 before the change
$ git show 1cdab970:app/native/sources/native-app/contribution-milestone-prompt.swift | sed -n '28,31p'
enum ContributionMilestoneKind: String {
    case dictationWords = "dictation_words"
    case meetings
}

$ git show 1cdab970:app/native/sources/native-app/design-system/tokens/theme.swift | sed -n '475,479p'
    static let chartSequential1 = Color(hex: TranscriberPalette.warmGraphiteHex)
    static let chartSequential2 = Color(hex: TranscriberPalette.slateHex)
    static let chartSequential3 = Color(hex: TranscriberPalette.ironHex)
    static let chartSequential4 = Color(hex: TranscriberPalette.ashHex)
    static let chartSequential5 = Color(hex: TranscriberPalette.mistHex)

$ git show 1cdab970:app/native/sources/native-app/design-system/organisms/sidebar-view.swift | grep -c startQuickNoteMeeting
0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Sidebar capture control: Start meeting button, Command-N on every page, live pill with Stop, icon-only rail form.
- Sidebar filing boards: Move-Drop, Move-Picker, Move-Moved, Move-Failed, Order-Reorder, Order-Blocked and Order-Keyboard, with Undo and Try again.
- Sidebar tree boards: Tree-Closed, Tree-Folded, Tree-FolderMenu, Tree-Rename and Tree-Duplicate.
- Insights overview boards: range pop-up in the overview row, colour ramp bars, sparkline trends, a pinned day, donut meeting types, tinted app meters, quiet-period notice, first-use, loading and error states, narrow two by two figures.
- Achievement model in the core, ledger in the app config, celebration card, detail sheet with share and support, gallery in Insights.
- Sidebar tree keys: arrows walk, fold and unfold the tree, the menu keys open the focused row's panel, a press in the page ends the hold on the list keys, any focused control of the column holds them, and each folder names its whole path.
- Compact overlay: the keyboard starts on the selected row and stays in the panel, with an esc key cap and a close mark in the header.
- Shortcuts page: the real scope of Start meeting and the chat keys.
- Design system entries for the sparkline, donut chart, achievement badge, card and gallery, the chart palette tokens, docs, catalog, playbook, README and renders.

### Out of Scope

- Renaming identifiers, bundle ids, folders or app name strings, and `specs/system/010-app-fork-improvements/116-identity-cleanup/`.
- Installing, relaunching or driving the installed app.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/native/sources/transcriber-core/achievements.swift` | Create | Tracks, tiers, achievement and ledger |
| `app/native/sources/transcriber-core/dictation-store.swift` | Modify | `achievementTotals()` library counts |
| `app/native/sources/native-app/design-system/organisms/achievement-card.swift` | Create | Badge, card, presentation and gallery |
| `app/native/sources/native-app/contribution-milestone-prompt.swift` | Modify | Old milestone kinds and policy removed |
| `app/native/sources/native-app/controller.swift`, `app-state.swift`, `models.swift`, `dashboard-root-view.swift` | Modify | Achievement refresh, celebration, detail and ledger |
| `app/native/sources/native-app/insights-view.swift` | Modify | Overview redesign, quiet notice and achievements |
| `app/native/sources/native-app/design-system/molecules/sparkline.swift` | Create | Sparkline with draw-in and hover tooltip |
| `app/native/sources/native-app/design-system/organisms/donut-chart.swift` | Create | Donut with sweep, hover growth and legend dimming |
| `app/native/sources/native-app/design-system/molecules/stat-strip.swift`, `list-row.swift` | Modify | Trend sparklines and tinted meter |
| `app/native/sources/native-app/design-system/organisms/bar-chart.swift`, `calendar-heatmap.swift` | Modify | Colour ramp bars on the calendar's word bands, one cursor for pointer and keys, readable heatmap ink |
| `app/native/sources/native-app/design-system/organisms/sidebar-view.swift` | Modify | Capture control, live pill, tree boards, drag feedback and folder order |
| `app/native/sources/native-app/design-system/molecules/notice.swift` | Modify | Outcome style for a finished or failed move |
| `app/native/sources/native-app/folder-sections.swift`, `meetings-view.swift`, `meetings-list-layout.swift`, `meeting-detail-view.swift` | Modify | Move picker without the current folder, one result card, next row selected |
| `app/native/sources/native-app/design-system/tokens/palette.swift`, `theme.swift` | Modify | Chart primitives, roles and metrics |
| `app/native/tests/transcriber-tests/` | Modify | Achievement, Insights, sidebar, token and brand tests |
| `app/design-system/`, `app/feature-catalog/`, `app/manual-testing-playbook/`, `README.md`, user guide | Modify | Docs for the new behaviour |
| `app/assets/screenshots/` | Modify | Re-taken sidebar, Insights and new component renders |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | A full-width primary Start meeting button is pinned at the top of the sidebar on every page, starts a quick note meeting in the selected folder on Meetings and no folder elsewhere, is disabled while a meeting records or starts, and owns Command-N on every page. |
| REQ-002 | While a meeting records, the control becomes a live pill with the title, a dot, the state in words and a timer that opens the meeting and a Stop control. While one only processes, its pill sits under the Start meeting button, which stays. The rail draws both icon-only with a tooltip. |
| REQ-003 | Achievements cover meetings, hours, words, notes, people, terms, templates and streak with tiered goals, keep the unlock date per tier, backfill silently on the first scan and celebrate at most one highest new tier per launch, which waits in the ledger until the user answers it, with no other prompt path. |
| REQ-004 | Insights shows the achievement gallery and a detail sheet with share and support, and the celebration card offers View in Insights and Later. |
| REQ-005 | Insights charts use a wider categorical and sequential palette from tokens, sparklines show a value tooltip on hover, donut hover dims the other legend items, and the charts keep the bklit look and motion. |
| REQ-006 | The build passes and two gate runs pass with zero failures and equal counts at or above 3800 tests. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-007 | Every d1220 sidebar board is built: tree, move, order, compact and activity states, with Undo for a finished move and Try again for a failed one. |
| REQ-008 | Design system, catalog, playbook, README and user guide stay true and the checkers print zero violations. |
| REQ-009 | Changed renders are re-taken, reviewed and pass `check_set.py` and `check_readme_images.py`. |
| REQ-010 | The folder tree works from the keyboard and to VoiceOver, a page beside a focused sidebar control leaves its list keys alone until a press in the page, a finished rename hands the keyboard back to its row, and a real drag carries a type the app bundle exports. |
| REQ-012 | Stop beside the live pill asks the same question as every other Stop before a recording ends. |
| REQ-011 | Text on Insights and in the parts it draws scales once with the app zoom, a convention rule holds them at no double scale, and the page follows the approved Overview board: one header bar, one gutter, equal card insets and heights and the lock line under the last card. |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `AchievementTests`, `InsightsBklitChartTests` and `SidebarShortcutTests` pass inside the gate.
- **SC-002**: Two gate runs pass with zero failures and equal counts at or above 3800 tests.
- **SC-003**: Convention, catalog anchor and playbook checkers print `violations=0`, and both image checkers print `RESULT: PASS`.
- **SC-004**: The sidebar, Insights, achievement and new component renders show the new behaviour with synthetic data only.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | An existing library unlocks many tiers at once | A burst of modals on first launch | First scan records dates silently, later scans celebrate only the highest new tier, one per launch |
| Risk | Command-N clashes with Dictionary and Templates | Two handlers for one key | Those pages use Shift-Command-N for their own new row |
| Risk | New chart colours fail the token tier rule | Token tests fail | Every new role resolves to a palette primitive listed in `allHexes` |
| Risk | Renders show real library content | Privacy breach in a public repo | Renders use fixtures and a synthetic home only |
| Dependency | Shared heavy build slot | Build, gate and render wait | Slot protocol, released after every heavy step |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS

### Performance

- **NFR-P01**: Achievement totals come from one aggregate query on the existing stats refresh and add no query per track.
- **NFR-P02**: N/A, no throughput target for a desktop chart.

### Security

- **NFR-S01**: N/A, no new network surface beyond the existing support links.
- **NFR-S02**: The ledger stores only tier keys and dates in the app config, never meeting content.

### Reliability

- **NFR-R01**: N/A, no service uptime.
- **NFR-R02**: An undecodable ledger falls back to an empty ledger and a silent rescan.
<!-- /ANCHOR:nfr -->

---

<!-- ANCHOR:dependencies -->
## 7. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| macOS 14.2 or later with SwiftUI | Internal | Green | Target platform |
| Shared heavy build slot | External | Waiting when busy | Build, gate and renders queue |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

None block the lane. Default pending operator: Command-N starts a meeting everywhere, as the finding asks, so Dictionary and Templates use Shift-Command-N for their own new row.
<!-- /ANCHOR:questions -->
