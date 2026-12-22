---
title: "Feature Specification: Phase 2: Atoms"
description: "Buttons, toggles, fields, key caps, badges, avatars and dividers exist partly as shared styles and partly as hand-drawn copies: 76 plain-style buttons, 4 private button or toggle styles, an unlanded switch style and a badge clone. This phase makes each atom one style or view with variant and size enums."
trigger_phrases:
  - "Skilled Transcriber atom components"
  - "Skilled Transcriber button toggle field styles"
importance_tier: "normal"
contextType: "planning"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 2: Atoms

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the c061 lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-13 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 2 of 6 |
| **Predecessor** | 001-token-tiers |
| **Successor** | 003-molecules |
| **Handoff Criteria** | All P0 requirements pass and the screenshot render diff is empty or operator-approved |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 2** of the Skilled Transcriber component library and design system setup specification. The audit, background research and full proposal are in `../research.md`.

**Scope Boundary**: Atoms and their direct look-alikes. Rows, headers, notices and cards wait for phases 003 and 004.

**Dependencies**:
- 001-token-tiers complete
- Operator decision on landing `TranscriberSwitchStyle` (open question 6)

**Deliverables**:
- `TranscriberButtonStyle` with a `Size` enum and `ButtonRole` mapping
- `TranscriberIconButtonStyle` plus `TranscriberIconLabelStyle`
- `TranscriberSwitchStyle` landed and reconciled with `toggleAccent`
- Field style covering `TextField` and `TextEditor`
- `TranscriberKeyCap`, `TranscriberBadge`, `TranscriberAvatar`, `TranscriberDivider` on component tokens
- One doc page per atom in `transcriber-app/design-system/components/`

**Acceptance criteria**:
1. Every atom is a SwiftUI style protocol or a small view with `Kind` and `Size` enums where it has more than one look.
2. No private `ButtonStyle` or `ToggleStyle` remains outside `design-system/`.
3. The `.buttonStyle(.plain)` ratchet falls from 76 and every remaining site is allowlisted with a reason.
4. `TranscriberSwitchStyle` is landed and its on track reads `TranscriberTheme.toggleAccent`.
5. Each atom has a gallery in the render sheet and a page in `design-system/components/`.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Only 165 button sites name a Skilled Transcriber style, 76 use `.buttonStyle(.plain)` and draw their own chrome, and three private button styles plus a private toggle style live in screen files. There is no icon-button style, the switch style sits unlanded in the recovery tree with a stale track color, three in-window text fields skip the field style, and `ModelsStatusChip` repeats the badge recipe. 60 raw `Divider()` calls sit beside a `SettingsDivider` used only in Settings.

### Purpose
Every atom is one SwiftUI style or small view with `Kind` and `Size` enums, a gallery and a doc page, and its look-alikes are moved onto it.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
Run from `transcriber-app/native/sources/native-app` at HEAD `dd126b6` on 2026-12-13, unless the command names a repo-relative path.
```text
$ grep -n "\.buttonStyle(\.plain)" *.swift | wc -l
      76
$ grep -nE "struct [A-Za-z]+: (ButtonStyle|ToggleStyle)" *.swift | grep -v transcriber-control-styles
meeting-recording-player-view.swift:691:struct MeetingPlayButtonStyle: ButtonStyle {
sidebar-view.swift:1071:private struct SidebarRowButtonStyle: ButtonStyle {
sidebar-view.swift:1083:private struct SidebarHeaderButtonStyle: ButtonStyle {
stats-header-view.swift:119:private struct InsightsStatButtonStyle: ButtonStyle {
timeline-view.swift:861:struct TimelineStatlineSwitchStyle: ToggleStyle {
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Add a `Size` enum and `ButtonRole` mapping to `TranscriberButtonStyle` and split it into its own file.
- Create an icon-button style and label style and move icon-only `.plain` buttons onto them.
- Land `TranscriberSwitchStyle`, fix its track color comment and value against `TranscriberTheme.toggleAccent`, and replace `TimelineStatlineSwitchStyle` with its compact size.
- Move the private sidebar, insights and player button styles onto Skilled Transcriber kinds or new variants.
- Move `ModelsStatusChip`, raw in-window fields and raw `Divider()` calls onto the shared atoms.

### Out of Scope
- Composite parts such as rows and headers - phase 003
- Visual redesign of any atom - the Raycast Style Reference stays the look

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `transcriber-app/native/sources/native-app/control-styles.swift` | Split | Button, field, badge styles to one file each |
| `transcriber-app/native/sources/native-app/design-system/atoms/switch-style.swift` | Create | Landed switch style |
| `transcriber-app/native/sources/native-app/design-system/atoms/icon-button.swift` | Create | Icon button and label style |
| `transcriber-app/native/sources/native-app/sidebar-view.swift` | Modify | Drop private button styles |
| `transcriber-app/native/sources/native-app/models-list-layout.swift` | Modify | Status chip onto `TranscriberBadge` |
| `transcriber-app/design-system/components/` | Create | Atom doc pages |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | No private button or toggle styles outside the design-system folder | `rg -n ': (Primitive)?ButtonStyle|: ToggleStyle' transcriber-app/native/sources/native-app` lists only design-system files |
| REQ-002 | Every atom has `Kind` or `Size` enums where it has more than one look, a gallery and a doc page | Render sheet and `ls transcriber-app/design-system/components/` list each atom |
| REQ-003 | Plain-style buttons fall | The ratchet count for `.buttonStyle(.plain)` drops from 76 and every remaining site is on the allowlist with a reason |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-004 | Switch reconciled | `TranscriberSwitchStyle`'s on track reads `TranscriberTheme.toggleAccent` and its doc comment names Ash, not Success Green |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: Zero private style declarations outside the design-system folder.
- **SC-002**: Screenshot diff shows only changes the operator approved.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Recovery tree copy of `TranscriberSwitchStyle` | Without it the switch is written fresh | The file is 136 lines and has 4 call sites to compare against |
| Risk | An icon button loses its hit target or focus ring when moved | Med | The style fixes a minimum target per size; check keyboard focus on each moved screen |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- Keep `.checkbox` native or style it? Recommendation: keep native.
<!-- /ANCHOR:questions -->

---
