---
title: "Feature Specification: Phase 4: Organisms"
description: "The card modifier is used once while 18 views in the main-window set paint their own rounded surfaces and six custom card structs exist; the player has its own button style. This phase makes the action bar, action panel, player controls, list screen shell and cards one source each."
trigger_phrases:
  - "Skilled Transcriber organism components"
  - "Skilled Transcriber action panel player cards"
importance_tier: "normal"
contextType: "planning"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 4: Organisms

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the c061 lane, operator review of the snapped card radii deferred to the operator |
| **Created** | 2026-12-13 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 4 of 6 |
| **Predecessor** | 003-molecules |
| **Successor** | 005-catalog |
| **Handoff Criteria** | All P0 requirements pass and the screenshot render diff is empty or operator-approved |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 4** of the Skilled Transcriber component library and design system setup specification. The audit, background research and full proposal are in `../research.md`.

**Scope Boundary**: Organisms and the list screen template. Catalog and enforcement follow in phases 005 and 006.

**Dependencies**:
- 003-molecules complete

**Deliverables**:
- `TranscriberCard` with raised and inset styles, replacing `transcriberCard` and the hand-built cards
- `TranscriberActionBar` and `TranscriberActionPanel` in their own files
- `TranscriberPlayerControls` replacing `MeetingPlayButtonStyle`
- `TranscriberListScreen` shell (search bar, list, action bar)
- Doc pages per organism

**Acceptance criteria**:
1. `TranscriberCard` is the only card chrome in the main-window set, and the raised-fill plus `strokeBorder` recipe reports zero sites.
2. The action bar and action panel each come from one source, and `ActivityActionPanelOverlay` is gone or is a thin use of the panel API.
3. `TranscriberPlayerControls` replaces `MeetingPlayButtonStyle`.
4. At least the meetings, dictations and people screens use the list screen shell.
5. Each organism has a gallery and a doc page.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
`transcriberCard(inset:)` has one call site (`about-view.swift:206`) while 18 views in the main-window set paint a raised fill in a rounded rectangle themselves, at radii of 10, 12, 14 and 16, and six custom card or tile structs exist. The player uses a private `MeetingPlayButtonStyle`, and one screen wraps the action panel in its own overlay.

### Purpose
Cards, the action bar, the action panel, the player controls and the list screen shell each come from one component, and every hand-built copy is moved onto it.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
Run from `transcriber-app/native/sources/native-app` at HEAD `dd126b6` on 2026-12-13, unless the command names a repo-relative path.
```text
$ grep -n "\.transcriberCard(" *.swift | grep -v "func transcriberCard"
about-view.swift:206:        .transcriberCard(inset: TranscriberTheme.spacing20)
$ grep -nE "struct (StatCard|InsightsStatTile|TodayCardView|DictationFormattingSetupCard|IPhoneBridgeCard|WordCloudPanel)\b" *.swift | wc -l
       6
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Create `TranscriberCard` and move the 20 hand-built cards and six card structs onto it, snapping radii per the operator's decision.
- Split the action bar and action panel into their own files and fold `ActivityActionPanelOverlay` into the panel API.
- Build player controls on the atom button styles and remove `MeetingPlayButtonStyle`.
- Extract the list screen shell that meetings, dictations, people and models share.

### Out of Scope
- Insights charts' inner geometry - chart internals may keep named local constants
- The exported share card - exempt surface

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `transcriber-app/native/sources/native-app/control-styles.swift` | Modify | `transcriberCard` forwards to `TranscriberCard` until its last caller moves |
| `transcriber-app/native/sources/native-app/insights-view.swift` | Modify | Cards onto `TranscriberCard` |
| `transcriber-app/native/sources/native-app/meeting-chat-view.swift` | Modify | Hand-built card onto `TranscriberCard` |
| `transcriber-app/native/sources/native-app/meeting-recording-player-view.swift` | Modify | Player controls |
| `transcriber-app/native/sources/native-app/stats-header-view.swift` | Modify | Stat cards onto `TranscriberCard` |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | One card | The card look-alike rule (raised fill plus `strokeBorder` in a large rounded rectangle) reports zero main-window sites |
| REQ-002 | One player control set | `rg -n MeetingPlayButtonStyle transcriber-app/native/sources/native-app` prints nothing |
| REQ-003 | Action bar and panel from one source | No screen wraps or re-implements the panel; `ActivityActionPanelOverlay` is gone or is a thin use of the panel API |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-004 | List screen shell | At least the meetings, dictations and people screens use `TranscriberListScreen` |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: Card radius literals in main-window views reach zero.
- **SC-002**: Screenshot diff reviewed and approved.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Operator decision on off-scale radii | Cards cannot unify without it | Decision 4 in research.md section 7 |
| Risk | Snapping 14 pt card radii to 16 changes Insights visibly | Low | Snap per screen and show the before and after pictures to the operator |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- Snap Insights' 14 pt cards to 16 or add a `cornerCard` token?
<!-- /ANCHOR:questions -->

---
