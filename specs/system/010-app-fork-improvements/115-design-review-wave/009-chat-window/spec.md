---
title: "Feature Specification: Phase 009: chat window"
description: "Build the six approved audit-chat boards and all 30 audit findings for the separate chat window: fresh draft selection, saved conversation identity, history search, streaming Stop and Escape, model picker, docked and overlay settings, markdown links, slash search, Manage skills, Terminal setup and private mode, with one shared design-system search highlight, aligned design-system docs and re-rendered screens."
trigger_phrases:
  - "chat window redesign"
  - "chat history fresh draft"
  - "chat settings overlay"
  - "chat slash search"
  - "manage skills sheet"
  - "agent terminal notice"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 009: chat window

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator approved all 60 design review boards to build on 2026-12-19 |
| **Status** | Done: closed on 2026-12-19 in the design lane, review round 6 fixed at code head e3928380347048f5d817539284f192a0286ae98c, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-19 |
| **Branch** | `bd-009`, forked from the landed 011 foundation at `c15b6179ad05baff023bf8b5a7064246c2f98e87` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | system/010-app-fork-improvements |
| **Phase** | 009 of 011 |
| **Predecessor** | `../008-meetings-area/spec.md` by number, with `011-component-library-and-search-highlight` as the foundation commit |
| **Successor** | `../010-settings-shortcuts-models/spec.md` |
| **Design** | `builds/audit-chat` with six approved boards, `DESIGN-NOTES.md` and 30 findings (6 High, 15 Medium, 9 Low) |
| **Build Order** | 011 first, landed as a tested foundation commit, then 001 to 010 built in parallel from that commit, with one integrator for shared files (controllers, render routing, manifest, exports, indexes). 011 lands the shared components, the search highlight, the match count style, the A1 component folders and the chart and other tokens first. 009 forks from that commit and reads the landed 011 contract |
| **Handoff Criteria** | 011 is landed and consumed by name, the six approved boards are re-rendered and match side by side, every High, Medium and Low finding is a met requirement, common actions stay always visible and clickable with Command-K as the power path, 009's six board rows for Draft, Docked, Overlay, Slash, Manager and Terminal are written to `../board-ledger.json` and set equal to the approved source boards, two full gate runs pass at or above the recorded baseline with equal counts, `validate.sh --strict --no-recursive` prints `RESULT: PASSED`, and `scripts/done-check.sh` has no automated FAIL |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request

The operator reviewed the refreshed design review page on 2026-12-19, marked all 60 boards Build and said, quoted from `operator-picks.md`:

> "Build all but make sure to check artifact notes and make sure search highlight styling is consistent across ap[p]"

The six audit-chat boards are approved designs for the separate chat window: Draft at 720 by 313, Docked settings at 1040 by 760, Settings overlay at 720 by 760, Slash search at 720 by 620, Manage skills at 760 by 600 and Terminal at 720 by 760. `builds/audit-chat/AUDIT.md` records every finding against the current renders, including 6 High, 15 Medium and 9 Low items, mocked or not.

### Problem Statement

The separate chat window still draws the earlier screens. A fresh draft leaves a history row on the selection plate while the header says New chat and the pane says No chats yet beside three saved chats. History rows repeat the day date on the right and truncate the identifying title words. Chat settings bury the library search switch under Tools while the meeting picker and composer imply a single meeting. With settings open at the default 720 pt width the history column leaves an exposed strip that cuts through the title, answer, chip and editor. The slash list leaves a bright Send arrow under a highlighted Return row while the preview that explains insertion is gone. Hidden skills still appear in slash search while Manage skills says a switch controls the menu. The Terminal notice omits the link to the whole library and mixes provider routing, permissions and enforcement into one paragraph. Chat also tints search matches through its own `MeetingChatView.highlighted` helper and the shared local `SearchExcerptHighlight`, one of several private tinting paths the operator asked to unify.

### Purpose

Build the six approved boards and all 30 findings for the chat window, adopt the one design-system search highlight and match count style that 011 lands and delete the private chat tinting, update the design system and product docs, re-render the chat screens and check them side by side against the boards, pass two full gates and close on the packet done-check.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Read at the planning head `bb70798c` on branch `design-009`:

```text
$ rg -n 'MeetingChatView.highlighted|SearchExcerptHighlight|searchMatch' app/muesli-native/sources/muesli-native-app/meeting-chat-response-view.swift app/muesli-native/sources/muesli-native-app/meeting-chat-view.swift
app/muesli-native/sources/muesli-native-app/meeting-chat-response-view.swift:20:            MeetingChatView.highlighted(MeetingChatView.attributedAnswer(text, citations: citations), terms: highlightTerms)
app/muesli-native/sources/muesli-native-app/meeting-chat-response-view.swift:70:                result[match].backgroundColor = MuesliTheme.searchMatch
app/muesli-native/sources/muesli-native-app/meeting-chat-view.swift:154:        return SearchExcerptHighlight.terms(in: findQuery)
app/muesli-native/sources/muesli-native-app/meeting-chat-view.swift:1199:            Text(SearchExcerptHighlight.attributed(text, terms: findTerms))

$ rg -n 'searchMatch|searchMatchOpacity' app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift
302:    static let searchMatchOpacity = accentTintHover
303:    static var searchMatch: Color { accent.opacity(searchMatchOpacity) }

$ rg -n 'saveDefaultLabel|sidebarTitle|emptyChatsTitle|emptyChatsDetail' app/muesli-native/sources/muesli-native-app/chat-popover-metrics.swift
207:    static let resetLabel = "Reset"
208:    static let saveDefaultLabel = "Save as chat default"
212:    static let sidebarTitle = "Recent"
213:    static let emptyChatsTitle = "No chats yet"
214:    static let emptyChatsDetail = "Ask about your meetings below. ⌘↵ sends."
```

These lines are the current behavior the requirements change: the chat answer and find code carry a private tint and two private helper calls, the theme exposes the old Mist search tint as a raw opacity over accent, the settings action reads Save as chat default, the history header reads Recent, and the empty pane repeats No chats yet with a hint that names only the send shortcut. The six approved boards replace those states with the layouts and copy in section 4.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- The six approved boards in `builds/audit-chat`: Draft, Docked settings, Settings overlay, Slash search, Manage skills and Terminal, including the private-mode Terminal face.
- All 30 audit findings for the chat window: 6 High (C1, F1, G1, J1, K1, L1), 15 Medium (A1, B1, C2, D1, E1, E2, F2, G2, H1, I1, J2, K2, K3, L2, M1) and 9 Low (A2, B2, D2, F3, H2, H3, I2, L3, M2). Every finding is a requirement, mocked or not.
- Adopting the one shared design-system search highlight component, theme token and match count style that 011 lands across the chat answer, Find in chat, slash search and the skills manager, and deleting the private chat tinting in `meeting-chat-response-view.swift` and `meeting-chat-view.swift`.
- Chat tokens and component updates in `app/design-system`: tokens exported to `tokens.json`, `components.json`, the A1 component folder README page `app/design-system/components/<name>/README.md` per new or changed component as 011 landed it, README entries, HTML specimens and the sections 011's `app/design-system/DESIGN.md` touches.
- Tests for the changed behavior in the existing chat suites and new tests named in `plan.md`, registered in `scripts/fork.sh` `TEST_FILTERS`.
- Re-rendering the chat window screens and the chat component states, a side-by-side check against each approved board, the feature catalog, manual testing playbook, changelog, architecture docs and README updates, and the packet records and `scripts/done-check.sh`.
- Visible common actions across the changed chat and Terminal surfaces per parent CC-14: common actions stay always visible and clickable, Command-K stays the power path, no common action is reachable only through a shortcut menu, and Return stays reserved for typing.
- 009's six board ledger rows for Draft, Docked, Overlay, Slash, Manager and Terminal in `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`, set equal to the six approved `builds/audit-chat` boards with source and render hashes, exact viewports, render paths, code SHA, Pass side-by-side decisions and all 30 findings mapped in `fixes`, preserving the other children's rows.

### Out of Scope

- Any other child of 115: 001 transcript search, 002 charts, 003 onboarding, 004 library pages, 005 global search panel and the legacy `search-results-view.swift` snippet, 006 floating surfaces, 007 sidebar and empty states, 008 meetings area and the floating Ask panel shell, 010 settings, shortcuts and models, and 011's own component library findings. 009 owns the shared chat view answer tint even where the floating Ask panel draws it. 008 owns only the floating panel shell from audit-browse.
- Defining a second search highlight, a second match count style or any private tinting helper. 011 owns the definition and its test. 009 consumes it.
- Adding or changing the summary backends, external providers, cloud, accounts, sharing or sync flows. Everything stays on this Mac.
- Installing, releasing or pushing anything.
- Editing transcripts, meetings, recordings or any live library data.
- Changing earlier closed packets or reopening their settled decisions. This packet cites them.
- Editing or removing another child's rows in the shared wave board ledger. Writing 009's six rows into `../board-ledger.json` is the one parent-level file this child updates, and it preserves the other children's rows.

### Files to Change

The build lane changes these files and adds the tests and docs named below. The planning run writes only the packet folder and refreshes the parent graph metadata it must keep valid.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/muesli-native/sources/muesli-native-app/meeting-chat-view.swift` | Modify | Fresh draft identity, header title and scope, Find in chat shared highlight and count, slash list panel and keys, Send suppression, Escape order, Select and Copy actions |
| `app/muesli-native/sources/muesli-native-app/meeting-chat-response-view.swift` | Modify | Delete `MeetingChatView.highlighted` and `MuesliTheme.searchMatch`, route answer runs through the 011 shared highlight, markdown link and task list accessibility, spacing |
| `app/muesli-native/sources/muesli-native-app/chat-popover-chrome.swift` | Modify | History sidebar layout, two-line rows, day headings, footer count and Actions, header empty state, streaming Stop label and Escape hint |
| `app/muesli-native/sources/muesli-native-app/chat-popover-metrics.swift` | Modify | Chat copy, layout tokens, composer minimum-height rule, overlay and dock metrics, find and count rules |
| `app/muesli-native/sources/muesli-native-app/chat-index-layout.swift` | Modify | History section and row meta rules, empty library versus no match wording, count and time below title |
| `app/muesli-native/sources/muesli-native-app/chat-settings-inspector.swift` | Modify | This chat badge, scope switch under Meeting context, copy and action names, creativity default and custom states, notice, live apply |
| `app/muesli-native/sources/muesli-native-app/chat-model-picker.swift` | Modify | Open on the current model, pinned current model name, verb labels for the two Return actions, trailing capability alignment, disclosure chevron |
| `app/muesli-native/sources/muesli-native-app/chat-model-catalog.swift` | Modify if needed | Picker grouping and capability data for the approved model picker board |
| `app/muesli-native/sources/muesli-native-app/chat-skills-menu.swift` | Modify | Prefix-first ranking, shared highlight terms, hidden skill wording, shorter tip, preview only for inputs |
| `app/muesli-native/sources/muesli-native-app/chat-skills-manager-view.swift` | Modify | In menu column label, hidden sentence instead of second toggle, taller instructions box with scroll cue, editing rule beside Duplicate, independent keyboard targets, focus restore |
| `app/muesli-native/sources/muesli-native-app/chat-window-controller.swift` | Modify | Selected session and draft identity, dock and overlay state, restore scroll and sidebar state, focus restore |
| `app/muesli-native/sources/muesli-native-app/agent-terminal-screen.swift` | Modify | Terminal notice structure, separate library link card row, separate Start shell, path truncation and accessible names, private-mode face |
| `app/muesli-native/sources/muesli-native-app/agent-terminal-start-policy.swift` | Modify | Terminal copy constants, private-mode lead sentence, notice visibility and mode-change announcement |
| `app/muesli-native/sources/muesli-native-app/muesli-side-panel.swift` | Modify | Overlay scrim, focus containment, header badge and key cap slots, restore focus |
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift` | Modify | Secondary metadata line below title for history rows and shared highlight slots, keeping the 011 contract |
| `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-panel.swift` | Modify | Described list header and footer slots, whole-row scroll, shared highlight and suppressed Send contract |
| `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift` | Modify | Chat layout roles, panel scrim role and token export inputs |
| `app/muesli-native/sources/muesli-native-app/muesli-stepped-slider.swift`, `muesli-segmented-control.swift` | Modify if needed | Provider default distinct state and Custom-only slider support |
| `app/muesli-native/tests/muesli-tests/chat-popover-layout-tests.swift` | Modify | Fresh draft, history rows, empty states, Escape order, composer height, find highlight tests |
| `app/muesli-native/tests/muesli-tests/chat-settings-and-model-selector-tests.swift` | Modify | Scope placement, overlay and scrim, live scope labels, creativity default, model picker tests |
| `app/muesli-native/tests/muesli-tests/chat-skills-menu-tests.swift` | Modify | Prefix ranking, shared highlight, suppressed Send, Escape draft, hidden skill searchable, manager keys tests |
| `app/muesli-native/tests/muesli-tests/agent-terminal-guardrail-tests.swift` | Modify | Notice, library link, Start caption, path truncation, private-mode tests |
| `app/muesli-native/tests/muesli-tests/chat-markdown-answer-tests.swift` | Create | Markdown link focus, heading spacing, read-only task glyph accessibility, 420 pt wrapping and the Copy action for selected answer text |
| `scripts/fork.sh` | Modify | Add any new chat test suites to `TEST_FILTERS` |
| `app/design-system/tokens/tokens.json` | Modify | Regenerated token export with the chat roles and the 011 highlight token |
| `app/design-system/components.json`, `app/design-system/components/list-row/README.md`, `app/design-system/components/side-panel/README.md`, `app/design-system/components/action-panel/README.md`, `app/design-system/components/stepped-slider/README.md`, `app/design-system/components/segmented-control/README.md` | Modify | Register every new or changed chat component with its axes, slots, parts and model rules and update each changed component's A1 component folder README page from 011 |
| `app/design-system/README.md`, `app/design-system/muesli-design-system.html` | Modify | Component entries, chat sections and HTML specimens aligned with the code and the A1 component folders |
| `app/design-system/DESIGN.md` | Modify | The chat layout, described list, side panel and search highlight sections 011 created |
| `app/feature-catalog/meeting-chat/*`, `app/feature-catalog/app-shell/agent-terminal.md` | Modify | Feature entries for the changed chat surfaces |
| `app/manual-testing-playbook/meeting-chat/*`, `app/manual-testing-playbook/app-shell/agent-terminal.md` | Modify | Scenarios for the changed chat surfaces |
| `app/changelog/v0.1.1.0.md`, `app/changelog/README.md`, `app/ARCHITECTURE.md` | Modify | Changelog and architecture notes for the chat window redesign |
| `app/assets/screenshots/screens/dark/*`, `app/assets/screenshots/screens/index.md`, `contact-sheet.html` | Modify | Re-taken chat renders, indexes and contact sheet |
| `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` | Modify | Add 009's six board rows Draft, Docked, Overlay, Slash, Manager and Terminal with source and render hashes, exact viewports, render paths, bound code SHA, Pass decisions and fixes mapping all 30 findings, preserving the other children's rows |
| `specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/*` | Modify | Packet docs, done-check and build evidence as the build lane closes the packet |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

Every requirement carries its source: an approved board, an audit finding with its severity, or a cross-cutting rule from the parent spec. Every High and Medium finding is a requirement whether or not a board mocks it. Every Low finding is a requirement too, and none is replaced by a later packet.

### Approved boards

| ID | Source | Requirement | Priority |
|----|--------|-------------|----------|
| REQ-001 | Mockup M1 Draft, 720 by 313 | The fresh draft matches the approved Draft board: a 268 pt history sidebar with a 42 pt top search row reading "Search chats…", day headings "Today", "Yesterday" and "Tuesday, 7 October", history rows whose 13 pt semibold title sits above an 11 pt secondary line "2 messages · 09:34", a 36 pt footer with "3 chats", "Actions" and the ⌘K key cap, and a 44 pt header with the sidebar toggle, New chat, the title "New chat" over the model line "GPT-6.1 Sol · Medium" with chevron, find, and the grouped Skills and Settings plate. No history row is selected. The pane shows the chat glyph, "What would you like to know?" and "Use @ to add a meeting or / to choose a skill." The 46 pt composer shows the plus, "Ask a question…" and the disabled arrow send. | P0 |
| REQ-002 | Mockup M2 Docked settings, 1040 by 760 | With settings docked at the wide size, the window shows history, conversation and the 300 pt trailing inspector: header "Chat settings" with the "This chat" badge, the Esc key cap and close, a Meeting context picker row, the Search saved meetings switch directly beneath it with the copy "This chat can search your entire meeting library, including unattached meetings.", a divider, the Model field and its Settings note, a Creativity control showing "Provider default" and "Custom" with the slider only under Custom, Instructions with its Optional badge, helper copy and 86 pt editor, the notice "Files are read when attached. Meeting content goes only to the selected model. Web search is off." and a footer with Reset and "Use for new chats". The conversation shows the gray right-aligned question pill and the 16 pt answer with bold lead phrases. The composer row above shows the removable full meeting chip "Zorvane quarterly planning" and, at its trailing edge, a search glyph with "Can search all meetings". | P0 |
| REQ-003 | Mockup M3 Settings overlay, 720 by 760 | At the 720 pt window with settings open, the inspector overlays the reading area as a 300 pt panel and history collapses or hides temporarily so the conversation reflows into a 420 pt column that shows the full title, question pill, answer, meeting chip and composer without an exposed strip. A light scrim dims the reading area so the inspector has a clear boundary, outside click and Escape dismiss the overlay, Tab stays inside the overlay while it is open, and both panes keep independent keyboard navigation when docked. Dismissal restores the history state, scroll position and focus on the Settings trigger. | P0 |
| REQ-004 | Mockup M4 Slash search, 720 by 620 | Typing "/sum" in the composer opens the anchored Insert skill panel above the composer with header "Insert skill", the live "Keep /sum" for the typed /sum query and the Esc key cap. Rows show Meeting summary with source Meeting template and description "Decisions, action items and a short overview.", Daily recap with Built in and "A summary of today's work and decisions.", Hiring with the Hidden badge and Meeting template and "Candidate summary and next steps.", Meeting with Yours and "A concise summary for the project team.", and Resume my work with Built in and "Pick up the last task you were working on." Matching substrings are marked with the shared highlight. The footer reads "Insert ↵", "Review before sending", "New…", "Import…" and "Manage…". Return inserts the selection for review, Send stays suppressed while the list is open, and Escape keeps the literal draft. | P0 |
| REQ-005 | Mockup M5 Manage skills, 760 by 600 | The Manage skills sheet matches the approved board: an 18 pt "Manage skills" title with "Import SKILL.md…", "New skill" and "Done" actions, a 260 pt list with "Search skills…" and the "In menu" column label over the checkboxes, grouped reorderable rows with drag handles, Hiring unchecked and selected on the plate, and a detail pane with the icon tile, Hiring, "Meeting template" and "Built in" badges, its summary, the hidden explanation box, Reads, Also used for, Tag, an Instructions header with Read only, a taller scrollable instructions box with a visible scroll cue, Duplicate to edit… and Open in Templates, and the note "Built-in skills can't be edited or deleted. Edit a copy instead.". | P0 |
| REQ-006 | Mockup M6 Terminal, 720 by 760 | The Terminal face matches the approved board: the permanent notice leads with the bold sentence "Agents send files and muesli-cli output to their own model provider." and a second sentence that names the summary setting, inherited microphone, contacts, calendar and automation permissions, and that the notice cannot restrict shell commands. The center shows the terminal tile, "Agent terminal" and "Run claude, opencode or pi from your agent folder.". The folders card holds Agent folder and Skill folder with their paths and Change buttons. A separate card row reads "Link your entire meeting library" with "This adds AGENTS.md and links the skill and all saved meetings. Agents in this folder can read every meeting." and a Prepare folder button. Below it sits the Start shell button and the caption "Opens a shell in the agent folder. You choose which agent to run.". The private-mode face keeps the same notice and shows the eye-off glyph with a lead that names private mode and a second line that Terminal is unavailable and where to review the setting. | P0 |

### High findings

| ID | Source | Requirement | Priority |
|----|--------|-------------|----------|
| REQ-007 | High C1, 19c-chat-window-sidebar.png | A fresh draft clears the history selection so no row shows the plate while the header says New chat and the pane shows the empty state. The selected plate, header title and messages bind to the same saved session ID on resume. New chat, keyboard traversal and deleting the active chat are tested, and deleting the active chat selects the next row or returns to a clean fresh draft. | P0 |
| REQ-008 | High F1, 19f-chat-settings-docked.png | The Search saved meetings switch sits directly under the Meeting context picker with the explanation "This chat can search your entire meeting library, including unattached meetings.". The wider scope is reflected beside the draft as a search glyph with "Can search all meetings", and the copy distinguishes permission to search saved meetings from the sources actually used in the answer. The old Tools placement and its buried explanation are removed. | P0 |
| REQ-009 | High G1, 19g-chat-settings-overlay.png | With settings open at the default 720 pt width, history temporarily collapses or hides and the conversation reflows into 420 pt so the title, answer, meeting chip and editor are fully visible and never cut by an exposed strip. Dismissal restores the scroll position, sidebar state and focus on the Settings trigger. | P0 |
| REQ-010 | High J1, 19j-chat-skills-slash.png | While the slash list is open, the active Return action is explicit in the panel header and footer ("Insert ↵" and "Review before sending"), the composer Send control is suppressed or clearly disabled and cannot send the literal draft, Return inserts the selected skill into the draft for review, and Escape keeps the literal draft the person typed. | P0 |
| REQ-011 | High K1, 19k-chat-skills-manager.png | The skills manager and its checkbox column state precisely that hidden skills stay out of the Skills menu and the initial / list while remaining searchable, and one labeled In menu checkbox controls inclusion in the unfiltered lists. The selected hidden skill's detail sentence uses the exact approved board copy "Hidden from the Skills menu and the initial / list. You can still find Hiring by typing /hir or searching Skills." A hidden skill such as Hiring still appears in slash search and Skills search with the Hidden badge. No wording claims that the switch controls search visibility. | P0 |
| REQ-012 | High L1, 19l-chat-window-terminal.png | The folder preparation action repeats the whole-library consequence at the action: a separate Link your entire meeting library row states that it adds AGENTS.md, links the skill and all saved meetings, and that agents in the folder can read every meeting. Folder changes are separated from starting a shell so each click's effect is visible beside its control. | P0 |

### Medium findings

| ID | Source | Requirement | Priority |
|----|--------|-------------|----------|
| REQ-013 | Medium A1, 19-chat-window.png | The empty library state does not repeat "No chats yet" twice within 100 pt. The sidebar keeps one plain "No chats yet" line and the pane invites a question with "What would you like to know?" and "Use @ to add a meeting or / to choose a skill." so the mention hint survives typing. | P1 |
| REQ-014 | Medium B1, 19b-chat-window-conversation.png | History rows move message count and time below the row title so identifying words stay visible. The header keeps the full conversation title and model line without a truncated scope fragment, and when space is tight the full meeting chip at the editor is the single scope control. | P1 |
| REQ-015 | Medium C2, 19c-chat-window-sidebar.png | Each day heading carries its date once and rows do not repeat the date on the right. Message counts and times sit in secondary text below the title. Search with no matches shows "No matching chats" and "Try another search" and is distinct from the empty library line. Search chats stays separate from Find in chat, day grouping is preserved and the footer stays fixed. | P1 |
| REQ-016 | Medium D1, 19d-chat-window-answering.png | While an answer streams, the muted status sits beside the Stop square with a visible Stop label or Escape hint, and the dimmed model, attachment removal and plus controls read as unavailable. Escape closes Find first, then stops the answer, retains the partial answer text and returns focus to the draft. The one-message count and Stop in Send's location stay. | P1 |
| REQ-017 | Medium E1, 19e-chat-model-picker.png | The model picker opens with the current model in view, pins the current model name above the results, and labels the two Return actions with verbs that say what each does: choose for this chat and make the default for new chats. Focus, current choice and default use distinct, non-competing signals. | P1 |
| REQ-018 | Medium E2, 19e-chat-model-picker.png | Thinking, Tools and Vision capabilities align to the trailing edge independent of model name length, and the focused row keeps its settings disclosure chevron. The footer carries the key legend. A filtered list with no current model behaves sensibly and Escape returns focus to the model trigger. | P1 |
| REQ-019 | Medium F2, 19f-chat-settings-docked.png | The inspector names the live scope "This chat" in its header and the future audience "Use for new chats" on the save action, so which edits apply immediately to this chat and which carry to new chats is clear. Edits apply to this chat immediately. Exactly which values persist to new chats is verified by test before the copy ships. | P1 |
| REQ-020 | Medium G2, 19g-chat-settings-overlay.png | The overlay draws a light scrim over the reading area with outside-click dismissal and Escape. Tab stays inside the overlay while it is open, and when the panel is docked both panes keep independent keyboard navigation. | P1 |
| REQ-021 | Medium H1, 19h-chat-answer-markdown.png | Links in a markdown answer are underlined and have a keyboard focus treatment so they no longer read as adjacent prose. Inline code stays distinguished by its face. | P1 |
| REQ-022 | Medium I1, 19i-chat-skills-menu.png | The skills menu tip is shorter, the preview footer is reserved for inputs such as a topic instead of repeating how insertion works, the selected description is not truncated, and Manage… stays reachable in a fixed footer. Meeting templates and Yours rows are visible without scrolling past a long tip. | P1 |
| REQ-023 | Medium J2, 19j-chat-skills-slash.png | Slash search ranks title word prefixes above description matches and embedded-letter matches, so Meeting summary is not pushed below longer description matches. The matching substring is marked with the shared search highlight, rows show whole at rest, the list scrolls independently between fixed controls, and the last custom row is not sliced by the footer. | P1 |
| REQ-024 | Medium K2, 19k-chat-skills-manager.png | The Manage skills header is simplified so the title, one short help line and the actions do not compete. The checkbox column is labelled "In menu", the selected detail shows visibility as a sentence rather than a second editable control, and the editing rule sits beside the Duplicate action. | P1 |
| REQ-025 | Medium K3, 19k-chat-skills-manager.png | The read-only instructions preview is taller and shows a visible scroll cue so no heading is cut in half. Reordering within a group, toggling visibility and opening the detail have separate keyboard targets, and focus returns to the opener after Done. | P1 |
| REQ-026 | Medium L2, 19l-chat-window-terminal.png | The permanent Terminal notice leads with the agent's own model provider, keeps the permission uncertainty and the limit of the notice explicit and drops literal backticks. The launch copy says what Start launches instead of leaving "Nothing runs" ambiguous beside an active preparation command. | P1 |
| REQ-027 | Medium M1, 19m-chat-window-terminal-private.png | The private-mode face leads the center with "Private mode is on" and a second line that says Terminal is unavailable and where to review the setting, without turning private mode off automatically. The warning does not carry more emphasis than the disabled reason. | P1 |

### Low findings

| ID | Source | Requirement | Priority |
|----|--------|-------------|----------|
| REQ-028 | Low A2, 19-chat-window.png | At the 202 pt window height the empty-state display glyph is dropped before reducing the 44 pt composer. The composer hint and tooltip use one consistent shortcut description for send and new line. | P1 |
| REQ-029 | Low B2, 19b-chat-window-conversation.png | The gap before the answer and the gap between a lead phrase and its first bullet are tightened before shrinking type when another turn arrives. Selecting answer text exposes Copy through Actions and the keyboard. | P1 |
| REQ-030 | Low D2, 19d-chat-window-answering.png | Streaming behavior is checked for first tokens, cancellation, retry after failure and Reduce Motion, and the status stays readable outside the documented last-line fade. | P1 |
| REQ-031 | Low F3, 19f-chat-settings-docked.png | Provider default is a distinct unset state for creativity with a clear way back after adjustment, and the slider appears only under Custom. The Thinking control's visibility follows what the selected model supports. | P1 |
| REQ-032 | Low H2, 19h-chat-answer-markdown.png | Markdown answers separate a parent heading from its children with extra space before adding a smaller heading. Long commands and wide tables wrap or scroll at the actual 420 pt pane width, and headings of all six levels stay distinct. | P1 |
| REQ-033 | Low H3, 19h-chat-answer-markdown.png | Read-only task glyphs do not resemble interactive checkboxes, stay out of the tab order, and expose the checked state as text to VoiceOver. | P1 |
| REQ-034 | Low I2, 19i-chat-skills-menu.png | The skills trigger shows a selected plate while open that is distinct from the model glyph, its tooltip names Skills and its slash key, and dismissing the tip keeps keyboard focus in the skills search field. | P1 |
| REQ-035 | Low L3, 19l-chat-window-terminal.png | Long folder paths middle-truncate with the full path available on focus, hover and VoiceOver. The two Change buttons have distinct accessible names. Preparation failure and the already-prepared state are handled and announced. | P1 |
| REQ-036 | Low M2, 19m-chat-window-terminal-private.png | A private-mode change announces the disabled Terminal state and removes hidden Start and setup controls from keyboard navigation and the tab order. What happens to an existing shell when private mode turns on is decided, tested and stated to the person. | P1 |

### Cross-cutting requirements

| ID | Source | Requirement | Priority |
|----|--------|-------------|----------|
| REQ-037 | CC-1 | The shared design-system search highlight exists once, a component plus a theme token with one colour, weight and background treatment, explicit case and diacritic rules and one match count style, defined in `app/muesli-native/sources/muesli-native-app/design-system/` with its 011 test. 009 consumes it and defines no second highlight. | P0 |
| REQ-038 | CC-2 | 009 adopts the 011 shared highlight in the chat answer, Find in chat, slash search and the skills manager, and deletes the private tinting and helpers: `MeetingChatView.highlighted` in `meeting-chat-response-view.swift`, the `SearchExcerptHighlight.terms` and `.attributed` calls in `meeting-chat-view.swift`, and the `MuesliTheme.searchMatch` usage in chat. No private `highlighted`, `highlightTerms`, `snippetText` or `subtitleHighlights` implementation remains in chat code. The landed 011 type and token names are recorded in `scratch/011-names.txt` before the build starts. | P0 |
| REQ-039 | CC-3 | Chat search counts use the one `MuesliMatchCount` style from 011, count occurrences apart from records, count each visible item once and keep a fixed trailing column where the board shows one. The Find in chat match count and slash result counts adopt that style. | P0 |
| REQ-040 | CC-4 | The shared highlight applies to title, subtitle, excerpt, note and answer text with the same foreground and background treatment. Selection plate, citation highlight and playback line tint stay separate states and never imitate a search match. | P0 |
| REQ-041 | CC-5 | Every dropdown, picker or menu in the chat and Terminal surfaces goes through the app's `MuesliActionPanel` or its shared trigger. Never a native `NSMenu`, `NSPopUpButton`, SwiftUI `Menu`, `.pickerStyle(.menu)`, `.contextMenu` or a new `.popover` where a panel belongs. The existing citation `.popover` stays the citation preview, not a menu. | P0 |
| REQ-042 | CC-6 | Design-system tokens only: no raw colour, radius, spacing, type or motion literal in new or changed code. `DesignSystemConventionTests` and its ratchet in `design-system-baseline.tsv` enforce it. A new value is a theme role or component token with its manifest entry and `tokens.json` export. | P0 |
| REQ-043 | CC-7 | Dark only. Everything stays on this Mac. No cloud, account, sharing or sync flow is added. | P0 |
| REQ-044 | CC-8 | No real names, email addresses or private meeting content in tracked files. Use invented fixtures like the approved boards. | P0 |
| REQ-045 | CC-9 | No em dashes and no semicolons in prose, docs, notes and copy. | P0 |
| REQ-046 | CC-10 | Code comments explain the durable why only and never name packet, task, requirement or acceptance ids. | P0 |
| REQ-047 | CC-11 | Keep the existing accessibility, keyboard, focus, IME, undo and Reduce Motion behavior. Any motion honours `accessibilityReduceMotion`. | P0 |
| REQ-048 | CC-12 | Update the design-system manifest and README entries, feature catalog, manual testing playbook, changelog and architecture docs the change touches, and keep the anchor, scenario, convention and README image checkers at their baselines. | P0 |
| REQ-049 | CC-15 | Design system first: update the tokens in `app/design-system/tokens`, `components.json`, a component page per new or changed component, the README and the HTML catalogue `muesli-design-system.html`, and the sections of `app/design-system/DESIGN.md` the change touches. Every new or changed component page uses the A1 component folder layout 011 lands at `app/design-system/components/<name>/README.md` with its five headings. Components follow the atom, molecule and organism tiers with one shared component per pattern and no page-local copies. Code follows sk-code style with inline comments that explain the durable why. The tasks end with a Mistral review of the component architecture, code style and comments, and the checklist has a row for each. | P0 |
| REQ-050 | Parent section 5.4 | The acceptance includes re-rendering the screens and a side-by-side check against each approved board with render paths and result recorded, the fork build printing its `ok` line and two full gate runs passing with zero failures and equal counts at or above the baseline, `scripts/done-check.sh` passing every automated leg with only Manual and VoiceOver rows open for the operator, `validate.sh <folder> --strict --no-recursive` printing `RESULT: PASSED`, and source coverage where every board and every High, Medium and Low finding is a requirement or has a cited later packet. | P0 |
| REQ-051 | CC-13 | Board ledger rows: 009's six board rows for `Draft`, `Docked`, `Overlay`, `Slash`, `Manager` and `Terminal` are written into the machine-readable wave board ledger at `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` in the `boards` list with `child` set to `009-chat-window` and preserving the other children's rows. Each row records its `board` name and unique `source_id` `builds/audit-chat/project/<Board>.dc.html` with its SHA-256 `source_hash`, exact `viewport` (`720x313` Draft, `1040x760` Docked, `720x760` Overlay, `720x620` Slash, `760x600` Manager, `720x760` Terminal), proposed `region` for comparisons, `fixture`, `state`, production `route`, `owner`, `test`, actual `render_path` under `app/assets/screenshots/screens/dark/` (`19c-chat-window-sidebar.png`, `19f-chat-settings-docked.png`, `19g-chat-settings-overlay.png`, `19j-chat-skills-slash.png`, `19k-chat-skills-manager.png`, `19l-chat-window-terminal.png`) with its SHA-256 `render_hash`, `code_sha` bound to the rendered code, `side_by_side` decision and `fixes` naming every requirement id the row covers so the 6 board requirements and all 30 findings map across the six rows. The six rows are set equal to the six approved source boards. A collage, screenshot viewer, repeated render or deferred board cannot close 009. | P0 |
| REQ-052 | CC-14 | Common actions are always visible and clickable. Command-K stays as the power path, and no common action is reachable only through a shortcut menu. Return stays reserved for typing. | P1 |

### Source coverage counts

| Source | Count | Requirement ids |
|--------|-------|-----------------|
| Mockup boards | 6 | REQ-001 to REQ-006 |
| High findings | 6 | REQ-007 to REQ-012 |
| Medium findings | 15 | REQ-013 to REQ-027 |
| Low findings | 9 | REQ-028 to REQ-036 |
| Cross-cutting rules | 16 | REQ-037 to REQ-052 |
| **Total** | **52** | |

The 30 findings map one to one: A1 REQ-013, A2 REQ-028, B1 REQ-014, B2 REQ-029, C1 REQ-007, C2 REQ-015, D1 REQ-016, D2 REQ-030, E1 REQ-017, E2 REQ-018, F1 REQ-008, F2 REQ-019, F3 REQ-031, G1 REQ-009, G2 REQ-020, H1 REQ-021, H2 REQ-032, H3 REQ-033, I1 REQ-022, I2 REQ-034, J1 REQ-010, J2 REQ-023, K1 REQ-011, K2 REQ-024, K3 REQ-025, L1 REQ-012, L2 REQ-026, L3 REQ-035, M1 REQ-027, M2 REQ-036. No Low finding is replaced by a later packet, so all nine stay requirements. The same 6 boards and 30 findings are the approved source set 009 writes as its six board rows in `../board-ledger.json` under REQ-051, with `fixes` mapping REQ-001 to REQ-036 across the six rows.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The six chat screens match the six approved boards in a recorded side-by-side check and pass `scripts/check_set.py`.
- **SC-002**: Every High, Medium and Low finding in `builds/audit-chat/AUDIT.md` maps to a requirement and a passing test or recorded render check.
- **SC-003**: No private search tint remains in the chat sources, and the chat answer, Find in chat, slash search and skills manager use the 011 shared highlight and count style.
- **SC-004**: The design system records every new or changed chat component and token, the README, HTML catalogue and DESIGN.md agree with the code, and all doc checkers keep their baselines.
- **SC-005**: The fork build prints its `ok` line, two gate runs pass with zero failures and equal counts at or above the captured baseline, `scripts/done-check.sh` shows no automated FAIL and `validate.sh` prints `RESULT: PASSED`.
- **SC-006**: Common actions stay always visible and clickable across the changed chat and Terminal surfaces, Command-K remains the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing.
- **SC-007**: 009's six board rows for Draft, Docked, Overlay, Slash, Manager and Terminal are complete in `../board-ledger.json` and set equal to the six approved `builds/audit-chat` boards, with source and render hashes, exact viewports, render paths, bound code SHA, Pass side-by-side decisions and all 30 findings mapped.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | 011 shared search highlight type, token and match count style | 009 cannot delete its private tint or fulfil the operator's consistency rule without them | 011 builds first. 009 records the landed names in `scratch/011-names.txt` and reads 011's landed shared files before editing |
| Dependency | 005 deletes the local `SearchExcerptHighlight` enum from `global-search-panel.swift` | Chat files that still call it fail to compile once 005 lands | 009 deletes every chat reference to `SearchExcerptHighlight` in the same change |
| Dependency | 008 owns the floating Ask panel shell while 009 owns the shared chat answer view | Two children touch `meeting-chat-view.swift` and `meeting-chat-response-view.swift` | 009 reads 008's landed diff first, keeps its contract and changes only the shared chat answer and chat window behavior |
| Dependency | Existing shared components changed by 011 and 009 (`MuesliListRow`, `MuesliActionPanel`, `MuesliSidePanel`, `MuesliReorderableRow`) | Conflicting edits or duplicated components | 009 reads the landed 011 component pages and types, extends them in place and adds no page-local copy |
| Risk | The 720 pt overlay refocus or Tab containment could trap focus or lose the reading position | Keyboard users lose context | Tests pin Escape order, Tab containment, restoration of scroll position, sidebar state and trigger focus |
| Risk | A private mode switch could leave a running shell reachable or hidden controls in the tab order | Privacy or keyboard surprise | Test the face, focus order and an existing shell before and after the mode change and state the outcome |
| Risk | The test baseline grows as 011 and 001 to 008 land | A fixed test floor could be stale | Capture the lane baseline in `scratch/baseline.txt` before edits and keep both gate counts equal and at or above it |
| Risk | Manual and VoiceOver checks need the installed app and nothing may be installed while recording | Those checks cannot run in the build lane | Keep them operator rows in `scratch/manual.md`, the only allowed open items |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

The six approved boards in `builds/audit-chat/project/` and their images in `builds/audit-chat/png/` are the visual source of truth, and `builds/audit-chat/DESIGN-NOTES.md` records the intent and build cost per board. The audit findings win where a board mocks a state that still carries a finding. The boards reuse the app's shared components: `MuesliSearchField`, `MuesliListRow`, `MuesliSelectionPlate`, `MuesliEmptyState`, `MuesliActionBar`, `MuesliPaneHeader`, `MuesliSwitchStyle`, `MuesliRemovableTag`, `MuesliSegmentedControl`, `MuesliSteppedSlider`, `MuesliNotice`, `MuesliKeyCap`, `MuesliActionPanel`, `MuesliActionRow`, `MuesliBadge` and `MuesliReorderableRow`. Every new or changed shared component is recorded in the design system as an atom, molecule or organism with one shared implementation, no page-local copies and token-only values. The approved boards also update the component entries and `app/design-system/DESIGN.md` sections named in `plan.md`.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken in this non-interactive planning run, pending the operator:

1. The exact Swift type and token names for the shared search highlight and match count come from 011 when it lands. 009 records them in `scratch/011-names.txt` and uses those names everywhere. If 011 differs from any example wording in this packet, 011's landed names win.
2. 011 first, landed as a tested foundation commit, then 001 to 010 built in parallel from that commit, with one integrator for shared files (controllers, render routing, manifest, exports, indexes). 009 forks from that commit and reads the landed 011 contract and the integrator's merged 008 and 009 shared-file deltas for every shared file it touches.
3. 009 owns the shared chat view answer tint wherever the chat answer is drawn, including the floating Ask panel. 008 owns only the floating panel shell from audit-browse.
4. The boards are the copy source for the fresh draft and the settings panels: "What would you like to know?", "Use @ to add a meeting or / to choose a skill.", "This chat", "Use for new chats", "Can search all meetings", "This chat can search your entire meeting library, including unattached meetings.", "Keep /sum", "Insert skill", "Review before sending", "Link your entire meeting library" and "Opens a shell in the agent folder. You choose which agent to run.". The history header "Recent" is dropped to match the Draft board.
5. Docking rule: the inspector docks when the window has room for the 268 pt history, at least a 420 pt conversation column and the 300 pt inspector (the approved Docked board at 1040 pt is the reference). Below that width it overlays, and at the default 720 pt width the overlay hides history temporarily so the conversation gets 420 pt. Dismissal restores the previous state.
6. Creativity shows Provider default as a distinct unset state with a way back and reveals the slider only under Custom. Thinking follows the selected model's supported efforts. The exact values that persist with "Use for new chats" are verified in tests before the build closes.
7. Private mode never turns off automatically. The disabled face leads with "Private mode is on", names where to review the setting, and records and tests what happens to an existing shell.
8. The test floor at planning is 3179 tests from the newest recorded gate count in the repository. The build lane records its own start baseline in `scratch/baseline.txt` and requires both runs at or above it with equal counts and zero failures.
9. Manual and VoiceOver rows stay deferred to the operator in `scratch/manual.md` and are the only allowed open items.
10. The planning commit touches only the 009 packet folder and the parent `graph-metadata.json` children entry needed to keep phase parent 115 validating. The parent spec.md phase map is not edited.
11. The six 009 rows of `../board-ledger.json` use `child` `009-chat-window` and snake_case `source_id`, `source_hash`, `viewport`, `region`, `fixture`, `state`, `route`, `owner`, `test`, `render_path`, `render_hash`, `code_sha`, `side_by_side` and `fixes`, with `code_sha` the build commit whose tree was rendered and `fixes` naming every requirement id the row covers across REQ-001 to REQ-036.
12. Common actions stay visible and clickable in each changed surface's footer or action bar per parent CC-14, with the chat history footer drawn through `MuesliActionBar` and its Command-K key cap, and bare Return reserved for typing rather than a common action.
<!-- /ANCHOR:questions -->

---

## RELATED DOCUMENTS

- **Parent spec**: `../spec.md` with the Phase Documentation Map, cross-cutting requirements and search highlight call-site ledger
- **Approved boards**: `builds/audit-chat/png/` and `builds/audit-chat/project/` with `Draft`, `Docked`, `Overlay`, `Slash`, `Manager` and `Terminal`
- **Audit findings**: `builds/audit-chat/AUDIT.md` and `builds/audit-chat/DESIGN-NOTES.md`
- **Operator picks**: `proposals/astra-2026-12-19/operator-picks.md`
- **Current renders**: `app/assets/screenshots/screens/dark/` and `app/assets/screenshots/screens/index.md`
- **Design system**: `app/design-system/README.md`, `app/design-system/components.json`, `app/design-system/tokens/tokens.json` and `app/design-system/components/<name>/README.md`
- **Board ledger**: `../board-ledger.json` with 009's six board rows for Draft, Docked, Overlay, Slash, Manager and Terminal and all 30 findings mapped, populated before the child closes
- **Model packets**: `../../112-merged-meetings-browser/` and `../../110-design-system-conformance/`
- **Graph metadata**: `graph-metadata.json`
