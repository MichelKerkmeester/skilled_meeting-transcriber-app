---
title: "Skilled Transcriber Swift Testing Conventions"
description: "swift-testing conventions for the app: @Suite and @Test naming, #expect and #require, fixture-only tests, headless presentation and shard commands."
trigger_phrases:
  - "skilled transcriber swift testing"
  - "swift-testing suite conventions"
  - "muesli test fixtures and no network"
  - "headless presentation test support"
importance_tier: normal
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber Swift Testing Conventions

Open this when adding or changing tests under `app/muesli-native/tests/` or `app/ai-elements-swift/tests/`.

---

## 1. OVERVIEW

### Purpose

Set the app's swift-testing conventions, fixture discipline, headless window rule and the commands that run a single suite, a shard or the full gate.

### When to Use

- Adding a test file or a suite for changed app behaviour.
- Fixing a locally failing suite before the gate.
- Checking that a test uses synthetic fixtures only.

### Source

Distilled from `app/AGENTS.md` lines 3-66 before the app contract became a pointer, `app/CONTRIBUTING.md` lines 109-138 before the slimmed dev setup and `app/muesli-native/tests/muesli-tests/app-release-version-tests.swift` lines 1-20.

---

## 2. SUITES AND ASSERTIONS

- Use swift-testing: `import Testing`, `@Suite("Display name")`, `@Test("behaviour sentence")` and `#expect` or `#require` from the `Testing` module.
- Test files live under `app/muesli-native/tests/muesli-tests/` and use kebab-case names ending `-tests.swift`.
- A filter in `TEST_FILTERS` matches a suite by its type name, not its display name. A file with multiple suites needs one filter line per suite.
- A new suite is added to `TEST_FILTERS` in `scripts/fork.sh` in the same commit as the test file.
- Suites named after their file or behaviour make the gate log readable. The current suites read `@Suite("App release version")` with a matching `AppReleaseVersionTests` type.
- Use `#require` for unwrapping and preconditions that make the rest of the test meaningless. Use `#expect` for behaviour checks.

---

## 3. FIXTURES AND NO NETWORK

- Use synthetic fixtures only. Never read or copy real meetings, transcripts, notes, settings or API keys.
- Tests use temporary support folders and invented values. References to real user data belong in no test.
- Tests must not call a network provider. A provider or backend test uses a local stub or an explicit fixture flag.
- Reference or model tests need explicit fixture flags. Ordinary CI exercises synthetic, frontend and guard tests.
- Guard suites open source files by name and assert on their text. A comment or file name change can break them.

---

## 4. HEADLESS WINDOWS

- The test-only target `HeadlessPresentationTestSupport` takes over `NSWindow` ordering when the test bundle loads, so the gate runs on a machine in use.
- A test must not depend on a window being on screen or key. `cacheDisplay(in:to:)` renders a laid-out window without ordering it in.
- A view that only answers synthetic clicks in a real window uses `MuesliHeadlessPresentationOrderInTransparent(window)` and counts only windows with a visible alpha.

---

## 5. RUN COMMANDS

From the repository root, the filtered gate is `bash scripts/fork.sh build`. From `app/`:

```bash
swift test --package-path muesli-native
./scripts/run_ci_test_shard.sh core
./scripts/run_ci_test_shard.sh dictation-transcription
./scripts/run_ci_test_shard.sh meetings
```

Pass `--scratch-path "$HOME/Library/Caches/muesli-spm/test"` or set `MUESLI_SWIFTPM_SCRATCH_PATH` for a hand run so two builds never share a scratch path. The gate itself is described in `references/testing/gate.md`.
