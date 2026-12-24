---
title: "Implementation Plan: Sidebar, Insights and achievements"
description: "Add the sidebar capture control and tree board changes, redesign the Insights overview with new chart tokens, a sparkline and a donut, and move the contribution milestone onto a tiered achievement model shown in Insights."
trigger_phrases:
  - "sidebar insights achievements plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Sidebar, Insights and achievements

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 5 with SwiftUI and Observation on macOS 14.2 |
| **Framework** | SwiftUI design system atoms, molecules and organisms |
| **Storage** | SQLite library read through `DictationStore`, achievement ledger in the app config JSON |
| **Testing** | Swift Testing suites in `app/native/tests/transcriber-tests` run by the filtered gate |

### Overview

The sidebar gets one capture control driven by a pure `SidebarCaptureLogic` state, placed in every sidebar presentation. The Insights overview takes new chart roles and two new components, `TranscriberSparkline` and `TranscriberDonutChart`. The achievement model lives in the core as pure value types with a ledger that records unlock dates and decides the single celebration, and the app layer renders it as a card, a detail sheet and a gallery inside Insights.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Brief, picks, design notes and boards read.
- [x] Existing contribution milestone prompt, Insights view and sidebar read.
- [x] Shared heavy slot protocol and cache path read.

### Definition of Done
- [x] Achievement, Insights and sidebar tests pass.
- [x] Build passes and two gate runs pass with zero failures at equal counts at or above 3800 tests.
- [x] Checkers, catalog, playbook, README image and screenshot set pass.
- [x] Changed renders re-taken and reviewed.
- [x] This packet passes strict validation.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Pure logic enums and value types beside thin SwiftUI views, tokens for every colour and size.

### Key Components
- **AchievementTrack, Achievement, AchievementLedger**: core value types for tiers, progress and the celebration rule.
- **DictationStore.achievementTotals()**: one aggregate read of library counts.
- **AchievementCard, AchievementBadge, AchievementGallery**: design system organisms for the celebration, detail and Insights gallery.
- **SidebarCaptureLogic**: idle, live and processing state, and folder choice.
- **FolderDragSession, FolderOrder, FolderDragFeedback**: the live drag, the sibling subtree rule and the destination line.
- **FilingNotice, FilingNoticeBar**: the one result card of a move or reorder, with Undo or Try again.
- **SidebarTreeKeys, SidebarFolderRename**: the arrow key steps through the tree and the rename warnings.
- **TranscriberSparkline, TranscriberDonutChart**: new chart components with pure logic enums.
- **TranscriberChartCursor, TranscriberChartTooltipLayout**: one active position for pointer and arrow keys, and tooltips that stay inside their card by their own width.

### Data Flow
The stats refresh reads totals, builds achievements, updates the ledger and saves it to the config. A new highest tier after the first scan sets `appState.achievementCelebration` once per launch, and the dashboard shows the card. The Insights view reads `appState.achievements` for its gallery and binds `achievementDetail` for the detail sheet.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| Contribution milestone prompt | Words and meetings milestones with own alert | replace | `AchievementTests.oneCelebrationPerUnlock` |
| Insights overview | Neutral charts and header range control | update | `InsightsBklitChartTests` and renders 21 to 21p |
| Sidebar | Recording timer on the Meetings row | update | `SidebarShortcutTests.captureControlState` and `startMeetingIsPinned` |
| Meeting moves | Toast without a way back | replace | `FolderSectionsTests` and renders 23i to 23o |
| Zoomed text | Scaled lengths scaled again inside font sizes | fix and ratchet | `DesignSystemConventionTests.insightsScalesOnce` and 150 percent renders |
| Chart tokens | Neutral sequential ramp | update | `DesignTokenExportTests`, `TranscriberTokenTierTests` |

Required inventories:
- Same-class producers: every caller of the old `ContributionMilestonePolicy` and `contributionMilestonePrompt`.
- Consumers: every page that shows the sidebar, every chart reading `chartSequential` roles.
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns setup, implementation, verification and closure evidence.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Tier math, silent backfill, one celebration, ledger persistence | Swift Testing `AchievementTests` |
| Unit | Palette, sparkline trends, quiet notice, donut highlight | Swift Testing `InsightsBklitChartTests` |
| Unit | Capture state, folder choice, folded parent | Swift Testing `SidebarShortcutTests` |
| Existing regression | Full filtered gate twice | `gate.sh` |
| Unit | Folder order, drag hint, Move picker, next selection, Undo in a store | Swift Testing `FolderSectionsTests` |
| Visual | Sidebar, Insights, achievement and component renders | `ScreenshotReferenceRenderTests`, `check_set.py`, `check_readme_images.py` |
| Manual | MUE-146 achievements in the installed app | Manual testing playbook, operator only |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Shared heavy build slot | External | Queued when busy | Build, gates and renders wait |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: A gate fails after three fix attempts on the same symptom, or the celebration fires more than once.
- **Procedure**: Revert the lane commits on branch `w125`. The ledger key in the config is ignored by older builds.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification ──► Closure
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | None | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Closure |
| Closure | Verification | None |
<!-- /ANCHOR:phase-deps -->
