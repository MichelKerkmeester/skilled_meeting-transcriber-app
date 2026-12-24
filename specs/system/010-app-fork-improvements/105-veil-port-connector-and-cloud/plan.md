---
title: "Implementation Plan: Phase 105: veil-port-connector-and-cloud"
description: "Add a local stdio MCP server to the CLI target on Veil's tool shape, themes only with sample-data previews, and an optional sync flag that defaults off and never moves meeting content."
trigger_phrases:
  - "veil port connector and cloud plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 105: veil-port-connector-and-cloud

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 5.9, SwiftUI, AppKit, ArgumentParser |
| **Storage** | The overlay theme library and selection from 099 in UserDefaults, the sync flag `connectorThemeLibrarySync` off by default, no meeting content |
| **Testing** | Swift Testing via `swift test` and the fork gate |

### Overview
This phase ports Veil's connector as a local server in our CLI target, `transcriber-cli connector`. The stdio JSON-RPC server follows `Veil/Sources/Veil/VeilConnector.swift:5-102`, the eight theme tools follow its tool list at `VeilConnector.swift:115-188` and dispatch at `190-224`, and the theme store follows its handlers at `228-465` wired to the 099 overlay theme engine. Previews render invented sample data through `OverlayThemePreview`, on Veil's `ThemePreviewRenderer.swift:5-36` idea, never live calendar data. The sync gate follows the off-by-default shape at `Veil/Sources/Veil/CloudLibrary.swift:17-18` and ships no service or transport, so no network call is made. The operator direction of 2026-12-18 keeps the connector local only, themes only and with no cloud sync, and `R` section 6 records the recommendations.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [x] All acceptance criteria met
- [x] The focused suites pass and the full gate runs twice at normal priority, ending `gate exit=0`
- [x] `fork.sh build` ends with `ok`
- [x] Docs updated (spec/plan/tasks and `implementation-summary.md`) and `validate.sh --strict` prints `RESULT: PASSED`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
A local stdio server with sample-data previews and network access behind an off-by-default flag

### Key Components
- **Server**: `C/connector/server.swift`, new, on `Veil/Sources/Veil/VeilConnector.swift:5-102`, with `ConnectorServer` for the stdio JSON-RPC loop and `ConnectorCommand` for `transcriber-cli connector` with an optional `--defaults-suite` option. `C/cli.swift` registers the command and its `spec` entry.
- **Tools**: `C/connector/tools.swift`, new, on `Veil/Sources/Veil/VeilConnector.swift:106-224`, with `ConnectorTools`, the eight theme tool definitions, dispatch, refusals and the format guide.
- **Theme store**: `C/connector/theme-store.swift`, new, on `Veil/Sources/Veil/VeilConnector.swift:228-465`, wired to the 099 `OverlayThemeCatalog` and `OverlayThemeLibrary` through the app preferences suite `com.skilled.transcriber`.
- **Sync gate**: `ThemeLibrarySync` in `C/connector/theme-store.swift`, off by default with the key `connectorThemeLibrarySync`. It has no transport in the connector, reports `off` when disabled and `notConfigured` if turned on, and makes no network call.
- **Preview renderer**: `S/overlay-theme-preview.swift`, new, on `Veil/Sources/Veil/ThemePreviewRenderer.swift:5-36`, with `OverlayThemePreview` drawing the real overlay artwork and composition with an invented sample meeting at a fixed moment.
- **Public theme API**: `S/overlay-theme.swift` exposes `ThemeStyle`, `OverlayTheme`, `OverlayThemeCatalog` and `OverlayThemeLibrary` to the CLI target without changing behaviour.
- **Connector tests**: `T/connector-protocol-tests.swift` and `T/connector-tool-tests.swift`, new, registered in `scripts/fork.sh` `TEST_FILTERS`.
- **Docs and provenance**: `app/feature-catalog/app-shell/connector.md`, the root catalog section, `app/manual-testing-playbook/app-shell/connector.md` as MUE-283, the root playbook section and index, the `veil-connector` row in `app/fork/features.tsv`, `app/design-system/styles/veil-provenance.md`, the CLI README and the `Local Theme Connector` changelog section.

### Data Flow
The CLI target runs the server over stdio. A tool call dispatches to `ConnectorTools`, which reads and writes the theme store from 099 and answers JSON text and a preview image. Previews render the invented sample meeting only. `ThemeLibrarySync.syncIfEnabled` returns without touching a transport while the stored flag is off, its default, and the shipped connector has no transport or service to reach.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

JSON-RPC protocol tests, tool schema and refusal tests, sample-data-only guard tests, then the full gate twice at normal priority. No screen changed, so no screenshot was re-taken. The focused run `scratch/focused.log` passes 29 tests in 5 suites with `gate exit=0`: `ConnectorProtocolTests`, `ConnectorToolTests`, `VeilProvenanceTests`, `OverlayThemeCodecTests` and `OverlayThemeConformanceTests`. Both full gates pass 3338 tests in 316 suites with zero failures and `gate exit=0`.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- 099-veil-port-theme-engine themes
- The operator decisions on MCP shape and sync, recorded in `R` section 6
- D3 of `goal.md`: any new suite gets its filter in `scripts/fork.sh`
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: a tool that reads live data or a sync call with sync off. Revert the packet commit. The server is additive to the CLI target, the preview renderer is additive to the app target and the public change in `overlay-theme.swift` only widens access.
<!-- /ANCHOR:rollback -->

---
