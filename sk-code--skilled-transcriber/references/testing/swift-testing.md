---
title: "Skilled Transcriber Swift Testing Conventions"
description: "swift-testing conventions for the app: @Suite and @Test naming, #expect and #require, fixture-only tests, headless presentation and shard commands."
trigger_phrases:
  - "skilled transcriber swift testing"
  - "swift-testing suite conventions"
  - "Skilled Transcriber test fixtures and no network"
  - "headless presentation test support"
importance_tier: normal
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber Swift Testing Conventions

Open this when adding or changing tests under `app/native/tests/`.

---

## 1. OVERVIEW

### Purpose

Set the app's swift-testing conventions, fixture discipline, headless window rule and the commands that run a single suite, a shard or the full gate.

### When to Use

- Adding a test file or a suite for changed app behaviour.
- Fixing a locally failing suite before the gate.
- Checking that a test uses synthetic fixtures only.

### Source

Distilled from `app/AGENTS.md` lines 3-66 before the app contract became a pointer, `app/CONTRIBUTING.md` lines 109-138 before the slimmed dev setup and `app/native/tests/transcriber-tests/app-release-version-tests.swift` lines 1-20.

---

## 2. SUITES AND ASSERTIONS

- Use swift-testing: `import Testing`, `@Suite("Display name")`, `@Test("behaviour sentence")` and `#expect` or `#require` from the `Testing` module.
- Test files live under `app/native/tests/`, in `transcriber-tests/` and `gemma-audio-evaluation-tests/`. Suite files use kebab-case names, usually ending `-tests.swift`. The shot catalogs live in the `*-state-shots.swift` and `*-render-shots.swift` files as enums such as `MeetingsStateShots` and `MeetingModelShots`, and `app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift` reads them. The rows, forms and widgets files also hold a `@Suite` with `@Test` methods beside their catalog.
- A filter in `GATE_TEST_FILTERS` matches a suite by its type name, not its display name. A file with multiple suites needs one filter line per suite.
- A new suite is added to `GATE_TEST_FILTERS` in `scripts/gate-config.sh` in the same commit as the test file.
- A new suite is also assigned to one shard's filter list in `app/scripts/run_ci_test_shard.sh` in the same commit as the test file. `app/scripts/test_ci_test_shards.sh` refuses a discovered suite that sits in no shard and is not in the legacy list `app/scripts/ci_unsharded_test_suites.txt`. The guard currently refuses the tree: `CustomWordMatcherPerfTests`, `SystemRepairSpeechWalkTests`, `WindowResizeBodyRunsTests` and `MeetingsRowBodyRunsTests` are enrolled in `GATE_TEST_FILTERS` in `scripts/gate-config.sh` only, sit in no shard and are not in the legacy list. Assign them to shards to clear the refusal.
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
- A view that only answers synthetic clicks in a real window uses `TranscriberHeadlessPresentationOrderInTransparent(window)` and counts only windows with a visible alpha.
- The same target gives the test process a temporary home and seals the real one. A run that ends with signal 9 opened the person's library, models, preferences or Keychain. The README of `app/native/tests/headless-presentation-test-support/` shows how a hand run brings cloned models.
- Temporary files go to `FileManager.default.temporaryDirectory`, never to `NSTemporaryDirectory()` or a written `/tmp` path. In a test host that is one folder, removed when the host ends. A bare `NSTemporaryDirectory()` in the test target reaches the same folder through a stand-in in `support-folder-guard-tests.swift`. A file a person has to look at afterwards goes to `TranscriberTestHostKeptFolder()` under a fixed name.

---

## 5. RUN COMMANDS

`bash scripts/app.sh build` builds and verifies the app but runs no tests. The filtered gate runs by hand from the repository root, as `app/maintenance/README.md` section 3 describes:

```bash
source scripts/gate-config.sh
C="${TRANSCRIBER_CACHE:-$HOME/Library/Caches/transcriber/$(basename "$PWD" | tr -cs 'A-Za-z0-9._-' '-')$(printf '%s' "$PWD" | shasum -a 256 | cut -c1-12)}"
F=$(printf '%s|' "${GATE_TEST_FILTERS[@]}"); F=${F%|}
rsync -a --delete --filter='P native/local-vqe/lib/' --exclude=/maintenance/ app/ "$C/src/" \
  && swift test --package-path "$C/src/${GATE_PACKAGE_PATH#app/}" --scratch-path "$C/spm/test" --filter "$F"
```

From `app/` a single package run or a CI shard is:

```bash
swift test --package-path native
./scripts/run_ci_test_shard.sh core
./scripts/run_ci_test_shard.sh dictation-transcription
./scripts/run_ci_test_shard.sh meetings
```

Pass `--scratch-path "$HOME/Library/Caches/transcriber-spm/test"` or set `TRANSCRIBER_SWIFTPM_SCRATCH_PATH` for a hand run so two builds never share a scratch path. The gate itself is described in `references/testing/gate.md`.
