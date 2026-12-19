---
title: "Feature Specification: Phase 011: component library and search highlight"
description: "Build the component-library foundation of the design review wave from audit-components: the four approved component sheets, the 7 High, 29 Medium and 31 Low audit findings, one shared design-system search highlight with its token and test, one match count style, chart roles and new theme tokens, the app design-system DESIGN.md style reference and the design-system docs, before children 001 to 010 consume them."
trigger_phrases:
  - "component library and search highlight"
  - "shared search highlight"
  - "chart roles design tokens"
  - "component library audit findings"
  - "design system DESIGN.md"
  - "design review wave 011"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 011: component library and search highlight

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator approved all 60 design review boards to build on 2026-12-19 |
| **Status** | Planned: child planned in the design wave on 2026-12-19, build not started |
| **Created** | 2026-12-19 |
| **Branch** | `design-011` planning clone, build lane starts from the wave branch `design` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | `system/010-app-fork-improvements/115-design-review-wave` |
| **Phase** | 11 of 11, builds first |
| **Predecessor** | None, builds first before children 001 to 010 |
| **Successor** | `../001-meeting-page/spec.md` |
| **Design** | `builds/audit-components/AUDIT.md`, `builds/audit-components/DESIGN-NOTES.md`, `builds/audit-components/png/` and `builds/audit-components/project/` (four approved 1200 by 900 boards) |
| **Handoff Criteria** | Four board requirements and all 67 audit requirements are met or cited. The shared `MuesliSearchHighlight`, the `searchHighlight` theme role, the one match count style, the chart roles and the new board tokens land with tests. `app/design-system/DESIGN.md` exists and the design-system manifest, component pages, README, HTML catalogue and tokens export are updated. Renders are re-taken, the four boards have a side-by-side result, two gate runs pass at or above 3182 tests, the done-check passes every automated leg and Mistral reviewed component architecture, code style and comments. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 011** of the design review wave under parent 115. It builds first. It lands the shared design-system components, the one shared search highlight and its theme token, the one match count style, the chart roles and other new tokens, the app design-system `DESIGN.md`, and the component fixes from the component library audit. Children 001 to 010 then consume these names and delete their own private tinting.

**Scope Boundary**: the component library and design-system foundation only. This packet owns the four approved component sheets, the 67 findings of `builds/audit-components`, the shared search highlight component, token, matching rules, match count style and test, the chart roles in tokens, the new board tokens, `app/design-system/DESIGN.md`, and the design-system manifest, component pages, README, HTML catalogue and tokens export the changes touch. It does not redesign the screen surfaces owned by children 001 to 010 and does not delete their private helpers, except where a compile-time reference must be repointed because the old `searchMatch` theme names are removed.

**Dependencies**:

- Parent `../spec.md` section 5.1 call-site ledger, section 5.2 build order and section 5.3 operator rules.
- `builds/audit-components/AUDIT.md`, `DESIGN-NOTES.md`, `png/` and `project/` (Recording, Capture, Buttons and Validation boards).
- `proposals/astra-2026-12-19/bklit-chart-research.md` for the chart roles and the exact motion values `DESIGN.md` records.
- `proposals/astra-2026-12-19/operator-picks.md` (all 60 boards marked Build, search highlight consistency note).
- `app/design-system/` manifest, tokens, component pages, README and HTML catalogue at the build head.
- `app/assets/screenshots/screens/dark/`, `app/assets/screenshots/screens/index.md` and `app/assets/screenshots/components/` as the render baseline.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement

The component audit of the 66 Dark component galleries at 1x recorded 67 findings across recording alerts, capture mode, buttons and keyboard feedback, fields and editors, menus and navigation, lists and identity, headers, notices and playback. It found 7 High, 29 Medium and 31 Low findings. The four approved boards cover the High findings and the key states: Recording alerts, Capture mode, Button states and Fields and editors. Four of those High findings are contrast or state clarity failures that can mislead a person recording or deleting a meeting or entering an invalid value. The remaining findings cover focus and selection, disabled ink, missing states, fixture fidelity, keyboard and spoken labels.

Search matches are also tinted in separate private ways. At base head `bb70798c`, `global-search-panel.swift` defines the app-local `SearchExcerptHighlight` enum, `meeting-chat-response-view.swift` defines a private `MeetingChatView.highlighted`, `dictionary-list-layout.swift` and `people-table-layout.swift` each define a private `highlightTerms`, `search-results-view.swift` defines a private `snippetText` with its own bold accent treatment, and `design-system/molecules/muesli-list-row.swift` calls the app-local helper. The theme has one pair, `searchMatchOpacity` and `searchMatch`, at `muesli-theme.swift:302` and `303`. There is no shared search highlight component, no single documented matching and count contract, no chart role tokens in the theme, and no app-level design-system style reference.

### Purpose

Land the design-system foundation first so every later child builds on one contract. Turn the four approved boards and every High, Medium and Low finding of audit-components into requirements, fix the shared components, define one design-system search highlight component with one theme token, one foreground weight, one background treatment, explicit case and diacritic rules and one match count style, add the chart roles and missing board tokens to the theme and tokens export, create `app/design-system/DESIGN.md` as the app style reference, update the design-system manifest, component pages, README and HTML catalogue, re-render the changed surfaces, check them side by side against the four approved boards, pass the gates twice and close on the done-check.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Run at base head `bb70798c` in this planning clone:

```text
$ rg -n "searchMatchOpacity|static var searchMatch" app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift
302:    static let searchMatchOpacity = accentTintHover
303:    static var searchMatch: Color { accent.opacity(searchMatchOpacity) }

$ rg -l "enum SearchExcerptHighlight|static func highlighted|func highlightTerms|func snippetText" app/muesli-native/sources/muesli-native-app | sort
app/muesli-native/sources/muesli-native-app/dictionary-list-layout.swift
app/muesli-native/sources/muesli-native-app/global-search-panel.swift
app/muesli-native/sources/muesli-native-app/meeting-chat-response-view.swift
app/muesli-native/sources/muesli-native-app/people-table-layout.swift
app/muesli-native/sources/muesli-native-app/search-results-view.swift

$ test -f app/design-system/DESIGN.md && echo present || echo absent
absent

$ rg -c '"tier":' app/design-system/components.json
59

$ rg -c "\| (High|Medium|Low) \|" /Users/michelkerkmeester/muesli-recovery/builds/audit-components/AUDIT.md
67

$ rg -n "chart" app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift | wc -l
       0

$ ls app/assets/screenshots/components/dark | wc -l
      66

$ ls app/assets/screenshots/screens/dark | wc -l
     186
```

The audit file holds 67 findings, the manifest lists 59 components, the design system has 66 component galleries and 186 screen renders, no chart role exists in the theme, five app source files hold a private search tint helper, and `app/design-system/DESIGN.md` is absent.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- The four approved component sheets at 1200 by 900: Recording alerts (`Recording.dc.html`), Capture mode (`Capture.dc.html`), Button states (`Buttons.dc.html`) and Fields and editors (`Validation.dc.html`), with their exact copy, sizes, layouts, state matrices and keyboard contracts.
- All 67 findings of `builds/audit-components/AUDIT.md`: 7 High, 29 Medium and 31 Low, each turned into a requirement with its render name.
- One shared design-system search highlight: a component `MuesliSearchHighlight` with matching logic, one theme background role `searchHighlight` replacing `searchMatchOpacity` and `searchMatch`, one foreground (`textPrimary`) at medium weight, explicit term extraction, joined-word, case-insensitive, diacritic-insensitive and range-merge rules, and a test that pins colour, weight, background, matching and count wording.
- One match count style in `MuesliMatchCount`: "1 match" and "N matches", bar total and row accessory, occurrences distinguished from records, a fixed trailing column where a board shows one, and each visible item counted once.
- The 011-owned search highlight call sites from the parent ledger: the theme token pair, `MuesliListRow` title, subtitle and excerpt slots, `MuesliMatchCount` in the search bar, the `restingText` hook in the field style and inline table cell, and the shared activity row count at `activity-list-layout.swift:99`.
- Chart roles in the theme and tokens export: `chartGrid`, `chartAxisLabel`, `chartCrosshair`, `chartSeries` and the five-step sequential scale `chartSequential1` to `chartSequential5`.
- The board tokens the four approved sheets need, including the warning tint and border for the refusal notice and shared focus ring width and gap metrics.
- `app/design-system/DESIGN.md` as the app style reference: token tiers, type scale, spacing, radii, motion including the exact bklit chart motion values and reduced motion, component tiers, the search highlight and the dark theme rules.
- Design-system updates: `app/design-system/tokens/tokens.json`, `app/design-system/components.json`, a component page under `app/design-system/components/` per new or changed component, README five-heading entries with linked references, and `muesli-design-system.html` anchors and specimens.
- Tests for the shared search highlight, match count style, token export, manifest parity, catalogue completeness and the changed component behaviour, registered in `scripts/fork.sh` `TEST_FILTERS`.
- Re-rendered component galleries and affected screen renders, a recorded side-by-side check against each of the four approved boards, two gate runs, the done-check, product docs and the packet records.
- A Mistral review of component architecture, code style and comments at the end of the tasks.

### Out of Scope

- Screen redesigns and private-tint deletion owned by children 001 to 010, namely meeting transcript find highlights in 001, library pages in 004, global search and legacy search results in 005, meetings search and activity in 008, chat answers and find in 009, and settings and shortcuts search in 010. This packet defines the shared names and keeps the tree building only.
- Building the bklit chart views, their animations or Insights layouts. Child 002 implements them from the requirements and the chart tokens and motion values this packet lands.
- Building onboarding or the Mobbin patterns. Child 003 owns that work.
- Findings from any other audit group.
- Any new native dropdown, menu, picker or context menu. Every menu goes through `MuesliActionPanel`.
- Light mode, cloud, account, sharing or sync. Everything stays on this Mac.
- Installing, pushing or changing any earlier closed packet.
- Copying third-party reference images or real names into tracked files.

### Files to Change

Paths are the planned targets. The build lane may split a file further, and every new shared component still lives under `app/muesli-native/sources/muesli-native-app/design-system/`.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-search-highlight.swift` | Create | Shared `MuesliSearchHighlight` component and its matching logic |
| `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift` | Modify | Replace `searchMatchOpacity` and `searchMatch` with `searchHighlight`, add chart roles and board tokens |
| `app/muesli-native/sources/muesli-native-app/muesli-control-styles.swift` | Modify | Shared focus ring width and gap metrics and control state helpers |
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift` | Modify | Title, subtitle and excerpt slots use the shared highlight |
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-search-bar.swift` | Modify | Owns the one `MuesliMatchCount` style and wording |
| `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-field-style.swift`, `design-system/atoms/muesli-button-style.swift`, `muesli-text-button.swift`, `muesli-floating-glass-button-style.swift`, `muesli-icon-button.swift`, `muesli-switch-style.swift`, `muesli-key-cap.swift` | Modify | Validation, focus ring gap, disabled ink, toggle glyph and control fixes from the findings |
| `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-panel.swift`, `muesli-action-bar.swift`, `muesli-card.swift`, `muesli-player-controls.swift` | Modify | Menu readability, action bar states, card rules and player control states |
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-notice.swift`, `muesli-menu-label.swift`, `muesli-setting-control.swift`, `muesli-setting-row.swift`, `muesli-empty-state.swift`, `muesli-pane-header.swift`, `muesli-scope-chip.swift`, `muesli-section-header.swift` | Modify | Notice Retry, menu label, setting, empty state, header, chip and section header fixes |
| `app/muesli-native/sources/muesli-native-app/muesli-form-parts.swift`, `muesli-segmented-control.swift`, `muesli-date-field.swift`, `muesli-stepped-slider.swift`, `muesli-inline-table.swift`, `muesli-item-context-menu.swift`, `muesli-menu-panel.swift`, `muesli-tile-grid.swift`, `meetings-folder-browser.swift`, `muesli-person-card.swift`, `muesli-badge.swift`, `muesli-avatar.swift`, `muesli-divider.swift`, `muesli-icon.swift` | Modify | Text area validation, segmented disabled states, date and calendar, slider, inline table, pop-up and menu states, tile and folder tile, person parts, badge, avatar, divider and icon findings |
| `app/muesli-native/sources/muesli-native-app/sidebar-view.swift`, `dashboard-sidebar-overlay.swift`, `meeting-capture-mode-control.swift`, `meeting-discard.swift`, `muesli-recording-confirmation.swift`, `today-card-action.swift`, `meetings-today-overview.swift`, `transcript-bubble.swift`, `live-transcript-view.swift`, `meeting-recording-player-view.swift`, `activity-list-layout.swift` | Modify | Recording alerts, capture mode, sidebar and overlay, transcript bubbles, player and shared activity count |
| `app/muesli-native/tests/muesli-tests/muesli-search-highlight-tests.swift` | Create | Pins colour, weight, background, matching rules and match count wording |
| `app/muesli-native/tests/muesli-tests/search-excerpt-highlight-tests.swift` | Delete | Replaced by `muesli-search-highlight-tests.swift` |
| `app/muesli-native/tests/muesli-tests/muesli-search-bar-tests.swift`, `design-token-export-tests.swift`, `muesli-token-tier-tests.swift`, `design-system-manifest-tests.swift`, `muesli-mode-style-tests.swift` and component test suites | Modify | Updated roles, count style and board behaviour tests |
| `scripts/fork.sh` | Modify | Register the new test suites in `TEST_FILTERS` |
| `app/design-system/DESIGN.md` | Create | App style reference: tokens, type scale, spacing, radii, motion including bklit, component tiers, search highlight, dark theme rules |
| `app/design-system/tokens/tokens.json`, `components.json`, `components/*.md`, `README.md`, `muesli-design-system.html` | Modify/Create | Golden token export, manifest entries, component pages, README entries and HTML specimens |
| `app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/v0.1.1.0.md`, `app/changelog/README.md`, `app/ARCHITECTURE.md`, `app/muesli-native/sources/muesli-native-app/README.md` | Modify | Product docs, changelog and architecture for the component and token changes |
| `app/assets/screenshots/components/dark/`, `app/assets/screenshots/screens/dark/`, both `index.md` and `contact-sheet.html` | Modify | Re-taken component galleries and affected screen renders with indexes |
| `specs/system/010-app-fork-improvements/115-design-review-wave/011-component-library-and-search-highlight/` | Create | This Level 2 packet: spec, plan, tasks, acceptance criteria, checklist, metadata and done-check |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

REQ ids run in one sequence across the tables. A new requirement takes the highest REQ id in its group plus one. Acceptance criteria for these requirements live in `acceptance-criteria.md`, which decides whether the packet may close.

### 4.1 Approved board requirements

The four boards in `builds/audit-components/project/` are the approved visual source of truth for their component surfaces, with `png/` as their approved renders at 1200 by 900. Where a board disagrees with the current component, the board wins. All values use design-system token roles.

| ID | Source | Requirement |
|----|--------|-------------|
| REQ-B01 | `Recording.dc.html`, `png/Recording.png` (1200 by 900, "1. Recording alerts · Separate processing from permanent deletion") | Build the four recording states. Stop warning card 520 by 342: "Stop recording?" with the meeting name, body "Recording will end and processing will begin." and "You can’t resume this recording.", a focused Cancel action with Return key cap, a destructive tinted "Stop and process" action with Command Delete key cap and a quiet "Discard instead…" action with hint "Opens a separate confirmation". Discard during recording card 520 by 406: "Stop and discard?" with the meeting name, body "Audio and the live transcript will be deleted permanently." and "We’ll skip the summary, notes export and meeting hook.", an unchecked checkbox "Keep my written notes as a note-only meeting" with explanation "Unchecked, your written notes will also be deleted.", buttons Cancel focused, "Stop and process instead" and a destructive tinted "Stop and discard" with Command Delete key cap. Discard during processing card 520 by 206: a processing spinner cue instead of a folder, title `Discard “Halvik launch review”?`, body "Processing will stop before notes are saved." and "Audio and transcript will be deleted permanently.", buttons Cancel focused and "Discard and stop processing" with Command Delete key cap, with no live recording choices. Checked state card 520 by 136: checked box "Keep my written notes as a note-only meeting" with "Your written notes will stay in Meetings." and "Audio and the live transcript will still be deleted.". Footer copy: "Return and Escape cancel. Command Delete activates the coral action in the current sheet." Reuse MeetingDiscardSheet, MuesliCard, MuesliButtonStyle and MuesliKeyCap and preserve the existing answers and shortcuts. |
| REQ-B02 | `Capture.dc.html`, `png/Capture.png` (1200 by 900, "2. Capture mode · Name the active source and offer Retry") | Build the capture mode states. Request pending panel 360 by 320: live transcript header, compact selector, green dot, "In person" with "Microphone only" trailing, a progress notice 336 by 62 reading "Switching to Live meeting…" and "Waiting for call audio." with a spinner and the two transcript bubbles. Switch refused panel: the selector reads back "In person" and "Microphone only", the notice uses the warning tint and border with title "Couldn't switch to Live meeting", message "Call audio is off." and a trailing "Retry" button. Retry succeeded panel: selector "Live meeting", trailing "Microphone and call audio". Mode selector at actual size card 1104 by 216: columns CONFIRMED MODE, MINI, COMPACT, RECORDING SOURCE, NEXT ACTION and rows "In person" to "Microphone only" to "Switch to Live meeting", "In person · switching" to "Microphone only" to "Wait for confirmation", and "Live meeting" to "Microphone and call audio" to "Switch to In person". Footer copy: "Announce a refusal once. Keep focus on the selector and make Retry the next Tab stop." Keep the compact selector and actual mode on refusal. |
| REQ-B03 | `Buttons.dc.html`, `png/Buttons.png` (1200 by 900, "3. Buttons · Separate focus from fill and selection") | Build the button state matrix. Regular 28 pt matrix 1104 by 360 with columns REST, HOVER, PRESSED, FOCUS, DISABLED, SELECTED and rows Primary, Secondary, Recording, Destructive, Quiet toggle. Every cell keeps the same width (124 by 28, corner 6). Focus draws the shared 2 pt `accentText` ring outside a 2 pt gap (outer 130 by 34, corner 9) on every variant and on selected controls. Hover overlays are 6 percent black on primary and recording, 6 percent white on secondary and quiet, and destructive tint rises from 10 to 13 percent. Pressed uses 11 percent black and 16 percent destructive tint with a fixed hit area. Disabled uses `surfacePrimary` fill, `listBorder` edge and `textTertiary` label applied once. Only toggles keep a selection: `surfaceSelected` fill, `listIron` edge, white check glyph and "Pinned". Focus on the window background shows Compact 22 pt, Regular 28 pt and Large 36 pt with the same ring and gap. Selected toggle on a raised card 520 by 178 shows Rest "Pin meeting", Selected "Pinned" and Selected plus focus. Footer copy: "Only toggles retain a selection. Use textTertiary once for disabled labels and keep the hit area fixed on press." |
| REQ-B04 | `Validation.dc.html`, `png/Validation.png` (1200 by 900, "4. Fields and editors · Show a correction alongside focus") | Build the field and editor validation states. Needs correction card 536 by 308: persistent label "Playback speed" above a trailing right-aligned field showing "0.3x" with simultaneous 2 pt `accentText` focus ring and 1 pt `destructiveText` invalid edge, a coral warning glyph and message "Enter a number without the x, such as 1.25.", a divider, persistent label "Draft notes" above a 488 by 70 rounded 8 pt well with coral invalid edge, coral warning glyph and message "Write at least one line before saving.". Corrected card: "Playback speed" with value "1.25", neutral edge and green check text "Playback speed is 1.25×.", and "Draft notes" with "Review the screenshots before Friday." and green check "Ready to save.". Output layout card 1104 by 230: label "Output layout", editor well 488 by 82 rounded 8 pt with focus ring and coral invalid edge holding `## Owner` and `{{owner}}`, coral message "Unknown tag {{owner}}. Try {{attendees}} for a list of names." and helper "To name one owner, type their name instead.". Right column with vertical divider: "Filled by the app" chips `{{title}}`, `{{date}}`, `{{attendees}}`, "Written by the model" chips `{{summary}}`, `{{action_items}}`, `{{decisions}}`, action "Create layout" and quiet action "Keep instructions only". Footer copy: "Associate each message with its field. Keep the entered value and move to the first invalid field on submit." Keep the rounded 8 pt well and text editing shortcuts. |

### 4.2 High findings

Every High finding is a requirement. Each names its render in `builds/audit-components/ref/`.

| ID | Render | Requirement |
|----|--------|-------------|
| REQ-H01 | `today-card-stop-warning.png` | Stop recording names processing explicitly ("Stop and process") and reaches at least 4.5 to 1 contrast for its coral label on its destructive tint, instead of about 3.2 to 1, while keeping Discard as a separate step ("Discard instead…" opens a separate confirmation) and preserving Return and Escape for Cancel and Command Delete for Stop. |
| REQ-H02 | `meeting-discard-sheet.png` | Discard during recording opens with the fate of audio, live transcript and written notes, keeps the checkbox off by default with a clearly visible unchecked box and an explanation of both unchecked and checked outcomes, keeps "Stop and process instead" available, and uses a destructive label readable at 4.5 to 1 on its tint. |
| REQ-H03 | `capture-mode-control.png` | The refused capture panel keeps the compact selector and states the actual mode, the failed request and the retry path in text, with a Retry action, announces the failure once without moving focus, and removes the misleading tiny amber triangle beside the almost identical people glyphs. |
| REQ-H04 | `buttons.png` | Every button variant and size draws the shared 2 pt `accentText` focus ring with a 2 pt dark gap so the focused pale primary has a distinct outer silhouette on base and raised surfaces and on selected controls, verified with Tab. |
| REQ-H05 | `field.png` | An invalid field keeps its error edge, shows a persistent label, a correction message and simultaneous keyboard focus, links the message to the input for assistive technology, and preserves trailing numeric alignment. |
| REQ-H06 | `editor.png` | An empty invalid editor keeps its label outside the well, explains what will allow saving, preserves the rounded 8 pt multiline well and text editing shortcuts, and never relies on colour alone. |
| REQ-H07 | `form-parts.png` | The output layout editor identifies the offending tag and a valid replacement beside the editor, keeps the Filled by the app and Written by the model tag groups, and keeps the explicit "Keep instructions only" alternative beside "Create layout". |

### 4.3 Medium findings

Every Medium finding is a requirement. Each names its render in `builds/audit-components/ref/`.

| ID | Render | Requirement |
|----|--------|-------------|
| REQ-M01 | `meeting-discard-sheet-processing.png` | The discard during processing sheet uses a processing cue instead of the large blue folder, names the meeting and a direct deletion warning, drops the live recording choices, and returns focus to the invoking row on cancellation. |
| REQ-M02 | `today-card-action-rows-rest.png` | Live and Stop keep separate roles, the live duration stays visible when Stop dims, the key does not fade alone with no reason, and the reason Stop is unavailable is exposed on the card to pointer and keyboard users. |
| REQ-M03 | `transcript-bubbles.png` | Clarify which speakers can be assigned, show a menu indicator only where assignment is available, expose each available trigger by keyboard, and keep outside timestamps and grouping of consecutive turns. |
| REQ-M04 | `buttons.png` | Size the button matrix and its cells to intrinsic titles so no label wraps or splits a letter, use one disabled foreground (`textTertiary`, applied once), and show verbs suited to recording and deletion in real usage instead of Save changes on every tone. |
| REQ-M05 | `icon-button.png` | Keep the 22 and 28 pt icon button sizes, use an actual toggle glyph for selection so it differs from hover, and give the bare add and close actions accessible names. |
| REQ-M06 | `floating-glass-button.png` | Keep the glass material, standardize disabled ink to the same disabled foreground as ordinary buttons, and verify the focus ring over light and dark content. |
| REQ-M07 | `text-button.png` | Disabled text buttons such as Sign out use `textTertiary` directly with no second opacity reduction. |
| REQ-M08 | `inline-table-parts.png` | Carry the field focus ring and error state into an editing cell, show a rejected edit without collapsing the row, and preserve sort arrows, pinned count and child indentation. |
| REQ-M09 | `date-field.png` | Show invalid input and its correction before a value can disappear on blur, support and document keyboard editing, and keep the calendar icon and localized value. |
| REQ-M10 | `calendar.png` | Add an accepted-format example for ISO entry and a fixture with today, highlighted day and committed selection on separate dates, and verify Escape returns focus to the opener. |
| REQ-M11 | `settings-rows.png` | Standardize the current-choice trigger on one chevron style across settings rows and setting controls, and place microphone and model failures by the affected control with recovery text. |
| REQ-M12 | `dictionary-parts.png` | Name the add control "Add tag", expose hidden tags by keyboard, keep the "+N" overflow distinct from the add control, and keep the Clear filters recovery. |
| REQ-M13 | `search-field.png` | Show the insertion point and focus treatment in context for empty and filled search fields, and keep the search glyph when the prompt disappears. |
| REQ-M14 | `action-panel.png` | Make unavailable commands readable at about 4.5 to 1 rather than about 2.3 to 1 and explain the blocker where relevant, retain grouped rows, coral Delete and right-aligned shortcuts, skip disabled actions on arrow navigation, and return focus to the trigger on Escape. |
| REQ-M15 | `action-bar.png` | Stack full bar specimens so the shortcut strip and hover comparison are not clipped, show the Copy or Open, Ask and Actions groups through focus and press, and keep the separate leading space for counts, notices and undo. |
| REQ-M16 | `menu-label.png` | Use the chevron-less English variant only where the containing trigger already shows an indicator, and keep the compact and inline labels. |
| REQ-M17 | `pop-up-button.png` | Align the paired-chevron contrast with the value, show open, focused and checked states through the custom `MuesliActionPanel`, and demonstrate the presenter rather than only the closed picture. |
| REQ-M18 | `chip.png` | Distinguish selection from focus in one combined specimen and expose the selected value to assistive technology, keeping standalone and grouped chip states consistent. |
| REQ-M19 | `segmented-switch.png` | Keep a muted selected shape while disabled, label the control when shortcut hints are hidden, keep keyed caps on the keyed variant, and keep the compact week selector. |
| REQ-M20 | `sidebar.png` | Test the real 196 pt sidebar and 68 pt rail below 760 pt with selected, hover and keyboard focus together, tighten the extra width around counts and New, and keep the group order. |
| REQ-M21 | `sidebar-overlay.png` | Populate the overlay with actual entries, show Escape dismissal, exclude background focus while open, and return focus to the rail toggle. |
| REQ-M22 | `list-screen.png` | Align the fixture so the "3 matches" count and the shown rows agree or show where the query matched, and keep the compact Today group and scope control. |
| REQ-M23 | `meeting-row.png` | Stack complete rows with title, Recording state and time, show the focused state without cropping the row start, keep the subtle full-width selection, and show row actions on focus as well as hover. |
| REQ-M24 | `folder-tile.png` | Keep the selected name plate coupled to the chart, show keyboard focus separately from hover and selection, and expose dates and counts to assistive technology without relying on bar heights. |
| REQ-M25 | `tile-grid.png` | Use actual folder specimens with one empty tile, one long title and one focused selection, and preserve even gutters and image edge contrast. |
| REQ-M26 | `people-parts.png` | Demonstrate `MuesliPersonCard` and `MuesliAvatarStack` with overflow and a keyboard-opened card with focus return rather than isolated monograms, keep save errors local and load errors in a notice. |
| REQ-M27 | `notice.png` | Add a Retry action to failure notices when the operation supports retry, keep the success check, and keep the short inline tip with dismiss. |
| REQ-M28 | `empty-state.png` | Offer the direct action where permitted, such as Add word for the dictionary empty state, alongside the restrained icon and short title. |
| REQ-M29 | `player-controls.png` | Stack the full state sets including pressed and focus on each skip, name each skip interval in the accessible name, and keep the dominant play and pause circle. |

### 4.4 Low findings

Every Low finding is a requirement. Each names its render in `builds/audit-components/ref/`.

| ID | Render | Requirement |
|----|--------|-------------|
| REQ-L01 | `recording-controls.png` | Keep the verbs, pause bars, play triangle and square, keep black on coral for Stop, and reserve enough space for Resume so the adjacent target stays still. |
| REQ-L02 | `today-card-action-rows-hover.png` | Give the keyboard target its own ring across the full actionable region while keeping the 6 percent hover fill scoped to the row. |
| REQ-L03 | `today-card-action-rows-pressed.png` | Retain the 11 percent pressed fill without compression under Reduce Motion and verify the hit area stays fixed. |
| REQ-L04 | `live-transcript-bubbles.png` | Keep right and left alignment, explicit speakers, the italic unfinished line and its broken edge, and do not read each partial revision aloud. |
| REQ-L05 | `button-shapes.png` | Keep coherent heights across rounded, capsule and circle shapes, and demonstrate flat full-width rows with a pointer near the far edge and a full-width focus outline. |
| REQ-L06 | `icon-label.png` | Preserve the stable baseline as the sparkle grows and treat the glyph as decorative. |
| REQ-L07 | `switch.png` | Keep thumb position, the green on state and disabled distinct from off, apply the same dark separation of the focus ring around the thumb, and test compact off with focus. |
| REQ-L08 | `phosphor-icons.png` | Keep consistent line weights and solid confirmation marks, and check the smallest compound warning glyph at actual size with a text equivalent. |
| REQ-L09 | `key-cap.png` | Preserve modifier chord grouping in one compact cap and use the action name with the full shortcut in accessibility output. |
| REQ-L10 | `shortcut-hint.png` | Keep the same cap geometry and avoid a second focus stop for the hint. |
| REQ-L11 | `setting-control.png` | Keep the toggle aligned with the first line and the explanation subordinate when the description wraps, and label the switch with its title. |
| REQ-L12 | `stepped-slider.png` | Strengthen step marks and unfilled track contrast, keep the Medium label above the thumb and endpoint labels, and verify arrow keys announce each named value. |
| REQ-L13 | `search-bar.png` | Keep query, clear, count and scope on one line, keep trailing controls fixed under a long query, and announce the settled match count. |
| REQ-L14 | `scope-chip.png` | Keep both scopes the same height and allow a consistent 6 pt gap before the chevron, especially after All meetings. |
| REQ-L15 | `keyed-segments.png` | Keep dark caps readable on Notes and Transcript in the shared keyed variant of `MuesliSegmentedControl` and check narrow widths before a second implementation. |
| REQ-L16 | `underline-tabs.png` | Demonstrate focus on another tab while Notes stays active and preserve hint spacing. |
| REQ-L17 | `toolbar-tabs.png` | Keep the General plate, give count and dot badges distinct spoken labels, and keep consistent top corner placement. |
| REQ-L18 | `small-parts.png` | Verify the app icon asset in the host, make expanded and collapsed glyphs distinct, and give the toggle a changing Show or Hide name. |
| REQ-L19 | `dictation-row.png` | Preserve time and source alignment when all three sentences truncate, and make the full text available on keyboard selection. |
| REQ-L20 | `section-header.png` | Keep plain, counted and collapsible groups economical, keep the count with its title, and test disclosure on the whole header. |
| REQ-L21 | `card.png` | Keep 16 pt raised corners with 16 pt padding and 8 pt inset corners with tighter padding, and avoid nesting a second raised outline. |
| REQ-L22 | `folder-browser-parts.png` | Keep sort direction, path and zoom order, stress a long middle folder, and preserve the current location and slider value for keyboard users. |
| REQ-L23 | `avatar.png` | Keep two centered-initial sizes, test duplicate initials with distinct spoken names, and keep the larger header size. |
| REQ-L24 | `badge.png` | Keep compact padding, keep tone in words as well as colour, and avoid styling passive badges like filter buttons. |
| REQ-L25 | `new-feature-badges.png` | Reuse the existing neutral and monospaced `MuesliBadge` variants and reserve the phone glyph for a source that needs explanation. |
| REQ-L26 | `divider.png` | Keep one-point separators as grouping aids and keep surface, list and vertical divider spacing distinct. |
| REQ-L27 | `page-header.png` | Keep the shared title baseline with simple pages, keep the hierarchy of title, copy and action, and test a wrapping subtitle with the action pinned. |
| REQ-L28 | `pane-header.png` | Keep Recommended and size subordinate to the model name and replace a repeated status subtitle with the reason when known. |
| REQ-L29 | `stats-line.png` | Keep bright figures with muted units and wrap between metrics at larger type. |
| REQ-L30 | `preparation-banner.png` | Reuse the progress `MuesliNotice` with its trailing action, keep the two lines and Cancel easy to find, and make the spinner decorative when status is spoken. |
| REQ-L31 | `player.png` | Keep waveform, elapsed time, speed and Space fit, keep the high-contrast playhead, and verify keyboard seeking and spoken elapsed time at both ends. |

### 4.5 Foundation and cross-cutting requirements

| ID | Requirement |
|----|-------------|
| REQ-F01 | Build order and shared names. This phase lands first on the build lane. Children 001 to 010 consume `MuesliSearchHighlight`, `MuesliMatchCount`, the `searchHighlight` theme role, the chart roles and `app/design-system/DESIGN.md` and never duplicate them with a private token, colour or helper. A later child that finds a missing shared token records it as a requirement for this packet or its own child, never as a raw value. |
| REQ-F02 | Shared search highlight component. One design-system component `MuesliSearchHighlight` with its matching logic lives once under `app/muesli-native/sources/muesli-native-app/design-system/`. It exposes term extraction, match ranges, an attributed-string builder and an attributed-text highlighter. Terms are 2 or more letters or digits, lowercased, deduplicated, sorted longest first, and a joined token such as "follow-up" counts whole as well as its parts. Matching is case-insensitive and diacritic-insensitive. Ranges that overlap, touch or sit across one joining mark (hyphen or apostrophe variants) merge into one run. The match draws `textPrimary` at medium weight on the single `searchHighlight` background, with the same foreground and background treatment on title, subtitle, excerpt, note and answer text. Selection plate, citation highlight and playback line tint remain separate states and never imitate a search match. |
| REQ-F03 | Shared search highlight theme token. Replace `searchMatchOpacity` and `searchMatch` in `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift` with one theme role `searchHighlight` that carries the one background treatment (Mist at the hover tint over the palette), and export it in `app/design-system/tokens/tokens.json`. Update `DesignTokenExportTests`, `MuesliTokenTierTests` and every compile-time reference to the removed names so the tree builds and no `searchMatchOpacity` or `searchMatch` remains in app sources or tests. |
| REQ-F04 | One match count style. `MuesliMatchCount` in `design-system/molecules/muesli-search-bar.swift` owns the one count style and wording: "1 match" and "N matches", a `total` for the search bar and an `accessory` for a row, used in a fixed trailing column where a board shows one. Counts distinguish occurrences from records, count each visible item once, and never count a title twice. The shared activity row at `activity-list-layout.swift:99` uses the shared accessory, and children 004 Dictations and 008 activity rows adopt it. |
| REQ-F05 | 011-owned search highlight call sites. `design-system/molecules/muesli-list-row.swift` uses `MuesliSearchHighlight` for its title, subtitle and excerpt slots, replacing the `SearchExcerptHighlight.attributed` call in `subtitleHighlights`. `design-system/atoms/muesli-field-style.swift` keeps the `restingText` hook and routes search-match resting text through the shared highlight. `muesli-inline-table.swift` keeps the `restingText` hook and documents its shared highlight use. `design-system/molecules/muesli-search-bar.swift` owns `MuesliMatchCount` and its test. The owning children adopt or delete the remaining ledger call sites: 001 meeting detail find and bubble tints, 004 Dictionary and People and Dictations, 005 global search and legacy search results, 008 meetings and activity search, 009 chat answer and find, 010 settings and shortcuts search. |
| REQ-F06 | Search highlight test surfaces. New suite `MuesliSearchHighlightTests` in `app/muesli-native/tests/muesli-tests/muesli-search-highlight-tests.swift` pins the foreground colour, medium weight, background role, case-insensitive and diacritic-insensitive matching, joined words, merged ranges and the "1 match" and "N matches" wording, and replaces `search-excerpt-highlight-tests.swift`. `muesli-search-bar-tests.swift` keeps the count wording and total assertions against the shared style. The highlight assertion in `dictionary-list-layout-tests.swift` is updated by 004 when its private helper is deleted, or by this packet if the moved symbol breaks it. Register the new suite in `scripts/fork.sh` `TEST_FILTERS`. |
| REQ-F07 | Chart roles in the design system tokens. Add `chartGrid`, `chartAxisLabel`, `chartCrosshair`, `chartSeries` and the five-step sequential scale `chartSequential1` to `chartSequential5` to `MuesliTheme`, export them in `tokens.json` and document them in `DESIGN.md`. The roles use the app palette, never bklit's indigo series colour. Child 002 consumes them for every chart. |
| REQ-F08 | Other new tokens from the four boards. Add the missing roles and metrics the boards need, including the warning tint surface and border for the refusal notice (`warningTintRest`, `warningBorder`), shared focus ring width and gap metrics (2 pt stroke, 2 pt gap), and any validation or selection role the findings need, to `MuesliTheme` or the owning component metrics, exported to `tokens.json` where theme roles or lengths. No raw colour, radius, spacing, type or motion literal in a screen, and the design-system ratchet never rises. |
| REQ-F09 | App design-system style reference. Create `app/design-system/DESIGN.md` as the app style reference. It records the token tiers (Primitives, Roles, Metrics), type scale, spacing scale, radii, motion including the exact bklit chart motion values and reduced motion mapping, component tiers (atom, molecule, organism and the tier 1 and tier 2 manifest contract), the search highlight and the dark theme rules. The motion values are: load reveal 1100 ms with cubic-bezier(0.85, 0, 0.15, 1), bar stagger ending about 1.2 s with the same easing, heatmap column sweep 1100 ms with 450 ms cell fade and settle, sparkline draw 900 ms, pie tick ring light-up 1.4 s ease-out, crosshair and dot spring stiffness 300 and damping 30, tooltip follow damping 20 with 120 ms fade-out delay, data and range morph 500 ms with rolling digits, diagonal shimmer skeleton, and reduced motion mapped to `accessibilityReduceMotion` that skips reveals and springs and snaps bars. Every later child updates the sections it touches. |
| REQ-F10 | Design-system manifest and docs. Update `app/design-system/tokens/tokens.json`, `app/design-system/components.json` (including a `Search highlight` component entry and every changed component axes, slots and models), a component page under `app/design-system/components/` per new or changed component with the five headings, README five-heading entries with linked open-source references (Untitled UI first, then shadcn/ui, Radix, React Aria or Base UI), and `muesli-design-system.html` anchors and specimens. `DesignSystemManifestTests` parity and unlisted findings stay at 0 and `DesignSystemCatalogTests` passes. |
| REQ-F11 | Operator rules. Every dropdown, picker or menu goes through `MuesliActionPanel`, never a native `NSMenu`, `NSPopUpButton`, SwiftUI `Menu`, `.pickerStyle(.menu)`, `.contextMenu` or `.popover` where a panel belongs. Design-system tokens only, with `DesignSystemConventionTests` and `design-system-baseline.tsv` at or below baseline. Dark only. Everything stays on this Mac. Invented fixtures only, no real names, email addresses or private meeting content. No em dashes and no semicolons in prose, docs, notes and copy. Code comments explain the durable why only and never name packet, task, requirement or acceptance ids. Keep accessibility, keyboard, focus, input method, undo and Reduce Motion behaviour. |
| REQ-F12 | Code style and Mistral review. Code follows `sk-code` style with module headers, MARK sections, doc comments that explain the durable why, consistent naming and no dead code. The tasks end with a Mistral review of component architecture, code style and comments. The review findings are fixed or cited, and the checklist has one row for each of the three reviews. |
| REQ-F13 | Acceptance and proof. Re-render the changed component galleries and affected screens. Record a side-by-side check against each of the four approved boards with render paths and result. The build prints its `ok` line. Two full gate runs pass with zero failures and equal test counts at or above 3182 tests. `scripts/done-check.sh` passes every automated leg, with only Manual and VoiceOver rows tied to the installed app left open for the operator. `validate.sh <folder> --strict --no-recursive` prints `RESULT: PASSED`. Source coverage matches 4 boards, 7 High, 29 Medium and 31 Low requirements with no uncovered finding. |
| REQ-F14 | Product docs and checkers. Update the feature catalog, manual testing playbook, pending changelog and changelog index, architecture docs and the app source README for the component, token and search highlight changes, and keep `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `convention_check.py`, `check_readme_images.py` and `check_set.py` at their baselines. Commit locally with a body and the child Spec trailer, never with `--no-verify`, attribution lines, push or install. |

### 4.6 Search highlight call-site ledger (011 scope)

The parent spec section 5.1 holds the full ledger. The rows this packet owns or keeps building are below. The remaining rows move with their owning child as listed.

| Call site | Today | Required change in 011 | Owner |
|-----------|-------|------------------------|-------|
| `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift:302, 303` | `searchMatchOpacity` and `searchMatch` pair | Replace with the one `searchHighlight` role, exported to `tokens.json`, remove the old names | 011 |
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift:92, 93, 170, 171` | `subtitleHighlights` calls app-local `SearchExcerptHighlight.attributed` | Use `MuesliSearchHighlight` for title, subtitle and excerpt slots | 011 |
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-search-bar.swift:47, 58, 65` | `MuesliMatchCount` defines the accessory label wording | Own the one match count style and its test | 011 |
| `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-field-style.swift:46, 69` | `restingText` hook lets a table cell pass tinted resting text | Keep the hook and route its search usage through the shared highlight | 011 |
| `app/muesli-native/sources/muesli-native-app/muesli-inline-table.swift:76` | `MuesliInlineTextCell` `restingText` hook for a tinted search match | Keep the hook and document its shared highlight use | 011 |
| `app/muesli-native/sources/muesli-native-app/activity-list-layout.swift:99` | Shared activity row uses `MuesliMatchCount.accessory` | Keep the shared accessory, one count style adopted by 004 and 008 | 011 |

Consumer ledger summary, full rows in parent section 5.1:

| Child | Call sites it adopts or deletes |
|-------|---------------------------------|
| 001 | `meeting-detail-view.swift` transcript find bar and bubble find-word tint. Keep citation and playback highlights distinct. |
| 004 | `dictionary-list-layout.swift`, `dictionary-view.swift`, `people-table-layout.swift`, `people-table.swift`, `people-view.swift`, `dictations-view.swift`. |
| 005 | `global-search-panel.swift` local `SearchExcerptHighlight` enum, `global-search-layout.swift`, `muesli-core/global-search-match-text.swift`, `global-search-index.swift`, `global-search-service.swift`, `global-search-worker.swift`, `search-results-view.swift` `snippetText`. |
| 008 | `meetings-view.swift`, `meetings-list-layout.swift`, `activity-feed-view.swift`. |
| 009 | `meeting-chat-response-view.swift` private `highlighted`, `meeting-chat-view.swift` find and slash search. |
| 010 | `settings-section-list.swift`, `settings-window.swift`, `shortcuts-table-layout.swift`. |

### 4.7 Source coverage counts

| Source | Count | Requirement ids |
|--------|-------|-----------------|
| Approved mockup boards | 4 | REQ-B01 to REQ-B04 |
| High findings | 7 | REQ-H01 to REQ-H07 |
| Medium findings | 29 | REQ-M01 to REQ-M29 |
| Low findings | 31 | REQ-L01 to REQ-L31 |
| Foundation and cross-cutting | 14 | REQ-F01 to REQ-F14 |
| **Total** | **85** | |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: All 4 board requirements, 7 High, 29 Medium and 31 Low findings map to requirements and each is satisfied, with the four board requirements proven by the side-by-side check and the component tests.
- **SC-002**: `MuesliSearchHighlight` exists once in the design system with `searchHighlight` as the only theme highlight role, `MuesliMatchCount` owns the only count wording, and `MuesliSearchHighlightTests` pins colour, weight, background, case and diacritic matching and count wording.
- **SC-003**: Chart roles `chartGrid`, `chartAxisLabel`, `chartCrosshair`, `chartSeries` and `chartSequential1` to `chartSequential5`, the board tokens and `searchHighlight` appear in `tokens.json`, and `DesignTokenExportTests` passes without drift.
- **SC-004**: `app/design-system/DESIGN.md` exists with the required sections and exact bklit motion values, and the manifest, component pages, README and HTML catalogue cover every new and changed component with zero parity findings.
- **SC-005**: The four approved boards have a recorded side-by-side result against re-rendered galleries, `check_set.py` prints `RESULT: PASS`, and the four product checkers keep their baselines.
- **SC-006**: `scripts/fork.sh build` prints its `ok` line, two gate runs pass with zero failures and equal counts at or above 3182 tests, `scripts/done-check.sh` passes every automated leg, and `validate.sh <folder> --strict --no-recursive` prints `RESULT: PASSED`.
- **SC-007**: Mistral reviews of component architecture, code style and comments are recorded with findings closed, and the checklist has a row for each.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Children 001 to 010 delete private tint helpers after this packet lands | If 011 renamed the theme token without repointing call sites, the tree would stop building | Repoint every compile-time reference to the removed `searchMatch` names in this packet, keep the shared component usable by the existing helpers until each owner deletes them, and record the owner map in section 4.6 |
| Risk | A per-finding change touches a shared component used by many screens | Medium | Put each fix in the component, pin the state or copy in its existing suite or a new focused suite, and re-render the affected galleries |
| Risk | The new theme roles drift from the token golden export | Medium | Change the Swift theme first, then run the regenerate command the token test prints, and commit `tokens.json` in the same commit |
| Risk | A broad component sweep breaks the convention ratchet or manifest parity | Medium | Keep every value in a theme role or component metric, update `components.json` and docs with the code, and run `DesignSystemConventionTests`, `DesignSystemManifestTests` and `DesignSystemCatalogTests` each pass |
| Risk | The four approved boards are 1200 by 900 sheets while the app renders component galleries at their own sizes | Medium | Compare per surface in the side-by-side record (Recording alerts, Capture mode, Button states, Fields and editors), naming the gallery render path, the board path and the result |
| Risk | The build lane starts from a later head with a higher test count | Low | Record the real baseline at the build head and keep the gate floor at or above 3182 tests, raising it if the starting count is higher |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

The four sheets in `builds/audit-components/project/` (`Recording.dc.html`, `Capture.dc.html`, `Buttons.dc.html`, `Validation.dc.html`) are the approved visual source for their component surfaces. They use the app palette roles: `backgroundBase` behind the sheet, `backgroundRaised` and `surfacePrimary` for cards and notices, `listHairline` and `surfaceBorder` for edges, `textPrimary`, `textSecondary` and `textTertiary` for ink, `accentText` for focus rings, `destructiveText` over `destructiveTintRest` for destructive actions, `warningText` with warning tint and border for the refusal notice, and `successText` for corrected checks. `DESIGN-NOTES.md` records the per-board build cost and component reuse: MeetingDiscardSheet, MuesliCard, MuesliButtonStyle and MuesliKeyCap for Recording, MeetingCaptureModeControl and MuesliNotice for Capture, MuesliButtonChrome and MuesliButtonStyle for Buttons, and MuesliFieldStyle, MuesliTextAreaChrome and MuesliFormSectionHeader for Validation.

The shared search highlight follows one anatomy: the matching logic produces merged ranges from query terms, and the component draws those ranges on the single `searchHighlight` background in `textPrimary` at medium weight. The same logic serves plain strings, attributed answers and table-cell resting text. The component follows the Untitled UI and Raycast text-highlight pattern and names its reference in its design-system entry.

Component tiers stay as the manifest defines. Tier 1 components are single configurable components whose enums are variants. Tier 2 components are a tested behaviour model plus a data-driven Root with named slots. A new shared view starts with the `Muesli` prefix, is listed in `components.json` with a component page, README entry and HTML anchor, and has no page-local copy.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive planning run:

1. One shared search highlight foreground is `textPrimary` at medium weight on one background role `searchHighlight` (Mist at the hover tint), replacing `searchMatchOpacity` and `searchMatch`.
2. The shared component is named `MuesliSearchHighlight` and lives at `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-search-highlight.swift`. The matching rules are the existing `SearchExcerptHighlight` rules: terms of 2 or more characters, lowercased, deduplicated, longest first, joined words whole and in parts, case- and diacritic-insensitive, merged across one joining mark.
3. Chart roles are named `chartGrid`, `chartAxisLabel`, `chartCrosshair`, `chartSeries` and `chartSequential1` to `chartSequential5`.
4. New board tokens include `warningTintRest` and `warningBorder` for the warning notice, and shared 2 pt focus ring width and 2 pt gap metrics.
5. All 31 Low findings are requirements in this child rather than citations to later packets, because the component library owns each shared component even where a later child refines that component's screen surface.
6. The gate floor is 3182 tests in 291 suites, the last recorded gate count at the 110 close. The build lane records the baseline at its own head and raises the floor if that count is higher.
7. The four board side-by-side results are recorded in `scratch/side-by-side.md` and the render evidence in `scratch/render.log`, both local scratch files.
8. Manual and VoiceOver checks that need the installed app stay deferred to the operator and are the only allowed open items in the done-check.
9. This planning run writes only this child folder. It does not edit the parent phase map or another child folder.

Open questions for the operator:

- None blocking. Each default above is recorded as "default, pending operator" for the build lane and the operator to confirm.
<!-- /ANCHOR:questions -->

---

## RELATED DOCUMENTS

- **Parent specification**: `../spec.md` (design review wave, call-site ledger, build order and operator rules)
- **Implementation Plan**: `plan.md`
- **Task Breakdown**: `tasks.md`
- **Verification Checklist**: `tasks.md` and `checklist.md`
- **Acceptance Criteria**: `acceptance-criteria.md`
- **Audit source**: `/Users/michelkerkmeester/muesli-recovery/builds/audit-components/AUDIT.md`, `DESIGN-NOTES.md`, `png/` and `project/`
- **Chart reference**: `/Users/michelkerkmeester/muesli-recovery/proposals/astra-2026-12-19/bklit-chart-research.md`
- **Operator picks**: `/Users/michelkerkmeester/muesli-recovery/proposals/astra-2026-12-19/operator-picks.md`
- **Model packets**: `../../112-merged-meetings-browser/` and `../../110-design-system-conformance/`
- **Design system**: `app/design-system/README.md`, `tokens/tokens.json`, `components.json` and `components/`
- **Graph Metadata**: See `graph-metadata.json`
