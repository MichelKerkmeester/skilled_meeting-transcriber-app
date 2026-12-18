---
title: "Implementation Plan: Phase 3: privacy-guardrails"
description: "One pure start policy and one notice constant carry the three guardrails, tested without a terminal. The screen, the sidebar and the route read them, and the amendment text goes to the operator."
trigger_phrases:
  - "privacy guardrails plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 3: privacy-guardrails

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift in the `muesli-native` package |
| **Framework** | SwiftUI, with `ContentPrivacy` from `muesli-core` for private mode |
| **Storage** | None |
| **Testing** | Swift Testing suite `AgentTerminalGuardrailTests` and a manual check |

### Overview
Move the three guardrails into a start policy that tests can call, and a notice constant the screen shows. Hide the row and the route while private mode is on, and end a running session when it turns on. Write the amendment into the spec for the operator.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Phase 002 is committed. Verify: `git log --oneline -1 -- app/muesli-native/sources/muesli-native-app/agent-terminal-screen.swift` prints a commit
- [x] The operator's three answers are in `../decision-record.md`
- [x] The start commit is recorded in `goal.md` section 4

### Definition of Done
- [x] All acceptance criteria met or deferred to the operator with the manual check unticked
- [x] `swift test --filter AgentTerminalGuardrailTests` exits 0 and the gate passes with the new count
- [x] Docs updated (spec/plan/tasks, acceptance criteria, implementation summary, goal)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Pure policy, thin view.

### Key Components
- **Start policy** (`agent-terminal-start-policy.swift`): a function from the trigger and the private-mode flag to allowed or refused, with a named reason. Refuse is the default.
- **Notice constant**: one string in the same file, so one test pins the wording and the screen cannot show a different one.
- **Private-mode hook**: the screen observes `appState.privateMode` (`app-state.swift:189`), which mirrors `ContentPrivacy.shared.isEnabled` (`content-privacy.swift:19`). When it turns on, the screen ends the session. The sidebar row and the route read the same flag.

The policy exists as its own file because the view cannot be unit tested and the rule must be. Without it the three answers would live only in view code.

### Data Flow
The operator clicks Start. The screen asks the policy with the trigger `operatorAction` and the current private-mode flag. Allowed starts the phase 002 launch plan. Refused shows the reason. A private-mode change ends the session through the same screen model.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state. Setup confirms phase 002 and drafts the notice. Implementation writes the guardrail tests, then the policy, the notice, the private-mode behavior, the catalog entry and the scenario. Verification runs the gate, both checkers and the operator's manual check, and hands the amendment to the operator.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | One refusal test per non-operator trigger, one allow test, private-mode refusal, notice constant, end-on-private-mode | Swift Testing, filter `AgentTerminalGuardrailTests` |
| Integration | The gate, the build, `check_catalog_anchors.py` and `check_playbook_scenarios.py` | `scripts/fork.sh`, Python 3 |
| Manual | Notice visible in three states, Start only from the button, private mode toggled with a session running | The built app, operator |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Phase 002 screen and launch plan | Internal | Green: built and gated | Nothing to guard |
| `ContentPrivacy` and `appState.privateMode` | Internal | Green: present and wired to `didChangeNotification` | The private-mode rule has no source |
| The operator's decision on line 13 | Internal | Yellow: amendment stated, root file left unchanged | The operator applies or rejects it. The terminal stays uninstalled until then |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: A guardrail test fails and cannot be fixed, or the manual check shows a session surviving private mode.
- **Procedure**: Revert the one commit of this phase with `git revert <hash>`. Phase 002 alone must not be installed, so the operator is told to hold the install.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | phase 002 committed | Implementation |
| Implementation | the notice wording and the guardrail tests | Verification |
| Verification | a green build and both checkers | the operator's install decision |
<!-- /ANCHOR:phase-deps -->

---
