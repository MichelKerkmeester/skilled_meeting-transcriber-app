---
title: "Goal: Phase 69: item-context-menus"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
  - "goal binding"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/069-item-context-menus"
    last_updated_at: "2026-12-16T04:59:12Z"
    last_updated_by: "create-goal"
    recent_action: "Authored the durable directive"
    next_safe_action: "Execute against the completion criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-16"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Goal: Phase 69: item-context-menus

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Give every item with item actions one secondary-click path that opens the app's action panel anchored to the item with only that item's actions, replacing the native menus, and label the item and page groups in Command-K.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Execution: this packet runs inside the single `/deep:loop` graph loop owned by parent 010. Open questions Q1, Q2 and Q4 to Q8 take the packet's proposed defaults: Q1 select the row without opening it; Q2 left-align to the click clamped to the row leading edge and window; Q4 the search field takes the caret with the first enabled action selected; Q5 text ranges keep the native menu; Q6 one-action surfaces still show the menu; Q7 hover affordances stay; Q8 Shift-F10 plus the context-menu key. Stop for the operator before a one-way decision. |
| D2 | One-way decisions held: none. This packet rewrites no history, creates no public repo, changes no bundle ID, renames no repo or folder and deletes no user data. |
| D3 | Operator decisions of 2026-12-14 and answered Q3: Command-K draws the item title as a header above the item group and the page name above the global group; the right-click menu draws only the item group and uses the item title as its group header and accessibility label. Every surface in `spec.md` section 3.2 that has item actions adopts `.transcriberItemContextMenu`, kept by the convention test. |
| D4 | Scope: reuse `TranscriberActionPanel` and each surface's existing item-action builder unchanged; invent no item action, change no action list, shortcut, enabled rule or confirmation, leave Command-K's root and screen section and bottom-trailing placement unchanged, give surfaces with no item actions no menu, and change no recording, storage, chat or CLI behaviour. Text ranges keep their native menu. |
| D5 | Fixtures only: every render uses invented fixture data and a synthetic `CFFIXED_USER_HOME`; the real-meeting screenshots in `context/` stay local and never enter app docs, tests, fixtures, a screenshot set or the public repository. |
| D6 | Landing: commit the verified change, push the public repository, mirror to `AI Systems/Skilled Transcriber Meeting Transcriptions` and push, then install hidden with `open -g -j` after `transcriber-cli` confirms nothing is recording. |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `swift test --filter ItemContextMenuTests` exits 0 and prints the placement, registry, command and state cases: below, flip, left clamp, right clamp, short container, topmost region, no region, dismantled region, drag ignored, page action keeps the menu open, leaf action closes the menu once, and Shift-F10 maps to `.contextMenu`; the main-menu collision test is unchanged.
- [ ] `ItemContextMenuConventionTests` fails on a probe file with `.contextMenu` and on a probe surface without the modifier, naming file and line, passes on the final tree, `grep -rn "\.contextMenu" transcriber-app/native/sources/native-app --include=*.swift` prints 0 outside the text-range allowlist, and the convention table names all 22 surveyed surfaces with Insights and Time Turner recorded as having no item actions with a reason.
- [ ] The render suite writes six fixture PNGs named `context-menu-meetings`, `context-menu-today`, `context-menu-people`, `context-menu-dictionary`, `context-menu-chat` and `context-menu-flipped`; the render index has a row for each; `context-menu-dictionary` shows the second-level threshold page and the flipped state is named and legible at 520 points.
- [ ] The dev-lane manual and accessibility checks are recorded in `checklist.md` as passed: Meetings row 3 opens item actions only with no screen action; Control-click and Shift-F10 open the same menu; outside click, Escape, scroll, window resize and window resign close it and return focus so the next arrow key moves the list; a disabled row opens no menu; VoiceOver names the item and lands in the search field.
- [ ] `transcriber-app/feature-catalog/app-shell/item-context-menu.md` and `transcriber-app/manual-testing-playbook/app-shell/item-context-menu.md` exist with index rows, `transcriber-app/fork/features.tsv`, `transcriber-app/fork/markers.json`, the changelog under `transcriber-app/changelog/`, `transcriber-app/ARCHITECTURE.md`, `references/user-guide.md` and `references/history-and-open-items.md` record the change, and the catalog anchor checker, playbook checker and `UIPolishConventionTests` hold their baseline.
- [ ] `bash scripts/fork.sh build` prints its `ok` line, two gate logs produced on the final tree by `bash specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` each end `gate exit=0` with the suite and test delta against the baseline recorded, and `grep -c ItemContextMenuTests scripts/fork.sh` and `grep -c ItemContextMenuConventionTests scripts/fork.sh` each print 1.
- [ ] `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/069-item-context-menus --strict` prints `RESULT: PASSED`, and the closing `/local-skilled-alignment` report-only run is recorded in `implementation-summary.md` with its report path.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is VOLATILE. It is not part of the directive, it is not copied
into the objective, and it is expected to grow. Progress, evidence, deviations
and findings belong here.

### Progress

| Item | State | Evidence |
|------|-------|----------|
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-16 from this packet's `spec.md`, `acceptance-criteria.md`, `plan.md`, `tasks.md` and `checklist.md` |

### Deviations and findings

| Item | Note |
|------|------|
| Source counts | `spec.md` section 4 calls the native menus eight, while `acceptance-criteria.md` AC-006 calls ten; the completion criterion uses the zero-result `grep` check from AC-006 and names no count. |
<!-- /ANCHOR:log -->
