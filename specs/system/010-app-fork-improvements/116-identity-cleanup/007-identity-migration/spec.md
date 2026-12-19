---
title: "Feature Specification: Phase 007: identity migration"
description: "Move bundle, channels, helper, defaults domain, Keychain service prefix, support folder, database, scratch and cache identifiers to com.skilled.transcriber and TRANSCRIBER_*, add the locked journaled first-launch bootstrap before every writer, copy existing user data, defaults, credentials, models and scratch non-destructively from the confirmed production profile, handle Keychain ACLs and rollback, and add IdentityMigrationTests with Suite Identity migration in TEST_FILTERS and the gate."
trigger_phrases:
  - "identity migration"
  - "first launch migration"
  - "on-disk identifier migration"
  - "keychain acl migration"
  - "non destructive data copy"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 007: identity migration

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator amendment A6 and goal decision D12 |
| **Status** | Planned: child planned in the identity lane on 2026-12-19, build not started |
| **Created** | 2026-12-19 |
| **Branch** | `identity-007` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | `system/010-app-fork-improvements/116-identity-cleanup` |
| **Phase** | 007 of 008, builds after 006-rename-local-code-skill |
| **Predecessor** | 006-rename-local-code-skill |
| **Successor** | 008-docs-and-catalogs |
| **Handoff Criteria** | New writes use `com.skilled.transcriber`, `TRANSCRIBER_*`, `transcriber.db`, `~/Library/Application Support/Skilled Transcriber` and the new helper identity. The first-launch bootstrap is locked, journaled, gated before every consumer, non-destructive, stops on ambiguity and preserves rollback. `IdentityMigrationTests` with `@Suite("Identity migration")` is registered in `TEST_FILTERS` and passes in both gates. `Suite "Identity migration" passed` appears in the `afteridentity` gate log. Strict validation prints `RESULT: PASSED` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

Every on-disk identity uses the inherited production identity. The app bundle and channels are `com.muesli.app`, `com.muesli.dev`, `com.muesli.dev.a`, `com.muesli.dev.b`, `com.muesli.dev.c`, `com.muesli.canary` and `com.muesli.preprod`. The support folder is `~/Library/Application Support/Muesli` and the database `muesli.db`. Defaults live in the `com.muesli.app` persistent domain. The Keychain service is `com.muesli.credentials.` plus the lowercase hex SHA-256 of the support folder path, with a separate production-only `com.muesli.app.chatgpt-auth` legacy service. The helper bundle is `MuesliCotypist.app` with `MuesliCotypist` executable and `<bundle>.inputmethod.Cotypist` and `.en` identifiers. Models sit under `~/.cache/muesli/models`, temporary audio under `muesli-*` scratch names, caches under `muesli-fork` and `muesli-spm`, and 78 distinct `com.muesli*` literals and 47 queue labels remain in code. Existing user data cannot move by a blind rename. SQLite WAL files, credentials with ACLs, defaults keys and opaque sync state need a non-destructive copy and a tested first-launch migration.

### Purpose

Move every local on-disk and packaging identifier to `com.skilled.transcriber` with signing team `PYJLSWYJ2N` as the build default, migrate existing data from the confirmed current production profile by a locked, journaled, staged copy that leaves originals intact, treat Keychain ACL changes honestly, verify readback, keep rollback, and prove it with `IdentityMigrationTests` and signed fixtures.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At planning head fb963158
$ rg -o 'com\.muesli[A-Za-z0-9._-]*' app scripts local-skills references .github | sort -u | wc -l
78
$ rg -n 'service = "com.muesli.credentials."' app/muesli-native/sources/muesli-core/credential-vault.swift
42:        service = "com.muesli.credentials." + digest.map { String(format: "%02x", $0) }.joined()
$ rg -n 'keychainService = "com.muesli.app.chatgpt-auth"' app/muesli-native/sources/muesli-native-app/chatgpt-auth-manager.swift
451:    private static let keychainService = "com.muesli.app.chatgpt-auth"
$ rg -o '"muesli\.icloud\.textRecords[^"]*"|"muesli\.sync\.bridge[^"]*"' app/muesli-native/sources | sort -u | wc -l
10
$ rg -n 'public static func defaultDatabaseURL' app/muesli-native/sources/muesli-core/muesli-paths.swift
14:    public static func defaultDatabaseURL(appName: String = "Muesli") -> URL {
$ rg -n 'MuesliSupportDirectoryName|MuesliTelemetryChannel' app/scripts/build_native_app.sh app/muesli-xcode/project.yml
app/scripts/build_native_app.sh:23:  APP_SUPPORT_DIR_NAME="${MUESLI_SUPPORT_DIR_NAME:-Muesli}"
app/muesli-xcode/project.yml:41:        INFOPLIST_KEY_MuesliSupportDirectoryName: Muesli
$ rg -l 'muesli\.db' app/muesli-native/sources | wc -l
18
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- New identity values in code, packaging, scripts, tests and defaults:
  - Reverse-DNS `com.skilled.transcriber` for app and default bundle ID, with channels `com.skilled.transcriber.dev`, `.dev.a`, `.dev.b`, `.dev.c`, `.canary` and `.preprod`.
  - App names: support folder `~/Library/Application Support/Skilled Transcriber`, database `transcriber.db`, Info keys `TranscriberSupportDirectoryName` and `TranscriberTelemetryChannel`, icons `app.icns` and `app_icon.png`, helper `TranscriberCotypist.app` with executable `TranscriberCotypist`, helper ID `com.skilled.transcriber.inputmethod.Cotypist`, connection `${COTYPIST_ID}_Connection`, input mode `.en`, previous input source key remains `cotypistPreviousInputSourceID` in the new defaults domain.
  - Defaults domain `com.skilled.transcriber`, Keychain service prefix `com.skilled.transcriber.credentials.` plus SHA-256 of the final support path, environment prefix `TRANSCRIBER_`, build defaults signing identity on team `PYJLSWYJ2N` in place of `Developer ID Application: Pranav Hari Guruvayurappan (58W55QJ567)` and `Apple Development: Pranav Hari Guruvayurappan (59WTZW55XG)`, Xcode intermediate `com.skilled.transcriber.build.intermediate` and product `Transcriber`, CLI `transcriber-cli`, installed executable `Transcriber`, process names `Transcriber`, `TranscriberDevA/B/C`, `TranscriberCanary`, `TranscriberPreprod`.
  - Notification and IPC labels move to `com.skilled.transcriber.*` and `transcriber.*` forms. Queue labels such as `muesli.cotypist.socket` are not file names and move to the new reverse-DNS namespace. The old `com.muesli.sidebar-tab` UTI, `muesli.settings` window ID, `muesli.itemContextMenu.panel` accessibility ID and `--muesli-permission-recovery` flag move to new names with compatibility read only where an old stored value needs it.
  - Cache roots `~/Library/Caches/transcriber/<tree>` and `~/Library/Caches/transcriber-spm/<channel>`, backup root `~/Library/Application Support/Skilled Transcriber Backups`, new scratch prefixes `transcriber-*` and `.skilled-export-*` or equivalent from the reviewed map. The old `muesli-fork` and `muesli-spm` roots are rebuildable and old `muesli-fork/backups/Muesli-*.app` and `config-backup-*.json` are preserved read-only for rollback.
- New core identity bootstrap module in `app/native/sources/transcriber-core/` or a dedicated core file, invoked before controller, store, defaults consumers, telemetry, recovery cleanup and auth initialization for app, CLI, App Intents, helper and login item launches.
- Per-user, per-channel OS lock outside both support roots, private versioned atomic journal storing source identity and per-resource progress but no secrets.
- State classification: clean install, legacy-only, partial retry, completed and two independently populated stores. Never merge or overwrite divergent stores. Reject unsafe links and foreign ownership.
- Protected same-volume staging copy, SQLite backup API for each quiescent database including committed WAL data, integrity and count checks, representative record and media reference checks. Never copy live sidecars into a renamed database. Translate only typed owned paths, preserve unknown config fields, validate before atomic publication, merge defaults with explicit destination choices winning and verify readback. Journal separate filesystem, defaults and Keychain commits and reconcile actual state on restart.
- Full user data inventory (42 support entries): `muesli.db` with `-wal`, `-shm` and `-journal`, `config.json` and backups, `dictionary.json`, `onboarding-progress.json`, `analytics-word-count.json`, `meeting-recordings/` and `videos/`, `audio/`, `waveform-cache/`, `visual-memory/` including `catalog.sqlite`, media and sidecars, `meeting-markdown-export-index.json` and rotated export and hook logs, `MeetingDiagnostics/` and `MeetingDiagnostics.enabled`, `feedback-captures/`, `capture-health.json`, `dictation-latency.log`, profiling logs `cleanup-prompts.jsonl`, `cleanup-timing.jsonl`, `transcript-cleanup-debug.jsonl`, `bodhan-performance.jsonl` and `postproc-pairs.jsonl`, `meeting-diarization-failures.log`, `quill-recovery/`, `Models/`, `ModelLicenses/medasr.json`, `litert-cache/`, `muesli-templates.json`, `muesli-dictionary.json`, `chatgpt-auth.json`, `google-calendar-auth.json` and `openrouter-auth.json`. Preserve external bookmarks, destinations and user-created exports.
- Model roots and scratch (24 entries): `~/.cache/muesli/models` model and revision folders, `mlx-evaluation`, `mlx-speech`, `nemotron35-multilingual-2240ms`, `postproc-*`, `typeahead`, canary and `.locks`, marker files `.muesli-cleanup-release.json`, `.muesli-download-state.json`, `.muesli-managed-model-complete.json` and `.<model>.muesli-mirror-fallback-*`, shared FluidAudio and Models and third-party caches left intact, `~/.config/muesli/google-oauth.json` dev override preserved with permissions and scope, 25 temp scratch prefixes from the inventory renamed for new scratch, never sweep unrelated temp files.
- Defaults migration (27 keys): `muesli.privateMode`, `MuesliChatSkillsTipDismissed`, `MuesliUIInspection` kept off absent explicit authorization, `muesli.tableSort.<page>.key` and `.ascending`, all eight `muesli.sync.bridge.*.v1` keys, both `muesli.icloud.textRecords.*.v1` keys, `cksyncengine.private.MuesliSyncZone.<environment>.v1` and `.account-owner.v1` including `unspecified`, plus unprefixed `dashboard.sidebar.order.v1`, `dashboard.zoom.v1`, `meetings_column_hidden`, `meetings_column_width`, `meetings.folderBrowser.v1`, `chat.window.frame.v1`, `cotypistPreviousInputSourceID` and `post_install_checker_kept_dmg_paths`, and model preferences in `config.json`. Do not copy OS grants. Re-evaluate pending permission requests, failed attempts and system-owned window state.
- Credentials: read new vault first, then old scoped vault, then validated legacy fallbacks. Accounts `provider-config` (OpenAI, Anthropic, custom including command and headers), `chatgpt-auth`, `google-calendar-auth` and `openrouter-auth`. Respect 111 removal and never restore a retired provider. Legacy files `config.json` credentials, `chatgpt-auth.json`, `google-calendar-auth.json` and `openrouter-auth.json`. Production only `com.muesli.app.chatgpt-auth` service accounts `access_token`, `refresh_token`, `expires_at`, `account_id` with old ownership guard `Muesli`. Avoid normal delete-on-success paths on originals.
- Keychain ACL handling and rollback procedures in section 7.
- `IdentityMigrationTests` suite and registration in `TEST_FILTERS`.

### Out of Scope

- Remote contracts, model hosts, catalogs, signed payloads, OAuth originator, companion deep links and iCloud or sync zone names. They stay exact under `compatibility-map.tsv`, published at `app/maintenance/identity-compatibility.tsv`.
- Enabling cloud, iCloud sync or Time Turner.
- Rewriting user dictionary words, transcripts, custom prompts, stored enum values or old exports.
- Changing the renamed path tree or Swift symbols from children 002 and 003 except the identity literals and migration module described here.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/native/sources/transcriber-core/identity-bootstrap.swift`, `identity-migration*.swift`, `app/native/sources/native-app/app-delegate.swift`, `app/native/sources/native-app/muesli-controller.swift`, `app/native/sources/transcriber-cli/*` | Create/Modify | Gated bootstrap, lock, journal, classifier, staging, defaults, Keychain and readback |
| `app/native/sources/native-app/app-identity.swift`, `paths.swift`, `config-store.swift`, `credential-vault.swift`, `chatgpt-auth-manager.swift`, `google-calendar-auth-manager.swift` | Modify | New identity values and migration-aware reads |
| `app/scripts/build_native_app.sh`, `scripts/app.sh`, `scripts/gate-config.sh`, `app/scripts/release*.sh`, `dev-test.sh`, `dev-*.sh`, `canary*.sh`, `test_packaged_cli.sh` | Modify | New bundle, helper, cache, backup, executable and signing defaults |
| `app/native/sources/native-app-shell/**/*.swift`, `app/native/sources/native-app/cotypist-service.swift`, `cotypist-setup.swift`, `cotypist-socket-server.swift` | Modify | App intent store, helper paths, connection and socket checks |
| `app/native/sources/native-app/*.swift` notification, queue, temp, model, log and defaults call sites | Modify | New `com.skilled.transcriber.*` labels, `transcriber.db`, new keys and scratch prefixes |
| `app/native/tests/transcriber-tests/identity-migration-tests.swift` and related tests | Create/Modify | `@Suite("Identity migration")` and migration matrix |
| `app/maintenance/identity-compatibility.tsv` | Create | Published compatibility map consumed by migration decoders |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement | Verification | Priority |
|----|-------------|--------------|----------|
| R-001 | Replace all on-disk and packaging identity values with the new values in section 3: bundle IDs `com.skilled.transcriber` and channels `.dev`, `.dev.a`, `.dev.b`, `.dev.c`, `.canary`, `.preprod`, Xcode intermediate `com.skilled.transcriber.build.intermediate`, helper ID `com.skilled.transcriber.inputmethod.Cotypist`, connection `${COTYPIST_ID}_Connection`, executable names `Transcriber` and `transcriber-cli`, support folder `Skilled Transcriber`, database `transcriber.db`, keys `TranscriberSupportDirectoryName` and `TranscriberTelemetryChannel`, icons `app.icns` and `app_icon.png`, defaults domain `com.skilled.transcriber`, Keychain prefix `com.skilled.transcriber.credentials.`, `com.skilled.transcriber.sidebar-tab` UTI, `TranscriberSupportDirectoryName` fallback in `settings-view.swift`, renamed notification names `com.skilled.transcriber.dataChanged`, `dictionaryChanged`, `speakerNamesChanged` and `uiInspection.request`, renamed `itemContextMenu.panel` and window IDs, renamed `--transcriber-permission-recovery` flag and `.skilled` resource and queue labels. Replace 78 distinct `com.muesli*` literals and 47 queue labels with new names except reviewed compatibility reads. Update `CotypistController.m` peer requirement names and helper identity so the helper checks the new app ID and same signing team and reads `TranscriberSupportDirectoryName`, and update the Swift helper service, setup and socket server paths to the new helper name, socket in the new support folder and input mode ID. Make provisioning profile app identifiers, App Intents metadata, login item registrations, CLI help, shell messages and process probes use the new names. Set the build default signing identity to a team `PYJLSWYJ2N` identity and remove the upstream author default strings `58W55QJ567` and `59WTZW55XG` from active scripts. | `rg -o 'com\\.muesli[A-Za-z0-9._-]*'` outside reviewed compatibility files, old-data fixtures and history returns 0, `rg '58W55QJ567\|59WTZW55XG\|Pranav Hari Guruvayurappan' app/scripts scripts/app.sh` returns only attribution docs, `codesign -dv` on the staged app reports team `PYJLSWYJ2N`, and `test_build` verifies new bundle and helper IDs | P0 |
| R-002 | Add the first-launch bootstrap and run it before controller, store, defaults consumers, telemetry, recovery cleanup or auth initialization. Gate app, CLI-first, App Intent, helper and login launches on it. A CLI-first launch with no completed bootstrap returns an actionable "launch app first" and creates no data. Preserve explicit `--support-dir` and `--db-path` isolation and dev channel identities without running production migration over an isolated path. Serialize via a per-user, per-channel OS lock outside both support roots. Make the journal private, versioned and atomic, with no secrets, and distinguish clean install, legacy-only, partial retry, completed and two independently populated stores. Never silently merge or overwrite divergent stores and reject unsafe links and foreign ownership. | `IdentityMigrationTests` covers each state, two concurrent launches block and serialize, CLI-first returns the actionable message with no new file, unsafe symlink and foreign owner are refused, and the journal file permissions and version schema are asserted | P0 |
| R-003 | Update `scripts/app.sh` install and build flow: check running writers and recording state, require quiescence, capture version and signed requirements and entitlements for old and new app, CLI and helper, verify disk space and backup, tolerate a missing `config.json` and back it up without mutating old state, seed missing settings only after migration and never precreate the destination support folder or database to signal a fresh install. Record rollback command. | Install dry-run and fixture test show missing config tolerated with no destination precreated, quiescence refusal when app or recorder runs, backup paths and rollback command printed, and settings seeded only after migration success | P0 |
| R-004 | Stage a protected same-volume copy leaving originals intact. Copy each quiescent SQLite database with the SQLite backup API including committed WAL data, check integrity, row counts, representative records and media references. Never copy live sidecars into a renamed database. Translate only typed owned paths, preserve unknown config fields, validate before atomic publication, merge defaults with explicit destination choices winning and verify readback. Journal filesystem, defaults and Keychain commits separately and reconcile actual state on every restart. | Fixture with WAL-only records preserves every row and passes integrity, a copied sidecar is never paired with a new database, unknown config keys survive, WAL and crash interruption at each phase resumes to one consistent state, and readback proof is recorded | P0 |
| R-005 | Migrate the 42 support-root entries from the confirmed current production profile: copy `muesli.db` to `transcriber.db` with SQLite backup API and its `-wal`, `-shm`, `-journal`, `config.json` and `config-backup-*.json`, `dictionary.json`, `onboarding-progress.json`, `analytics-word-count.json`, `meeting-recordings/` including `videos/`, `audio/`, `waveform-cache/`, `visual-memory/` including `catalog.sqlite`, media and sidecars, `meeting-markdown-export-index.json` and rotated export and hook logs, `MeetingDiagnostics/` and `.enabled`, `feedback-captures/`, `capture-health.json`, `dictation-latency.log`, the profiling and debug logs, `meeting-diarization-failures.log`, `quill-recovery/`, `Models/`, `ModelLicenses/medasr.json`, `litert-cache/`, `muesli-templates.json`, `muesli-dictionary.json`, `chatgpt-auth.json`, `google-calendar-auth.json` and `openrouter-auth.json` (retired, never restored). Translate stored DB, config, index and recovery manifest paths. Preserve external bookmarks, destinations and user exports. Stop on ambiguity. | `IdentityMigrationTests.dataTree` enumerates every entry, verifies all copies and path translations, asserts originals unchanged, unknown files preserved, `openrouter-auth.json` not copied into new vault, and stops on a divergent destination | P0 |
| R-006 | Migrate model, cache and scratch entries: `~/.cache/muesli/models` model and revision folders, `mlx-evaluation`, `mlx-speech`, `nemotron35-multilingual-2240ms`, `postproc-*`, `typeahead`, canary and `.locks`, markers `.muesli-cleanup-release.json`, `.muesli-download-state.json`, `.muesli-managed-model-complete.json` and `.<model>.muesli-mirror-fallback-*`, leave shared FluidAudio, Models and third-party caches untouched, preserve `~/.config/muesli/google-oauth.json` permissions and scope, rebuild `~/Library/Caches/muesli-fork` and `muesli-spm` under new names, preserve `~/Library/Application Support/muesli-fork/backups/Muesli-*.app` and `config-backup-*.json` read-only for rollback, and rename the 25 temp scratch prefixes in inventory for new scratch only. Verify model hashes and resume metadata before reuse. Never sweep unrelated temp files. | Fixture with offline model tree, hash mismatch, resume marker, shared FluidAudio cache, dev OAuth file with 0600 permission, old backup app and each 25 scratch prefix verifies copy or rename decisions, no redownload and no unrelated temp file removal | P0 |
| R-007 | Migrate defaults from the old persistent domain `com.muesli.app` not the merged registration or global view. Translate the 27 keys in section 3: `muesli.privateMode`, `MuesliChatSkillsTipDismissed`, `MuesliUIInspection` (keep inspection off absent explicit authorization), `muesli.tableSort.<page>.key` and `.ascending`, the eight `muesli.sync.bridge.*.v1` keys, both `muesli.icloud.textRecords.*.v1` keys, `cksyncengine.private.MuesliSyncZone.<environment>.v1` and `.account-owner.v1` including `unspecified`, plus `dashboard.sidebar.order.v1`, `dashboard.zoom.v1`, `meetings_column_hidden`, `meetings_column_width`, `meetings.folderBrowser.v1`, `chat.window.frame.v1`, `cotypistPreviousInputSourceID` and `post_install_checker_kept_dmg_paths`, and model preferences in `config.json`. Preserve opaque sync state only for the same account, container and environment. Do not copy OS grants, permission requests, failed attempts or system-owned window state. Explicit destination choices win. | Fixture writes every key in old domain, asserts every new key and value in new domain, asserts old domain unchanged, destination explicit choice wins over old, opaque sync state accepted only for same account container environment, keys are absent for a clean install, and OS permission keys are never copied | P0 |
| R-008 | Migrate credentials with the new scoped Keychain service `com.skilled.transcriber.credentials.` plus lowercase hex SHA-256 of the UTF-8 `supportDirectory.standardizedFileURL.path` of the final folder. Derive old service from the original path and new service from the final path, never staging. Order: valid new credentials win, then old scoped vault, then validated legacy fallbacks, keeping channel and account boundaries. Accounts `provider-config` (OpenAI, Anthropic, custom including command and headers), `chatgpt-auth`, `google-calendar-auth`, `openrouter-auth` retired and never restored. Legacy config keys, `chatgpt-auth.json`, `google-calendar-auth.json`, `openrouter-auth.json`. Production-only `com.muesli.app.chatgpt-auth` accounts `access_token`, `refresh_token`, `expires_at`, `account_id` with old ownership guard `Muesli`. Copy using new app and CLI trust paths with `SecAccess`, `WhenUnlockedThisDeviceOnly`, non-synchronizing, no explicit access group and authentication UI suppressed. Verify bytes and decode from both signed clients. Distinguish missing from inaccessible, keep pending work retryable without prompting in a loop, journal intentional sign-outs to prevent resurrection, and never delete or mutate originals in this child. | Fixture with old scoped vault, legacy files, production-only orphan service, locked and denied items, stale plaintext, and new-credential-wins case asserts copy, readback bytes, no old deletion, no plaintext export, no infinite prompt and denied not treated as absent. Account and channel isolation checks pass | P0 |
| R-009 | Handle Keychain ACL changes honestly following Apple TN3137 and TN3127. Changing signed identity can break old file-based ACLs even under the same team. Inspect actual designated requirements and entitlements for old and new app, CLI and helper including any data-protection access groups. A new group cannot unlock old file-based ACL items. Prefer a tested old-identity transition build before replacement if needed, authorize only verified new signed clients for copied items, or offer explicit foreground user-authorized access or reauthentication. Never weaken ACLs, export plaintext or treat denied or locked access as absent. For a real shared group use only provisioned entitlements shared by authorized identities. | `IdentityMigrationTests.keychainAcl` records old and new designated requirements, old ACL trust list, denied and locked outcomes, foreground authorization path and retry. Two signed disposable user fixtures prove old and new clients, and no explicit `kSecAttrAccessGroup` is set | P0 |
| R-010 | Re-check permission, automation and registration surfaces after migration and explain any regrant instead of assuming signing preserves TCC: microphone, Accessibility, screen capture, calendars, contacts, automation, login item, input source, Shortcuts and LaunchServices. Helper input source is re-registered and re-enabled deliberately by the app after install, never copying a socket. Check Unix socket path length under the new support folder and fail with a fix if it exceeds the `sockaddr_un` limit. Explain regrant prompts in UI and log actionable notes, not silent success. | Fixture checks each permission surface result and message, input source is not auto-enabled without user action, old `cotypist.sock` is not copied, Unix path length check rejects an overlong home path, and status report lists the regrants | P1 |
| R-011 | Provide rollback: stop all writers, preserve new state separately, restore the verified old signed app and registration and select the intact old paths, old `com.muesli.app` domain and old scoped vault. Once new writes exist, reconcile or export them before downgrade. Retain recovery copies through signed acceptance. No automatic purge. Record the exact rollback procedure in `scratch/rollback.md` and make the installer print it. | `IdentityMigrationTests.rollback` simulates new writes then restores old app and old selection, proves old tree and old defaults intact and new state preserved separately. `scripts/app.sh install` prints the rollback command and done-check asserts no purge path exists | P0 |
| R-012 | Add `IdentityMigrationTests` in `app/native/tests/transcriber-tests/identity-migration-tests.swift` with `@Suite("Identity migration")` and every required case from R-002 to R-011, using synthetic homes, injected vault failures and disposable signed macOS user and keychain fixtures. Register `IdentityMigrationTests` in `scripts/gate-config.sh` `TEST_FILTERS`. Run real old to new builds with WAL-only records, offline models, non-ASCII paths, custom overrides, locked, denied and absent items, stale plaintext, app and CLI concurrency, dev isolation, conflicting destinations, interruption at each phase, disk full, second launch and rollback. Assert privacy before first log, usable playback and search, no redownload, no leaked secrets and no access by unrelated clients. Verify individual test result IDs, not only suite count. | Both gate logs contain `Suite "Identity migration" passed` and individual result lines for each case. `grep -q 'Suite "Identity migration" passed'` exits 0 in both logs. Coverage map in `scratch/migration-matrix.md` lists every required case and its test name | P0 |
| R-013 | Close the `land-116` verification gaps in repo checks and acceptance: NUL-safe tracked path scan case-insensitive for `muesli` and `fork`, symlink destination scan, case-insensitive content scan with scoped exception list, compiled Info.plist and resource checks for bundle ID, executable, helper, icons and absence of cloud entitlement in local packaging, relocation parity, migration matrix and installer rollback. Record the four scope notes (path scope with licence text only, remote compatibility boundaries, non-destructive user data migration, verification process evidence) and process evidence in acceptance. Save immutable milestone evidence with per-child production diff, clean tree state, exact gate SHA, fresh single-run build and test logs, nonzero required tests, no skipped required cases and individual test IDs, then repeat the current invariants at the final head. | Done-check runs each scan, `plutil -p` on staged Info.plist and helper plist shows new identifiers, `codesign -d --entitlements` shows LocalOnly without cloud, and acceptance rows link each scope note to command output | P0 |
| R-014 | Keep remote contracts exact under the reviewed compatibility map. Publish `app/maintenance/identity-compatibility.tsv` with file, exact value, reason and test for every row from `compatibility-map.tsv`. Reads of old keys, old `muesli.*` stored values, old enum values, old exports and remote contracts go only through reviewed decoders and fixtures. Local aliases map at the boundary and new writes use new local identifiers. No remote host, catalog URL, signed payload, OAuth originator, companion link, iCloud container or sync zone is renamed. | `identity-compatibility.tsv` has every row with non-empty file, value, reason and test, tests in `IdentityMigrationTests` cover each row, `rg` shows old literals only in that map, decoders and fixtures, and cloud stays disabled | P0 |
| R-015 | Prove build and install behavior end to end: build prints its `ok` line with new signature, bundle ID, no update feed, LocalVQE, maintenance settings and markers and Shortcuts metadata. Previews, packaged CLI, signing team default, disabled update feed, dev channel isolation with `com.skilled.transcriber.dev.a/b/c`, canary and preprod script expectations, and install and recovery run in isolation. Two full gates pass at or above baseline. | Build, previews, `test_packaged_cli.sh`, isolated install dry-run and both gates pass. Logs recorded in scratch with command, exit status and excerpted output | P0 |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: New local identifiers use `com.skilled.transcriber`, `TRANSCRIBER_*`, `transcriber.db`, `Skilled Transcriber` support folder and signing team `PYJLSWYJ2N` as default, with no active old identity string outside the compatibility map.
- **SC-002**: The first-launch bootstrap is locked, journaled and gated before every writer, classifies states, stops on ambiguity and never merges divergent stores.
- **SC-003**: All 42 support-root entries, 24 model and cache roots, 25 scratch prefixes and 27 defaults keys are migrated or preserved non-destructively with readback and original data intact.
- **SC-004**: Keychain credentials copy with new scoped service and trust paths, ACL limits are handled honestly, no plaintext is exported and retired `openrouter-auth` is never restored.
- **SC-005**: Rollback restores old signed app and old paths, domain and vault against intact originals and preserves new writes separately.
- **SC-006**: `IdentityMigrationTests` with `@Suite("Identity migration")` is registered in `TEST_FILTERS`, passes in both gates and `Suite "Identity migration" passed` is in the `afteridentity` log.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Keychain ACL breaks under the new signed identity even on the same team | High | Inspect designated requirements and entitlements, test old and new signed clients, use explicit user-authorized access or transition build, never weaken ACLs or treat denied as absent |
| Risk | Migration merges two populated stores or starts a blank sync zone | High | Stop on ambiguity, classify states, preserve opaque sync state only for same account container environment, never create a replacement container |
| Risk | SQLite WAL data lost by copying files live | High | Require quiescence, use SQLite backup API, verify integrity and rows, never copy live sidecars to a renamed DB |
| Risk | Old data mutated or deleted before acceptance | High | Copy only, keep originals intact, journal separate commits, retain backups and recovery copies, no purge path |
| Risk | A temp sweep deletes unrelated files or recoverable audio | High | Rename new scratch prefixes only and never sweep outside owned prefixes, reconcile recoverable audio before cleanup |
| Risk | Permission regrant assumed to survive signing | High | Re-check each surface and explain regrant prompts, record operator-only manual rows |
| Dependency | Children 001 to 006 complete new paths, symbols and helper layout | Green before this child | Build after 006 and use the verified inventory and compatibility map |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

### First-launch bootstrap order

1. **Pre-install capture and quiescence**: `scripts/app.sh install` checks no running writer or recorder, captures version, signed requirements and entitlements for old and new app, CLI and helper, verifies disk space and backup, backs up old app and config without mutating old state, tolerates missing config and does not precreate the destination support folder.
2. **Bootstrap entry**: app, CLI, App Intent, helper and login launches call `IdentityBootstrap.ensureReady(channel:)` before any store, defaults consumer, telemetry, recovery cleanup or auth. It acquires a per-user per-channel OS lock in a directory outside both support roots, reads or creates a private atomic versioned journal with no secrets and classifies the state.
3. **Stage and copy**: verify no unsafe links or foreign ownership. Copy the support tree to a protected same-volume staging folder. Copy each quiescent SQLite database with the SQLite backup API including committed WAL, check integrity, row counts, representative records and media references. Never copy live sidecars to a renamed database. Translate only typed owned paths, preserve unknown config fields, validate before atomic publication.
4. **Defaults and credentials**: read the old `com.muesli.app` persistent domain, translate the 27 mapped keys and merge with explicit destination choices winning. Migrate credentials new-wins then old scoped vault then validated legacy fallbacks, with `com.skilled.transcriber.credentials.<digest>` service bound to the final support path. Record the journal commit per resource and reconcile on restart.
5. **Keychain ACL handling**: inspect old and new designated requirements and entitlements. Changing signed identity can invalidate old file-based ACL trust even under the same team. Prefer a tested transition build or explicit foreground user-authorized access or reauthentication. Never weaken ACLs, export plaintext or treat denied as absent. For a real access group use only provisioned shared entitlements.
6. **Verify and publish**: verify bytes and decode from both signed clients, verify defaults readback, re-check permission surfaces and helper input source re-registration, check Unix socket path length, report regrants and finish. Do not mark complete until every outcome is verified. On any ambiguity stop with a fix and leave originals untouched.

### Rollback

Stop all writers, preserve any new state separately, restore the verified old signed app and registration and select the intact old paths, old `com.muesli.app` domain and old scoped vault. Once new writes exist, reconcile or export them before downgrade. Retain recovery copies through signed acceptance and never auto-purge.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive planning run:

1. First launch runs a core bootstrap gated before every writer and returns an actionable "launch app first" for CLI-first with no new data.
2. Existing data is copied from the confirmed current production profile at `~/Library/Application Support/Muesli` to `~/Library/Application Support/Skilled Transcriber`. Originals stay intact.
3. Signing default resolves a `PYJLSWYJ2N` identity. If no local identity exists, build stops with a fix, never falls back to the upstream author identity.
4. Keychain handling follows TN3137 and TN3127. Foreground user-authorized access is the fallback when old ACL cannot be unlocked by the new signed client.
5. Helper input source is re-enabled by the operator through the app setup flow after install, never silently and never by copying a socket.
6. Old `muesli-fork` backups stay in place for rollback and are read-only compatibility sources. New backups go to `~/Library/Application Support/Skilled Transcriber Backups`.
7. Retired `openrouter-auth` credentials are not restored. Legacy openrouter files are left untouched in the old tree and removed from the new copy.
8. Privacy checks run before the first log call and no secret, email address, real name or private meeting content enters a log or journal.

Open questions for the operator: none blocking.
<!-- /ANCHOR:questions -->
