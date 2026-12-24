---
title: "Implementation Summary"
description: "Models that only the project publishes download from the project's own release, and that release is staged for the operator."
trigger_phrases:
  - "phase 009 implementation summary"
  - "own download mirror implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/116-identity-cleanup/009-own-download-mirror"
    last_updated_at: "2026-12-22T11:00:00Z"
    last_updated_by: "worker"
    recent_action: "Removed two cleanup downloads whose file names carry the former name"
    next_safe_action: "Ask the operator for the upload yes, then follow scratch/upload-command.txt"
    blockers: []
    key_files:
      - "scratch/manual.md"
      - "scripts/done-check.sh"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "identity-009-closing-2026-12-22"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 009-own-download-mirror |
| **Completed** | 2026-12-22, closed in the identity lane |
| **Level** | 2 |
| **Status** | Done: closed on 2026-12-22 at head `6261b280` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

Models that only the project publishes download from the project's own release, and that release is staged for the operator.

- 248 files with checksums are staged: 222 model files, 18 manifests, the signed cleanup catalog with its signature and six licence and notice texts.
- The licence and notice texts are tracked in `app/docs/models/licences/`. `scripts/add-licence-files.py` puts them in the staged release and fails when a manifest has no text for its licence. The upload command sends them first.
- Third-party copyright lines name their own authors again, the Whisper entry carries both copyright lines and every path in the notices exists. `scripts/checks/check_notice_lines.py` finds both kinds of fault, and `scripts/check_licenses.sh` runs it.
- The release scripts put the update feed on the release the app reads it from. The feed step ran in a scratch folder for a first and a second release. No release was made, so the whole script is untried. The preproduction feed has a release of its own, because the `latest` address skips prereleases.
- The app names one mirror address and checks each manifest against a pinned digest before it reads it.
- Seven model groups stay with their publisher because their licence does not clear a copy.
- `MirrorHostTests` scans sources, scripts and tests for the former hosts.
- Two cleanup downloads left the app on 2026-12-22, because their published file names carry the former name. **Pro Cleanup (LFM 2.5)** is gone, and a stored choice of it loads as **Cleanup Lite**, the default that works with every transcription model. Until it is downloaded, the runtime uses a downloaded model that fits the selected transcription model, and asks for one when none fits. **Pro Cleanup (Gemma 4)** stays: it already ran on its MLX files, so only the unused LiteRT descriptor went.
- The first launch deletes the LFM model once, when the install record in its folder names the repository. The library copy leaves that model behind.
- Until the upload the common speech models come from their public repository, and Phonon 2.5, the cleanup models and the Cotypist models cannot be downloaded anew. Copies on the Mac keep working.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The identity lane built it in its own clone, in commits that each name this packet. The build ran in the lane cache and the gates ran in the shared queue. Nothing was pushed, uploaded or installed.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

- The signing key for the update feed and the catalog is new. The former key belongs to the upstream project.
- Operator decision of 2026-12-22 on the two file names: "Remove these two downloads". The name exception stays limited to repository ids.
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Build | scratch/build.log prints the ok line for com.skilled.transcriber and build exit=0 |
| Gate runs | both gate logs in scratch/ read 4069 tests in 344 suites passed with gate exit=0 at `ce4fe16a` |
| Later commit | `ff2447b5` was covered by the identity suites only, 87 tests in 6 suites. The landing gate runs everything again |
| Two removed downloads | the stored-choice tests fail on the code before with 18 issues and pass at `5ac22c32`. The wider suites show three failing tests outside the gate list, and the same three fail without this change |
| Checkers | convention, catalog, playbook and licence checks report no violation, README images stale=0 and the checker tests print OK |
| Strict validation | strict validation prints RESULT: PASSED with 0 errors and 0 warnings |
| Done-check | scratch/done-check.log ends RESULT: PASS |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

- The upload of the release waits for a fresh yes of the operator.
- LiteRT files of an earlier Gemma cleanup download stay on disk, because nothing in that folder names a repository. **Delete** on that model removes them, and the app shows that button only while the MLX files are there. An LFM folder from before install records existed stays as well.
- Both full gates and the build at the head with the two removals are left to the landing.
<!-- /ANCHOR:limitations -->
