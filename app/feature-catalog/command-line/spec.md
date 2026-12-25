---
title: "Show the command spec"
description: "The spec command prints every transcriber-cli command with its usage line, summary and examples as JSON."
trigger_phrases:
  - "show the command spec"
  - "transcriber-cli spec"
  - "list transcriber-cli commands"
  - "command spec json"
version: 1.0.0.0
---

# Show the command spec (transcriber-cli spec)

## 1. OVERVIEW

The spec command prints every transcriber-cli command with its usage line, summary and examples as JSON.

A caller reads it before running a command. The CLI also points at it in the fix text of a usage error.

---

## 2. HOW IT WORKS

`transcriber-cli spec` builds a `CLIContext` from the global options and prints one JSON success envelope through `emitSuccess`. The payload is a `CommandSpecPayload`, which holds `schemaVersion` and a `commands` list. Each `SpecCommand` entry carries `name`, `usage`, `summary` and `examples`.

The entries come from `TranscriberCLI.specPayload()`. In this fork the list also holds `meetings search`. Running `transcriber-cli` with no subcommand reaches `TranscriberCLI.run()` and prints the same payload under the command name `transcriber-cli`.

When a caller passes an argument that the parser rejects, `TranscriberCLI.exit(withError:)` prints a failure envelope whose `fix` field tells the caller to run `transcriber-cli spec`. A rejection under `speakers`, `dictionary` or `folders` prints an `invalid_input` envelope with exit 4 and the fix "Run `transcriber-cli spec` for valid usage.", while every other parser rejection keeps that spec fix under the parser's own usage exit.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/transcriber-cli/cli.swift` | Handler | line 396: SpecCommand declares the `spec` command and emits the payload |
| `native/sources/transcriber-cli/cli.swift` | Shared | line 395: CommandSpecPayload shapes the payload and its per-command entries |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/cli-tests.swift` | Automated test | `specPayloadIncludesCommands` checks that the payload names the command set and advertises every transcribe model |
| `native/tests/transcriber-tests/history-skill-tests.swift` | Automated test | `registryAndCLIDiscoveryAgree` checks that the payload lists the skills and history commands |

---

## 4. SOURCE METADATA

- Group: Command line
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `command-line/spec.md`
- Origin: fork-changed (global-search-terms-and-cli-search)

Related references:
- [info.md](info.md) - Reports the paths a command resolves
- [meetings-search.md](meetings-search.md) - Searches stored meetings by word
