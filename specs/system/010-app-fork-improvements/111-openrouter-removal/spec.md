---
title: "Feature Specification: Phase 111: openrouter-removal"
description: "Remove the OpenRouter provider from the app, the CLI and the docs: its auth and transcription clients, summary and cleanup backends, model catalog and fetch, settings and onboarding rows, credential slot and analytics labels. Keep the generic custom OpenAI-compatible endpoint, migrate old configs and stored selections to a supported default, delete a stored OpenRouter credential on load, and prove it with tests, docs, a re-taken render and two gates."
trigger_phrases:
  - "openrouter removal"
  - "remove openrouter"
  - "openrouter provider"
  - "openrouter migration"
  - "supported providers"
  - "openrouter credential deletion"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 111: openrouter-removal

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator request of 2026-12-18 |
| **Status** | Done: closed on 2026-12-19 in the b111 lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-19 |
| **Branch** | `b111` in this clone, started from the integration head `c65d86fb` |
| **Parent Spec** | ../spec.md |
| **Phase** | 111 of 111 |
| **Predecessor** | 110-design-system-conformance, by packet numbering |
| **Successor** | None |
| **Owner** | b111 lane worker |
| **Handoff Criteria** | The packet validates with `RESULT: PASSED`, every acceptance row is Met or Deferred to the operator, both gates pass with equal counts above the baseline, the render and checkers pass, and the commits carry the packet Spec trailer. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: remove the OpenRouter provider from the app, the CLI and their docs, keep the generic custom OpenAI-compatible endpoint working, migrate stored OpenRouter state safely, delete a stored OpenRouter credential on load, update or remove the tests and record the result.

It does **not** add a new provider, change the supported runtimes, alter the generic custom endpoint or its headers, change meeting storage or transcript handling, touch the installed app, or read or write the operator's meeting library.

**Dependencies**:

- `app/muesli-native/sources/muesli-native-app/llm-backend-option.swift`, `models.swift`, `dictation-provider.swift`, `meeting-summary-client.swift`, `transcript-cleanup-client.swift`, `meeting-text-generation-client.swift`, `chat-model-catalog.swift`, `config-store.swift`, `muesli-controller.swift`, `settings-view.swift`, `onboarding-view.swift`, `status-bar-controller.swift` and the `muesli-cli` command.
- `app/muesli-native/sources/muesli-native-app/muesli-settings-definitions.swift`, `product-analytics-models.swift`, `settings-model-availability.swift`, `meeting-detail-view.swift`, `meeting-chat-view.swift`, `meeting-native-tool-transport.swift`, `meeting-chat-context-budget.swift`, `insights-view.swift`, `chat-file-reader.swift`, `meeting-chat-native-harness.swift`, `meeting-chat-coordinator.swift`, `meeting-chat-client.swift`.
- `app/muesli-native/sources/muesli-core/credential-vault.swift`: `CredentialFileMigration` and the `openrouter-auth` account.
- `scripts/fork.sh` `TEST_FILTERS`, `app/scripts/run_ci_test_shard.sh`, `app/fork/conversion/` checkers and `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift`.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request (verbatim, 2026-12-18)

> "We dont support openrouter, or at least we shouldnt"

> "Yes remove openrouter code"

> "we want to make it easy to use any provider, but our testing should focus on skilleds supported runtimes and providers"

The operator named the supported runtimes and providers as the OpenCode Go subscription, Mistral, Codex and Claude Code, and directed that OpenRouter be removed while the generic custom OpenAI-compatible endpoint stays available for any provider.

### Problem Statement

OpenRouter appeared as a first-class provider across the app: its own auth manager and OAuth flow, a transcription client, a dictation provider choice, a summary backend, a transcript cleanup source, a model catalog fetch, Settings and onboarding rows, a dedicated credential store, a status bar submenu, analytics labels and CLI summary support. The operator does not support OpenRouter and wants it gone from the product surface without breaking a person who points the generic Custom LLM fields at another provider.

### Purpose

Remove every OpenRouter code path, setting and doc offer while keeping the generic custom OpenAI-compatible and Anthropic-format paths. Load an old config or stored selection that names OpenRouter as a supported default with no crash and no lost unrelated settings. Delete a stored OpenRouter credential on load. Keep coverage for the behaviour that used OpenRouter only as an example provider.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Read at the integration head `c65d86fb` before removal:

```text
# Provider and backend surface
app/muesli-native/sources/muesli-native-app/open-router-auth-manager.swift     548 lines: OpenRouterAuthManager, PKCE, OpenRouterCredentialStore
app/muesli-native/sources/muesli-native-app/open-router-transcription-client.swift  225 lines: OpenRouterTranscriptionClient, catalog client
app/muesli-native/sources/muesli-native-app/llm-backend-option.swift            OpenRouter in LLMBackendOption.all
app/muesli-native/sources/muesli-native-app/dictation-provider.swift            DictationProvider.openRouter and visibility
app/muesli-native/sources/muesli-native-app/models.swift                        OpenRouter model catalog, filter, backend option and config keys
app/muesli-native/sources/muesli-native-app/meeting-summary-client.swift        summarizeWithOpenRouter, OpenRouter title path and X-OpenRouter-Title
app/muesli-native/sources/muesli-native-app/transcript-cleanup-client.swift     openRouterURL and cleanup OpenRouter key resolution
app/muesli-native/sources/muesli-native-app/meeting-text-generation-client.swift OpenRouter wire URL, default model and credential
app/muesli-native/sources/muesli-native-app/chat-model-catalog.swift            OpenRouter provider order, badges and creativity policy
app/muesli-native/sources/muesli-native-app/config-store.swift                  legacy OpenRouter key migration into its own vault item
app/muesli-native/sources/muesli-native-app/muesli-controller.swift             OpenRouter auth, catalog loading, sign-in and sign-out
app/muesli-native/sources/muesli-native-app/settings-view.swift                 OpenRouter account, model and dictation rows
app/muesli-native/sources/muesli-native-app/onboarding-view.swift               OpenRouter summary tab and sign-in panel
app/muesli-native/sources/muesli-cli/transcribe-command.swift             openrouter summary backend and credential read
app/feature-catalog/feature-catalog.md                                          two OpenRouter entries and links
app/manual-testing-playbook/manual-testing-playbook.md                          MUE-034 and MUE-097 scenarios
```

```text
# Kept generic endpoint
settings-view.swift customLLMSettingsRows              Custom endpoint fields and API format
transcript-cleanup-client.swift                         OpenRouter removal kept LM Studio and Custom LLM chat completions
meeting-text-generation-client.swift                    Custom LLM request builder and headers
meeting-summary-client.swift                            Custom LLM summary path and generic chat-completions parser
```

The integration head also carried a latent compile break from the settings layout API change: `models-view.swift` still passed `appState` and `current` to `SettingsPageLayout`, whose signature had lost them. The clean build failed until that call was fixed, so this packet includes the one-line call-site repair.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Delete the OpenRouter auth manager, transcription client and the OpenRouter-only test suites.
- Remove OpenRouter from the backend option, dictation provider, summary, cleanup, text generation, chat catalog, analytics, insights, controller, Settings, onboarding, status bar and CLI code.
- Remove OpenRouter from the feature catalog, manual testing playbook, user-facing READMEs, references, database schema guide, design-system status panel table and app changelog entries. Renumber the playbook scenario ids so the removed scenarios leave no gap.
- Migrate old config and stored selections that name OpenRouter: backend falls back to the supported default, removed keys and selections are dropped, unrelated settings stay, the stored OpenRouter credential and legacy file are deleted on load, and no new notice pattern is invented because the app has none for config migration.
- Keep the generic Custom LLM endpoint, custom headers and API key resolution working, and keep coverage by switching mixed examples to supported providers.
- Re-take the affected render, update both screenshot indexes and the contact sheet, and run all four checkers.

### Out of Scope

- Adding OpenCode Go, Mistral, Codex or any new provider or runtime code.
- Changing the supported provider list beyond removing OpenRouter.
- Touching the live library, the installed app, or any other packet.

### Files to Change

| Area | Representative Paths | Change |
|------|----------------------|--------|
| OpenRouter source | `open-router-auth-manager.swift`, `open-router-transcription-client.swift` | Deleted |
| Provider options | `llm-backend-option.swift`, `models.swift`, `dictation-provider.swift`, `chat-model-catalog.swift` | OpenRouter cases and catalog removed |
| Clients | `meeting-summary-client.swift`, `transcript-cleanup-client.swift`, `meeting-text-generation-client.swift`, `muesli-cli/transcribe-command.swift` | OpenRouter transport and settings removed, generic path kept |
| State and migration | `config-store.swift`, `muesli-controller.swift`, `app-state.swift`, `settings-model-availability.swift` | Credential deletion, config fallback and UI state removed |
| Settings and views | `settings-view.swift`, `onboarding-view.swift`, `status-bar-controller.swift`, `meeting-detail-view.swift`, `meeting-chat-view.swift`, `insights-view.swift`, `meeting-chat-client.swift`, `meeting-chat-coordinator.swift`, `meeting-chat-native-harness.swift`, `meeting-chat-context-budget.swift`, `meeting-native-tool-transport.swift`, `chat-file-reader.swift`, `product-analytics-models.swift`, `muesli-settings-definitions.swift` | Rows, cases and probes removed |
| Layout call-site repair | `models-view.swift` | `SettingsPageLayout` call matches its current initializer |
| Tests | `open-router-auth-tests.swift`, `open-router-transcription-client-tests.swift`, `hosted-dictation-policy-tests.swift`, mixed suites | OpenRouter suites deleted, mixed cases adapted, policy coverage ported to OpenAI |
| Filters | `scripts/fork.sh`, `app/scripts/run_ci_test_shard.sh`, `app/muesli-native/tests/muesli-tests/README.md` | Hosted policy suite registered, OpenRouter suites removed |
| Docs | `app/feature-catalog/`, `app/manual-testing-playbook/`, `app/database-schema.md`, `app/design-system/muesli-design-system.html`, `README.md`, `references/app/`, `app/changelog/v0.1.1.0.md` | OpenRouter offers removed and catalog anchors re-pointed |
| Renders | `app/assets/screenshots/screens/dark/27b-settings-dictation-provider-menu.png`, both indexes, `contact-sheet.html` | Re-taken and indexed |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:design -->
## 4. DESIGN

### Removal Surface

`LLMBackendOption` and `MeetingSummaryBackendOption` no longer contain OpenRouter. `DictationProvider` has `local` and `openAI`. `OpenRouterAuthManager`, `OpenRouterCredentialStore`, `OpenRouterCredentialResolver`, `OpenRouterTranscriptionClient`, the OpenRouter model catalog types, the summary and cleanup OpenRouter transports, their config fields and their UI rows are removed. The CLI summary backend switch no longer has an `openrouter` case.

### Kept Generic Endpoint

`customLLMURL`, `customLLMModel`, `customLLMFormat`, `customLLMHeaders`, `customLLMAPIKey` and `customLLMAPIKeyCommand` stay. `MeetingSummaryClient.resolveCustomLLMURL`, `summarizeWithChatCompletions`, `TranscriptCleanupClient.cleanWithChatCompletions` and `MeetingTextGenerationClient.makeRequest` keep the generic OpenAI-compatible and Anthropic-format paths, including custom header validation and header propagation. The response parser formerly named for OpenRouter is renamed `extractChatCompletionsText` and remains shared by the generic chat-completions paths.

### Compatibility And Migration

- `AppConfig.init(from:)` resolves `meeting_summary_backend` through `MeetingSummaryBackendOption.resolved`, so an old `openrouter` value loads as `chatgpt` and is persisted as `chatgpt` on the next save. `post_processor_backend` and `dictation_provider` already resolve unknown values to `local`.
- `chatDefault` and `recapModelSelection` drop a backend this build does not know together with its model, while keeping unrelated fields such as chat instructions. `ChatRequestOverlay.config` ignores an unknown session backend and its model, so a stored chat selection falls back to the summary setting.
- `ConfigStore.load` deletes the `openrouter-auth` vault item and the legacy `openrouter-auth.json` file on every load, retrying if the vault is locked. When the raw config still carries removed `openrouter_*` keys or selections, load writes the sanitized config once so those keys and selections leave disk while unrelated keys stay. No one-time notice is added because the app has no config-migration notice pattern.
- `CLISummaryConfig` maps a stored `openrouter` summary backend to `chatgpt` and ignores removed keys.
- The ledgers and catalog record the removed scenario ids as closed up MUE numbers, and no OpenRouter-only catalog entry or playbook scenario remains.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:testing -->
## 5. TESTING

- **Migration tests**: `ConfigStoreTests` proves an old OpenRouter config loads with the supported default, keeps unrelated keys and strips removed keys on disk. A second test proves a stored `openrouter-auth` value and legacy file are deleted on load while unrelated provider credentials remain. `CredentialMigrationTests` proves a failed credential deletion retries without hiding other stored credentials. `MuesliCLITests` proves a stored OpenRouter summary selection loads as the supported default.
- **Adapted mixed suites**: `ModelsTests`, `MeetingSummaryClientTests`, `MuesliCLITests`, `MeetingsNavigationTests`, `ChatModelSettingsTests`, `ChatModelPickerTests`, `MeetingChatClientTests`, `QuillAssistantTests`, `ChatAttachmentTests`, `ComputerUseSettingsTests`, `CustomLLMHeaderPropagationTests` and `ProductAnalyticsModelTests` drop OpenRouter-only cases, switch example providers to supported providers or assert the fallback.
- **New suite**: `HostedDictationPolicyTests` ports fallback policy, stale-session refusal and activation policy coverage to `openAI`, and is listed in `scripts/fork.sh` `TEST_FILTERS` and `app/scripts/run_ci_test_shard.sh`.
- **Deleted suites**: `open-router-auth-tests.swift` and `open-router-transcription-client-tests.swift` are deleted and removed from the CI shard list because the code under test no longer exists.
- **Checkers and renders**: catalog, playbook, convention and README-image checkers pass. A fresh fixture render re-takes `27b-settings-dictation-provider-menu` and both screenshot indexes and the contact sheet are rebuilt with `check_set.py` PASS.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- The integration head `c65d86fb` and the source files listed in phase context.
- `scripts/fork.sh` `TEST_FILTERS` and `app/scripts/run_ci_test_shard.sh` for suite registration.
- `app/fork/conversion/` checkers and the screenshot harness with `CFFIXED_USER_HOME` and `MUESLI_SCREENSHOT_ROOT`.
- The Skilled spec validator for strict packet validation and graph metadata regeneration.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Revert the packet commits in reverse order. `config-store.swift` deletion of a stored OpenRouter credential is irreversible for that credential because the key is removed from the vault and its legacy file on load. Restoring a previous app build does not restore a deleted key, so the operator would re-enter a key if they ever returned to a build that supports OpenRouter. No meeting library data is touched.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:risks -->
## 8. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Removing an old provider leaves stale config keys or a stored credential | High | Load normalizes removed selections, deletes the vault item and legacy file, and tests pin the fallback and retry behavior |
| Risk | Generic custom endpoints break with the provider cleanup | High | Keep the Custom LLM fields, request builder, headers and parser, covered by `CustomLLMHeaderPropagationTests` and model tests |
| Risk | Removing catalog and playbook entries opens MUE id gaps | Medium | Close later MUE numbers and prove contiguous ids with the playbook checker |
| Risk | Playbook renumbering or line shifts leave stale anchors and docs | Medium | Run all four checkers, re-point anchors and fix catalog and README gaps before the commit |
| Risk | `models-view.swift` compile break blocks a clean build | High | Include the one-line `SettingsPageLayout` call repair and prove it with a clean build |
| Dependency | Integration head `c65d86fb` and the Skilled validator and checkers | High | Present at the start of the lane and verified in the summary |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:requirements -->
## 9. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Remove OpenRouter auth, transcription, summary, cleanup, dictation, catalog, Settings, onboarding, status bar, analytics and CLI code. |
| REQ-002 | Keep the generic Custom LLM OpenAI-compatible and Anthropic-format endpoint, headers and API key command working. |
| REQ-003 | Load an old OpenRouter config or stored selection with a supported default and keep unrelated settings. |
| REQ-004 | Delete a stored OpenRouter credential and legacy auth file on load, retrying after failure. |
| REQ-005 | Delete OpenRouter-only suites, adapt mixed suites, and register a surviving hosted dictation policy suite. |
| REQ-006 | Remove OpenRouter offers from the catalog, playbook, READMEs, references and schema guide, keep the playbook ids contiguous and re-point anchors. |
| REQ-007 | Re-take the changed Provider menu render, rebuild screenshot indexes and contact sheet and pass `check_set.py`. |
| REQ-008 | Build prints its ok line, both gates pass with equal counts and zero failures, and all checkers pass. |
| REQ-009 | The packet validates with `RESULT: PASSED` and every automated done-check leg passes. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-010 | Include the Models page settings layout call repair required for a clean build. |
| REQ-011 | Record the operator manual checks without ticking them. |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 10. SUCCESS CRITERIA

- **SC-001**: No OpenRouter code path remains outside migration data, tests and changelog notes.
- **SC-002**: Old OpenRouter config and stored selections load with a supported default and no lost unrelated setting.
- **SC-003**: Catalog, playbook, convention and README image checkers pass.
- **SC-004**: Build, both gates, the render set check and strict validation pass.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:questions -->
## 11. OPEN QUESTIONS AND ANSWERS

| ID | Question | Decision | Answer |
|----|----------|----------|--------|
| Q1 | Does the removal cover the app, the CLI and the docs? | The operator asked for the whole provider surface to go | Yes, all three |
| Q2 | What happens to the generic custom OpenAI-compatible endpoint? | The operator wants any provider to stay possible | Keep the Custom LLM path and its headers unchanged |
| Q3 | What default should an old OpenRouter backend selection load as? | The existing resolver fallback is the supported default | `chatgpt` for summaries, `local` for cleanup and dictation |
| Q4 | Should a one-time notice announce the fallback? | The app has no config-migration notice pattern | No new notice, load silently normalizes |
| Q5 | What happens to a stored OpenRouter key? | The provider no longer exists | Delete the vault item and legacy file on load and retry on failure |
| Q6 | Should the generic response parser be renamed? | It is shared by the generic chat-completions paths | Rename to `extractChatCompletionsText` and keep it |
| Q7 | How should OpenRouter-only tests be handled? | Remove dead suites, keep behaviour coverage for mixed cases | Delete the two suites and port mixed examples to supported providers or OpenAI |
| Q8 | Should a new policy suite be added? | Hosted dictation policy coverage existed only beside OpenRouter tests | Add `HostedDictationPolicyTests` to the gate and CI shard lists |
| Q9 | How should docs drop OpenRouter catalog and playbook entries? | One scenario per catalog entry and contiguous MUE ids are enforced | Delete both entries and scenarios and close up later MUE numbers |
| Q10 | Which render changes? | Only the Provider pop-up visibly loses a row | Re-take `27b-settings-dictation-provider-menu`, rebuild indexes and contact sheet |
| Q11 | Should the Models page call-site compile repair be included? | The clean build fails at the integration head without it | Yes, one-line repair in this packet |
| Q12 | Should production or install change? | This lane is local only | No push and no install, manual checks deferred to the operator |
<!-- /ANCHOR:questions -->
