---
title: "Implementation Plan: Phase 111: openrouter-removal"
description: "Remove OpenRouter from the app, the CLI and the docs, keep the generic custom endpoint, migrate old config and stored selections to a supported default, delete a stored OpenRouter credential on load, port surviving coverage and verify with build, two gates, renders and checkers."
trigger_phrases:
  - "openrouter removal plan"
  - "remove openrouter plan"
  - "phase 111 plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 111: openrouter-removal

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI on macOS, Swift Testing |
| **Scope** | OpenRouter removal across sources, CLI, tests, docs, catalog, playbook and screenshot index |
| **Storage** | `ConfigStore` deletes `openrouter-auth` vault item and `openrouter-auth.json`, rewrites sanitized config on load when removed keys remain |
| **Testing** | Migration tests in `ConfigStoreTests`, `CredentialMigrationTests`, `TranscriberCLITests`, adapted mixed suites, new `HostedDictationPolicyTests` |
| **Verification** | Fork build, two gates, fixture render plus `check_set.py`, four checkers, strict validator and packet done-check |
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

- [x] Every OpenRouter-specific source file, type, setting, route, analytics label and doc offer removed
- [x] Generic Custom LLM OpenAI-compatible and Anthropic-format paths and session overlay behavior preserved
- [x] Old OpenRouter selections load with a supported default and keep unrelated settings
- [x] Stored OpenRouter credential and legacy file are deleted on load
- [x] Deleted suites unregistered, new suite registered in gate and CI filters, mixed suites adapted
- [x] Docs, catalog and playbook updated with no OpenRouter offers and catalog anchors re-pointed
- [x] Fixture render re-taken for the changed Provider menu, indexes and contact sheet updated, `check_set.py` PASS
- [x] Build, two gates, four checkers and strict validator pass with recorded evidence
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Removed providers and clients

`LLMBackendOption.openRouter` and `MeetingSummaryBackendOption.openRouter` are removed with their arrays and key paths. `DictationProvider.openRouter` is removed. `OpenRouterAuthManager`, `OpenRouterCredentialStore`, `OpenRouterCredentialResolver`, `OpenRouterTranscriptionClient`, `OpenRouterModelCatalogClient`, the OpenRouter model catalog and filter types, the summary and cleanup OpenRouter transports, `OpenRouterHostedDictationSession`, `OpenRouterDictationModelSelection` and their state and UI rows are removed. The standalone CLI loses its OpenRouter summary case and credential reader.

### Generic custom endpoint kept

The Custom LLM settings rows, request builder, custom header validation, API key command resolution, generic chat-completions response parser and Anthropic-format path stay. The shared parser is renamed `extractChatCompletionsText`. `ChatModelCatalog`, `ChatCreativityPolicy` and the tool transport keep supported provider behavior and drop OpenRouter-specific model-name branches.

### Migration

- `AppConfig.init(from:)` resolves `meeting_summary_backend` through `MeetingSummaryBackendOption.resolved`, which returns `.chatGPT` for `openrouter`. `chatDefault` and `recapModelSelection` drop an unknown backend and its model while keeping unrelated fields. `dictationProvider`, `postProcessorBackend` and `quilBackend` already resolve unknown values to local.
- `ChatRequestOverlay.config` ignores an unknown session backend and its model so a stored chat falls back to the summary setting.
- `ConfigStore.load` deletes the `openrouter-auth` vault item and `openrouter-auth.json` on every load, retrying when the vault fails. `containsRemovedOpenRouterState` detects removed keys or backend selections in `config.json` and triggers one sanitized write that drops them while keeping unrelated keys. No notice is added because there is no config-migration notice pattern.
- `CLISummaryConfig` normalizes a stored `openrouter` backend to `chatgpt`.

### Tests and filters

Delete `open-router-auth-tests.swift` and `open-router-transcription-client-tests.swift` and remove their names from the CI shard list. Add `hosted-dictation-policy-tests.swift` with `HostedDictationPolicyTests` and register it in `scripts/fork.sh` `TEST_FILTERS` and `app/scripts/run_ci_test_shard.sh`. Adapt mixed suites to supported providers and remove OpenRouter-only test functions.

### Docs and renders

Remove the two OpenRouter catalog entries and playbook scenarios, renumber later MUE scenario ids contiguously, reword remaining docs and `README.md`, re-point catalog anchors after line shifts, and add the app changelog section. Re-take the one changed fixture render `27b-settings-dictation-provider-menu.png`, rebuild both screenshot indexes and the contact sheet, and run `check_set.py`.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Source and CLI removal

Remove OpenRouter types, backends, settings rows, controller state, onboarding panels, status bar submenu, analytics labels and CLI handling while preserving generic custom endpoint paths.

### Phase 2: Migration and state

Add credential deletion on load, config sanitization, backend and selection fallback, CLI config normalization and migration tests.

### Phase 3: Tests and filters

Delete OpenRouter-only suites, adapt mixed suites, add hosted dictation policy coverage to OpenAI, update `TEST_FILTERS`, CI shard list and tests README.

### Phase 4: Docs and catalog

Delete OpenRouter catalog and playbook entries, close MUE id gaps, reword docs and READMEs, add app changelog note, re-point shifted catalog anchors.

### Phase 5: Renders and verification

Re-render fixtures with the synthetic home, compare pictures, take the changed Provider menu render, rebuild indexes and contact sheet, run four checkers, build with the b111 cache, run both gates, validate strictly, and write the packet records.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Migration tests cover old OpenRouter config load, unrelated key preservation, removed key sanitation, vault and legacy file deletion, deletion failure retry, and CLI stored backend fallback. Mixed suites adapt provider examples while keeping coverage. `HostedDictationPolicyTests` covers fallback and activation policy with OpenAI. The render suite proves the Provider pop-up visually changed only in the expected menu, and checkers prove catalog, playbook, convention and README image alignment.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- `CredentialFileMigration` in `transcriber-core/credential-vault.swift`.
- `scripts/fork.sh` and `gate.sh` for the shared gate cache.
- `ScreenshotReferenceRenderTests` with `CFFIXED_USER_HOME` and `TRANSCRIBER_SCREENSHOT_ROOT`.
- `app/fork/conversion/` checkers and the Skilled validator for strict packet checks.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Revert the packet commits in reverse order. A deleted OpenRouter credential cannot be restored by a code revert, so a user returning to an OpenRouter-capable build re-enters the key. No live library data is modified.
<!-- /ANCHOR:rollback -->
