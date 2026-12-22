---
title: "Implementation Plan: Phase 36: merge-and-land"
description: "How the 034 and 035 patches are merged in a scratch clone, gated with the 035 helpers, then landed on main in both repos and installed with a backup."
trigger_phrases:
  - "merge and land plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 36: merge-and-land

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI on macOS, Swift Testing, bash, Python checkers |
| **Clone** | `~/transcriber-recovery/merge-036`, cloned from main at `a46e415` |
| **Cache** | `~/Library/Caches/transcriber-fork-recovery-036`, an APFS clone of the 035 cache with its module caches removed |
| **Testing** | `035-work/bin/gate.sh` (the `TEST_FILTERS` of `scripts/fork.sh`), `fork.sh build`, `docchecks.sh` |

### Overview
034 is applied and committed first, then 035 is applied with a three-way merge. Conflicts are resolved by a script that keeps both sides where both appended and takes one side where only `line N` anchors differ; the anchor fixer then recomputes every moved anchor. The merged tree is gated before anything touches main.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Both patches reproduce byte for byte from their clones (`git diff --binary a46e415`)
- [x] Both clones are based on `a46e415`, the main HEAD

### Definition of Done
- [x] The gate passes twice with no union baseline name missing
- [x] `fork.sh build` prints its `ok` line in the recovery cache
- [x] The checkers hold the baseline
- [x] Both repos pushed, the install verified and recorded. Evidence: the Skilled Transcriber push, install and record are done (T011, T014, T015) and the AI Systems push closed on 2026-12-11 with the operator-approved override (AC-008)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- Append conflicts (`TEST_FILTERS`, `features.tsv`, `markers.json`, the catalog's feature table, the history rows) take 034's lines then 035's.
- `fork-delta.txt` takes the sorted union of both `only-new` lists.
- `fork/README.md` keeps 034's settings sentence (the WAV default) and the marker sentence is recounted from `markers.json`.
- Catalog entries whose two sides differ only in `line N` take 034's side; `fix_anchors3.py` then moves each anchor to the symbol's line in the merged source.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Merge
Clone, apply 034, apply 035 three way, resolve, fix anchors, recount markers.

### Phase 2: Gate
Gate twice, compare names, build, checkers, em dash scan, write `scratch/merge.patch`.

### Phase 3: Land
Apply to main, commit in a series with trailers, push, mirror into AI Systems, push.

### Phase 4: Install
Wait for the Metal Toolchain, check nothing records, build and install from main, verify and record.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit and view | Every suite in `TEST_FILTERS` | `gate.sh`, twice |
| Coverage of both sides | Test and suite names of both final gate logs | `036-work/bin/extract-names.sh` and `comm` |
| Build | Release build with the fork checks | `fork.sh build` |
| Docs | Catalog anchors, playbook, conventions | `docchecks.sh` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Recovery cache `transcriber-fork-recovery-036` | Internal | Green after the module caches were cleared | No gate outside the main cache |
| GitHub push for both remotes | External | Both green: the AI Systems push closed on 2026-12-11 with the operator-approved override (AC-008) | Commits stay local |
| Metal Toolchain download | External | Not installed after 30 minutes | The app ships without an MLX shader library |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN
Before landing, nothing changes on main. After landing, `git revert` of the series in each repo. After the install, the command `fork.sh install` prints restores the app and config backups.
<!-- /ANCHOR:rollback -->
