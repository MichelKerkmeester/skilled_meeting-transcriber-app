---
title: "Tasks: Identity cleanup"
description: "Ordered task list for the widened identity cleanup phase parent: plan and validate twelve children, build them in order, gate each child twice, prove the path, content, migration, mirror, scrub, history plan and migration retirement claims and land the packet."
trigger_phrases:
  - "identity cleanup tasks"
  - "identity cleanup build order tasks"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Identity cleanup

<!-- SPECKIT_LEVEL: phase -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`.

Let `P` be `specs/system/010-app-fork-improvements/116-identity-cleanup`, `S` be the Skilled repository root and `V` be `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Planning and freeze

- [ ] T001 Read operator amendments A2 to A10, both 116 audits and the advisor answer sections, then freeze a clean signed pre-116 reference and record the four checker baselines and gate count in `P/scratch/freeze-head.md` (`P/spec.md`, `P/plan.md`). Verify: `test -s P/scratch/freeze-head.md` exits 0 and `git status --porcelain` is empty.
- [ ] T002 Re-inventory every advisor identifier and the A9 recount against the frozen tree with `rg`, record counts and evidence in `P/identifier-inventory.json`, and review `P/compatibility-map.tsv` as a rename map with no keep rows (`P/identifier-inventory.json`, `P/compatibility-map.tsv`). Verify: `python3 -I -m json.tool P/identifier-inventory.json >/dev/null` exits 0, `rg -q '"tracked_paths_marked": 1119' P/identifier-inventory.json` exits 0 and `rg -q '"content_occurrences_marked_whole_tree": 50578' P/identifier-inventory.json` exits 0.
- [ ] T003 Validate the parent and all twelve children strictly and record the result (`P`). Verify: `bash $S/.skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh P --strict --no-recursive` prints exactly one `RESULT: PASSED`.
- [ ] T004 Commit the parent packet and each child folder on branch `identity` with a body and the folder's `Spec:` trailer, then register 116 in the parent map and parent graph metadata (`P`, `../spec.md`, `../graph-metadata.json`). Verify: `git log -1 --format=%B` carries `Spec: system/010-app-fork-improvements/116-identity-cleanup` and `git status --porcelain` is empty.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Build children in order

- [x] T005 Build child 001-relocate-fork-layer from the pre-116 freeze, moving the checkers, data and wrapper and sharing the package and filter definition (`P/001-relocate-fork-layer/`). Verify: `bash P/001-relocate-fork-layer/scripts/done-check.sh` has no automated FAIL and all 119 checker tests pass. Done 2026-12-22: child 001 is closed with its own evidence.
- [x] T006 Build child 002-rename-paths-and-files with the deterministic collision-checked path map and parity proof (`P/002-rename-paths-and-files/`). Verify: `git ls-files | grep -v '^specs/' | grep -iE 'oldname|fork' | wc -l` prints 0. Done 2026-12-22: child 002 is closed with its own evidence.
- [x] T007 Build child 003-rename-code-identifiers with the reviewed Swift symbol map, module and test filter renames and catalog anchor updates (`P/003-rename-code-identifiers/`). Verify: the renamed suites pass in both gates and no old Swift or `OLDNAME_*` identifier remains outside the rename map and historical records. Done 2026-12-22: child 003 is closed with its own evidence.
- [x] T008 Build child 004-fold-ai-elements, folding the package into the design system, deleting unused components and the test target, porting kept tests and retaining notices (`P/004-fold-ai-elements/`). Verify: `test ! -d app/ai-elements-swift` exits 0 and no app Swift or `Package.swift` mentions `AIElementsSwift` or `ai-elements-swift`. Done 2026-12-22: child 004 is closed with its own evidence.
- [x] T009 Build child 005-move-input-method, moving the three files, updating the clang build step, helper wiring, docs, catalog and skill metadata (`P/005-move-input-method/`). Verify: `ls app/native/sources/cotypist-input-method/CotypistController.m` exits 0 and the build bundles the helper. Done 2026-12-22: child 005 is closed with its own evidence.
- [x] T010 Build child 006-rename-local-code-skill, moving the agent skill into `sk-cli--skilled-transcriber/` and the code skill into `sk-code--skilled-transcriber/` at the repository root with `git mv`, renaming both, updating every referencing file, runtime skill links, root README skill links, workflow paths and parent-repo link list, adding the code skill changelog and re-running the advisor-route scenario (`P/006-rename-local-code-skill/`). Verify: `test -f sk-cli--skilled-transcriber/SKILL.md && test -f sk-code--skilled-transcriber/SKILL.md && test ! -e SKILL.md && test ! -e local-skills && test "$(git ls-files sk-cli--skilled-transcriber | wc -l | tr -d ' ')" = 111 && test "$(git ls-files sk-code--skilled-transcriber | wc -l | tr -d ' ')" = 35`, `grep -q '^name: sk-cli-skilled-transcriber$' sk-cli--skilled-transcriber/SKILL.md` exits 0 and `grep -q '^name: sk-code-skilled-transcriber$' sk-code--skilled-transcriber/SKILL.md` exits 0. Done 2026-12-22: child 006 is closed with its own evidence.
- [x] T011 Build child 007-identity-migration with the new on-disk identifiers, gated locked bootstrap, non-destructive copy, defaults per production-profile scope, Keychain, models and scratch migration, the one model source table with the 7 blocked model groups' upstream repository IDs as the named A10 exception, every former compatibility value stored on disk migrated including export footers, render-time citations, stored model selections and marker modelIDs and cleared Hugging Face model IDs, the root meeting scripts updated, the Codex OAuth originator client-side finding recorded with the provider confirmation gate before renaming, cloud sync identifiers dropped, rollback and `IdentityMigrationTests` (`P/007-identity-migration/`). Verify: `Suite "Identity migration" passed` is in both gate logs and every required migration and legacy value case has an individual pass line. Done 2026-12-22: child 007 is closed with its own evidence.
- [x] T012 Build child 008-docs-and-catalogs with the four catalog cross-links, updated docs, catalogs, playbook, active notice paths for 001 to 007, `app/maintenance/markers.json` and its matching source strings rewritten in lockstep, retired old published compatibility map and intermediate sweep (`P/008-docs-and-catalogs/`). Verify: all four checkers, `check_licenses.sh` and `check_set.py` pass and active docs carry no old active names outside the pending 009 to 012 work. Done 2026-12-22: child 008 is closed with its own evidence.
- [x] T013 Build child 009-own-download-mirror, inventorying every upstream URL and file including bare `oldname.works` and `pHequals7.github.io/oldname` with path:line, auditing model licences, giving every cleared Hugging Face repo a mirror destination in the one model source table, staging mirror release files with pinned SHA-256 checksums, pointing code and tests at the operator repo mirror, keeping the 7 blocked model groups on upstream hosts with nothing mirrored and recording the upload as an operator step (`P/009-own-download-mirror/`). Verify: the upstream host scan over app sources, scripts and tests returns no hit except the named blocked model rows and names the 7 groups, mirror checksum and manifest tests pass and the 009 done-check confirms no upload happened. Done 2026-12-22: child 009 is closed with its own evidence.
- [x] T014 Build child 010-specs-and-docs-scrub, renaming the spec folders and files whose paths carry the name, rewriting every mention across specs, changelogs, notices, licence files, READMEs, catalogs, playbooks, assets, root scripts, `.gitignore` files, `app/maintenance` and tests, reducing inherited attribution to the MIT copyright line plus permission text with no project name or `Oldname-HQ` link, keeping every other third-party notice intact, covering local working folder names and allowing only the named A10 exception in the one model source table (`P/010-specs-and-docs-scrub/`). Verify: `P/010-specs-and-docs-scrub/scripts/done-check.sh` passes both whole-tree zero-hit commands with the 7 group names listed and licence and notice legs. Done 2026-12-22: child 010 is closed with its own evidence.
- [x] T015 Build child 011-history-rewrite-plan, writing the plan with `git filter-repo`, replacement rules, backup bundle and rollback tag, pinned commit hash remap landed as one new commit on top of the rewritten head with pin-resolution verification inside the tree and in the parent AI Systems repository, `Commit-Id` trailer re-minting including the trailer-less initial commit rule and the operator force-push gate, with no rewrite executed (`P/011-history-rewrite-plan/`). Verify: the 011 done-check passes and the plan files contain every required section. Done 2026-12-22: child 011 is closed with its own evidence.
- [ ] T016 Build final child 012-retire-legacy-migration after the operator confirms the migrated library, deleting the one-time migration code, encoded legacy identity table, migration tests and fixtures, removing `IdentityMigrationTests` from `TEST_FILTERS` and the final gate line and keeping the new-identity runtime and named model source table (`P/012-retire-legacy-migration/`). Verify: `P/012-retire-legacy-migration/scripts/done-check.sh` passes the operator confirmation, deletion, no-encoded-old-names and named-exception zero-hit legs and both gates pass without the migration suite.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification and close

- [ ] T017 Run the two full gate runs for the final child 012 head, record build, gate, migration matrix, rollback, mirror, scrub, licence and render evidence in the child scratch folders (`P/012-retire-legacy-migration/scratch/` and the earlier children scratch folders). Verify: both final gate logs end `gate exit=0 seconds=<n>` with equal test counts at or above baseline and no failure line, and the `afteridentity` gate log recorded before 012 still carries `Suite "Identity migration" passed`.
- [ ] T018 Rerun the parent loop contract checks against the lane tree and confirm the four old paths are gone, the outside-spec path scan yields 0 tracked hits, both whole-tree zero-hit commands return only the named A10 blocked model rows in the one model source table and list the 7 group names, and the `afteridentity` gate log still satisfies `land-116` (`../113-loop-finish-all-open-and/scripts/verify.sh`). Verify: the loop checks print `OK plan-116`, `OK build-116` and `OK land-116` when the external logs exist, the zero-hit scans return only the named exception, otherwise record the exact missing external log in acceptance.
- [ ] T019 Port active stale done-checks and checkers in specs that name renamed files or suites, without changing their intent or history, and record the scope notes and process evidence in acceptance (`P/010-specs-and-docs-scrub/acceptance-criteria.md` and `P/012-retire-legacy-migration/acceptance-criteria.md`). Verify: `rg -n 'app/fork|scripts/fork\.sh|local-skilled-transcriber|ai-elements-swift|cotypist-input-method' specs/system/010-app-fork-improvements/115-*` returns only reviewed historical references after the 010 scrub.
- [ ] T020 Run strict validation on the parent and every child, inspect the scoped diff and confirm no unrelated file changed, then close 116 (`P`). Verify: every `validate.sh --strict --no-recursive` run prints `RESULT: PASSED` and `git status --porcelain` is empty before close.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]` with evidence and no `[B]` blocked task remains. The 009 upload stays an operator step and does not block the local plan.
- [ ] Every child `scripts/done-check.sh` has no automated FAIL and only operator manual rows stay open
- [ ] Two full gate runs pass with zero failures and equal counts for the final child 012 head, the `afteridentity` gate log recorded before 012 carries `Suite "Identity migration" passed`, and child 012 removes the migration suite from the final gate
- [ ] Both whole-tree zero-hit commands return only the named A10 blocked model rows in the one model source table and list the 7 group names, the mirror host scan is clean outside the named exception and the licence audit is recorded
- [ ] The four catalog cross-links resolve, the four checkers and `check_licenses.sh` pass, and `check_set.py` passes
- [ ] Strict validation prints `RESULT: PASSED` for the parent and all twelve children
- [ ] `land-116` path scan and old-path absence hold at the final head, child 011 holds the history rewrite plan without executing it, and child 012 records the operator migrated-library confirmation and proves no encoded old names remain
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Identifier inventory**: `identifier-inventory.json`
- **Legacy rename map**: `compatibility-map.tsv`
- **Child folders**: `001-relocate-fork-layer/` to `012-retire-legacy-migration/`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | Hard blocker | Cannot claim done until complete |
| **[P1]** | Required | Complete or get operator approval |
| **[P2]** | Optional | Can defer with a documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [ ] CHK-101 [P0] The twelve child folders exist with spec, plan, tasks, acceptance criteria, checklist, description, graph metadata and done-check
- [ ] CHK-102 [P0] The verified inventory totals, the A9 recount, the A10 named exception and the legacy rename map match the freeze heads and pass strict validation
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-110 [P0] Every rename is deterministic and collision-checked after Unicode NFC normalization and case folding
- [ ] CHK-111 [P0] No code comment names a packet, task, requirement or acceptance id and no new prose uses an em dash or semicolon
- [ ] CHK-112 [P0] Design-system components, tokens and manifest entries follow the 115 conventions and the four checkers stay at or below baseline
- [ ] CHK-113 [P0] Every former compatibility value stored on disk is migrated and stored cloud sync identifiers are dropped
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-120 [P0] `IdentityMigrationTests` with `@Suite("Identity migration")` is in `TEST_FILTERS` and passes in both gates for children 001 to 011, and child 012 removes it from `TEST_FILTERS` and the final gate after the operator confirmation
- [ ] CHK-121 [P0] All 119 checker tests pass from `scripts/checks` and the four checkers pass over the new tree
- [ ] CHK-122 [P0] The kept AI Elements markdown, icon, reasoning and response tests are ported to `TranscriberTests` and pass
- [ ] CHK-123 [P0] Two full gate runs print zero failures and equal counts at or above the recorded baseline
- [ ] CHK-124 [P0] Mirror checksum verification, mirror manifest tests, `ModelDownloadCoordinatorTests` and the no-upstream-host scan pass
- [ ] CHK-125 [P0] Child 010 and child 012 prove both whole-tree zero-hit commands return only the named A10 blocked model repository IDs in the one model source table and list the 7 group names
- [ ] CHK-126 [P1] The build, previews, packaged CLI, helper bundle, signing team, LocalVQE, disabled update feed and install recovery pass in isolation
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-130 [P0] Every migration copies non-destructively, stops on ambiguity and never weakens Keychain ACLs or exports plaintext
- [ ] CHK-131 [P0] Remote downloads come only from the operator repo mirror with pinned SHA-256 checksums, cloud stays disabled and dropped cloud identifiers never return
- [ ] CHK-132 [P0] No secret, real email address, real colleague name or private meeting content appears in a tracked file or log
- [ ] CHK-133 [P0] No release file, tag or push is uploaded by the lane and the history rewrite is planned only, force-push waiting for a fresh operator yes
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-140 [P0] Root and app catalogs carry the four reciprocal links and front matter
- [ ] CHK-141 [P0] 358 docs, 280 catalog entries and 280 playbook scenarios use new names, paths and anchors
- [ ] CHK-142 [P0] Notices, `check_licenses.sh`, `DESIGN.md`, README indexes, licence credit reduction and the retirement of the old compatibility map are done
- [ ] CHK-143 [P0] Strict validation prints `RESULT: PASSED` for the parent and every child, all twelve
- [ ] CHK-146 [P0] Child 012 deletes the migration code, encoded legacy table and tests and proves no encoded old names remain
- [ ] CHK-144 [P0] The three spec folders and 26 tracked spec paths are renamed and every mention across specs and tests is rewritten
- [ ] CHK-145 [P0] Child 011 records `git filter-repo`, replacement rules, backup bundle, rollback tag, pinned hash remap, `Commit-Id` re-minting and the operator force-push gate
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-150 [P1] Checkers live at `scripts/checks/`, data at `app/maintenance/`, checkers data and wrapper are separate from the app source
- [ ] CHK-151 [P1] Only the 116 packet folder, the parent registration lines and the app paths named in child plans change
- [ ] CHK-152 [P1] Mirror release files are staged only in scratch until the operator's fresh yes
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- Planned only. No task is ticked. Every child task, acceptance row and checklist row starts open until the build lane records observed command output and exit status.
<!-- /ANCHOR:summary -->
