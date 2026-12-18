---
title: "Acceptance Criteria: public repository scrub and Apache 2.0 relicense"
description: "The criteria this packet must satisfy before it may be closed, each one met or deferred to the operator with its reason."
trigger_phrases:
  - "public repo scrub acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: public repository scrub and Apache 2.0 relicense

> A packet is closeable when every row below is `Met` or `Deferred to the operator` with its reason.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `108-public-repo-scrub-and-apache-license`
**Level:** 2
**Status:** Built on branch `pub`, not pushed
**Date:** 2026-12-17
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the operator's settings, When the hook decides, Then every outcome equals the old code | 1656 side-by-side cases, `differences 0` | Met | - |
| AC-002 | REQ-001 | Given no settings or broken settings, When the hook runs, Then it files nothing and does not crash | `FallbackTests` and the side-by-side `unmatched` run | Met | - |
| AC-003 | REQ-002 | Given the committed tree, When the private term list and the company name are scanned, Then only explained hits remain | Final scan in `implementation-summary.md`, done-check leg 4 | Met | - |
| AC-004 | REQ-003 | Given the license files, When checked, Then `LICENSE` is Apache, `NOTICE` holds the upstream MIT notice verbatim and first-party claims say Apache 2.0 | `check_licenses.sh` `missing=0`, done-check legs 5 and 6 | Met | - |
| AC-005 | REQ-004 | Given the render commit, When built and gated, Then the build prints `ok` and both gates pass with at least 2928 tests | `logs/build.log`, `logs/gate1.log`, `logs/gate2.log`, done-check leg 9 | Met | - |
| AC-006 | REQ-005 | Given the checkers, When run from HEAD, Then each holds its baseline | done-check legs 3 and 8 | Met | - |
| AC-007 | REQ-006 | Given the reference set, When re-taken, Then `check_set.py` passes and the README image check is not stale | `RESULT: PASS`, `stale=0` | Met | - |
| AC-008 | REQ-001 | Given the live tree, When the real rules file is installed, Then the live hook files by the operator's rules | `pub-local-settings.json` installed as `local-settings.json` | Deferred to the operator | The main session installs it, this session may not edit the live tree |
| AC-009 | REQ-003 | Given the installed app, When About is opened, Then the Licenses group and All notices read right, with VoiceOver | Manual pass | Deferred to the operator | No install from this session |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every row is met or deferred to the operator with its reason, the work is done and landed through commit `6ebeae95`, and the public push stays with the operator.
<!-- /ANCHOR:closure -->
