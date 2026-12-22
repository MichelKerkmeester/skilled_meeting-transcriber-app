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
    last_updated_at: "2026-12-22T04:00:00Z"
    last_updated_by: "worker"
    recent_action: "Closed child 009 at head 6261b280"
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
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Build | scratch/build.log prints the ok line for com.skilled.transcriber and build exit=0 |
| Gate runs | both gate logs in scratch/ read 4069 tests in 344 suites passed with gate exit=0 at `ce4fe16a` |
| Later commit | `ff2447b5` was covered by the identity suites only, 87 tests in 6 suites. The landing gate runs everything again |
| Checkers | convention, catalog, playbook and licence checks report no violation, README images stale=0 and the checker tests print OK |
| Strict validation | strict validation prints RESULT: PASSED with 0 errors and 0 warnings |
| Done-check | scratch/done-check.log ends RESULT: PASS |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

- The upload of the release waits for a fresh yes of the operator.
<!-- /ANCHOR:limitations -->
