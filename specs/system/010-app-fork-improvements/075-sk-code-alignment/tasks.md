---
title: "Tasks: Phase 75: sk-code-alignment"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "sk code alignment tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 75: sk-code-alignment

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`L` is logic work, owner DeepSeek, for every task here. `W` is this packet at
`specs/system/010-app-fork-improvements/075-sk-code-alignment`. `S` is the shared surface root
`.skilled/skills/sk-code/sk-code-skilled` in the Skilled checkout. `K` is the sk-code hub folder
`.skilled/skills/sk-code`. `R` is this repository. A path that names `muesli-app/native/` is today's;
once `074-flatten-app-layout` and `078`'s folder rename land, the root is `app/` and paths lose the
`native/` segment, which is why Track B re-captures its counts after those packets.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Decisions and the Skilled packet

- [ ] T001 L Read the six language surfaces and confirm the eight-part shape, then list every file a Swift surface adds (`$W/scratch/shape.txt`). Verify: the file names 8 parts and at least 20 paths, and every path exists under `$S` or is marked new.
- [ ] T002 L Answer Q1 to Q6 with a dated line each (`$W/scratch/decisions.md`). Verify: six entries, each naming swift-format or SwiftLint, the ObjC scope, the vendored rule, the repo document's fate, the version and the checker's home.
- [ ] T003 L Confirm the Skilled checkout can take a branch and its own packet, and record its HEAD (`$W/scratch/skilled-head.txt`). Verify: the file holds one commit id and `git -C <skilled> status --short` was read.
- [ ] T004 L Create the Skilled packet `specs/sk-code/code-surfaces/008-sk-code-swift` with spec, plan, tasks, checklist and criteria. Verify: its `validate.sh --strict` prints `RESULT: PASSED`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: The surface (Track A)

- [ ] T010 L Write `references/swift/style-guide/` for the banner, the kebab rule, the dividers, the file order, naming and imports (`S/references/swift/style-guide/`). Verify: each rule cites the authority at `spec.md` section 3.3 or is marked Swift-specific.
- [ ] T011 L Write `references/swift/quality-standards/` for optionals, access control, value versus reference, errors, concurrency and SwiftUI state (`S/references/swift/quality-standards/`). Verify: `rg -n 'MainActor|@Observable|async' $S/references/swift/quality-standards` prints a line per topic.
- [ ] T012 L Write `references/swift/quick-reference/` with the banner, divider set, view skeleton, test skeleton and lint commands (`S/references/swift/quick-reference/`). Verify: every snippet compiles as written in a scratch file or is marked pseudo.
- [ ] T013 L Write `assets/checklists/swift-checklist.md` at P0, P1 and P2, with a SwiftUI and a testing section (`S/assets/checklists/swift-checklist.md`). Verify: every rule line points at a reference line, and `rg -c 'P0|P1|P2' $S/assets/checklists/swift-checklist.md` is above 20.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Wiring (Track A)

- [ ] T020 L Add the SWIFT intent and resource set (`S/ROUTER.md`). Verify: the `RESOURCE_MAP["SWIFT"]` array lists one line per file in the trio and every path resolves under `$S`.
- [ ] T021 L Update the description, the detection line and the reference and checklist maps (`S/SKILL.md`). Verify: `rg -n 'swift' $S/SKILL.md` prints the description, the selector line and the map entries.
- [ ] T022 L Add `.swift`, `.m` and `.h` to the SKILLED file markers and one quality row per checklist (`K/mode-registry.json`). Verify: `python3 -c "import json;json.load(open('$K/mode-registry.json'))"` exits 0 and the marker list prints.
- [ ] T023 L Add the new resources as typed leaves (`K/leaf-manifest.json`). Verify: the `sk-code-skilled` leaf list contains every path T010 to T013 wrote.
- [ ] T024 L Add `swift` to the known language set (`S/assets/scripts/verify_stack_folders.py`). Verify: `python3 $S/assets/scripts/verify_stack_folders.py` prints `OK: 7 language folder(s) all resolve`.
- [ ] T025 L Ship the five checker rules as `S/assets/scripts/verify_swift_conventions.py` with a test beside `test_verify_stack_folders.py`. Verify: one fixture per rule and per exemption fails before the fix and passes after.
- [ ] T026 L Add a Swift header marker check to `S/assets/scripts/verify_alignment_drift.py`. Verify: a file without the banner is reported and a file with it is clean.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Playbook and release (Track A)

- [ ] T030 L Write `OC-013` as `S/manual-testing-playbook/language-standards/swift-standards.md` and add its row (`S/manual-testing-playbook/manual-testing-playbook.md`). Verify: the scenario's `expected_resources` equals the `RESOURCE_MAP["SWIFT"]` array.
- [ ] T031 L Write `changelog/v<next>.md` and bump the version strings (`S/changelog/`, `S/SKILL.md`, `S/README.md`, `S/ROUTER.md`). Verify: the four version strings agree and the changelog names every file T010 to T026 touched.
- [ ] T032 L Run the full guard from the Skilled root (`$W/records/guards.log`). Verify: `bash $S/scripts/run-all-drift-guards.sh` exits 0 with one `PASS` line per guard.
- [ ] T033 L Re-run the Skilled packet's validation and this packet's (`$W/records/validate.log`). Verify: both print `RESULT: PASSED`.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Baseline (Track B, after 074 lands)

- [ ] T040 L Confirm `074-flatten-app-layout` and `078`'s app folder rename have landed and `061-component-library` no longer rewrites the views (`$W/scratch/order.txt`). Verify: the file names those packets, the commit each landed at, and the settled `app/` paths.
- [ ] T041 L Re-run the checker over the widened scope and write the per-rule, per-folder table (`$W/records/baseline.tsv`). Verify: the four violation rules sum to the reported `violations=` line for each root, and the advice count is recorded apart.
- [ ] T042 L List every upstream-derived or third-party tree with its provenance and the legal notices it carries (`$W/records/vendored.md`). Verify: each entry names a folder, its origin and its licence/notice files; no tree is listed for an upstream merge-conflict exclusion.
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:phase-6 -->
## Phase 6: Fixes and ratchet (Track B)

- [ ] T050 L Add the five root script headers (`R/scripts/*.sh`, `R/scripts/*.py`). Verify: `python3 -I app/fork/conversion/convention_check.py scripts` prints `violations=0`.
- [ ] T051 L Fix the reference-scenario headers and trailing comments (`app/muesli-native/sources/`, every folder except `muesli-core/qwen3-asr`, which T052 decides). Verify: the same command over `sources` prints `violations=0` once T052 has run.
- [ ] T052 L Fix `ai-elements-swift` and `qwen3-asr` as upstream-derived own code per Q3, keeping `LICENSE`, `NOTICE`, `DCO` and attribution lines byte-identical; record any genuinely third-party exclusion in `muesli-app/fork/conversion/exclusions.txt` with a licence reason. Verify: the checker prints `violations=0` over both trees, and any exclusion line names a licence or provenance reason, never an upstream merge.
- [ ] T053 L Audit Python and shell against their existing checklists and record each gap as a fix or a decision (`$W/records/python-shell.md`). Verify: `shellcheck` runs over `muesli-app/scripts/*.sh` and the file names every finding, and each Python finding names the checklist line it breaks.
- [ ] T054 L Extend the ratchet to the widened scope with one ceiling per rule, then to hard-fail (`059-ui-ux-improvement-loop/scripts/node-check.sh:30-31`). Verify: adding one lowercase comment fails the gate and removing it passes.
- [ ] T055 L Replace `app/fork/code-conventions.md` with the Q4 pointer. Verify: it names the Skilled surface path and no longer restates a rule the surface owns.
- [ ] T056 L Run the Swift gate twice and the build from the final tree (`$W/records/gate1.log`, `gate2.log`, `build.log`). Verify: both gates print the same counts and the build prints `ok`.
- [ ] T057 L Validate this packet and close the criteria (`acceptance-criteria.md`). Verify: `validate.sh --strict` prints `RESULT: PASSED` and every row is `Met` or named not done.
<!-- /ANCHOR:phase-6 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Track A: T001 to T004, T010 to T013, T020 to T026, T030 to T033 complete, guards exit 0, release shipped.
- Track B: T040 to T042 and T050 to T057 complete, every rule at zero and hard-failing.
- Every row of `acceptance-criteria.md` is `Met`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Checklist: `checklist.md`. Closure gate: `acceptance-criteria.md`.
- Sibling ratchet: `../061-component-library/006-enforcement-and-migration/spec.md`.
- The Swift form this replaces: `../013-code-conventions/spec.md` and `app/fork/code-conventions.md`.
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [ ] CHK-001 [P0] Both tracks and their order are documented in `spec.md`
- [ ] CHK-002 [P0] Track A's Skilled packet path and its blast radius are named
- [ ] CHK-003 [P1] Q1 to Q6 are recorded and dated
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-010 [P0] No rule in the Swift surface is invented; each cites its authority or says it is Swift-specific
- [ ] CHK-011 [P0] The checker's five rules match `convention_check.py` exactly, exemptions included
- [ ] CHK-012 [P1] No em dash, no packet id and no task id in a code comment added by this work
- [ ] CHK-013 [P1] The surface never forks a shared rule; it points at the shared tier
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] The Swift gate passes twice from the final Track B tree
- [ ] CHK-021 [P0] `run-all-drift-guards.sh` exits 0 after Track A
- [ ] CHK-022 [P1] The ratchet fails on an added violation and passes when it is removed
- [ ] CHK-023 [P1] The playbook scenario's resource list equals the router's SWIFT set
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-030 [P0] No secret, email address or real person enters either packet; fixtures only
- [ ] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Muesli`; Muesli was not quit, launched or installed
- [ ] CHK-032 [P1] No new permission, network call or credential in the checker or the guards
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-040 [P1] Spec, plan, tasks and the acceptance criteria agree on the counts and the phase order
- [ ] CHK-041 [P1] The Skilled changelog names every changed file and the version strings agree
- [ ] CHK-042 [P2] What does not match the surface yet is listed in the summary
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-050 [P1] Work files stay in `$W/records/` and this packet's `scratch/`
- [ ] CHK-051 [P1] This packet writes only inside its own folder
- [ ] CHK-052 [P1] No file under the Skilled checkout is edited by this packet
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Closing Alignment

- [x] CHK-090 [P1] After the last phase lands, run `/local-skilled-alignment` from the repository root on the landed commits (report-only), fix or record every P0 and P1 finding it raises, and keep its report path in implementation-summary.md. Operator decision 2026-12-14. It covers Python and shell code, the root README, AGENTS.md, changelog release coverage, changed spec packets and CI; Swift and the root-level skill docs stay with the repo gates. Evidence: report-only run plus recheck in `scratch/alignment-report.md`, every in-scope P0 and P1 fixed in Skilled `e4dd8b4` and `c4eeee2`, the remaining battery failures predate the range, and the path is in implementation-summary.md.
- [ ] CHK-091 [P1] Track A adds `**/*.swift` (and the Objective-C sources if the Objective-C open question puts them in scope) to the `code_globs` of the local-skilled-alignment surface map in the Skilled repo, with the Swift checker as an S1 check, so later alignment runs give Swift changes the full sk-code check. Operator decision 2026-12-14. Progress 2026-12-16: the `**/*.swift` glob is in the private surface map, so the S1 comment-hygiene row now covers Swift. The Swift convention checker itself is Track A work and stays open.

- [x] CHK-093 [P0] Do the Swift support for the comment checker and local-skilled-alignment FIRST on Wednesday, before the Swift UI packets land, so their closing alignment runs check Swift. Scope: add Swift to sk-code-quality/assets/comment-syntax.json (line and nested block comments, multi-line """ strings, raw #"..."# strings), add **/*.swift to the code_globs of the command surface map, a Swift fixture test, changelog and patch bump. Work in an sk-git worktree of the Skilled repo, never the shared tree. Baseline today: the checker skips Swift files as "no comment family". Operator decision 2026-12-14: wait for Wednesday. Evidence 2026-12-16: Skilled `d53fb18` and `f3992fc` on origin/main from worktree `755-swift-comment-alignment`. The checker test printed `All comment hygiene test cases passed`, a Swift fixture with `// T123` exits 1 and a clean one exits 0, and the private surface map now lists `**/*.swift` in `code_globs`.

## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 0/8 |
| P1 Items | 11 | 0/11 |
| P2 Items | 1 | 0/1 |

**Verification Date**: not yet verified
<!-- /ANCHOR:summary -->
