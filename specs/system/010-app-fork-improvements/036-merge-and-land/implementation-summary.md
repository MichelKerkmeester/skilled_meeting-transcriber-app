---
title: "Implementation Summary"
description: "The 034 recording and models build and the 035 UI build are merged in a scratch clone, gated twice, built, landed on main in the Skilled Transcriber repo and mirrored into AI Systems, and installed with a backup."
trigger_phrases:
  - "merge and land implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/036-merge-and-land"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "recb-lane"
    recent_action: "Closed the 036 records in the recB lane on 2026-12-18"
    next_safe_action: "Operator installs the Metal Toolchain and reruns the installed-app checks"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "recb-lane-036"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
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
| **Completed** | 2026-12-11, both repos pushed, installed with a backup, records closed on 2026-12-18 in the recB lane |
| **Status** | Done: closed on 2026-12-18 in the recB lane, the Metal toolchain rebuild and the installed-app scenario run deferred to the operator |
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
| New clone at `~/transcriber-recovery/merge-036` | `~/transcriber-recovery/merge` already held a clone from 2026-12-10, and overwriting it could not be undone |
| Gate cache cloned from 035, module caches removed | The first gate run failed because the Clang module caches held the 035 path; nothing in the merged code was at fault |
| Name baseline from 035's `refine/gate-final2.log` | The first comparison used the log from before 035's verify pass (1880 tests) and showed 13 new names; the final log (1886) matches exactly |
| `Spec:` without the `specs/` prefix | The hook and every earlier commit use `<track>/<packet>/<phase>` |
| AI Systems push not forced | The route gate blocked on an unrelated hub, and the override needs the operator's yes. The operator approved it on 2026-12-11 and the push went through (AC-008) |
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
| RecB lane re-check 2026-12-18 | Both builds present at HEAD, validator on this folder prints RESULT: PASSED | `app/fork/features.tsv:25-31`, `app/fork/markers.json:19-25`, `scripts/fork.sh:79,264,266` |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **AI Systems push resolved.** The push was blocked on the route gate until the operator approved the one-push override on 2026-12-11 (AC-008). The pre-rewrite commit ids of AC-005 and AC-006 no longer resolve in this checkout after the 2026-12-17 fresh-history rewrite (108). The merged content is verified at HEAD (`app/fork/features.tsv:25-31`, `app/fork/markers.json:19-25`, `scripts/fork.sh:79`).
2. **No MLX shader library.** The Metal Toolchain was still not installed after 30 minutes of polling, so Granite Speech 4.1 and Voxtral Mini show the shader message until one is present (open item 15).
3. **No live check.** No playbook scenario ran on the installed app, and the 035 live check in the running app is still the operator's.

### Operator items

1. Install Xcode's Metal Toolchain and rebuild, or place a matching `mlx.metallib`, so Granite Speech 4.1 and Voxtral Mini lose the shader message (history open item 15, T026 skipped). Never ticked here.
2. Run the playbook scenarios and the 035 live check on the installed app (T027 skipped). Never ticked here.
<!-- /ANCHOR:limitations -->
