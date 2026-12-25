#### Date field

A date entry control with its own calendar panel, month header, weekday row, day cells and a typed date entry. Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI's Date picker and React Aria's DateField.

**Anatomy.** Slots: date text, calendar button, month header, weekday row, day cell and date entry. The panel opens under the field and uses the same Menu panel surface. It keeps to its window where the window holds it beside the field, and takes the screen otherwise. Two date fields that share a width write their dates in one form. `TranscriberDatePickerModel` and `TranscriberCalendarLogic` hold month math and parsing.

**Variants and sizes.** Two axes. `fillsWidth` is `false` (its own width) or `true` (the width of the form column). `display` sets how the closed field writes its date: `medium` by default, `weekday` such as "Thursday, 9 October 2025" wherever the field has room for the long form whole, and `shortWeekday` such as "Thu, 9 Oct 2025" only where it does not, two dates sharing a row among them. When the field is not focused, changes to `selection` or `shownDisplay` rewrite its text. A focused field preserves its in-progress text until submission or focus loss commits a readable date or restores the selected date. A field too narrow for its form writes a shorter one (`weekday`, then `shortWeekday`, then `medium`) and never cuts a date mid-word, while its chrome and what VoiceOver reads stay those of `display`. A weekday display takes the boxed chrome of the form fields beside it. A typed date is read with or without its weekday, and the day number decides. The field accepts a date range and locale rules. Typed entry validates the date.

**States.** Rest, focused, open, hover, selected, today, outside month, invalid and disabled. The calendar button is a 24 point square inside the closed field, with the hover, press and focus ring of the quiet button. The focus ring stands outside the field with the shared gap, so the coral edge of a wrong date stays visible under it. A form that already knows a date is wrong passes `marksInvalid`. A disabled field writes its date in `textTertiary` once, as every disabled word beside it, and its calendar glyph draws no plate of its own. The panel highlights the chosen day and the month header holds the previous button, the month title and the next button.

**Keyboard and accessibility.** Native text entry with date parsing. The calendar button opens the panel, arrows move days, Page Up and Down change month, Return chooses and Escape closes. A click outside the panel keeps a readable date typed in it. The open calendar panel shows `Enter a date like 2026-12-18.` below its typed entry when the text is invalid and its day buttons read the full date with `Selected` or `Today` values. The closed field marks invalid text with its destructive edge. Its VoiceOver value is the selection formatted with `display` and does not separately announce an error or selected state.

**Usage.**

- Use it for date range filters in the Chat scope picker and any form date.
- Pass `fillsWidth: true` when the field shares a form column with other fields, so it takes the column's width instead of a fixed one.
- Pass `onTyping` in a form that acts on a button. A button leaves the caret in the field, so the form reads `TranscriberTypedDate` instead of the last committed date, and refuses text that cannot be read.
- Use `TranscriberPopUpButton` for a closed list of options.

Swift: `TranscriberDateField(...)` and `TranscriberDatePickerModel` in `date-field.swift`.

---

## Gallery

![Date field gallery](../../../assets/screenshots/components/dark/date-field.png)

## Source

- [`date-field.swift`](../../../native/sources/native-app/design-system/organisms/date-field.swift)
