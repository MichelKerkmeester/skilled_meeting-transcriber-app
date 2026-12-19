#### Field

The native text field chrome: a boxed form field, a bare search or filter field and a boxed search field, plus the matching multiline editor chrome. Tier 1, a single style applied with `.muesliField(...)` or `.muesliEditor(...)`. Follows Untitled UI's Inputs for the label, control and helper rhythm and React Aria's TextField for keeping the native input inside the styled chrome.

**Anatomy.** Slots are the optional leading symbol, the text surface and the trailing overlay. A boxed field draws a `backgroundRaised` fill at `cornerMedium`, a 1 point `borderStrong` edge at rest and a 2 point `accentText` focus ring while focused. The default field is 28 points high with 8 point horizontal padding and a 4 point symbol gap. `MuesliFieldStyle.SetupMetrics` sizes the 36 point onboarding field with an 18 point leading glyph, 12 point horizontal padding and 8 point content spacing, and the optional parameters pass those values without a page-local copy. The placeholder uses `textPlaceholder`, the value `textPrimary` and a resting attributed value the `restingText` hook for a shared search highlight.

**Variants and sizes.** Axis `chrome` has `boxed`, `bare` and `search`. Boxed is the raised form field, bare has no fill or edge and sits in a bar, search is the boxed well with a resting `borderStrong` edge and no focus ring. The editor chrome mirrors the boxed field around a `TextEditor`. `MuesliFieldStyle.SetupMetrics` stores the 36 point field height, 18 point leading symbol, 12 point side padding and 8 point spacing so one shared style draws both the compact 28 point field and the 36 point onboarding field without a page-local copy.

**States.** Rest, focused, focused and invalid, and invalid. A focused boxed field draws its 2 point `accentText` ring, and an invalid field draws a 1 point `destructiveText` edge, both appear together when focus and invalid coincide. The native field stays inside, so input methods, selection, dictation, paste and undo keep working.

**Keyboard and accessibility.** Native AppKit text input owns typing, selection, IME, undo and paste. The style disables the system focus ring and draws its own on boxed fields, and names the field through `accessibilityLabel` or its placeholder. A helper or validation message sits beside the control and links to it through the shared validation state.

**Usage.**

- Use `.muesliField` for every single-line form field and search field.
- Use `.muesliField` with the `MuesliFieldStyle.SetupMetrics` height, leading symbol size, horizontal padding and content spacing for the onboarding name field, which keeps the boxed focus ring.
- Use `.muesliEditor` for multiline text areas.
- Never draw a native field with a local background and border recipe.

Swift: `.muesliField(_:value:isFocused:isInvalid:leadingSymbol:trailingAligned:font:accessibilityLabel:chrome:restingText:leadingSymbolSize:leadingSymbolInk:contentSpacing:minHeight:horizontalPadding:)` in `design-system/atoms/muesli-field-style.swift`.

---

## Gallery

![Field gallery](../../../assets/screenshots/components/dark/field.png)

## Source

- [`muesli-field-style.swift`](../../../muesli-native/sources/muesli-native-app/design-system/atoms/muesli-field-style.swift)
