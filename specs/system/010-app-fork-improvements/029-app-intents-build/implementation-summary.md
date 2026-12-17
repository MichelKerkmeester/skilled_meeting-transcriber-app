---
title: "Implementation Summary"
description: "The fork build now carries the Shortcuts metadata. Not committed, MUE-228 not run."
trigger_phrases:
  - "app intents build implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/029-app-intents-build"
    last_updated_at: "2026-12-09T00:35:02Z"
    last_updated_by: "generate-context"
    recent_action: "Built, verified and reviewed the xcodebuild switch"
    next_safe_action: "Commit on the operator go-ahead, then run MUE-228 by hand"
    packet_purpose: "Purpose: The fork build holds `Metadata.appintents`, and `verify_app` fails when it is missing or lacks the six actions, so a later change cannot take the actions away without a red build."
    blockers: []
    key_files:
      - "scripts/fork.sh"
      - "muesli-app/scripts/build_native_app.sh"
      - "muesli-app/native/muesli-xcode/project.yml"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-029-app-intents-build"
      parent_session_id: null
    session_ref:
      runtime: "claude"
      sessionId: "c2a0d5b8-6ca1-43b3-9270-872970d69744"
      workspace: "~/MEGA/Development/AI Systems/AI Systems/Muesli Meeting Transcriptions"
      savedAt: "2026-12-09T00:35:02Z"
      locatorKind: "transcript_path"
      version: 1
    completion_pct: 10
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
| **Spec Folder** | 029-app-intents-build |
| **Completed** | Built and verified on 2026-12-09. The commit and MUE-228 are open |
| **Level** | 2 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

`bash scripts/fork.sh build` now builds the app through xcodebuild. The staged app holds `Contents/Resources/Metadata.appintents` with the six muesli actions, and `verify_app` fails when the metadata is missing or lacks one of them. Nothing was installed.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| `scripts/fork.sh` | Modified | The Xcode path, a settings file that leaves out two kinds of file, `verify_shortcuts` and the unregister step |
| `muesli-app/fork/README.md` | Modified | Build settings, the seventh check and the change row |
| `muesli-app/ARCHITECTURE.md` | Modified | The build paragraph, ADR-010 superseded by ADR-012 |
| `muesli-app/feature-catalog/app-shell/app-intents.md` | Modified | The fork build carries the metadata |
| `muesli-app/manual-testing-playbook/app-shell/app-intents.md` | Modified | The skip precondition |
| `references/history-and-open-items.md` | Modified | One dated line |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The main session wrote and ran everything, with no implementation worker. The xcodebuild path was probed first in its own stage folder. It failed twice and built on the third try. The check was written from the measured file and tried on doctored copies. A two-lineage review ran in a scratch clone.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Leave out the app shell READMEs through `XCODE_XCCONFIG_FILE` | Both copy to one `Resources/README.md`. `project.yml` is frozen |
| Leave out the MLX `.metal` files, install nothing | The Metal Toolchain is missing and no build of this fork carried a shader library |
| Unregister the intermediate app after each build | It holds the same six actions under another bundle id |
| Read the action keys of `extract.actionsdata` | A key names one action |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Release build | `ok` line ends with `fork settings, fork markers, Shortcuts metadata` |
| Metadata | Six action keys and six auto shortcuts |
| Negative | Six doctored copies and one signed bundle without the file fail |
| Incremental build | One intent removed gives five actions, all removed gives no `extract.actionsdata` |
| Signature, entitlements, LocalVQE | Same as before, deep check passes |
| Gate | 906 tests in 43 suites, 904 names equal |
| Tool tests and checkers | 318 OK, `violations=0`, `delta=same files=56` |
| Build time | 16s warm before. After: 688s first, 19s warm. One changed file: 144s before, 329s after |
| Review | pt-20: 0 P0, 0 P1, 17 P2, `scratch/review-triage.txt` |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Not run as an app.** No agent opened the staged app. Whether it starts and whether the Shortcuts app lists the actions is MUE-228, the operator's run.
2. **No MLX shader library**, as before. MLX features are expected not to work in this fork. Not run.
3. **`dev-test.sh` and the release scripts** still fail on this tree, on the same two causes.
4. **`verify_app` does not check linked libraries.** They were checked once by hand.
5. **A build after a source change is slower**, because the app is compiled twice.
<!-- /ANCHOR:limitations -->


---
