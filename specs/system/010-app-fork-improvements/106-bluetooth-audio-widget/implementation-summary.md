---
title: "Implementation Summary"
description: "Phase 106 bluetooth-audio-widget closed on 2026-12-20 in the veil lane: Veil's Bluetooth audio device source behind a hardware and permission seam, the eighth widget kind listing paired headphones and speakers with connected and output state, click to connect and switch output, permission asked only from Allow, the widget editor renders re-taken with a new Bluetooth audio board shot, and the final integration pass over phases 097 to 105. Focused suites passed, both full gates passed, fork.sh build printed ok, and validate.sh --strict printed RESULT: PASSED. Not pushed and not installed. The written licence grant from the Veil owner before any push, the real-hardware Bluetooth check and manual checks in the running app stay operator items."
trigger_phrases:
  - "bluetooth audio widget implementation summary"
  - "phase 106 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/106-bluetooth-audio-widget"
    last_updated_at: "2026-12-20T12:30:00Z"
    last_updated_by: "veil-lane"
    recent_action: "Closed the Veil Bluetooth audio widget packet in the veil lane"
    next_safe_action: "Operator holds the licence grant, real-hardware check and manual app checks"
    blockers:
      - "Written licence grant from the Veil owner before any push"
      - "Operator runs the real-hardware Bluetooth pairing, switch and deny check"
      - "Operator updates manual checks in the running app"
    key_files:
      - "app/native/sources/native-app/bluetooth-audio.swift"
      - "app/native/sources/native-app/widgets/bluetooth-audio-widget.swift"
      - "app/native/tests/transcriber-tests/bluetooth-audio-tests.swift"
      - "app/design-system/styles/veil-provenance.md"
      - "app/feature-catalog/app-shell/widgets.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "veil-106-2026-12-20"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "The Bluetooth audio widget is user-added only and does not join a default board"
      - "Bluetooth permission is asked only from the Allow Bluetooth press, never at launch, and the denied state opens the Bluetooth pane in System Settings"
      - "Nearby pairing search and its popover are not ported, because the packet scopes paired devices and forbids always-on scanning, so devices pair in System Settings"
      - "The provenance range for the device source is lines 16-492, wider than the packet hint 16-474, because the ported permission asker body runs through line 492"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 106-bluetooth-audio-widget |
| **Status** | Done: closed on 2026-12-20 in the veil lane, the written licence grant from the Veil owner before any push, the real-hardware Bluetooth runtime check and manual checks in the running app deferred to the operator |
| **Completed** | 2026-12-20 |
| **Level** | 1 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

The tenth Veil port phase ports Veil's Bluetooth audio widget and runs the final integration pass over the port phases. The device source, permission asker and widget follow Veil's BluetoothAudio flows while every row, button and icon draws on our design system roles and shared controls. The packet's files-to-change list is implemented: two new source files, one new test suite, the widget kind registration and the final integration pass. The port also adds the kind to `my-widgets.swift`, `widget-kinds.swift` and `widget-editor.swift`, adds the Bluetooth usage description to the app plist, fixes the gallery enable rule for kinds without looks, registers the provenance rows and updates the catalog, playbook, changelog and screenshot records, all recorded in `spec.md` section 3.

### Bluetooth audio source and seams

`app/native/sources/native-app/bluetooth-audio.swift` is new with the provenance line `// Veil source: Sources/Veil/BluetoothAudio.swift lines 16-492`. Its doc comment names the connector at lines 286-317 and the permission asker at lines 472-492. `BluetoothAudio` holds `Device` with its AirPods, Beats, speaker and headphones symbol mapping, `Access` with unknown, allowed and denied, the three sample devices, watchers, the read timer, `switching` and `problem`. `BluetoothAudioSourceing` is the hardware seam and `SystemBluetoothAudioSource` implements it over IOBluetooth paired audio devices, CoreBluetooth authorization and CoreAudio default output switching with a bounded output wait. `BluetoothPermissionAsking` keeps an asker alive and `BluetoothAsker` creates the `CBCentralManager` that shows the prompt only when the operator presses Allow, never at launch, through an injected asker factory. `sorted(_:)` puts AirPods first, then connected devices, then by name. Reads run on a utility queue only while a live widget is watching: `start()` increments the watcher count, `stop()` invalidates the timer at zero, and `refresh()` guards on allowed access, no read in flight and a positive watcher count. `switchTo(_:)` connects a disconnected device through the seam and then calls `setOutput`, reporting the connect and sound problems. `REQ-001`, `REQ-002` and `REQ-003` are met.

### Bluetooth audio widget and kind registration

`app/native/sources/native-app/widgets/bluetooth-audio-widget.swift` is new with the provenance line `// Veil source: Sources/Veil/BluetoothAudio.swift lines 494-602` and its doc comment names the Settings link at lines 642-644. `BluetoothAudioWidgetView` draws the Sound output header, the paired device rows with the output icon and checkmark, the connected, output, connecting, switching and problem details, the Allow Bluetooth button when access is unknown, and the Bluetooth is off message with Open Settings when denied. Previews, tests and renders show the invented sample devices. `my-widgets.swift` adds `.bluetooth` to `WidgetSpot.Kind` with the Bluetooth audio label, headphones symbol, blurb, Day and media group and size limits from 200 by 110 to 700 by 900. `widget-kinds.swift` adds the natural size of 280 by 170, top alignment, the kind body and the live `start()` and `stop()` calls in appeared and disappeared. `widget-editor.swift` adds the inspector case and changes the gallery disabled rule to `isFull` so every kind, including kinds without looks, can be added. `app/scripts/build_native_app.sh` adds `NSBluetoothAlwaysUsageDescription` to the staged app Info.plist. `REQ-001`, `REQ-002` and `REQ-003` are met.

### Tests, provenance, renders and docs

- `app/native/tests/transcriber-tests/bluetooth-audio-tests.swift` is new with `BluetoothAudioTests` (6 tests) and the `FakeBluetoothAudioSource`, `FakeBluetoothAsker` and `FakeAskerFactory` fixtures. Its tests cover the device order and state, reads only while watching and only when allowed, the connect and output switch flow with its problems and disconnect, permission asked only from Allow with the denied settings path, five `BLUETOOTH-RENDER` lines for the sample, unknown, denied, allowed and resized widget states, and the Bluetooth kind in the widget system, gallery session and placement store.
- `scripts/fork.sh` registers `BluetoothAudioTests` in `TEST_FILTERS` after `MusicControlTests`. `widget-layout-tests.swift` injects the fake Bluetooth source so the live kind render never touches hardware. `screenshot-reference-render-tests.swift` names the Bluetooth audio kind in the widget editor state and adds the `57d-widgets-bluetooth` shot with the kinds parameter.
- `app/design-system/styles/veil-provenance.md` registers both new ported files and lists `BluetoothAudioTests` under section 5.
- `app/feature-catalog/app-shell/widgets.md` now describes the eight kinds including Bluetooth audio, the source seam, the Allow permission and denied state, adds two source rows and one test row and refreshes its moved line hints. `app/feature-catalog/feature-catalog.md`, `app/manual-testing-playbook/app-shell/widgets.md`, `app/manual-testing-playbook/manual-testing-playbook.md` and the Widgets and new Bluetooth Audio Widget sections of `app/changelog/v0.1.1.0.md` describe the change. `app/feature-catalog/app-shell/sound-effects.md` refreshes the moved `WidgetEditorModel` line hint at `widget-editor.swift:754`.
- `scratch/render.log` reports `SCREENSHOT-RENDER wrote 4 pictures`: `57-widgets-editor`, `57b-widgets-editor-inspector` and `57c-widgets-editor-home` were re-taken with the Bluetooth audio kind and `57d-widgets-bluetooth` (940x840) was added, all stable. `app/assets/screenshots/screens/index.md` and `contact-sheet.html` list 197 screen states and 263 pictures, the contact sheet's stale screen-state count is corrected, both index Head lines point at the feature commit `2b68a896004b7d222171a7070ac0142416eb0cc2`, and `check_set.py` with plain `python3` prints `pngs=263 linked=263 missing_links=0 unlinked=0`, `contact_sheet_images=263 contact_sheet_missing=0`, `blank=0 floor=20.0 lowest=140.9 (components/dark/sidebar-overlay.png)` and `RESULT: PASS`.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How Was Delivered

By the worker in the veil lane clone on branch `veil`. The feature commit `2b68a896004b7d222171a7070ac0142416eb0cc2` with a body and the `Spec: system/010-app-fork-improvements/106-bluetooth-audio-widget` trailer adds the Bluetooth source and widget files, the kind registration, the plist usage description, the test suite, the provenance rows, the catalog, playbook and changelog updates, the four render pictures and the done-check update. The closing records commit updates the packet docs, both screenshot index Head lines, the parent phase map row, the derived metadata and the implementation records. The parent graph metadata refresh commit re-derives the parent hashes. Nothing was pushed, installed or launched.

The build ran with `TRANSCRIBER_FORK_CACHE=$HOME/Library/Caches/transcriber-fork-v106 bash scripts/fork.sh build`, and `scratch/build.log` starts `head=2b68a896004b7d222171a7070ac0142416eb0cc2`. The focused run and both full gates ran through `~/transcriber-recovery/q061-work/bin/gate.sh` with `TRANSCRIBER_FORK_CACHE=$HOME/Library/Caches/transcriber-fork-v106-gate`. All logs sit under the gitignored `scratch/` folder of this packet.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions and Departures

| Decision | Why |
|----------|-----|
| Add modified files beyond the packet list | The packet listed two new source files and one test file. The widget has to host in the phase 101 system, so `my-widgets.swift`, `widget-kinds.swift` and `widget-editor.swift` gain the kind, the editor case and the gallery enable fix. `app/scripts/build_native_app.sh` needs the Bluetooth usage description for the permission prompt. The provenance, catalog, playbook, changelog and two test files follow the repo docs contract. `spec.md` section 3 records all of them. |
| Cite `lines 16-492` for the device source | The packet hint is `:16-474`, but the ported permission asker body runs through line 492. The provenance line names the range the port actually reads, and the doc comment names the connector and asker ranges separately. |
| Do not port the nearby pairing search | Veil's `NearbyBluetooth` and `NearbyDevicesList` at `BluetoothAudio.swift:319-470` and `:604-676` run an inquiry scan and pair in a popover. The packet scopes paired devices, forbids always-on scanning and the window app keeps popovers for choice lists. Devices pair in System Settings, and the widget raises no popover and runs no scan. |
| Put hardware and permission behind seams | `BluetoothAudioSourceing` and the asker factory let tests exercise the sort, watcher, switch, error and permission flows with fixtures and no Bluetooth hardware or prompt. `SystemBluetoothAudioSource` keeps the IOBluetooth, CoreBluetooth and CoreAudio code off the test path. |
| Ask permission only from Allow and never at launch | `BluetoothAudio.init` only reads `CBManager.authorization`. `requestAccess()` creates the asker only from the Allow Bluetooth button, and the denied state opens the Bluetooth permission pane in System Settings. A live widget whose access is unknown or denied shows that state without reading. |
| Fix the widget gallery enable rule | Phase 101 disabled any gallery kind whose `WidgetEditSession.styles(kind, on:)` list is empty, which disabled reminders, system, weather and the new Bluetooth audio kind. The gallery now disables only at the ten-widget cap, so every kind can be added. The Up next look filtering stays in `starter`. |
| Read only while a live widget watches | `WidgetView.appeared` calls `BluetoothAudio.start()` and `disappeared` calls `stop()`. The timer runs only between the first watcher and the last stop, and `refresh()` also guards on a positive watcher count. |
| Pre-existing catalog anchor drift and changelog shape baseline | The untouched baseline at lane head `350cbca4` is `entries=282 anchors=1140 violations=40` from the rebased anchor re-point in `e1653f51`. This packet adds two source anchors and refreshes the moved `sound-effects.md` anchor, keeping the count at 40. `check_changelog_shape.py` already failed on long prose in `app/changelog/v0.1.1.0.md` at lane head. Both are left for the orchestrator. |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:integration-pass -->
## Final Integration Pass Over Phases 097 to 105

The integration pass read every earlier port packet and its records against this tree.

| Check | Result |
|-------|--------|
| `validate.sh --strict` on 097-veil-port-foundation through 105-veil-port-connector-and-cloud | Every packet prints `Summary: Errors: 0  Warnings: 0` and `RESULT: PASSED`. 106 prints the same. |
| `scripts/done-check.sh` on 097 through 103 | Every built packet prints `RESULT: PASS`, exit 0. 104 and 105 are sibling planned packets in this clone, so their done-checks fail only their planned build legs, while their packet docs validate. |
| Provenance registry | `VeilProvenanceTests` prints `VEIL-PROVENANCE registered=32 marked=32` in the focused run and both gates, covering the two new ported files and `BluetoothAudioTests`. |
| Gate filter list | `TEST_FILTERS` holds every port suite from 097 to 106, ending `WidgetDataTests`, `WidgetLayoutTests`, `BoardStoreTests`, `TaskParserTests`, `NoteMarkdownTests`, `BoardLayoutTests`, `OverlaySoundsTests`, `MusicControlTests` and `BluetoothAudioTests`. |
| Checker baselines | Catalog `entries=282 anchors=1142 violations=40`, playbook `scenarios=282 entries=282 violations=0`, convention `files=1167 skipped=12 violations=0`, README images `readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, `RESULT: PASS`. |
| Integration finding 1 | Phase 101's widget gallery disabled kinds without looks, so reminders, system stats, weather and Bluetooth audio could not be added from the gallery. Fixed in `widget-editor.swift` with `.disabled(isFull)` and recorded in the catalog and playbook. |
| Integration finding 2 | The contact sheet prose still said 193 screen states while the index listed 196. Corrected to 197 alongside the new `57d-widgets-bluetooth` picture. |
| Integration finding 3 | Moving `WidgetEditorModel` by two lines in `widget-editor.swift` shifted the phase 103 `sound-effects.md` anchor. Repointed to line 754 and added the new widget anchors to `widgets.md`. |
| Integration finding 4 | 104 (cross-app panel) and 105 (connector and cloud) are sibling lanes built from `350cbca4` in this run, so this clone carries their planned packet docs and not their code. The orchestrator lands 104, 105 and 106 in order. |
<!-- /ANCHOR:integration-pass -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Focused run (`scratch/focused.log`, head `2b68a896`) | `Test run with 57 tests in 9 suites passed after 10.657 seconds`, `gate exit=0 seconds=40`, covering `BluetoothAudioTests` 6, `WidgetLayoutTests` 9, `WidgetDataTests` 6, `VeilProvenanceTests` 4, `DesignSystemConventionTests`, `UIPolishConventionTests`, `NativeDropdownGuardTests`, `ItemContextMenuConventionTests` and `DesignSystemManifestTests` |
| Full gate run 1 (`scratch/gate1.log`, head `2b68a896`) | `Test run with 3330 tests in 315 suites passed after 60.446 seconds`, `gate exit=0 seconds=70`, zero failures, 5 `BLUETOOTH-RENDER` lines and 53 `WIDGET-RENDER` lines |
| Full gate run 2 (`scratch/gate2.log`, head `2b68a896`) | `Test run with 3330 tests in 315 suites passed after 67.058 seconds`, `gate exit=0 seconds=76`, zero failures, equal count to run 1 and the same 5 `BLUETOOTH-RENDER` lines and 53 `WIDGET-RENDER` lines |
| Test count delta | 6 new tests in 1 new suite over the 3324 tests in 314 suites recorded by the phase 103 summary, with the count at 3330 tests in 315 suites |
| `fork.sh build` (`scratch/build.log`) | Starts `head=2b68a896004b7d222171a7070ac0142416eb0cc2`, passes the README image check (`readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, `RESULT: PASS`), reaches the signed staging `ok` line for signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers and Shortcuts metadata, and the command exited 0 |
| Renders | `scratch/render.log` reports `SCREENSHOT-RENDER wrote 4 pictures` for `57-widgets-editor`, `57b-widgets-editor-inspector`, `57c-widgets-editor-home` and the new `57d-widgets-bluetooth`, all stable |
| Screenshot set check | `python3 ~/transcriber-recovery/land/q094a/tools/check_set.py app/assets/screenshots` printed `pngs=263 linked=263 missing_links=0 unlinked=0`, `contact_sheet_images=263 contact_sheet_missing=0`, `blank=0 floor=20.0 lowest=140.9 (components/dark/sidebar-overlay.png)` and `RESULT: PASS` |
| Feature catalog checker | `entries=282 anchors=1142 violations=40`, the same pre-existing baseline, with two new anchors and one refreshed `sound-effects.md` line hint |
| Playbook checker | `scenarios=282 entries=282 violations=0` |
| Convention checker | `files=1167 skipped=12 violations=0` |
| README images | `readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, `RESULT: PASS` |
| Packet done-check (`scripts/done-check.sh`) | All five legs OK, `RESULT: PASS`, exit 0 |
| `validate.sh --strict` on this packet | `Summary: Errors: 0  Warnings: 0`, `RESULT: PASSED` |
| Checks not run | No app install, no app launch, no VoiceOver or manual running-app check, no real-hardware Bluetooth check and no push |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:evidence -->
## Evidence Paths

- `scratch/focused.log`: the 57-test focused run across the Bluetooth suite, widget suites, provenance and the convention guards, with 5 `BLUETOOTH-RENDER` lines and the `bluetooth` `WIDGET-RENDER` rows
- `scratch/gate1.log`: full gate run 1 at `2b68a896`
- `scratch/gate2.log`: full gate run 2 at `2b68a896`, equal count to run 1
- `scratch/build.log`: `fork.sh build` log with the head line and the signed staging `ok` line
- `scratch/render.log`: the four widget editor renders with the new Bluetooth audio board shot
- `scratch/render-manifest.tsv`: the render harness manifest for those four shots
<!-- /ANCHOR:evidence -->

---

<!-- ANCHOR:limitations -->
## Known Limitations and Operator Items

1. **Written licence grant from the Veil owner before any push**: the Veil source has no `LICENSE` file. The owner permission of 2026-12-17 is recorded in `app/design-system/styles/veil-provenance.md`, but a written licence grant is required before any push of ported code. This is the operator's.
2. **Push go-ahead**: the commits are local on branch `veil`. Nothing was pushed, installed or launched.
3. **Real-hardware Bluetooth runtime check**: pair one set of Bluetooth headphones or a speaker, confirm the widget lists it with connected and output state, click another paired device and confirm the sound switches, and deny the permission once and confirm the Bluetooth is off state with Open Settings. The fixture tests and renders cover the device list, switch and permission flows without hardware, and this row is the operator's.
4. **Manual app check**: in the running app, confirm the Appearance pane's Widgets gallery shows and adds the Bluetooth audio kind, the board card shows the Sound output header and Allow Bluetooth before any prompt appears, the macOS Bluetooth prompt appears only after Allow Bluetooth, the permitted list shows Playing here and Connected states, a click connects and switches the output, the denied state shows Open Settings, and removing the widget or reaching zero watchers stops the reads. Also confirm VoiceOver reads the device rows and permission buttons clearly. The fixture renders cover the screen drawing, not a running-app interaction.
5. **System Settings pairing only**: nearby pairing search and its popover are outside this packet, so new devices pair in System Settings. The plist usage description is added for the prompt, and no Bluetooth access or telemetry leaves this Mac.
6. **Pre-existing catalog anchor drift and changelog shape baseline**: the 40 catalog violations at lane head `350cbca4` come from the rebased anchor re-point in `e1653f51`, outside this packet. `check_changelog_shape.py` already failed on long prose in `app/changelog/v0.1.1.0.md` at lane head. Both are left for the orchestrator.
<!-- /ANCHOR:limitations -->

---
