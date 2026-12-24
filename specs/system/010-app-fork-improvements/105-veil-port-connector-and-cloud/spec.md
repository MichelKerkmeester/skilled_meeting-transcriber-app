---
title: "Feature Specification: Phase 105: veil-port-connector-and-cloud"
description: "Veil's connector as a local MCP server for themes, on Veil's tool shape, with any cloud sync off by default behind the operator decision."
trigger_phrases:
  - "veil port connector and cloud"
  - "phase 105 veil port connector and cloud"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 105: veil-port-connector-and-cloud

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1, port phase 9 of the 086 Veil research |
| **Status** | Done: closed on 2026-12-20 in the veil lane, the written licence grant from the Veil owner before any push and manual checks in the running app deferred to the operator |
| **Created** | 2026-12-18 |
| **Branch** | `veil` in the lane clone, no push |
| **Parent Spec** | ../spec.md |
| **Phase** | 105 |
| **Predecessor** | 104-veil-port-cross-app-panel |
| **Successor** | 106-bluetooth-audio-widget |
| **Handoff Criteria** | The phase builds on its own lane, the focused suites and two full gate runs pass at normal priority, `fork.sh build` prints `ok` and `validate.sh --strict` on this packet prints `RESULT: PASSED`. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 105** of the app fork improvements specification, port phase 9 of the Veil port planned in `../086-veil-feature-port/research/research.md` section Q5.

**Scope Boundary**: the new `C/connector/` files in the CLI target and their protocol tests. No calendar access through the connector and no sync without the operator.

**Dependencies**:
- 099-veil-port-theme-engine themes
- The operator decisions on MCP shape and sync, recorded in `R` section 6
- D3 of `goal.md`: any new suite gets its filter in `scripts/fork.sh`

**Deliverables**:
- A local MCP server over stdio in our CLI target, themes only
- Veil's eight theme tools: get format, list, get, create, update, apply, delete and preview, with JSON schema tests
- Sample-data-only previews, no live calendar access
- Theme library sync off by default, with no cloud sync service or network call built per the operator decision of 2026-12-18
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Our CLI has no MCP server. Veil ships `Veil --mcp`, a stdio MCP server whose tools list, create, update and preview themes, and a cloud library that syncs themes two ways. Porting the connector means a local server over our CLI target, themes only, no calendar access, and sync off until the operator decides, or meeting names could leave the Mac.

### Purpose
Give our app Veil's connector shape as a local, themes-only server with sync as an explicit operator choice.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
Our CLI before this phase: transcriber-cli under app/native/sources/transcriber-cli, no MCP server (rg verified 2026-12-18).
Veil connector: VeilConnector at Veil/Sources/Veil/VeilConnector.swift:5-102, stdio JSON-RPC run loop, initialize, ping, tools/list and tools/call.
Veil theme tools: get_theme_format, list_themes, get_theme, create_theme, update_theme, apply_theme, delete_theme and preview_theme at Veil/Sources/Veil/VeilConnector.swift:115-188, dispatched at 190-224, handlers at 228-465.
Veil preview renderer: ThemePreviewRenderer at Veil/Sources/Veil/ThemePreviewRenderer.swift:5-36, a made-up sample meeting rendered to PNG.
Veil cloud library: two-way sync with Keychain token at Veil/Sources/Veil/CloudLibrary.swift:5-31, with the enabled flag off by default at lines 17-18.
Veil connector bundle: Resources/Connector/manifest.json.
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
1. A local MCP server over stdio in our CLI target, themes only
2. Veil's theme tool shape: get format, list, get, create, update, apply, delete and preview, with JSON schema tests
3. Sample-data-only previews, no live calendar access
4. Theme library sync off by default with no sync service or transport built, per the operator decision of 2026-12-18

### Out of Scope
- Calendar access through the connector. Refused per `R` section 6 decision 3 and the operator decision
- Calendar and time-of-day theme rules. Phase 099 did not port them
- Cloud sync service or network call to getveil.online or any Veil service. None is built
- Custom effects, effects guide, scenes, scripts, assets and board tools from Veil's wider connector. Only the theme tools are ported
- Any change to the meeting library or its database

### Files to Change

Path note: `S` is `app/native/sources/native-app/`, `C` is `app/native/sources/transcriber-cli/`, `T` is `app/native/tests/transcriber-tests/` and `D` is `app/design-system/`.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `C/connector/server.swift` | New | The stdio JSON-RPC server and the `connector` subcommand, on `Veil/Sources/Veil/VeilConnector.swift:5-102` |
| `C/connector/tools.swift` | New | The eight theme tools and format guide, on `Veil/Sources/Veil/VeilConnector.swift:106-224` |
| `C/connector/theme-store.swift` | New | The theme read and write side, wired to 099, on `Veil/Sources/Veil/VeilConnector.swift:228-465` with the off-by-default sync flag shape from `CloudLibrary.swift:5-18` |
| `C/cli.swift` | Modify | Registers `ConnectorCommand` in the subcommand list and the `spec` payload |
| `S/overlay-theme.swift` | Modify | Exposes the theme style, catalog and library to the CLI target without changing behaviour |
| `S/overlay-theme-preview.swift` | New | Sample-data-only preview renderer, on `Veil/Sources/Veil/ThemePreviewRenderer.swift:5-36` |
| `T/connector-protocol-tests.swift` | New | JSON-RPC protocol tests and the built-binary stdio test |
| `T/connector-tool-tests.swift` | New | Tool schema, refusal, round-trip, sample-data guard, sync-off no-network and format tests |
| `scripts/fork.sh` | Modify | Registers `ConnectorProtocolTests` and `ConnectorToolTests` in `TEST_FILTERS` |
| `app/design-system/styles/veil-provenance.md` | Modify | Registers the four ported files and the two new suites |
| `app/feature-catalog/app-shell/connector.md` | New | The connector catalogued, with the root catalog section and `veil-connector` feature row |
| `app/manual-testing-playbook/app-shell/connector.md` | New | MUE-283 scenario, with the root playbook section and index row |
| `app/native/sources/transcriber-cli/README.md` | Modify | Documents the connector folder and command |
| `app/changelog/v0.1.1.0.md` | Modify | The local theme connector section and glance bullet |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | A stdio MCP server exists in the CLI target | Protocol tests pass for initialize, tools list and tools call |
| REQ-002 | The theme tools match Veil's theme tool shape | Schema tests pass for all eight theme tools and a bad argument is refused with a reason |
| REQ-003 | Previews use sample data only | No tool reads live calendar data, proven by a guard test and a fixed invented sample fixture |
| REQ-004 | Sync defaults off | With sync off, no network call is made, proven by a test, and the connector ships no sync transport |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The protocol and tool schema tests pass.
- **SC-002**: No tool reads live data and no network call happens with sync off.
- **SC-003**: The full gate runs twice at normal priority, `fork.sh build` prints `ok` and `validate.sh --strict` on this packet prints `RESULT: PASSED`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | MCP shape is an operator decision | A wrong shape ships | Local-only, themes only per `R` section 6 decision 3 |
| Risk | Cloud sync leaks meeting names | Private data leaves the Mac | Sync off by default and themes only, per Q4 conflict 5 in `R` |
| Dependency | Themes from 099 | The connector has nothing to connect | Land 099 first |
| Dependency | The foundation provenance from 097 | Ported tool code carries the provenance line | Land 097 first |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- MCP shape: settled as local-only, themes only and no calendar access, following the operator direction of 2026-12-18 and recommendation 3 in `R` section 6.
- Cloud sync: the operator direction keeps the connector local only with no cloud sync. The sync flag is stored off by default, no service or transport is built and no network call is made. An optional sync remains an operator decision for a later packet.
<!-- /ANCHOR:questions -->

---
