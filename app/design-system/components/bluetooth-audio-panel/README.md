#### Bluetooth audio panel

The live device panel of the Bluetooth audio widget, where only an explicit device button changes where the sound goes. Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI's Tables with row actions and React Aria's GridList.

**Anatomy.** A header with the headphones glyph, the Bluetooth audio title in `headline` and a quiet Refresh, a `surfaceBorder` hairline, then the body. A device row holds the device glyph in `textSecondary`, the name in `calloutSemibold` over its status in `caption` `textSecondary`, and the trailing action. The failed operation's warning notice with Try again sits under the rows. The footnote These controls change sound output on this Mac. sits under the card where there is room.

**Variants and sizes.** The body is `loading`, `empty` or `devices`. A row's action is `output`, a `successText` check with Output, or the regular secondary buttons Use as output, Connect and Cancel. The full panel is as high while loading or empty as with three devices. A widget tile lists as many whole rows as it fits, writes Use where it is under 260 points wide, and says loading and empty in one short message. A tile under 220 points wide stacks each row: the name on its own line, then the status with the button, and the current output as the check alone, with Output in its help and Current output for VoiceOver. Where a tile leaves devices out, the count line under the rows is a button that opens Bluetooth settings and names the output when its row is one of those left out.

**States.** Loading shows Looking for devices… over three `surfacePrimary` placeholder bars. Connecting swaps the pending row's button for Cancel and its status for Connecting…, or Switching… when the pending device is already connected, without moving the output check. Error keeps the last output and puts the reason with Try again beside the failed row. Empty explains pairing and offers Open Bluetooth settings.

**Keyboard and accessibility.** Tab follows device order and each button names its device in its help. After Try again from the keyboard the focus goes to the failed device's own button, stays with that row while it connects and lands on the next device with a button when the row has none. A pointer press moves no focus, and once the person moves on to another control, inside or outside the panel, a settling operation leaves the keyboard there. VoiceOver reads each row as its name and status, then its action. The output state is read as Current output, so the check never carries meaning by colour alone.

**Usage.** Use `TranscriberBluetoothAudioPanel` for any list that routes Mac audio. Never route audio from a row click or from the layout editor. Swift: `TranscriberBluetoothAudioPanel(rows:hasRead:pendingID:problem:problemID:rowLimit:showsFootnote:reservesHeight:showsHeader:shortActions:stacked:onRefresh:onUse:onConnect:onCancel:onRetry:onOpenSettings:)` in `design-system/organisms/bluetooth-audio-panel.swift`. Model: `TranscriberBluetoothAudioLogic` and `TranscriberBluetoothAudioMetrics`.

---

## Gallery

![Bluetooth audio panel gallery](../../../assets/screenshots/components/dark/bluetooth-audio-panel.png)

## Source

- [`bluetooth-audio-panel.swift`](../../../native/sources/native-app/design-system/organisms/bluetooth-audio-panel.swift)
