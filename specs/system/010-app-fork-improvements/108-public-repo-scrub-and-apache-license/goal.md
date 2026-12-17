---
title: "Goal: Phase 108: public-repo-scrub-and-apache-license"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "public repo scrub goal"
importance_tier: "important"
contextType: "planning"
---
# Goal: Phase 108: public-repo-scrub-and-apache-license

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Before the first push to the new public repository, remove every real meeting title, folder name, meeting id and transcript quote from the tracked tree, move the filing rules into the git-ignored local settings with unchanged behaviour, and relicense first-party code under Apache 2.0 with a root NOTICE that keeps the upstream Muesli MIT notice verbatim.

### Decisions

| ID | Decision |
|----|----------|
| D1 | Scrub scope "Genericize, specs public (Recommended)", license "Apache 2.0", timing "Before the first push (Recommended)", the operator's answers of 2026-12-17 |
| D2 | Work happens on branch `pub` in the scrub clone. No push, no install and no edit of the live tree |
| D3 | Past changelog versions and `app/LICENSE` stay untouched |
<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] `scripts/file_new_meeting.py` reads `filing_rules` from `local-settings.json` and matches the old decisions on every case.
- [x] The final term scan and the company-name scan list only explained hits.
- [x] `NOTICE` reproduces the upstream MIT notice verbatim and every first-party claim says Apache 2.0.
- [x] The build prints its `ok` line and both gate runs pass with at least 2928 tests.
- [x] `scripts/done-check.sh` fails only on manual rows.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Progress and evidence live in `implementation-summary.md`.
<!-- /ANCHOR:log -->
