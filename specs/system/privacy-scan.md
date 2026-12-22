---
title: "Privacy Scan: Skilled Transcriber Spec Packets"
description: "What the move of the Skilled Transcriber spec packets into the tracked system track removed, and the scan that proves it."
trigger_phrases:
  - "Skilled Transcriber spec privacy scan"
  - "spec packet privacy"
importance_tier: "normal"
contextType: "general"
---

# Privacy Scan

> The scan run on 2026-12-14 over the spec packets moved from the local personal track into the tracked system track.

---

## 1. SCOPE

The scan covers every file under `specs/system/` that git will track after the `.gitignore` rules: 755 files including this report. The heavy evidence stays on the machine: logs, patches, screenshots, recordings, clones, review lineages and research iteration folders.

The two input lists came from the live library through `transcriber-cli` and were read into temporary files outside the repository. Neither list is written here.

---

## 2. BLOCKLIST

| Source | Size | Use |
| --- | --- | --- |
| People linked in the library | 27 rows, 22 names after speaker labels, 20 after two interface fixture rows | Person names, full and first name |
| Meeting titles | 65 unique, 63 after two single generic words | Meeting titles |
| Email addresses | Every match of an address pattern | Addresses |
| Company domain | One domain | Addresses on that domain |
| Library folder names | 5 distinctive names | Judged not blocklisted: the tracked `references/system-map.md` already publishes the folder tree |

Words kept as generic system vocabulary: the company name, interface labels, product names, service names, dates, meeting ids and the library folder names above.

---

## 3. REPLACEMENTS

| Kind | Count | Replacement |
| --- | --- | --- |
| Operator's first name | 55 | the operator |
| Colleague first name | 3 | a colleague |
| Colleague surname | 1 | a colleague |
| Meeting-title fragment held as a person row | 2 | a team, then reworded by hand |
| Meeting title in screenshot evidence | 1 | a team meeting |
| Email address | 0 | The one match was already `person@example.com` |
| Company domain | 0 | No hit |

No requirement, decision or evidence was deleted. Sentences that read badly after the mechanical pass were reworded in five files:

| File | What changed |
| --- | --- |
| `003-library-open-items/spec.md` | Two daily titles replaced by "one daily" and "another" |
| `003-library-open-items/description.json` | A possessive restored |
| `010-app-fork-improvements/040-dictionary-people-redesign/redesign-proposal.md` | The duplicate-pair quote uses colleague A and colleague B |
| `010-app-fork-improvements/068-today-card-click-actions/spec.md` | The screenshot quote reads "16:45 to 17:00, a team meeting" |
| `016-speaker-identification/004-cli-speaker-assignment/decision-record.md` | The two gaps read "one colleague's name" and "a team name" |

---

## 4. RESULT

| Packet folder | Files | Hits |
| --- | --- | --- |
| `001-skilled-transcriber-meetings-skill` | 8 | 0 |
| `002-skill-upgrade-cli-and-workflows` | 25 | 0 |
| `003-library-open-items` | 7 | 0 |
| `004-external-style-readme` | 7 | 0 |
| `005-library-optimize-and-export` | 7 | 0 |
| `006-slack-call-auto-record` | 8 | 0 |
| `007-fork-in-repo-and-repin` | 8 | 0 |
| `008-improvement-research` | 6 | 0 |
| `009-app-improvement-research` | 6 | 0 |
| `010-app-fork-improvements` | 600 | 0 |
| `011-fork-patch-deep-review` | 8 | 0 |
| `012-competitor-idea-designs` | 7 | 0 |
| `013-phase-reviews` | 7 | 0 |
| `015-dictionary-meeting-vocabulary-research` | 8 | 0 |
| `016-speaker-identification` | 39 | 0 |
| Track root files, including this report | 4 | 0 |
| **Total** | **755** | **0** |

Every file is at zero. The table groups the files by packet because a 754-row table of zeros adds nothing.

---

## 5. HOW TO RERUN

1. Build the name and title lists from `transcriber-cli speakers people` and `transcriber-cli meetings list`, into files outside the repository.
2. List the tracked candidates with `git status --porcelain --untracked-files=all -- specs/system`.
3. Search each file for the names, the titles, an address pattern, the company domain and the distinctive folder names.
4. Expect zero. A hit is a person name or a meeting title that belongs in a role placeholder, not in the repository.

---

## 6. WHAT SHIPS

755 files, 7.03 MB, and no file over 500 KB. The 20 largest, in KiB:

| File | KiB |
| --- | --- |
| `010-app-fork-improvements/spec.md` | 144 |
| `016-speaker-identification/decision-record.md` | 88 |
| `010-app-fork-improvements/decision-record.md` | 84 |
| `010-app-fork-improvements/033-ui-references/ui-polish-plan.md` | 68 |
| `010-app-fork-improvements/012-dictionary-ui-sort-filter-tags/plan.md` | 68 |
| `016-speaker-identification/004-cli-speaker-assignment/decision-record.md` | 60 |
| `016-speaker-identification/002-people-page-and-assignment/tasks.md` | 56 |
| `010-app-fork-improvements/061-component-library/research.md` | 56 |
| `010-app-fork-improvements/040-dictionary-people-redesign/redesign-proposal.md` | 56 |
| `010-app-fork-improvements/022-feature-catalog/tasks.md` | 56 |
| `011-fork-patch-deep-review/plan.md` | 52 |
| `010-app-fork-improvements/033-ui-references/ui-improvements-plan.md` | 52 |
| `016-speaker-identification/002-people-page-and-assignment/implementation-summary.md` | 48 |
| `011-fork-patch-deep-review/tasks.md` | 44 |
| `010-app-fork-improvements/031-cli-dictionary/tasks.md` | 44 |
| `016-speaker-identification/002-people-page-and-assignment/spec.md` | 40 |
| `010-app-fork-improvements/070-chat-popover-redesign/spec.md` | 40 |
| `010-app-fork-improvements/033-ui-references/README.md` | 40 |
| `010-app-fork-improvements/028-native-folder-names/tasks.md` | 40 |
| `010-app-fork-improvements/028-native-folder-names/plan.md` | 40 |
