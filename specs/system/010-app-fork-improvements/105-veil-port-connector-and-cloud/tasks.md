---
title: "Tasks: Phase 105: veil-port-connector-and-cloud"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "veil port connector and cloud tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 105: veil-port-connector-and-cloud

<!-- SPECKIT_LEVEL: 1 -->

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

`S` is `app/native/sources/native-app/`. `C` is `app/native/sources/transcriber-cli/`. `T` is `app/native/tests/transcriber-tests/`. `D` is `app/design-system/`. `R` is `specs/system/010-app-fork-improvements/086-veil-feature-port/research/research.md`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Confirm every path and line named in `spec.md` and `R` with `rg` before editing (`C/`, `T/`). Verify: each cited file and line resolves in this tree and in the Veil tree. Verified the real Veil ranges: `VeilConnector.swift:5-102` (run loop, handle, send), `:106-224` (tool definitions and call dispatch), `:228-465` (theme handlers and merge), `ThemePreviewRenderer.swift:5-36` (sample meeting PNG) and `CloudLibrary.swift:5-31` with the enabled flag off at `:17-18`. The static spec hints `VeilConnector.swift:9-46` and `:13-40` were corrected in `spec.md` measured behavior. `R` Q5 row 9 names this phase and section 6 decision 3 records the MCP shape recommendation.
- [x] T002 Confirm the MCP shape decision is recorded as open in `R` section 6 decision 3. Verify: `rg` prints the decision row. `research.md:215` records recommendation 3, local-only, themes only, no calendar access, and the operator direction of 2026-12-18 resolves it that way with no cloud sync.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Add the stdio server at `C/connector/server.swift` with protocol tests at `T/connector-protocol-tests.swift`. Verify: `swift test --filter ConnectorProtocolTests` passes for initialize, tools list and tools call. `ConnectorServer` at `server.swift:13` handles JSON-RPC line by line with protocol versions, instructions, ping, tools/list, tools/call, notifications ignored, method error `-32601` and parse error `-32700`. `ConnectorCommand` at line 107 registers `transcriber-cli connector` with an optional `--defaults-suite`. `ConnectorProtocolTests` covers every method, error, framing, command registration, the spec entry and the built binary over stdio.
- [x] T004 Add the theme tools at `C/connector/tools.swift` with schema tests at `T/connector-tool-tests.swift`. Verify: `swift test --filter ConnectorToolTests` passes and a bad argument is refused. `ConnectorTools` at `tools.swift:13` defines the eight Veil theme tools at line 38, dispatches at line 106, refuses bad arguments with plain reasons and serves the format guide at line 195. `ConnectorToolTests` checks every tool schema, create, update, copy, apply, delete, unknown tool and bad argument refusals, previews, the source guard, sync off and the format guide.
- [x] T005 Wire the theme store at `C/connector/theme-store.swift` to the theme engine from 099. Verify: list and create round-trip through the store in tests. `ConnectorThemeStore` at `theme-store.swift:64` uses `OverlayThemeCatalog` and `OverlayThemeLibrary` from `S/overlay-theme.swift:643` and `:704`, sanitises through `ThemeStyle`, refuses light themes and copies a built-in theme to the Mine tier before an update. `ConnectorToolTests.createSanitisesAndBadArgumentsAreRefused` and `updateCopiesBuiltInsAndRefusesCleanly` round-trip create, get, update, copy and delete.
- [x] T006 Add the sample-data-only guard test. Verify: no tool reads live calendar data. `OverlayThemePreview` at `S/overlay-theme-preview.swift:12` renders the invented `Sample meeting` with invented attendee names at a fixed moment. `ConnectorToolTests.sourceGuardProvesNoLiveDataOrNetwork` scans the connector sources and the preview renderer for calendar, meeting, store and network symbols, and `previewsUseSampleDataOnly` proves repeated previews match and the text names sample data only.
- [x] T007 Add the sync flag off by default with a no-network test. Verify: with sync off, no network call is made. `ThemeLibrarySync` at `theme-store.swift:27` reads `connectorThemeLibrarySync`, which defaults off, has no transport in the connector and reports `notConfigured` if turned on. `ConnectorToolTests.syncDefaultsOffAndMakesNoNetworkCall` runs every tool with a spy transport and sees zero calls, and the source guard finds no networking API or Veil service address.
- [x] T008 Register the new suites in TEST_FILTERS in `scripts/fork.sh` per D3. Verify: `rg` prints both suite names inside the filter list. `ConnectorProtocolTests` and `ConnectorToolTests` sit in `scripts/fork.sh` `TEST_FILTERS` after `MusicControlTests`.
- [x] T012 Catalogue the connector and record the port. Verify: the catalog and playbook checkers keep their baselines. Added `app/feature-catalog/app-shell/connector.md`, the root catalog section, the `veil-connector` row in `app/fork/features.tsv`, the MUE-283 scenario and root playbook entries, the provenance rows, the CLI README connector rows and the changelog section. Catalog prints `entries=283 anchors=1146 violations=40` against the pre-existing 40 baseline, playbook prints `scenarios=283 entries=283 violations=0`, convention prints `files=1170 skipped=12 violations=0`, README images print `readme_images=15 missing=0 unlisted=0 moving=0 stale=0` with `RESULT: PASS`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T009 Run the focused suites, then the full gate twice at normal priority. Verify: both logs end `gate exit=0`. `scratch/focused.log` on the feature tree shows 29 tests in 5 suites passed after 0.715 seconds with `gate exit=0`. Gate run 1 `scratch/gate1.log` and gate run 2 `scratch/gate2.log` each show 3338 tests in 316 suites passed after 53.535 and 55.945 seconds with zero failures and `gate exit=0`, up 14 tests in 2 suites from the 3324 tests in 314 suites recorded by phase 103, each with `VEIL-PROVENANCE registered=34 marked=34`.
- [x] T010 Run `bash scripts/fork.sh build`. Verify: the last line reads `ok`. `scratch/build.log` starts `head=73b2ba4bcfdd40c17b92b1fc9bf8795352e5dfcb`, passes the README image check (`readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, `RESULT: PASS`), reaches the signed staging `ok` line covering signature, `com.skilled.transcriber`, no update feed, LocalVQE, fork settings, fork markers and Shortcuts metadata, and ends `build exit=0`.
- [x] T011 Record the result in `implementation-summary.md` and run `validate.sh --strict` on this packet. Verify: it prints `RESULT: PASSED`. The validator output is recorded in `implementation-summary.md` and prints `Summary: Errors: 0  Warnings: 0` with `RESULT: PASSED`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] Manual verification passed, or its deferral recorded with the operator
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Research**: See `R`, the 086 Veil port research this phase plans
<!-- /ANCHOR:cross-refs -->

---
