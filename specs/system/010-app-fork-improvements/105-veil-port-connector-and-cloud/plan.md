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
| **Language/Stack** | Swift 5.9, SwiftUI, AppKit |
| **Storage** | Theme files from 099, the sync flag in UserDefaults, no meeting content |
| **Testing** | Swift Testing via `swift test` and the fork gate |

### Overview
This phase ports Veil's connector as a local server in our CLI target. The stdio JSON-RPC server follows `Veil/Sources/Veil/VeilConnector.swift:9-46` and the tools follow its list at `VeilConnector.swift:13-40`, themes only. Previews render sample data, never live calendar data. Sync follows `Veil/Sources/Veil/CloudLibrary.swift:9-580` but stays off by default and never moves meeting content. The operator decisions on shape and sync are recorded in `R` section 6.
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
A local stdio server with sample-data previews and network access behind an off-by-default flag

### Key Components
- **Server**: `C/connector/server.swift`, new, on `Veil/Sources/Veil/VeilConnector.swift:9-46`.
- **Tools**: `C/connector/tools.swift`, new, on `Veil/Sources/Veil/VeilConnector.swift:13-40`.
- **Theme store**: `C/connector/theme-store.swift`, new, wired to the theme engine from 099.
- **Sync flag**: off by default, on the shape at `Veil/Sources/Veil/CloudLibrary.swift:9-580`.
- **Connector tests**: `T/connector-protocol-tests.swift` and `T/connector-tool-tests.swift`, new.

### Data Flow
The CLI target runs the server over stdio. A tool call reads the theme store from 099 and answers JSON. Previews render sample data only. Sync, when on, moves theme files and never meeting content.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

JSON-RPC protocol tests, tool schema tests, sample-data-only guard tests, then the full gate twice at normal priority. No screen change. No tests were run for this planning packet.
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

Trigger: a tool that reads live data or a sync call with sync off. Revert the packet commit. The server is additive to the CLI target.
<!-- /ANCHOR:rollback -->

---
