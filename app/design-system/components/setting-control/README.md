#### Setting control

The rendered control for one persistent setting definition. Tier 1, a single component. Follows the app's canonical setting definition contract.

**Anatomy.** Reads one `TranscriberSetting` definition by id. It draws a switch when the choices are exactly `on`/`off`. It draws a discrete stepped slider for a nonempty `discreteSlider` definition. Every other definition uses a standard or language pop-up menu. Text-menu and preset definitions use the pop-up branch. There is no separate add-action branch. Slots in drawing order: the `control`, the `label reason` line shown in the label column when the setting cannot apply, the `inline recovery action` such as Review access that opens the missing permission beside the reason, the unavailable reason under a blocked switch. A failed save opens the alert `Setting could not be changed`. `SettingsRow` places the label reason and recovery action in its label column from `TranscriberSettingAvailability`. `AvailabilitySlots` and `InlineRecoveryAction` draw the same slots for settings rows, search hits and shortcut rows. A definition whose presentation is `.languageMenu` uses the shared pop-up language contract. In a settings row the control stands in the middle of label and description, and from three text lines on the first control stands on the first line with anything under it following down. The card of a settings group keeps 3 points above its first row and under its last one, so a control there never stands against its edge.

**Variants and sizes.** No visual variant axis. The definition decides the control kind, options and availability. `allowedChoiceIDs` filters the snapshot's choices before the control branch is chosen. On pop-up selection, an unavailable choice with a fix runs that fix first. Otherwise, when `shortcutCapturePreparation` returns a `ShortcutAssignment` and `onShortcutCapture` is nonnil, the callback receives that assignment and the choice ID instead of the setting being applied directly. Other selections apply directly. A language definition opens its shared language menu on the checked value, fits whole rows, reports scrolling and traps focus until a choice or Escape. One row width from the settings layout. A choice may carry a `ChoiceHint`: a second line that says what the choice does, where audio goes or what is missing, so the name itself stays short beside the fixing step, and the one step that fixes it, such as Connect or Download, in the value column. The list draws that step as the outlined regular button, since a bare grey word reads as disabled. Every switch is the automatic size, 36 by 20, in every form. The slider presentation draws the app's stepped track without a heading, so its marks and thumb follow the zoom. Review access, Download, Connect and the other actions beside a setting are the regular 28 point button, as high as the selects in their card. A row is 46 points high, or 60 with one line of description, hairline included.

**States.** Rest, focused, disabled, unavailable and error. Hover belongs to the control. An unavailable definition shows its label reason. An unavailable toggle is disabled when its target `on`/`off` choice is blocked. Pop-ups stay enabled when filtered choices exist. Sliders are disabled when fewer than two choices exist. Unavailable menu rows are disabled individually unless they offer a fix or shortcut capture with `onShortcutCapture`. A blocked permission offers its inline Review access recovery action in the same row. A save error opens the alert `Setting could not be changed`.

**Keyboard and accessibility.** The contained control keeps its keyboard and VoiceOver contract. A switch toggles with Space. A standard pop-up and a language menu open with Space, Return, Up or Down. Up and Down open the closed control without changing its value. A language menu keeps arrows, Return and Escape inside its open panel. The row label names the setting, the value is read with the control, and the label reason and recovery action stay beside the label in reading order. Voice-eligible definitions are announced through the settings catalog.

**Usage.**

- Use it in Settings, settings search, Models and Shortcuts rows for every persistent setting.
- Use `SettingsRow` for the label and layout around it, passing `TranscriberSettingControl.availability(forSettingID:definitions:config:)` as its `availability` when the reason belongs in the label column.
- Pass `showsUnavailableReason: false` when the row draws the same availability slots itself so they are never read twice.
- Give a choice that cannot run yet a `choiceHint` with its fixing step, so it stays usable. Without one it is drawn disabled, and its second line gives the definition's reason in place of what the choice does.
- Declare the setting once in `settings-definitions.swift` and mark a language definition with `presentation: .languageMenu`.

Swift: `TranscriberSettingControl(controller:id:allowedChoiceIDs:onShortcutCapture:showsUnavailableReason:permissions:)` in `setting-control.swift`. `permissions` is the one grant reading a host shares across many controls. Without it each gated definition asks macOS itself.

---

## Gallery

![Setting control gallery](../../../assets/screenshots/components/dark/setting-control.png)

## Source

- [`setting-control.swift`](../../../native/sources/native-app/design-system/organisms/setting-control.swift)
