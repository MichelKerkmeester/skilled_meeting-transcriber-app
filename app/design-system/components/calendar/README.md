#### Calendar

The month calendar panel of the date field: month header, weekday row, day grid and typed date entry with error line. Tier 1, a single component. Follows Untitled UI's Calendar and React Aria's Calendar.

**Anatomy.** Slots: month header with previous and next, weekday row, day cells, typed date entry and error line. The panel floats on the Menu panel surface and is hosted by `MuesliDatePanelHost`.

**Variants and sizes.** No variant axis. `MuesliCalendarLogic` resolves month grids and selection. One day cell size from the panel metrics.

**States.** Rest, today, selected, hover, focused, outside month and disabled. The chosen day shows the selection fill, today shows the accent text and the error line shows below the entry.

**Keyboard and accessibility.** Grid semantics with arrows across days, Page Up and Down for months, Home and End, Return to choose and Escape to close. VoiceOver reads the full date and selection state.

**Usage.**

- Use it through `MuesliDateField` rather than mounting the panel alone.
- The floating host is shared with the other Menu panel surfaces.

Swift: `MuesliCalendarPanelView(...)` in `muesli-date-field.swift`.

---

## Gallery

![Calendar gallery](../../../assets/screenshots/components/dark/calendar.png)

## Source

- [`muesli-date-field.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-date-field.swift)
