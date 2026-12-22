---
title: "Feature Specification: Skilled Transcriber component library and design system setup"
description: "Turn the app's scattered buttons, fields, pills, cards and rows into one tiered SwiftUI component library with a living catalog and convention tests, so a shared look is edited in one place and one-off look-alikes stop appearing."
trigger_phrases:
  - "Skilled Transcriber component library"
  - "Skilled Transcriber design system setup"
  - "swiftui component catalog"
  - "design token tiers Skilled Transcriber"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/061-component-library"
    last_updated_at: "2026-12-19T08:00:00Z"
    last_updated_by: "worker"
    recent_action: "Closed phase 006 and the component-library packet in the z061 lane"
    next_safe_action: "Operator runs the manual and VoiceOver checks in the running app"
    blockers: []
    key_files:
      - "research.md"
      - "scratch/proposal.html"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "template-session"
      parent_session_id: null
    completion_pct: 100
    open_questions:
      - "Operator confirmation of the SwiftPM app-target default"
    answered_questions:
      - "Folder layout: design-system subfolder in the app target"
      - "Catalog: render sheet plus debug Components screen"
      - "Enforcement: keep the ratchet for all rules, because a zero row already fails on any new literal"
      - "Off-scale values: add few roles, snap the rest"
      - "Exempt surfaces: default research recommendation, keep the notch, floating panels and share card outside the component layer"
      - "Switch and notices: default research recommendation, one TranscriberNotice model and the shared switch atom"
---
<!-- SPECKIT_TEMPLATE_SOURCE: phase-parent-spec | v2.3 -->

<!-- SPECKIT_LEVEL: 2 -->

# Feature Specification: Skilled Transcriber component library and design system setup

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-19 in the z061 lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-13 |
| **Branch** | `main` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | system/010-app-fork-improvements |
| **Predecessor** | 060-changelog-tracking |
| **Successor** | None |
| **Handoff Criteria** | All six children validate, the convention suite holds the ratchet baseline at or below its starting counts, and the component render sheet shows every component and state |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The Skilled Transcriber fork already has a token file (`theme.swift`) and a shared style layer (`control-styles.swift`, `list-components.swift`, `search-bar.swift` and a few more), but most screens draw around it. An audit of the 70 main-window screen and layout files (91 files declare a View or ViewModifier; the theme, shared style files and exempt surfaces are removed) found 1,299 raw layout and type literals: 415 fixed font sizes, 75 corner-radius literals, 335 padding literals, 444 stack-spacing literals and 30 raw color expressions. The 16 distinct font sizes stand against 9 named sizes; 12 distinct radii against 4 tokens. 58 hand-drawn `.buttonStyle(.plain)` buttons remain in those files (76 app-wide), with 3 private button styles and 1 private toggle style. The shared card modifier has exactly one call site while 18 views in the same set paint their own rounded surface (28 app-wide). Changing how a badge or a card looks today means finding every look-alike by hand, and new screens keep adding more. The full counts, method and file:line offenders are in `research.md` section 2.

### Purpose
Give the app one tiered component library (tokens, atoms, molecules, organisms) that every screen consumes, a catalog that renders every component in every state, and convention tests that stop raw values and look-alikes from coming back.

> **Phase-parent note:** This spec.md and `research.md` are the authored documents at the parent level. Planning, tasks and decisions for each phase live in the child folders listed in the Phase Documentation Map below.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Split `TranscriberTheme` into three token tiers (primitive palette, semantic roles, component tokens) without changing a rendered pixel.
- Rebuild every reusable control as a SwiftUI style protocol or a small view with variant and size enums: buttons, icon buttons, toggles, fields, key caps, badges and pills, avatars, dividers.
- Consolidate molecules and organisms: list rows, section and pane headers, search bar, scope chip, menus, notices and toasts, empty states, action bar, action panel, player controls and cards.
- Extend the screenshot reference render suite into a full component render sheet (every variant, size and state), shown on the existing contact sheet.
- Add a design-system convention suite with a ratchet baseline that fails on any new raw color, font size, radius or spacing literal and on known look-alike shapes.
- Write one documentation page per component under `transcriber-app/design-system/components/`.
- Migrate screens tier by tier, worst offenders first, with a screenshot diff proving each step.

### Out of Scope
- A visual redesign. The Raycast Style Reference in `transcriber-app/design-system/styles/raycast/DESIGN.md` stays the look; this packet changes structure, not style, except where an off-scale value is snapped with operator approval.
- Light mode or theming. The app is dark only.
- Surfaces the convention suite exempts today (notch, floating panels, permission guides, Time Turner, the exported share card) unless the operator brings them in.
- A token build pipeline (Style Dictionary or DTCG JSON code generation). `research.md` section 5 explains why.

### Files to Change

| File Path | Change Type | Phase | Description |
|-----------|-------------|-------|-------------|
| `transcriber-app/native/sources/native-app/theme.swift` | Modify | 001-token-tiers | Separate primitive palette from semantic roles; add missing component tokens |
| `transcriber-app/native/sources/native-app/control-styles.swift` | Modify/Split | 002-atoms | Button, field and badge styles move into one file per component |
| `transcriber-app/native/sources/native-app/list-components.swift` | Modify/Split | 003-molecules, 004-organisms | Rows, headers, action bar and action panel split per component |
| `transcriber-app/native/sources/native-app/*-view.swift` | Modify | 002 to 006 | Screens consume shared components instead of look-alikes |
| `transcriber-app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift` | Modify | 005-catalog | Component render sheet with forced interaction states |
| `transcriber-app/native/tests/transcriber-tests/design-system-convention-tests.swift` | Create | 006-enforcement-and-migration | Raw-value and look-alike rules with a ratchet baseline |
| `transcriber-app/design-system/components/*.md` | Create | 002 to 005 | One page per component |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:phase-map -->
## PHASE DOCUMENTATION MAP

> This spec uses phased decomposition. Each phase is an independently executable child spec folder. All implementation details (plan, tasks, decisions, continuity) live inside the phase children.

| Phase | Folder | Focus | Status |
|-------|--------|-------|--------|
| 1 | 001-token-tiers/ | Primitive, semantic and component token tiers over `TranscriberTheme`, the ratchet baseline captured, folder layout decided | Complete |
| 2 | 002-atoms/ | Buttons and icon buttons, toggles (land `TranscriberSwitchStyle`), fields, key caps, badges and pills, avatars, dividers | Done |
| 3 | 003-molecules/ | List rows, section and pane headers, search bar, scope chip, menus and pickers, notices and toasts, empty states, settings rows | Done |
| 4 | 004-organisms/ | Action bar, action panel, player, list screen shell, cards and card groups | Done |
| 5 | 005-catalog/ | Component render sheet with forced states, contact sheet section, optional debug Components screen | Done |
| 6 | 006-enforcement-and-migration/ | Design-system convention suite, ratchet to zero on the main window, remaining screen sweep | Done |

### Phase Transition Rules

- Each phase MUST pass `validate.sh --strict` independently before the next phase begins.
- Each phase that touches app code re-renders the screenshot reference set and shows no unintended pixel change.
- Parent spec tracks aggregate progress via this map.
- Phase 006's convention suite may start early: its ratchet baseline is captured in phase 001 and only ever goes down.

### Phase Handoff Criteria

| From | To | Criteria | Verification |
|------|-----|----------|--------------|
| 001-token-tiers | 002-atoms | Token tiers in place, no rendered change, baseline counts recorded | Screenshot render diff is empty; baseline TSV committed beside the suite |
| 002-atoms | 003-molecules | Every atom is a style or view with variant and size enums, has a gallery and a doc page | Render sheet lists each atom; `ls transcriber-app/design-system/components/` shows each page |
| 003-molecules | 004-organisms | Look-alike rows, headers, badges and notices replaced by the shared molecules | Ratchet counts for those rules fall; render diff reviewed |
| 004-organisms | 005-catalog | Action bar, panel, player and cards consumed from one source each | `.transcriberCard` (or its successor) call sites cover every card look-alike named in research.md |
| 005-catalog | 006-enforcement-and-migration | Render sheet covers every component and state | Catalog completeness test passes |
<!-- /ANCHOR:phase-map -->

---

<!-- ANCHOR:questions -->
## 4. OPEN QUESTIONS

These are the operator's to decide; `research.md` section 7 and `scratch/proposal.html` give the options and a recommendation for each.

- Folder layout: a `design-system/` subfolder inside the app target (the convention suites must then read folders recursively), flat files with a tier prefix, or a separate SwiftPM target?
- Catalog: the render sheet only, or also an in-app Components screen in debug builds?
- Enforcement: answered 2026-12-19 in `006-enforcement-and-migration/decision-record.md` Q002. Keep the ratchet for all rules. A zero row in the baseline already fails on any new literal, so no separate hard-fail switch is added.
- Off-scale values (radius 10, 12, 14; text 15 pt; padding 10): snap them to the scale, which changes pixels, or add tokens for them?
- Exempt surfaces: keep the notch, floating panels and share card outside the component layer, or bring them onto component tokens at fixed metrics?
- Land `TranscriberSwitchStyle` from the recovery tree as the switch atom? Its doc comment says the on track is Success Green while `toggleAccent` is now Ash, so it must be reconciled first.
<!-- /ANCHOR:questions -->

---

## RELATED DOCUMENTS

- **Research and proposal**: `research.md` (audit, background research, proposal, comparison)
- **Readable summary**: `scratch/proposal.html`
- **Phase children**: sub-folders `[0-9][0-9][0-9]-*/` hold each phase's spec.md, plan.md and tasks.md
- **Parent Spec**: `../spec.md`
- **Graph Metadata**: `graph-metadata.json` for the `derived.last_active_child_id` pointer

## Operator decisions (2026-12-13)



Answers given through the ask tool:



- Folder layout: "Design-system subfolder (Recommended)".

- Catalog: "Render sheet + debug screen (Recommended)".

- Enforcement: "Ratchet baseline (Recommended)".

- Off-scale values: "Add few roles, snap rest (Recommended)".



Still open: the exempt surfaces (notch, floating panels, share card) and the switch and notice consolidation. Both default to the research recommendation unless the operator says otherwise.
