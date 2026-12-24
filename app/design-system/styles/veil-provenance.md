---
title: "Veil port provenance and licence"
description: "The licence basis for ported Veil code: the read-only Veil source path, the owner's permission of 2026-12-17, the missing LICENSE file, the operator decisions that bound the port, the one-line provenance notice every ported file carries and the registry of ported files."
trigger_phrases:
  - "veil port provenance"
  - "veil licence record"
  - "ported file provenance line"
  - "veil port licence"
importance_tier: important
contextType: reference
version: 1.0.0.0
---

# Veil port provenance and licence

Every file that ports or adapts Veil code reads this record first. It fixes the licence basis, the operator decisions that bound the port, and the one comment line every ported file carries. `VeilProvenanceTests` reads the registry below and fails the gate when a registered ported file lacks a valid line.

---

## 1. SOURCE AND LICENCE BASIS

- **Veil source**: `specs/system/context/repositories/veil-main` in the operator's Skilled workspace, outside this clone and read-only. The code sits under `Sources/Veil` (123 Swift files, 41,742 lines on 2026-12-18) and its bundled fonts under `Resources/Fonts`. Never write to that tree.
- **Owner permission**: the operator records on 2026-12-17 that the Veil owner gave full permission to port Veil into Skilled Transcriber (`specs/system/010-app-fork-improvements/086-veil-feature-port/spec.md:40`).
- **No LICENSE file**: the Veil root holds no `LICENSE` file (verified by listing the tree root on 2026-12-18). Its six bundled font families (Fraunces, Instrument Serif, JetBrains Mono, Outfit, Space Grotesk and VT323) carry their own OFL texts under `Resources/Fonts/OFL-*.txt`.
- **Written yes and publication**: on 2026-12-15 the owner agreed in writing that the code becomes part of this app. On 2026-12-23 the operator reported that the owner is okay with it and ended the hold on pushes. Ported code may be published in this repository under Apache-2.0 like the rest. Every file in the registry keeps its source line, and `NOTICE` names Veil.

---

## 2. OPERATOR DECISIONS FOR THE PORT (2026-12-18)

These decisions stand for phases 098 to 106 unless the operator amends them.

- Cross-app panel (phase 104): dropped per the 086 research recommendation. The meeting overlay stayed inside the app window as settled in packet 064, until the operator asked on 2026-12-21 for a panel of our own over the whole display.
- Fonts: bundle only the faces a ported theme uses, with their OFL texts.
- MCP connector: local only, themes only, no calendar or meeting access and no cloud sync.
- Widgets: in-app widgets only, no WidgetKit target.
- Sparkle feed stays disabled. Light themes stay out, because the app is dark only.
- No telemetry and no network call to `getveil.online` or any Veil service. Meeting content stays on this Mac.
- Credentials an operator must hold (a Microsoft Graph client id, a Spotify app registration) are read from settings with an empty default. A feature without one shows a clear "not configured" state and its tests use fixtures. Never invent or commit a client id or key.

---

## 3. PER-FILE PROVENANCE LINE

Every file ported or adapted from Veil carries one comment line directly below its SPDX line, in exactly this form:

```text
// Veil source: Sources/Veil/<Path>.swift lines <start>-<end>
```

- `<Path>` is the Veil source path relative to the Veil repository root, using `/` separators and ending in `.swift`.
- `<start>` and `<end>` are the 1-based inclusive line range in that Veil file the ported code comes from, with `<end>` at least `<start>` and both at least 1.
- The line is standalone, never trailing code, and a ported file carries exactly one. It names the primary Veil source. A file that draws on a second Veil file names the others in its doc comment.
- A ported file keeps the standard three-line module header (`// MODULE: <Name>`) and its `// SPDX-License-Identifier: Apache-2.0` line, with the provenance line directly below the SPDX line.

The regex the grep test enforces is:

```text
^// Veil source: Sources/Veil/[A-Za-z0-9_./-]+\.swift lines [1-9][0-9]*-[1-9][0-9]*$
```

---

## 4. PORTED FILE REGISTRY

A phase that adds a ported file adds one row here, with the path relative to the repository root and the Veil source the file's provenance line names. `VeilProvenanceTests` checks every row: the file exists and its single provenance line matches the row and the convention above.

<!-- veil-files:start -->
| Ported file | Veil source |
| --- | --- |
| `app/native/sources/native-app/calendar-client.swift` | `Sources/Veil/CalendarClient.swift lines 24-303` |
| `app/native/sources/native-app/calendar-event-editing.swift` | `Sources/Veil/EventEditing.swift lines 14-474` |
| `app/native/sources/native-app/google-calendar-client.swift` | `Sources/Veil/CalendarClient.swift lines 135-235` |
| `app/native/sources/native-app/microsoft-calendar-auth.swift` | `Sources/Veil/MicrosoftAuth.swift lines 8-131` |
| `app/native/sources/native-app/microsoft-calendar-client.swift` | `Sources/Veil/GraphCalendarClient.swift lines 6-347` |
| `app/native/sources/native-app/overlay-theme.swift` | `Sources/Veil/Theme.swift lines 4-243` |
| `app/native/sources/native-app/overlay-theme-codec.swift` | `Sources/Veil/ThemeSharing.swift lines 8-363` |
| `app/native/sources/native-app/appearance-view.swift` | `Sources/Veil/AppearanceView.swift lines 24-661` |
| `app/native/sources/native-app/overlay-artwork/animated-backgrounds.swift` | `Sources/Veil/AnimatedBackgrounds.swift lines 4-574` |
| `app/native/sources/native-app/overlay-artwork/shader-background.swift` | `Sources/Veil/ShaderBackground.swift lines 8-1059` |
| `app/native/sources/native-app/overlay-artwork/compositions.swift` | `Sources/Veil/Compositions/CardParts.swift lines 3-235` |
| `app/native/sources/native-app/overlay-artwork/urgency-motion.swift` | `Sources/Veil/Urgency.swift lines 6-249` |
| `app/native/sources/native-app/widgets/widget-data.swift` | `Sources/Veil/Widgets.swift lines 8-315` |
| `app/native/sources/native-app/widgets/my-widgets.swift` | `Sources/Veil/MyWidgets.swift lines 5-166` |
| `app/native/sources/native-app/widgets/widget-kinds.swift` | `Sources/Veil/WidgetKinds.swift lines 7-741` |
| `app/native/sources/native-app/widgets/widget-editor.swift` | `Sources/Veil/HomeWidgetEditor.swift lines 15-371` |
| `app/native/sources/native-app/chime-synth.swift` | `Sources/Veil/Sounds.swift lines 242-376` |
| `app/native/sources/native-app/overlay-sounds.swift` | `Sources/Veil/Sounds.swift lines 6-124` |
| `app/native/sources/native-app/music-control.swift` | `Sources/Veil/Sounds.swift lines 127-239` |
| `app/native/sources/native-app/overlay-theme-preview.swift` | `Sources/Veil/ThemePreviewRenderer.swift lines 5-36` |
| `app/native/sources/transcriber-cli/connector/server.swift` | `Sources/Veil/VeilConnector.swift lines 5-102` |
| `app/native/sources/transcriber-cli/connector/tools.swift` | `Sources/Veil/VeilConnector.swift lines 106-224` |
| `app/native/sources/transcriber-cli/connector/theme-store.swift` | `Sources/Veil/VeilConnector.swift lines 228-465` |
| `app/native/sources/native-app/bluetooth-audio.swift` | `Sources/Veil/BluetoothAudio.swift lines 16-492` |
| `app/native/sources/native-app/widgets/bluetooth-audio-widget.swift` | `Sources/Veil/BluetoothAudio.swift lines 494-602` |
<!-- veil-files:end -->

---

## 5. CHECKED BY

- `app/native/tests/transcriber-tests/veil-provenance-tests.swift` (`VeilProvenanceTests`), registered in `scripts/gate-config.sh` `GATE_TEST_FILTERS`.
- `app/native/tests/transcriber-tests/design-token-role-tests.swift` (`DesignTokenRoleTests`), which resolves the Veil token rows in `styles/mapping.md`.
- `app/native/tests/transcriber-tests/overlay-theme-conformance-tests.swift` (`OverlayThemeConformanceTests`), which resolves the theme role table in `styles/mapping.md` and checks the bundled fonts sit beside their OFL texts.
- `app/native/tests/transcriber-tests/overlay-theme-codec-tests.swift` (`OverlayThemeCodecTests`), registered in `scripts/gate-config.sh` `GATE_TEST_FILTERS`.
- `app/native/tests/transcriber-tests/overlay-artwork-tests.swift` (`OverlayArtworkTests`), which renders every background and composition at the fixed snapshot sizes and checks the shader compile, fallback, quality tiers and Reduce Motion.
- `app/native/tests/transcriber-tests/widget-data-tests.swift` (`WidgetDataTests`), registered in `scripts/gate-config.sh` `GATE_TEST_FILTERS`, which checks the sample and live feed and the placement store across window sizes.
- `app/native/tests/transcriber-tests/widget-layout-tests.swift` (`WidgetLayoutTests`), registered in `scripts/gate-config.sh` `GATE_TEST_FILTERS`, which renders every widget kind with sample and live data and checks the gallery, inspector, resize and persistence.
- `app/native/tests/transcriber-tests/overlay-sounds-tests.swift` (`OverlaySoundsTests`), registered in `scripts/gate-config.sh` `GATE_TEST_FILTERS`, which checks every chime preset renders audio, the sound choices and custom file persist and play, the theme sound lookup and the overlay music pause flag.
- `app/native/tests/transcriber-tests/music-control-tests.swift` (`MusicControlTests`), registered in `scripts/gate-config.sh` `GATE_TEST_FILTERS`, which checks Spotify and Music now-playing through the controller seam, the pause and resume state machine, the rendered now-playing states and the widget hooks.
- `app/native/tests/transcriber-tests/connector-protocol-tests.swift` (`ConnectorProtocolTests`), registered in `scripts/gate-config.sh` `GATE_TEST_FILTERS`, which checks the stdio JSON-RPC server's initialize, ping, notifications, tools list, tools call, errors, line framing, command registration and built binary.
- `app/native/tests/transcriber-tests/connector-tool-tests.swift` (`ConnectorToolTests`), registered in `scripts/gate-config.sh` `GATE_TEST_FILTERS`, which checks the theme tool schemas and refusals, built-in copy, apply and delete rules, sample-data previews, the source guard, the sync-off no-network proof and the format guide.
- `app/native/tests/transcriber-tests/bluetooth-audio-tests.swift` (`BluetoothAudioTests`), registered in `scripts/gate-config.sh` `GATE_TEST_FILTERS`, which checks the paired device list order and state, reads only while a live widget watches, the click to connect and switch output through a fake source, permission asked only from Allow, the denied state and the Bluetooth widget renders.
