---
title: "Skilled Transcriber Credential Storage"
description: "Where Skilled Transcriber stores provider keys and OAuth tokens, how its Keychain namespace and migration work, and which failure rules keep a save from losing a credential."
trigger_phrases:
  - "where are my api keys stored"
  - "Skilled Transcriber keychain"
  - "credential storage"
  - "config json credentials"
  - "keychain migration"
importance_tier: normal
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber Credential Storage

Open this when a question touches where provider keys or OAuth tokens live, why a save failed, or what `config.json` holds after a reset.

---

## 1. OVERVIEW

### Purpose

Keeps secrets in the login Keychain while `AppConfig` stays the hydrated runtime snapshot, so saved settings never hold plaintext credentials.

### When to Use

- Answering where Skilled Transcriber keeps an API key, OAuth token, custom header or credential command.
- Diagnosing a locked Keychain, a failed save or a migration that did not finish.
- Checking whether a branding or repository rename may touch the Keychain namespace.

### Key Sources

- [`credential-vault.swift`](../../../app/native/sources/transcriber-core/credential-vault.swift): `KeychainCredentialVault`, `ConfigCredentials` and `CredentialFileMigration`.
- [`config-store.swift`](../../../app/native/sources/native-app/config-store.swift): hydrates credentials, writes the Keychain item and serializes the settings file.
- [`database-schema.md`](../../../app/database-schema.md): the credentials-outside-SQLite section.

Taken from `app/docs/credential-storage.md` on 2026-12-04.

---

## 2. KEYCHAIN NAMESPACE AND ACCESS

- **Stored items:** Provider keys and OAuth tokens live in the user's login Keychain. `AppConfig` remains the hydrated runtime configuration, but its saved JSON has empty credential fields. Custom request headers and credential commands also live in the Keychain because either can contain secrets. Environment variables keep their existing precedence and are not imported into persistent storage. The Mistral key follows the same rule but has no coding key and no environment variable, so no path writes or reads it elsewhere. Only the live check `mistral-check` falls back to a login Keychain item with the service `mistral-api-key` when the app holds no key.
- **Service name:** `com.skilled.transcriber.credentials.` followed by the SHA-256 of the standardized support-directory path.
- **Accounts:** `provider-config`, `chatgpt-auth`, `google-calendar-auth` and one `microsoft-calendar-auth.<account id>` for each connected Microsoft calendar, for example `microsoft-calendar-auth.ms:name@example.com`.
- **Lane separation:** The service name keeps stable, preproduction and fixed development lanes separate. Moving a support directory changes its namespace, so the first launch copies the sign-ins of an earlier build into the current one.
- **Trusted clients:** New items trust the signed app and its signed bundled `transcriber-cli`, rather than all applications. Command-line builds outside the app bundle use their own creator trust, and a separately signed or rebuilt executable may be denied access.
- **No prompt loops:** Keychain queries suppress interactive authorization, so a background API request never starts a recurring permission-prompt loop. A locked or inaccessible Keychain causes an actionable storage or authentication failure.
- **Standalone CLI:** The standalone CLI reads stored provider credentials without modifying the Keychain or legacy files; only the app or its bundled CLI writes the Keychain item.

---

## 3. MIGRATION AND FAILURE RULES

- **Automatic migration:** Existing config and auth JSON is read, the destination is written and read back, and only then is the old plaintext removed. A newer valid Keychain record wins over a stale file. Malformed destination auth data cannot delete a valid legacy file. If migration fails, the original remains usable and migration retries on subsequent loads. New saves never write plaintext credentials.
- **ChatGPT session state:** If ChatGPT rotates a refresh token while Keychain persistence fails, the refreshed session stays in memory and persistence retries on its next use. It is not written to disk; quitting before persistence succeeds can require signing in again. An unsuccessful config credential read is never treated as an empty credential set.
- **Save baseline:** An existing `provider-config` item must be successfully loaded into the runtime configuration before a save can replace or clear it. Unlocking the Keychain alone does not make an earlier sanitized snapshot safe to save: reload the configuration first. Indicator reads use a separate snapshot and cannot authorize saves from the owner's stale configuration. A fresh store may save only after confirming that the item is absent.
- **Malformed items:** Malformed or still-inaccessible items remain untouched, and saves report failure.
- **Sign-out:** Sign-out removes the matching item and any remaining legacy file. Deletion failure is not reported as a successful sign-out. The old shared ChatGPT Keychain service can be claimed only by the production app.
- **Saved settings file:** Because credentials live in the Keychain, the saved `config.json` holds settings only.

---

## 4. SETTINGS EDITS AND SESSION STATE

- **Settings API-key edits:** They commit on Return or focus loss using the shared native editing coordinator, rather than writing the Keychain on each keystroke. Transient onboarding and manual-key drafts remain live.
- **ChatGPT display:** ChatGPT's displayed sign-in state is cached; each API request reads and validates one fresh token snapshot. Successful sign-in or sign-out updates the display state, while failed sign-out preserves it.
- **Recovery after unlock:** App activation and an explicit ChatGPT provider menu selection refresh credential status outside view rendering, allowing a session blocked at launch to recover after Keychain unlock without repeating OAuth.

---

## 5. BOUNDARIES

- **Backups and memory:** Keychain storage does not erase historical filesystem backups or guarantee secret zeroization in Swift memory. Provider requests necessarily hold credentials while in use.
- **Exports and sync:** Keys and tokens are never included in chat exports, CloudKit or telemetry.

---

## 6. RELATED RESOURCES

- [`system-map.md`](../system-map.md): the data-on-disk table and the summary privacy line.
- [`cleanup-model-updates.md`](./cleanup-model-updates.md): the one model download outside the app bundle.
- [`database-schema.md`](../../../app/database-schema.md): what does and does not live in `transcriber.db`.
