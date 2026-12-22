---
title: "Feature Specification: Phase 15: file-names"
description: "The Swift files of the forked app carried PascalCase or snake_case names. This phase renamed 712 of them to kebab-case, by the operator's answer to question Q2, and updated every reference to a file by name."
trigger_phrases:
  - "file names"
  - "phase 15 file names"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 15: file-names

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
| **Phase** | 15 of 26 |
| **Predecessor** | 014-fork-model-switch |
| **Successor** | 016-core-cli-scripts |
| **Handoff Criteria** | Two commits are on `main`: one that only moves 712 files with identical content and one that updates the references. `renames.json` holds 712 entries, every old file name left sits in a file that holds old names by design, the whole filter list passes and `bash scripts/fork.sh build` ends with its `ok` line. Met on 2026-12-07 with `37f1289` and `737fbfe`, both pushed |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 15** of the Skilled Transcriber app fork improvements specification. It applies the kebab-case file rule to every Swift file of the fork. It runs before the comment phases, so the swarm of those phases works on final paths and never edits a file that is being renamed. It is the costliest phase for later upstream merges, and the operator chose it knowing that.

**Scope Boundary**: The names of 712 Swift files under `transcriber-app/`, and every place that names one of them: the package manifest, tests that open source files, build scripts, docs, CI workflows, the fork README and one reference file of this system. No type, function or other identifier is renamed. No file content changes besides those names.

**Dependencies**:
- Phase 013 for `kebab_names.py` and for `logic_diff.py` with `--renames`
- Phase 014 for the source-tree model: a rename is only possible once nothing regenerates the tree

**Deliverables**:
- Commit 1 on `main`: 712 moves, every one with identical content. Landed as `37f1289`
- Commit 2 on `main`: the reference updates, `renames.json` with 712 entries and two lines of `exclusions.txt`. Landed as `737fbfe`
- A line in the change table of `transcriber-app/fork/README.md`
- `scratch/proof.txt`, `scratch/references.txt` and `scratch/commit.txt`. `scratch/commit.txt` holds the full id of `737fbfe` on one line, and its parent is `37f1289`
- No new test suite. `TEST_FILTERS` in `scripts/fork.sh` still changed: it gained five suite names that a filter used to reach through an old file name, `JaroWinklerTests`, `CustomWordMatcherApplyTests`, `MeetingSummaryCapNoticeTests`, `UpdateActionRoutingTests` and `SidebarHitAreaTests`, and lost `CustomWordMatcherTests`, which matched a file name and no suite. The operator accepted this change on 2026-12-07 with `Accept all four`

**Swarm**: 3 workers at most: 1 on `go`, 1 on `vibe`, 1 on `devin` and 0 on `codex`. Work units: no edit slice. Three read-only reference hunters, one per DeepSeek route. The moves and the rewrite are made by `kebab_names.py`, run by the orchestrator. The counts follow the independent slices of this phase, one file in exactly one slice and one slice in one worktree, with a cap of 20. No route documents a rate limit, so the first wave starts half the workers.

**Upstream overlap**: Every Swift file upstream changes later has another name here. On 2026-12-06 upstream `main` had changed 201 Swift files, added 41, renamed 11 and deleted 1 since the base.

**Upstream update cost**: High, accepted by the operator. An upstream update must map every upstream path to its name here, name each new upstream file by the rule and replay each upstream rename. `renames.json` and `kebab_names.py` do this by script in phase 025. The parts that stay manual: upstream docs and scripts that mention a file by its upstream name.

**User-visible check after install**: None. The app behaves as before.

**Worth doing**: The operator's call in question Q2, made twice and with the cost stated. The plan carries it out in full.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
sk-code asks for kebab-case file names. The Swift files of the app are named for their types in PascalCase, and seven script files use snake_case. A rename breaks every place that names a file: the test list in `Package.swift`, four test suites that open source files, build scripts that compile single files and 130 lines of documentation.

### Purpose
Every Swift file but `main.swift` and `Package.swift` has a kebab-case name, every reference follows, the history of each file stays readable through one pure rename commit and a rename map lets an upstream update find each file.

### Rules Applied
- File names: kebab-case, as sk-code states for TypeScript, JavaScript and shell files (`.skilled/skills/sk-code/sk-code-skilled/references/typescript/style-guide/overview-strict-and-naming.md`, section File Names). The operator's answer to question Q2 on 2026-12-06 applies it to Swift: `Kebab-case every Swift file`.
- Naming: "Each surface and language has a convention. Follow the convention the repository or its surface declares, and do not invent your own." (`.skilled/skills/sk-code/sk-code-quality/references/code-style-guide.md` section 2). The fork now declares kebab-case for its Swift file names, in `transcriber-app/fork/code-conventions.md`.
- The exact rule is in the Design Contract of `plan.md` and in `kebab_names.py`. It has eight lines, the last one a list of brand words. Planning chose six on 2026-12-06. The operator added `IPhone` and `QoL` on 2026-12-07 with `Add iPhone and QoL`, so the list has eight words and three files are named `iphone-bridge-card.swift`, `iphone-bridge-links.swift` and `qol-tests.swift`.
- Two names are kept because the toolchain needs them: `main.swift` and `Package.swift`. The operator named the first. The second is the SwiftPM manifest, and SwiftPM finds a package by that exact name.
- Vendored and generated files are renamed too, since the operator's answer says every Swift file. Their content stays untouched, by the answer to question Q8.
- Python keeps snake_case and the 41 shell scripts keep their names. The operator's answer covers Swift files only.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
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
$ git grep -n -I -o -E '[A-Za-z0-9_+]+[.]swift' -- transcriber-app ':!transcriber-app/fork/patches' scripts references   # filtered to the renamed base names, 2026-12-06
262 mentions: 130 in 13 Markdown files of the app, 51 in transcriber-app/fork/README.md, 43 in 13 Swift files,
12 in 3 shell scripts, 10 in 5 Python scripts, 8 in 1 HTML file, 2 in 2 CI workflows, 3 in 2 reference files of this system
$ grep -c 'Tests.swift' transcriber-app/native/TranscriberNative/Package.swift
1   # one sources: list that names 11 test files
$ git grep -l '#filePath' -- 'transcriber-app/*.swift' | wc -l
12   # 19 uses in 12 files. Each takes the folder of the file or reads the file itself
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Build the rename map for all tracked Swift files with `kebab_names.py map` and check it for collisions
- Move the 710 files with `git mv`, in two steps for the two renames that change case only
- Commit those moves alone, with no content change, so git records each as a pure rename
- Rewrite every reference to an old file name with `kebab_names.py rewrite`, and let two workers hunt for references the tool cannot see
- Update `renames.json`, the two file lines of `exclusions.txt` and the fork README, and commit the references

### Out of Scope
- `main.swift` and both `Package.swift` files - the toolchain needs those names
- Any type, function, variable or module name - a renamed identifier is an API change
- Folder names - the SwiftPM target folders keep their names, since the manifest and the module names depend on them
- Shell and Python script names - the operator's answer covers Swift files
- The deleted patch files in git history - they keep the names the files had then
- The timeline lines of `references/history-and-open-items.md` - a dated record is not rewritten

### Files to Change

Source paths are relative to the system folder. `$S` is `transcriber-app/native/TranscriberNative/Sources` and `$T` is `transcriber-app/native/TranscriberNative/Tests/TranscriberTests`. Counts were measured on 2026-12-06 at commit `dce2325`, with patches 0001 to 0014 applied.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| 712 Swift files under `transcriber-app/native` and `transcriber-app/scripts` | Rename | Kebab-case name by the rule, content identical. Commit 1. Planning counted 710, and `013-code-conventions/scratch/counts.txt` holds 715 Swift files |
| `transcriber-app/native/TranscriberNative/Package.swift` | Modify | The eleven test file names in the `sources:` list. Commit 2 |
| 13 Swift files that name another file in a string or a comment | Modify | The file name only. Four of them are the suites that read source files |
| 8 scripts under `transcriber-app/scripts`, 2 CI workflows and 1 HTML file | Modify | The file name only |
| 13 Markdown files under `transcriber-app/` | Modify | The file name only, 130 mentions |
| `transcriber-app/fork/conversion/renames.json` | Modify | 712 entries, old path to new path |
| `transcriber-app/fork/conversion/exclusions.txt` | Modify | Two file lines get their new names |
| `transcriber-app/fork/README.md` | Modify | 51 mentions and one line in the change table |
| `references/data-model.md` | Modify | The mentions of app source files |
| `references/history-and-open-items.md` | Modify | One new dated line. Old lines stay |
| `scripts/fork.sh` | Modify | Not in the plan. `TEST_FILTERS` gained five suite names and lost `CustomWordMatcherTests`. Commit 2 |
| `transcriber-app/fork/conversion/kebab_names.py`, `test_kebab_names.py`, `README.md` | Modify | Not in the plan. The brand list gained `IPhone` and `QoL`. Commit 2 |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Commit 1 holds only renames with identical content: `git show -M100% --name-status --format=` lists 712 lines, each starting with `R100`. The planned count was 710. |
| REQ-002 | No Swift file but `main.swift` and `Package.swift` has a capital letter or an underscore in its base name. |
| REQ-003 | `logic_diff.py` over both commits with the rename map prefixed by `transcriber-app/`, on `transcriber-app/native` and `transcriber-app/scripts`, lists only the workflow `swift.yml`, which it compares byte for byte, and `ForkQueryPlanTests.swift`, whose built file name follows the rename. It prints `logic_changes=2`. The planned wording was `logic_changes=0`, and the operator accepted the change on 2026-12-07. |
| REQ-004 | Every line that `kebab_names.py refs` finds outside the dated timeline sits in a file that holds old names by design: the map, a test fixture, the delta file, tool tests, rule examples and the outside library `LLM.swift`. `dangling` adds only `CustomWordMatcher.swift` and `LLM.swift` to the count it printed before the phase. The planned wording was a count of 0 and the same `dangling` count, and the operator accepted the change on 2026-12-07. |
| REQ-005 | The whole filter list passes from the tree with the baseline counts, `bash scripts/fork.sh build` ends with its `ok` line and `delta_check` prints `delta=same`. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-006 | `renames.json` holds 712 entries, `kebab_names.py check` ends with `collisions=0` and every name in the `sources:` list of `Package.swift` exists on disk. |
| REQ-007 | The tracked file names in the tree match the rename map by exact case: `git ls-files` shows `models.swift` and `llm.swift` and no `Models.swift` or `LLM.swift`. |
| REQ-008 | The proof in `scratch/proof.txt` stands in place of the short deep review, by the operator's answer of 2026-12-07 `Accept the proof, no review`. The review with two lineages of three iterations did not run. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `git ls-files 'transcriber-app/*.swift' | sed 's#.*/##' | grep -vxE 'main\.swift|Package\.swift' | grep -c '[A-Z_]'` prints 0.
- **SC-002**: `git log --follow --oneline -- transcriber-app/native/TranscriberNative/Sources/TranscriberApp/controller.swift | wc -l` prints more than 2, so the history of the largest file reads through the rename.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A reference is missed, so a test, a script or the opt-in test list names a file that is gone | High | The tool searches every tracked file for every old base name. Two workers hunt for built names and globs. The four suites that read source files are in the gate, `dangling` counts names that point nowhere and every name of the `sources:` list is checked on disk |
| Risk | A rename that changes case only fails on this case-insensitive disk or leaves the old name in a build copy | Medium | `kebab_names.py apply` moves such a file in two steps. The build copy's source folders are deleted once before the gate, so `rsync` writes the new names. Planning showed in a scratch folder that git records `Models.swift` to `models.swift` as `R100` |
| Risk | Two files get one name | High | `kebab_names.py check` runs before any move. Planning measured 0 collisions in a folder, 0 in a target and 0 with other files |
| Risk | Commit 1 does not build, because the manifest and the tests still hold the old names | Medium | Both commits are made in one task and pushed together. The gate and the build run on the state after commit 2, in the work copy first. The README says that commit 1 is a rename-only commit, for anyone who bisects |
| Risk | A stale SwiftPM build folder keeps old file paths and fails | Low | If the gate names a missing old file, `$C/spm/test` and `$C/spm/release` are deleted once and the gate runs again. That costs one full rebuild |
| Risk | Every later upstream change arrives under a name the tree no longer has | High | Accepted by the operator. `renames.json` maps each path, and phase 025 builds the merge on it |
| Risk | Private symbols get new mangled names, because Swift derives them from the file name | Low | They stay inside the binary. No test and no script reads them. The marker and settings checks of the build read string literals, which do not change |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: `kebab_names.py apply` moves the 712 files in under 2 minutes.

### Security
- **NFR-S01**: No dispatch brief holds meeting content, a personal name, an email address or a key. A brief names upstream source paths and convention rules only.

### Reliability
- **NFR-R01**: `kebab_names.py apply` stops at the first failed move and prints the path. It never overwrites an existing file.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: a file that already has its kebab-case name is not in the map. Planning found none.
- Maximum input: 363 files move in the folder `Sources/TranscriberApp` alone.
- Failure path: a collision makes `kebab_names.py check` end with `collisions=<n>` and exit 1, and no file moves.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 22/25 | 712 moves and the reference edits in 46 files |
| Risk | 20/25 | A missed reference breaks a build path, and the phase raises the cost of every upstream update |
| Research | 10/20 | Collisions, references and the compile were measured in planning |
| **Total** | **52/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Answered on 2026-12-06, question Q2: every Swift file gets a kebab-case name, except `main.swift`.
- Decided in planning and reported to the operator: `Package.swift` keeps its name too, because SwiftPM requires it. Vendored and generated Swift files are renamed with the rest, and their content stays untouched.
- Answered on 2026-12-06: `Short exception list`. Six brand words stay whole: `ICloud`, `ChatGPT`, `CoreML`, `OpenAI`, `LiteRT` and `RoPE`. Measured with the list: 710 renamed, 12 names differ from the plain rule and 0 collisions.
- Answered on 2026-12-07: `Add iPhone and QoL`. The list has eight words with `IPhone` and `QoL`.
- Answered on 2026-12-07: `Accept the proof, no review`. The fan-out review does not run.
- Answered on 2026-12-07: `Accept all four`. The hand edit of the built file name in `fork-query-plan-tests.swift`, the reworded acceptance rows, the count 712 in place of 710 and the gate list change stand.
- No question is open.
<!-- /ANCHOR:questions -->

---
