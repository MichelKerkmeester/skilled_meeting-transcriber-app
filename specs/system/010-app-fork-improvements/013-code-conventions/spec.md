---
title: "Feature Specification: Phase 13: code-conventions"
description: "sk-code has no Swift surface, so the conversion of the forked app has no written rules, no proof tool and no baseline. This phase writes all three, adds the kebab-case rule with its tool and runs a pilot."
trigger_phrases:
  - "code conventions"
  - "phase 13 code conventions"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 13: code-conventions

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Complete |
| **Created** | 2026-12-06 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 13 of 26 |
| **Predecessor** | 012-dictionary-ui-sort-filter-tags |
| **Successor** | 014-fork-model-switch |
| **Handoff Criteria** | `transcriber-app/fork/code-conventions.md` and `transcriber-app/fork/conversion/` exist, the tool tests end with `OK`, `kebab_names.py check` ends with `collisions=0`, `scratch/baseline.txt` holds the gate baseline and `scratch/pilot.txt` holds a pilot of ten files with `logic_changes=0` and the merge spike counts |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 13** of the Skilled Transcriber app fork improvements specification. It is the first of eleven phases that convert the forked app to the sk-code conventions. It writes the rules, builds the tools that prove no logic changed and measures what the later phases need. It is also the last phase under the patch model: the tree still equals the upstream tag plus the patches when it ends.

**Scope Boundary**: The fork layer only: one conventions file and one tool folder under `transcriber-app/fork/`, plus guard suites in the gate list of `scripts/fork.sh`. No file of the app tree changes, and the pilot is thrown away.

**Dependencies**:
- Phase 012 only for the commit of patch 0014, which is in `git log` as `dce2325`
- The operator's answers to questions Q1 to Q8 of `../spec.md`, given on 2026-12-06

**Deliverables**:
- `transcriber-app/fork/code-conventions.md`, the Swift, shell, Python and C form of each sk-code rule that applies, with the kebab-case rule for file names
- `transcriber-app/fork/conversion/` with `logic_diff.py`, `convention_check.py`, `apply_mechanical.py`, `plan_slices.py`, `kebab_names.py`, `exclusions.txt`, one test file and a README
- Four guard suites in `TEST_FILTERS`, if they pass at the baseline
- `scratch/baseline.txt`, `scratch/inventory.txt`, `scratch/pilot.txt` and `scratch/full-baseline.txt`

**Swarm**: 4 workers at most: 1 on `go`, 1 on `vibe`, 1 on `devin` and 1 on `codex`. Work units: 2 pilot slices and 5 tool files. `codex` writes `logic_diff.py` and reads the other tools. `go` writes `convention_check.py` and `kebab_names.py`. `vibe` writes `apply_mechanical.py`, `plan_slices.py` and the conventions file. The pilot runs on `go` and `vibe`, five files each. `devin` and `codex` each run one edit canary in a throwaway git folder. The counts follow the independent slices of this phase, one file in exactly one slice and one slice in one worktree, with a cap of 20. No route documents a rate limit, so the first wave starts half the workers.

**Upstream overlap**: None. The phase adds fork-layer files, which upstream does not ship, and changes no file of the app tree.

**Upstream update cost**: None of its own. The merge spike of this phase gives the first measured conflict rate on really converted files.

**User-visible check after install**: None. The app does not change.

**Worth doing**: Yes. Without a proof tool the later phases would rest on reading 279,161 lines by eye, and without the spike the model switch of phase 014 would rest on a simulation.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The operator asked on 2026-12-06 to convert the whole forked app to the sk-code conventions without changing its logic, and chose kebab-case names for every Swift file. sk-code names no Swift surface, the fork has no tool that can tell a comment edit from a logic edit, no tool that names a file and the gate list covers 35 suites of an app with 236 test files.

### Purpose
The conversion has written Swift rules, a checker that fails on any logic change, a tested naming tool, a recorded baseline and a pilot that shows the routes can do a slice and what a later upstream merge meets.

### Rules Applied
These rules are quoted from the skill files. `transcriber-app/fork/code-conventions.md`, which phase 013 writes, holds the Swift form of each.

- sk-code has no Swift surface. `.skilled/skills/sk-code/shared/references/universal/code-quality-standards.md` section 6 says: "sk-code does not own Go, React/Next.js server code, generic Node.js, React Native or Swift." The Swift mapping is therefore derived from the universal rules.
- Header: "File has appropriate header comment identifying the component" (`.skilled/skills/sk-code/sk-code-skilled/assets/checklists/universal-checklist.md` section 2).
- Sections: "Use numbered section dividers to organize code" (`.skilled/skills/sk-code/sk-code-skilled/references/shared/universal-patterns/organization-security-and-examples.md` section 2).
- Comments: "Comments explain WHY (never WHAT) and describe the code as it is now" (`.skilled/skills/sk-code/sk-code-quality/references/code-style-guide.md` section 1).
- Capital: "Every inline comment sentence MUST start with a capital letter" and placement: "Place comments on the line BEFORE the code they describe" (`.skilled/skills/sk-code/sk-code-skilled/references/shared/universal-patterns/naming-and-commenting.md` section 3).
- Pointers: "Never name a specific instance of an ephemeral tracking artifact in a comment" and history: "each comment describes what the code does now, never how it got there" (`code-style-guide.md` section 4).
- Dead code: "No commented-out code: delete it" (`code-quality-standards.md` section 3, rule `floor.commented-out-code`).

The verdict per rule, which the conventions file states in full:

| Rule | Source | Verdict for Swift | Swift form |
|------|--------|-------------------|------------|
| Component header | `universal-checklist.md` section 2 | Applies, adapted | Three comment lines at the top: a rule line, `// MODULE: <Name>`, a rule line. `Package.swift` keeps `// swift-tools-version` as line 1 and takes the header below it. Existing license and provenance lines stay directly below the header, byte-identical |
| Numbered ALL-CAPS section dividers | `organization-security-and-examples.md` section 2 | Applies, adapted | One line, `// MARK: - 1. IMPORTS`, so the Xcode jump bar keeps working. Only in files of 200 lines or more. The 257 existing `// MARK:` lines take this form |
| Universal section order | `organization-security-and-examples.md` section 2 | Does not apply as an order | The dividers label the order a file already has. Moving a stored property, an enum case or an extension can change memberwise initializers, `CaseIterable` order and layout |
| WHY not WHAT | `code-style-guide.md` section 4 | Applies as written | A comment that repeats the code is deleted. A reason is never invented |
| Capital first letter | `naming-and-commenting.md` section 3 | Applies as written | 1,233 lines today. A comment that starts with an identifier or a directive is left alone |
| Comment on the line before | `naming-and-commenting.md` section 3 | Applies as written | 226 trailing comments move up |
| No commented-out code | `code-quality-standards.md` rule `floor.commented-out-code` | Applies as written | Deleted |
| No ephemeral pointers | `code-style-guide.md` section 4 | Applies as written | 12 lines name an upstream issue or PR number. The number goes and the reason stays |
| Current behavior, not history | `code-style-guide.md` section 4 | Applies as written | 89 candidate lines |
| Three comments per ten lines | `naming-and-commenting.md` section 3 | Applies as an upper bound only | The app holds about 3 comment lines per 100. No comment is added to reach a count |
| Doc comment form | `code-quality-standards.md` rule `floor.documentation` | Left to the surface | The 3,630 `///` lines stay. No doc comment is added in bulk |
| Identifier naming | `naming-and-commenting.md` section 2 | Does not apply | Swift already uses camelCase and PascalCase. A renamed identifier is an API change, and `UPPER_SNAKE` constants are not Swift |
| File names in kebab-case | `typescript/style-guide/overview-strict-and-naming.md` and the shell quick reference | Applies to Swift, by the operator's answer to question Q2 | Every Swift file is renamed to kebab-case in phase 015. `main.swift` and `Package.swift` keep their names, because the toolchain looks for them. Type names do not change |
| Split a file past 500 lines | `organization-security-and-examples.md` section 2 | Does not apply | 134 Swift files pass 500 lines and 7 pass 3,000. A split moves `private` and `fileprivate` members, which changes an interface |
| Formatter and line length | `code-style-guide.md` section 5 | Does not apply | Upstream configures no formatter. None is run |
| Tests under a `tests/` tree, no `__x__` folders | `directory-and-test-conventions.md` section 3 | Already met | SwiftPM keeps tests under `Tests/`. No such folder exists |
| README in every code folder | `sk-create-readme/SKILL.md` section 6 and `directory-and-test-conventions.md` section 3 | Applies as written | Phase 021. 19 folders lack one |
| Architecture document | `sk-create-readme/assets/architecture-template.md` | Applies, adapted | The template is for a skill package. Its eight fixed sections are used for `transcriber-app/ARCHITECTURE.md` |
| Shell header, dividers and strict mode | `shell/style-guide/overview-structure-and-naming.md` section 2 | Header and dividers apply. Strict mode and the shebang do not | A comment is inserted. `set -euo pipefail` and a changed shebang would change what 6 of the 41 scripts do |
| Python header and docstring | `python/style-guide.md` | The header applies. The docstring does not | A new docstring changes `__doc__`, which a script can print |
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ python3 -I scratchpad/measure.py   # counts on 2026-12-06 at commit dce2325
tracked files under transcriber-app: 1045
Swift: 713 files, 273225 lines
all code files: 789 files, 284496 lines, of which 777 files and 279161 lines are in scope
shell: 41 files, 6181 lines. Python: 27 files, 4149 lines. Objective-C and C: 8 files
comment lines in Swift: 3630 doc, 3798 line, of which 1233 start lowercase, 226 trailing, 257 MARK
comment lines with an issue or PR id: 12 in 11 files. Lines with a history word: 89
Swift files of 500 lines or more: 134. Of 3000 lines or more: 7
formatter or linter config files: 0
$ grep -c 'Swift' .skilled/skills/sk-code/shared/references/universal/code-quality-standards.md
1   # the line that says sk-code does not own Swift
whole filter list after phase 012: 764 tests in 35 suites, from that phase's summary. Not rerun in planning
$ python3 -I scratchpad/v2/kebab_brand.py transcriber-app   # 2026-12-06 at commit dce2325, with the six brand words
swift files 713, kept by name 3 (main.swift, Package.swift twice), renamed 710, already kebab 0
collisions in one folder, compared without case: 0
collisions in one SwiftPM target: 0
collisions with another tracked file: 0
case-only renames: 2 (LLM.swift, Models.swift)
names the brand list changes: 12 (ChatGPT 4, ICloud 3, OpenAI 2, CoreML 1, LiteRT 1, RoPE 1)
the same run without the list: 710 renamed, 0 collisions
with the two corpus test files of the dictionary work, not committed yet that day: 715 files, 712 renamed, 0 collisions
renames per target: TranscriberApp 363, TranscriberTests 238, TranscriberCore 61, AIElementsSwift 17, TranscriberAppShell 10, TranscriberCLI 6, scripts 6, others 9
$ swift build   # scratch package with qwen3-asr-config.swift and controller+dictation-formatting.swift
Build complete. #filePath printed qwen3-asr-config.swift. Two private types of one name in two files compiled
$ git mv Models.swift models.swift && git diff -M100% --name-status HEAD~1 HEAD   # scratch folder on this APFS disk
R100 Models.swift models.swift
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Write `transcriber-app/fork/code-conventions.md` from the rule table above, with the kebab rule
- Build `logic_diff.py`, `convention_check.py`, `apply_mechanical.py`, `plan_slices.py` and `kebab_names.py` with tests and mutants
- Record the gate baseline, the full unfiltered baseline and the inventory per later phase
- Add the four suites that read source files to the gate list, if they pass today
- Run a pilot of ten files through the whole slice flow, run the merge spike and throw both away

### Out of Scope
- Any change under `transcriber-app/` outside `transcriber-app/fork/` - the later phases own the app tree
- The switch to the source-tree model - phase 014 owns it, and it waits for the spike of this phase
- A Swift formatter or linter - upstream configures none
- The repo's own `scripts/` folder as a conversion target - the operator ruled it out. `scripts/fork.sh` changes here only in its `TEST_FILTERS` list

### Files to Change

Source paths are relative to the system folder. `$S` is `transcriber-app/native/TranscriberNative/Sources` and `$T` is `transcriber-app/native/TranscriberNative/Tests/TranscriberTests`. Counts were measured on 2026-12-06 at commit `dce2325`, with patches 0001 to 0014 applied.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `transcriber-app/fork/code-conventions.md` | Create | The rules, one section per language, with the exclusion list explained |
| `transcriber-app/fork/conversion/logic_diff.py` | Create | Token comparison with comments and whitespace stripped |
| `transcriber-app/fork/conversion/convention_check.py` | Create | Counts header, capital, trailing comment and issue id violations |
| `transcriber-app/fork/conversion/apply_mechanical.py` | Create | Header, capital and trailing comment moves, repeatable |
| `transcriber-app/fork/conversion/plan_slices.py` | Create | File list by glob, slices by size and a slice check |
| `transcriber-app/fork/conversion/kebab_names.py` | Create | The kebab rule, the rename map, the collision check and the reference tools |
| `transcriber-app/fork/conversion/exclusions.txt` | Create | The vendored and generated paths no phase converts |
| `transcriber-app/fork/conversion/test_conversion_tools.py` | Create | Unit tests and mutants for the four tools |
| `transcriber-app/fork/conversion/README.md` | Create | Code-folder README of the tool folder |
| `scripts/fork.sh` | Modify | Up to four guard suites added to `TEST_FILTERS` |
| `transcriber-app/fork/README.md` | Modify | Two key file rows and the gate wording |
| `references/history-and-open-items.md` | Modify | One dated timeline line |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | `logic_diff.py` prints `logic_changes=0` for a change of comments and whitespace only, and a count above 0 with exit 1 for each of the mutants in the Design Contract. |
| REQ-002 | `convention_check.py` counts a missing header, a comment that starts lowercase, a trailing comment and an issue id in a comment, skips the excluded paths and ends with a `violations=<n>` line. |
| REQ-003 | `apply_mechanical.py` is repeatable: a second run changes nothing, and its output passes `logic_diff.py`. |
| REQ-004 | `scratch/baseline.txt` holds the result line of the whole filter list from the tree. It reads 764 tests in 35 suites before the guard suites are added. |
| REQ-009 | `kebab_names.py` names each of the sixteen stems of the Design Contract as stated there, and `check` on the map of the tree ends with `renames=710 collisions=0 case-only=2`. |
| REQ-011 | `kebab_names.py` applies the six brand words of the conventions file, its tests cover the twelve names the list changes, and its map over the tree after the corpora commit reports 0 collisions. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-005 | `transcriber-app/fork/code-conventions.md` states a verdict and a Swift form for every rule of the rule table and passes the sk-doc document validator. |
| REQ-006 | The pilot converts ten files, five each on `go` and `vibe`, with `logic_changes=0` and `violations=0`, and is discarded afterwards. |
| REQ-007 | Each of the four suites that read source files is in `TEST_FILTERS` when it passes at the baseline, or is named in `scratch/baseline.txt` with its failure. |
| REQ-008 | The tool folder's Python follows the sk-code Python checklist and its README follows the code-folder shape of sk-doc. |
| REQ-010 | `scratch/pilot.txt` holds the merge spike: the number of spike files with a conflict and the hunks, next to the simulation's 39 of 201. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `python3 -I -m unittest discover -s transcriber-app/fork/conversion -p 'test_*.py'` ends with `OK`.
- **SC-002**: `scratch/pilot.txt` holds `logic_changes=0` and `violations=0` for both pilot slices and the minutes each took.
- **SC-003**: `python3 -I transcriber-app/fork/conversion/kebab_names.py name TranscriberCLITests` prints `transcriber-cli-tests`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | The Swift lexer of `logic_diff.py` misreads a string, a raw string, a multi-line string, a nested block comment or an extended regex literal and passes a logic change | High | A mutant for each case in the test file. An interpolated string is one opaque token, so any edit inside it is flagged |
| Risk | The checker is too strict and fails honest slices | Medium | The pilot runs it on ten real files of both kinds before any phase depends on it |
| Risk | A guard suite fails at the baseline for a reason of its own | Low | It stays out of the list and `scratch/baseline.txt` names the failure |
| Risk | The full unfiltered `swift test` needs a model download or fails on this Mac's locale | Medium | It is a record, never a gate. `ModelsTests` is already known to print a decimal comma under some locales |
| Risk | The kebab rule gives two files one name, or a name that only differs in case from another | High | `kebab_names.py check` counts both. Planning measured 0 collisions and 2 case-only renames over 713 files |
| Risk | The merge spike shows far more conflicts than the simulation | Medium | The result is reported before phase 014 switches the model, so the operator can still stop there |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: `logic_diff.py` checks the 713 Swift files of the app in under 60 seconds on this Mac.

### Security
- **NFR-S01**: No dispatch brief holds meeting content, a personal name, an email address or a key. A brief names upstream source paths and convention rules only.

### Reliability
- **NFR-R01**: A file the lexer cannot read is listed as a logic change with the reason on stderr, and the run exits 1 after every other file is compared. It is never counted as unchanged. The operator chose this wording on 2026-12-06 over the earlier exit 2, so the requirement follows the tool.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: an empty file list prints `logic_changes=0 files_checked=0` and exits 0.
- Maximum input: `TranscriberController.swift` with 15,555 lines is compared in one pass.
- Failure path: a base revision that does not exist exits 2 with `unknown revision` on stderr.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 12/25 | Eight new fork-layer files, about 700 lines of Python with tests |
| Risk | 16/25 | Every later phase trusts the checker |
| Research | 14/20 | The Swift mapping is derived, since sk-code has no Swift surface |
| **Total** | **42/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Answered on 2026-12-06: questions Q1 to Q8 of `../spec.md`.
- Answered on 2026-12-06: `Short exception list`. Six brand words stay whole: `ICloud`, `ChatGPT`, `CoreML`, `OpenAI`, `LiteRT` and `RoPE`. Measured with the list: 710 renamed, 12 names differ from the plain rule and 0 collisions.
- Open, not blocking: should the tools live in `transcriber-app/fork/conversion/`, as planned, or in the repo's `scripts/` folder? The fork layer stays out of the build copy.
<!-- /ANCHOR:questions -->

---
