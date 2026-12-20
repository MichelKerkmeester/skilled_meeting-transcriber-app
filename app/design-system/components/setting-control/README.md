#### Setting control

The rendered control for one persistent setting definition. Tier 1, a single component. Follows the app's canonical setting definition contract.

**Anatomy.** Reads one `MuesliSetting` definition by id and draws its control: a switch, a pop-up button, a language menu, a text menu, presets or an add action. Slots in drawing order: the `control`, the `label reason` line shown in the label column when the setting cannot apply, the `inline recovery action` such as Review access that opens the missing permission beside the reason, the unavailable reason under a blocked switch, and the `error` line shown when a save fails. `SettingsRow` places the label reason and recovery action in its label column from `MuesliSettingAvailability`. `AvailabilitySlots` and `InlineRecoveryAction` draw the same slots for settings rows, search hits and shortcut rows. A definition whose presentation is `.languageMenu` uses the shared pop-up language contract.

**Variants and sizes.** No visual variant axis. The definition decides the control kind, options and availability. A language definition opens its shared language menu on the checked value, fits whole rows, reports scrolling and traps focus until a choice or Escape. One row width from the settings layout.

**States.** Rest, focused, disabled, unavailable and error. Hover belongs to the control. An unavailable definition shows its label reason and disables the control, and a blocked permission offers its inline Review access recovery action in the same row. A save error shows below the control.

**Keyboard and accessibility.** The contained control keeps its keyboard and VoiceOver contract. A switch toggles with Space, a pop-up or language menu opens with Space, Return or Down, and a language menu keeps arrows, Return and Escape inside its open panel. The row label names the setting, the value is read with the control, and the label reason and recovery action stay beside the label in reading order. Voice-eligible definitions are announced through the settings catalog.

**Usage.**

- Use it in Settings, settings search, Models and Shortcuts rows for every persistent setting.
- Use `SettingsRow` for the label and layout around it, passing `MuesliSettingControl.availability(forSettingID:definitions:config:)` as its `availability` when the reason belongs in the label column.
- Pass `showsUnavailableReason: false` when the row draws the same availability slots itself so they are never read twice.
- Declare the setting once in `muesli-settings-definitions.swift` and mark a language definition with `presentation: .languageMenu`.

Swift: `MuesliSettingControl(controller:id:allowedChoiceIDs:onShortcutCapture:showsUnavailableReason:)` in `muesli-setting-control.swift`.

---

## Gallery

![Setting control gallery](../../../assets/screenshots/components/dark/setting-control.png)

## Source

- [`muesli-setting-control.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-setting-control.swift)
