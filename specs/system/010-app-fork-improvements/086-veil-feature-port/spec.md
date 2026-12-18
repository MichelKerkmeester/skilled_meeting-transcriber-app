---
title: "Feature Specification: Phase 86: veil-feature-port"
description: "Research how to port every Veil feature and its UI/UX into Skilled Transcriber, aligned with our design system, codebase and DESIGN.md, ending in a phased port plan."
trigger_phrases:
  - "veil feature port"
  - "phase 86 veil feature port"
  - "port veil into skilled transcriber"
importance_tier: "normal"
contextType: "research"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 86: veil-feature-port

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1, an operator request of 2026-12-17 |
| **Status** | Done: closed on 2026-12-18 in the r086 lane, the port phases 097 to 106 open for build, runtime checks deferred to the operator |
| **Created** | 2026-12-17 |
| **Branch** | `main` of the fork, no feature branch |
| **Parent Spec** | ../spec.md |
| **Phase** | 86 |
| **Predecessor** | 085-gate-test-diet |
| **Successor** | 097-veil-port-foundation |
| **Handoff Criteria** | Met on 2026-12-18: `research/research.md` holds the Veil feature inventory, the gap table, the design mapping, the conflicts and the phased port plan with file:line evidence from both trees, and the ten child packets 097 to 106 are scaffolded and registered in the parent. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Operator request, 2026-12-17, verbatim: "I want to 1:1 port all it's features and ui/ux into our app but aligned with our design system, codebase, design.md, etc". The operator's colleague owns Veil and gave complete permission to port anything from it. Packet 064 copied only Veil's meeting-now overlay, from the public site, before the source was available.

### Purpose
Map every Veil feature and its UI/UX onto Skilled Transcriber with file:line evidence from both trees, name the gaps and conflicts, and plan the port as ordered child packets.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
Veil source tree (read-only, external to this clone): 123 Swift files, 41742 lines under Sources/Veil.
Veil root holds no LICENSE file (ls of the tree root, 2026-12-18).
Veil only dependency: Sparkle 2.6.0, pinned 2.10.1 in Package.resolved, macOS 14 target.
Our app source: 472 files under app/muesli-native/sources/muesli-native-app, 423 test files under app/muesli-native/tests/muesli-tests.
Our design system: one Dark appearance, 44 components in app/design-system/components.json.
Verified absent in our tree by rg on 2026-12-18: WidgetKit, CoreBluetooth, Metal, MSAL, Spotify.
Sparkle present but disabled: empty SUFeedURL at app/feature-catalog/app-shell/updates.md:24.
Research output: research/research.md, 236 lines, five questions answered with file:line citations from both trees.
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

<!-- DR-SEED:SCOPE -->
### In Scope
- Read-only research over the Veil source at `../../context/repositories/veil-main` and our app under `app/`, `references/` and the feature catalog.
- The synthesis at `research/research.md`: feature inventory, gap table, design mapping, conflicts and the phased port plan.

### Out of Scope
- App code, patches, commits and pushes. Veil source stays read-only.
- Settling the operator's product decisions. The research names them with a recommendation.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

<!-- DR-SEED:REQUIREMENTS -->
### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | Inventory every Veil feature, screen, window, overlay, menu, setting, shortcut, integration, permission, onboarding step and state | Each row cites its Veil source file |
| REQ-002 | Describe Veil's UI/UX and map it onto our tokens and components | Each mapping names our token or component, or the new one needed |
| REQ-003 | Classify each feature as present, partial or missing in our app with its architecture mapping | The gap table cites our source files |
| REQ-004 | Name the conflicts and decisions: 064 overlap, design conflicts, licence and attribution, dependencies | Each carries a recommendation |
| REQ-005 | Plan the port as ordered child packets | Each phase names scope, files, tests, screenshots and risks |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `research/research.md` answers the five research questions with file:line evidence from both trees.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Veil source copy in `specs/system/context/repositories/veil-main` | No evidence without it | Halt the loop when it is missing |
| Risk | Veil carries no LICENSE file at its root | Attribution unclear | The research records the owner's permission and proposes the notice |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- How should Skilled Transcriber port Veil 1:1 in features and UI/UX while staying aligned with our design system, codebase and DESIGN.md? Answered at research level in `research/research.md`. The six product decisions and three runtime checks it leaves open are the operator's, listed in its section 6.

### Research Context
The research closed on 2026-12-18 in the r086 lane. `research/research.md` is the canonical source of findings, with file:line evidence read from both trees. The iteration files an earlier generated block cited never existed in this clone, so that block is replaced by this record and the findings were re-derived from both trees rather than trusted.

- **Gaps (Q3).** The meeting-now overlay, EventKit calendar read, onboarding, shortcuts and permissions exist. Calendar write, Microsoft Graph, multi-account, the summonable full-screen menu, the swipe gesture, themes, widgets, an MCP server, live performance diagnostics and an update surface are missing or partial.
- **Conflicts (Q4).** A cross-app panel reverses 064's recorded "Inside Muesli window" choice. Glass, card shadows, multiple accents and light themes collide with DESIGN.md and are admitted only inside overlay artwork. Veil has no licence file, so the owner's permission plus a provenance line per ported file is the basis. Sparkle and EventKit are already present, Graph, Metal and CoreBluetooth are new.
- **Plan (Q5).** Ten child packets, `097-veil-port-foundation` to `106-bluetooth-audio-widget`, scaffolded and registered in the parent on 2026-12-18, foundation first, the cross-app panel (phase 8) droppable behind an operator decision.
- **Still open.** Operator decisions on the cross-app panel, bundled fonts, MCP shape, widgets, the Sparkle feed and light themes. Three runtime checks (shipping updater, swipe behind the Accessibility grant, Bluetooth on real hardware). The build of phases 097 to 106 is open.
<!-- /ANCHOR:questions -->
