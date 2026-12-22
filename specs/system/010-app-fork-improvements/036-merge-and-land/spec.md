---
title: "Feature Specification: Phase 36: merge-and-land"
description: "Merges the two gated fork builds of phases 034 and 035 in a scratch clone, gates the merged tree, lands it on main in the Skilled Transcriber repo and the AI Systems mirror, and installs it with a backup."
trigger_phrases:
  - "merge and land"
  - "phase 36 merge and land"
  - "merge 034 and 035"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 36: merge-and-land

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the recB lane, the Metal toolchain rebuild and the installed-app scenario run deferred to the operator |
| **Created** | 2026-12-11 |
| **Branch** | none; merged in the clone `~/transcriber-recovery/merge-036`, landed on `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 36 of 37 |
| **Predecessor** | 035-ui-build |
| **Successor** | 037-screenshot-reference |
| **Handoff Criteria** | The merged tree passes the gate twice with every baseline test name present, `fork.sh build` prints `ok`, the checkers hold the baseline, both repos carry the commits on `origin/main`, and the installed app passes `scripts/status.sh` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 36** of the app fork improvements. It joins the two builds that phases 034 and 035 handed back as patches against the same main HEAD.

**Scope Boundary**: the union of the paths in `../034-recording-and-models/scratch/034.patch` (120 files) and `../035-ui-build/scratch/035.patch` (156 files), plus the history row for the install. No new feature work.

**Dependencies**:
- Both patches made against main at `a46e415`, closed and validated in their own packets
- The gate helpers of phase 035 (`~/transcriber-recovery/035-work/bin/gate.sh`, `docchecks.sh`) and the anchor fixer `~/transcriber-recovery/032z/bin/fix_anchors3.py`

**Deliverables**:
- `scratch/merge.patch` against `a46e415`
- Commits on `origin/main` of the Skilled Transcriber repo and one mirror commit in the AI Systems repo
- An installed build with an app and config backup, recorded in `references/history-and-open-items.md`
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
Phases 034 and 035 were built in parallel clones from the same HEAD and share 32 files. Either patch alone applies to main, but applying both needs a merge, and the merged tree has never been gated or built.

### Purpose
One merged tree that holds both builds, passes the same gate both builds passed, and is landed and installed.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ git apply --index 034.patch && git commit   (clone of main at a46e415)
$ git apply --3way 035.patch
26 files with conflicts: scripts/fork.sh, fork/README.md, fork/features.tsv,
fork/markers.json, fork/conversion/fork-delta.txt, references/history-and-open-items.md,
feature-catalog/feature-catalog.md and 19 catalog entries
$ fix_anchors3.py
fixed 21 skipped 0
$ docchecks.sh merge-036
anchors: entries=267 anchors=811 violations=1
playbook: scenarios=267 entries=267 violations=0
convention sources: violations=21
convention tests: violations=0
```
The one anchor violation is the `agent-terminal` line of `features.tsv`, present in both source clones before the merge.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Merge 034 then 035 in a fresh clone and resolve each conflict so both sides' intent survives.
- Gate the merged tree: the full test gate twice, `fork.sh build`, the doc checkers.
- Land the merged diff on the main tree as a short series of conventional commits and push.
- Mirror the changed Skilled Transcriber paths into the AI Systems repo in one commit and push.
- Install the build with a backup and record the install.

### Out of Scope
- New features or fixes beyond what the merge needs - both builds are closed in their own packets.
- `meeting-notes/`, `config.json`, `local-settings.json` and the app data folder - private data the merge never reads.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| Paths of `034.patch` and `035.patch` | Modify/Create/Delete | The merged result |
| `references/history-and-open-items.md` | Modify | A dated install row |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The merged tree keeps both builds: every test name of both final gate logs runs, and every feature, marker and test filter of both sides is present |
| REQ-002 | The merged tree passes the gate twice and `fork.sh build` prints its `ok` line |
| REQ-003 | The checkers hold the baseline or better: anchors 1 or lower, playbook 0, convention 21 and 0 |
| REQ-004 | Nothing lands on main before REQ-002 and REQ-003 hold |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-005 | Each Skilled Transcriber commit carries a body, a `Spec:` trailer and a `Commit-Id` trailer, and both repos push to `origin/main` |
| REQ-006 | The AI Systems Skilled Transcriber subtree equals the nested HEAD tree after the mirror commit |
| REQ-007 | The install keeps an app and config backup, passes `scripts/status.sh` and is recorded in the history file |
| REQ-008 | The AI Systems mirror commits reach `origin/main` of the AI Systems repo without a gate override the operator did not approve |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: Two gate runs on the merged tree pass and show no name of the union baseline missing.
- **SC-002**: `git rev-parse HEAD:<Skilled Transcriber path>` in the AI Systems repo equals `git rev-parse HEAD^{tree}` of the nested repo.
- **SC-003**: `scripts/status.sh` prints no failing check after the install.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | AI Systems pre-push route gate | Mirror push blocked by unrelated hubs | Stop and report, no override without asking |
| Risk | A clean text merge that compiles but drops one side's tests | Silent loss of coverage | Compare test names against the union of both final gate logs |
| Risk | Install while a meeting records | Lost recording | Check `transcriber-cli info` first, quit Skilled Transcriber only gracefully |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: N/A, both patches are fixed inputs.
- Maximum input: 243 files in the merged diff; `git apply --check` runs before `git apply`.
- Failure path: a gate failure not fixed in three tries stops the run before landing.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- The AI Systems push waited for the operator and closed on 2026-12-11: the operator approved the one-push route gate override and the push went through (`99f459709..b4a18d139 main -> main`, AC-008).
<!-- /ANCHOR:questions -->
