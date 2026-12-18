# AGENTS.md

This app folder is the source of Skilled Transcriber. The app engineering rules now live in the private local sk-code surface at [`../local-skills/local-skilled-transcriber/SKILL.md`](../local-skills/local-skilled-transcriber/SKILL.md).

## App Rules Pointer

Read the local mode before changing anything under `app/` or `scripts/`. Its reference map:

| Topic | Reference |
| --- | --- |
| Swift, Objective-C, C, shell and Python conventions | [`local-skills/local-skilled-transcriber/references/swift/skilled-transcriber-swift.md`](../local-skills/local-skilled-transcriber/references/swift/skilled-transcriber-swift.md) |
| Design system and tokens | [`local-skills/local-skilled-transcriber/references/swiftui/design-system.md`](../local-skills/local-skilled-transcriber/references/swiftui/design-system.md) |
| Components and native UI | [`local-skills/local-skilled-transcriber/references/swiftui/components.md`](../local-skills/local-skilled-transcriber/references/swiftui/components.md) |
| Settings and Finite Settings | [`local-skills/local-skilled-transcriber/references/swiftui/settings-and-finite.md`](../local-skills/local-skilled-transcriber/references/swiftui/settings-and-finite.md) |
| Testing, gate and screenshots | [`local-skills/local-skilled-transcriber/references/testing/gate.md`](../local-skills/local-skilled-transcriber/references/testing/gate.md) |
| Build, install and land | [`local-skills/local-skilled-transcriber/references/build-and-land.md`](../local-skills/local-skilled-transcriber/references/build-and-land.md) |
| Privacy and public repo boundaries | [`local-skills/local-skilled-transcriber/references/privacy.md`](../local-skills/local-skilled-transcriber/references/privacy.md) |
| Docs alignment | [`local-skills/local-skilled-transcriber/references/docs-alignment.md`](../local-skills/local-skilled-transcriber/references/docs-alignment.md) |
| App internals | [`local-skills/local-skilled-transcriber/references/app-internals.md`](../local-skills/local-skilled-transcriber/references/app-internals.md) |
| Debugging and verification | [`local-skills/local-skilled-transcriber/references/debugging.md`](../local-skills/local-skilled-transcriber/references/debugging.md) and [`verification.md`](../local-skills/local-skilled-transcriber/references/verification.md) |

## App Identity and Pointers

- Skilled Transcriber is a fork of upstream Muesli `v0.8.6`. Upstream is an ideas reference only and is never merged or repinned.
- `app/` is the source of the fork. The fork layer lives in `app/fork/`, and its feature record, marker map and checkers are described in [`fork/README.md`](fork/README.md).
- Architecture and packages: [`ARCHITECTURE.md`](ARCHITECTURE.md).
- Database schema and persistence: [`database-schema.md`](database-schema.md).
- Visual reference: [`design-system/README.md`](design-system/README.md) and [`design-system/styles/mapping.md`](design-system/styles/mapping.md).
- Contributor contract: [`CONTRIBUTING.md`](CONTRIBUTING.md).
- App front page: [`README.md`](README.md).

## Legal Notices

Keep the legal notices byte-identical. They are `LICENSE`, `NOTICE`, the root [`../LICENSE`](../LICENSE), [`../NOTICE`](../NOTICE), [`../THIRD-PARTY-NOTICES`](../THIRD-PARTY-NOTICES) and [`DCO`](DCO). Upstream's MIT terms and the Apache-2.0 notice for the vendored FluidAudio code stay in `app/LICENSE` and `app/NOTICE`.
