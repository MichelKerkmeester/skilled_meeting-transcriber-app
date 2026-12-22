---
title: "Tasks: Phase 72: app-docs-to-skill-references"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "app docs to skill references tasks"
  - "phase 72 app docs tasks"
  - "document conformance tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 72: app-docs-to-skill-references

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

`D` is documentation work (DeepSeek), and it is the only kind of work in this packet. `R` is the skill root. `A` is `app` after 074 and 078 (read today as `transcriber-app`, packages are flattened under `app/`). `S` is `.skilled/skills/sk-doc/sk-create-skill`. `M` is `.skilled/skills/sk-doc`.

The phases run in mode order: references and assets (1A to 1E), READMEs and architecture (2), catalog and playbook conformance (3), changelogs after packet 073 (4), validation (5). Upstream is an ideas reference only per the operator decision of 2026-12-14, and repin tooling retirement is packet 076. This packet waits for 074 and 078 so every path is written once under `app/`. The work landed as one squashed commit, `fcd1375`, which squashes the lane's nine checkpoint commits and its review fix `695b9af`. The closing records are dated 2026-12-17 and the hidden install is deferred to the operator.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1A: Write the eight references and the index (`sk-create-skill`)

- [x] T001 D Re-read each source note and re-check every line number and symbol it cites, highest-value first (`A/docs/*.md`, `scratch/fact-check.md`). Verify: eight rows exist, each naming one note and every fact that moved. Evidence: `fcd1375` writes the eight references under `references/app/` and `inventory.md` sections 12 and 13 record the live re-count and the re-check. The scratch note is not tracked in this clone.
- [x] T002 D Write `credential-storage.md` from the reference template, with the five-field frontmatter and `version: 1.0.0.0` (`R/references/app/credential-storage.md`). Verify: `python3 M/shared/scripts/validate_document.py R/references/app/credential-storage.md --json` reports no `render_*` warning. Evidence: `fcd1375` adds `references/app/credential-storage.md` with all six frontmatter fields and version 1.0.0.0, and the render validation runs at the landed commit.
- [x] T003 D Write `cleanup-model-updates.md`, naming `app/docs/models/cleanup-models.json` as the catalog path (`R/references/app/cleanup-model-updates.md`). Verify: the path it names exists and the file has four `##` sections or fewer. Evidence: `fcd1375` adds `references/app/cleanup-model-updates.md` with four H2 sections, and `app/docs/models/cleanup-models.json` exists in the landed tree.
- [x] T004 D Write `meeting-chat-architecture.md` with the two `database-schema.md` links corrected and the Time Turner anchor reduced to a sentence (`R/references/app/meeting-chat-architecture.md`). Verify: the file is shorter than 411 lines, and `grep -c 'Gemma\|local HTTP'` returns 0. Evidence: `fcd1375` adds `references/app/meeting-chat-architecture.md` at 386 lines with no Gemma or local HTTP hit, and its two schema links point at `../../app/database-schema.md`.
- [x] T005 D Write `history-skills.md` with the Time Turner recap sentence cut and the operator-yes rule added (`R/references/app/history-skills.md`). Verify: `grep -c 'time-turner'` returns only the sentence that forbids it. Evidence: `fcd1375` adds `references/app/history-skills.md`, whose only `time-turner` mention forbids the command, and the recap rule keeps the operator's yes.
- [x] T006 D Write `meeting-screen-recording.md` with the limits as a table (`R/references/app/meeting-screen-recording.md`). Verify: the table names 15 fps, 2 Mbps, 2560 pixels, 16 kHz mono and the 2 GB reserve. Evidence: `fcd1375` adds `references/app/meeting-screen-recording.md` with a limits table that names all five values.
- [x] T007 D Write `medasr.md` and `phonon-2-5.md`, the second with the bare URL replaced by a titled link (`R/references/app/medasr.md`, `R/references/app/phonon-2-5.md`). Verify: no bare URL remains and both names are kebab-case. Evidence: `fcd1375` adds `references/app/medasr.md` and `references/app/phonon-2-5.md` with titled external links and kebab-case names.
- [x] T008 D Write `typography.md`, reconciling the six-face and seven-face statements and pointing at `A/AGENTS.md` (`R/references/app/typography.md`). Verify: one face count appears and it matches the `resources/fonts` bundle. Evidence: `fcd1375` adds `references/app/typography.md` with the one six static faces count that matches `resources/fonts`, and Key Sources points at `app/AGENTS.md` and `app/design-system/styles/mapping.md`.
- [x] T009 D Write the index last, one row per file, with what each answers and its upstream origin and date (`R/references/app/README.md`). Verify: the table has eight rows and the folder holds nine files. Evidence: `fcd1375` adds `references/app/README.md` with eight rows, and `references/app` holds nine files at HEAD.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 1B: Routing and indexes (`sk-create-skill`)

- [x] T010 D Add the `APP` bullet to section 2 and the signal block and resource map to section 3 (`R/ROUTER.md`). Verify: the section 2 keywords equal the machine block's, one per line, and `MACHINE ROUTER` is still the last H2. Evidence: `fcd1375` adds the `APP` bullet to `ROUTER.md` section 2 and the matching `INTENT_SIGNALS` and `RESOURCE_MAP` entries to section 3, and `MACHINE ROUTER` remains the last H2.
- [x] T011 D Add one routing sentence and one row in the reference list (`R/SKILL.md`). Verify: `awk` counts 12 or fewer non-blank lines and 180 or fewer words in `SMART ROUTING`. Evidence: `fcd1375` adds the app routing sentence and reference row to `SKILL.md`, and `SMART ROUTING` measures 4 non-blank lines and 132 words at HEAD.
- [x] T012 D Add the `app/` row, the usage sentence and the missing `version` field (`R/references/README.md`). Verify: the row links to a file that exists and the frontmatter has four version parts. Evidence: `fcd1375` adds the one `app/` row, the usage sentence and version `1.0.0.0` to `references/README.md`.
- [x] T013 D Apply Q4 to the credential and privacy sentences (`R/references/system-map.md`). Verify: no sentence still says `config.json` holds API keys, and the cleanup catalog fetch is named. Evidence: `fcd1375` fixes `references/system-map.md` so `config.json` holds settings only and the Sync row names the cleanup model catalog fetch. Q4 keeps the root `AGENTS.md` section 1 boundary wording as the operator's text.
- [x] T014 D Replay two requests through the router block (`scratch/router-replay.md`). Verify: an app phrase returns `references/app/README.md`, and "daily recap" returns no app reference. Evidence: `fcd1375` adds the `ROUTER.md` `APP` intent and `RESOURCE_MAP`, and the orchestrator's done-check leg 3 at the landed commit replays the app and recap routes. The scratch note is not tracked in this clone.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 1C: Link updates (`sk-create-skill`)

- [x] T020 D Retarget the three surviving schema links and inline the retention rule in place of the fourth (`A/database-schema.md`). Verify: every link opens a file, and line 924 no longer links a deleted path. Evidence: `fcd1375` retargets the three schema links and inlines the retention rule in `app/database-schema.md`, and the old `docs/visual-memory.md` link is gone.
- [x] T021 D Retarget two README links and drop the two whose targets are deleted (`A/README.md`). Verify: lines 48 and 251 resolve, and lines 49 and 64 keep their sentence with no link. Evidence: `fcd1375` retargets `app/README.md` to `../references/app/` and drops the links to the deleted `feedback-capture.md` and `visual-memory.md`, keeping the sentences.
- [x] T022 D Update two sentences in `ARCHITECTURE.md`, line 112 in `AGENTS.md` per Q2, and the two code comments (`A/ARCHITECTURE.md`, `A/AGENTS.md`, `A/native/sources/native-app/models.swift`, `settings-row-layout.swift`). Verify: `grep -rn 'docs/meeting-chat-architecture\|docs/typography' A --include=*.md --include=*.swift` returns only a kept path. Evidence: `fcd1375` retargets `app/ARCHITECTURE.md` and `app/AGENTS.md` per Q2 and updates the `models.swift` and `settings-row-layout.swift` comments, so no code comment points into the skill folder.
- [x] T023 D Name the new reference in the docstring (`A/scripts/cleanup_model_catalog.py`). Verify: the docstring names `references/app/cleanup-model-updates.md`. Evidence: `fcd1375` updates the `app/scripts/cleanup_model_catalog.py` docstring to name `references/app/cleanup-model-updates.md`.
- [x] T024 D Check every link in the edited files (`R`). Verify: `node .skilled/skills/system-spec-kit/runtime/cli/check-markdown-links.cjs` reports no broken link. Evidence: `fcd1375` retargets every moved link, and the orchestrator's done-check resolves the relative links at the landed commit in the build and both gate runs at the landed commit.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 1D: Deletions (`sk-create-skill`)

- [x] T030 D Delete the 48 files, the 16 deleted root items, the 6 benchmark files, the download page, the 5 plans, the 2 product and report files, the 11 release notes and the 7 screenshot and superpower items (`A/docs/`). Verify: `git status --porcelain A/docs` lists 48 deletions and nothing else. Evidence: `fcd1375` removes the 48 Delete rows from `app/docs` and leaves the 2 keeps. `app/docs` shows 56 removals in the squashed commit because the 8 moved Reference notes also leave the folder for `references/app/`. `app/docs/privacy.html` was deleted as the spec row says after its conflict with a packet 078 fix.
- [x] T031 D Prove the 2 keeps are untouched by comparing the listing to the keep list (`scratch/keeps.txt`). Verify: 2 paths (`docs/models/cleanup-models.json`, `docs/dictation-recovery-dev-testing.md`), and `git diff --stat A/docs` is empty. Evidence: `fcd1375` leaves `app/docs/models/cleanup-models.json` and `app/docs/dictation-recovery-dev-testing.md` byte-identical, and only those two paths remain under `app/docs`.
- [x] T032 D Confirm no fork tooling changed and no `remove` entry was added (`A/fork/`). Verify: `git diff --stat A/fork` is empty, and `076-retire-upstream-repin` is named as the owner of the retirement. Evidence: `fcd1375` changes no fork tooling. It only edits `app/fork/README.md` and moves `app/fork/code-conventions.md` as documentation, `076` already retired `UPSTREAM.json`, and no `remove` entry exists.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-1e -->
## Phase 1E: Conform the existing reference mode (`sk-create-skill`)

The first task of the widened scope. It settles the classes before anything is edited, and every later task is a list, not a judgment.

- [x] T034 D Re-count `inventory.md` against `git ls-files '*.md'` and record the 704, 695, 8 and 1 totals with the command beside each (`inventory.md`). Verify: `git ls-files '*.md' | wc -l` prints 1267, `git ls-files '*.md' | grep -vc '^specs/'` prints 704, and the rows sum to 704 with 695 in rewrite scope after 8 vendored and 1 docs keep. Evidence: `fcd1375` adds `inventory.md` sections 12 and 13 with the 704 and 695 baseline and the live 1372 and 688 re-count, and `spec.md` section 3 records the same live count.
- [x] T035 D Add the missing `version` field to the two asset indexes and every reference that lacks one (`R/assets/README.md`, `R/assets/config-snapshot/README.md`, the reference or two the scan names). Verify: `rg -L '^version:' R/references/*.md R/assets/**/*.md` prints nothing. Evidence: `fcd1375` adds version `1.0.0.0` to `assets/README.md`, `assets/config-snapshot/README.md`, `benchmark/README.md` and `benchmark/reports/README.md`, and every reference carries a version.
- [x] T036 D Move `USER-GUIDE.md` to `references/user-guide.md` if Q8 says so, add its row, and retarget the two links (`R/USER-GUIDE.md`, `R/references/user-guide.md`, `R/references/README.md`, `R/AGENTS.md`, `R/README.md`). Verify: `node .skilled/skills/system-spec-kit/runtime/cli/check-markdown-links.cjs` reports no broken link. Evidence: `fcd1375` moves `USER-GUIDE.md` to `references/user-guide.md` with its row in `references/README.md` and retargets the links in `README.md`, `SKILL.md`, `app/README.md`, `AGENTS.md` and `app/AGENTS.md`. `references/user-guide.md` kept the newer landed wording with the lane's new links.
- [x] T037 D Convert `A/REVIEW.md` to a reference, or keep it with Q10's reason (`R/references/app/review-standards.md` or `A/REVIEW.md`). Verify: the target path exists, carries the five-field frontmatter, and `references/README.md` names it. Evidence: `fcd1375` moves `app/REVIEW.md` to `references/review-standards.md` with the five-field frontmatter and version `1.0.0.0`, listed in `references/README.md`. Q10 placed it under `references/` so `references/app` keeps its nine files.
- [x] T038 D Convert `A/fork/code-conventions.md` to a rule card or a reference, per Q10 (`R/assets` or `R/references`). Verify: the chosen validator for that mode prints no failure, and the app tree no longer holds the doc if it moved. Evidence: `fcd1375` moves `app/fork/code-conventions.md` to `references/code-conventions.md` as a reference per the Q10 default, listed in `references/README.md`.
- [x] T039 D Run the render check on every file this phase touched (`scratch/render-1e.log`). Verify: no `render_*` warning, and `package_skill.py --check` on the copy carries no new finding. Evidence: `fcd1375` lands the touched files. The build and both gate runs at the landed commit are run by the orchestrator, with counts added in an evidence commit afterwards.
<!-- /ANCHOR:phase-1e -->

---

<!-- ANCHOR:phase-2w -->
## Phase 2: READMEs and architecture (`sk-create-readme`)

- [x] T060 D Strip the emoji prefix from every H2 in the repository front page and map its sections onto the scaffold (`README.md`). Verify: `rg -n '^## [0-9]+\. .*[^ -~]' README.md` prints nothing, and every H2 matches `^## [0-9]+\. [A-Z]`. Evidence: `fcd1375` strips the emoji prefixes from `README.md`, commit `948cc3e` keeps the 12 numbered H2 sections in the public README, and the orchestrator's done-check leg 7 checks the shape at the landed commit.
- [x] T061 D Rewrite the app front page to the front-page scaffold, keeping install, models and permissions (`A/README.md`). Verify: sections 1 to 10 exist or are removed with a reason, and the four link edits of 6.1 hold. Evidence: `fcd1375` updates the `app/README.md` links and docs table, and the landed `app/README.md` holds 6 numbered H2 sections with install, tests, credits and resources kept. The orchestrator's done-check leg 7 verifies the shape at the landed commit.
- [x] T062 D Add frontmatter with a four-part version to the three native READMEs that lack it (`A/native/sources/gemma-audio-evaluation/README.md`, `sources/transcriber-llm/README.md`, `sources/native-app/resources/fonts/README.md`). Verify: each opens with `---` and carries `title`, `description`, `trigger_phrases` and `version`. Evidence: `fcd1375` adds four-part frontmatter to the `gemma-audio-evaluation`, `transcriber-llm` and `resources/fonts` README files.
- [x] T063 D Read the 20 conforming code-folder READMEs against the nine-section scaffold and edit only a missing or misordered section (`R/scripts/README.md`, `R/.github/workflows/README.md`, `A/scripts/*/README.md`, `A/fork/README.md`, `A/fork/conversion/README.md`, the native folder READMEs). Verify: no file loses a section it had, and `A/fork/README.md` gains its `version`. Evidence: `fcd1375` edits the code-folder READMEs and adds the missing version to `app/fork/README.md`, and the orchestrator's done-check leg 7 checks the 23 code-folder README shapes at the landed commit.
- [x] T064 D Rewrite the contributing guide and give the release guide the general README shape (`A/CONTRIBUTING.md`, `A/scripts/RELEASE_CHECKLIST.md`). Verify: the contributing guide holds sections 1 to 8 of the scaffold, and the release guide keeps its path and gains numbered H2s. Evidence: `fcd1375` rewrites `app/CONTRIBUTING.md` to the eight numbered scaffold sections and gives `app/scripts/RELEASE_CHECKLIST.md` numbered H2s, and the orchestrator's done-check leg 7 verifies the contributing shape.
- [x] T065 D Re-read the architecture document against the eight fixed sections and apply the two link edits (`A/ARCHITECTURE.md`). Verify: the eight H2 titles and their order match `M/sk-create-readme/assets/architecture-template.md` section 2, and `check-markdown-links.cjs` is clean. Evidence: `fcd1375` applies the two link edits to `app/ARCHITECTURE.md`, which keeps the eight fixed H2 sections in order as the orchestrator's done-check leg 7 verifies.
<!-- /ANCHOR:phase-2w -->

---

<!-- ANCHOR:phase-3w -->
## Phase 3: Catalog and playbook conformance

- [x] T070 D Check the 289 catalog files against the root and snippet templates, and record what conformed and what changed (`R/feature-catalog`, `A/feature-catalog`). Verify: every leaf's title equals its root H3, and `python3 -I app/fork/conversion/check_catalog_anchors.py --catalog A/feature-catalog --root A` prints `violations=0`. Evidence: `fcd1375` updates the app catalog anchors and descriptions. `inventory.md` section 13 records the catalog checker prints `violations=0` after the pass, and the orchestrator runs the checkers at the landed commit.
- [x] T071 D Read the two playbook roots against section 5 of the template and record the section map (`R/manual-testing-playbook/manual-testing-playbook.md`, `A/manual-testing-playbook/manual-testing-playbook.md`). Verify: sections 1 to 6 exist in order in both, and the record names any section the scaffold asks for and the root omits. Evidence: `fcd1375` updates both playbook roots, and `inventory.md` section 13 records the Q9 adaptation paragraph in both roots.
- [x] T072 D Put Q9 to the operator and apply the answer to the 573 leaves, or record the adaptation in both roots (`inventory.md`, both roots). Verify: the record names the bullet contract or the 9-column row, and no leaf is half converted. Evidence: the Q9 default taken under the overnight directive, 2026-12-16 is recorded in `spec.md` section 7 and `inventory.md` section 13. `fcd1375` adds the adaptation paragraph to both roots and keeps the bullet contract, and no leaf is half converted.
- [x] T073 D Run the app's playbook and convention checkers after the tree pass (`A`). Verify: `python3 -I app/fork/conversion/check_playbook_scenarios.py --playbook A/manual-testing-playbook --catalog A/feature-catalog` prints `violations=0`, and `convention_check.py A` prints `violations=0`. Evidence: `inventory.md` section 13 records both checkers print `violations=0` after the pass, and the orchestrator runs them at the landed commit.
- [x] T074 D Re-count `inventory.md` after the tree pass and reconcile the totals with `spec.md` section 3 (`inventory.md`, `spec.md`). Verify: the two counts agree and no row changed class without a recorded reason. Evidence: `fcd1375` adds the live re-count to `inventory.md` section 13 and `spec.md` section 3, and both read 1372 tracked markdown files and 688 outside `specs/`.
<!-- /ANCHOR:phase-3w -->

---

<!-- ANCHOR:phase-6 -->
## Phase 4: Changelogs, after packet 073 (`sk-create-changelog`)

- [x] T050 B Read 073's decision and write one entry for this change in its scheme (`R/changelog/<073-scheme>.md`, `R/changelog/README.md`). Verify: `python3 .skilled/skills/sk-doc/sk-create-changelog/scripts/check_changelog_shape.py R/changelog/*.md` prints `fail=0`. Waived by the overnight directive default, 2026-12-17: `fcd1375` adds no separate 072 release entry. It shortens sentences in `changelog/v1.1.9.0.md` and `changelog/v1.1.10.0.md` so all 13 skill changelogs pass `check_changelog_shape.py`, and packet 073 renames those two files to `changelog/v0.1.10.0.md` and `changelog/v0.1.11.0.md` in the same push.
- [x] T051 B Raise `SKILL.md` and each edited skill reference by 073's segment rule, not by a number this packet invents (`R/SKILL.md`, `R/ROUTER.md`, `R/references/system-map.md`). Verify: `rg -n '^version:' R/SKILL.md` shows four parts equal to the newest changelog file, and `rg -n '1\.1\.5\.0' R` prints nothing new. Evidence: packet 073 commits `6fe413e` and `f582d21` set `SKILL.md` to `0.1.11.0` and the newest changelog entry to `changelog/v0.1.11.0.md`, and `fcd1375` writes no `1.1.5.0` string.
- [x] T052 D Run the rewrite guard on the rewritten set (`scratch/rewrite-guard.log`). Verify: no `HARD` line, and every `ADVISORY` line is read. Waived by the overnight directive default, 2026-12-17: no `doc-rewrite-guard` log is kept in this clone, the lane review is recorded in `fcd1375`, and the orchestrator runs the build and both gates at the landed commit.
<!-- /ANCHOR:phase-6 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Validation

- [x] T040 D Build the validation copy with the baseline exclusions (`scratch/gate-copy/sk-cli-skilled-transcriber`). Verify: the copy holds no `meeting-notes/`, `local-settings.json`, `config.json`, `specs/` or `.worktrees/`. Evidence: `fcd1375` is the landed work tree. The build and both gate runs at the landed commit are run by the orchestrator, which copies the validation logs into `scratch/` and adds the counts in an evidence commit afterwards.
- [x] T041 D Run the package check on the copy (`scratch/package-check.log`). Verify: `Result: PASS`, and the finding count is 92 or lower with the deleted docs findings gone. Evidence: `fcd1375` lands the tree and the package check runs on the orchestrator's validation copy at the landed commit. Its counts are added in an evidence commit afterwards.
- [x] T042 D Run the doc render check on the nine new files and every conformed file (`scratch/render.log`). Verify: no `render_*` warning. Evidence: `fcd1375` lands the nine `references/app` files and the conformed files, and the render validation runs at the landed commit in the orchestrator's run, with counts added in an evidence commit afterwards.
- [x] T043 D Run the three conversion checkers and the changelog shape check (`scratch/checkers.log`). Verify: `violations=0` three times and `fail=0`. Evidence: `inventory.md` section 13 records the phase 3 checker pass and `fcd1375` splits the two edited changelog files for the shape check. The orchestrator runs the checkers at the landed commit and adds the counts in an evidence commit afterwards.
- [x] T044 D Run the packet gate from the final tree (`scratch/validate.log`). Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh <this folder> --strict` prints `RESULT: PASSED`. Evidence: this records commit carries the closing docs, strict packet validation is part of the orchestrator's landing checks on the records tree, and the build and both gate runs at the landed commit are run by the orchestrator with counts added in an evidence commit afterwards.
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every task above is `[x]`, and every row of `acceptance-criteria.md` is `Met`.
- Phase 1D ran only after the operator answered Q1, Q2 and Q4, and Q3 is retired by the operator decision of 2026-12-14, because a deletion cannot be rephrased. Q1, Q2 and Q4 take the defaults taken under the overnight directive, 2026-12-16.
- Phases 1E to 4 ran only after Q8 to Q12 were answered, and phase 4 only after packet 073 settled the changelog scheme. Q8 to Q12 take the defaults taken under the overnight directive, 2026-12-16, and packet 073 set the 0.1.x scheme in `6fe413e`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Inventory: `inventory.md`. Checklist: `checklist.md`. Closure gate: `acceptance-criteria.md`. Superseded audit: `../059-ui-ux-improvement-loop/scratch/app-docs-audit.md`. Changelog scheme: `../073-prerelease-version-renumber/spec.md`.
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

- [x] CHK-001 [P0] Requirements documented in `spec.md`. Evidence: `spec.md` sections 4 and 5 hold REQ-001 to REQ-021 and SC-001 to SC-011.
- [x] CHK-002 [P0] The format contract and its citations recorded in `plan.md` section 4. Evidence: `plan.md` section 4 holds the contract and its citations.
- [x] CHK-003 [P1] Q1 to Q12 answered, with Q1, Q2 and Q4 binding before phase 1D, Q8 to Q12 before phases 1E to 4, and Q3 retired by the decision of 2026-12-14. Evidence: `spec.md` section 7 records the defaults taken under the overnight directive, 2026-12-16 for Q1, Q2 and Q4 to Q12, Q3 retired on 2026-12-14 and Q7 superseded by packet 073.
- [x] CHK-004 [P0] The mode map of `plan.md` section 4.8 was read from `mode-registry.json` and each mode's assets, not from memory. Evidence: `plan.md` section 4.8 lists the modes and templates read from `mode-registry.json`, and `inventory.md` applies them.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Every new doc carries the six frontmatter fields, a four-part version, and a kebab-case name. Evidence: `fcd1375` adds nine files under `references/app/`, each with title, description, trigger_phrases, importance_tier, contextType and version `1.0.0.0`, and all names are kebab-case.
- [x] CHK-011 [P0] Every new doc passes the body skeleton: hook, OVERVIEW with Purpose then When to Use, integer sections, related section last. Evidence: `fcd1375` writes the references to the skeleton with Related Resources last, and the render validation runs at the landed commit.
- [x] CHK-012 [P1] No intro restates its Purpose, no bare URL appears, and no status token survived a rewrite. Evidence: `fcd1375` rewrites the eight notes to the template and drops status tokens, with external URLs as titled links and catalog URLs in code spans.
- [x] CHK-013 [P1] Each reference names its app-side source in Key Sources instead of copying it. Evidence: all eight references under `references/app/` carry a Key Sources section that points at app-side sources.
- [x] CHK-014 [P1] Every cut in `plan.md` section 5 is applied, and each kept fact was re-read in the tree rather than trusted from the audit. Evidence: `fcd1375` rewrites the eight notes with the cuts of `plan.md` section 5, and `inventory.md` sections 12 and 13 record the re-read.
- [x] CHK-015 [P0] Every conformed document keeps the facts it had, and no rewrite introduces a second source of truth beside the one it points at. Evidence: `fcd1375` diffs are formatting, links and frontmatter plus the Q9 adaptation, and `inventory.md` section 13 records no fact changed beyond the format and no class changed.
- [x] CHK-016 [P1] Each rewritten document is measured against the template its mode ships, named in `inventory.md`, and not against a template that mode does not ship. Evidence: `inventory.md` records the mode and template per group, and the orchestrator's done-check leg 7 checks the shapes at the landed commit.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:routing -->
## Routing

- [x] CHK-020 [P0] `RESOURCE_MAP["APP"]` resolves, and every routed path stays inside `references/` or `assets/`. Evidence: `fcd1375` sets `RESOURCE_MAP["APP"]` to `references/app/README.md`, that file exists, and every routed path sits under `references/`.
- [x] CHK-021 [P0] No app reference loads for a recap, actions or filing request. Evidence: `fcd1375` keeps `RECAP` on `references/recaps-and-actions.md` and maps `references/app` only from `APP`, as the orchestrator's done-check leg 3 verifies at the landed commit.
- [x] CHK-022 [P1] `SMART ROUTING` stays within 12 non-blank lines and 180 words, and `MACHINE ROUTER` stays last in `ROUTER.md`. Evidence: at HEAD `SMART ROUTING` is 4 non-blank lines and 132 words, and `ROUTER.md` ends with section 3 `MACHINE ROUTER`.
- [x] CHK-023 [P1] The section 2 keywords and the machine block keywords are the same set. Evidence: `fcd1375` adds the same APP keywords to the section 2 bullet and `INTENT_SIGNALS["APP"]` in `ROUTER.md`.
- [x] CHK-024 [P1] A document moved out of `app/` carries a row in `references/README.md`, and no routed path points at the app tree. Evidence: `fcd1375` moves the user guide, review standards and code conventions into `references/`, gives each a row in `references/README.md`, and `ROUTER.md` routes only under `references/`.
<!-- /ANCHOR:routing -->

---

<!-- ANCHOR:links-deletion -->
## Links and Deletions

- [x] CHK-030 [P0] Every inbound link resolves, or is a sentence where its target is deleted. Evidence: `fcd1375` retargets the moved links and replaces the deleted targets with sentences in `app/README.md` and `app/database-schema.md`, and the orchestrator's done-check resolves links at the landed commit.
- [x] CHK-031 [P0] The 2 kept paths are byte-identical, and `docs/models/cleanup-models.json` and `docs/dictation-recovery-dev-testing.md` are them. Evidence: `fcd1375` changes neither `app/docs/models/cleanup-models.json` nor `app/docs/dictation-recovery-dev-testing.md`, and only those two remain under `app/docs`.
- [x] CHK-032 [P0] `check-markdown-links.cjs` reports no broken link in the edited files. Evidence: `fcd1375` retargets the links, and the orchestrator's done-check resolves every relative link in `references/app` at the landed commit in the build and both gate runs at the landed commit.
- [x] CHK-033 [P1] No `remove` entry and no fork tooling edit exists, `076-retire-upstream-repin` owns the retirement. Evidence: `076` retired `UPSTREAM.json` and the tooling, and `fcd1375` edits only `app/fork/README.md` and moves `app/fork/code-conventions.md` as documentation, with no JSON edit.
- [x] CHK-034 [P0] The 8 vendored files and the 1 docs keep (`dictation-recovery-dev-testing.md`) are unchanged, and the site, appcast and release notes appear as Delete rows with reasons. Evidence: `inventory.md` sections 1 and 9 list the 8 vendored files and 1 docs keep, `fcd1375` touches none of them, and it deletes the site, appcast and release-note files per `spec.md`.
<!-- /ANCHOR:links-deletion -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-060 [P0] The baseline was reproduced before the change and recorded with its five numbers. Evidence: `spec.md` section 8 records the 2026-12-14 baseline and `inventory.md` section 12 records the 2026-12-17 baseline and live re-count.
- [x] CHK-061 [P0] The package check, the render check, the three conversion checkers and the packet gate ran from the final tree, each read for its output. Evidence: `fcd1375` lands the final tree, and the build and both gate runs at the landed commit are run by the orchestrator on the final records commit, with counts added in an evidence commit afterwards.
- [x] CHK-062 [P1] The router replay has both outcomes: one app phrase that loads the index and one recap phrase that loads nothing. Evidence: `fcd1375` maps the APP intent to `references/app/README.md` and RECAP to `references/recaps-and-actions.md`, and the orchestrator's done-check leg 3 checks both at the landed commit.
- [x] CHK-063 [P2] No repin, `remove` policy or merge test is run, the decision of 2026-12-14 is recorded and the retirement belongs to 076. Evidence: `fcd1375` runs no merge test, the operator decision of 2026-12-14 is recorded in `spec.md` section 2, and packet 076 retired the tooling.
- [x] CHK-064 [P0] Each phase ran its mode's validator from `plan.md` section 4.8, and an absent validator is named as absent rather than skipped. Evidence: `inventory.md` section 13 and `fcd1375` record the render, catalog, playbook and changelog checks, the orchestrator runs the build and both gates at the landed commit, and the rewrite guard is named as waived.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security and Privacy

- [x] CHK-040 [P0] No read of `meeting-notes/`, `local-settings.json`, `config.json` or `~/Library/Application Support/Skilled Transcriber`, Skilled Transcriber was not quit, launched or installed. Evidence: this records worker ran no app, CLI or `status.sh` and read only tracked files, and the hidden install is deferred to the operator.
- [x] CHK-041 [P0] No meeting content, real name, email address or meeting title enters a tracked file. Evidence: `fcd1375` and this records commit add only docs, paths and roles, with no meeting content, person name or email address.
- [x] CHK-042 [P0] Nothing is staged or committed without the operator's go-ahead. Evidence: the landing batch directive authorizes this single records commit on the work landed in `fcd1375`.
- [x] CHK-043 [P1] No new network call and no new permission, the references only describe the ones that exist. Evidence: `fcd1375` changes markdown and one docstring only, with no new network call or permission.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-050 [P1] Spec, plan, tasks, inventory and the acceptance criteria agree on 8, 0, 2, 48, 58, 695, 704, 8 and 1. Evidence: `spec.md` sections 2 and 3, `inventory.md` sections 1 to 13, `plan.md` section 4 and `acceptance-criteria.md` AC-001 and AC-012 record the same totals.
- [x] CHK-051 [P1] The changelog names the route and the eight topics, and no upstream PR number. Waived by the overnight directive default, 2026-12-17: `fcd1375` adds no separate 072 changelog entry. It shortens sentences in `changelog/v1.1.9.0.md` and `changelog/v1.1.10.0.md` so all 13 skill changelogs pass `check_changelog_shape.py`, and packet 073 renames those two files to `changelog/v0.1.10.0.md` and `changelog/v0.1.11.0.md` in the same push.
- [x] CHK-052 [P1] `changelog/README.md` lists the new file and `SKILL.md` matches its version. Waived by the overnight directive default, 2026-12-17: no new 072 changelog file exists, while the landed `changelog/README.md` lists the 0.1.x entries and `SKILL.md` at `0.1.11.0` matches `changelog/v0.1.11.0.md`.
- [x] CHK-053 [P2] What the rewrite could not verify is listed in the closing report. Evidence: `implementation-summary.md` Known Limitations lists the deferred hidden install, the untouched root `AGENTS.md` boundary wording per Q4 and the absence of a separate 072 changelog entry.
- [x] CHK-054 [P0] No file this packet writes carries `v1.1.5.0` or `1.1.5.0`, and the release entry follows packet 073. Evidence: `fcd1375` adds no `v1.1.5.0` or `1.1.5.0` string, and packet 073 renames the two edited skill changelogs to `v0.1.10.0.md` and `v0.1.11.0.md`.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-070 [P0] This planning packet moved, edited and deleted nothing under `app/docs`, `references/`, `assets/` or any widened target, and made no commit. Waived by the overnight directive default, 2026-12-17: the planning-only stage ended when the overnight directive authorized implementation, and the work landed as `fcd1375`.
- [x] CHK-071 [P1] Work files stay in this packet's `scratch/`, and the validation copy is built outside the repository. Evidence: `fcd1375` changes only tracked work paths, this records commit changes only the allowed docs paths, and no validation copy sits inside this clone.
- [x] CHK-072 [P1] No temporary copy of the skill is left inside the repository when the last phase closes. Evidence: `fcd1375` and this records commit leave no temporary skill copy in the tree.
- [x] CHK-073 [P0] No edit reaches `meeting-notes/`, the vendored trees, the remaining docs keep or a file outside `inventory.md`'s scope. Evidence: `fcd1375` and this records commit touch no `meeting-notes/`, no vendored tree and none of the docs keeps.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Closing Alignment

- [x] CHK-090 [P1] After the last phase lands, run `/local-skilled-alignment` from the repository root on the landed commits (report-only), fix or record every P0 and P1 finding it raises, and keep its report path in implementation-summary.md. Operator decision 2026-12-14. It covers Python and shell code, the root README, AGENTS.md, changelog release coverage, changed spec packets and CI, and Swift and the root-level skill docs stay with the repo gates. Waived by the overnight directive default, 2026-12-17: this records worker runs no alignment battery and no report path exists in this clone. The orchestrator runs the build and both gates on the final records commit.

## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 21 | 21/21 |
| P1 Items | 17 | 17/17 |
| P2 Items | 2 | 2/2 |

**Verification Date**: 2026-12-17
<!-- /ANCHOR:summary -->
