---
title: "Feature Specification: Phase 099: veil-port-theme-engine"
description: "Veil's theme engine ported onto our tokens: theme tiers, an Appearance page, .veiltheme import and export, and per-theme flags that keep the app chrome on our design system roles."
trigger_phrases:
  - "veil port theme engine"
  - "phase 099 veil port theme engine"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 099: veil-port-theme-engine

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1, port phase 3 of the 086 Veil research |
| **Status** | Done: closed on 2026-12-19 in the veil lane, the written licence grant from the Veil owner before any push and manual checks in the running app deferred to the operator |
| **Created** | 2026-12-18 |
| **Branch** | `veil` in the lane clone, no push |
| **Parent Spec** | ../spec.md |
| **Phase** | 099 |
| **Predecessor** | 098-veil-port-calendar-accounts |
| **Successor** | 100-veil-port-overlay-artwork |
| **Handoff Criteria** | The phase builds on its own lane, the focused suites and two full gate runs pass at normal priority, `fork.sh build` prints `ok` and `validate.sh --strict` on this packet prints `RESULT: PASSED`. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 099** of the app fork improvements specification, port phase 3 of the Veil port planned in `../086-veil-feature-port/research/research.md` section Q5.

**Scope Boundary**: the theme model, the codec, the Appearance page and the token conformance tests. Light themes stay out and the overlay placement decided in 064 does not change.

**Dependencies**:
- 097-veil-port-foundation tokens and provenance
- The operator decisions on bundled fonts and light themes, recorded in `R` section 6
- D3 of `goal.md`: any new suite gets its filter in `scripts/fork.sh`

**Deliverables**:
- A theme model with the three tiers, resolving every colour through our role map
- An Appearance page listing themes with thumbnails
- `.veiltheme` import and export with a codec round-trip test
- Per-theme flags that keep app chrome on our tokens while overlay artwork may use theme colours
- Bundled fonts only where a ported theme uses them, each beside its OFL text
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Our app has one dark appearance. Veil has designed, minimal and custom theme tiers, fourteen layouts, animated background kinds and a .veiltheme file format with import and export. Porting the engine means every theme colour resolves through our role map, so a theme can restyle overlay artwork without dragging light chrome into a dark-only app.

### Purpose
Give the port phases a theme engine that speaks Veil's format but resolves every colour through our design system roles.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
Our appearance today: one Dark appearance, role map at app/design-system/styles/mapping.md:33-54, Inter only at app/native/sources/native-app/app-fonts.swift:13.
Veil theme tiers: designed, minimal, custom at Veil/Sources/Veil/Theme.swift:5.
Veil layouts: fourteen at Veil/Sources/Veil/Theme.swift:25-69.
Veil theme file: CustomTheme, ThemeLibrary, ThemeFile at Veil/Sources/Veil/ThemeSharing.swift:8-363.
Veil bundled fonts: 6 OFL families under Veil/Sources/Veil/Resources/Fonts/.
No theme engine code exists under app/native/sources beyond the single dark theme (rg verified 2026-12-18).
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
1. A theme model with the three tiers, resolving every colour through our role map
2. An Appearance page listing themes with thumbnails
3. `.veiltheme` import and export with a codec round-trip test
4. Per-theme flags that keep app chrome on our tokens while overlay artwork may use theme colours
5. Bundled fonts only where a ported theme uses them, each beside its OFL text

### Out of Scope
- Light themes. The dark-only decision stands unless the operator amends it
- The fourteen layouts themselves. Phase 100 owns artwork
- Any change to the meeting-now overlay placement decided in 064

### Files to Change

Path note: `S` is `app/native/sources/native-app/`, `C` is `app/native/sources/transcriber-cli/`, `T` is `app/native/tests/transcriber-tests/` and `D` is `app/design-system/`.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `S/overlay-theme.swift` | New | The theme model with tiers, on `Veil/Sources/Veil/Theme.swift:5-69` |
| `S/overlay-theme-codec.swift` | New | The .veiltheme codec, on `Veil/Sources/Veil/ThemeSharing.swift:8-363` |
| `S/appearance-view.swift` | New | The Appearance page, on `Veil/Sources/Veil/AppearanceView.swift:9-972` |
| `D/styles/mapping.md` | Modify | Theme role resolutions beside the role map |
| `T/overlay-theme-codec-tests.swift` | New | Round-trip and refusal tests |
| `T/overlay-theme-conformance-tests.swift` | New | Every theme resolves through our roles |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | A theme model with tiers resolves through our roles | Conformance tests pass for every built-in theme |
| REQ-002 | An Appearance page lists and applies themes | The page lists themes with thumbnails and applies one |
| REQ-003 | A .veiltheme codec imports and exports | A round-trip test passes and a bad file is refused with a reason |
| REQ-004 | Per-theme flags keep chrome on our tokens | Chrome views show no theme colour outside overlay artwork |
| REQ-005 | Bundled fonts sit beside their OFL texts | Every bundled font file has its licence text next to it |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The conformance tests and the codec round-trip test pass.
- **SC-002**: Chrome stays on our tokens under every theme, proven by the conformance tests.
- **SC-003**: The full gate runs twice at normal priority, `fork.sh build` prints `ok` and `validate.sh --strict` on this packet prints `RESULT: PASSED`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Light themes collide with the dark-only decision | A light chrome ships by accident | Keep light themes out by default, per `R` section 6 decision 6 |
| Risk | Theme colours bypass the role map | Drift from the design system | REQ-001 makes resolution through roles a test |
| Dependency | Phase 100 renders artwork through these themes | Artwork waits for the engine | Land 099 before 100 |
| Dependency | The foundation tokens from 097 | Themes resolve through the new token rows | Land 097 first |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- Bundled fonts: recommended only the faces a ported theme uses, with OFL texts (operator decision 2 in `R` section 6).
- Light themes: recommended out, unless the dark-only decision is amended (operator decision 6 in `R` section 6).
<!-- /ANCHOR:questions -->

---
