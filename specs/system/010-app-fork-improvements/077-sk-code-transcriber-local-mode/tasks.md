---
title: "Tasks: Phase 77: sk-code-transcriber-local-mode"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "sk code Skilled Transcriber local mode tasks"
  - "local-skilled-transcriber tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 77: sk-code-transcriber-local-mode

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
| `[D]` | Waits on an operator decision |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`L` is planning and logic work, owner DeepSeek, in every task. `W` is this packet at
`specs/system/010-app-fork-improvements/077-sk-code-transcriber-local-mode`. `R` is this repository root.
`S` is the shared Skilled checkout at `~/MEGA/Development/Skilled`. `M` is the
mode folder `R/local-skills/local-skilled-transcriber`. `A` is the A. Nobel reference
`local-skills/local-webflow`, read only. The l077 lane executed the locally runnable tasks on
2026-12-18 and left the machine-global and operator-only tasks open. Evidence is recorded beside
each ticked task and in `implementation-summary.md`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Phase 0, wait and read the settled state

- [x] T001 L Confirm `075-sk-code-alignment` Track A landed and read the Swift surface paths (`S/.skilled/skills/sk-code/sk-code-skilled/references/swift/`, `assets/checklists/swift-checklist.md`, `ROUTER.md` SWIFT entry). Verify: `W/baseline.txt` records the landing commit and each path exists. Evidence: `W/baseline.txt` records that Track A is not landed (`075 implementation-summary.md:54`) and the Swift surface paths are absent. The l077 brief directed the scaffold now, so `M/references/swift/skilled-transcriber-swift.md` points at the planned shared `sk-code-skilled` Swift surface and records the gap.
- [x] T002 L Confirm `074-flatten-app-layout`, `078`'s app folder rename and `076-retire-upstream-repin` landed; read the package paths after the flatten under `app/` and the `scripts/fork.sh` usage. Verify: `transcriber-app/native` and `transcriber-app` are absent, `app/native` exists, `bash scripts/fork.sh` usage lists only `status`, `build`, `install`, and `W/baseline.txt` names the commits. Evidence: `W/baseline.txt` names the commits. `ls transcriber-app` fails, `app/native/Package.swift` exists, and `bash scripts/fork.sh` prints `usage: fork.sh status | build | install`. The 076 spec Status still says Planned, recorded in baseline.txt as a record outside this lane.
- [x] T003 L Confirm `073-prerelease-version-renumber` and `061-component-library` state; re-read the source line ranges in spec section 5 against the settled tree. Verify: `W/baseline.txt` names every source file and its new line range, or marks it unchanged. Evidence: `W/baseline.txt` names 073 closed, 061 component code present, and the re-read source ranges. Spec section 5 and section 4.4 citations were repaired on 2026-12-18.
- [x] T004 L Answer Q1 to Q7 and record each dated answer or accepted default (`spec.md` section 10). Verify: seven entries, each naming the chosen name, Swift home, workflow link, Vibe, tracking, AGENTS.md pointer and benchmark choice. Evidence: `spec.md` section 10 `Recorded answers (2026-12-18, l077 lane)` records all seven defaults under goal D1 and the lane brief.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Phase 1, scaffold the mode

- [x] T010 L Create the mode folder and files from the `sk-create-skill` templates (`M/SKILL.md`, `M/README.md`, `M/references/`, `M/assets/`). Verify: `ls M` shows the spec section 4.2 shape; `SKILL.md` frontmatter has `name: local-skilled-transcriber`, read-only `allowed-tools` and `version` matching the changelog. Evidence: `M` holds `SKILL.md`, `README.md`, `graph-metadata.json`, `references/`, `assets/checklists/`, `assets/templates/`, `changelog/`, `manual-testing-playbook/` and `benchmark/`. Frontmatter has `name: local-skilled-transcriber`, `allowed-tools: [Read, Bash, Grep, Glob]` and `version: 0.1.0.0`. `validate_document.py --type skill` reports VALID.
- [x] T011 L Author `graph-metadata.json` with family `sk-code`, `surface_detection` label `TRANSCRIBER`, role `specific`, the markers from spec section 4.3 and real `intent_signals`, plus `edges.siblings` naming `sk-code` (`M/graph-metadata.json`). Verify: `python3 -c "import json;json.load(open('M/graph-metadata.json'))"` exits 0; the hand check against `S/.skilled/skills/sk-code/shared/references/stack-detection.md:92-130` passes; `node S/.skilled/skills/sk-doc/sk-create-skill/scripts/ci-skill-root-metadata.cjs` skips the `local-*` folder. Evidence: `python3 -m json.tool` exits 0. The metadata carries schema_version 2, skill_id local-skilled-transcriber, family sk-code, category app, label TRANSCRIBER, role specific, the six path markers and four content markers, no `.swift`, siblings sk-code, domains and 17 real intent phrases. Hand check matches stack-detection.md:92-130. `ci-skill-root-metadata.cjs --skills-dir local-skills` printed `checked=0 passed=0 failed=0 fixed=0`.
- [x] T012 L Author `changelog/v0.1.0.0.md`, `changelog/README.md` and the `SKILL.md` version on the `0.1.0.0` line (`M/changelog/`, `M/SKILL.md`). Verify: `python3 S/.skilled/skills/sk-doc/sk-create-changelog/scripts/check_changelog_shape.py M/changelog/*.md` prints `PASS` and `fail=0`; `SKILL.md` version equals the newest filename. Evidence: `check_changelog_shape.py local-skills/local-skilled-transcriber/changelog/v0.1.0.0.md` printed `PASS` and `SUMMARY files=1 pass=1 fail=0`. `SKILL.md` version is 0.1.0.0, equal to the newest changelog filename. The changelog has its `version: 0.1.0.0` key.
- [x] T013 L Author the playbook index with first routing and verification scenarios and the benchmark layout (`M/manual-testing-playbook/`, `M/benchmark/README.md`, `M/benchmark/reports/README.md`). Verify: `validate_document.py` reports no error on the playbook index; the benchmark folders exist with no invented run. Evidence: the index and scenarios MU-001, MU-002 and MU-003 pass `validate_document.py --type playbook` and `--type playbook_feature`. `benchmark/README.md` and `benchmark/reports/README.md` exist and the run index has no invented run.
- [x] T014 L Run the document validators on the scaffold and record the output (`M`). Verify: `validate_document.py` reports zero errors on `SKILL.md`, `README.md` and each scaffold doc; the log is in the build record. Evidence: 33 markdown files across `M` validated with zero blocking errors on 2026-12-18. The summary is in `implementation-summary.md` and the packet done-check runs read the same files.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Phase 2, migrate the rules

- [x] T020 L Write the Skilled Transcriber Swift reference with the banner, dividers, kebab file names, brand words, comment exemptions, ObjC/C form and ratchet; point at the shared Swift surface for generic rules (`M/references/swift/skilled-transcriber-swift.md`). Verify: every rule cites its source line; no generic Swift rule is copied; `rg -n 'swift-checklist|references/swift' M/references/swift/skilled-transcriber-swift.md` names the shared surface. Evidence: `references/swift/skilled-transcriber-swift.md` names `references/code-conventions.md:57-329` at `2a15bfa9` and the shared `sk-code-skilled` paths, including `assets/checklists/swift-checklist.md`. It carries `MODULE:`, `MARK:` and the local rules only.
- [x] T021 L Write the SwiftUI, component and settings references from `app/AGENTS.md:145-282`, `app/design-system/README.md` and the 061 specs (`M/references/swiftui/`). Verify: each file names `TranscriberTheme`, `rem`, `TranscriberSettingControl`, `SettingsPresentationCatalog` or the component troughs it covers, with source lines. Evidence: `design-system.md`, `components.md` and `settings-and-finite.md` exist and name `TranscriberTheme`, `rem(_:)`, `TranscriberSettingControl`, `SettingsPresentationCatalog`, `transcriberSettingDefinitions`, `SettingsRow` and `TranscriberActionPanel`, citing `app/AGENTS.md:145-283` at `2a15bfa9`, the design-system README and mapping.md.
- [x] T022 L Write the testing references for swift-testing, the gate and the screenshot harness (`M/references/testing/`). Verify: the files name `TEST_FILTERS` (`scripts/fork.sh:133`), the gate lock and flake rerun (`059.../gate.sh`), the three checkers and `TRANSCRIBER_SCREENSHOT_RENDER=1` with a synthetic `CFFIXED_USER_HOME`. Evidence: `swift-testing.md`, `gate.md` and `screenshots.md` exist. They cite `scripts/fork.sh:79-370`, `gate.sh:50`, `:55-107`, `:109-136`, `node-check.sh:32-35`, `:155-169` and `screenshot-reference-render-tests.swift:6-30`, `:31`, `:67-76`, `:129`. They name `TEST_FILTERS`, `TRANSCRIBER_SCREENSHOT_RENDER=1`, `CFFIXED_USER_HOME` and the four checkers.
- [x] T023 L Write the build, install and land reference from `scripts/fork.sh`, `app/fork/README.md:135-167`, `app/AGENTS.md:34-37`, `:67-91` and the 059 land checks (`M/references/build-and-land.md`). Verify: it names `fork.sh status|build|install`, LocalVQE, xcodebuild/App Intents, the install refuse-while-running and backup rules, the operator yes and nothing-recording rule, and `INSTALL installed|deferred`. Evidence: `references/build-and-land.md` names all of those and cites `scripts/fork.sh:10-13`, `:26-50`, `:424-433`, `:455-478`, `:497-541`, `:543-575`, `:589-592`, `app/fork/README.md:108-175` and `node-check.sh:122-145`, `:291-317`.
- [x] T024 L Write the privacy reference with fixtures only and the forbidden paths (`M/references/privacy.md`). Verify: it names `meeting-notes/`, `local-settings.json`, `config.json`, `~/Library/Application Support/Skilled Transcriber`, the public-repo boundaries and the anonymous telemetry rule. Evidence: `references/privacy.md` names all four forbidden paths, fixtures only, the public repo rules and the no-network-telemetry rule, citing `AGENTS.md:13-35`, `SKILL.md:82-88`, `app/AGENTS.md:38-44`, `:92-109` at `2a15bfa9` and `app/CONTRIBUTING.md:81-85`, `:104-123`, `:142-148` at `2a15bfa9`.
- [x] T025 L Write the docs-alignment reference from the 059 `DOCS` and change-set checks, the catalog and playbook checkers, the screenshot index and the `0.1.0.0` changelog scheme (`M/references/docs-alignment.md`). Verify: it names the two checkers, both changelog folders, the three-checker baseline and the `DOCS` line. Evidence: `references/docs-alignment.md` names `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `convention_check.py` and `check_readme_images.py`, both changelog folders at `0.1.0.0`, the baselines at `node-check.sh:32-35`, `:155-169` and the `DOCS` line at `:199-223`.
- [x] T026 L Write the Python/shell, app-internals, debugging and verification references and the two checklists (`M/references/python-and-shell.md`, `M/references/app-internals.md`, `M/references/debugging.md`, `M/references/verification.md`, `M/assets/checklists/`). Verify: the Python/shell reference points at `sk-code-skilled` without copying; the checklists settle fixtures only and the forbidden reads. Evidence: all four references and both checklists exist and pass `validate_document.py`. `python-and-shell.md` names `sk-code-skilled` and `shellcheck` with no generic copy. Both checklists require fixtures only and forbid the private reads. `app-internals.md` covers sqlite, Ask Meetings, recording lifecycle and Gemma evaluation builds.
- [x] T027 L Slim the sources per Q6: replace the moved rules in `app/AGENTS.md` with a pointer to the mode, update `references/code-conventions.md` to a pointer where 075 Track B says so, and leave `CONTRIBUTING.md`'s contributor contract and all legal notices intact (`R/app/AGENTS.md`, `R/references/code-conventions.md`). Verify: `git diff` shows only pointer edits in the moved sections; `LICENSE`, `NOTICE`, `DCO` diffs are empty; the migration checklist in spec section 5 has a status per row. Evidence: taken under the Q6 default in the l077 brief. `app/AGENTS.md` is a 34-line pointer plus identity, architecture and legal notices. `app/CONTRIBUTING.md` dev sections are a pointer while the DCO, PR, AI disclosure and license contract remain. `references/code-conventions.md` and `app/fork/README.md` point at the mode. Legal notice diffs are empty. Spec section 5 has a Status per row. 075 Track B remains planned.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Phase 3, wire and route

- [ ] T030 [D] L Add the gitignored symlink `S/.skilled/skills/local-skilled-transcriber -> R/local-skills/local-skilled-transcriber` (`S/.skilled/skills/local-skilled-transcriber`). Verify: `readlink` prints the target; `git -C S check-ignore -v .skilled/skills/local-skilled-transcriber` names `.gitignore:233`; `git -C S status --short` stays clean of it. Operator item (2026-12-18): not done in l077 because it writes in the shared Skilled checkout and needs the operator's approval.
- [ ] T031 [D] L Append `R/local-skills` to `SPECKIT_PRIVATE_SKILL_ROOTS` in `~/.zshrc` (`~/.zshrc:75`). Verify: in a fresh shell the variable is set and names the two existing roots plus the new path; record the one-line diff; no secret or unrelated line changes. Operator item (2026-12-18): not done in l077 because it edits a machine-global shell profile.
- [ ] T032 L Refresh the advisor and smoke-test discovery (`S/.skilled/bin/skill-advisor.cjs`). Verify: `skill_graph_scan --trusted` exits 0; `advisor_recommend --json '{"prompt":"change a SwiftUI view in app/native"}' --format json` returns `local-skilled-transcriber` in the recommendations. Operator item (2026-12-18): needs T030 and T031. Commands recorded in `implementation-summary.md`.
- [ ] T033 L Confirm runtime visibility in `.claude`, `.opencode`, `.pi` and decide Vibe per Q4 (`R/.skilled/skills`, `R/.opencode/skills`, `R/.pi/skills`, outer `.claude/skills`, optional `S/.vibe/skills/local-skilled-transcriber`). Verify: `readlink -f` on each present runtime skill path resolves through `S/.skilled/skills` and lists `local-skilled-transcriber`; Vibe is either linked as approved or recorded as not linked; a non-Skilled-Transcriber workspace returns no TRANSCRIBER hint. Operator item (2026-12-18): this clone has no `.claude`, `.opencode`, `.pi`, `.vibe` or `.skilled` link yet. Q4 default is Vibe not linked.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Phase 4, validate

- [x] T040 L Run the document, changelog and link validators over `M`. Verify: `validate_document.py` reports zero errors; `check_changelog_shape.py` prints `fail=0`; `check-markdown-links.cjs` resolves every link; `validate_skill_package.py` result is recorded with any `local-*` refusal named. Evidence: 33 markdown files validated with zero blocking errors. `check_changelog_shape.py` printed `PASS` and `fail=0`. `check-markdown-links.cjs` over a staged copy of `M` reported `31 files, 11 links checked, 0 broken`. `validate_skill_package.py --strict` failed with the expected standalone-shape gaps for a `local-*` skill: missing `discover_markdown_resources`, `_guard_in_skill` and `UNKNOWN_FALLBACK` markers, SMART ROUTING length over the standard, and no sibling `ROUTER.md`. The mode intentionally keeps local-webflow's private shape.
- [ ] T041 L Run the routing test for a Swift change here: advisor prompt, workspace surface hint, `quality-gate.cjs --explain` on a synthetic Skilled Transcriber Swift file, and the `compiled-route.cjs` probe. Verify: the advisor returns `local-skilled-transcriber`; the hint and file label return TRANSCRIBER ahead of SKILLED; the compiled-route probe result is recorded, including the observed WEBFLOW nuance if it recurs; a non-Skilled Transcriber Swift file does not return TRANSCRIBER. Operator item (2026-12-18): the advisor, workspace hint and file label need the shared Skilled link and trusted root from T030 and T031. Commands recorded in `implementation-summary.md`.
- [ ] T042 L Run the mode's routing and verification playbook scenarios and write the run folder (`M/benchmark/reports/<date>--routing--local/`). Verify: each scenario has a PASS/FAIL line and the folder follows the `<YYYY-MM-DD>--<subject>--<variant>` grammar. Operator item (2026-12-18): MU-003's document checks ran and passed, while MU-001 and MU-002 need the wired surface. No run folder is invented.
- [ ] T043 L Run the Skilled drift guards and re-check the git state (`S/.skilled/skills/sk-code/sk-code-skilled/scripts/run-all-drift-guards.sh`). Verify: the guard exits 0; `git -C S status --short` shows no change from the symlink; `git -C A status --short` is unchanged from the read-only baseline. Operator item (2026-12-18): no symlink or Skilled write was made in l077, and the drift guard belongs with the wiring approval.
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:phase-6 -->
## Phase 6: Phase 5, docs

- [x] T050 L Update the repo's development pointers: `references/system-map.md` build row, `app/AGENTS.md` and `app/fork/README.md` pointers, and one dated line in `references/history-and-open-items.md`. Verify: links resolve; the meeting-library SKILL scope stays unchanged except the development pointer; the timeline gets one new row and edits no older row. Evidence: `references/system-map.md`, `app/AGENTS.md`, `app/fork/README.md` and `references/history-and-open-items.md` point at `local-skilled-transcriber`. The dated 2026-12-18 row is appended and no older row changed. The meeting-library SKILL.md and ROUTER.md are unchanged.
- [x] T051 L Update the mode changelog if anything changed after `0.1.0.0` and re-run its shape and document checks (`M/changelog/`). Verify: one `PASS` per entry, `fail=0`, and `SKILL.md` equals the highest version. Evidence: only `v0.1.0.0.md` exists. `check_changelog_shape.py` printed `PASS` and `fail=0`, and `SKILL.md` version is 0.1.0.0.
- [x] T052 L Validate this packet after the build records exist and report the operator's remaining step (`W`). Verify: `validate.sh --strict` on `W` prints `RESULT: PASSED`; `git status --short` names only intended files; nothing is pushed or installed. Evidence: `validate.sh --strict` printed `RESULT: PASSED` on 2026-12-18. The lane commits locally in the clone and pushes nothing. Operator steps are listed in `implementation-summary.md`.
<!-- /ANCHOR:phase-6 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Phase 0 to Phase 5 complete: T001 to T004, T010 to T014, T020 to T027, T030 to T033, T040 to T043, T050 to T052. Locally runnable tasks are [x]. T030 to T033, T041, T042 and T043 are operator items recorded in `implementation-summary.md`.
- Every row of `acceptance-criteria.md` is `Met`. Operator steps stay open in the task list and `implementation-summary.md`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Checklist: `checklist.md`. Closure gate: `acceptance-criteria.md`.
- Related packets: `075-sk-code-alignment`, `074-flatten-app-layout`, `078-fork-rebrand-and-sponsor-removal`, `076-retire-upstream-repin`, `073-prerelease-version-renumber`, `061-component-library`, `059-ui-ux-improvement-loop`, `072-app-docs-to-skill-references`.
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

- [x] CHK-001 [P0] Requirements documented in `spec.md`
- [x] CHK-002 [P0] Technical approach defined in `plan.md`
- [x] CHK-003 [P1] Dependencies identified and the open questions recorded. Evidence: spec section 10 records the seven answers and baseline.txt records the dependency state.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Only the intended mode, pointer and packet files changed. No push or install happened
- [x] CHK-011 [P0] Every citation in the packet resolves to the cited file and line, or names the pre-migration head `2a15bfa9` for a slimmed source
- [x] CHK-012 [P1] No em dash appears in any file of this packet
- [x] CHK-013 [P1] The proposed markers are Skilled Transcriber-specific and never a bare `.swift` marker
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every success criterion in `spec.md` is proven by reading the packet against the cited files. The routing proof that needs the Skilled wiring is recorded as an operator item
- [x] CHK-021 [P0] The validator prints `RESULT: PASSED` on this packet
- [x] CHK-022 [P1] Observations and inferences are separated (advisor probe vs compiled-route probe)
- [x] CHK-023 [P1] The phase order waits for 075 Track A, 074, 078 and 076. The record states that 075 Track A stays planned and the scaffold was built on the lane brief
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, email address or real person is added. Fixtures only
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`. Skilled Transcriber was not quit, launched or installed
- [x] CHK-032 [P1] The A. Nobel project and the Skilled repo are read only. No machine-global write happened
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and acceptance criteria agree on the phases, owner and scope
- [x] CHK-041 [P1] The migration table names every source section and its destination or reason to stay, with a Status per row
- [x] CHK-042 [P2] What does not match the target mode yet is listed as an open question or an operator item
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] This packet's documents and closure records sit in `specs/system/010-app-fork-improvements/077-sk-code-transcriber-local-mode/`
- [x] CHK-051 [P1] The sibling packet shape (`071`) is mirrored: spec, plan, tasks, checklist, acceptance criteria, implementation summary, description and graph metadata
- [x] CHK-052 [P1] Only the intended files outside the packet changed: the mode folder and the named pointer documents
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Closing Alignment

- [ ] CHK-092 [P1] After this work lands, run `/local-skilled-alignment` report-only from the repository root on the landed commits, once the sk-code alignment work has taught the command and the comment checker Swift (see 075-sk-code-alignment, CHK-091). Fix or record every P0 and P1 finding, and keep the report path in implementation-summary.md. Operator decision 2026-12-14. Status (2026-12-18): operator item, not run in l077 because the lane does not push and the command lives in the Skilled repo.

## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 12 | 11/12 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-18
<!-- /ANCHOR:summary -->
