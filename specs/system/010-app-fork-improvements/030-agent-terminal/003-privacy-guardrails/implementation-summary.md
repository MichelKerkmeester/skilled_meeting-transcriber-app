---
title: "Implementation Summary: privacy-guardrails"
description: "Done: closed on 2026-12-18 in the t030 lane. The Agent terminal starts only on the operator's explicit Start, shows a permanent notice about where content goes in every state, refuses and ends sessions in private mode, and is recorded in the catalog and playbook. Manual checks in the running app and the root AGENTS.md amendment stay with the operator."
trigger_phrases:
  - "privacy guardrails implementation summary"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/030-agent-terminal/003-privacy-guardrails"
    last_updated_at: "2026-12-18T22:00:00Z"
    last_updated_by: "t030-lane"
    recent_action: "Built the guardrails and closed the records"
    next_safe_action: "Run the operator manual check"
    blockers:
      - "Manual check in the running app deferred to the operator"
      - "Root AGENTS.md amendment is the operator's to apply or reject"
    key_files:
      - "app/muesli-native/sources/muesli-native-app/agent-terminal-start-policy.swift"
      - "app/muesli-native/sources/muesli-native-app/agent-terminal-screen.swift"
      - "app/muesli-native/sources/muesli-native-app/agent-terminal-view.swift"
      - "app/muesli-native/tests/muesli-tests/agent-terminal-guardrail-tests.swift"
      - "app/feature-catalog/app-shell/agent-terminal.md"
      - "app/manual-testing-playbook/app-shell/agent-terminal.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "t030-lane"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary: privacy-guardrails

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 003-privacy-guardrails |
| **Completed** | Closed on 2026-12-18 in the t030 lane. Automated rows Met, manual checks in the running app deferred to the operator |
| **Level** | 2 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

The three guardrails the operator chose on 2026-12-09 live in code a test reaches without a window.

### Phase 3: privacy-guardrails

`AgentTerminalStartPolicy` in `app/muesli-native/sources/muesli-native-app/agent-terminal-start-policy.swift` is a pure function over the trigger and the private-mode flag. Only `operatorAction` is allowed and only while private mode is off. App launch, tab open, folder preparation, setting change, restored state and an unknown trigger value are refused, and private mode is named first. The screen's Start and Restart buttons call `start()`, which asks the policy before it builds the launch plan.

`AgentTerminalContentNotice.text` is the one notice constant. It says that an agent in the terminal reads files and `muesli-cli` output and sends them to that agent's own model provider and not to the backend set for summaries, that the prepared folder links the whole meeting library folder, and that a process the app starts probably inherits the app's microphone, contacts, calendar and automation permissions. It claims no enforcement because a shell can run anything. `AgentTerminalScreenPolicy.noticeVisible(in:)` returns true for every face and the screen draws the notice above its face switch, with no dismiss control.

`AgentTerminalScreenPolicy` also decides the face and the sidebar row. While private mode is on the face is `disabledPrivateMode` whatever the session holds, the screen shows a disabled message that names private mode first, and `sidebar-view.swift` hides the Terminal row in both the expanded sidebar and the collapsed rail. `ContentPrivacy.setEnabled` posts `didChangeNotification` on every real change after the lock releases, and `AgentTerminalSession` observes it, so a running shell ends in the same main-actor turn private mode turns on, whether or not the terminal screen is visible.

The catalog entry `app/feature-catalog/app-shell/agent-terminal.md` is marked `Origin: fork-added (agent-terminal)` and the root catalog links it. The playbook scenario MUE-282 in `app/manual-testing-playbook/app-shell/agent-terminal.md` covers the notice on every face, Start only on click and private mode ending a shell and hiding the row.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| `agent-terminal-start-policy.swift` | Created | Pure start policy, refusal reasons, notice constant, screen face policy and sidebar visibility |
| `agent-terminal-screen.swift` | Modified | One notice above the face switch, policy check in `start()`, disabled private-mode view |
| `agent-terminal-view.swift` | Modified | Observes `ContentPrivacy.didChangeNotification` and ends a running shell on private mode |
| `content-privacy.swift` | Modified | Posts `didChangeNotification` on every real change of private mode |
| `sidebar-view.swift` | Modified | Hides the Terminal row in the full and collapsed sidebars while private mode is on |
| `app-state.swift` | Modified | Corrected the stale `chatPageMode` comment for the separate chat window |
| `agent-terminal-guardrail-tests.swift` | Created | `AgentTerminalGuardrailTests`, 15 tests covering policy, notice, private mode and wiring |
| `screenshot-reference-render-tests.swift` | Modified | Adds the 19l terminal setup render and the 19m terminal private-mode render |
| `scripts/fork.sh` | Modified | Adds `AgentTerminalGuardrailTests` to the gate filter list |
| `app/feature-catalog/app-shell/agent-terminal.md`, `app/feature-catalog/feature-catalog.md`, `app/feature-catalog/app-shell/zoom.md` | Created / Modified | Catalog entry, root section and fork row, and the moved zoom anchor |
| `app/manual-testing-playbook/app-shell/agent-terminal.md`, `app/manual-testing-playbook/manual-testing-playbook.md` | Created / Modified | MUE-282 scenario, root scenario section and cross-reference index |
| `references/history-and-open-items.md` | Modified | Dated timeline row for the guardrails |
| Phase 003 docs | Modified / Created | Spec, plan, tasks, acceptance criteria, goal and this summary reconciled |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| The start policy is a pure enum over the trigger and the private-mode flag | The view cannot be unit tested, so the allow-only-on-operator-action rule has to live in a type a test reaches |
| The notice is one constant shown above the face switch with no dismiss control | One wording pinned by one test, and no state can hide it |
| Private mode acts through `ContentPrivacy.didChangeNotification` | A session that survives a closed or hidden window still has to end when private mode turns on |
| The sidebar row and the disabled face share `AgentTerminalScreenPolicy` | One rule decides what the sidebar hides and what the screen shows |
| The manual check stays an operator item | Only a human in the built app can confirm the notice, Start and private mode toggling |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The earlier worker of the t030 lane wrote the guardrail suite, the start policy, the screen and view wiring, the catalog entry, the playbook scenario and the gate row in the working tree. This continuation checked each against the code, made the screen actually consult `noticeVisible`, had the session observe only the privacy policy given to it so the test covers the notification path with its own session and local `ContentPrivacy` without touching the shared policy, fixed the moved catalog anchor and the root playbook section headings and cross-reference, then closed the packet records and ran the checks below.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Build | `build rc=0`, log ends `ok    .../Skilled Transcriber.app: signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata` at head `b7ca949c`, with the code tree of `97ee3cc5` |
| Gate run 1 | `gate exit=0 seconds=120, Test run with 3194 tests in 291 suites passed after 51.057 seconds` at head `97ee3cc5` |
| Gate run 2 | `gate exit=0 seconds=61, Test run with 3194 tests in 291 suites passed after 50.449 seconds` at head `97ee3cc5` |
| Guardrail suite | `AgentTerminalGuardrailTests`, 15 tests, passed in both gate runs |
| Convention checker | On the eight touched files `files=8 skipped=0 violations=0`. Whole app prints 55 pre-existing `spdx-missing` findings in files this lane did not touch |
| Catalog checker | `entries=282 anchors=1134 violations=147` with `--features app/fork/features.tsv` equals the plain count, so the known `agent-terminal` feature finding cleared. The 147 are pre-existing stale anchors in unrelated files at head `2a15bfa9`, none cite a file this lane touched |
| Playbook checker | `scenarios=282 entries=282 violations=0` |
| Renders | 19l-chat-window-terminal, 19m-chat-window-terminal-private, 26f-settings-search-shortcuts and 27b-settings-dictation-provider-menu were drawn at code commit `97ee3cc5`. `check_set.py` run with plain `python3`: `pngs=221 linked=221 missing_links=0 unlinked=0`, `contact_sheet_images=221 contact_sheet_missing=0`, `blank=0`, `RESULT: PASS` |
| README image checker | `readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, `RESULT: PASS` |
| `git diff --stat -- AGENTS.md` | Prints nothing |
| `validate.sh --strict` | `RESULT: PASSED` for the parent and all three children |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:operator-items -->
## Operator Items Left

1. Apply or reject the amendment to line 13 of the root `AGENTS.md`, stated verbatim in `spec.md` section 3. The root file is unchanged.
2. Run the manual check in the built app and fill `scratch/manual-check.txt` with the four pass lines: the notice is visible, Start works only from the button, turning private mode on ends a running session and hides the Terminal row, and switching private mode off brings the row back. The four lines stay pending and are never ticked here.
3. Approve the final notice wording. The draft with the three facts and the no-enforcement line is in `scratch/notice-draft.txt` and the constant is pinned by test.
4. Confirm whether the 2026-12-10 installs recorded in `references/history-and-open-items.md` supersede the phase 002 manual check, and install only after the line 13 decision.
5. Re-point or re-prepare `~/muesli-agent-folder` if it should be used, because its three skill links point at a folder that is gone on this Mac.
6. Confirm the phase 001 proof logs and `result.txt` still exist in the git-ignored scratch folder of the original checkout if that record needs to stand.
<!-- /ANCHOR:operator-items -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **The catalog baseline in the brief did not reproduce.** The brief expected the catalog checker to print `violations=0` after the known `agent-terminal` row cleared, while this head already carried 147 stale anchors in unrelated files. This lane cleared the one known finding and added none, and left the unrelated anchors untouched. The same measurement was recorded by lane `fixA` at a nearby head.
2. **The notice is a warning, not a control.** A shell can run any program and read any file the operator can, and the app cannot block the network without a sandbox.
3. **The live prepared folder links are broken today.** Phase 001's `~/muesli-agent-folder` points at a target that no longer exists, so an agent started there would not find the skill until the operator re-points it.
4. **Private mode ends a running shell by SIGHUP and escalates when it is ignored.** A shell that ignores the hangup is force-ended with SIGKILL after a short wait and the disabled face records that the shell was still running. The guardrail tests cover both the normal shell and the stubborn shell.
<!-- /ANCHOR:limitations -->
