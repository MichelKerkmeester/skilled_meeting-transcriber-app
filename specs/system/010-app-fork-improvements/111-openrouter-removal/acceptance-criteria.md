---
title: "Acceptance Criteria: openrouter-removal"
description: "The criteria this packet must satisfy before it may be closed, each met or deferred to the operator with a reason."
trigger_phrases:
  - "openrouter removal acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: openrouter-removal

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/111-openrouter-removal` |
| **Level** | 2 |
| **Status** | Closed on 2026-12-19 in the b111 lane, manual checks in the running app deferred to the operator |
| **Evidence** | `scripts/done-check.sh`, `implementation-summary.md`, commits `f12ec960` and `209853b1` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the app sources, When OpenRouter is searched, Then no OpenRouter auth, transcription, backend option, catalog, cleanup, dictation, settings, onboarding, status bar or analytics code remains | `f12ec960`, repo grep leaves migration data only | Met | - |
| AC-002 | REQ-002 | Given the CLI, When its summary config and backend switch are read, Then no OpenRouter case or credential reader remains and a stored openrouter backend loads as chatgpt | `transcribe-command.swift`, `summaryConfigMigratesOpenRouterSelection` | Met | - |
| AC-003 | REQ-003 | Given the generic custom endpoint, When a Custom LLM request is built, Then URL, format, headers, API key command and response parser still work | `customLLM*` paths, `CustomLLMHeaderPropagationTests` in both gates | Met | - |
| AC-004 | REQ-004 | Given an old config with OpenRouter selected, When ConfigStore loads it, Then the summary backend is chatgpt, dictation and cleanup are local, removed keys are stripped and unrelated keys stay | `openRouterConfigMigratesToSupportedDefault` | Met | - |
| AC-005 | REQ-005 | Given a stored OpenRouter vault credential or legacy file, When ConfigStore loads, Then both are deleted and other provider credentials remain, with retry after a delete failure | `storedOpenRouterCredentialDeletedOnLoad`, `failedOpenRouterCredentialDeletionDoesNotHideOtherStoredProviderCredentials` | Met | - |
| AC-006 | REQ-006 | Given a stored chat default, recap selection or session selection naming OpenRouter, When config or a request resolves, Then it falls back to the supported default and keeps unrelated fields | `AppConfig.init(from:)`, `ChatRequestOverlay.config` | Met | - |
| AC-007 | REQ-007 | Given the two OpenRouter-only test suites, When the tree is built, Then they are deleted, unregistered from the CI shard list and mixed suites use supported providers | `f12ec960`, `run_ci_test_shard.sh` | Met | - |
| AC-008 | REQ-008 | Given hosted dictation policy behavior, When tests run, Then fallback and activation policy are covered with OpenAI in `HostedDictationPolicyTests` and listed in the gate and CI filters | `hosted-dictation-policy-tests.swift`, `scripts/fork.sh`, `run_ci_test_shard.sh` | Met | - |
| AC-009 | REQ-009 | Given the docs and catalog, When the checkers run, Then OpenRouter offers are gone, catalog has 0 violations, playbook has 280 scenarios and 0 violations, convention is 0 and README images pass | four checkers output in `implementation-summary.md` | Met | - |
| AC-010 | REQ-010 | Given a fresh fixture render, When pictures are compared, Then only the Provider menu visibly changed, the render is re-taken, indexes and contact sheet cover 225 pictures and `check_set.py` prints PASS | `209853b1`, `check_set.py` output | Met | - |
| AC-011 | REQ-011 | Given the final tree, When built and gated twice, Then the fork ok line prints, both gates exit 0 with 3194 tests in 294 suites and zero failures | `build.log`, `gate1.log`, `gate2.log` | Met | - |
| AC-012 | REQ-012 | Given the packet, When `validate.sh --strict` runs, Then it prints `RESULT: PASSED` and `scripts/done-check.sh` reports only the operator manual row open | validator output in `implementation-summary.md` | Met | - |
| AC-013 | REQ-012 | Given an installed build, When the operator checks the provider menus, a stored OpenRouter config and the Custom LLM endpoint by hand, Then the manual row passes | Operator row in `implementation-summary.md` | Deferred to the operator | Manual checks need the installed app and this lane never installed or drove it. |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Every row except AC-013 is met with the evidence named in `implementation-summary.md`. AC-013 is the operator's manual pass on an installed build and stays unticked.
<!-- /ANCHOR:closure -->
