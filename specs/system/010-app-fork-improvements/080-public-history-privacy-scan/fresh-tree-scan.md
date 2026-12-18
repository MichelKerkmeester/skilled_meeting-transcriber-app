---
title: "Fresh tree privacy scan at the closure head"
description: "The sanitized private-term scan of the tracked files at the closure head of the fresh public history, with counts, file paths and triage classes only, plus the machine record the done-check recomputes against."
trigger_phrases:
  - "fresh tree privacy scan"
importance_tier: "normal"
contextType: "general"
---

# Fresh tree privacy scan at the closure head

Scan run on 2026-12-18 in the recD lane closure of this packet. The scan read a `git archive` copy of HEAD `4e1192f5` (tree `affdb197`) in a temporary folder outside the repository: 4041 tracked files. Nothing under the working folder was read, so `meeting-notes/`, `local-settings.json` and `config.json` stayed untouched. The blocklist was rebuilt at run time from the installed CLI (`speakers people` and `meetings list`) into temp files with restrictive permissions outside the repository: 29 terms, 21 single word and 8 multi word. The seven colleague first names the 2026-12-16 scan took from the lines commit `aa87809` removed were re-derived privately from that unreachable commit object and matched as whole words over the same tracked files. gitleaks 8.30.1 ran over the same copy. This file carries counts, commit ids, file paths and role placeholders only, never a matched value.

## History proof

- The history root is `7a448893` (`Initial commit`), the root of the fresh public history. The publish commit `6ebeae95` is its child and the origin/main tip, and the closure head descends from it.
- The pre-restart commits `aa87809` and `fad49d6` still exist as objects, but no ref reaches them. The name supplement the 2026-12-16 scan built from the lines `aa87809` removed applied to that old history only, and this scan does not rebuild it.
- The 272 commit header addresses at the scan head are all public forms, 0 outside them. The closure commits add only the same public GitHub noreply form.

## Findings and triage

Every finding below is also a machine line in the record block at the end, which `scripts/done-check.sh` recomputes over the checked tree. The check uses subset semantics: a recomputed finding must be recorded and may not grow, so later cleaning passes and a new private term fails.

### Addresses outside the reserved fixture forms

19 matches in 5 files. Every other address in the tree is a reserved fixture form (the example domains, the reserved test, invalid and example forms, the public GitHub noreply forms) or an image asset suffix, classed harmless.

| Files | Matches | Disposition |
|-------|---------|-------------|
| `app/muesli-native/tests/muesli-tests/google-calendar-tests.swift` and `app/muesli-native/sources/muesli-native-app/calendar-monitor.swift` | 9 | Fixture addresses at a domain that resolves with live mail service. Whether those mailboxes exist and whose they are is UNKNOWN. No operator or colleague data. Operator to confirm or move the fixtures to reserved domains |
| `app/muesli-native/tests/muesli-tests/dictation-store-tests.swift` | 3 | Fixture address at the upstream product domain, inherited from the public upstream project. Operator to confirm |
| `app/muesli-native/sources/muesli-native-app/resources/granola-export-guide.png` | 5 | Signing certificate metadata embedded by the image generator inside an AI-generated guide image: a certificate authority contact and a city name. Third-party tool metadata, not operator or colleague data |
| `THIRD-PARTY-NOTICES` | 2 | Open-source authors in copyright lines, public license attribution |

### Home folder paths

17 matches in 11 files.

| Files | Matches | Disposition |
|-------|---------|-------------|
| `specs/system/010-app-fork-improvements/074-flatten-app-layout/acceptance-criteria.md`, `specs/system/010-app-fork-improvements/074-flatten-app-layout/checklist.md`, `specs/system/010-app-fork-improvements/074-flatten-app-layout/implementation-summary.md`, `specs/system/010-app-fork-improvements/074-flatten-app-layout/tasks.md`, `specs/system/010-app-fork-improvements/075-sk-code-alignment/scripts/done-check.sh`, `specs/system/010-app-fork-improvements/077-sk-code-muesli-local-mode/scripts/done-check.sh`, `specs/system/010-app-fork-improvements/scripts/loop-done.sh` | 9 | The operator's own home folder in packet docs and done-check scripts. Operator review per the recorded borderline answer. Outside this lane's write authority, left as-is and listed as operator items |
| `app/fork/conversion/test_check_playbook_scenarios.py`, `app/muesli-native/tests/muesli-tests/agent-terminal-launch-plan-tests.swift`, `app/muesli-native/tests/muesli-tests/diagnostic-incident-tests.swift`, `app/muesli-native/tests/muesli-tests/muesli-history-skill-tests.swift` | 8 | Invented fixture paths in test data. Harmless |

### Secret shapes

1 match in 1 file: `app/fork/conversion/test_check_playbook_scenarios.py`, an obviously invented fixture key inside the private-term scanner's own test data. Harmless. gitleaks reported 0 findings over the same copy.

### Blocklist terms

29 terms at scan time. The 8 multi-word terms (full names and titles) match 0 files tree-wide. The 21 single-word terms match 132 files in union, and every match is one of these triaged groups. The groups overlap, so their file counts add up to more than 132.

| Group | Files | Disposition |
|-------|-------|-------------|
| The operator's own first name in copyright lines, repository URLs, the About screen and its tests | 50 | The owner's public identity in their own public repository, accepted in the repository restart scrub |
| The call-detection integration product name in docs, sources and tests | 74 | False positive, a product name rather than a private term |
| Two invented fixture first names in test data | 13 | Invented fixtures that coincide with library terms, one already dispositioned in the restart packet's summary table |
| One term matching only as a substring of a city name inside the guide image certificate metadata | 1 | False positive, third-party tool metadata |

No meeting title, folder name or colleague full name from the library appears in the tracked tree.

### Colleague first names from the removed lines

The 7 colleague first names the 2026-12-16 scan added as a supplement were re-derived privately from the lines the unreachable commit `aa87809` removed and matched case-insensitively as whole words over the 4041 tracked files at the same head. The two ordinary hyphenated words in that diff are not names. No name is written here. Four of the seven names match 0 files. Three names match 40 files in union, 82 occurrences: 18 text files and 22 binary assets.

| Files | Count | Matches | Disposition |
|-------|-------|---------|-------------|
| `SKILL.md` line 8 and `feature-catalog/filing/filing-rules.md` line 8 | 2 | 2 | The strategy person's first name survives in a discovery keyword and a trigger phrase after `aa87809` replaced it elsewhere. Private class: the repository rule says tracked files carry no colleague names. Outside this lane's write authority, left as-is and listed as an operator item |
| `app/muesli-native/sources/muesli-native-app/dictation-app-formatting.swift`, `app/muesli-native/tests/muesli-tests/dictation-app-formatting-tests.swift`, `app/muesli-native/tests/muesli-tests/global-search-match-text-tests.swift`, `app/muesli-native/tests/muesli-tests/meeting-detail-chrome-tests.swift`, `app/muesli-native/tests/muesli-tests/meeting-notes-markdown-block-tests.swift`, `app/muesli-native/tests/muesli-tests/meeting-now-overlay-tests.swift`, `app/muesli-native/tests/muesli-tests/meetings-folder-browser-tests.swift`, `app/muesli-native/tests/muesli-tests/meetings-list-layout-tests.swift`, `app/muesli-native/tests/muesli-tests/muesli-cleanup-v2-tests.swift`, `app/muesli-native/tests/muesli-tests/people-table-tests.swift`, `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift`, `app/muesli-native/tests/muesli-tests/transcript-turns-tests.swift`, `specs/system/010-app-fork-improvements/089-people-inline-fields/mockups/build-mockups.py`, `specs/system/010-app-fork-improvements/089-people-inline-fields/mockups/option-a-finder-list.html`, `specs/system/010-app-fork-improvements/089-people-inline-fields/mockups/option-b-cards.html`, `specs/system/010-app-fork-improvements/089-people-inline-fields/mockups/option-c-table-and-meetings-column.html` | 16 | 54 | Invented fixture first names across tests and generated mockups that coincide with two removed names, classed harmless by the invented-fixture rule |
| `app/assets/audio/bbc_world_news.mp3`, `app/assets/audio/ndtv.mp3`, `app/assets/screenshots/components/dark/meeting-discard-sheet-processing.png`, `app/assets/screenshots/screens/dark/01c-meetings-chat-panel-200.png`, `app/assets/screenshots/screens/dark/01c-meetings-chat-panel-min.png`, `app/assets/screenshots/screens/dark/01d-meetings-narrow.png`, `app/assets/screenshots/screens/dark/01i-meetings-unfiled.png`, `app/assets/screenshots/screens/dark/04j-meeting-markdown.png`, `app/assets/screenshots/screens/dark/05-meeting-transcript.png`, `app/assets/screenshots/screens/dark/07b-meeting-recording-capture-mode.png`, `app/assets/screenshots/screens/dark/14c-meetings-privacy-on.png`, `app/assets/screenshots/screens/dark/17b-dictionary-editing.png`, `app/assets/screenshots/screens/dark/23-about-full.png`, `app/assets/screenshots/screens/dark/29-settings-appearance-full.png`, `app/assets/screenshots/screens/dark/29-settings-appearance.png`, `app/assets/screenshots/screens/dark/31e-models-action-panel.png`, `app/assets/screenshots/screens/dark/42-sheet-new-contact.png`, `app/assets/screenshots/screens/dark/46g-panel-global-search-overlay.png`, `app/assets/superwhisper-logo.png`, `app/muesli-native/local-vqe/models/localvqe-v1.2-1.3M-f32.gguf`, `app/muesli-native/sources/muesli-native-app/resources/granola-export-guide.png`, `app/scripts/assets/dmg-background@2x.png` | 22 | 26 | Short 3-letter names appear in compressed bytes as coincidences. Harmless, no OCR read |

The seven names are not in the CLI blocklist rebuilt at run time, so `scripts/done-check.sh` re-derives them from the unreachable commit object when it is present and otherwise skips that leg. The record lines sum the matches of the seven names per path.

### Known limitations

- Matching is substring based and case sensitive. A new address inside an already triaged file passes when that file's count does not grow, and a new single-word term that matches only already triaged files passes the path check. The multi-word terms carry zero tolerance tree-wide.
- The colleague-name leg re-derives its seven names from the unreachable commit `aa87809` and matches whole words case-insensitively, unlike the substring blocklist. A fresh clone that lacks the unreachable object skips that leg. Binary assets are read as bytes, so short names hit compressed data as coincidences.
- Image and audio contents are read as bytes, not OCR. The guide image finding comes from its embedded metadata.
- The blocklist is rebuilt at run time, so a library change can grow a count and fail the check until the new term is triaged and this record is updated.

## Re-verification over the closure tree

After the closure edits, the same record mode ran over the staged closure tree before the commit and produced finding lines and totals identical to the block below. Only the tree sha and the tracked file count moved, because the closure added this file and rewrote the done-check. The done-check run after the commit reproves the same property against the landed tree.

## Machine record

```text
SCAN-RECORD-BEGIN
SCAN_TREE affdb1977a816701734f959bbc55b3c264c86fa0
SCAN_REF_NAME HEAD
TRACKED_FILES 4041
TERMS_TOTAL 29
TERMS_SINGLE 21
TERMS_MULTI 8
HISTORY_ROOT 7a448893d27841ba3aca464c6b24b3cd0399525e
UNREACHABLE aa878097fead6d77c0db4e9cabd1ef8dae6c6e91
UNREACHABLE fad49d6858e8adb9192033b08db059d06c930d79
HISTORY_EMAIL_TOTAL 272
HISTORY_EMAIL_NONFIXTURE 0
FINDING mailreview app/muesli-native/tests/muesli-tests/google-calendar-tests.swift 8
FINDING mailreview app/muesli-native/tests/muesli-tests/dictation-store-tests.swift 3
FINDING mailreview app/muesli-native/sources/muesli-native-app/resources/granola-export-guide.png 5
FINDING mailreview app/muesli-native/sources/muesli-native-app/calendar-monitor.swift 1
FINDING mailreview THIRD-PARTY-NOTICES 2
FINDING home app/fork/conversion/test_check_playbook_scenarios.py 1
FINDING home app/muesli-native/tests/muesli-tests/agent-terminal-launch-plan-tests.swift 4
FINDING home app/muesli-native/tests/muesli-tests/muesli-history-skill-tests.swift 1
FINDING home app/muesli-native/tests/muesli-tests/diagnostic-incident-tests.swift 2
FINDING home specs/system/010-app-fork-improvements/075-sk-code-alignment/scripts/done-check.sh 1
FINDING home specs/system/010-app-fork-improvements/scripts/loop-done.sh 1
FINDING home specs/system/010-app-fork-improvements/077-sk-code-muesli-local-mode/scripts/done-check.sh 1
FINDING home specs/system/010-app-fork-improvements/074-flatten-app-layout/implementation-summary.md 2
FINDING home specs/system/010-app-fork-improvements/074-flatten-app-layout/acceptance-criteria.md 1
FINDING home specs/system/010-app-fork-improvements/074-flatten-app-layout/tasks.md 1
FINDING home specs/system/010-app-fork-improvements/074-flatten-app-layout/checklist.md 2
FINDING secret app/fork/conversion/test_check_playbook_scenarios.py 1
FINDING block feature-catalog/notes-and-templates/summary-renderer.md 1
FINDING block app/feature-catalog/meeting-detection/browser-meeting-activity.md 1
FINDING block app/feature-catalog/meeting-detection/meeting-detection-signals.md 1
FINDING block app/feature-catalog/meeting-detection/call-end-detection.md 4
FINDING block app/feature-catalog/meeting-detection/auto-stop-meeting.md 4
FINDING block app/feature-catalog/app-shell/about-screen.md 1
FINDING block app/feature-catalog/search-and-insights/insights-share.md 1
FINDING block app/muesli-native/tests/muesli-tests/muesli-cli-tests.swift 1
FINDING block app/muesli-native/tests/muesli-tests/meeting-call-end-policy-tests.swift 1
FINDING block app/muesli-native/tests/muesli-tests/fork-branding-tests.swift 3
FINDING block app/muesli-native/tests/muesli-tests/meeting-split-service-tests.swift 2
FINDING block app/muesli-native/tests/muesli-tests/meeting-summary-client-tests.swift 3
FINDING block app/muesli-native/tests/muesli-tests/activity-list-layout-tests.swift 5
FINDING block app/muesli-native/tests/muesli-tests/meeting-detector-tests.swift 3
FINDING block app/muesli-native/tests/muesli-tests/meeting-candidate-resolver-tests.swift 24
FINDING block app/muesli-native/tests/muesli-tests/transcript-turns-tests.swift 14
FINDING block app/muesli-native/tests/muesli-tests/global-search-layout-tests.swift 2
FINDING block app/muesli-native/tests/muesli-tests/muesli-cleanup-v2-tests.swift 5
FINDING block app/muesli-native/tests/muesli-tests/speaker-cli-remove-person-tests.swift 23
FINDING block app/muesli-native/tests/muesli-tests/google-calendar-tests.swift 10
FINDING block app/muesli-native/tests/muesli-tests/agent-terminal-launch-plan-tests.swift 2
FINDING block app/muesli-native/tests/muesli-tests/meeting-notification-controller-tests.swift 4
FINDING block app/muesli-native/tests/muesli-tests/dictation-store-tests.swift 2
FINDING block app/muesli-native/tests/muesli-tests/dictation-app-formatting-tests.swift 1
FINDING block app/muesli-native/tests/muesli-tests/global-search-match-text-tests.swift 25
FINDING block app/muesli-native/tests/muesli-tests/meeting-exporter-tests.swift 2
FINDING block app/muesli-native/tests/muesli-tests/speaker-cli-binary-tests.swift 5
FINDING block app/muesli-native/tests/muesli-tests/contribution-milestone-tests.swift 1
FINDING block app/muesli-native/tests/muesli-tests/muesli-search-bar-tests.swift 10
FINDING block app/muesli-native/tests/muesli-tests/about-acknowledgements-tests.swift 2
FINDING block app/muesli-native/tests/muesli-tests/meeting-auto-stop-policy-tests.swift 1
FINDING block app/muesli-native/tests/muesli-tests/meeting-participant-store-tests.swift 11
FINDING block app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift 1
FINDING block app/muesli-native/tests/muesli-tests/diagnostic-incident-tests.swift 2
FINDING block app/muesli-native/sources/muesli-native-app/app-delegate.swift 1
FINDING block app/muesli-native/sources/muesli-native-app/meeting-detector.swift 1
FINDING block app/muesli-native/sources/muesli-native-app/resources/granola-export-guide.png 8
FINDING block app/muesli-native/sources/muesli-native-app/about-view.swift 2
FINDING block app/muesli-native/sources/muesli-native-app/meeting-now-overlay-logic.swift 1
FINDING block app/muesli-native/sources/muesli-native-app/about-acknowledgements.swift 5
FINDING block app/muesli-native/sources/muesli-native-app/app-identity.swift 1
FINDING block app/muesli-native/sources/muesli-native-app/meeting-notification-controller.swift 1
FINDING block app/muesli-native/sources/muesli-native-app/calendar-monitor.swift 1
FINDING block app/muesli-native/sources/muesli-native-app/meeting-candidate-resolver.swift 10
FINDING block app/muesli-native/sources/muesli-native-app/contribution-milestone-prompt.swift 1
FINDING block app/muesli-native/sources/muesli-native-app/diagnostic-incident.swift 2
FINDING block app/muesli-native/sources/muesli-native-app/muesli-settings-options.swift 1
FINDING block app/muesli-native/sources/muesli-native-app/google-calendar-client.swift 1
FINDING block app/muesli-native/sources/muesli-native-app/meeting-call-end-policy.swift 2
FINDING block app/muesli-native/sources/muesli-native-app/browser-meeting-activity-collector.swift 2
FINDING block app/changelog/README.md 1
FINDING block app/changelog/v0.1.1.0.md 1
FINDING block app/manual-testing-playbook/meeting-detection/call-end-detection.md 2
FINDING block app/manual-testing-playbook/meeting-detection/auto-stop-meeting.md 4
FINDING block app/manual-testing-playbook/app-shell/about-screen.md 1
FINDING block app/scripts/build_native_app.sh 1
FINDING block app/ai-elements-swift/sources/ai-elements-swift/ai-elements-showcase.swift 1
FINDING block app/design-system/assets/brand/assets.json 11
FINDING block changelog/v0.1.5.0.md 1
FINDING block changelog/README.md 1
FINDING block specs/personal/README.md 1
FINDING block specs/personal/z_archive/README.md 1
FINDING block specs/README.md 1
FINDING block specs/system/006-slack-call-auto-record/graph-metadata.json 1
FINDING block specs/system/006-slack-call-auto-record/implementation-summary.md 2
FINDING block specs/system/006-slack-call-auto-record/acceptance-criteria.md 6
FINDING block specs/system/006-slack-call-auto-record/description.json 1
FINDING block specs/system/006-slack-call-auto-record/tasks.md 6
FINDING block specs/system/006-slack-call-auto-record/plan.md 10
FINDING block specs/system/006-slack-call-auto-record/spec.md 9
FINDING block specs/system/006-slack-call-auto-record/decision-record.md 5
FINDING block specs/system/004-external-style-readme/spec.md 1
FINDING block specs/system/README.md 1
FINDING block specs/system/007-fork-in-repo-and-repin/implementation-summary.md 3
FINDING block specs/system/007-fork-in-repo-and-repin/acceptance-criteria.md 1
FINDING block specs/system/007-fork-in-repo-and-repin/tasks.md 1
FINDING block specs/system/007-fork-in-repo-and-repin/plan.md 1
FINDING block specs/system/007-fork-in-repo-and-repin/spec.md 1
FINDING block specs/system/010-app-fork-improvements/067-call-end-detection/graph-metadata.json 3
FINDING block specs/system/010-app-fork-improvements/067-call-end-detection/implementation-summary.md 8
FINDING block specs/system/010-app-fork-improvements/067-call-end-detection/acceptance-criteria.md 2
FINDING block specs/system/010-app-fork-improvements/067-call-end-detection/goal.md 1
FINDING block specs/system/010-app-fork-improvements/067-call-end-detection/description.json 2
FINDING block specs/system/010-app-fork-improvements/067-call-end-detection/tasks.md 9
FINDING block specs/system/010-app-fork-improvements/067-call-end-detection/checklist.md 4
FINDING block specs/system/010-app-fork-improvements/067-call-end-detection/plan.md 14
FINDING block specs/system/010-app-fork-improvements/067-call-end-detection/spec.md 40
FINDING block specs/system/010-app-fork-improvements/087-finder-folder-browser/mockups/c-outline/index.html 1
FINDING block specs/system/010-app-fork-improvements/087-finder-folder-browser/mockups/a-folder-grid/index.html 1
FINDING block specs/system/010-app-fork-improvements/087-finder-folder-browser/mockups/b-columns/index.html 1
FINDING block specs/system/010-app-fork-improvements/087-finder-folder-browser/scripts/generate-mockups.py 1
FINDING block specs/system/010-app-fork-improvements/078-fork-rebrand-and-sponsor-removal/implementation-summary.md 2
FINDING block specs/system/010-app-fork-improvements/078-fork-rebrand-and-sponsor-removal/goal.md 2
FINDING block specs/system/010-app-fork-improvements/078-fork-rebrand-and-sponsor-removal/checklist.md 1
FINDING block specs/system/010-app-fork-improvements/078-fork-rebrand-and-sponsor-removal/scripts/done-check.sh 2
FINDING block specs/system/010-app-fork-improvements/078-fork-rebrand-and-sponsor-removal/spec.md 6
FINDING block specs/system/010-app-fork-improvements/092-chat-skills-menu/mockups/option-a-grouped-menu.html 1
FINDING block specs/system/010-app-fork-improvements/092-chat-skills-menu/mockups/option-b-pinned-menu-shared-page.html 1
FINDING block specs/system/010-app-fork-improvements/081-public-readme-and-docs-marketing/graph-metadata.json 1
FINDING block specs/system/010-app-fork-improvements/081-public-readme-and-docs-marketing/tasks.md 1
FINDING block specs/system/010-app-fork-improvements/081-public-readme-and-docs-marketing/spec.md 3
FINDING block specs/system/010-app-fork-improvements/005-chime-detection-calendar-window/acceptance-criteria.md 2
FINDING block specs/system/010-app-fork-improvements/005-chime-detection-calendar-window/goal.md 1
FINDING block specs/system/010-app-fork-improvements/005-chime-detection-calendar-window/tasks.md 1
FINDING block specs/system/010-app-fork-improvements/005-chime-detection-calendar-window/plan.md 4
FINDING block specs/system/010-app-fork-improvements/005-chime-detection-calendar-window/spec.md 3
FINDING block specs/system/010-app-fork-improvements/064-meeting-now-overlay/implementation-summary.md 1
FINDING block specs/system/010-app-fork-improvements/047-raycast-layout-fidelity/audit.md 1
FINDING block specs/system/010-app-fork-improvements/spec.md 1
FINDING block specs/system/010-app-fork-improvements/033-ui-references/ui-improvements-plan.md 1
FINDING block specs/system/010-app-fork-improvements/108-public-repo-scrub-and-apache-license/implementation-summary.md 8
FINDING block specs/system/010-app-fork-improvements/108-public-repo-scrub-and-apache-license/scripts/done-check.sh 5
FINDING block specs/system/010-app-fork-improvements/108-public-repo-scrub-and-apache-license/spec.md 1
FINDING block specs/system/010-app-fork-improvements/079-public-release-and-licensing/goal.md 1
FINDING block specs/system/010-app-fork-improvements/079-public-release-and-licensing/tasks.md 1
FINDING block specs/system/010-app-fork-improvements/079-public-release-and-licensing/checklist.md 1
FINDING block specs/system/010-app-fork-improvements/079-public-release-and-licensing/scripts/done-check.sh 2
FINDING block specs/system/010-app-fork-improvements/079-public-release-and-licensing/plan.md 2
FINDING block specs/system/010-app-fork-improvements/079-public-release-and-licensing/spec.md 9
FINDING block references/history-and-open-items.md 4
FINDING block references/user-guide.md 2
FINDING block references/system-map.md 2
FINDING block tests/test_render_summary.py 1
FINDING block tests/test_export_footer.py 1
FINDING block THIRD-PARTY-NOTICES 3
FINDING block NOTICE 1
FINDING block README.md 6
FINDING block scripts/collect_meetings.py 1
FINDING block scripts/check_licenses.sh 2
FINDING block AGENTS.md 1
FINDING block assets/export-footer.txt 1
FINDING block assets/config-snapshot/meeting-templates.json 2
FINDING colleague SKILL.md 1
FINDING colleague app/assets/audio/bbc_world_news.mp3 3
FINDING colleague app/assets/audio/ndtv.mp3 1
FINDING colleague app/assets/screenshots/components/dark/meeting-discard-sheet-processing.png 1
FINDING colleague app/assets/screenshots/screens/dark/01c-meetings-chat-panel-200.png 1
FINDING colleague app/assets/screenshots/screens/dark/01c-meetings-chat-panel-min.png 1
FINDING colleague app/assets/screenshots/screens/dark/01d-meetings-narrow.png 1
FINDING colleague app/assets/screenshots/screens/dark/01i-meetings-unfiled.png 1
FINDING colleague app/assets/screenshots/screens/dark/04j-meeting-markdown.png 1
FINDING colleague app/assets/screenshots/screens/dark/05-meeting-transcript.png 1
FINDING colleague app/assets/screenshots/screens/dark/07b-meeting-recording-capture-mode.png 1
FINDING colleague app/assets/screenshots/screens/dark/14c-meetings-privacy-on.png 1
FINDING colleague app/assets/screenshots/screens/dark/17b-dictionary-editing.png 1
FINDING colleague app/assets/screenshots/screens/dark/23-about-full.png 1
FINDING colleague app/assets/screenshots/screens/dark/29-settings-appearance-full.png 1
FINDING colleague app/assets/screenshots/screens/dark/29-settings-appearance.png 1
FINDING colleague app/assets/screenshots/screens/dark/31e-models-action-panel.png 1
FINDING colleague app/assets/screenshots/screens/dark/42-sheet-new-contact.png 1
FINDING colleague app/assets/screenshots/screens/dark/46g-panel-global-search-overlay.png 1
FINDING colleague app/assets/superwhisper-logo.png 1
FINDING colleague app/muesli-native/local-vqe/models/localvqe-v1.2-1.3M-f32.gguf 2
FINDING colleague app/muesli-native/sources/muesli-native-app/dictation-app-formatting.swift 1
FINDING colleague app/muesli-native/sources/muesli-native-app/resources/granola-export-guide.png 2
FINDING colleague app/muesli-native/tests/muesli-tests/dictation-app-formatting-tests.swift 5
FINDING colleague app/muesli-native/tests/muesli-tests/global-search-match-text-tests.swift 6
FINDING colleague app/muesli-native/tests/muesli-tests/meeting-detail-chrome-tests.swift 2
FINDING colleague app/muesli-native/tests/muesli-tests/meeting-notes-markdown-block-tests.swift 1
FINDING colleague app/muesli-native/tests/muesli-tests/meeting-now-overlay-tests.swift 2
FINDING colleague app/muesli-native/tests/muesli-tests/meetings-folder-browser-tests.swift 5
FINDING colleague app/muesli-native/tests/muesli-tests/meetings-list-layout-tests.swift 2
FINDING colleague app/muesli-native/tests/muesli-tests/muesli-cleanup-v2-tests.swift 1
FINDING colleague app/muesli-native/tests/muesli-tests/people-table-tests.swift 1
FINDING colleague app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift 7
FINDING colleague app/muesli-native/tests/muesli-tests/transcript-turns-tests.swift 4
FINDING colleague app/scripts/assets/dmg-background@2x.png 1
FINDING colleague feature-catalog/filing/filing-rules.md 1
FINDING colleague specs/system/010-app-fork-improvements/089-people-inline-fields/mockups/build-mockups.py 5
FINDING colleague specs/system/010-app-fork-improvements/089-people-inline-fields/mockups/option-a-finder-list.html 5
FINDING colleague specs/system/010-app-fork-improvements/089-people-inline-fields/mockups/option-b-cards.html 3
FINDING colleague specs/system/010-app-fork-improvements/089-people-inline-fields/mockups/option-c-table-and-meetings-column.html 4
MULTIWORD_TOTAL 0
GITLEAKS_TOTAL 0
SCAN-RECORD-END
```
