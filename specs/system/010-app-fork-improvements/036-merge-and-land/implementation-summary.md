---
title: "Implementation Summary"
description: "The 034 recording and models build and the 035 UI build are merged in a scratch clone, gated twice, built, landed on main in the Muesli repo and mirrored into AI Systems, and installed with a backup."
trigger_phrases:
  - "merge and land implementation summary"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 036-merge-and-land |
| **Completed** | 2026-12-11, except the AI Systems push |
| **Level** | 2 |
| **Hand-back** | `scratch/merge.patch`, 243 files, against the main tree at `a46e415` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

One merged tree holding both builds. 034 applied cleanly; 035 applied three way with 26 conflicted files. Seven were append conflicts where both builds added lines at the same spot: the test filters, the feature registry, the markers, the delta list, the catalog's feature table, the history rows and the fork README. Both sides were kept. The other 19 were catalog entries whose two sides differed only in a `line N` anchor; the anchor fixer then moved 21 anchors onto the merged sources. `settings-view.swift`, the shared file with the most risk, merged without a conflict.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The merged diff landed on main as five commits grouped by the last phase that touched each file: recording, models, notes and capabilities, UI polish, then every Markdown file in one docs commit. The commits in the middle of the series were not built on their own; only the final tree was gated. The AI Systems repo took the same paths through `git update-index` in one commit, then the install row in a second.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| New clone at `~/muesli-recovery/merge-036` | `~/muesli-recovery/merge` already held a clone from 2026-12-10, and overwriting it could not be undone |
| Gate cache cloned from 035, module caches removed | The first gate run failed because the Clang module caches held the 035 path; nothing in the merged code was at fault |
| Name baseline from 035's `refine/gate-final2.log` | The first comparison used the log from before 035's verify pass (1880 tests) and showed 13 new names; the final log (1886) matches exactly |
| `Spec:` without the `specs/` prefix | The hook and every earlier commit use `<track>/<packet>/<phase>` |
| AI Systems push not forced | The route gate blocked on an unrelated hub, and the override needs the operator's yes |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result | Evidence |
|-------|--------|----------|
| Full gate, twice | Pass, 1954 tests in 164 suites, 2486 names, `missing 0` | `036-work/logs/gate-1.log`, `gate-2.log` |
| Build, merge cache and main cache | `ok` line both times | `036-work/logs/build.log`, `build-main.log` |
| Checkers | anchors 1, playbook 0, convention 21 and 0 | `docchecks.sh` |
| Landed tree | main `76b7680` equals the gated clone | `git rev-parse HEAD^{tree}` |
| Install | signature ok, `status.sh` exit 0, new models listed, 0 metallib | `036-work/logs/install.log`, `status.log` |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **AI Systems push blocked.** `a6d8f8e8d` and `b4a18d139` sit on local `main` until the stale `cli-external-orchestration` manifest is re-minted or the operator approves the override.
2. **No MLX shader library.** The Metal Toolchain was still not installed after 30 minutes of polling, so Granite Speech 4.1 and Voxtral Mini show the shader message until one is present (open item 15).
3. **No live check.** No playbook scenario ran on the installed app, and the 035 live check in the running app is still the operator's.
<!-- /ANCHOR:limitations -->
