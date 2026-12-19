---
title: "Tasks: Phase 111: openrouter-removal"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "openrouter removal tasks"
  - "remove openrouter tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 111: openrouter-removal

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`A` is `app/muesli-native`, `T` is `app/muesli-native/tests/muesli-tests` and `S` is `scripts/fork.sh`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Source and CLI removal

- [x] T001 Remove the OpenRouter auth manager and transcription client files and their symbols (`A/sources/muesli-native-app/open-router-auth-manager.swift`, `open-router-transcription-client.swift`). Verify: both files are deleted and no source file names their types. Evidence: deleted in commit `f12ec960`.
- [x] T002 Remove OpenRouter from backend, dictation, model, catalog, summary, cleanup, text generation, summary UI and assistant files (`A/sources/muesli-native-app/llm-backend-option.swift`, `models.swift`, `dictation-provider.swift`, `hosted-dictation-session.swift`, `meeting-summary-client.swift`, `transcript-cleanup-client.swift`, `meeting-text-generation-client.swift`, `chat-model-catalog.swift`, `muesli-controller.swift`, `settings-view.swift`, `onboarding-view.swift`, `status-bar-controller.swift`, `muesli-settings-definitions.swift`, `product-analytics-models.swift`, `settings-model-availability.swift`, `meeting-detail-view.swift`, `meeting-chat-view.swift`, `meeting-chat-client.swift`, `meeting-chat-coordinator.swift`, `meeting-chat-native-harness.swift`, `meeting-chat-context-budget.swift`, `meeting-native-tool-transport.swift`, `chat-file-reader.swift`, `insights-view.swift`, `app-state.swift`). Verify: grep for OpenRouter in these sources returns only migration data. Evidence: only `config-store.swift` migration checks and CLI fallback string remain.
- [x] T003 Remove OpenRouter from the CLI summary config and backend switch (`A/sources/muesli-cli/transcribe-command.swift`). Verify: no OpenRouter case or credential reader remains. Evidence: CLI only contains the `openrouter` stored-backend normalization.
- [x] T004 Repair the Models page settings layout call so a clean build compiles (`A/sources/muesli-native-app/models-view.swift`). Verify: `SettingsPageLayout(search:...)` matches the current initializer. Evidence: app target compiled with swift build and fork build.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Migration and state

- [x] T010 Add credential deletion and config sanitation on load (`A/sources/muesli-native-app/config-store.swift`). Verify: old OpenRouter vault item, legacy file and config keys are removed while unrelated keys stay. Evidence: `ConfigStore.load` calls `deleteRemovedOpenRouterCredential` and writes sanitized config when `containsRemovedOpenRouterState` matches.
- [x] T011 Normalize stored OpenRouter selections to supported defaults (`A/sources/muesli-native-app/models.swift`, `chat-model-catalog.swift`, `A/sources/muesli-cli/transcribe-command.swift`). Verify: `meeting_summary_backend`, `chat_default`, `recap_model_selection`, session backend and CLI config load to supported defaults with unrelated fields kept. Evidence: decoder and overlay fallbacks plus CLI backend normalization.
- [x] T012 Add migration tests (`T/config-store-tests.swift`, `credential-migration-tests.swift`, `muesli-cli-tests.swift`). Verify: tests prove supported fallback, key preservation, vault and file deletion and retry on delete failure. Evidence: `openRouterConfigMigratesToSupportedDefault`, `storedOpenRouterCredentialDeletedOnLoad`, `failedOpenRouterCredentialDeletionDoesNotHideOtherStoredProviderCredentials`, `summaryConfigMigratesOpenRouterSelection`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Tests and filters

- [x] T020 Delete OpenRouter-only suites and remove their shard entries (`T/open-router-auth-tests.swift`, `open-router-transcription-client-tests.swift`, `app/scripts/run_ci_test_shard.sh`). Verify: both files gone and no CI reference remains. Evidence: deleted in `f12ec960`.
- [x] T021 Adapt mixed suites to supported providers and remove OpenRouter-only cases (`T/models-tests.swift`, `meeting-summary-client-tests.swift`, `meetings-navigation-tests.swift`, `chat-settings-and-model-selector-tests.swift`, `custom-llm-header-propagation-tests.swift`, `computer-use-settings-tests.swift`, `meeting-chat-client-tests.swift`, `quill-assistant-tests.swift`, `product-analytics-model-tests.swift`, `chat-attachment-tests.swift`, `chatgpt-codex-transport-tests.swift`, `muesli-cli-tests.swift`). Verify: remaining tests compile and cover the same behaviour with supported providers. Evidence: suite run passed, gate runs include adapted suites.
- [x] T022 Add `HostedDictationPolicyTests` and register it in the gate and CI shard lists (`T/hosted-dictation-policy-tests.swift`, `S`, `app/scripts/run_ci_test_shard.sh`, `T/README.md`). Verify: suite passes and appears in `TEST_FILTERS` and shard list. Evidence: `HostedDictationPolicyTests` passed in both gates and targeted run.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Docs and catalog

- [x] T030 Delete OpenRouter catalog and playbook entries and close MUE id gaps (`app/feature-catalog/`, `app/manual-testing-playbook/`). Verify: catalog and playbook checkers report zero violations with 280 entries and 280 scenarios. Evidence: `check_catalog_anchors.py` and `check_playbook_scenarios.py` outputs with 280.
- [x] T031 Reword user-facing docs and add the changelog section (`README.md`, `app/database-schema.md`, `app/design-system/muesli-design-system.html`, `references/app/credential-storage.md`, `meeting-chat-architecture.md`, `app/feature-catalog/**`, `app/changelog/v0.1.1.0.md`). Verify: no OpenRouter offer remains. Evidence: repo grep only finds migration, changelog and test names.
- [x] T032 Re-point all shifted catalog anchors (`app/feature-catalog/**`). Verify: `check_catalog_anchors.py` reports `violations=0`. Evidence: reanchor script updated shifted line numbers, including the prior known `agent-terminal` anchor.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Renders and verification

- [x] T040 Run the fixture render with a synthetic `CFFIXED_USER_HOME` and compare all pictures. Verify: 225 pictures drawn and only the Provider menu changed visibly. Evidence: `SCREENSHOT-RENDER wrote 225 pictures`, diff lists 27b at 1336 pixels and incidental antialiasing differences only.
- [x] T041 Take the changed render and rebuild indexes and contact sheet (`app/assets/screenshots/**`). Verify: `check_set.py` prints `RESULT: PASS`, README images check passes. Evidence: `pngs=225 linked=225`, `contact_sheet_images=225`, `blank=0`, `RESULT: PASS`.
- [x] T042 Build with the b111 cache (`scratch/build.log`). Verify: fork `ok` line and `build exit=0`. Evidence: head `f12ec960`, `ok ... signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata`, exit 0.
- [x] T043 Run the gate twice from the final tree (`scratch/gate1.log`, `scratch/gate2.log`). Verify: both `gate exit=0` with equal counts and zero failures. Evidence: 3194 tests in 294 suites both runs, gate exit 0, 157 s and 53 s.
- [x] T044 Run the four checkers and strict validator. Verify: catalog 0, playbook 0, convention 0, README images PASS, validator `RESULT: PASSED`. Evidence: recorded in `implementation-summary.md`.
- [x] T045 Record the packet closure files. Verify: every record matches final state. Evidence: this packet.
- [ ] T046 Operator: manual checks in the running app after an install. Deferred to the operator.
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All automated build, gate and checker tasks marked `[x]`
- [x] No `[B]` blocked tasks remain
- [ ] Operator manual check row ticked by the operator
<!-- /ANCHOR:completion -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | Hard blocker | Cannot claim done until complete |
| **[P1]** | Required | Complete or get operator approval |
| **[P2]** | Optional | Can defer with a documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-101 [P0] Requirements documented in `spec.md`
- [x] CHK-102 [P0] Approach defined in `plan.md`
- [x] CHK-103 [P1] Baseline read at `c65d86fb` with the Models call repair: 3203 tests in 293 suites, catalog 282 entries and 10 stale anchors, playbook 282 scenarios
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] Sources, CLI and tests compile and convention checker reports `violations=0`
- [x] CHK-111 [P1] Code comments keep the durable why and name no packet or task id
- [x] CHK-112 [P0] No native SwiftUI `Menu`, `NSMenu`, `NSPopUpButton`, menu `Picker` or `.contextMenu` added
- [x] CHK-113 [P1] No hard-coded colours or sizes added
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] Migration tests cover config fallback, key keeping, credential and legacy file deletion and retry
- [x] CHK-121 [P0] Generic Custom LLM OpenAI-compatible and header paths remain covered
- [x] CHK-122 [P0] `HostedDictationPolicyTests` runs in both gates and appears in `TEST_FILTERS`
- [x] CHK-123 [P0] Both gate runs pass with zero failures and equal counts of 3194 tests in 294 suites
- [ ] CHK-124 [P1] Operator manual checks deferred to the operator
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secrets, real names, meeting titles or email addresses in tracked files
- [x] CHK-131 [P0] No live library read, no installed app drive and no push
- [x] CHK-132 [P0] Stored OpenRouter credential deletion is bounded to the legacy account and file
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P1] Catalog, playbook, schema guide, design-system table, READMEs, references and changelog aligned
- [x] CHK-141 [P1] Catalog 280 entries 1114 anchors violations 0, playbook 280 scenarios violations 0, convention 0, README images PASS
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Work files stay in the packet's gitignored `scratch/` folder
- [x] CHK-151 [P1] No file outside the packet and intended change paths changed
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 11 | 11/11 |
| P1 Items | 6 | 5/6 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-19
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Checklist: `checklist.md`. Closure gate: `acceptance-criteria.md`. Summary: `implementation-summary.md`.
<!-- /ANCHOR:cross-refs -->
