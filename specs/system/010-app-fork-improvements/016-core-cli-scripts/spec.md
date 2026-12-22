---
title: "Feature Specification: Phase 16: core-cli-scripts"
description: "170 files of the core library, the CLI, the app shell, the icon library, the C and Objective-C bridges and the build scripts follow no sk-code convention. This phase converts their headers, sections and comments in the tree, as one commit with no logic change."
trigger_phrases:
  - "core cli scripts"
  - "phase 16 core cli scripts"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 16: core-cli-scripts

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the recA lane |
| **Created** | 2026-12-06 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 16 of 26 |
| **Predecessor** | 015-file-names |
| **Successor** | 017-app-sources-a-l |
| **Handoff Criteria** | The phase's commit is on `main`, `logic_diff.py` prints `logic_changes=0` for it, `delta_check` prints `delta=same`, the whole filter list passes with the baseline of phase 013 and `bash scripts/fork.sh build` ends with its `ok` line |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 16** of the Skilled Transcriber app fork improvements specification. It converts the core library, the CLI, the app shell, the icon library, the C and Objective-C bridges and the build scripts to the sk-code conventions for headers, sections and comments. It edits the tree, which is the source since phase 014, and lands as one commit. It changes comments and blank lines only.

**Scope Boundary**: The 170 files matched by `native/TranscriberNative/Sources/TranscriberCore/**`, `Sources/TranscriberCLI/**`, `Sources/TranscriberAppShell/**`, `Sources/AudioGraphExceptionBridge/**`, `Sources/LocalVQEBridge/**`, `native/TranscriberNative/Package.swift`, `native/AIElementsSwift/**` without its tests, `native/CotypistInputMethod/**` and `scripts/**`, 35,292 lines. Shell and Python scripts get the header and divider lines as pure insertions. No existing script line changes, no `set -euo pipefail` is added and no docstring is added, because each of those can change what a script does. `Package.swift` keeps `// swift-tools-version: 5.9` as its first line. Vendored and generated files are out, by the exclusion list of phase 013. No file is renamed, created or deleted here: phase 015 renamed them already.

**Dependencies**:
- Phase 013 for the conventions file, the tools and the baseline
- Phase 014 for the source-tree model and `fork-delta.txt`
- Phase 015 for the final file names
- Phase 015 only for commit order

**Deliverables**:
- One commit on `main` that changes comments and blank lines in the files of this phase
- A line in the change table of `transcriber-app/fork/README.md`
- `scratch/proof.txt` with the proof lines and `scratch/commit.txt` with the commit id
- No new test suite, so `TEST_FILTERS` in `scripts/fork.sh` stays as phase 013 left it
- A review part in `specs/system/013-phase-reviews`

**Swarm**: 13 workers at most: 5 on `go`, 4 on `vibe`, 4 on `devin` and 0 on `codex`. Work units: about 13 slices, one wave. One slice per worker. `codex` stays out of the slices and reads the shell and Python insertions of this phase, read-only. The counts follow the independent slices of this phase, one file in exactly one slice and one slice in one worktree, with a cap of 20. No route documents a rate limit, so the first wave starts half the workers.

**Upstream overlap**: Every later upstream change to these files meets converted comments. On 2026-12-06 upstream `main` had changed 201 Swift files that the tree also holds, 178 of which the fork had not touched before the conversion.

**Upstream update cost**: Medium. An upstream update is a three-way merge per file, so a converted comment conflicts only where upstream changed the same or a neighbouring line. The planning simulation of 2026-12-06 counted 39 conflicted Swift files with the conversion and 14 without it. `../spec.md` holds the procedure.

**User-visible check after install**: None of its own. The app behaves as before. The install check is in phase 026.

**Worth doing**: Yes. The operator asked for the whole forked app on 2026-12-06.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The 170 files of the core library, the CLI, the app shell, the icon library, the C and Objective-C bridges and the build scripts carry no component header, mix comment styles and name upstream issue numbers in comments. A reader who knows the sk-code conventions of this system finds none of them in the app it ships.

### Purpose
Every in-scope file of the core library, the CLI, the app shell, the icon library, the C and Objective-C bridges and the build scripts passes the convention check, and a token comparison proves that the commit changed no logic.

### Rules Applied
These rules are quoted from the skill files. `transcriber-app/fork/code-conventions.md`, which phase 013 writes, holds the Swift form of each.

- sk-code has no Swift surface. `.skilled/skills/sk-code/shared/references/universal/code-quality-standards.md` section 6 says: "sk-code does not own Go, React/Next.js server code, generic Node.js, React Native or Swift." The Swift mapping is therefore derived from the universal rules.
- Header: "File has appropriate header comment identifying the component" (`.skilled/skills/sk-code/sk-code-skilled/assets/checklists/universal-checklist.md` section 2).
- Sections: "Use numbered section dividers to organize code" (`.skilled/skills/sk-code/sk-code-skilled/references/shared/universal-patterns/organization-security-and-examples.md` section 2).
- Comments: "Comments explain WHY (never WHAT) and describe the code as it is now" (`.skilled/skills/sk-code/sk-code-quality/references/code-style-guide.md` section 1).
- Capital: "Every inline comment sentence MUST start with a capital letter" and placement: "Place comments on the line BEFORE the code they describe" (`.skilled/skills/sk-code/sk-code-skilled/references/shared/universal-patterns/naming-and-commenting.md` section 3).
- Pointers: "Never name a specific instance of an ephemeral tracking artifact in a comment" and history: "each comment describes what the code does now, never how it got there" (`code-style-guide.md` section 4).
- Dead code: "No commented-out code: delete it" (`code-quality-standards.md` section 3, rule `floor.commented-out-code`).
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ python3 -I scratchpad/measure.py   # counts on 2026-12-06 at commit dce2325
phase scope: 170 files, 35292 lines (96 Swift, 41 shell, 27 Python, 3 Objective-C, 2 headers, 1 C)
whole app: 713 Swift files, 273225 lines
comment lines in Swift: 3630 doc, 3798 line, of which 1233 start lowercase, 226 trailing, 257 MARK
comment lines with an issue or PR id: 12 in 11 files
$ python3 -I scratchpad/v2/merge_sim.py   # upstream v0.8.6 against main, 2026-12-06
Swift files upstream changed that the tree holds: 201. Untouched by the fork: 178
three-way merge conflicts today: 14 files, 34 hunks
with a simulated header, capital, trailing-comment and label conversion: 39 files, 67 hunks
$ grep -c 'tests in' specs/system/010-app-fork-improvements/012-dictionary-ui-sort-filter-tags/implementation-summary.md
4   # line 112 reads: 764 tests in 35 suites passed
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Add the component header to each of the 170 files, with the mechanical script
- Capitalize comment sentences and move trailing comments to the line before, with the mechanical script
- Rewrite or delete comments that repeat the code, name an issue or PR number or tell history, with the swarm
- A file of 200 lines or more also gets numbered `// MARK: - N. NAME` dividers around the order it already has. No declaration moves.
- Land the result in the tree and add its line to the fork README

### Out of Scope
- Any code token, string literal, identifier or declaration order - the request is behavior-preserving
- File renames - phase 015 owns them
- Splitting a file past 500 lines - a split moves `private` and `fileprivate` members and so changes an interface
- New doc comments on public API - sk-code leaves the doc comment form to the surface, and inventing them would be the largest diff of all
- Vendored and generated files - their license and provenance text stays byte-identical
- A formatter run - upstream configures none

### Files to Change

Source paths are relative to the system folder. `$S` is `transcriber-app/native/TranscriberNative/Sources` and `$T` is `transcriber-app/native/TranscriberNative/Tests/TranscriberTests`. Counts were measured on 2026-12-06 at commit `dce2325`, with patches 0001 to 0014 applied.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `native/TranscriberNative/Sources/TranscriberCore/**`, `Sources/TranscriberCLI/**`, `Sources/TranscriberAppShell/**`, `Sources/AudioGraphExceptionBridge/**`, `Sources/LocalVQEBridge/**`, `native/TranscriberNative/Package.swift`, `native/AIElementsSwift/**` without its tests, `native/CotypistInputMethod/**` and `scripts/**` | Modify | 170 files: header, comment form and hygiene, dividers from 200 lines |
| `transcriber-app/fork/README.md` | Modify | One line in the change table |
| `references/history-and-open-items.md` | Modify | One dated timeline line |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | `python3 -I transcriber-app/fork/conversion/convention_check.py` over this phase's file list prints `violations=0`. |
| REQ-002 | `python3 -I transcriber-app/fork/conversion/logic_diff.py` between the tree before and after the phase prints `logic_changes=0`. No code token, string literal or declaration order differs. |
| REQ-003 | `delta_check` prints `delta=same`: the files whose logic differs from the upstream base are exactly the ones `fork-delta.txt` lists. |
| REQ-004 | The whole filter list of `scripts/fork.sh` passes from the tree with the baseline of phase 013, and `bash scripts/fork.sh build` ends with its `ok` line. |
| REQ-005 | Every license, copyright, attribution, provenance and tool directive line is byte-identical after the phase, and no excluded file changed. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-006 | The commit touches only files of this phase's list plus the fork README and the timeline, so it reverts alone. |
| REQ-007 | The short deep review ran with two lineages of three iterations, and each P0 or P1 finding is fixed or answered in the review report. |
| REQ-008 | The reworded comments of every slice were read by a different model than the one that wrote them, for changed meaning only. Each was judged `same` or went back to its original wording, and `scratch/reader.tsv` records it. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `gate "$(gate_list)"` prints the baseline result line of phase 013 and then `gate exit=0`.
- **SC-002**: `python3 -I "$K/logic_diff.py" --repo "$A" --base HEAD~1 --head HEAD | tail -n 1` prints `logic_changes=0 files_checked=170` after `land`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A worker changes a code token, a string literal or the order of declarations by accident | High | `logic_diff.py` compares every changed file with comments and whitespace stripped and must print `logic_changes=0` per slice and for the whole phase. The delta check, the whole filter list and the release build run after it |
| Risk | A comment rule deletes a license, copyright, attribution or provenance line | High | The exclusion list keeps vendored and generated files out. The license guard greps the landed diff for those words and must print 0 |
| Risk | A rewritten comment states something the code does not do | Medium | A worker may fix the form of a comment and may delete a comment that repeats the code. It never invents a reason. The review samples one file in ten |
| Risk | A later upstream update conflicts where upstream changed a line next to a converted comment | Medium | The planning simulation of 2026-12-06 counted 25 more conflicted files than the 14 the fork has today. `../spec.md` states the cost and phase 026 measures it on the real tree |
| Dependency | The Vibe plan budget, the opencode-go quota and the Devin quota | A run fails with `402 API budget exhausted` or a `429` loop | Move that slice to another DeepSeek route. If all three are out, stop and report. Never fall back to the LLM Gateway |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: A wave of 13 workers finishes its slices in under 30 minutes. The pilot of phase 013 measures the real rate.

### Security
- **NFR-S01**: No dispatch brief holds meeting content, a personal name, an email address or a key. A brief names upstream source paths and convention rules only.

### Reliability
- **NFR-R01**: A slice that fails its check twice keeps the mechanical layer only, so one bad file never blocks the phase.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: a file with no comment gets the header and nothing else.
- Maximum input: a file past 3,000 lines is one slice of its own and is worked in several runs by the same worker, one after another.
- Failure path: a worker that changes a file outside its list fails `slice_merge`, which prints `changed a file outside its list` and returns 1.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 22/25 | 170 files, 35,292 lines, one commit |
| Risk | 18/25 | No logic may change, and the tree is the only copy of the source |
| Research | 8/20 | The rules and the tools come from phase 013 |
| **Total** | **48/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Answered on 2026-12-06: questions Q1 to Q8 of `../spec.md`. This phase follows them.
- None of its own.
<!-- /ANCHOR:questions -->

---
