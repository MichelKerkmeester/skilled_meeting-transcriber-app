---
title: "Implementation Plan: Phase 099: veil-port-theme-engine"
description: "Add a theme model with tiers that resolves through our role map, an Appearance page, a .veiltheme codec with round-trip tests, and per-theme flags that keep chrome on our tokens."
trigger_phrases:
  - "veil port theme engine plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 099: veil-port-theme-engine

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 5.9, SwiftUI, AppKit |
| **Storage** | Theme files under the app support directory, the active theme name in UserDefaults |
| **Testing** | Swift Testing via `swift test` and the fork gate |

### Overview
This phase ports Veil's theme engine onto our tokens. The theme model keeps Veil's three tiers at `Veil/Sources/Veil/Theme.swift:5` but resolves every colour through the role map. The codec reads and writes .veiltheme files on the shape at `Veil/Sources/Veil/ThemeSharing.swift:8-363`. The Appearance page lists themes with thumbnails. Per-theme flags keep chrome on our roles while overlay artwork may take theme colours. Light themes stay out unless the operator amends the dark-only decision.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [ ] All acceptance criteria met
- [ ] The focused suites pass and the full gate runs twice at normal priority, ending `gate exit=0`
- [ ] `fork.sh build` ends with `ok`
- [ ] Docs updated (spec/plan/tasks and `implementation-summary.md`) and `validate.sh --strict` prints `RESULT: PASSED`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
A foreign theme format resolved through our role map, with conformance as a test

### Key Components
- **Theme model**: `S/overlay-theme.swift`, new, tiers on `Veil/Sources/Veil/Theme.swift:5-69`.
- **Codec**: `S/overlay-theme-codec.swift`, new, on `Veil/Sources/Veil/ThemeSharing.swift:8-363`.
- **Appearance page**: `S/appearance-view.swift`, new, on `Veil/Sources/Veil/AppearanceView.swift:9-972`.
- **Role resolutions**: `D/styles/mapping.md`, extended beside the role map at lines 33-54.
- **Conformance tests**: `T/overlay-theme-conformance-tests.swift`, new. Every theme colour resolves through a role.

### Data Flow
A theme name resolves to a theme model. Every colour ask goes through the role map. The codec reads and writes .veiltheme files. Chrome views read our roles only, overlay artwork may read theme colours behind the per-theme flag.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Codec round-trip tests, token conformance tests, then the full gate twice at normal priority. Appearance page and overlay renders re-taken per theme. No tests were run for this planning packet.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- 097-veil-port-foundation tokens and provenance
- The operator decisions on bundled fonts and light themes, recorded in `R` section 6
- D3 of `goal.md`: any new suite gets its filter in `scripts/fork.sh`
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: a theme that breaks conformance or a chrome view that takes a theme colour. Revert the packet commit. Themes are additive, so removal is clean.
<!-- /ANCHOR:rollback -->

---
