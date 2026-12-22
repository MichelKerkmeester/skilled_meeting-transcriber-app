---
title: "Feature Specification: Phase 108: public-repo-scrub-and-apache-license"
description: "Scrub the operator's own meeting titles, folders, meeting ids and transcript quotes from the tracked tree, move the filing rules into the git-ignored local settings and relicense first-party code under Apache 2.0 before the first push to the new public repository."
trigger_phrases:
  - "public repo scrub"
  - "apache license relicense"
  - "filing rules local settings"
  - "root notice file"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 108: public-repo-scrub-and-apache-license

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P0, it blocks the first push to the new public repository |
| **Status** | Done: closed on 2026-12-18, landed on the integration branch from its refined head, the public push stays with the operator |
| **Created** | 2026-12-17 |
| **Branch** | `pub` in `~/transcriber-recovery/land/pub/src`, from the local import commit `38eccfd` |
| **Parent Spec** | ../spec.md |
| **Phase** | 108 |
| **Owner** | Headless Opus medium build session, started by the operator's main session |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Operator Decisions (verbatim, 2026-12-17)

- Scrub scope: "Genericize, specs public (Recommended)"
- License: "Apache 2.0"
- Timing: "Before the first push (Recommended)"

### Problem Statement

The old public repository was deleted and replaced by `MichelKerkmeester/skilled_meeting-transcriber-app` with fresh history, so no personal detail leaks. The imported tree still named the operator's own folders and recurring team meeting titles in the filing hook, the references, the playbook, the catalog, tests and an early spec packet. The history and model comparison references named real meeting ids and quoted real transcripts. The tree also claimed MIT for first-party code, while the new repository's first commit carries the Apache License 2.0.

### Purpose

The tracked tree carries no real meeting title, folder name, meeting id or transcript quote, the filing hook keeps its exact behaviour with the operator's settings, and every first-party license claim says Apache 2.0 while the upstream MIT notice survives verbatim.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- `scripts/file_new_meeting.py` reads its ordered rules from `filing_rules` in the git-ignored `local-settings.json`, beside `strategy_person` and `company_folder`. With no settings it files nothing and never crashes.
- A tracked `local-settings.example.json` with invented folders and titles, documented in `references/filing.md` and `references/user-guide.md`.
- The operator's real rules in `~/transcriber-recovery/builds/pub-local-settings.json`, outside every repository.
- Invented titles and folders in tracked docs, playbook scenarios, catalog entries, tests and specs. Meeting ids and transcript quotes leave the history, model comparison and system map references.
- `.gitignore` ignores the local runtime links `/.opencode`, `/.pi`, `/.skilled` and `/.vibe`.
- A root `NOTICE` and Apache 2.0 for every first-party license claim, with each third-party entry keeping its own license.
- Re-taken About reference renders, the build and two gate runs.

### Out of Scope

- Past changelog versions, which are history.
- `app/LICENSE`, which stays the upstream-only MIT copy.
- The push, the install and any edit of the live tree.

### Files to Change

| Area | Files |
|------|-------|
| Filing hook | `scripts/file_new_meeting.py`, `local-settings.example.json`, `tests/test_file_new_meeting.py`, `tests/test_resummarize_meetings.py` |
| Scrubbed docs | `references/` (filing, user guide, history, improving meetings, system map, vocabulary), `feature-catalog/filing/`, `manual-testing-playbook/filing/`, both index files, `ROUTER.md`, `SKILL.md`, `scripts/export_notes.py`, `specs/system/003-library-open-items/` |
| License | `NOTICE`, `THIRD-PARTY-NOTICES`, `README.md`, `app/README.md`, `app/CONTRIBUTING.md`, `app/fork/README.md`, `references/code-conventions.md`, the About screen sources and tests, `fork-branding-tests.swift`, `scripts/check_licenses.sh`, `app/fork/conversion/convention_check.py` and its test, every first-party SPDX header, the About catalog and playbook entries, the pending changelogs |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | The filing rules live in local settings | With the operator's values the decisions equal the old code on every case. With no settings every meeting stays unfiled and nothing crashes |
| REQ-002 | No private term in the committed tree | The final term scan lists only common words, invented fixtures and the owner's copyright line |
| REQ-003 | Apache 2.0 for first-party code | `git grep -n -w MIT` outside history shows only upstream and third-party claims, and `NOTICE` holds the upstream MIT notice byte for byte |
| REQ-004 | The tree still builds and passes | `fork.sh build` prints its `ok` line and both gate runs pass with zero failures and at least 2928 tests |

### P1 - Required

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-005 | Checkers keep their baselines | Root and conversion tests pass, convention 0 violations, catalog its one known finding, playbook 0, licenses `missing=0`, README images PASS |
| REQ-006 | About renders match the code | The About pictures are re-taken and `check_set.py` passes |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: An old and new side-by-side run of the filing decision over every title in the private term list, its upper-case forms and edge variants gives zero differences.
- **SC-002**: The done-check passes every automatic leg.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | The live hook runs with no `filing_rules` until the real settings file is installed | New meetings stay unfiled, which is the safe outcome | The main session installs `pub-local-settings.json` as `local-settings.json` |
| Risk | Files that grew from the upstream project now carry an Apache-2.0 SPDX line | A reader may read the line as upstream's license | `NOTICE` and `app/LICENSE` keep the upstream MIT notice, and the operator decides whether to use `Apache-2.0 AND MIT` instead |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

| ID | Question | Default taken |
|----|----------|---------------|
| Q1 | Should app sources that grew from upstream carry `Apache-2.0`, `MIT` or `Apache-2.0 AND MIT` in their SPDX line? | `Apache-2.0` on every first-party file, MIT kept on the two ported third-party files. Default, pending operator |
| Q2 | Should the custom word `ZenChef` in the config snapshot be replaced? | Kept: it is a public product name and the snapshot mirrors the live config. Default, pending operator |
<!-- /ANCHOR:questions -->
