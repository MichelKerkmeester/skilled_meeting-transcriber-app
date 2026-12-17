---
title: "Checklist: public-repo-scrub-and-apache-license"
description: "What had to be true before the scrub and relicense count as done, and how each line was proven."
trigger_phrases:
  - "public repo scrub checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: public-repo-scrub-and-apache-license

A line is ticked only when the command beside it ran and its output was read. Manual lines stay open for the operator.

## Filing rules

- [x] The hook reads `filing_rules`, `strategy_person` and `company_folder` from `local-settings.json`. Met: `cd83866`, done-check leg 2.
- [x] With the operator's values the decisions are unchanged. Met: the old and new `decide()` agree on 1656 cases (every term-list title, its upper-case form and 30 edge titles, times three participant lists, times filed and unfiled).
- [x] With no settings, or broken settings, the hook files nothing and never crashes. Met: the side-by-side run gives only `unmatched`, and `FallbackTests` cover a missing file, bad JSON, a wrong shape, a bad regex and a rule with no folder.
- [x] The tests prove every rule kind from fixture settings. Met: `tests/test_file_new_meeting.py`, root tests 28 OK.
- [ ] The main session installs `pub-local-settings.json` as the live `local-settings.json`. Manual.

## Scrub

- [x] No real meeting title, folder, meeting id or transcript quote in the committed tree. Met: the final scan in `implementation-summary.md`.
- [x] The local runtime links are ignored. Met: `.gitignore`, done-check leg 7.

## License

- [x] Root `LICENSE` is the Apache text and root `NOTICE` holds the upstream MIT notice verbatim. Met: `check_licenses.sh` `missing=0`, and it fails on a broken copy.
- [x] Every first-party claim says Apache 2.0 and every third-party entry keeps its license. Met: done-check leg 6.
- [x] Past changelog versions and `app/LICENSE` are untouched. Met: `git diff 38eccfd HEAD --stat -- app/LICENSE` is empty, and only the pending files `app/changelog/v0.1.1.0.md` and `changelog/v0.1.11.0.md` changed, by one line each.
- [ ] The About screen reads right in the installed app, with VoiceOver. Manual.

## Renders, build and gate

- [x] The reference set is re-taken and `check_set.py` passes. Met: 191 pictures, all linked, none blank.
- [x] The build prints its `ok` line. Met: `logs/build.log`.
- [x] Both gate runs pass with at least 2928 tests. Met: `logs/gate1.log` and `logs/gate2.log`.
- [ ] Push branch `pub`. Manual, the operator's.
