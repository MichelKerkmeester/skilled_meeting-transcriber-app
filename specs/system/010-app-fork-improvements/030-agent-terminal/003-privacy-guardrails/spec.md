---
title: "Feature Specification: Phase 3: privacy-guardrails"
description: "An agent in the terminal sends what it reads to its own model provider, which the meeting-content rule of the repository forbids today. This phase adds the three guardrails the operator chose and states the amendment to that rule."
trigger_phrases:
  - "privacy guardrails"
  - "phase 3 privacy guardrails"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 3: privacy-guardrails

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P0 |
| **Status** | Done: closed on 2026-12-18 in the t030 lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-09 |
| **Branch** | `main`, closed in the `t030` lane |
| **Parent Spec** | ../spec.md |
| **Phase** | 3 of 3 |
| **Predecessor** | 002-terminal-screen |
| **Successor** | None |
| **Handoff Criteria** | The terminal starts only on the operator's action, shows a notice in every state, is off in private mode, and the operator has the amendment text for line 13 of the root `AGENTS.md` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 3** of the Skilled Transcriber Agent terminal. Phase 002 built the screen with a Start button and nothing more. This phase makes the screen safe to install by putting the operator's three answers into code and into the rule text.

**Scope Boundary**: One pure start policy, the notice, the private-mode behavior, a catalog entry and a playbook scenario, and the amendment text. No edit to the root `AGENTS.md`: the operator applies it.

**Dependencies**:
- Phase 002 committed, with the screen and the launch plan
- The operator, who applies or rejects the amendment

**Deliverables**:
- A start policy and a guardrail test suite
- The notice in the screen
- The amendment text in this spec, section 3
- One catalog entry and one playbook scenario for the terminal
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Line 13 of the root `AGENTS.md` says meeting content never goes into a request to an outside service, with one exception, Skilled Transcriber's own summary call to the backend the operator set. An agent in the terminal reads files and `transcriber-cli` output and sends them to its own provider. That path breaks the rule as written. A process the app starts probably also inherits the app's microphone, contacts, calendar and automation permissions, which is an inference from the entitlements and not a measured fact.

### Purpose
The terminal is allowed by an explicit, narrow exception to the rule, and three guardrails make the exception visible and controllable: it starts only when the operator starts it, it shows a notice about where content goes, and it is off in private mode.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ sed -n 13p AGENTS.md
- Meeting content, names and email addresses stay in this folder, Skilled Transcriber and the chat. They never go into a request to an outside service. The one exception is Skilled Transcriber's own summary call to the backend the operator set in its settings (Claude Code). A session never adds another, and `transcribe --summarize` waits for the operator's yes.
$ grep -n "privateMode" transcriber-app/native/sources/native-app/app-state.swift
189:    var privateMode = ContentPrivacy.shared.isEnabled
$ grep -n "isEnabled" transcriber-app/native/sources/transcriber-core/content-privacy.swift | head -1
19:    public var isEnabled: Bool { lock.withLock { enabled } }
$ grep -rn 'ContentPrivacy.shared' transcriber-app/native/sources --include='*.swift' | wc -l
191
```
Private mode is a local content retention policy that 191 call sites already read. The terminal reuses it and adds no second switch.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Add a start policy that allows a start only from an explicit operator action, and refuses it while private mode is on. App launch, opening the tab, preparing the folder, changing the setting and any restored state never start a shell
- Show a permanent notice in the idle, running and exited states: what an agent reads, including text it fetches with `transcriber-cli`, goes to that agent's own model provider and not to the backend set for Skilled Transcriber's summaries
- Turn the screen off in private mode: the sidebar row is hidden, the route shows a disabled message and a running session ends when private mode turns on
- State the amendment to line 13 of the root `AGENTS.md`, below, and leave that file alone
- Add one catalog entry and one playbook scenario that pass both checkers

### The amendment this phase states

The operator answered on 2026-12-09: `Only when you start it (Recommended)`, `Visible notice (Recommended)` and `Off in private mode (Recommended)`. They change line 13 as follows. Line 13 now ends with the sentence `A session never adds another, and transcribe --summarize waits for the operator's yes.` The proposed text adds one exception after the summary call and keeps the rest:

```text
- Meeting content, names and email addresses stay in this folder, Skilled Transcriber and the chat. They never go into a request to an outside service. There are two exceptions. The first is Skilled Transcriber's own summary call to the backend the operator set in its settings (Claude Code). The second is an agent the operator starts in Skilled Transcriber's Agent terminal, which sends what it reads to its own provider. That terminal starts only when the operator starts it, shows a notice about where content goes and is off in private mode. A session never adds another, and `transcribe --summarize` waits for the operator's yes.
```

The operator decides whether and when line 13 changes. Until then the terminal is not installed.

### Out of Scope
- Editing the root `AGENTS.md` - the operator applies the amendment
- Limiting which agents may run - a shell can run anything, so a launcher limit would only look like a control
- Passing no text at launch as a new rule - phase 002 already enforces it, and this phase keeps its test in the suite
- Blocking the network from the terminal - the operator did not choose it and the app has no sandbox to do it with

### Files to Change

Source paths are relative to the system folder. `$S` is `transcriber-app/native/sources`. Line numbers were read at commit `ff66b23`.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `$S/native-app/agent-terminal-start-policy.swift` | Create | Pure policy: start allowed only for an operator action and only when private mode is off |
| `transcriber-app/native/tests/transcriber-tests/agent-terminal-guardrail-tests.swift` | Create | Suite `AgentTerminalGuardrailTests` |
| `$S/native-app/agent-terminal-screen.swift` | Modify | Notice, disabled message and end-on-private-mode |
| `$S/native-app/sidebar-view.swift`, `sidebar-order.swift`, `dashboard-root-view.swift` (route at lines 299-301) | Modify | Hide the row and show the disabled route while private mode is on |
| `scripts/fork.sh` (gate list at line 133) | Modify | One more suite name |
| `transcriber-app/feature-catalog/app-shell/agent-terminal.md` and the catalog root | Create / Modify | One entry with source, test and anchor lines, marked as the fork's |
| `transcriber-app/manual-testing-playbook/` scenario for the entry and its root index | Create / Modify | One scenario for the guardrails |
| `references/history-and-open-items.md` | Modify | One dated line after the phase lands |

> **Path note:** packet 074-flatten-app-layout moved `transcriber-app/` to `app/`. The files named here live under `app/native/...`, `app/feature-catalog/...` and `app/manual-testing-playbook/...` today. The terminal now lives in the separate chat window after packet 070, so the sidebar row and screen changes attach there (`chat-window-controller.swift:153`, `sidebar-view.swift:861`).
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The start policy allows a start only for the explicit operator action. For app launch, tab open, folder preparation, setting change and restored state it returns refused. `swift test --filter AgentTerminalGuardrailTests` exits 0 with one test per trigger. |
| REQ-002 | The notice is shown in the idle, running and exited states and cannot be dismissed. A test asserts the view model reports the notice visible in all three states. |
| REQ-003 | With private mode on the policy refuses a start, the sidebar row is hidden, and a running session ends within the same main-actor turn that private mode turns on. A test covers the refusal and the end. |
| REQ-004 | Section 3 holds the proposed replacement for line 13, and `git diff --stat -- AGENTS.md` prints nothing after the phase. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-005 | The notice names three facts: what an agent reads goes to that agent's provider, the prepared folder links the whole library folder, and a process the app starts probably inherits the app's permissions. The third carries the word `probably`, because it is an inference. |
| REQ-006 | The catalog entry and the playbook scenario exist and both checkers print `violations=0` with the counts raised by one. |
| REQ-007 | The gate runs the baseline count plus the tests of phases 002 and 003 and passes, and `bash scripts/fork.sh build` ends with its `ok` line. |
| REQ-008 | The operator's manual check records: the notice is visible, Start works only from the button, and turning private mode on ends a running session and hides the row. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: No code path starts a shell except the operator's Start action, and a test fails if one is added.
- **SC-002**: With private mode on, no terminal session can exist, and the operator can read why on the screen.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | The operator applying the amendment to line 13 | High: an installed terminal would break the rule as written | Phase 002 and this phase install nothing. The handoff names the amendment as the one thing the operator does |
| Risk | The notice is a warning only. A shell can run any program and read any file the operator can | High | The notice says so plainly, and the packet claims no enforcement it does not have |
| Risk | The skill link exposes `meeting-notes/` and `local-settings.json` to any agent that reads them | High | The notice names the folder, and phase 001 recorded that a curated link target cannot work because the scripts resolve the library from their own path |
| Risk | A session that survives a tab change could stay open after private mode turns on | Medium | The end-on-private-mode path is tested and does not depend on the screen being visible |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: N/A - the policy is a pure function over two booleans.

### Security
- **NFR-S01**: The policy defaults to refuse. An unknown trigger value is refused.
- **NFR-S02**: The notice text lives in one constant, so a change shows in one test.

### Reliability
- **NFR-R01**: Ending a session on private mode terminates the child process and leaves no orphan.
- **NFR-R02**: N/A - no service.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: no folder is set and private mode is on, and the disabled message names private mode first.
- Maximum input: private mode toggles on and off five times in a second, and no session starts without a click.
- Failure path: the child process does not end when asked, and the screen shows `still running` and the app sends it a kill after a short wait.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 8/25 | One pure type, one suite, edits to the screen and three view files, two docs entries |
| Risk | 12/25 | Privacy rule, child process lifetime |
| Research | 4/20 | The three answers are decided, the notice wording is the open part |
| **Total** | **24/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Does turning private mode on end a running session? The plan says yes, because `Off in private mode` reads as off. Decision: the operator confirms in the manual check, and the policy is one line to change.
- Exact notice wording. A draft is in task T003. The operator approves the final text.
- When does the operator apply the amendment to line 13? The phase leaves it to the operator.
<!-- /ANCHOR:questions -->

---
