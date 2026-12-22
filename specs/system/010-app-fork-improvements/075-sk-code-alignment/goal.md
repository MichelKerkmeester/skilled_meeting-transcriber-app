---
title: "Goal: Phase 75: sk-code-alignment"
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
    packet_pointer: "system/010-app-fork-improvements/075-sk-code-alignment"
    last_updated_at: "2026-12-18T23:45:00Z"
    last_updated_by: "worker"
    recent_action: "Closed both tracks in the s075 lane"
    next_safe_action: "Push and hand off operator items"
    blockers: []
    key_files:
      - "specs/system/010-app-fork-improvements/075-sk-code-alignment/scratch/decisions.md"
      - "specs/system/010-app-fork-improvements/075-sk-code-alignment/records/baseline.tsv"
      - "references/code-conventions.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-16"
      parent_session_id: null
    completion_pct: 100
    open_questions:
      - "Operator confirmation of the Q1 to Q6 defaults"
      - "Push and shared-checkout landing of the Skilled commit"
      - "Private surface-map S1 row and hub release version"
    answered_questions: []
---
# Goal: Phase 75: sk-code-alignment

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Plan how Swift becomes a first-class language surface in `sk-code-skilled` and how this repository's code is aligned to it once the app layout is flattened, with measured gaps, named files and checks, Q1 to Q6 defaults, and the Swift support for the comment checker and `/local-skilled-alignment` landed first.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Runs as one item in the 010 parent's `/deep:loop` graph loop. Open questions Q1 to Q6 take each question's proposed default in `spec.md` section 10: swift-format, fold Objective-C and C into the Swift packet, upstream-derived code fixed as own code with legal notices byte-identical, `code-conventions.md` shortened to a pointer, version `2.4.0.0`, and `swift format lint` adopted as a gate without `--in-place` first. Stop for the operator only on one-way decisions: a history rewrite or new public repo, the bundle ID change, repo and folder renames, or deletion of user data |
| D2 | One-way decisions held by this packet: none. Stop for the operator only if the work reaches a history rewrite or new public repo, the bundle ID change, a repo or folder rename, or deletion of user data. The `transcriber-app/` to `app/` rename and the AI Systems folder rename belong to 074 and 078; this packet writes planned paths under `app/` and waits for them |
| D3 | The upstream project is an ideas reference only and is never repinned again. This packet carries no repin or upstream merge decision; `076-retire-upstream-repin` owns the tooling retirement |
| D4 | Track A precedes Track B. Track A targets `specs/sk-code/code-surfaces/008-sk-code-swift` in the shared Skilled repo with the eight surface parts and is planned only here. Track B waits for `074-flatten-app-layout`, `078`'s app folder rename and `061-component-library`, captures its baseline from the tree on the day it starts, and writes planned paths under `app/`. Upstream-derived code is our own code and follows the rules, with `LICENSE`, `NOTICE`, `DCO` and attribution lines byte-identical |
| D5 | The Wednesday Swift support task in `tasks.md` adds Swift to the comment checker and the command surface map in an sk-git worktree of the Skilled repo, never the shared tree, with a Swift fixture test, changelog and patch bump |
| D6 | Done: `validate.sh --strict` on this packet prints `RESULT: PASSED`, every `acceptance-criteria.md` row is `Met`, `Waived` or `Superseded`, and the closing `/local-skilled-alignment` report-only run on the landed Skilled commits is recorded in `implementation-summary.md`. Because this packet changes no app code or test, `scripts/fork.sh build` with its `ok` line, both runs of `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh`, and the hidden install do not apply. Landing is a commit, push to the public repo, and an AI Systems mirror commit and push, with the hidden install after the no-recording check only where app code changed |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `spec.md` section 3 names the six languages `sk-code-skilled` supports, the eight parts every language surface carries, and the shared rules, each with a `file:line` that resolves in the Skilled checkout
- [ ] `spec.md` section 4.1 gives each of the eight repository stacks a count and a supported, partly supported or absent verdict, section 4.2 specifies Swift style and naming, SwiftUI patterns, concurrency, swift-testing, one recommended lint tool and a checker with its five rules and exemptions, and every count has its command beside it and re-running that command on 2026-12-14 gives the same number
- [ ] `spec.md` section 5.1 names `specs/sk-code/code-surfaces/008-sk-code-swift` in the Skilled repo with its deliverables, validators, playbook id `OC-013`, changelog, version bump `2.4.0.0` and blast radius on every session and every repository that loads `sk-code`
- [ ] `spec.md` section 5.2 and `plan.md` section 4 hold Track B's per-rule inventory, fix order by size and risk, ratchet, explicit wait for `061-component-library`, `074-flatten-app-layout` and `078`'s app folder rename, planned paths under `app/`, Track A before Track B, and DeepSeek named as owner of every phase with no visual owner
- [ ] `spec.md` section 10 lists Q1 to Q6 with a proposed default each: lint choice swift-format, Objective-C and C folded into the Swift packet, upstream-derived code fixed as own code with legal notices byte-identical, `code-conventions.md` shortened to a pointer, version `2.4.0.0`, and `swift format lint` adopted as a gate without `--in-place` first
- [ ] The Skilled worktree adds Swift to the `sk-code-quality` comment syntax map for line and nested block comments, multi-line `"""` strings and raw `#"..."#` strings, adds `**/*.swift` to the `code_globs` of the command surface map, ships a Swift fixture test, changelog and patch bump, and the shared Skilled tree stayed untouched
- [ ] `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/075-sk-code-alignment --strict` prints `RESULT: PASSED`, every row of `acceptance-criteria.md` is `Met`, `Waived` or `Superseded`, `git status` shows nothing changed outside this folder, the closing `/local-skilled-alignment` report-only run on the landed Skilled commits is recorded in `implementation-summary.md` with its report path, and the packet lands as a commit, push to the public repo, and AI Systems mirror commit and push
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
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-16 with operation `child` from this packet's `spec.md`, `plan.md`, `tasks.md`, `checklist.md`, `acceptance-criteria.md` and the operator runbook `specs/system/010-app-fork-improvements/wednesday-queue.md` |
| Track A built | Done | Skilled scratch clone on branch `s075` at `91c0c177a6a14e357b2661f9b056c6a140d80692`, 32 files. `records/guards.log` has four PASS lines, `test_verify_swift_conventions.py` runs 20 tests OK, and Skilled packet `008-sk-code-swift` prints `RESULT: PASSED` |
| Track B built | Done | This clone on branch `s075`, code commit `aa81644a3587e82e13def751b17b619af1175184`. `records/build.log` prints its `ok` line with `build exit=0`, `records/gate1.log` and `records/gate2.log` each print `Test run with 3179 tests in 290 suites passed` and `gate exit=0`, and `records/validate.log` holds both `RESULT: PASSED` lines |
| Records closed | Done | `scratch/decisions.md` holds Q1 to Q6 defaults taken pending operator, `records/baseline.tsv`, `vendored.md`, `python-shell.md`, `ratchet-proof.txt` and `scratch/order.txt` exist, and `acceptance-criteria.md` is Closeable Yes with every row Met |

### Deviations and findings

| Item | Note |
|------|------|
| Source difference | `spec.md` metadata reads planning and scaffold only while `tasks.md` and `checklist.md` carry the Wednesday Swift support task as P0; the goal carries that task beside the acceptance criteria |
| Operator runbook | Loop context, open-question defaults, one-way decision stop list and landing rules read from `specs/system/010-app-fork-improvements/wednesday-queue.md`; this packet holds no one-way decision |
| s075 lane closure | Both tracks closed on 2026-12-18. Q1 to Q6 take the named defaults and are recorded as pending the operator in `scratch/decisions.md`. The release uses patch version steps `2.3.2.0`, `1.0.13.0`, `1.0.6.0` and `1.2.6.0` per the lane brief. Push, the shared-checkout landing, the private surface-map S1 row and the hub release version remain operator items, so the push clause of completion is not claimed here. |
| Extra build unblock | Both screenshot indexes were updated from the rewritten-history hash `9885d791` to this branch's UI commit `8ee92889` so `fork.sh build` could pass its README image check. No screen or picture changed. |
<!-- /ANCHOR:log -->
