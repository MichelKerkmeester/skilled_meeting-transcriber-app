---
title: "Implementation Summary"
description: "Phase 111 OpenRouter removal on branch b111 from the integration head c65d86fb: remove the OpenRouter auth, transcription, backend, catalog, settings, onboarding, analytics and CLI code, keep the generic Custom LLM endpoint, migrate old config and stored selections to supported defaults, delete a stored OpenRouter credential on load, adapt and register suites, update docs and catalog anchors, re-take the changed Provider menu render and close with build, two gates and strict validation. Not pushed and not installed, manual checks deferred to the operator."
trigger_phrases:
  - "openrouter removal implementation summary"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/111-openrouter-removal"
    last_updated_at: "2026-12-19T03:00:00Z"
    last_updated_by: "b111-session"
    recent_action: "Removed OpenRouter and closed the packet"
    next_safe_action: "Operator reviews b111, installs when idle and ticks the manual row"
    blockers:
      - "Manual row needs the installed app when nothing is recording"
    key_files:
      - "app/muesli-native/sources/muesli-native-app/config-store.swift"
      - "app/muesli-native/sources/muesli-native-app/models.swift"
      - "app/muesli-native/tests/muesli-tests/config-store-tests.swift"
      - "app/muesli-native/tests/muesli-tests/hosted-dictation-policy-tests.swift"
      - "app/assets/screenshots/screens/dark/27b-settings-dictation-provider-menu.png"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "b111-2026-12-19"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Branch** | `b111` in `/Users/michelkerkmeester/muesli-recovery/lanes/b111/src`, from integration head `c65d86fb` |
| **Commits** | `f12ec960` code, tests, docs, catalog, playbook and changelog, `209853b1` re-taken render and screenshot indexes, then this records commit |
| **State** | Local only. Not pushed and not installed |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:baseline -->
## Baseline

At `c65d86fb` the tree did not compile on a clean cache because `models-view.swift` still passed `appState` and `current` to `SettingsPageLayout`, whose current initializer takes only `search` and `content`. With that one call-site repair applied before the OpenRouter work, the gate passed 3203 tests in 293 suites. The checkers at `c65d86fb` read catalog 282 entries and 1121 anchors with 10 stale anchors from earlier merges, playbook 282 scenarios and 282 entries with 0 violations, convention 0, and the screenshot index head was older than the newest UI commit. No audit report exists for packet 111 because the packet did not exist at audit time. The b110 record's 3182 tests in 291 suites described its own branch head and no longer described the integration head.
<!-- /ANCHOR:baseline -->

---

<!-- ANCHOR:what-built -->
## What Was Built

### Removal

Deleted `open-router-auth-manager.swift` and `open-router-transcription-client.swift`. Removed `LLMBackendOption.openRouter`, `MeetingSummaryBackendOption.openRouter`, `DictationProvider.openRouter`, the OpenRouter model catalog and filter types, `OpenRouterModelSelection`, the summary and cleanup transports, `OpenRouterHostedDictationSession`, `OpenRouterDictationModelSelection`, the controller auth and catalog tasks, all Settings and onboarding rows, the status bar dictation submenu, the analytics provider and model entries, the auth and OCR labels, and the CLI case and credential reader. `CustomMeetingTemplateCodec`, meeting templates, transcripts, storage and the live library were untouched.

### Generic endpoint kept

The Custom LLM settings rows, `customLLMURL`, `customLLMModel`, `customLLMFormat`, `customLLMHeaders`, `customLLMAPIKey`, `customLLMAPIKeyCommand`, `resolveCustomLLMURL`, `summarizeWithChatCompletions`, `cleanWithChatCompletions`, `MeetingTextGenerationClient.makeRequest` and the custom header validation and propagation stay. The shared chat-completions parser is renamed `extractChatCompletionsText`.

### Migration and fallback

- `AppConfig.init(from:)` resolves `meeting_summary_backend` through `MeetingSummaryBackendOption.resolved`, so stored `openrouter` becomes `chatgpt`. `chatDefault` and `recapModelSelection` drop an unknown backend and its model while keeping unrelated fields such as instructions. `ChatRequestOverlay.config` ignores an unknown backend and its model, so stored chat selections fall back to the summary setting. `post_processor_backend`, `quil_backend` and `dictation_provider` already resolve to local.
- `ConfigStore.load` deletes the `openrouter-auth` Keychain item and legacy `openrouter-auth.json` file on every load and retries after a failure. `containsRemovedOpenRouterState` detects old removed keys or backend selections in `config.json` and triggers one sanitized write that drops them while preserving unrelated keys. No migration notice was added because the app has no config-migration notice pattern.
- `CLISummaryConfig` maps a stored `openrouter` backend to `chatgpt`.

### Tests and filters

Deleted `open-router-auth-tests.swift` and `open-router-transcription-client-tests.swift` and removed their suites from `app/scripts/run_ci_test_shard.sh`. Added `hosted-dictation-policy-tests.swift` with `HostedDictationPolicyTests` (fallback policy, stale or cancelled refusal and activation policy on OpenAI) and registered it in `scripts/fork.sh` `TEST_FILTERS` and the CI shard list. Adapted `models-tests.swift`, `meeting-summary-client-tests.swift`, `muesli-cli-tests.swift`, `meetings-navigation-tests.swift`, `chat-settings-and-model-selector-tests.swift`, `custom-llm-header-propagation-tests.swift`, `computer-use-settings-tests.swift`, `meeting-chat-client-tests.swift`, `quill-assistant-tests.swift`, `product-analytics-model-tests.swift`, `chat-attachment-tests.swift` and `chatgpt-codex-transport-tests.swift`. Updated the tests README and removed `makeTestOpenRouterCredentialStore`.

### Docs, catalog and playbook

Deleted `summaries-and-templates/openrouter-connect.md` and `transcription-models/openrouter-dictation-backend.md` from the catalog and playbook. Reworded `feature-catalog.md`, `manual-testing-playbook.md`, `hosted-dictation-fallback.md`, `failed-dictations.md`, `menu-bar-menu.md`, `chat-model-picker.md`, `chat-tools.md`, `transcript-cleanup.md`, `chatgpt-sign-in.md`, `openai-dictation-backend.md`, `database-schema.md`, `muesli-design-system.html`, `README.md`, `references/app/credential-storage.md`, `references/app/meeting-chat-architecture.md` and added the OpenRouter Removal section to `app/changelog/v0.1.1.0.md`. Removed MUE-034 and MUE-097 and closed all later MUE numbers down by two so the ids stay contiguous. Re-pointed every catalog anchor whose source line shifted.

### Renders

A full fixture render with a synthetic `CFFIXED_USER_HOME` drew 225 pictures (186 screens and 39 components). Comparing every picture found one visible change, `27b-settings-dictation-provider-menu.png` with 1336 pixels off by more than 16 levels in the Provider menu region, plus incidental antialiasing or moving-picture differences below 1218 pixels. Took only the changed picture, added index rows for the two previously unlinked Terminal shots, rebuilt both indexes and the contact sheet at code head `f12ec960`, and recorded the 02:44 to 02:55 UTC run over 225 pictures.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

- Remove the whole OpenRouter surface rather than hide it. The operator said the product does not support OpenRouter.
- Keep the generic Custom LLM endpoint and headers so any compatible provider still works.
- Resolve old OpenRouter selections to the existing supported defaults (`chatgpt` for summaries, `local` for cleanup and dictation) and delete a stored credential and legacy file on load. No notice is added because no config-migration notice pattern exists.
- Delete OpenRouter-only suites and port surviving hosted dictation policy behavior to OpenAI in a registered suite. Close playbook MUE ids so the checker's contiguous-id rule holds.
- Include the one-line `models-view.swift` settings layout call repair in the packet because a clean build fails at the integration head without it.
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:how-delivered -->
## How Was Delivered

All work was done directly in this clone on branch `b111` with the shared slot held for build, gate and render steps. No subagent, external CLI, push, install or live library read was used. The installed app was never driven.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:verification -->
## Verification

- **Deleted and added tests**: removed 14 test functions from gated suites and added 5 (3 new `HostedDictationPolicyTests` cases and 2 adapted replacements: CLI migration and presentation language choices). Net gate delta is minus 9 tests and plus 1 suite against the 3203 tests in 293 suites baseline with the Models call repair.
- **Deleted suites**: `open-router-auth-tests.swift` and `open-router-transcription-client-tests.swift` were not in `TEST_FILTERS`, so they never contributed gate tests. Both were in the CI shard list and are removed there.
- **Removed test functions in gated suites**: `CLI OpenRouter summaries use the free router when no model is configured`, `OpenRouter cleanup key uses environment, stored credential, then legacy config`, `OpenRouter transcription catalog stays hidden until authentication`, `OpenRouter without a key fails instead of replacing existing notes`, `an older cancelled catalog request cannot overwrite a newer reload`, `disconnecting OpenRouter updates future providers without interrupting active dictation`, `environment OpenRouter credential survives local disconnect without resetting providers`, `failed OpenRouter credential deletion preserves provider selections`, `generateTitle returns nil for OpenRouter without key`, `legacy OpenRouter credentials expose the same model controls as stored credentials`, `only the bundled CLI migrates OpenRouter credentials`, `presentation catalog follows asynchronous model and language choices` (replaced by `presentation catalog follows asynchronous language choices`), `re-summary catalog retains stable router and custom model with or without cached results`, and `standalone CLI validates vault precedence without modifying either source`. These are deleted or replaced because they asserted removed OpenRouter behavior or used removed OpenRouter types. The two replacements keep the presentation cache and CLI config migration behavior.
- **Added test functions**: `CLI config loads a stored OpenRouter selection as the supported default`, `activation requires an OpenAI key only for required transcription`, `cancelled or stale hosted work cannot start local fallback`, `non-cancellation hosted failures qualify for local fallback`, and `presentation catalog follows asynchronous language choices`.
- **Build**: `scratch/build.log` has `head=f12ec960d91f6034184977a0473a4cec66cb93b4`, the fork ok line `ok .../stage/Skilled Transcriber.app: signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata`, and `build exit=0`.
- **Gate 1**: `scratch/gate1.log`, head `209853b1`, 3194 tests in 294 suites passed, zero failures, `gate exit=0 seconds=157`.
- **Gate 2**: `scratch/gate2.log`, head `209853b1`, 3194 tests in 294 suites passed, zero failures, `gate exit=0 seconds=53`, equal count to Gate 1.
- **Checkers**: catalog `entries=280 anchors=1114 violations=0`, playbook `scenarios=280 entries=280 violations=0`, convention `files=1092 skipped=12 violations=0`, README images `readme_images=15 missing=0 unlisted=0 moving=0 stale=0 RESULT: PASS`.
- **Renders**: `SCREENSHOT-RENDER wrote 225 pictures`, render exit 0, diff showed only `27b-settings-dictation-provider-menu` visibly changed, committed in `209853b1`. `check_set.py` with plain python3: `pngs=225 linked=225 missing_links=0 unlinked=0`, `contact_sheet_images=225 contact_sheet_missing=0`, `blank=0`, `RESULT: PASS`.
- **Validator**: `validate.sh --strict` on this packet prints `RESULT: PASSED` with `Errors: 0 Warnings: 0`.
- **Done check**: `bash specs/system/010-app-fork-improvements/111-openrouter-removal/scripts/done-check.sh` reports every automated leg OK and fails only on the unticked operator row. No P0 or P1 finding remains open in this packet.

### Operator items (not ticked)

- Manual: after an install, check that the Dictations Provider menu lists Local and OpenAI without OpenRouter, the Meeting summaries backend menu no longer lists OpenRouter, Settings and onboarding show no OpenRouter rows and the Custom LLM endpoint still reaches a custom OpenAI-compatible server.
- Manual: load a copy of an old config naming OpenRouter and confirm it starts with ChatGPT and keeps unrelated settings.
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

- Manual checks in the running app stay with the operator because this lane did not install or drive the app.
- The one-time fallback is silent because the app has no config-migration notice pattern.
- The integration head's Models page layout compile break was repaired here because a clean build could not pass without it.
<!-- /ANCHOR:limitations -->
