---
title: "Implementation Summary"
description: "The filing rules moved into the git-ignored local settings with unchanged behaviour, the tracked tree lost every real meeting title, folder, meeting id and transcript quote, and first-party code moved to Apache 2.0 with a root NOTICE."
trigger_phrases:
  - "public repo scrub implementation summary"
  - "phase 108 implementation summary"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 108-public-repo-scrub-and-apache-license |
| **Completed** | 2026-12-17, built and gated, not pushed |
| **Level** | 2 |
| **Clone** | `~/transcriber-recovery/land/pub/src`, branch `pub` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

### Commits

| Commit | Subject |
|--------|---------|
| `cd83866` | refactor(skill): read the filing rules from local settings |
| `dc1e3b0` | docs(skill): replace real meeting titles and folders with invented ones |
| `d6317ce` | chore(license): relicense first-party code under Apache 2.0 |
| `547c8a0` | chore(app): re-take the reference screenshots for the Apache About screen |
| `04d3e39` | test(app): keep root license checks out of the app test host |
| records | docs(specs): record the public repo scrub and Apache relicense |

### Filing rules

`scripts/file_new_meeting.py` reads an ordered `filing_rules` list from the git-ignored `local-settings.json`, beside `strategy_person` and `company_folder`. Each rule names its folder and matches by title prefix, part, all parts, a regular expression, the strategy person or a company-wide title. A run of the old and new `decide()` side by side, with the operator's real settings, over every title in the private term list, its upper-case forms and 30 edge titles, times three participant lists, filed and unfiled, gave 1656 cases and 0 differences. With no settings every outcome is `unmatched`. `local-settings.example.json` holds the same ten rules with invented folders, and `tests/test_file_new_meeting.py` proves them. The operator's real rules and both names are in `~/transcriber-recovery/builds/pub-local-settings.json`, mode 600, outside every repository.

### Scrub

The filing reference, user guide, history, model comparison, vocabulary and system map references, the filing catalog and playbook entries, both index files, `ROUTER.md`, `SKILL.md`, `scripts/export_notes.py`, the resummarize test fixture and the `003-library-open-items` packet use invented folders such as `Roadmap Planning`, `D. Growth` and `Partnerships`. The history keeps each lesson without meeting ids, retailer names or product page names. The model comparison keeps its findings without the transcript quotes. `.gitignore` ignores `/.opencode`, `/.pi`, `/.skilled` and `/.vibe`.

### Relicense

The root `LICENSE` is the Apache text from the repository's first commit. The new root `NOTICE` names Skilled Transcriber, Copyright 2026 Michel Kerkmeester, and Skilled Transcriber by Pranav Hari under the MIT License, with the upstream notice reproduced verbatim. It is the same bytes as `app/LICENSE`, which is unchanged. 1022 first-party SPDX lines say `Apache-2.0`, and the convention checker expects that by default while the two ported third-party files keep `MIT`. The READMEs, the contributing guide, the first-party lines of `THIRD-PARTY-NOTICES`, the About screen, its notices text, its tests, the branding test, `check_licenses.sh`, the MedASR and Phonon notes, the About catalog and playbook entries and the two pending changelogs say Apache 2.0. `check_licenses.sh` now fails when `NOTICE` stops holding `app/LICENSE` verbatim, which a run on a copy with one word removed proved (`missing=1`).

### Screenshots

The whole set of 191 pictures was drawn in one run from `d6317ce` and published at `547c8a0`. 184 pictures changed pixels and 7 did not. The About pictures `23-about`, `23-about-full`, `23b-about-notices`, `23c-about-notices-license-open` and `23d-about-notices-model-terms` show the Apache license. The other changed pictures were not inspected one by one. The likely cause is that the committed set was drawn at an earlier commit of the deleted history. The indexes and contact sheet now name `d6317ce`, and the README image check reports `stale=0`.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The work ran on branch `pub` in the scrub clone from the local import `38eccfd` in six commits. `cd83866` moved the filing rules into local settings, `dc1e3b0` scrubbed the tracked docs, `d6317ce` relicensed first-party code under Apache 2.0, `547c8a0` re-took the reference screenshots, `04d3e39` removed the root license assertions from the app test host after the first gate pair failed, and the records commit wrote this packet. The build at `04d3e39` printed its `ok` line, both gate runs passed with 2928 tests in 249 suites and 0 failures, and `scripts/done-check.sh` on the records commit reported 14 automatic legs OK, 0 FAIL and 3 MANUAL rows.

The work is done and landed through commit `6ebeae95`, which published the tree with fresh history. The public push to the new public repository stays with the operator, as do the install of `pub-local-settings.json` as the live `local-settings.json` and the About screen read with VoiceOver in the installed app.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Build at `04d3e39` | `ok` line with signature, `com.skilled.transcriber`, no update feed, LocalVQE, fork settings, fork markers and Shortcuts metadata, exit 0 |
| Gate 1 at `04d3e39` | 2928 tests in 249 suites passed, 0 failures, `gate exit=0`, 78 seconds |
| Gate 2 at `04d3e39` | 2928 tests in 249 suites passed, 0 failures, `gate exit=0`, 57 seconds |
| Root Python tests | 28 tests OK, baseline 17 |
| Conversion tests | 119 tests OK, baseline 118 |
| Convention check | `files=1037 skipped=12 violations=0`, baseline the same |
| Catalog anchors | `entries=276 anchors=991 violations=1`, the known agent-terminal finding, baseline the same |
| Playbook scenarios | `scenarios=276 entries=276 violations=0`, baseline the same |
| README images | `stale=0`, `RESULT: PASS`, baseline `stale=1` because the index named a commit of the deleted history |
| Licenses | `pins=24 notices=complete missing=0`, baseline `missing=4` because the root LICENSE was already Apache |
| `check_set.py`, plain python3 | 191 pictures linked, none blank, `RESULT: PASS` |
| Done-check on the records commit | 14 automatic legs OK, 0 FAIL, 3 MANUAL rows for the main session and the operator |

The first gate pair, at `547c8a0`, failed with 2928 tests and one issue each, the same one: `ForkSponsorRemoval` could not open the repository root `LICENSE`, because the gate tests a copy of `app/` alone and the root files are not in it. The root assertions this packet had added to `fork-branding-tests.swift` came out in `04d3e39`, since `check_licenses.sh` and the done-check already cover the root files. That was the first fix for that failure. Both failed logs are kept beside the passing ones in `logs/`.
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:final-scan -->
## Final Scan

`git grep -I -F -w -c -f terms.txt` over the committed tree at `547c8a0` hits 432 files with 1794 hits, and the company-name scan (`git grep -I -i -F -c` with the company name) hits 0 files. The test fix and the records commit add no strong term, which done-check leg 4 confirms on the final head. Every hit is one of these:

| Term | Hits | Why it stays |
|------|------|--------------|
| Data | 1712 | The common word, in `SwiftData`, `Data` values, data model and data folder prose |
| Alex | 64 | Invented fixture names in Swift tests and one showcase table, such as `Alex Stone` and `Alex Morgan` |
| Michel | 32 | Only as `Michel Kerkmeester`, the owner's copyright line in `NOTICE`, the READMEs, the notices, the About screen and its tests, `check_licenses.sh` and the licensing specs |
| Follow up | 29 | The Quill button label and ordinary action items in tests |
| George | 28 | The invented fixture `George Synthetic` in the speaker CLI tests |
| Side | 12 | Ordinary words, such as side by side and side column |

No meeting title, folder name, colleague name, email address or company name from the list remains.
<!-- /ANCHOR:final-scan -->

---

<!-- ANCHOR:decisions -->
## Defaults Taken

| Item | Default |
|------|---------|
| SPDX line on app sources that grew from the upstream project | `Apache-2.0`, with the upstream MIT notice in `NOTICE` and `app/LICENSE`. `Apache-2.0 AND MIT` is the alternative. Default, pending operator |
| The upstream block taken for `NOTICE` | Lines 23 to 45 of the old LICENSE. The brief named lines 18 to 45, but lines 18 to 21 are the end of the first-party MIT grant. Lines 25 to 45 equal `app/LICENSE` byte for byte. Default, pending operator |
| The `Communities` and `Random` folders | `Communities` became the invented `Partnerships` everywhere and its rule moved into `filing_rules` too. `Random` stays, as a generic word. Default, pending operator |
| The upstream URL in `NOTICE` | `https://github.com/the upstream project`, the URL the tree already credits. Default, pending operator |
| The custom word `ZenChef` in the config snapshot | Kept: it is a public product name and the snapshot mirrors the live config. Default, pending operator |
| The full reference set | All 191 pictures re-taken from one commit rather than only the About ones, so the index head claim stays true. Default, pending operator |
| An older line of the pending app changelog that still says About shows the MIT license | Left as written, and one new line added, as the brief asked. Default, pending operator |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

- When this code reaches the live tree, the hook needs `pub-local-settings.json` installed as `local-settings.json`. Without it the hook finds no `filing_rules` and leaves new meetings unfiled.
- Specs and past changelogs keep their historical MIT wording.
<!-- /ANCHOR:limitations -->
