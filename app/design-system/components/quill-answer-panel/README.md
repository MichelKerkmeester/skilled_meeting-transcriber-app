#### Quill answer panel

The black Quill answer surface under the notch with a scrolling answer and a fixed footer. Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI's Buttons and shadcn/ui's Button, with React Aria's Dialog for the dismissal contract.

**Anatomy.** A black surface with 16 point bottom corners and a 16 point inset. The content holds the 12 point regular question and the 14 point regular answer on a 21 point line height, with a 10 point question to answer gap. The footer holds Copy on the left with inline Copied feedback, the labelled New conversation control with its pencil glyph and the bordered Follow up capsule with its microphone glyph, 12 points apart in the right group. A 12 point gap separates the content from the footer.

**Variants and sizes.** Content height stays within 96 and 420 points. A short or two-line answer fits its content with the board gaps and no empty height. Long answers scroll while the footer stays reachable. The footer is 26 points high.

**States.** Copy shows Copied briefly after a copy and resets when the answer changes. The follow-up field keeps Return reserved for typing. Reduce Motion removes no state.

**Keyboard and accessibility.** Copy, New conversation and Follow up are native buttons with visible labels and help text. VoiceOver reads the question, the answer as selectable text and the three actions in order. New conversation keeps its help and accessibility name.

**Usage.**

- Use `QuillAssistantView` for the answer panel shown under the notch.
- Use `MuesliNotice` for non-answer status panels.
- Do not hide New conversation behind an unlabelled glyph.

Swift: `QuillAssistantView(answer:question:contentHeight:onFollowUp:onDismiss:)` in `design-system/organisms/quill-answer-panel.swift`. Models: `QuillAssistantLayout`, `QuillAssistantContent` and `QuillAssistantFooter` in `design-system/organisms/quill-answer-panel.swift`.

---

## Gallery

![Quill answer panel gallery](../../../assets/screenshots/components/dark/quill-answer-panel.png)

## Source

- [`quill-answer-panel.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/quill-answer-panel.swift)
