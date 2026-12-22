# Dictionary and People redesign proposal

Planning only. Nothing in the app, its tests or its tracked docs changes with this file. Written 2026-12-11 against Skilled Transcriber main at `c0cfee8`, designed for the Dark-only build with the Raycast Style Reference (`transcriber-app/design-system/styles/raycast/DESIGN.md`, mapped to roles in `transcriber-app/design-system/styles/mapping.md`).

Paths below are relative to `transcriber-app/native/sources/` unless they start with `transcriber-app/` or `specs/`. Reference images are relative to `specs/system/010-app-fork-improvements/033-ui-references/screens/`. People in examples are invented or named by role.

**Not redone here.** `033-ui-references/ui-improvements-plan.md` already proposes PP1 (one look for both People surfaces), the audio preview in the speaker picker, T1 (speaker rows in the transcript) and its "neutral monograms, no colour per speaker" rule. This proposal builds on those and goes further: it merges the two People surfaces into one, rather than only restyling them alike.

**Source of the reference set.** Every image comes from Mobbin, Refero, open-source repositories, product websites, help centres and full-page captures. **There are no Dribbble images in the library.** Neither `033-ui-references/README.md` nor `screens/index.tsv` mentions Dribbble, so none are cited.

---

## 1. Current state

### 1.1 Where the two pages sit

- The sidebar holds both destinations in its default order: `.people` and `.dictionary` (`native-app/sidebar-order.swift:14`), titled "People" and "Dictionary" (`:232`, `:234`), with the symbols `person.text.rectangle` and `character.book.closed` (`:250`, `:252`). The dashboard routes them to `PeopleView` and `DictionaryView` (`native-app/dashboard-root-view.swift:347-350`).
- **A second People surface exists.** The Meetings page has a "Meetings / People" segmented switch (`native-app/meetings-view.swift:431-438`), and its People side is `MeetingPeopleDirectory` (`:1252-1419`). That surface browses meeting participants and reviews duplicates and merges. The sidebar People page shows only people who have a stored voice.
- **Confirmed: both surfaces show the same records.** `peopleWithVoices()` joins voice prints to `meeting_people` (`transcriber-core/speaker-identity-store.swift:1107-1133`), and a people merge moves voice prints onto the kept person (`transcriber-core/speaker-identity-store.swift:1453`, `:1541`). So there is one person table, and voice is an attribute of a person.

### 1.2 Dictionary screens

| Screen or state | What it shows | Source |
|---|---|---|
| Page | `PageHeader("Dictionary")` with Import, Export and Add new, a one-line subtitle, then a "Suggestions" section and a "Words" section in one scroll column | `native-app/dictionary-view.swift:36-46`, `:102-128` |
| Suggestions card | A switch row "Dictionary suggestions" and, when any exist, a "Suggested Corrections" list paged 10 at a time | `dictionary-view.swift:212-251`, `:253-343`, page size `:16` |
| Words card, filled | A browser bar (search, Sort, three filter pickers, count), a column header with select-all, then one editable row per word | `dictionary-view.swift:345-398`, `native-app/dictionary-browser-views.swift:42-168` |
| Words card, empty | Book glyph, "No custom words yet", "Add new" | `dictionary-view.swift:400-426`; picture `transcriber-app/assets/screenshots/screens/dark/18-dictionary-empty.png` |
| Filter empty | "No words match", "Clear filters" | `dictionary-browser-views.swift:323-355`; picture `transcriber-app/assets/screenshots/components/dark/dictionary-parts.png` |
| Errors and results | One generic alert titled "Dictionary" carries every import and export result and failure | `dictionary-view.swift:60-70`, messages in `native-app/dictionary-file-operations.swift:30-49`, `:66-68` |
| Accessibility gate | An alert asks to enable Accessibility when the suggestions switch turns on | `dictionary-view.swift:50-59`, `:167-171` |
| Floating prompt | An AppKit card "Add correction?" with Add and Ignore and a countdown bar, outside the main window | `native-app/dictionary-suggestion-prompt-controller.swift:37-105`, `:324-387` |

Current pictures: `transcriber-app/assets/screenshots/screens/dark/17-dictionary.png` and `18-dictionary-empty.png`.

### 1.3 Dictionary flows

| Flow | Steps today | Source |
|---|---|---|
| Add | "Add new" inserts an accent-tinted row at the top of the list. Word is focused one run-loop later. Return in either field or the check button commits, Escape or the x cancels. The commit clears all filters. No duplicate check. | `dictionary-view.swift:130-142`, `:458-525`; `native-app/controller.swift:5233-5245` |
| Edit | Every row is always two live text fields, a threshold button and a tags button. A change only saves on Return or the row's check button. Leaving the field keeps an unsaved draft with no marker beyond the check turning accent. | `dictionary-view.swift:599-703`, save `:690-702` |
| Threshold | A "85% v" button opens a popover with a percent field and a custom slider, 70% to 95% | `dictionary-view.swift:706-886` |
| Tags | A tags cell shows two chips and "+N" and opens a popover with current tags, a "New tag" field and existing tags | `dictionary-browser-views.swift:192-320` |
| Delete one | The row's trash button deletes at once: no confirmation, no undo | `dictionary-view.swift:673-680`; `controller.swift:5444-5446` |
| Select and bulk | A checkbox column, select-all on the header. With a selection, a line shows "N selected", Add tag, Delete, Clear selection. Bulk delete asks first. | `dictionary-browser-views.swift:142-163`, `:171-189`; `dictionary-view.swift:71-82`, `:428-456` |
| Search, sort, filter | One search field (word and replacement, case and accent folded), Sort (Recently added, Oldest first, A to Z, Z to A), Replacement filter, Threshold filter ("Strict, above 85%" and so on), Tag filter | `dictionary-browser-views.swift:75-141`; `transcriber-core/dictionary-browser.swift:8-140` |
| Import | NSOpenPanel for JSON. The merge is written straight away; the counts arrive afterwards in the alert. No preview, no undo. | `dictionary-view.swift:173-210`; `dictionary-file-operations.swift:14-52` |
| Export | NSSavePanel, then an alert "Exported N dictionary entries." | `dictionary-view.swift:186-195`; `dictionary-file-operations.swift:55-71` |
| Suggestions | After dictation the app reads focused text through Accessibility. A floating card offers Add or Ignore; the page lists the same suggestions with Add and Dismiss and "Seen Nx \| App". | `dictionary-view.swift:529-596`; `dictionary-suggestion-prompt-controller.swift:366-386` |
| Command-line loop | `transcriber-cli dictionary list, show, apply, add, edit, remove, import, export` write `config.json` with a backup and post a notice. The app's relay reloads the words. | `transcriber-cli/dictionary-command.swift:1102-1290`; `native-app/dictionary-external-change-relay.swift:11-59` |
| Merge | No merge of two dictionary words exists. Import merges a file into the list. | `transcriber-core/custom-word-dictionary.swift:126` |

### 1.4 Dictionary components

`DictionaryRowMetrics` (`dictionary-view.swift:11-18`), `DictionarySuggestionRow` (`:529-596`), `DictionaryWordEditorRow` (`:599-703`), `ThresholdEditor` (`:706-815`), `ThresholdSlider` (`:818-886`), `DictionaryIconButton` (`:889-912`), `DictionaryBrowserMetrics` and `DictionaryBrowserState.shared` (`dictionary-browser-views.swift:9-20`), `DictionaryBrowserBar` (`:42-168`), `DictionarySelectionToggle` (`:171-189`), `DictionaryTagsCell` (`:192-234`), `DictionaryTagEditor` (`:237-320`), `DictionaryFilterEmptyState` (`:323-355`), the private `DictionarySuggestionPanel` and `DictionarySuggestionPromptView` (`dictionary-suggestion-prompt-controller.swift:257-425`). Shared pieces used: `PageHeader` (`native-app/theme.swift:481`), `SettingsSectionHeading` (`native-app/settings-row-layout.swift:32`), `transcriberField` (`native-app/control-styles.swift:517`), `TranscriberBadge` (`control-styles.swift:577`).

### 1.5 People screens

| Screen or state | What it shows | Source |
|---|---|---|
| Overview | `PageHeader("People")`, Voices list, Unnamed voices, a rule, then Speaker names switches, Older meetings, Calibration and Voice data, in a 720 pt column | `native-app/people-view.swift:71-90`, column `:496-503`; picture `transcriber-app/assets/screenshots/screens/dark/12-people-full.png` |
| Voices list | Monogram, name, "Last heard <date>", "N voice samples", chevron | `people-view.swift:110-150`, `:366-401` |
| Voices loading, failed, empty | A small spinner; an error line inside the card; "No voices yet" or "Voice memory is off" with a `transcriber-cli speakers assign` hint | `people-view.swift:124-136`, `:152-186` |
| Unnamed voices | Up to the 20 most recent, meeting title and "Speaker 3 · date", "Open meeting" | `people-view.swift:188-207`, `:403-423`; limit `native-app/people-view-model.swift:107` |
| Settings blocks | Three switches rendered from the Settings definitions, "Review older meetings…", "Undo last review", the calibration grid, "Forget all voices" | `people-view.swift:92-108`, `:209-305`, `:440-488`; definitions `people-view-model.swift:73-80` |
| Person detail | Replaces the whole page. Back link "People", 48 pt monogram, name, sample count, "Voice samples" list with play and delete, "Forget this voice" | `native-app/person-voice-detail-view.swift:20-101`, `:126-212` |
| Pinned error | An opaque red notice pinned to the bottom edge | `people-view.swift:38-45`, `:589-610` |
| Review sheet | `SpeakerBackfillReviewView` in a sheet with Done | `people-view.swift:323-342`; `native-app/speaker-backfill-review-view.swift:400-602`; picture `screens/dark/47-sheet-speaker-backfill.png` |
| Meetings People directory | "Search people…", "Possible duplicates" amber cards with Review, a "Merged people" disclosure with Undo, the person list, and on select: name, email, their meetings and "Show more meetings" | `meetings-view.swift:1252-1419` |

### 1.6 People and speaker flows

| Flow | Steps today | Source |
|---|---|---|
| Add a person | Four different routes, none on the People page: (1) type a name in the speaker picker and choose `Add "<name>"`; (2) the meeting People popover's "Add person" menu, "Enter a name…" in a system alert; (3) "Choose from Contacts…" in the system contact picker; (4) "Create New Contact…" in a sheet that writes to Apple Contacts | `native-app/meeting-speaker-assignment-view.swift:596-635`, model `:210-228`; `native-app/meeting-participants-view.swift:101-110`, `:295-338`; `native-app/meeting-contact-picker.swift:9-92`; `native-app/new-meeting-contact-view.swift:8-137` |
| Edit a person | **No UI renames a person.** A display name only changes when a contact or calendar source updates it. The store has no user rename API. | `transcriber-core/dictation-store.swift:2626-2660` |
| Merge | Only on the Meetings People side, and only for pairs with the same email or contact (the store refuses any other pair). Dialog "Merge as A" or "Merge as B"; Undo from "Merged people". | `meetings-view.swift:1306-1360`, `:1412-1418`; `transcriber-core/dictation-store.swift:2061`, `:2101-2118` |
| Delete a person | Not in the app. `transcriber-cli speakers remove-person` deletes a person nothing refers to. The app can delete voice samples, forget one voice or forget all voices. | `transcriber-cli/speakers-command.swift:1184-1190`; `transcriber-core/dictation-store.swift:2340-2360`; `person-voice-detail-view.swift:74-100`, `:251-279` |
| Speaker naming | The speaker line of a transcript turn is a menu: "Who is this…", and when named "Not <name>" and "Clear name". "Who is this…" opens the picker popover. | `meeting-speaker-assignment-view.swift:745-806` |
| Picker | "Who is Speaker 3?", a native search field with arrow keys and Return, up to 50 people, the current person checked, an `Add "<typed>"` row, Cancel. **Confirmed: it searches all people, with no ranking for the meeting's own participants and no audio.** | `meeting-speaker-assignment-view.swift:252-330`, `:543-593`, `:638-668`; picture `screens/dark/43-sheet-speaker-assignment.png` |
| Suggestions in a meeting | Chips above the transcript: "Speaker 2 may be <name>" with check and x | `meeting-speaker-assignment-view.swift:811-878` |
| Re-transcription leftovers | "Not matched after re-transcription" list | `native-app/meeting-dropped-speaker-names-view.swift:135-203` |
| Older meetings | Sheet that walks meetings with a kept recording: "Meeting N of M", "<label> may be <name>", accept or reject, Undo | `speaker-backfill-review-view.swift:400-602` |
| Linking a speaker to a person | Naming a label writes the person and, with voice memory on, keeps a voice sample. Linking a speaker to an Apple contact only happens indirectly, by first adding that contact as a meeting participant, then choosing them in the picker. | `meeting-speaker-assignment-view.swift:148-228`; `meeting-participants-view.swift:71-74` |
| Live naming | No UI of its own; the engine labels speakers while recording when the switch is on | `native-app/live-speaker-naming.swift:73-270` |
| Search | The People page has no search. The Meetings People side and global search have one. | `meetings-view.swift:1301-1305`; `native-app/global-search-panel.swift:377-391` |
| Filter | None on either People surface | read of the two files above |
| Command-line loop | `transcriber-cli speakers people, show, assign, rename, clear, accept, reject, remove-person` and the review subcommands | `transcriber-cli/speakers-command.swift:916-1190` |

### 1.7 People components

`PeopleCard` (`people-view.swift:507-523`), `PeopleActionLabel` (`:526-541`), `PeopleMonogram` (`:544-568`), `PeopleErrorLine` (`:571-586`), `PeopleErrorNotice` (`:589-610`), `ForgetAllVoicesButton` (`person-voice-detail-view.swift:251-279`), `PersonVoiceDetailView` (`:10-247`), `SpeakerSamplePlayer` (`native-app/speaker-sample-player.swift:75`), `MeetingSpeakerAssignmentView` and `SpeakerPickerSearchField` (`meeting-speaker-assignment-view.swift:252-740`), `MeetingSpeakerLabelMenu` (`:745-806`), `MeetingSpeakerSuggestionChips` (`:811-878`), `MeetingParticipantsView` (`meeting-participants-view.swift:21-498`), the private `MeetingPeopleDirectory` (`meetings-view.swift:1252`). Picture of the parts: `transcriber-app/assets/screenshots/components/dark/people-parts.png`.

---

## 2. Problems found

Each problem names the design principle it breaks and the evidence.

### Information architecture

**P1. Two surfaces are both called "People" and split one record.** *One concept, one place; navigation must match the data model.* The sidebar People page lists only people with voices (`people-view.swift:110-150`). The Meetings People side lists participants and owns merges (`meetings-view.swift:1252-1419`). Both read one `meeting_people` table (section 1.1, confirmed). A person who attended meetings but has no voice sample cannot be found from the sidebar People page at all, and a merge, which moves voices, cannot be started from the page about voices.

**P2. The People page is mostly settings.** *Content before configuration.* In `12-people-full.png`, two people take one card. Speaker names, Older meetings, Calibration and Voice data take four cards and most of the scroll (`people-view.swift:79-84`). The calibration table is diagnostic data for a rare decision.

**P3. Person detail replaces the page.** *Keep context during inspection (master and detail).* Opening a person swaps the whole page for the detail and needs a back link (`people-view.swift:27-33`; `person-voice-detail-view.swift:23-38`). Comparing two people, or walking the list with the keyboard, is impossible. The Meetings People side does the same (`meetings-view.swift:1274-1299`).

**P4. Core people actions live only in meetings or the command line.** *Direct manipulation where the object is.* Adding a person happens only inside a meeting (section 1.6). Renaming has no UI and no store API. Deleting a person is command-line only.

### Dictionary editing

**P5. Every row is a form.** *Recognition over recall; a list should read as content, not as inputs.* `17-dictionary.png` shows six rows of bordered text fields, a dropdown, a tags button, a check and a trash: about 60 controls for 6 words. The eye cannot scan word pairs because every value sits inside a field edge (`dictionary-view.swift:638-683`).

**P6. Edits silently do not save.** *Visibility of system status; no hidden modes.* A changed field saves only on Return or the check button (`:645`, `:656`, `:664-670`). Clicking elsewhere leaves a draft that looks saved. **Inferred:** because the draft is `@State` seeded once in `init` (`:612-621`), a command-line edit to the same word reaches the list but not a row that already exists on screen, so the row keeps showing the old text until it is rebuilt. Confirm with a manual check: edit a word with `transcriber-cli dictionary edit` while the page is open.

**P7. Destructive actions are not reversible.** *User control and freedom; prefer undo to confirmation.* Single delete has no confirmation and no undo (`dictionary-view.swift:673-680`; `controller.swift:5444-5446`). Import writes before the user sees what changes (`dictionary-file-operations.swift:26-29`), and the only way back is the user's own export. Bulk delete confirms, but its message tells the user to export first (`dictionary-view.swift:81`), which admits there is no undo.

**P8. Duplicates are accepted.** *Error prevention.* `addCustomWord` appends with no check (`controller.swift:5233-5234`).

**P9. Add clears the user's filters.** *Do not change state the user did not ask to change.* `commitNewWord` calls `clearFilters()` (`dictionary-view.swift:516`), so adding a word while viewing a tag throws the tag view away.

**P10. Filters are three unlabeled pop-up buttons.** *Make state visible.* "All words", "Any threshold", "All tags" (`dictionary-browser-views.swift:76-98`) look identical at rest and do not show which are active, apart from a "Clear filters" button that appears.

**P11. The threshold control explains nothing.** *Match the user's mental model; show consequences.* "85%" means "how similar a heard word must be to change it", but the popover shows only a slider from 70% to 95% (`dictionary-view.swift:753-803`) and the page subtitle uses the phrase "fuzzy-match" (`:123`). Nothing shows what a value would catch. The command line can already answer that question (`dictionary apply`, `transcriber-cli/dictionary-command.swift:1158-1159`).

**P12. Suggestions are buried and paged.** *Put the decision queue first.* Suggestions sit inside the switch card, behind pagination by 10 (`dictionary-view.swift:241-343`), with Add and Dismiss on every row and no accept-all. The floating card says "Ignore" while the page says "Dismiss" for the same action (`dictionary-suggestion-prompt-controller.swift:384`; `dictionary-view.swift:568`). *Consistency.*

**P13. No path from a wrong word to the Dictionary.** *Shorten the loop between noticing and fixing.* `addCustomWord` has one caller, the Dictionary page (`dictionary-view.swift:508`). A user who spots a misheard name in a transcript must switch pages and retype it.

### Speaker naming

**P14. The picker does not know the meeting.** *Relevance ranking; minimise search.* It searches all people with a 50-row cap (`meeting-speaker-assignment-view.swift:638-668`). The meeting's own participants, the most likely answers, get no priority. It also gives no way to hear the speaker (already proposed as PP2 in the earlier plan; folded in here).

**P15. Merge only works with email evidence.** *Users must be able to fix the data they see.* The store refuses any merge without a shared email or contact (`transcriber-core/dictation-store.swift:2109-2118`). A person typed as "Product lead" in the picker and the same person later added from Contacts stay two people forever.

### Visual language

**P16. Both pages draw their own empty states.** *One component per pattern.* `TranscriberEmptyState` is documented as "the one empty state of the main window" (`native-app/empty-state.swift:6`) and used by Meetings, Search and Timeline, but Dictionary (`dictionary-view.swift:400-426`, `dictionary-browser-views.swift:323-355`) and People (`people-view.swift:152-186`) each build a bespoke one.

**P17. The floating suggestion card hard-codes colours.** *Token discipline; Dark must follow the Raycast mapping.* Card fill `0.10/0.10/0.12`, border white 0.10 and a blue progress bar `0.24/0.56/1.0` (`dictionary-suggestion-prompt-controller.swift:329-341`) bypass `TranscriberTheme`.

**P18. Errors arrive as generic alerts.** *Errors near their cause; non-modal status for success.* Import and export success and failure share one modal alert titled "Dictionary" (`dictionary-view.swift:60-70`). The People pages use inline error lines, which is the better pattern. A success message should not need a click.

**P19. Small speaker hit target, low emphasis.** *Fitts; affordance.* The speaker name in the transcript is 11 pt tertiary text (`meeting-speaker-assignment-view.swift:789-805`); the code keeps a 28 pt target, but it reads as metadata, not as an editable name.

---

## 3. Proposed redesign

### 3.1 Visual language: what Raycast means here

Values come from the Dark column of `transcriber-app/design-system/styles/mapping.md`, through `TranscriberTheme` roles only. Taken from the Raycast reference (`transcriber-app/design-system/styles/raycast/DESIGN.md`):

- **Achromatic surfaces, hairline edges.** Page `backgroundBase` (#07080A), cards and panes `backgroundRaised` (#111214), wells and badges `surfacePrimary` (#1B1C1E), selected row `surfaceSelected` (#252628) with the selection outline, edges `surfaceBorder` (white at 0.08). No shadows on cards, as mapping section 3 decided.
- **One highlighted row.** Raycast's result list highlights one row at a time and follows both pointer and arrow keys. The speaker picker already does this (`meeting-speaker-assignment-view.swift:585-589`); every new list adopts the same rule.
- **Action bar with key hints.** Raycast lists end in a footer naming the primary action and its key, with a "Actions ⌘K" menu for the rest. Skilled Transcriber has a "Metadata / keyboard hint" type role (11 medium, `transcriber-app/design-system/README.md` type table). Every list here gets that footer.
- **Badges, not chips with colour.** Tags and counts use `TranscriberBadge`: `surfacePrimary` fill, small radius. Colour stays for state only (`warningText`, `destructiveText`, `successText`) and the accent (#63A1FF) for focus, the primary action and selection marks.
- **Technical values in monospace micro type.** Raycast's Geist Mono labels map to the existing monospaced threshold label (`dictionary-view.swift:726`); keep it for percentages and counts.
- **Type stays Nunito Sans on the shared scale.** Page title 26 bold, pane title 20 semibold, row label 14, secondary 13, helper 12, hint 11.
- **Radii and spacing unchanged:** corners 6, 10, 14, 20; 4 pt grid; `rem()` for every length.

Not taken from Raycast: the coral accent, the keyboard-key inset shadows, the glass navigation blur (all excluded by `mapping.md` sections 2 and 3 and the restrained-depth rule in `transcriber-app/AGENTS.md`).

### 3.2 Information architecture

```
Sidebar
├── People            one home for every person (voices are an attribute)
│   ├── Review        queue: unnamed voices, name suggestions, possible duplicates
│   ├── All people
│   └── Voice memory  settings sheet (switches, older meetings, calibration, forget all)
└── Dictionary        one home for every word
    ├── Review        queue: suggested corrections
    ├── All words     with tag facets
    └── Dictionary settings  (suggestions switch, import, export)
Meetings
└── People switch removed; the Meetings page links to People with a person filter
```

- **People absorbs the Meetings People directory** (fixes P1). The segmented switch on Meetings (`meetings-view.swift:431-438`) goes away; a meeting's People popover and global search link into People with that person selected. Pattern from `oss/shiyin-tree-06.png`, which puts "People" and "Glossary" as sibling top-level destinations beside "All Meetings": take the sibling placement and the idea that a glossary is a library, not a setting.
- **Settings leave the page body** (fixes P2). The three switches, older-meeting review, calibration and Forget all move into a "Voice memory" sheet opened from the People header, and the same three switches stay in Settings, Meetings, where the definitions already live (`people-view-model.swift:71-80`). Dictionary's suggestions switch, Import and Export move into a header "…" menu and a "Dictionary settings" sheet. Pattern from `mobbin/dictionary/dovetail-67ab0c8f.jpg` and `mobbin/dictionary/sana-0bfa67dc.jpg`: both treat vocabulary as one block with its own add field, and keep transcription settings in a separate block. Take the separation, not their placement inside Settings.
- **Each page leads with a Review queue** when it has anything to decide (fixes P12 and the Unnamed voices placement). Pattern from `mobbin/speakers-people/dovetail-fc06aa61.jpg`: "1 suggested highlight" with "Accept all" and "Reject all" above per-item Accept and dismiss. Take the queue heading with a count and the two bulk actions.

### 3.3 Shared layout: list and inspector

Both pages use one layout, `TranscriberListInspector` (new, section 3.6):

```
┌ Page header: title · count · [primary action] [⋯] ───────────────────┐
├ Toolbar: [search ⌘F] [filter tokens…] [Sort v]                       │
├──────────────────────────────┬───────────────────────────────────────┤
│ List (min 300, ideal 360)    │ Inspector (min 360)                   │
│  REVIEW · 3   Accept all     │  header: monogram/word, title, actions │
│   row                        │  property rows                         │
│  ALL · 42                    │  sections with "See all"               │
│   row (highlighted)          │                                       │
│   row                        │                                       │
├──────────────────────────────┴───────────────────────────────────────┤
│ Action bar: ↵ Open · ⌘N New · ⌫ Delete · ⌘K Actions      N selected  │
└──────────────────────────────────────────────────────────────────────┘
```

- **Wide (content width at or above `rem(760)`):** list and inspector side by side, a 1 pt `surfaceBorder` between them. The page leaves the 720 pt People column and the 960 pt page cap for a full-width layout, as Settings, Timeline and Dictations already do (`transcriber-app/design-system/README.md`, Control feedback section). This changes a documented layout rule; see open question Q4.
- **Narrow (below `rem(760)`, and at 200% zoom with the window at its 520 pt minimum):** the list fills the page and Return or a click pushes the inspector with a back link, which is today's behaviour, so nothing is lost.
- Pattern from `mobbin/empty-states/lightfield-3df16f5a.jpg`: a record pane with icon-labelled property rows (Name, Owner, Website, Last interaction) and related sections (Contacts, Meetings, Notes) each with "See all" and a quiet "No meetings" line. Take the property-row grid, the related sections and their quiet empty lines. Also its filter token "Meeting date · after · 1 day ago · x", taken for section 3.6.
- Pattern from `refero/settings/linear-068eb844.jpg`: grouped rows on raised cards with trailing controls, at a dense rhythm. Take the row density for inspector property rows.

### 3.4 People page

#### List

- **Row:** 32 pt neutral `PeopleMonogram`, name (14 medium, `textPrimary`), secondary line (13, `textSecondary`): email if known, otherwise "Last met <date>". Trailing metadata (11, `textTertiary`, monospaced digits): meeting count, and a `waveform` glyph when the person has a voice. Row height `rem(44)`, radius `cornerSmall`, highlight `surfaceSelected` plus outline.
- **Review section** at the top, only when non-empty, heading "REVIEW · N" in the 12 semibold group heading style, three kinds of row:
  - Unnamed voice: monogram "?" in a dashed circle, "Speaker 3 · <meeting title>", trailing "Name…" button. Replaces Unnamed voices (`people-view.swift:188-207`), and names in place instead of sending the user to the meeting.
  - Name suggestion: "Speaker 2 may be <name>" with a confidence badge and check and x. Same data as `MeetingSpeakerSuggestionChips` (`meeting-speaker-assignment-view.swift:811-878`), across all meetings. **Inferred:** a cross-meeting suggestion query is needed; today suggestions are read per meeting by `MeetingSpeakerNamesModel`.
  - Possible duplicate: two monograms overlapped, "A · B", evidence line "Same email" in `warningText`, trailing "Review". Moves from `meetings-view.swift:1306-1349`.
  - Section actions: "Accept all suggestions" and "Dismiss all" (Dovetail reference above).
- Pattern from `oss/minutes-tree-13.png`: "Possible duplicates: a colleague A ↔ a colleague B (2 shared meetings)" above "TOP CONTACTS" with "4 meetings · last 5d ago". Take the duplicates-above-the-list ordering and the meetings-and-last-seen metadata line. Not taken: its per-person "open commitments", which is a separate feature.
- **Filter tokens:** All, With voice, Without voice, In meetings this month. Sort: Name, Last met, Most meetings.

#### Inspector

1. **Header:** 48 pt monogram, name (20 semibold), email (13 `textSecondary`). Actions: "Rename" (pencil, quiet), "Merge with…", and a "…" menu (Open in Contacts, Delete person).
2. **Property rows** (label 13 `textSecondary` left, value 14 right): Email (one per address), Contact (linked or "Link to a contact…"), Meetings (count), Last met, Voice ("3 samples, last heard 9 Oct" or "No voice yet").
3. **Meetings** section: the five most recent with date, "See all" pushes the full list. Moves from `meetings-view.swift:1281-1299`.
4. **Voice** section: sample rows from `person-voice-detail-view.swift:155-212`, each with play and delete, playback notes in place. A "Forget this voice" quiet destructive button at the section foot, not a full card (`:62-71`).
- Pattern from `refero/speakers-people/voicenotes-f57dd397.jpg`: a person sheet with a centred avatar, name, then grouped rows with trailing values and chevrons. Take the header-over-grouped-rows stacking for the narrow pushed inspector.
- Pattern from `oss/minutes-tree-04.png`: "SPEAKERS" rows with the raw label `SPEAKER_0` in monospace tertiary, the name, a "HIGH" confidence badge, and a "Remember" button. Take the monospaced raw label beside the name and the confidence badge for sample rows and suggestions.

#### People flows

**Add a person (new on this page).**
1. Header "New person" (⌘N) opens a popover anchored to the button.
2. One field "Name or email", with the speaker picker's keyboard behaviour (`SpeakerPickerSearchField`).
3. Below it, live matches from Apple Contacts (when access is granted) and from existing people, existing people first, so a duplicate is visible before it is made.
4. Return on a contact links it; Return on the typed text adds a typed person; a matching existing person shows "Already in People · Show" instead of an add row.
5. The new person is selected in the list. Undo (⌘Z) removes them while they have no meetings.
- Pattern from `refero/speakers-people/limitless-8852cc8c.jpg`: one field labelled "Search or enter name" above the existing names. Take the single combined search-or-create field. **Inferred:** the store needs an "add person without a meeting" call; `confirmSpeakerAsNewPerson` and `attachTypedNameParticipant` both take a meeting (`transcriber-core/speaker-identity-store.swift:864-880`).

**Rename.**
1. "Rename" or double-click the title makes it an inline field, text selected.
2. Return saves, Escape reverts. A name another person has shows an inline `destructiveText` line "Another person is called this · Merge instead?".
3. Contact-linked people show "Name comes from Contacts" and an "Open in Contacts" link instead, because the store lets a contact own the name (`transcriber-core/dictation-store.swift:2639-2649`).
- Needs a store API; see Q2.

**Merge.**
1. From a duplicate review row, or "Merge with…" in the inspector, or with two people selected.
2. A sheet shows both people side by side: monogram, name, emails, meeting count, voice sample count.
3. A segmented choice "Keep name: A | B" (the shared `TranscriberSegmentedSwitch`).
4. A consequence line: "Meetings, emails and 4 voice samples move to A. You can undo this from the person's history."
5. Primary "Merge", secondary "Cancel". After merging, a toast "Merged B into A · Undo".
6. The kept person's inspector lists earlier merges in a "History" row with Undo (moves from `meetings-view.swift:1350-1360`).
- Merges without email evidence need a store change; see Q3.

**Delete a person.** "…" > "Delete person". If anything refers to them, the menu item is disabled with the reason from `personRemovalCheck` (`transcriber-core/dictation-store.swift:2340-2347`) as its help text. Otherwise a confirmation dialog, then a toast with Undo. **Inferred:** undoing a delete needs either a soft delete or a recreate call in the store.

**Name a speaker from the Review queue.**
1. "Name…" on an unnamed-voice row opens the speaker picker (section 3.5) anchored to the row.
2. The picker's preview plays this sample.
3. Choosing a person removes the row with a short fade (none under Reduce Motion) and highlights the next row, so a queue can be cleared from the keyboard.

**Search.** ⌘F focuses the page search. It matches name and email, folded for case and accents, through the same `searchMeetingPeople` the directory uses (`meetings-view.swift:1393-1404`).

**Voice memory sheet.** Opened from the header button "Voice memory" (waveform glyph). Contains, top to bottom: the three switches as `SettingsRow`s, "Review older meetings…" and its Undo, the calibration table collapsed in a disclosure "Calibration details", and "Forget all voices" last with its own consequence text. Moves `people-view.swift:92-108`, `:209-305` unchanged in behaviour.

#### People states

| State | Treatment |
|---|---|
| Loading | Skeleton rows: five monogram circles and two text bars in `surfacePrimary`, static under Reduce Motion |
| Empty, voice memory on | `TranscriberEmptyState(symbol: "person.2", title: "No people yet", detail: "People appear when you add them to a meeting or name a speaker.")` with "New person" |
| Empty, voice memory off | Same component, detail adds "Voice memory is off" and a "Turn on" button. Keeps the current distinction (`people-view.swift:165`) |
| No search match | `TranscriberEmptyState(symbol: "magnifyingglass", title: "No people match", ...)` with "Clear search" and an `Add "<query>"` button |
| Load failed | Inline `PeopleErrorLine` in the list pane with "Try again"; the inspector keeps the last good person. Keeps the existing rule that a failed read never shows as empty (`people-view.swift:122-127`) |
| Action failed | Toast in `destructiveText` with the reason, anchored to the action bar, replacing the pinned notice (`people-view.swift:39-45`) |

Pattern for empty states: `refero/empty-states/krisp-912d698f.jpg` (centred glyph in a soft circle, title, one explaining line) and `refero/dictionary/krisp-8dd8ef19.jpg` ("Sorry, no results match this search. Try different keyword."). Take the one-glyph, one-title, one-line structure, which is exactly `TranscriberEmptyState`; not taken: Krisp's decorative sparkles and purple tint.

### 3.5 Speaker naming in a meeting

**Speaker label.** The transcript speaker name becomes 13 medium `textSecondary` with the existing menu indicator, raised to `textPrimary` on hover, so it reads as an editable name (fixes P19). Menu order: "Who is this…", then for a named label "Not <name>", "Clear name", and a new "Show <name> in People".

**Picker (`MeetingSpeakerAssignmentView`).**
1. Title "Who is Speaker 3?" and a play button beside it that plays this label's clearest stretch (earlier plan PP2, reused).
2. One field "Search or add a name".
3. Sections, each with a 11 pt heading: "IN THIS MEETING" (the meeting's participants), "SUGGESTED" (voice matches with a confidence badge), "EVERYONE" (the current global search). Empty sections are hidden.
4. The `Add "<name>"` row stays last, unchanged.
5. Footer hints: "↵ Choose · ⌘↵ Add as new · esc Cancel" in the hint style, replacing the Cancel button.
- Pattern from `mobbin/speakers-people/descript-6f01d6e3.jpg`: the speaker menu groups "In this project" above other speakers, with an add section below. Take the meeting-first grouping. Pattern from `refero/speakers-people/limitless-8852cc8c.jpg`: "Listen to an audio preview" inside the picker. Take audio inside the choice. Pattern from `oss/minutes-tree-04.png`: the "HIGH" badge. Take a three-step confidence badge (High, Medium, Low) using existing similarity, as `TranscriberBadge`, no colour.
- **Inferred:** the meeting's participant IDs are available from `MeetingParticipantsView`'s store read (`meeting-participants-view.swift:75-78`); the picker would need them passed in.

**Linking a speaker to a contact.** In the picker, when Contacts access is granted and the query matches a contact who is not yet a person, the EVERYONE section shows that contact with a small "Contacts" badge. Choosing it adds the contact as a participant and names the label in one step. Removes today's two-step route through the meeting People popover.

**Meeting People popover.** Keep its content (`meeting-participants-view.swift:189-293`) but replace the fixed `rem(340) x rem(220)` frame (`:292`) with a max height, and replace the "Enter a name…" system alert (`:101-110`) with the same combined field as the picker, so there is one add-person control in the app.

**Suggestion chips.** Unchanged in behaviour; restyled to `surfacePrimary` with a confidence badge instead of the accent tint (`meeting-speaker-assignment-view.swift:871`), so the accent stays for focus and primary actions as the Raycast reference asks ("Color is rationed").

### 3.6 Dictionary page

#### List

- **Row, read-only:** the word (14 medium `textPrimary`), an arrow glyph, the replacement (14 `textPrimary`) or "keeps spelling" (13 `textTertiary`) for plain words, then trailing tags as up to two `TranscriberBadge`s and "+N", then the threshold in 11 pt monospaced `textTertiary` only when it is not the default 85%. Row height `rem(36)`. No inline fields, no per-row buttons at rest; on hover or highlight, a trailing "…" appears. Fixes P5.
- **Quick-add bar** directly under the toolbar, always present: field "Add a word" and a second field "Replace with (optional)", Return adds, ⌘Return adds and opens it in the inspector. While typing, an existing match shows inline "Already in the dictionary · Show" and Return selects it instead of adding (fixes P8). Adding keeps the current filters and, if the new word would be hidden by them, shows a toast "Added. Hidden by the Team filter · Show" (fixes P9).
- Pattern from `web/superwhisper-r-02.webp`: a dark "Add a new word" panel with one field and a "Create ⌘ + Enter" button above a list of plain word rows with a trailing trash. Take the always-present add field above a plain list, and showing the key combination on the button. Not taken: its red trash on every row (the current code already argues against that, `dictionary-view.swift:671-672`). Pattern from `mobbin/dictionary/voicenotes-90a2768c.jpg` ("Enter the name", "Done", "Recently added" chips) and `mobbin/dictionary/sana-0bfa67dc.jpg` ("Type a term and press Enter"). Take the type-and-Return entry and the "Recently added" confirmation, here as a brief highlight on the new row.
- **Review section** at the top when suggestions exist: "SUGGESTED · N", rows "observed → replacement" with "Seen 3× · <App>" and Accept and Dismiss, plus "Accept all" and "Dismiss all". No pagination; the section collapses after 5 with "Show all N". Fixes P12. Wording: "Dismiss" everywhere, including the floating card.
- **Toolbar:** search (⌘F), filter tokens, Sort. Filters become tokens added from a "Filter" button: "Tag · is · Product · x", "Replacement · has one · x", "Threshold · stricter than default · x". Active filters are visible as tokens, each removable (fixes P10). Pattern from `mobbin/empty-states/lightfield-3df16f5a.jpg` (the "Meeting date · after · 1 day ago · x" token). Take the three-part removable token.
- **Tag facets:** with more than three tags, the list's top shows a horizontal row of tag badges with counts ("Product 4", "Clients 2", "Untagged 3"); clicking one adds the tag token. Replaces the Tag pop-up.
- **Selection:** native list selection (click, Shift-click, ⌘-click, ⌘A) replaces the checkbox column (`dictionary-browser-views.swift:171-189`). With two or more selected, the action bar shows "N selected · Add tag · Delete" and the inspector shows the shared tag editor for the selection.

#### Inspector (one word)

1. **Word** field and **Replace with** field, both `transcriberField`, saving when the field loses focus or on Return, with standard ⌘Z undo. A quiet "Saved" hint (11 `textTertiary`) appears for a second after a save. Fixes P6.
2. **Match sensitivity:** the existing slider, inline instead of in a popover, labelled "Looser" and "Stricter" at the ends with the percentage, and one line of help: "How close a heard word must be before it is changed."
3. **Try it:** a field "Type or paste a phrase", showing below it the phrase with the replacement applied and matched words underlined, updated as the user types or drags the slider. Fixes P11. **Inferred:** the matcher behind `transcriber-cli dictionary apply` (`transcriber-cli/dictionary-command.swift:1158-1159`, `transcriber-core/custom-word-matcher.swift`) can be called on a string from the app.
4. **Tags:** the existing `DictionaryTagEditor` content inline (`dictionary-browser-views.swift:237-320`).
5. **Details:** "Added <date>", and "Delete word" as a quiet destructive button.

Pattern from `mobbin/dictionary/grain-79593024.jpg`: a tracker card listing "Keywords" and "Phrases" with "2 matches" in accent beside the name. Take the idea of showing a match count; here, **inferred**, a "Changed N times in the last 30 days" line, if dictation analytics keep that count (`native-app/dictation-word-analytics.swift` exists; whether it records replacements is unread).

#### Dictionary flows

**Add.** Quick-add bar as above. Also reachable from a transcript or dictation: select text, context menu "Add to Dictionary…" opens a small popover with Word prefilled (the selection), Replace with focused, and Add. Pattern from `oss/shiyin-tree-06.png` ("Fix Wording…" beside the transcript search). Take the in-transcript entry point. Fixes P13.

**Edit.** Select a row, edit in the inspector, saves on blur or Return. Undo with ⌘Z. Double-click a row focuses the Word field.

**Delete.** ⌫ on a highlighted row, the inspector button, or the action bar. No dialog for one word: a toast "Deleted 'word' · Undo" for 6 seconds. For more than one, the same toast with a count. Fixes P7. The confirmation dialog stays only for "Delete all words matching these filters", if offered. **Inferred:** undo must restore the words through `updateConfig` with their original ids and `addedAt`, so a command-line reader sees the same entries.

**Import with preview.**
1. "…" > "Import…" opens the file panel.
2. A sheet shows the result before anything is written: "12 new, 3 updated, 1 skipped, 2 thresholds adjusted to 70% to 95%", then three collapsible lists (New, Updated with old and new values, Skipped with the reason).
3. Primary "Import", secondary "Cancel".
4. After import, a toast "Imported 12 words · Undo".
- **Inferred:** `CustomWordDictionaryCodec.merge` returns counts and the merged list without writing (`dictionary-file-operations.swift:28`), so a preview is a reorder of existing calls, not new logic.
- Pattern from `refero/dictionary/krisp-b107065b.jpg`: a numbered "1. Add, 2. Sync, 3. Use" explainer sheet. Not taken: an explainer modal on first use; the preview sheet carries the explanation instead.

**Export.** "…" > "Export…", file panel, then a toast "Exported 42 words · Show in Finder" instead of the alert. Fixes P18.

**Merge two words.** Not proposed as a feature; the duplicate guard prevents the case. If two entries differ only in case, the inspector shows "Similar to 'Fen-Karu'" with "Combine", which keeps the selected entry's replacement and the union of tags. Low priority; see section 4.

**Suggestions.** Accepting from the review section or the floating card adds the word and highlights it briefly in the list. The floating card (`dictionary-suggestion-prompt-controller.swift:324-387`) takes `TranscriberTheme` colours: card `backgroundRaised`, edge `surfaceBorder`, countdown bar `accentText` on `surfacePrimary`, primary button `.primary` fill and `onAccent` label, secondary `surfacePrimary`, and the "Ignore" label becomes "Dismiss". Fixes P17.

**Command-line changes.** When the relay applies an outside edit (`dictionary-external-change-relay.swift:52-59`), the page shows a quiet toast "Dictionary updated from the command line" and the inspector reloads its fields unless the user is typing in one; if they are, the inspector shows "Changed outside Skilled Transcriber · Reload" instead of overwriting. Addresses the inferred stale-draft case in P6.

#### Dictionary states

| State | Treatment |
|---|---|
| Empty | `TranscriberEmptyState(symbol: "character.book.closed", title: "No words yet", detail: "Add names, brands and terms that transcription gets wrong.")`; the quick-add bar above it is already focused |
| Empty with suggestions off | Same, plus a secondary "Turn on suggestions" button |
| No match | `TranscriberEmptyState(symbol: "magnifyingglass", title: "No words match")` with "Clear filters" and, when there is a search, `Add "<query>"` |
| Import running | The "…" menu item shows a spinner; the list stays usable |
| Import or export failed | Toast in `destructiveText` with the reason and "Try again"; never a modal |
| Save failed | Inline line under the inspector field in `destructiveText`, the field keeps the user's text |
| Accessibility needed | Keep the current confirm-then-relaunch alert (`dictionary-view.swift:50-59`); it is a real system prerequisite |

### 3.7 Components

New shared components go in their own files beside `empty-state.swift`, each a candidate for the design reference and the component gallery.

| Component | States | Notes |
|---|---|---|
| `TranscriberListInspector` (new) | wide split, narrow push, inspector empty ("Select a person"), list loading | Generic over list and inspector content; owns the breakpoint and the keyboard routing (arrows move the highlight, Return opens, Escape returns focus to the list) |
| `TranscriberListRow` (new) | rest, hover (`backgroundHover`), highlighted (`surfaceSelected` plus outline), selected in a multi-selection, disabled, pending (a small spinner replaces the trailing metadata) | Generalises `personButton` (`meeting-speaker-assignment-view.swift:543-593`) so the picker and both pages share one highlight rule |
| `TranscriberActionBar` (new) | default (primary action and hints), with selection ("N selected" and bulk actions), busy | Hints in the 11 medium keyboard-hint style; "⌘K Actions" opens a menu of every action valid for the highlight |
| `TranscriberFilterToken` (new) | rest, hover (shows x), editing (menu open) | `surfacePrimary` fill, small radius, three text parts in 12 pt, the operator in `textTertiary` |
| `TranscriberToast` (new) | info, success, error, with optional action ("Undo", "Show") | Bottom of the page above the action bar, 6 s, paused on hover, announced to VoiceOver, no motion under Reduce Motion. Replaces `PeopleErrorNotice` and the "Dictionary" alert |
| `TranscriberReviewSection` (new) | hidden when empty, collapsed after 5, "Accept all" and "Dismiss all" busy | Used by both pages and, later, the meeting chips |
| `TranscriberPropertyRow` (new) | value, empty value as a quiet link ("Link to a contact…"), editable | Label column `rem(120)` in 13 `textSecondary` |
| `PeopleMonogram` (existing) | 24, 32, 48; unknown ("?" dashed edge); pair (two overlapped) | Stays neutral, per the earlier plan's rule |
| `TranscriberEmptyState` (existing) | as is | Adopted by both pages; the bespoke ones are deleted |
| `TranscriberBadge` (existing) | tag, count, confidence (High, Medium, Low as text, no colour) | |
| `SpeakerPickerSearchField` (existing) | as is | Reused by "New person" and "Add to Dictionary…" so every add-a-name field behaves the same |
| `DictionaryTagEditor` (existing) | inline in the inspector, multi-selection mode | Moves out of a popover |
| `ThresholdSlider` (existing) | inline, with end labels | Keeps its accessibility adjustable action (`dictionary-view.swift:861-870`) |

---

## 4. Build order

Effort: S is up to a day, M two to four days, L a week or more. **Inferred** throughout: the estimates are judgment from reading the code, not measured.

| # | Step | Effort | Depends on | Test approach |
|---|---|---|---|---|
| 1 | `TranscriberToast` and replace the Dictionary alert and `PeopleErrorNotice` | S | none | Unit: toast queue timing and pause; manual: VoiceOver announcement, Reduce Motion |
| 2 | Adopt `TranscriberEmptyState` on both pages | S | none | Snapshot each empty state in Dark; `UIPolishConventionTests` still green |
| 3 | Dictionary: undo for delete and import, duplicate guard on add, keep filters on add | S | 1 | Unit: controller add rejects a folded duplicate; undo restores id and `addedAt`; filters survive add |
| 4 | Floating suggestion card on theme tokens, "Dismiss" wording | S | none | Manual: the card in Dark next to `mapping.md` values; existing auto-dismiss tests (`dictionary-suggestion-prompt-controller.swift:25-29`) |
| 5 | `TranscriberListRow`, `TranscriberActionBar`, `TranscriberFilterToken` | M | none | Unit: highlight movement and wrap; manual: pointer and keyboard share one highlight, focus ring only on keyboard |
| 6 | `TranscriberListInspector` with the narrow push fallback | M | 5 | Manual at 100% and 200% zoom at the 520 pt minimum; zoom must not rebuild the view or drop a draft (`transcriber-app/design-system/README.md`, zoom section) |
| 7 | Dictionary list and inspector: read-only rows, inspector editing with save on blur, quick-add bar, tokens, tag facets | L | 3, 5, 6 | Unit: query to tokens round trip over `DictionaryQuery`; manual: dictation into the fields, IME, ⌘Z, the command-line edit while the inspector is open |
| 8 | Dictionary review section with Accept all | S | 7 | Unit: accept-all order and dedupe |
| 9 | Import preview sheet | M | 1, 3 | Unit: preview counts equal the post-import counts for the codec fixtures; manual: Cancel writes nothing (compare `config.json` modified time) |
| 10 | "Try it" field and match sensitivity labels | M | 7, Q5 | Unit: the app-side apply returns what `transcriber-cli dictionary apply` returns for the same text and words |
| 11 | "Add to Dictionary…" from transcript and dictation selections | S | 7 | Manual: selection in a transcript, in a dictation row; the word appears highlighted |
| 12 | People: one page over `meeting_people`, list and inspector, remove the Meetings People switch, Voice memory sheet | L | 5, 6 | Unit: the list query returns people with and without voices; existing people-page tests move; manual: global search and the meeting popover deep-link into People |
| 13 | People review section: unnamed voices, cross-meeting suggestions, duplicates | M | 12 | Unit: the cross-meeting suggestion read; manual: naming from the queue advances the highlight |
| 14 | Speaker picker sections, contact matches and confidence badge | M | 5, earlier plan PP2 for audio | Unit: section assignment for participant, suggested and other people; existing `listState` and highlight tests (`meeting-speaker-assignment-view.swift:402-499`) extended |
| 15 | New person, rename, delete in the app | M | 12, Q2 | Store unit tests for the new rename and add calls, including the contact-owned-name refusal; CLI parity check |
| 16 | Merge sheet and history in the inspector | M | 12 | Existing merge and undo store tests; manual: voice samples follow the merge and return on undo |
| 17 | Merge without email evidence | M | 16, Q3 | Store unit tests: a manual merge journals and undoes like an evidence merge |
| 18 | Combine near-duplicate words | S | 7 | Unit only; lowest priority, may be dropped |

Steps 1 to 4 are independent quick wins and can ship before the layout work. Steps 7 and 12 are the two large pieces and share 5 and 6. Every step needs the Dark screenshots in `transcriber-app/assets/screenshots/` and the component gallery regenerated, and the feature catalog and playbook entries for `dictionary/` and `meetings-library/people-page.md`, `people-directory.md` updated in the same change.

---

## 5. Open questions for the operator

**Q1. Should People absorb the Meetings People directory, and the Meetings switch go?**
Recommendation: yes. Both read one table (confirmed in section 1.1), and keeping two pages named People is the largest problem found. A meeting keeps its People popover; only the browse view moves.

**Q2. May the app rename a person, and who wins when a contact supplies the name?**
Recommendation: allow rename for typed and calendar people; for contact-linked people, show the contact's name with "Open in Contacts", matching the store's current rule that a contact owns the name (`transcriber-core/dictation-store.swift:2639-2649`). This needs a new store call and a matching `transcriber-cli speakers` subcommand, so the command line and the app keep one contract.

**Q3. Allow merging two people without a shared email or contact?**
Recommendation: yes, behind the same confirmation sheet and the same undo journal. Without it, a speaker named by typing and the same person added later from Contacts can never become one record. The store comment "Caller must present the candidate and obtain explicit user confirmation" (`transcriber-core/dictation-store.swift:2100`) already describes the safeguard the sheet provides.

**Q4. May People and Dictionary leave the 720 pt People column and the 960 pt page cap for a full-width list and inspector?**
Recommendation: yes, the same exception Settings, Timeline and Dictations have. The narrow push layout keeps the current behaviour below `rem(760)`. This changes a line of `transcriber-app/design-system/README.md`, which should change in the same commit.

**Q5. Can the app call the dictionary matcher for the "Try it" field?**
Recommendation: build it if the matcher in `transcriber-core` takes a plain string and the word list (likely, since the command line does, but unread); otherwise drop "Try it" and keep only the clearer labels. Check before step 10.

**Q6. Where do the three speaker switches live?**
Recommendation: in Settings, Meetings, plus the People "Voice memory" sheet, both rendering the same definitions as today (`people-view-model.swift:71-80`). Not on the People page body.

**Q7. Undo by toast instead of confirmation dialogs for deleting words and people?**
Recommendation: yes for words and for unused people. Keep the confirmation dialogs for "Forget this voice" and "Forget all voices", because voice prints cannot be rebuilt from anything the toast could hold (`person-voice-detail-view.swift:89-100`, `:270-277`).

**Q8. Is a cross-meeting "Review" queue on People wanted, or should naming stay inside meetings?**
Recommendation: build it. The page already lists up to 20 unnamed voices but only links out (`people-view.swift:403-423`); naming in place turns that list into a task the user can finish.

## Answers (operator, 2026-12-11)

1. Q1: merge the two People surfaces into the sidebar People page; the People switch leaves Meetings.
2. Q4: Dictionary and People go full width with a list plus detail pane, falling back to push-to-detail in narrow windows.
3. Q2 and Q3: renaming people is allowed (names from Apple Contacts stay owned by Contacts), and merging two people with no shared email or contact is allowed behind a confirmation sheet with undo.
4. Q7: undo message for words and for people with no stored voice; forgetting a voice keeps its confirmation dialog.
5. Q5, Q6 and Q8 were not asked; they follow the proposal's recommendations unless the operator says otherwise.
