---
title: "Goal: Skilled Transcriber app fork improvements"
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
    packet_pointer: "system/010-app-fork-improvements"
    last_updated_at: "2026-12-17T21:00:00Z"
    last_updated_by: "orchestrator"
    recent_action: "Amended for the UI wave: DeepSeek builds, Astra refines, fresh-history repo"
    next_safe_action: "Run the loop contract check, verify review and pin, then round one"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-05"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Goal: Skilled Transcriber app fork improvements

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->

## 1. DURABLE DIRECTIVE

**Objective:** Finish every open and planned packet of the fork through the loop in phase 113: the audit lanes, the 112 merged browser, 110, 111, 096, the 061 component library, 075 and 077, the 086 Veil research and its port phases, two review and fix passes with no open P0 or P1 finding, and a final head that builds, gates, validates recursively and is installed, each packet passing its done check.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D3 | Each feature phase adds its test filter to `fork.sh` |
| D4 | A research claim the source does not confirm is a test or note, never a patch |
| D6 | Phases 013 to 028 change comments, labels, file and folder names, paths and docs only. License text stays |
| D7 | The upstream project is an ideas source only and is never repinned |
| D8 | Open questions take the packet's recommended default, recorded as default pending operator. The loop never stops to ask. The 080 history option is decided (no rewrite). Pushes and any deletion of user data still wait for the operator |
| D9 | An item lands in full in the integration branch: verified clone, landed commits, closed records, strict validation and a gated head. Installs run without asking while no meeting is recording. The public push and the AI Systems mirror follow at the final head on a fresh operator yes |
| D10 | Workers are DeepSeek V4.1 Flash max through cli-opencode on opencode-go (pool go-a, then go-b) and Mistral 5 Flash max through cli-mistral-vibe (pools vibe-a, vibe-b), run in parallel lanes, each in its own clone. The orchestrator verifies, gates and lands one lane at a time |
| D12 | The public repo has fresh history from `6ebeae9`. Packets land as new commits after a privacy scrub. No real names, meeting titles or company text in tracked files. Apache 2.0 |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:binding -->

## 2. BINDING

**Read the child goal before working a phase.** Each is authoritative for its
phase and binds as if written here.

| Phase | Goal document |
|-------|---------------|
| 087 | 087-finder-folder-browser/goal.md |
| 088 | 088-dictionary-inline-fields/goal.md |
| 089 | 089-people-inline-fields/goal.md |
| 090 | 090-templates-page-refinement/goal.md |
| 091 | 091-chat-settings-and-model-selector/goal.md |
| 092 | 092-chat-skills-menu/goal.md |
| 093 | 093-settings-modal/goal.md |
| 094 | 094-stop-and-discard-recording/goal.md |
| 095 | 095-phosphor-icons/goal.md |
| 096 | 096-xcode-swiftui-previews/goal.md |
| 107 | 107-component-library-reference/goal.md |
| 108 | 108-public-repo-scrub-and-apache-license/goal.md |
| 109 | 109-responsive-sidebar-overlay/goal.md |
| 110 | 110-design-system-conformance/goal.md |
| 112 | 112-merged-meetings-browser/goal.md |
| 113 | 113-loop-finish-all-open-and/goal.md |

**Precedence.** Decisions above outrank child detail. Child detail outranks any
summary of it. Name a conflict, never resolve it silently.

**Stop.** Only the criteria below decide done.
<!-- /ANCHOR:binding -->

---

<!-- ANCHOR:completion -->

## 3. COMPLETION CRITERIA

- [ ] Each bound packet's `scripts/done-check.sh` fails only manual or VoiceOver rows, on the landed head
- [ ] The public repo main and the private mirror carry every bound packet, with gates rerun on the final head
- [ ] Each item's `implementation-summary.md` records the `fork.sh build` ok line and two passing gate runs where app code changed, and the hidden install or its deferral
- [ ] `validate.sh --recursive --strict` prints `RESULT: PASSED` for this packet
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG
<!-- FILL: Record each step with its command output. Keep this table current. GOOD: T001 Done. `ls logs/archive | wc -l` printed 3. WEAK: Progress is good. -->

Everything below is VOLATILE. It is not part of the directive, it is not copied
into the objective, and it is expected to grow. Progress, evidence, deviations
and findings belong here.

### Progress

| Item | State | Evidence |
|------|-------|----------|
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-05 from the parent spec.md and the ten phase folders |
| Goal amended | Done | `create-goal-auto.yaml` run 2026-12-05 with operation `amend`, from the amended spec.md, plan.md, tasks.md and acceptance-criteria.md |
| Phase 011 bound | Done | `create-goal-auto.yaml` run 2026-12-05 with operation `phase-add`, from the amended spec.md and the new phase folder |
| Goal amended for phase 012 | Done | `create-goal-auto.yaml` run 2026-12-05 with operation `amend`, from the amended spec.md: objective, D2, D5 and five criteria |
| Phase 012 bound | Done | `create-goal-auto.yaml` run 2026-12-05 with operation `phase-add`, from the amended spec.md and the new phase folder |
| Goal amended for phases 013 to 023 | Done | Amend steps of `create-goal-auto.yaml` applied by hand on 2026-12-06, from the amended spec.md and the eleven new phase folders: objective, D1, D2, D3, D5, new D6, eleven binding rows and seven criteria. An earlier amendment of the same day, for a plan with conversion patches 0015 to 0021 in phases 013 to 021, was replaced by this one |
| Goal amended for phases 027 and 028 | Done | By hand on 2026-12-07 on the operator's answer `Amend and trim`: folder names in the objective and D6, binding rows 027 and 028, 29 folders. D1, D2, D4 and the Stop line were shortened to stay within 4,000 characters. `goal.cjs packet` printed `packet_durable_chars=3987` and `packet_budget=ok` |
| Phases 020, 028 and 021 landed | Done | 8bb16c7, 61fbac7 and 8d62359, 6ac175b pushed. Gate 906 tests with the same names after each |
| Phase 022 landed | Done | e5ec3d2 pushed on 2026-12-08: 229 entries, checker `violations=0`, `delta=same files=70`. Two later gate runs failed only `permitWaitDoesNotConsumeActiveBudget`, which passes alone. A second read of the entries follows on the operator's answer |
| Speaker build round 3 launched and 60 operator answers saved | in progress | headless session 098589bc running; decision-record.md Q067 to Q126; validate PASSED |
| Speaker round 3 verified by the orchestrator; phase 023 session 2 running | in progress | 015 Q001 to Q015 written; patches rebuild worktree 0 diffs |
| Phase 023 committed and pushed; speaker branch pushed; round 4 done uncommitted | in progress | 10cea73 and b974ffe on origin; report-015-round4.md |
| Goal amended for phase 029 | Done | By hand on 2026-12-08, on the operator's answers `Plan a phase for it`, `Before 026 (Recommended)` and `Always xcodebuild (Recommended)`: binding row 029 and 30 folders. `goal.cjs packet` printed `packet_durable_chars=3997` and `packet_budget=ok` |
| Goal amended for the Wednesday queue | Done | By hand on 2026-12-16 following the amend steps of `create-goal-auto.yaml`, on the runbook in `wednesday-queue.md` and the operator's answer `Bind 061-083 only`: new objective, D1, D2 and D5 removed, D7 to D11 added with the Loop row, 23 binding rows, four criteria. Child goals 061 to 083 authored the same day |
| Loop verify reviews 3 to 6 | in progress | loop-state.jsonl verify_review rows: 16, 1, 9, 20 of 22 passed; q074 and q068 fixed by hand; review 7 running |
| D10 amended | Done | By hand on 2026-12-16 on the operator's words "only use deepseek flash high or max through cli opencode with opencode go, fallback to cli vibe deepseek flash only when needed. And dont use claude agents natively", after the orchestrator rebased q059 itself. Opus medium is gone from D10, the loop.md executors, the wednesday-queue.md worker rule and the 083 goal. Child docs that still name Opus medium are outranked by D10 |
| Goal amended for the UI wave | Done | By hand on 2026-12-17 on the operator's words "just let deepseek flash max 1214 design initial and let astra 6.3 medium refine, review and improve it" and "Save to goal", then "If astra usage ran out use opus medium as replacement" and "When usage is back swap again": new objective, D10 rewritten, D11 retired with the finished loop, D12 added for the fresh-history repo, binding rows 087 to 108, two criteria replaced. Earlier copy: ~/transcriber-recovery/goal-010.before-20261217.md |

### Deviations and findings

| Item | Note |
|------|------|
| Source docs | Amended on 2026-12-05 for the operator's decisions of that day: per-phase commits, Chime detection and the chat cap disclosure dropped. Amend again if a phase's docs change |
| Phase count | The parent grew from ten to eleven phases by the operator's decision of 2026-12-05. Install point D was added after phase 011. The three fill notes above the log were removed to stay within the budget |
| D2 amended | The operator approved on 2026-12-05 that dictionary entries gain an optional added date and tags. D2 named no exception before. Phase 012's `decision-record.md` row Q003 records it |
| Install point D moved | The parent grew from eleven to twelve phases by the operator's decision of 2026-12-05. Install point D now follows phase 012 and closes phases 011 and 012. The goal of phase 011 says `installs at point D`, which stays true, and was not edited |
| D1 amended | The fix phase of packet 011 saves review fixes into patches 0003 to 0008 by the operator's decision of 2026-12-05. The patch count and every criterion stay as they are |
| Fork model changed | The operator answered on 2026-12-06 that the tree becomes the source and that every Swift file gets a kebab-case name. D1 used to end with `transcriber-app/ takes no hand edit` and D2 used to say `The pin stays` and `no new fork.sh command`. Both were written again. The parent grew from twelve to twenty-three phases and install point E follows phase 023. The patch count stays at fourteen and the two criteria on patches 0003 to 0014 stay as they were |
| Wording cut for the budget | The first column of the binding table holds the phase number only and the targets lost their code ticks. D1 lost its sentence on review fixes, which the fix phase of packet 011 holds. D2 lost the note that Chime detection and the chat cap disclosure are dropped, which the docs of phases 005 and 010 hold. D3 lost the README row rule, which criterion three still checks. D5 lost `after the operator quits Skilled Transcriber`, which `fork.sh install` enforces by refusing while the app runs. The build and test criteria were joined into one, the criterion on the filter list lost its clause on naming every phase's suites and the installed-line check moved to the goal of phase 023. D6 does not name the two kept file names, `main.swift` and `Package.swift`, which the goal of phase 015 holds |
| Third brief | On 2026-12-06 the operator added feature catalogs, manual testing scenarios and conversation scenarios as phases 022 to 024, and four worker routes with up to 20 workers. The upstream update and the install moved to 025 and 026. The objective gained one sentence, and D5 and D6 name phase 026 |
| Criterion cut for the budget | The criterion that counted the twelve patch names in the fork README was removed to stay within 4,000 characters. Phase 014 still checks that README. The operator's sample run at install point E joined the whole-app criterion. More wording was cut: the objective lost `the` and `Swift`, D2 says `date` for `added-date`, D5 lost `for it`, D6 says `labels` and `file names` and no longer names the workers, whose routes stand in `spec.md` and in each phase goal, D3 says `fork.sh`, and two criteria lost `whole` and `a ... line` |
| Patch folder deleted | The operator answered on 2026-12-06: `Delete the old patches`. D1 said the patches are a frozen record and now says the folder is deleted in phase 014 and stays in git history. The first criterion listed the folder and now reads the commit that phase 014 records in `UPSTREAM.json`. The same day the operator chose six brand words for the kebab rule, a sample of 40 scenarios and 6 conversations and `gpt-6-luna`, which change phase goals and no line of this one. Wording cut for the budget: D1 lost `on main` and `there`, D2 says `merges ... three ways`, and two criteria lost `bash scripts/` and a joining `and` |
| Test fix outside D6 | On 2026-12-08 the operator answered "Fix the test, own commit" for the gate test `permitWaitDoesNotConsumeActiveBudget`, which timed out while other suites held the main actor. The fix changes test logic in one upstream test file and no app code, outside the wording of D6. Recorded in the "Gate stability fix" section of the phase 026 tasks. The directive is unchanged |
| Wording cut for the budget, phase 029 | The binding row cost 40 characters, so six cuts followed and no decision changed. The objective says `sk-code conventions, kebab-case file and folder names, no logic change` and lost `the` before `Dictionary upgrade`. D1 says `The patches live on in git history` in place of `The patch folder lives on in git history`. D2 lost `the` before `database`. D4 says `a test or note`. The precedence line reads `Name a conflict, never resolve it silently.` |
| Phase 029 and D6 | D6 names phases 013 to 028 and covers comments, labels, names, paths and docs only. Phase 029 changes the logic of `scripts/fork.sh`, which D6 does not cover. D6 is not amended, because it limits those phases and does not forbid a later one. The operator's answers of 2026-12-08 authorize the change, and D5 of the goal of phase 029 says so |
| Binding rows cut to the live packets | `check-goal.cjs` wants a row for each of the 83 phase folders, and 83 rows alone take about 3,800 of the 4,000 characters. The operator answered `Bind 061-083 only` on 2026-12-16, so phases 001 to 060, all finished, have no row and `check-goal.cjs` reports them as missing binding rows. Each keeps its own goal where one exists |
| D10 exception, gate investigation | On 2026-12-16 the operator asked for the gate test investigation to run on Opus medium. That one investigation ran outside D10, by explicit request; its report is `085-gate-test-diet/scratch/report.md`. Every other authorable step stays with DeepSeek under D10 |
| Phase 085 added | On 2026-12-16 the operator answered "All proposals 1 to 8" to the question of which gate fixes become packet 085. 085 is outside `loop.md` and lands before q074, so the Dictionary suites stop flaking under load. The worker dropped proposal 5 with a stated reason in its report. 085 has no binding row, so the directive is unchanged |
| Retired decisions | D1 named `transcriber-app/` as the source and the patches in git history, D2 named the `UPSTREAM.json` base and `fork.sh repin`, and D5 named install points A to E. The never-repin decision of 2026-12-14 contradicts D2, and phases 014 to 026 finished the work D1 and D5 governed, so all three were removed. The six old criteria were met or superseded by the conversion phases and were replaced |
| Phase 086 closed and port phases 097 to 106 scaffolded | On 2026-12-18 the r086 lane closed the 086 Veil port research at `086-veil-feature-port/research/research.md` and scaffolded the ten child packets 097 to 106, each with spec, plan, tasks, checklist, description, graph metadata and a done-check, registered in the parent phase map and graph metadata. None of them has a binding row, so the directive is unchanged, following the 085 precedent |
<!-- /ANCHOR:log -->
