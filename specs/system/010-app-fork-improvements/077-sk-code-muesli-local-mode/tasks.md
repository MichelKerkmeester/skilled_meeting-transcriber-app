---
title: "Tasks: Phase 77: sk-code-muesli-local-mode"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "sk code muesli local mode tasks"
  - "local-skilled-transcriber tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 77: sk-code-muesli-local-mode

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
`specs/system/010-app-fork-improvements/077-sk-code-muesli-local-mode`. `R` is this repository root.
`S` is the shared Skilled checkout at `~/MEGA/Development/Skilled`. `M` is the
mode folder `R/local-skills/local-skilled-transcriber`. `A` is the A. Nobel reference
`local-skills/local-webflow`, read only. Every task below is pending: this packet plans and scaffolds
only and runs none of them.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Phase 0, wait and read the settled state

- [ ] T001 [B] L Confirm `075-sk-code-alignment` Track A landed and read the Swift surface paths (`S/.skilled/skills/sk-code/sk-code-skilled/references/swift/`, `assets/checklists/swift-checklist.md`, `ROUTER.md` SWIFT entry). Verify: `W/baseline.txt` records the landing commit and each path exists.
- [ ] T002 [B] L Confirm `074-flatten-app-layout`, `078`'s app folder rename and `076-retire-upstream-repin` landed; read the package paths after the flatten under `app/` and the `scripts/fork.sh` usage. Verify: `muesli-app/native` and `muesli-app` are absent, `app/muesli-native` exists, `bash scripts/fork.sh` usage lists only `status`, `build`, `install`, and `W/baseline.txt` names the commits.
- [ ] T003 [B] L Confirm `073-prerelease-version-renumber` and `061-component-library` state; re-read the source line ranges in spec section 5 against the settled tree. Verify: `W/baseline.txt` names every source file and its new line range, or marks it unchanged.
- [ ] T004 [D] L Answer Q1 to Q7 and record each dated answer or accepted default (`spec.md` section 10). Verify: seven entries, each naming the chosen name, Swift home, workflow link, Vibe, tracking, AGENTS.md pointer and benchmark choice.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Phase 1, scaffold the mode

- [ ] T010 L Create the mode folder and files from the `sk-create-skill` templates (`M/SKILL.md`, `M/README.md`, `M/references/`, `M/assets/`). Verify: `ls M` shows the spec section 4.2 shape; `SKILL.md` frontmatter has `name: local-skilled-transcriber`, read-only `allowed-tools` and `version` matching the changelog.
- [ ] T011 L Author `graph-metadata.json` with family `sk-code`, `surface_detection` label `TRANSCRIBER`, role `specific`, the markers from spec section 4.3 and real `intent_signals`, plus `edges.siblings` naming `sk-code` (`M/graph-metadata.json`). Verify: `python3 -c "import json;json.load(open('M/graph-metadata.json'))"` exits 0; the hand check against `S/.skilled/skills/sk-code/shared/references/stack-detection.md:92-130` passes; `node S/.skilled/skills/sk-doc/sk-create-skill/scripts/ci-skill-root-metadata.cjs` skips the `local-*` folder.
- [ ] T012 L Author `changelog/v0.1.0.0.md`, `changelog/README.md` and the `SKILL.md` version on the `0.1.0.0` line (`M/changelog/`, `M/SKILL.md`). Verify: `python3 S/.skilled/skills/sk-doc/sk-create-changelog/scripts/check_changelog_shape.py M/changelog/*.md` prints `PASS` and `fail=0`; `SKILL.md` version equals the newest filename.
- [ ] T013 L Author the playbook index with first routing and verification scenarios and the benchmark layout (`M/manual-testing-playbook/`, `M/benchmark/README.md`, `M/benchmark/reports/README.md`). Verify: `validate_document.py` reports no error on the playbook index; the benchmark folders exist with no invented run.
- [ ] T014 L Run the document validators on the scaffold and record the output (`M`). Verify: `validate_document.py` reports zero errors on `SKILL.md`, `README.md` and each scaffold doc; the log is in the build record.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Phase 2, migrate the rules

- [ ] T020 L Write the Skilled Transcriber Swift reference with the banner, dividers, kebab file names, brand words, comment exemptions, ObjC/C form and ratchet; point at the shared Swift surface for generic rules (`M/references/swift/skilled-transcriber-swift.md`). Verify: every rule cites its source line; no generic Swift rule is copied; `rg -n 'swift-checklist|references/swift' M/references/swift/skilled-transcriber-swift.md` names the shared surface.
- [ ] T021 L Write the SwiftUI, component and settings references from `app/AGENTS.md:145-282`, `app/design-system/README.md` and the 061 specs (`M/references/swiftui/`). Verify: each file names `MuesliTheme`, `rem`, `MuesliSettingControl`, `SettingsPresentationCatalog` or the component troughs it covers, with source lines.
- [ ] T022 L Write the testing references for swift-testing, the gate and the screenshot harness (`M/references/testing/`). Verify: the files name `TEST_FILTERS` (`scripts/fork.sh:133`), the gate lock and flake rerun (`059.../gate.sh`), the three checkers and `MUESLI_SCREENSHOT_RENDER=1` with a synthetic `CFFIXED_USER_HOME`.
- [ ] T023 L Write the build, install and land reference from `scripts/fork.sh`, `app/fork/README.md:135-167`, `app/AGENTS.md:34-37`, `:67-91` and the 059 land checks (`M/references/build-and-land.md`). Verify: it names `fork.sh status|build|install`, LocalVQE, xcodebuild/App Intents, the install refuse-while-running and backup rules, the operator yes and nothing-recording rule, and `INSTALL installed|deferred`.
- [ ] T024 L Write the privacy reference with fixtures only and the forbidden paths (`M/references/privacy.md`). Verify: it names `meeting-notes/`, `local-settings.json`, `config.json`, `~/Library/Application Support/Muesli`, the public-repo boundaries and the anonymous telemetry rule.
- [ ] T025 L Write the docs-alignment reference from the 059 `DOCS` and change-set checks, the catalog and playbook checkers, the screenshot index and the `0.1.0.0` changelog scheme (`M/references/docs-alignment.md`). Verify: it names the two checkers, both changelog folders, the three-checker baseline and the `DOCS` line.
- [ ] T026 L Write the Python/shell, app-internals, debugging and verification references and the two checklists (`M/references/python-and-shell.md`, `M/references/app-internals.md`, `M/references/debugging.md`, `M/references/verification.md`, `M/assets/checklists/`). Verify: the Python/shell reference points at `sk-code-skilled` without copying; the checklists settle fixtures only and the forbidden reads.
- [ ] T027 [D] L Slim the sources per Q6: replace the moved rules in `app/AGENTS.md` with a pointer to the mode, update `app/fork/code-conventions.md` to a pointer where 075 Track B says so, and leave `CONTRIBUTING.md`'s contributor contract and all legal notices intact (`R/app/AGENTS.md`, `R/app/fork/code-conventions.md`). Verify: `git diff` shows only pointer edits in the moved sections; `LICENSE`, `NOTICE`, `DCO` diffs are empty; the migration checklist in spec section 5 has a status per row.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Phase 3, wire and route

- [ ] T030 [D] L Add the gitignored symlink `S/.skilled/skills/local-skilled-transcriber -> R/local-skills/local-skilled-transcriber` (`S/.skilled/skills/local-skilled-transcriber`). Verify: `readlink` prints the target; `git -C S check-ignore -v .skilled/skills/local-skilled-transcriber` names `.gitignore:233`; `git -C S status --short` stays clean of it.
- [ ] T031 [D] L Append `R/local-skills` to `SPECKIT_PRIVATE_SKILL_ROOTS` in `~/.zshrc` (`~/.zshrc:75`). Verify: in a fresh shell the variable is set and names the two existing roots plus the new path; record the one-line diff; no secret or unrelated line changes.
- [ ] T032 L Refresh the advisor and smoke-test discovery (`S/.skilled/bin/skill-advisor.cjs`). Verify: `skill_graph_scan --trusted` exits 0; `advisor_recommend --json '{"prompt":"change a SwiftUI view in app/muesli-native"}' --format json` returns `local-skilled-transcriber` in the recommendations.
- [ ] T033 L Confirm runtime visibility in `.claude`, `.opencode`, `.pi` and decide Vibe per Q4 (`R/.skilled/skills`, `R/.opencode/skills`, `R/.pi/skills`, outer `.claude/skills`, optional `S/.vibe/skills/local-skilled-transcriber`). Verify: `readlink -f` on each present runtime skill path resolves through `S/.skilled/skills` and lists `local-skilled-transcriber`; Vibe is either linked as approved or recorded as not linked; a non-Skilled-Transcriber workspace returns no TRANSCRIBER hint.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Phase 4, validate

- [ ] T040 L Run the document, changelog and link validators over `M`. Verify: `validate_document.py` reports zero errors; `check_changelog_shape.py` prints `fail=0`; `check-markdown-links.cjs` resolves every link; `validate_skill_package.py` result is recorded with any `local-*` refusal named.
- [ ] T041 L Run the routing test for a Swift change here: advisor prompt, workspace surface hint, `quality-gate.cjs --explain` on a synthetic Skilled Transcriber Swift file, and the `compiled-route.cjs` probe. Verify: the advisor returns `local-skilled-transcriber`; the hint and file label return TRANSCRIBER ahead of SKILLED; the compiled-route probe result is recorded, including the observed WEBFLOW nuance if it recurs; a non-Skilled Transcriber Swift file does not return TRANSCRIBER.
- [ ] T042 L Run the mode's routing and verification playbook scenarios and write the run folder (`M/benchmark/reports/<date>--routing--local/`). Verify: each scenario has a PASS/FAIL line and the folder follows the `<YYYY-MM-DD>--<subject>--<variant>` grammar.
- [ ] T043 L Run the Skilled drift guards and re-check the git state (`S/.skilled/skills/sk-code/sk-code-skilled/scripts/run-all-drift-guards.sh`). Verify: the guard exits 0; `git -C S status --short` shows no change from the symlink; `git -C A status --short` is unchanged from the read-only baseline.
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:phase-6 -->
## Phase 6: Phase 5, docs

- [ ] T050 L Update the repo's development pointers: `references/system-map.md` build row, `app/AGENTS.md` and `app/fork/README.md` pointers, and one dated line in `references/history-and-open-items.md`. Verify: links resolve; the meeting-library SKILL scope stays unchanged except the development pointer; the timeline gets one new row and edits no older row.
- [ ] T051 L Update the mode changelog if anything changed after `0.1.0.0` and re-run its shape and document checks (`M/changelog/`). Verify: one `PASS` per entry, `fail=0`, and `SKILL.md` equals the highest version.
- [ ] T052 L Validate this packet after the build records exist and report the operator's remaining step (`W`). Verify: `validate.sh --strict` on `W` prints `RESULT: PASSED`; `git status --short` names only intended files; nothing is staged or committed without the operator's go-ahead.
<!-- /ANCHOR:phase-6 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Phase 0 to Phase 5 complete: T001 to T004, T010 to T014, T020 to T027, T030 to T033, T040 to T043, T050 to T052.
- Every row of `acceptance-criteria.md` is `Met`.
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

- [ ] CHK-001 [P0] Requirements documented in `spec.md`
- [ ] CHK-002 [P0] Technical approach defined in `plan.md`
- [ ] CHK-003 [P1] Dependencies identified and the open questions recorded
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-010 [P0] No file outside this packet's folder is changed and nothing is staged or committed
- [ ] CHK-011 [P0] Every wiring citation resolves to the cited file and line
- [ ] CHK-012 [P1] No em dash appears in any file of this packet
- [ ] CHK-013 [P1] The proposed markers are Skilled Transcriber-specific and never a bare `.swift` marker
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] Every success criterion in `spec.md` is proven by reading the packet against the cited files
- [ ] CHK-021 [P0] The validator prints `RESULT: PASSED` on this packet
- [ ] CHK-022 [P1] Observations and inferences are separated (advisor probe vs compiled-route probe)
- [ ] CHK-023 [P1] The phase order waits for 075 Track A, 074, 078 and 076
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-030 [P0] No secret, email address or real person is added; fixtures only
- [ ] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Muesli`; Skilled Transcriber was not quit, launched or installed
- [ ] CHK-032 [P1] The A. Nobel project and the Skilled repo are read only; no machine-global write happened
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-040 [P1] Spec, plan, tasks and acceptance criteria agree on the phases, owner and scope
- [ ] CHK-041 [P1] The migration table names every source section and its destination or reason to stay
- [ ] CHK-042 [P2] What does not match the target mode yet is listed as an open question
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-050 [P1] This packet's seven files sit in `specs/system/010-app-fork-improvements/077-sk-code-muesli-local-mode/`
- [ ] CHK-051 [P1] The sibling packet shape (`071`) is mirrored: spec, plan, tasks, checklist, acceptance criteria, description and graph metadata
- [ ] CHK-052 [P1] The main tree is untouched apart from this new ignored packet folder
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Closing Alignment

- [ ] CHK-092 [P1] After this work lands, run `/local-skilled-alignment` report-only from the repository root on the landed commits, once the sk-code alignment work has taught the command and the comment checker Swift (see 075-sk-code-alignment, CHK-091). Fix or record every P0 and P1 finding, and keep the report path in implementation-summary.md. Operator decision 2026-12-14.

## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 0/8 |
| P1 Items | 11 | 0/11 |
| P2 Items | 1 | 0/1 |

**Verification Date**: not yet verified
<!-- /ANCHOR:summary -->
