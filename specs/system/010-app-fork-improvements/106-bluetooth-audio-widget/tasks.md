---
title: "Tasks: Phase 106: bluetooth-audio-widget"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "bluetooth audio widget tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 106: bluetooth-audio-widget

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

- [x] T001 Confirm every path and line named in `spec.md` and `R` with `rg` before editing (`S/`, `T/`). Verify: each cited file and line resolves in this tree and in the Veil tree. Verified `BluetoothAudio.swift:16-284` (BluetoothAudio), `:286-317` (BluetoothConnector), `:319-470` (NearbyBluetooth, not ported), `:472-492` (BluetoothAsker), `:494-602` (BluetoothWidgetView) and `:604-676` (NearbyDevicesList, not ported), plus `:642-644` for the Settings link. Parsed the Veil file before editing. `R` Q5 row 10 names this phase.
- [x] T002 Confirm the widget host from 101 exists. Verify: `ls` of `S/widgets/` prints the widget system files. `widget-data.swift`, `my-widgets.swift`, `widget-kinds.swift` and `widget-editor.swift` exist. `WidgetView` sits at `widget-kinds.swift:402`, `WidgetSpot.Kind` at `my-widgets.swift:100` and `WidgetEditSession` at `widget-editor.swift:39`. The gallery disabled every kind without looks, so the port enables them with `.disabled(isFull)`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Add the device source at `S/bluetooth-audio.swift` behind a fake source seam with tests at `T/bluetooth-audio-tests.swift`. Verify: `swift test --filter BluetoothAudioTests` passes for paired, connected and output state. `BluetoothAudio` at `bluetooth-audio.swift:63` reads through `BluetoothAudioSourceing` at line 37 and `SystemBluetoothAudioSource` at line 253, sorts AirPods first then connected then name, refreshes only while watching and switches through the seam. `BluetoothAudioTests.deviceListAndState` and `readsRunOnlyWhileWatching` pass for the sorted list, connected and output state, symbols, no read before a watcher, no timer after stop and no read for unknown or denied access.
- [x] T004 Add the widget at `S/widgets/bluetooth-audio-widget.swift` with render tests. Verify: the widget renders device rows with the fake source. `BluetoothAudioWidgetView` at `bluetooth-audio-widget.swift:32` joins `WidgetSpot.Kind` as `.bluetooth`, renders the paired rows with connected and output state on the design tokens, and `BluetoothAudioTests.widgetRenders` prints 5 `BLUETOOTH-RENDER` lines for the sample, unknown, denied, allowed and resized states. `BluetoothAudioTests.widgetKindRegistered` proves the kind joins the gallery session and placement store.
- [x] T005 Add click to switch with switch tests. Verify: the fake source sees the switch request. `BluetoothAudio.switchTo` connects a disconnected device through the seam and then calls `setOutput`. `BluetoothAudioTests.switchFlow` proves the fake source sees the output and connect requests, the busy switching state, the connected-but-sound-did-not-switch problem, the could-not-connect problem and disconnect.
- [x] T006 Add permission on Allow only with denied-state tests. Verify: no prompt at launch and the denied state renders. `BluetoothAudio.requestAccess` calls the asker factory only when access is unknown and the widget's Allow Bluetooth button is pressed. `BluetoothAudioTests.permissionAskedOnlyOnAllow` proves constructing and rendering ask nothing, one Allow press asks once, a second press while pending is refused, denied shows Open Settings, and `BluetoothAudioTests.widgetRenders` renders the unknown and denied states.
- [x] T007 Register the new suite in TEST_FILTERS in `scripts/fork.sh` per D3. Verify: `rg` prints the suite name inside the filter list. `BluetoothAudioTests` sits in `scripts/fork.sh` `TEST_FILTERS` after `MusicControlTests`.
- [x] T008 Run the final integration pass over phases 097 to 105. Verify: every port packet validates and the findings are recorded in `implementation-summary.md`. Every packet 097 to 105 validates `--strict` with `RESULT: PASSED`, the 097 to 103 done-checks print `RESULT: PASS`, the provenance registry reads 32 registered and 32 marked, all four checkers hold their baselines, and the integration findings and the gallery fix are recorded in `implementation-summary.md`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T009 Run the focused suites, then the full gate twice at normal priority over the integrated tree. Verify: both logs end `gate exit=0`. `scratch/focused.log` at head `2b68a896` shows 57 tests in 9 suites passed with `gate exit=0`. Gate run 1 and gate run 2 results are recorded in `implementation-summary.md` and both logs end `gate exit=0` with equal counts.
- [x] T010 Run `bash scripts/fork.sh build`. Verify: the last line reads `ok`. `scratch/build.log` starts `head=2b68a896004b7d222171a7070ac0142416eb0cc2`, passes the README image check (`readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, `RESULT: PASS`), reaches the signed staging `ok` line covering signature, `com.skilled.transcriber`, no update feed, LocalVQE, fork settings, fork markers and Shortcuts metadata, and the command exited 0.
- [x] T011 Re-take the Bluetooth widget renders. Verify: the render log names the widget rows. `scratch/render.log` reports `SCREENSHOT-RENDER wrote 4 pictures`: the three widget editor shots were re-taken with the Bluetooth audio kind and `57d-widgets-bluetooth` was added, all stable. `check_set.py` prints `pngs=263 linked=263 missing_links=0 unlinked=0`, `contact_sheet_images=263 contact_sheet_missing=0`, `blank=0` and `RESULT: PASS`. The test logs also carry 5 `BLUETOOTH-RENDER` lines and the `bluetooth` `WIDGET-RENDER` rows.
- [ ] T012 Run the runtime check on real hardware with the operator. Verify: the operator ticks the row in `scratch/manual.md`. Left open for the operator.
- [x] T013 Record the result in `implementation-summary.md` and run `validate.sh --strict` on this packet. Verify: it prints `RESULT: PASSED`. The validator output is recorded in `implementation-summary.md`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All build tasks marked `[x]`, with T012 open for the operator runtime check
- [x] No `[B]` blocked tasks remaining
- [x] Manual verification deferred to the operator, recorded in `implementation-summary.md`
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Research**: See `R`, the 086 Veil port research this phase plans
<!-- /ANCHOR:cross-refs -->

---
