#### Setting control

The rendered control for one persistent setting definition. Tier 1, a single component. Follows the app's canonical setting definition contract.

**Anatomy.** Reads one `MuesliSetting` definition by id and draws its control: a switch, a menu, a text menu, presets or an add action. Slots include the control, an unavailable reason and an error message under it.

**Variants and sizes.** No variant axis. The definition decides the control kind, options and availability. One row width from the settings layout.

**States.** Rest, focused, disabled and unavailable. Hover belongs to the control. An unavailable definition shows its reason and disables the control. A save error shows below the control.

**Keyboard and accessibility.** The contained native control keeps its keyboard and VoiceOver contract. The row label names the setting, the value is read with the control and the unavailable reason is read after it. Voice-eligible definitions are announced through the settings catalog.

**Usage.**

- Use it in Settings and Models rows for every persistent setting.
- Use `SettingsRow` for the label and layout around it.
- Declare the setting once in `muesli-settings-definitions.swift`.

Swift: `MuesliSettingControl(controller:id:)` in `muesli-setting-control.swift`.

---

## Gallery

![Setting control gallery](../../../assets/screenshots/components/dark/setting-control.png)

## Source

- [`muesli-setting-control.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-setting-control.swift)
