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
| **Status** | Planned: docs authored in the r086 lane on 2026-12-18, build not started |
| **Created** | 2026-12-18 |
| **Branch** | `main` of the fork, no feature branch |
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
- The tool shape: list, get format, create, update, preview, with JSON schema tests
- Sample-data-only previews, no live calendar access
- Optional theme library sync, off by default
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
Our CLI today: muesli-cli under app/muesli-native/sources/muesli-cli, no MCP server (rg verified 2026-12-18).
Veil connector: VeilConnector at Veil/Sources/Veil/VeilConnector.swift:9-46, stdio JSON-RPC.
Veil tools: get_theme_format, list_themes, create_theme, update_theme, set_scene, preview_theme and others at Veil/Sources/Veil/VeilConnector.swift:13-40.
Veil cloud library: two-way sync with Keychain token at Veil/Sources/Veil/CloudLibrary.swift:9-580.
Veil connector bundle: Resources/Connector/manifest.json.
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
1. A local MCP server over stdio in our CLI target, themes only
2. The tool shape: list, get format, create, update, preview, with JSON schema tests
3. Sample-data-only previews, no live calendar access
4. Optional theme library sync, off by default

### Out of Scope
- Calendar access through the connector. Recommended against in `R` section 6 decision 3
- Cloud sync enabled by default. It stays off
- Any change to the meeting library or its database

### Files to Change

Path note: `S` is `app/muesli-native/sources/muesli-native-app/`, `C` is `app/muesli-native/sources/muesli-cli/`, `T` is `app/muesli-native/tests/muesli-tests/` and `D` is `app/design-system/`.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `C/connector/server.swift` | New | The stdio JSON-RPC server, on `Veil/Sources/Veil/VeilConnector.swift:9-46` |
| `C/connector/tools.swift` | New | The theme tools, on `Veil/Sources/Veil/VeilConnector.swift:13-40` |
| `C/connector/theme-store.swift` | New | The theme read and write side, wired to 099 |
| `T/connector-protocol-tests.swift` | New | JSON-RPC protocol tests |
| `T/connector-tool-tests.swift` | New | Tool schema and refusal tests |
| `app/feature-catalog/app-shell/` | Modify | The connector catalogued |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | A stdio MCP server exists in the CLI target | Protocol tests pass for initialize, tools list and tools call |
| REQ-002 | The theme tools match Veil's shape | Schema tests pass for every tool and a bad argument is refused with a reason |
| REQ-003 | Previews use sample data only | No tool reads live calendar data, proven by a guard test |
| REQ-004 | Sync defaults off | With sync off, no network call is made, proven by a test |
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

- MCP shape: recommended local-only, themes only, no calendar access (operator decision 3 in `R` section 6).
- Cloud sync: recommended off until the operator wants it, and never meeting content.
<!-- /ANCHOR:questions -->

---
