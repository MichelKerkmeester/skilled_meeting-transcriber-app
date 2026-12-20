#### Date field

A date entry control with its own calendar panel, month header, weekday row, day cells and a typed date entry. Tier 1, a single component backed by a tested date picker model. Follows Untitled UI's Date picker and React Aria's DateField.

**Anatomy.** Slots: date text, calendar button, month header, weekday row, day cell and date entry. The panel opens under the field and uses the same Menu panel surface. `MuesliDatePickerModel` and `MuesliCalendarLogic` hold month math and parsing.

**Variants and sizes.** No variant axis. The field accepts a date range and locale rules. Typed entry validates and reports an error under the field.

**States.** Rest, focused, open, hover, selected, today, outside month, invalid and disabled. The panel highlights the chosen day and the month header separates previous, next and Today.

**Keyboard and accessibility.** Native text entry with date parsing. The calendar button opens the panel, arrows move days, Page Up and Down change month, Return chooses and Escape closes. VoiceOver reads the date, the weekday and the selected state. Invalid text is read with its error.

**Usage.**

- Use it for date range filters in the Chat scope picker and any form date.
- Use `MuesliPopUpButton` for a closed list of options.

Swift: `MuesliDateField(...)` and `MuesliDatePickerModel` in `muesli-date-field.swift`.

---

## Gallery

![Date field gallery](../../../assets/screenshots/components/dark/date-field.png)

## Source

- [`muesli-date-field.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-date-field.swift)
