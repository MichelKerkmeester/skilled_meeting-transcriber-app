---
title: "Implementation Plan: Phase 108: public-repo-scrub-and-apache-license"
description: "How the filing rules move into local settings, how the tracked tree is scrubbed of private terms and how first-party code is relicensed under Apache 2.0, with the checks that prove each step."
trigger_phrases:
  - "public repo scrub plan"
  - "apache relicense plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 108: public-repo-scrub-and-apache-license

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

Three commits of work and one records commit, on branch `pub` in the scrub clone, before the first push to the new public repository. The filing hook keeps its behaviour, the docs lose every private term, and the license moves to Apache 2.0 with a root `NOTICE`.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Done

- The old and new filing decisions agree on every case, and the no-settings case leaves every meeting unfiled.
- The final term scan and the company-name scan list only explained hits.
- `fork.sh build` prints its `ok` line, and both gate runs pass with zero failures and at least 2928 tests.
- Root tests, conversion tests and the convention, catalog, playbook, README image and license checkers hold their baselines.
- `scripts/done-check.sh` fails only on manual rows.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Filing rules

`filing_rules` is an ordered list. Each entry has a `rule` number and a leaf `folder`, and one way to match: `title_starts`, `title_contains`, `title_contains_all`, `title_search` or `title_match` for titles, `"strategy_person": true` for rule 2 and `"company_wide": true` for rule 9. A rule with several match keys matches when any one does, which keeps the old rule 7 (contains or starts). `decide()` walks the list in order, so the old order and the ask case of rule 2 hold. A malformed rule is skipped with a warning on stderr, and an unreadable file means no rule applies.

### License layout

The root `LICENSE` is the Apache text from the repository's first commit. The root `NOTICE` names the product and its copyright holder and reproduces the upstream MIT notice, the same bytes as `app/LICENSE`. `scripts/check_licenses.sh` checks both, and fails when `NOTICE` no longer holds `app/LICENSE` verbatim. The convention checker expects `Apache-2.0` on first-party sources, `MIT` on the two ported third-party files and the old values on vendored folders.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. Filing hook, example settings and tests, then the real rules file outside the repository.
2. Scrub of the tracked docs, playbook, catalog, router and early spec packet.
3. Relicense: `NOTICE`, SPDX headers, the convention checker, notices, READMEs, About screen and tests, the license checker and the pending changelogs.
4. Renders, build and two gate runs in the shared build slot.
5. Records: this packet, the done-check and the summary.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Check | Proves |
|-------|--------|
| Old and new `decide()` side by side with the real settings | The rules move without a behaviour change |
| `tests/test_file_new_meeting.py` | Every rule kind from the example settings, the ask case, the fallback and a filing run on a copy |
| `check_licenses.sh`, plus a run on a broken `NOTICE` copy | The Apache and `NOTICE` layout, and that the verbatim check can fail |
| About and branding suites in the gate | The About screen and the root license files |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Python 3 | Internal | Available | The filing hook, the root tests, the conversion tests and `check_set.py` cannot run |
| bash and git | Internal | Available | `scripts/fork.sh`, `scripts/check_licenses.sh`, the two gate runs and `scripts/done-check.sh` cannot run |
| Private term list `~/transcriber-recovery/private-terms/terms.txt` | External | Present outside the repository | Done-check leg 4 has no term list to scan |
| Real filing rules `~/transcriber-recovery/builds/pub-local-settings.json` | External | Present outside every repository, mode 600 | The live hook finds no `filing_rules` and leaves new meetings unfiled |
| Build and gate logs `logs/build.log`, `logs/gate1.log` and `logs/gate2.log` | Evidence | Kept in the build clone per `implementation-summary.md` | Done-check leg 9 cannot bind the build and gate results to a commit |
| Committed tree at HEAD | Repository state | Landed in `6ebeae95` with fresh history | Done-check legs 4 to 8 and 10 to 12 cannot verify the tracked files |

No new external package is added.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is pushed and nothing is installed. Deleting branch `pub` in the scrub clone undoes the work. After a push, a revert of the three work commits restores the old tree, and the live hook keeps working from the real settings file either way.
<!-- /ANCHOR:rollback -->
