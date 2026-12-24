---
title: "Local theme connector"
description: "A local MCP server in transcriber-cli over stdio that lists, reads, creates, updates, applies, deletes and previews meeting overlay themes on Veil's theme tool shape, with sample-data previews, no network call and theme library sync off by default."
trigger_phrases:
  - "local theme connector"
  - "mcp connector"
  - "transcriber-cli connector"
  - "veil connector"
version: 1.0.0.0
---

# Local theme connector

## 1. OVERVIEW

Skilled Transcriber adds a local MCP connector as the `connector` command of `transcriber-cli`. A client starts `transcriber-cli connector` as its own process and speaks JSON-RPC to it over stdin and stdout, one message per line. Only JSON-RPC goes to stdout.

The connector is local only and themes only. It lists, reads, creates, updates, applies, deletes and previews meeting overlay themes and nothing else. It has no calendar, meeting, contact, scene, asset or board tool, reads no meeting library and makes no network call. Theme library sync stays off by default and this connector ships no sync service or transport.

A user meets it indirectly through the themes it changes: the connector edits the same theme library and selection the Appearance page reads. No app screen or visible control changes.

---

## 2. HOW IT WORKS

`ConnectorServer` is the stdio JSON-RPC server. It answers `initialize` with the protocol versions `2025-11-25`, `2025-06-18`, `2025-03-26` and `2024-11-05`, falling back to `2025-06-18`, reports the `tools` capability with `listChanged` false, the server name `skilled-transcriber`, the title `Skilled Transcriber` and short instructions. It answers `ping` with an empty result, `tools/list` with the eight theme tools, and `tools/call` through `ConnectorTools`. Notifications get no reply. An unknown method returns the JSON-RPC error `-32601`. A malformed line returns the parse error `-32700` and keeps the stream open. `ConnectorCommand` registers the `connector` subcommand with an optional `--defaults-suite` option, and the `spec` payload lists it.

`ConnectorTools` defines the eight theme tools on Veil's theme tool shape: `get_theme_format`, `list_themes`, `get_theme`, `create_theme`, `update_theme`, `apply_theme`, `delete_theme` and `preview_theme`. Each has an object input schema with its required properties. `get_theme_format` names every style setting with its meaning, allowed values or range, and `list_themes` reports the built-in and user themes, the selected theme and the sync state. Missing required arguments, a bad style value, an unknown theme id, an unknown tool and a scope other than `default` are refused with a plain reason.

`ConnectorThemeStore` reads and writes the overlay theme engine from phase 099 through the app's preferences suite `com.skilled.transcriber`. `create_theme` sanitises the style and refuses a light theme with the dark-only reason, `update_theme` changes only a user theme and copies a built-in theme into the `mine` tier before changing the copy, naming the copy in the reply, `delete_theme` removes only a user theme and returns selection to Midnight, and `apply_theme` sets the default selected theme. Calendar and time-of-day rules are refused because the connector has no calendar access. `ThemeLibrarySync` reads the `connectorThemeLibrarySync` flag, which defaults off. With the flag off the sync step returns `off`, and the default store has no transport, so no network call is made and the state is `notConfigured` if the flag is turned on.

`OverlayThemePreview` renders the preview PNG for `preview_theme`, `create_theme` and `update_theme`. It draws the real overlay artwork and composition for the theme with an invented sample meeting titled `Sample meeting`, invented attendee names and a fixed moment, so the preview repeats the same picture and never reads the calendar, the clock or any meeting. The preview returns text that names the sample data plus a 640 by 400 PNG image in the MCP content list.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/transcriber-cli/connector/server.swift` | Handler | line 13: ConnectorServer answers JSON-RPC over stdio, line 107: ConnectorCommand registers `transcriber-cli connector` |
| `native/sources/transcriber-cli/connector/tools.swift` | Handler | line 13: ConnectorTools defines the eight theme tools, line 38: toolDefinitions holds their schemas, line 106: call dispatches a tools call, line 195: themeFormat names every setting and allowed value |
| `native/sources/transcriber-cli/connector/theme-store.swift` | Shared | line 65: ConnectorThemeStore reads and writes the overlay theme library, line 28: ThemeLibrarySync keeps sync off by default |
| `native/sources/native-app/overlay-theme-preview.swift` | Shared | line 12: OverlayThemePreview renders a sample-data preview, line 13: sampleTitle names the invented sample meeting, line 39: png renders the PNG |
| `native/sources/native-app/overlay-theme.swift` | Shared | line 653: OverlayThemeCatalog exposes the theme library and selection to the CLI target |
| `native/sources/transcriber-cli/cli.swift` | Handler | line 409: TranscriberCLI registers ConnectorCommand in its subcommand list and spec payload |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/connector-protocol-tests.swift` | Automated test | Checks initialize, ping, notifications, tools list schemas, tools call dispatch, errors, line framing, command registration and the built binary over stdio |
| `native/tests/transcriber-tests/connector-tool-tests.swift` | Automated test | Checks create, update, built-in copy, delete, apply, refusals, sample-data previews, the source guard, the sync-off no-network proof and the format guide |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/connector.md`
- Origin: fork-added (veil-connector)

Related references:
- [Theme and appearance](theme.md) - The overlay theme engine and Appearance page the connector edits
- [Show the command spec](../command-line/spec.md) - Lists `transcriber-cli connector` in the command spec
