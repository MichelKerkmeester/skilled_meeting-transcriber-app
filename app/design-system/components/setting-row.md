#### Setting row

The row, group, note and hairline of the Settings form and Models sections. Tier 1, a family of four small views around one form model. Follows Untitled UI's Settings row and the app's settings tab structure.

**Anatomy.** `SettingsGroup` draws a heading over rows in a card or a form list. `SettingsRow` places the label and optional description on the leading edge and a control on the trailing edge. `SettingsNote` draws helper, warning or error text under a row. `SettingsDivider` draws the hairline between rows, list hairline in form style and `MuesliDivider` in card style. `SettingsSectionHeading` draws the heading with an optional icon and new-feature badge.

**Variants and sizes.** `SettingsGroupStyle` picks `form` or `card`. `SettingsNote.Tone` is `helper`, `warning` or `error`. `SettingsRow` takes an optional control width, label description and new-feature badge. Bounded controls stack under the label in narrow windows.

**States.** Rest, focused, disabled through the contained control. Hover belongs to the control. The row itself stays still and preserves its control's first responder across the breakpoint.

**Keyboard and accessibility.** Native controls inside keep their keyboard and VoiceOver contract. The section heading carries the header trait. Labels are read before descriptions and controls. New-feature badges are announced by their own view. A form row never intercepts a key from its control.

**Usage.**

- Use `SettingsGroup` and `SettingsRow` for every Settings pane, Models section and People card row.
- Use `MuesliSettingControl` for a persistent setting bound to a canonical definition.
- Use `MuesliListRow` in a keyboard list and `MuesliPaneHeader` at the top of a detail pane.

Swift: `SettingsGroup`, `SettingsRow`, `SettingsNote`, `SettingsDivider` and `SettingsSectionHeading` in `design-system/molecules/muesli-setting-row.swift`.
