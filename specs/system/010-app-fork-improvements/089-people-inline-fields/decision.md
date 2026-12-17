---
title: "Decision: People inline fields"
description: "The design options for showing every People field on the row with Finder-style sorting, and the operator's approval of Option A, the Finder list."
trigger_phrases:
  - "people inline fields decision"
  - "people finder list option"
importance_tier: "normal"
contextType: "decision"
---
# People page: inline fields decision

Operator approval of Option A: "is approved do make sure we properly update and use design system". The build took the defaults the brief named for section 4, recorded in `spec.md` section 8.

The operator wants the People page to show every field without a click, with Finder-like sorting and view types. Three options are mocked in `mockups/` (open `mockups/index.html`), with the research in `research/research.md`. This page is the choice to make.

## 1. The problem today

The People list shows a name and two gray counts per row. The fields (samples, contact source, meetings, merge candidates) and every edit (rename, merge, delete a sample, forget) sit in a right pane or the ⌘K panel, reached only after selecting the row. There is no sort: people come back by name. People with no voice sample, such as calendar attendees, are not listed at all, and stored email addresses are never shown.

## 2. Options

### A. Finder list (recommended)

One table with sortable headers: Name, Email, Source, Meetings, Last met, Voice. Name and email are fields in place, a lock marks names Contacts owns, the Voice cell plays the first sample, and a disclosure triangle folds the person's meetings out under the row. Unnamed voices are pinned on top in an amber group with a "Who is Speaker 3?" field. The right pane goes away.

- **For.** Densest (about 15 people per screen at 100 percent). One focus region. Matches Finder list view: header sort, Return to edit, → to fold out. The same table serves Dictionary.
- **Against.** Only the first sample plays from the row, the rest from Actions. Merge stays in the Actions panel. Wide columns need resizing or truncation at the 520 point minimum window.

### B. Cards

A grid of person cards with every field on the card face: name and email fields, source, meeting count, last met, a voice player and the two latest meetings. A Finder-style sort menu is the only sort control.

- **For.** Most room per person, friendliest when the list is short, voice and meetings visible together.
- **Against.** About 6 cards per screen. Comparing one field across people is slow. No headers, so nothing to share with the Dictionary table. Arrow-key navigation becomes 2D.

### C. Table plus meetings column

Option A's table beside a Finder-style column listing the selected person's meetings and all voice samples, with a path bar at the bottom.

- **For.** Meetings and every sample stay visible while editing, close to Finder column view.
- **Against.** The table loses about 330 points, so Source collapses into the lock badge. Two focus regions to manage. It brings back a selection-driven pane, which is the pattern the operator asked to move away from for fields.

## 3. Recommendation

**Build A.** It is the direct answer to "visible by default", it is the densest, and it follows the Finder model the operator keeps pointing to. It also gives the shared table that the Dictionary redesign can use, which B cannot. Ship the view switch with List only, and add Cards (B) or Columns (C) later if the operator asks, since all three read the same rows and sort.

## 4. Decisions for the operator

1. **Return key.** Finder renames on Return. Today Return plays the sample. A proposes Return to edit and Space to play. Yes or no.
2. **Who is listed.** Today only people with a confirmed voice appear. A shows everyone who took part in a meeting, with "No voice yet" in the Voice column (Quinn in the mockup). The scope chip keeps Everyone, Named voices and Unnamed voices, and could add "With a voice". Yes or no.
3. **Email editing.** Emails are stored as provenance (`meeting_person_emails` with a `source_identifier`) and merges depend on them. Showing them is a read. Editing them needs a new store write and a rule for merge evidence. Show only, or edit too.
4. **Naming an unnamed voice in place.** Today naming means opening the meeting and choosing "Who is this". An inline field would call the same naming service from the People page. Yes or no.

## 5. Shared inline table with Dictionary

The Dictionary redesign is being designed in parallel in its own packet, and this packet did not read it. The pieces below are written so either page can own them, and should be checked against that design before the build starts:

- **Header row** with sortable column labels, the sorted label in primary text with an arrow, a second click to reverse.
- **Sort chip** in the toolbar naming the current sort, with the same keys and Ascending or Descending, so headerless views can sort too.
- **Inline cell field**: plain text at rest, a hover plate, a hairline box with the caret while editing. Return commits, Escape reverts, Tab moves on.
- **Pinned group** that ignores the sort (unnamed voices here, perhaps suggested words in Dictionary).
- **View-type switch** (⌘1, ⌘2, ⌘3), shipped with one view enabled.
- **Sort persistence** per page in UserDefaults, as the zoom level is kept.

If both pages adopt it, the component lands once and each page supplies its columns.

## 6. Rough build plan for A

Stakes: medium blast radius, all in the People screen plus one shared component. Reversible by reverting the change set. No schema change unless decision 3 says edit.

| Step | Files | What changes |
| --- | --- | --- |
| 1 | New `app/muesli-native/sources/muesli-native-app/muesli-inline-table.swift` | Shared header row, sort chip, inline cell field, pinned-group header, view-switch control, sort key persistence. Shared with Dictionary per section 5 |
| 2 | `people-list-layout.swift` | `PeopleSortKey` (name, email, source, meetings, lastMet, samples) and direction, a sort function that keeps the unnamed group on top, column definitions, new shortcuts (Space, → ←, ⌘↓, ⌘1 to ⌘3), Return moved to edit if decision 1 is yes |
| 3 | `people-view-model.swift` | Load the first email and the source per person, a last-meeting date for people without a voice, and the meetings of folded-out rows on demand through the existing `personMeetings`. If decision 2 is yes, read all meeting people, not only `peopleWithVoices()` |
| 4 | `muesli-core/speaker-identity-store.swift` or `muesli-core/dictation-store.swift` | Read helpers for emails, sources and last meeting per person in one query, read-only. A write for email only if decision 3 says edit, with `database-schema.md` updated |
| 5 | `people-view.swift` | Replace `listScroll` and the pane with the table, keep the hero copy as the group header line, keep the dialogs, the settings sheet and the ⌘K actions. Contacts-owned names keep the existing "Change the name in Contacts" alert |
| 6 | `person-voice-detail-view.swift` | Retire the pane. Keep `PeopleSampleLine`, `PeopleSampleBars` and `UnnamedVoiceDetailView` pieces that the cells and fold-out rows reuse |
| 7 | Tests in `app/muesli-native/tests/muesli-tests/`: `people-list-layout-tests.swift`, `people-view-model-tests.swift`, `speaker-people-page-tests.swift` | Sort order per key and direction, pinned group, rename commit and revert, Contacts lock, empty and no-match states |
| 8 | `app/assets/screenshots/screens/dark/12-people.png`, `13-people-empty.png`, the design system reference and the pending changelog | New screenshots and the inline table pattern documented, as the fork's packet rules ask |

Verification for the build: the People and speaker test files above, a manual pass for focus, IME and undo in the inline field, and checks at 200 percent zoom with the window at its minimum.

## 7. Empty and edge states

- **No people yet.** One line on where people come from (voice memory and meeting participants), plus "Review older meetings…" and "Voice settings…".
- **No match.** "No matching people" with "Try another search or show everyone", as today.
- **Failed read.** The existing error line in place of the table, never an empty table that reads as an answer.
- **Contacts-owned name.** Lock icon, no field. Return shows the existing Contacts note.
- **No voice.** "No voice yet" in tertiary text and no play button.
- **Long names and emails.** Middle truncation, as the HIG suggests, with the full value in the field while editing.
