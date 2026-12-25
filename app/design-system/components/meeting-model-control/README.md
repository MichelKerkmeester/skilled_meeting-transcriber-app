#### Meeting model control

The small control that names the transcription models of a meeting and opens the one list that changes them. Tier 2, a Menu trigger with a chip label over the action panel. Follows [Untitled UI Select](https://www.untitledui.com/react/components/select).

**Anatomy.** A chip with a hairline border: a waveform glyph, or a cloud glyph once either model sends audio, the model names in the caption size and a 14 point caret (`glyphSmall`). Its height follows the size: 22 points at `compact`, `wholeName` and `crowded`, 28 points at `full` and `fitting`. The list it opens has a search field, a section title that says which meeting it changes, a **Final transcript** row and a **Live text** row, each with the current model on the right and a second page with every model. Under them sit **Make this the default** and **Use the default** when they would change something.

**Variants and sizes.** `size` is `full` for a wide row, which names both models and drops to the final one, then to its name up to the version, where they do not fit, `compact` for a card, which always names one model, or `fitting` for a crowded row. That last one drops the prefix, then the words after the version, then cuts the name, in the middle where it has a version so the version stays, and keeps only the glyph where not even 48 points of the name fit. `wholeName` shows the whole name, the name up to its version or the glyph, and never cuts. `crowded` names the final model in one shortened form at the compact height and never shows the glyph alone, for the Up next line. The tooltip names both models in every size. `prefix` puts a word such as Default or Next before the name. The panel is 432 points wide, so a hosted row keeps **Connect** whole beside its name and badge. A name with a word between its first and its version is cut between words instead, such as "Voxtral… 3.1", and where that does not fit the glyph stands alone.

**States.** Rest, hover, focused, open and disabled come from the menu trigger. A disabled chip draws its name in the tertiary ink. On a model row, the current model carries the radio mark, a hosted model carries the **Sends audio** badge, or a line with the same words in the narrower Re-transcribe panel, a model that cannot run names the reason and the one fixing action, Download or Connect, and a running download shows its percentage. The line under a model, and under **Live text** and **Final transcript** on the first page, leads with the company that made the model. A size reads without the catalog tilde, and a model row that waits for the connection says **Not connected** after the company. The first hosted choice opens a page that asks before any audio is sent.

**Keyboard and accessibility.** The menu button pattern of the menu trigger: Return, Space or Down opens the list, typing filters it, Right opens a model page on its current model, and Left or Escape goes back one level or closes. VoiceOver reads both models with their use, such as "Live text: Off. Final transcript: Parakeet Unified". The badge and the reason are words, so nothing rests on a colour.

**Usage.**

- Use `MeetingModelControl` wherever a meeting is started, planned or recorded. Build its sections with `MeetingModelMenu`, so every place shows the same list.
- Say beside the control when a change takes effect, or that audio leaves the Mac.
- Use the Settings rows for the default alone. They write the same setting.
- Use `label` of the model for its name in every list, control and note, so a sentence never names a model the list does not show.
- Never hide a model that cannot run. Keep it with its fixing action.

Swift: `MeetingModelControl(itemID:final:live:sections:size:prefix:onClose:onPresent:)` in `design-system/organisms/meeting-model-control.swift`.

---

## Gallery

![Meeting model control gallery](../../../assets/screenshots/components/dark/meeting-model-control.png)

## Source

- [`meeting-model-control.swift`](../../../native/sources/native-app/design-system/organisms/meeting-model-control.swift)
