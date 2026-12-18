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
| **Status** | Research in progress: deep-research loop, 10 iterations |
| **Created** | 2026-12-17 |
| **Branch** | `main` of the fork, no feature branch |
| **Parent Spec** | ../spec.md |
| **Phase** | 86 |
| **Predecessor** | 085-gate-test-diet |
| **Successor** | None |
| **Handoff Criteria** | `research/research.md` holds the Veil feature inventory, the gap table, the design mapping and a phased port plan that `/speckit:plan` can split into child packets. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Operator request, 2026-12-17, verbatim: "I want to 1:1 port all it's features and ui/ux into our app but aligned with our design system, codebase, design.md, etc". The operator's colleague owns Veil and gave complete permission to port anything from it. Packet 064 copied only Veil's meeting-now overlay, from the public site, before the source was available.

### Purpose
Map every Veil feature and its UI/UX onto Skilled Transcriber with file:line evidence from both trees, name the gaps and conflicts, and plan the port as ordered child packets.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

<!-- DR-SEED:SCOPE -->
### In Scope
- Read-only research over the Veil source at `../../context/repositories/veil-main` and our app under `app/`, `references/` and the feature catalog.
- The synthesis at `research/research.md`: feature inventory, gap table, design mapping, conflicts and the phased port plan.

### Out of Scope
- App code, patches, commits and pushes. Veil source stays read-only.
- Settling the operator's product decisions; the research names them with a recommendation.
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

- How should Skilled Transcriber port Veil 1:1 in features and UI/UX while staying aligned with our design system, codebase and DESIGN.md?

### Research Context
A deep-research loop is active for this topic. `research/research.md` remains the canonical source of findings.

<!-- BEGIN GENERATED: deep-research/spec-findings -->
**Research complete (2026-12-17), 10 of 10 iterations, stop reason maxIterationsReached.** Source of truth: `research/research.md`. All five questions are answered at research level, every finding is static analysis (weak tier).

- **Gaps (Q3).** The meeting-now overlay, EventKit calendar read, onboarding, shortcuts and permissions exist; calendar write, Microsoft Graph, multi-account, the summonable full-screen menu, the swipe gesture, themes, widgets, an MCP server, live performance diagnostics and an update surface are missing or partial.
- **Conflicts (Q4).** A cross-app panel reverses 064's recorded "Inside Muesli window" choice; glass, card shadows, multiple accents and light themes collide with DESIGN.md and are admitted only inside overlay artwork; Veil has no licence file, so the owner's permission plus a provenance line per ported file is the basis; Sparkle and EventKit are already present, Graph, Metal and CoreBluetooth are new.
- **Plan (Q5).** Ten child packets, `097-veil-port-foundation` to `106-bluetooth-audio-widget`, foundation first, the cross-app panel (phase 8) droppable behind an operator decision.
- **Still open.** Operator decisions on the cross-app panel, bundled fonts, MCP shape and widgets; two runtime checks (shipping updater, swipe behind the Accessibility grant); `/speckit:plan` must write the child folders and parent registration rows.
<!-- END GENERATED: deep-research/spec-findings -->
<!-- /ANCHOR:questions -->
