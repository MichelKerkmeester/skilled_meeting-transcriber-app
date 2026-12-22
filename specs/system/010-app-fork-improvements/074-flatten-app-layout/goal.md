---
title: "Goal: Phase 74: flatten-app-layout"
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
    packet_pointer: "system/010-app-fork-improvements/074-flatten-app-layout"
    last_updated_at: "2026-12-16T05:03:18Z"
    last_updated_by: "scaffold"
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
# Goal: Phase 74: flatten-app-layout

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Move the four packages under `transcriber-app/native/` to the `app/` root, rename `transcriber-app/` to `app/` with every path reference updated, and keep the design system beside the packages.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Runs as one item in the 010 parent's single `/deep:loop` graph loop. Open questions Q1 to Q6 take each question's proposed default; no edit rests on an unanswered question |
| D2 | One-way decision held by this packet: the folder rename, `transcriber-app/` becoming `app/` with the four packages moved to the `app/` root in the same release window as 078. The loop stops for the operator's go-ahead before it. The bundle ID change stays with 078, the history rewrite or new public repo stays with 080, and this packet deletes no user data |
| D3 | The upstream project is an ideas reference only and is never repinned again. This packet carries no repin decision, edits no repin tooling (`UPSTREAM.json`, `renames.json`, `fork-delta.txt`, repin-only tools and tests), and leaves their retirement to `076-retire-upstream-repin` |
| D4 | Flatten `transcriber-app/native/` into one `git mv` move commit then one reference commit, leaving no `transcriber-app/native/` folder. `app/design-system/` stays beside the packages as the single docs home, `DESIGN.md` and `mapping.md` stay under `styles/` and the queued move is superseded, and `xcode/` stays a separate root folder. No Swift source, package, target, product or test name, app behavior, database, setting or meeting changes; completed spec packets and `~/transcriber-recovery` are not rewritten, and the operator's uncommitted two-line edit in `styles/raycast/DESIGN.md` stays unstaged |
| D5 | Done on the final tree: `scripts/fork.sh build` prints its `ok` line, `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` passes twice, `validate.sh --strict` prints `RESULT: PASSED`, and the closing `/local-skilled-alignment` report-only run on the landed commits is recorded in `implementation-summary.md`. Landing: commit, push the public repo, AI Systems mirror and push, and a hidden install after the no-recording check where the app changed; Q6 takes no install unless the operator says otherwise |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `ls app/` lists `ai-elements-swift`, `cotypist-input-method`, `transcriber-native`, `xcode` and `design-system`, and `ls transcriber-app` and `ls app/native` each fail
- [ ] Move commit `git diff --cached --summary` lists rename lines equal in count to moved files at 100 percent similarity with no content line changed, and `git log --follow` on one moved file reaches its old path
- [ ] `bash scripts/fork.sh build` prints one `ok` line ending with the Shortcuts metadata check, and `xcodegen generate` ran from `app/xcode/` leaving `app/xcode/TranscriberXcode.xcodeproj` present
- [ ] `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` run twice from the final tree prints the test and suite counts captured before the move and no suite name is missing
- [ ] `rg -n "native/" app/fork/conversion/exclusions.txt` returns nothing, `python3 -I -m unittest discover -s app/fork/conversion -p 'test_convention_check.py'` prints `OK`, the catalog, playbook and convention checkers each equal their phase 0 baseline, and `git diff --name-only` holds no repin-only path (`UPSTREAM.json`, `renames.json`, `fork-delta.txt`, repin-only tools and tests)
- [ ] `rg -n "transcriber-app/|src/native/" --glob '!specs/**'` returns only intended history lines, the two screenshot index files name the flattened paths and `check_set.py` prints `RESULT: PASS`, and `app/design-system/` is the single docs home with `DESIGN.md` and `mapping.md` under `styles/` and the operator's edit in `app/design-system/styles/raycast/DESIGN.md` unstaged
- [ ] `validate.sh --strict` on this packet prints `RESULT: PASSED`, a `/local-skilled-alignment` report-only run on the landed commits is recorded in `implementation-summary.md`, `references/history-and-open-items.md` gains a dated history row with `../spec.md` naming phase 074 and the seven packet documents agree on the counts, and `scripts/status.sh` prints no `FAIL` line after an install or the packet states that no install was taken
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
| Goal authored | Done | create-goal-auto.yaml run 2026-12-16 with operation child from spec.md, plan.md, tasks.md, checklist.md and acceptance-criteria.md |

### Deviations and findings

| Item | Note |
|------|------|
| Operator runbook | Loop context, open-question defaults, one-way decisions and landing rules read from `specs/system/010-app-fork-improvements/wednesday-queue.md` |
<!-- /ANCHOR:log -->
