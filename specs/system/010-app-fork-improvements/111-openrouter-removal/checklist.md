---
title: "Checklist: openrouter-removal"
description: "The working checklist for the OpenRouter removal packet: what is true before it may be closed and how each line was proven."
trigger_phrases:
  - "openrouter removal checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: openrouter-removal

One line per thing that had to be true. A line is ticked only when the command or check beside it ran and its output was read. The code and records land locally on branch `b111` with the Spec trailer, never pushed and never installed. Manual checks in the running app are deferred to the operator.

## Source and migration

- [x] OpenRouter auth, transcription, catalog, summary, cleanup, dictation, Settings, onboarding, status bar, analytics and CLI code is removed. Met: commit `f12ec960`, repo grep leaves only migration data, tests and changelog notes.
- [x] The generic Custom LLM OpenAI-compatible and Anthropic-format paths, headers and key command remain. Met: `customLLM*` fields and `resolveCustomLLMURL`, `summarizeWithChatCompletions`, `cleanWithChatCompletions`, `extractChatCompletionsText` remain.
- [x] Old config with OpenRouter selected loads with a supported default, keeps unrelated settings and strips removed keys. Met: `openRouterConfigMigratesToSupportedDefault`.
- [x] Stored OpenRouter vault credential and legacy file are deleted on load and other credentials stay. Met: `storedOpenRouterCredentialDeletedOnLoad`, `failedOpenRouterCredentialDeletionDoesNotHideOtherStoredProviderCredentials`.
- [x] Stored chat default, recap selection, session overlay and CLI backend fall back to supported defaults. Met: decoder sanitization, `ChatRequestOverlay.config`, CLI normalization and `summaryConfigMigratesOpenRouterSelection`.

## Tests and filters

- [x] OpenRouter-only suites are deleted and removed from the CI shard list. Met: `open-router-auth-tests.swift` and `open-router-transcription-client-tests.swift` deleted and `run_ci_test_shard.sh` cleaned.
- [x] Mixed suites drop OpenRouter-only cases and use supported providers where OpenRouter was the example. Met: edited model, summary, CLI, navigation, settings, chat, cleanup, attachment and analytics suites.
- [x] Hosted dictation policy coverage survives on OpenAI in a registered suite. Met: `HostedDictationPolicyTests` in `hosted-dictation-policy-tests.swift`, `scripts/fork.sh` `TEST_FILTERS` and `app/scripts/run_ci_test_shard.sh`.
- [x] Both gate runs pass with zero failures, equal counts and no unexpected delta. Met: `gate1.log` and `gate2.log` both 3194 tests in 294 suites, minus 9 tests and plus 1 suite from the repaired baseline of 3203 in 293.

## Docs, catalog and renders

- [x] OpenRouter offers are gone from the catalog, playbook, READMEs, references, schema guide and design-system table. Met: catalog and playbook count 280 each, repo grep clean apart from migration and changelog notes.
- [x] Catalog anchors match shifted source lines. Met: `check_catalog_anchors.py` reports `entries=280 anchors=1114 violations=0`.
- [x] Playbook ids are contiguous after removing the two OpenRouter scenarios. Met: `check_playbook_scenarios.py` reports `scenarios=280 entries=280 violations=0`.
- [x] The changed Provider menu render is re-taken and the indexes and contact sheet cover all pictures. Met: `27b-settings-dictation-provider-menu.png` updated from the fixture render, `check_set.py` PASS at 225 pictures, README images PASS.

## Build, gates and records

- [x] Build prints its ok line and exit 0. Met: `scratch/build.log` with `head=f12ec960...`, fork ok line and `build exit=0`.
- [x] Both gates print `gate exit=0`. Met: `scratch/gate1.log` and `scratch/gate2.log`.
- [x] Convention checker reports `violations=0`. Met: `convention_check.py` output `files=1092 skipped=12 violations=0`.
- [x] Strict validation prints `RESULT: PASSED`. Met: `validate.sh --strict` on this packet.
- [x] The packet carries `spec.md`, `plan.md`, `tasks.md`, `checklist.md`, `acceptance-criteria.md`, `implementation-summary.md`, `goal.md`, `description.json`, `graph-metadata.json`, `scripts/done-check.sh` and `scripts/check_set.py`. Met: files in the packet folder.
- [ ] Manual checks in the running app: confirm the summary and dictation provider menus no longer list OpenRouter, a stored OpenRouter config loads with ChatGPT and no error, and the Custom LLM endpoint still answers. Deferred to the operator: this lane did not install or drive the built app.
