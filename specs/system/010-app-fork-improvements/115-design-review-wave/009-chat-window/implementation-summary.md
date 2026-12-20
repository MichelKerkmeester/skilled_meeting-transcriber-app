---
title: "Implementation Summary: Phase 009 chat window"
description: "The separate chat window rebuilt on the six approved audit-chat boards and thirty findings, with fresh draft identity, two-line history rows, docked and overlaid settings, shared search highlight adoption, model picker verbs, ranked slash search, Manage skills visibility copy, the Terminal notice and private-mode face, design-system tokens and component pages, docs, tests and re-taken renders."
trigger_phrases:
  - "chat window implementation summary"
  - "phase 009 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/115-design-review-wave/009-chat-window"
    last_updated_at: "2026-12-19T19:15:00Z"
    last_updated_by: "bd-009"
    recent_action: "Implemented the chat window boards, tests, design-system updates, docs and packet records"
    next_safe_action: "Run the render, fork build, two gates and strict validator, then bind the ledger and logs"
    blockers:
      - "Manual and VoiceOver walkthrough rows await the operator in the installed app"
    key_files:
      - "scratch/build.log"
      - "scratch/gate1.log"
      - "scratch/gate2.log"
      - "scratch/render.log"
      - "scratch/board-check.md"
      - "scratch/manual.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "bd-009-build-2026-12-19"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions:
      - "The three H1 headings in scratch/review.md carry the recorded self-review because the lane brief forbids dispatching other agents or CLIs"
      - "The 011 shared highlight uses its background tint in the slash list where the board drew an underline, following the shared highlight requirement"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary: Phase 009 chat window

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Status

Done: closed on 2026-12-19 in the design lane, review round 6 fixed at code head e3928380347048f5d817539284f192a0286ae98c, manual checks in the running app deferred to the operator. The fork build, both gate runs, the screenshot render, `scripts/done-check.sh` and the strict validator results are recorded below.

<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What was built

### Approval boards and findings

- Draft: `app/muesli-native/sources/muesli-native-app/chat-popover-metrics.swift:16` fixes the 268 point history, 420 point reading, 300 point inspector and 988 point dock rule. `app/muesli-native/sources/muesli-native-app/chat-popover-chrome.swift:437` replaces the old Recent heading with the 42 point search row, groups rows by day with the metadata line below the title at line 552, and ends with the fixed 36 point `MuesliActionBar` at line 636. `app/muesli-native/sources/muesli-native-app/meeting-chat-view.swift:330` renders the shared frame, empty pane invitation and composer. The empty state reads the full surface height at line 305 and keeps the glyph at 313 points through `chat-popover-metrics.swift:127`.
- Docked settings: `app/muesli-native/sources/muesli-native-app/chat-settings-inspector.swift:55` builds the inspector on `MuesliSidePanel` with the This chat badge, Esc key cap, Meeting context at line 86, Search saved meetings directly below at line 96, Model, Thinking when supported, Creativity at line 154, Instructions at line 200, the notice at line 233 and the footer at line 237. `app/muesli-native/sources/muesli-native-app/meeting-chat-view.swift:855` draws the full meeting chip and the Can search all meetings scope beside it.
- Settings overlay: `app/muesli-native/sources/muesli-native-app/chat-window-controller.swift:135` hides history through `ChatPopoverMetrics.overlayHidesHistory` at `chat-popover-metrics.swift:122`, keeping the 420 point conversation column. `app/muesli-native/sources/muesli-native-app/meeting-chat-view.swift:282` draws `MuesliTheme.chatScrim`, outside-click dismissal and the Escape order, and `setInspector` at line 230 returns focus to the Settings trigger. `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-side-panel.swift:34` contains the overlay focus section.
- Slash search: `app/muesli-native/sources/muesli-native-app/meeting-chat-view.swift:912` builds a real `MuesliActionPanel` with the Insert skill header, the live `Keep /<query>` label from the typed query and Esc, ranked rows using the shared highlight, the fixed footer actions and suppressed Send. `app/muesli-native/sources/muesli-native-app/chat-skills-menu.swift:147` ranks title prefixes first, `meeting-chat-view.swift:767` suppresses Send while the query is active, and `meeting-chat-view.swift:1007` inserts the choice for review while Escape retains the literal draft.
- Manage skills: `app/muesli-native/sources/muesli-native-app/chat-skills-manager-view.swift:70` lays out the 760 by 600 sheet, the 260 point In menu list at line 136, the detail pane at line 209, the taller instructions box and scroll cue, Duplicate to edit beside the editing rule and the focus restore. `app/muesli-native/sources/muesli-native-app/chat-skills-menu.swift:53` returns the exact approved hidden explanation sentence for Hiring, keeping hidden skills searchable with the Hidden badge.
- Terminal and private mode: `app/muesli-native/sources/muesli-native-app/agent-terminal-screen.swift:157` draws the provider-led notice, folder card, separate library link card at line 272 and separate Start shell at line 436. `app/muesli-native/sources/muesli-native-app/agent-terminal-start-policy.swift:66` owns the notice lead and detail, the Start caption at line 94 and the private-mode title and detail at lines 87 to 92. `agent-terminal-screen.swift:71` announces the private-mode change and the face policy removes setup controls from the tab order.
- Model picker and markdown answers: `app/muesli-native/sources/muesli-native-app/chat-model-picker.swift:39` defines the verb labels and picker sections, the pinned current model line is the shared `MuesliModelPickerHeader` component in `design-system/molecules/muesli-model-picker-header.swift:10`, and `meeting-chat-view.swift:244` opens the picker on the current row with trailing capability badges. `app/ai-elements-swift/sources/ai-elements-swift/ai-response.swift:9` adds `AIResponse`'s underline links at line 26, inline code at line 29, theme-driven heading spacing at line 95, block spacing and blank height from the host theme at lines 41, 47 and 89, and the read-only task mark at line 142. The answer Copy action at `app/muesli-native/sources/muesli-native-app/meeting-chat-view.swift:1311` copies the whole answer text from the button and reads no other editor's selection.

### Shared search highlight and tokens

- The chat answer calls `MuesliSearchHighlightLogic.highlighted` at `app/muesli-native/sources/muesli-native-app/meeting-chat-response-view.swift:18`. Find in chat terms come from `MuesliSearchHighlightLogic.terms` at `meeting-chat-view.swift:154`, the match count uses `MuesliMatchCount.label` at line 603, the slash rows carry `highlightTerms` at line 917, the history rows highlight titles at `chat-popover-chrome.swift:553` and the skills manager rows highlight at `chat-skills-manager-view.swift:179`.
- `MeetingChatView.highlighted` and the private `SearchExcerptHighlight` usage are deleted from the chat files. The old `searchMatch` and `searchMatchOpacity` roles are gone from `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift`. `chatScrim` and `chatScrimOpacity` live at lines 316 and 317, while `searchHighlight` stays the one 011 role at line 313.
- `app/muesli-native/sources/muesli-native-app/chat-popover-metrics.swift:16` holds `MuesliChatLayout`, exported into `app/design-system/tokens/tokens.json` in the chat metrics group alongside the chat scrim roles. The regenerated export was produced by `MUESLI_WRITE_TOKENS=1 swift test --filter DesignTokenExportTests`.

### Design system and product docs

- The manifest and A1 component folder pages are aligned in `app/design-system/components.json`, `app/design-system/components/list-row/README.md`, `side-panel/README.md`, `action-panel/README.md`, `stepped-slider/README.md` and `segmented-control/README.md`. Each page carries the five headings and relative symlinks to the real Swift source and gallery PNG. `app/design-system/README.md`, `app/design-system/muesli-design-system.html`, `app/design-system/DESIGN.md` at lines 122 to 149 and `app/design-system/styles/mapping.md` record the search highlight, chat layout, scrim and Provider default rules.
- Product docs updated in `app/feature-catalog/meeting-chat/`, `app/feature-catalog/app-shell/agent-terminal.md`, `app/manual-testing-playbook/meeting-chat/`, `app/manual-testing-playbook/app-shell/agent-terminal.md`, `app/changelog/v0.1.1.0.md` at line 88, `app/changelog/README.md` and `app/ARCHITECTURE.md` at line 161. Feature catalog line anchors were repointed only where the shared component edits moved code, keeping the known agent-terminal anchor as the single baseline violation.

### Tests

- `app/muesli-native/tests/muesli-tests/chat-popover-layout-tests.swift:229` covers the Draft identity, history meta, empty states, Escape order, dimmed streaming controls, the 202 point composer and the shared highlight replacement at line 372.
- `app/muesli-native/tests/muesli-tests/chat-settings-and-model-selector-tests.swift:417` covers the scope placement, overlay at 720 points at line 439, live scope labels at line 459, distinct Provider default at line 487 and the model picker at lines 507 and 528.
- `app/muesli-native/tests/muesli-tests/chat-skills-menu-tests.swift:279` covers slash ranking, suppressed Send at line 296, shared highlight at line 320, hidden skill search and exact hidden sentence at line 335, shorter tip focus at line 355 and manager keyboard targets at line 373.
- `app/muesli-native/tests/muesli-tests/agent-terminal-guardrail-tests.swift:124` covers the library link row, Start copy at line 139, path truncation and accessible Change names at line 154, private mode lead and announcement at line 176 and ending a running shell at line 195.
- New `app/muesli-native/tests/muesli-tests/chat-markdown-answer-tests.swift:30` covers link focus and read-only tasks at line 32, heading spacing at line 68, 420 point wrapping at line 84 and answer Copy through Actions and the keyboard at line 106. `scripts/fork.sh` registers `ChatAnswerMarkdownTests` in `TEST_FILTERS`.

### Review round 1 fix

- `MeetingChatCopyButton` in `app/muesli-native/sources/muesli-native-app/meeting-chat-view.swift:1690` copies its own answer text through `NSPasteboard.general.setString(text, forType: .string)` at line 1698. The selection-aware branch and `MeetingChatAnswerSelection` are deleted, so a selection in the composer or the settings instructions editor can no longer reach the answer's Copy action.
- `markdownSelectionExposesCopy` in `app/muesli-native/tests/muesli-tests/chat-markdown-answer-tests.swift:106` pins the answer Copy button and its whole-answer pasteboard write without a first-responder read, with the hover action strip still exposing Copy through focus and Actions.
- The 27 affected screen and component renders were re-taken at the fix head `625a707a0b1c66fb22647cb0c88f521314655083` and remain pixel for pixel identical, with the screen and component index Head lines and the six 009 board ledger rows bound to the fix head.

### Review round 2 fix

- `MuesliTheme.inlineCode` at `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift:476`, read from `MuesliMetrics.inlineCode` at line 44, is the named 14 point system monospaced font role that follows the window zoom. `app/muesli-native/sources/muesli-native-app/meeting-chat-response-view.swift:62` assigns `MuesliTheme.inlineCode()` to inline code runs, and no raw `.system(size: 14, design: .monospaced)` literal remains.
- `app/design-system/tokens/tokens.json:779` exports `inlineCode` with fontSize 14, fontWeight 400 and fontDesign monospaced. `app/muesli-native/tests/muesli-tests/design-token-export-tests.swift:189` reads the optional design from the theme manifest list, line 285 writes `fontDesign` for a non-default face and line 367 requires the monospaced inline code entry. `chat-markdown-answer-tests.swift:63` pins the named role and `app/muesli-native/tests/muesli-tests/muesli-metrics-tests.swift:103` pins the actual-size font and its 200 percent zoom size.
- `app/design-system/DESIGN.md:62`, `app/design-system/styles/mapping.md:171`, `app/design-system/README.md:55` and `app/design-system/muesli-design-system.html:567` document the inline code role in the type scale and catalogue.
- `app/feature-catalog/app-shell/phosphor-icons.md` repoints its `glyphSmall` and `glyphWeightLine` anchors to `muesli-theme.swift:128` and `:134` after the added role moved those lines, keeping the catalog checker at its one known agent-terminal violation.
- The 27 affected screen and component renders were re-taken at the fix head `da279a28c677ae83534b88ccb14362096a18c20e` with the screen and component index Head lines and the six 009 board ledger rows bound to the fix head.

### Review round 3 fix

- `app/design-system/components.json:352` records the Action bar `barHeight` axis with 38 and 36 in unzoomed points, and `:664` records the Empty state `showsGlyph` axis with `true` and `false`. `app/design-system/components/action-bar/README.md:7` and `app/design-system/components/empty-state/README.md:7` document each axis with Anatomy, Variants and Swift signatures updated, and `app/muesli-native/tests/muesli-tests/design-system-manifest-tests.swift:40` accepts typed primitive axes in the manifest reader.
- `app/design-system/components.json:887` adds the `header`, `selected row` and `footer actions` slots to Menu trigger. `app/design-system/components/menu-trigger/README.md:5`, `:7` and `:19` document the slots and parameter list, and `app/design-system/README.md:1711`, `:1713` and `muesli-design-system.html:1646` align the catalogue entries.
- `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-bar.swift:45` renames the instance property to `barHeight`, and `app/muesli-native/sources/muesli-native-app/chat-popover-chrome.swift:642` passes the chat footer height through that axis.
- `app/muesli-native/sources/muesli-native-app/chat-index-layout.swift:91` removes the dead `now` parameter, calendar check and identical ternary, so every history meta line formats the time. The unused `accessories` helper and its `chatRowAccessories` test are deleted.
- `app/muesli-native/sources/muesli-native-app/meeting-chat-view.swift:914` keeps only the ranked slash matches helper after the dead private `slashGroups` wrapper is deleted. `app/muesli-native/sources/muesli-native-app/chat-skills-menu.swift` drops the identity `suppressesSend` wrapper, and `app/muesli-native/tests/muesli-tests/chat-skills-menu-tests.swift:296` asserts the real `showsSend: skillQuery == nil` and `if !showsSend` composer wiring.
- `app/ai-elements-swift/sources/ai-elements-swift/ai-response.swift:12` routes `AIMarkdownHeadingSpacing.topPadding(level:metric:)` through `theme.metric` at `:117`, and `app/muesli-native/tests/muesli-tests/chat-markdown-answer-tests.swift:68` proves a metric scale doubles the scale. `app/muesli-native/sources/muesli-native-app/chat-model-picker.swift:129` and `app/design-system/DESIGN.md:108` document why `ChatModelPickerHeader` stays page-level chat chrome. `app/design-system/README.md:54` splits the semicolon into two sentences, and `app/feature-catalog/meeting-chat/chat-quick-actions.md:39` repoints the moved prepare anchor.
- The 27 affected screen and component renders were re-taken at the fix head `18324a18ed2c2f9a43014ba87ae4883c224c376a` with the screen and component index Head lines and the six 009 board ledger rows bound to the fix head.

### Review round 4 fix

- `app/muesli-native/sources/muesli-native-app/meeting-chat-view.swift:934` draws `ChatSkillsMenu.slashKeep(query.query)` and `app/muesli-native/sources/muesli-native-app/chat-skills-menu.swift:34` returns `Keep /<query>`, so `/hir` reads `Keep /hir` and `/sum` reads `Keep /sum`. `app/muesli-native/tests/muesli-tests/chat-skills-menu-tests.swift:295` asserts both queries and the interpolated view wiring.
- `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift:116` adds the `titleWeight` slot with the medium default and uses it at `:143`, `:155` and `:213`. `app/muesli-native/sources/muesli-native-app/chat-popover-chrome.swift:560` opts the chat history rows into semibold, so every other `MuesliListRow` consumer keeps its medium title. The manifest, component page, README, HTML catalogue and list-row gallery record the slot.
- `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-model-picker-header.swift:10` defines the shared `MuesliModelPickerHeader` in the molecules tier with a manifest entry at `app/design-system/components.json`, the component page `app/design-system/components/model-picker-header/README.md` and the `model-picker-header` gallery. `app/muesli-native/sources/muesli-native-app/meeting-chat-view.swift:250` and `app/muesli-native/sources/muesli-native-app/chat-settings-inspector.swift:50` use it, the old page-local type is deleted from `chat-model-picker.swift`, and `app/design-system/DESIGN.md` removes the exemption and names the component in section 5a.
- `app/muesli-native/sources/muesli-native-app/chat-skills-menu.swift` deletes the unused `slashGroups` wrapper and `app/muesli-native/tests/muesli-tests/chat-skills-menu-tests.swift:109` and `:136` migrate the hidden and description assertions to `slashMatches`.
- `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift:140` adds the exported Markdown rhythm roles `markdownBlockSpacing` 6, `markdownBlankHeight` 4 and `markdownHeadingTop1` to `markdownHeadingTop6` 16, 14, 12, 10, 8 and 6 in the `markdown` group of `app/design-system/tokens/tokens.json`. `app/muesli-native/sources/muesli-native-app/meeting-chat-response-view.swift:47` supplies them through `AIElementsTheme` at `app/ai-elements-swift/sources/ai-elements-swift/ai-elements-theme.swift:29`, and `app/ai-elements-swift/sources/ai-elements-swift/ai-response.swift:41`, `:47`, `:51`, `:89` and `:95` read the theme values. `AIMarkdownHeadingSpacing` and the static spacing literals are removed, and `app/muesli-native/tests/muesli-tests/chat-markdown-answer-tests.swift:68` and `:115` plus `app/muesli-native/tests/muesli-tests/design-token-export-tests.swift:345` pin the theme values and export.
- `app/muesli-native/sources/muesli-native-app/meeting-chat-view.swift:855` drops the scope identifier and Meeting context label from the static attachment chip row, and `app/muesli-native/sources/muesli-native-app/chat-settings-inspector.swift:91` places `ChatPopoverIdentifiers.scope` on the inspector's real Meeting context button. `app/muesli-native/tests/muesli-tests/chat-popover-layout-tests.swift:203` asserts the identifier stays on that control and not on the static row.
- The 28 affected screen and component renders were re-taken at the fix head `15ad64698f4688af2f22cba5c929dea206203081` with a new `model-picker-header` gallery and the list-row, meeting-chat-panel, chat and slash pictures updated. The component index now lists 86 galleries and the screen index keeps 186 screen pictures.

### Review round 5 fix

On 2026-12-20 the Terminal library warning in `agent-terminal-screen.swift:276` and skill visibility note in `chat-skills-manager-view.swift:231` switched to `MuesliCard(style: .inset, inset: 0)`. The shared card owns the fill, corner radius and border. Both views keep their content padding. The Terminal layout still adapts to narrow windows and the skills note remains a single accessibility element.

### Review round 6 fix

On 2026-12-20 the overlay switched to `backgroundDeep` at 28% opacity in `muesli-theme.swift:341-342`. The role resolves to the board's warm ink through `muesli-theme.swift:233-234` and `muesli-palette.swift:15`. The four export tests passed and regenerated `tokens.json:305` and `:453`. The 720-point overlay test checks the composed color at `chat-settings-and-model-selector-tests.swift:453`.

The side-by-side check of the 720 by 760 Overlay board and the new 19g render kept the reading column and inspector at 420 and 300 points. At (200, 400) the reading area changed from RGB (8, 7, 6) to (14, 12, 10), the rounded result of compositing the approved rgba(11, 9, 8, 0.28) over #0F0D0B. The board PNG measures (13, 12, 9), within one level per channel.

<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:requirements -->
## Requirement evidence

| Id | Built at | Evidence |
|----|----------|----------|
| REQ-001 | `chat-popover-metrics.swift:16`, `chat-popover-chrome.swift:437`, `chat-popover-chrome.swift:552`, `chat-popover-chrome.swift:638`, `meeting-chat-view.swift:330`, `chat-popover-metrics.swift:127` | Draft layout, search row, two-line rows, fixed footer, 44 point header and empty pane copy implemented |
| REQ-002 | `chat-settings-inspector.swift:55`, `:86`, `:97`, `:155`, `:201`, `:234`, `:238`, `meeting-chat-view.swift:855` | Docked inspector order, copy, unset creativity, instructions, notice, footer and composer scope implemented |
| REQ-003 | `chat-window-controller.swift:135`, `chat-popover-metrics.swift:116`, `:122`, `meeting-chat-view.swift:230`, `:289`, `muesli-theme.swift:341`, `muesli-side-panel.swift:34` | Overlay hides history, keeps 420 points, draws scrim, contains focus and restores state |
| REQ-004 | `meeting-chat-view.swift:912`, `chat-skills-menu.swift:32`, `:34`, `:147`, `meeting-chat-view.swift:767`, `chat-popover-chrome.swift:350` | Slash panel header with the live query label, footer, ranking, shared highlight, suppressed Send, review insert and literal Escape |
| REQ-005 | `chat-skills-manager-view.swift:70`, `:136`, `:209`, `:422`, `chat-skills-menu.swift:52`, `muesli-list-components.swift:198` | Manage skills sheet, In menu column, hidden sentence, taller instructions, scroll cue and editing rule |
| REQ-006 | `agent-terminal-screen.swift:157`, `:272`, `:436`, `agent-terminal-start-policy.swift:66`, `:94` | Provider-led notice, folder card, separate library link card, separate Start shell caption and private face |
| REQ-007 | `chat-index-layout.swift:83`, `chat-window-controller.swift:125`, `meeting-chat-view.swift:641`, `chat-popover-layout-tests.swift:229` | Fresh draft clears plate, saved session identity shared, delete active reconciles and keyboard traversal preserved |
| REQ-008 | `chat-settings-inspector.swift:86`, `:96`, `meeting-chat-view.swift:855`, `chat-popover-metrics.swift:248`, `chat-settings-and-model-selector-tests.swift:417` | Search switch under Meeting context, exact explanation, wider scope beside composer and old Tools placement gone |
| REQ-009 | `chat-window-controller.swift:135`, `chat-popover-metrics.swift:122`, `meeting-chat-view.swift:230`, `:282`, `chat-settings-and-model-selector-tests.swift:439` | Overlay reflow at 720, full reading column, scroll/sidebar/focus restore |
| REQ-010 | `meeting-chat-view.swift:912`, `:1108`, `meeting-chat-view.swift:767`, `chat-skills-menu-tests.swift:295` | Explicit Insert and Review footer, suppressed Send, Return inserts for review, Escape keeps draft |
| REQ-011 | `chat-skills-menu.swift:54`, `:67`, `:147`, `chat-skills-manager-view.swift:176`, `chat-skills-menu-tests.swift:109` | Exact hidden sentence, In menu checkbox, hidden skill searchable with Hidden badge |
| REQ-012 | `agent-terminal-screen.swift:272`, `:436`, `agent-terminal-start-policy.swift:94`, `agent-terminal-guardrail-tests.swift:124` | Separate library link card repeats consequence beside Prepare folder, folder changes and Start separated |
| REQ-013 | `chat-popover-metrics.swift:259`, `:260`, `:262`, `chat-popover-chrome.swift:495`, `meeting-chat-view.swift:330`, `chat-popover-layout-tests.swift:280` | One plain No chats yet line, self-contained empty pane invitation, distinct no-match wording |
| REQ-014 | `chat-index-layout.swift:91`, `chat-popover-chrome.swift:552`, `:560`, `design-system/molecules/muesli-list-row.swift:116`, `meeting-chat-view.swift:145`, `:855`, `chat-popover-layout-tests.swift:258` | Count and time below title, the semibold history title opt-in, full title and model, full chip as single scope control |
| REQ-015 | `chat-index-layout.swift:48`, `:91`, `chat-popover-chrome.swift:495`, `chat-popover-metrics.swift:263`, `chat-popover-layout-tests.swift:280` | Date once per heading, secondary meta, day grouping, fixed footer and separate search/no-match states |
| REQ-016 | `chat-popover-chrome.swift:347`, `meeting-chat-view.swift:230`, `:1104`, `chat-popover-metrics.swift:132`, `chat-popover-layout-tests.swift:297`, `:315` | Visible Stop label, Escape closes Find then stops and keeps partial, dimmed controls read unavailable |
| REQ-017 | `chat-model-picker.swift:39`, `:53`, `design-system/molecules/muesli-model-picker-header.swift:10`, `meeting-chat-view.swift:250`, `chat-settings-and-model-selector-tests.swift:507` | Picker opens on current model, the shared pinned header, verb labels and distinct focus/current/default signals |
| REQ-018 | `chat-model-picker.swift:58`, `:75`, `:95`, `design-system/molecules/muesli-model-picker-header.swift:10`, `chat-settings-and-model-selector-tests.swift:528` | Capability badges trailing aligned, focused chevron preserved, footer legend, empty filter and Escape return |
| REQ-019 | `chat-settings-inspector.swift:54`, `:237`, `chat-popover-metrics.swift:246`, `:255`, `chat-model-catalog.swift:260`, `chat-settings-and-model-selector-tests.swift:459` | This chat live badge, Use for new chats audience, immediate apply and exact persisted default values tested |
| REQ-020 | `muesli-side-panel.swift:34`, `meeting-chat-view.swift:282`, `chat-popover-metrics.swift:122`, `chat-settings-and-model-selector-tests.swift:439` | Light scrim, outside click, Escape, Tab containment and independent docked panes |
| REQ-021 | `ai-response.swift:26`, `:29`, `muesli-theme.swift:44`, `:498`, `meeting-chat-response-view.swift:65`, `tokens.json:813`, `chat-markdown-answer-tests.swift:32` | Links underlined with focus treatment, inline code drawn through the exported monospaced `inlineCode` role |
| REQ-022 | `chat-skills-menu.swift:26`, `:27`, `:247`, `meeting-chat-view.swift:538`, `:914`, `chat-skills-menu-tests.swift:355` | Shorter tip, preview only for inputs, untruncated description and fixed Manage footer |
| REQ-023 | `chat-skills-menu.swift:126`, `:146`, `muesli-action-panel.swift:66`, `:580`, `meeting-chat-view.swift:917`, `chat-skills-menu-tests.swift:279`, `:320` | Prefix-first ranking, shared highlight terms, whole rows and independent scroll |
| REQ-024 | `chat-skills-manager-view.swift:118`, `:136`, `:316`, `chat-skills-menu.swift:66`, `:71`, `chat-skills-menu-tests.swift:373` | Simplified header, In menu label, visibility sentence and editing rule beside Duplicate |
| REQ-025 | `chat-skills-manager-view.swift:209`, `:260`, `:422`, `chat-skills-menu-tests.swift:265`, `:373` | Taller scrollable instructions with cue, separate reorder/visibility/detail targets, focus restore |
| REQ-026 | `agent-terminal-start-policy.swift:66`, `:71`, `:94`, `agent-terminal-screen.swift:436`, `:507`, `agent-terminal-guardrail-tests.swift:73`, `:139` | Provider-led notice, permission uncertainty, no literal backticks, Start caption says what launches |
| REQ-027 | `agent-terminal-start-policy.swift:77`, `:85`, `:87`, `:92`, `agent-terminal-screen.swift:543`, `agent-terminal-guardrail-tests.swift:176` | Private mode lead, unavailable reason and settings path, no automatic turn-off |
| REQ-028 | `chat-popover-metrics.swift:127`, `:226`, `:228`, `meeting-chat-view.swift:730`, `chat-popover-layout-tests.swift:325` | Empty glyph drops before 44 point composer shrinks, one shortcut description |
| REQ-029 | `meeting-chat-view.swift:1313`, `:1690`, `chat-popover-metrics.swift:66`, `chat-markdown-answer-tests.swift:106` | Tightened answer gaps, whole-answer Copy through Actions and keyboard |
| REQ-030 | `meeting-chat-view.swift:1749`, `chat-popover-chrome.swift:243`, `:347`, `chat-popover-layout-tests.swift:337` | First tokens, cancellation, retry and Reduce Motion tested, status readable outside fade |
| REQ-031 | `chat-settings-inspector.swift:154`, `:176`, `muesli-segmented-control.swift:63`, `muesli-stepped-slider.swift:8`, `chat-model-catalog.swift:37`, `chat-settings-and-model-selector-tests.swift:487` | Provider default real unset state, slider only under Custom, Thinking visibility follows model support |
| REQ-032 | `ai-response.swift:41`, `:95`, `ai-elements-theme.swift:29`, `muesli-theme.swift:140`, `meeting-chat-response-view.swift:47`, `chat-markdown-answer-tests.swift:68`, `:93` | Heading spacing hierarchy from exported theme roles, all six levels, wrappable code and tables at 420 points |
| REQ-033 | `ai-response.swift:142`, `chat-markdown-answer-tests.swift:32` | Read-only task marks, out of tab order, spoken checked state |
| REQ-034 | `chat-popover-chrome.swift:157`, `meeting-chat-view.swift:502`, `chat-skills-menu.swift:26`, `muesli-action-panel.swift:445`, `chat-skills-menu-tests.swift:355` | Selected skills plate distinct from model glyph, tooltip, tip dismissal keeps search focus |
| REQ-035 | `agent-terminal-screen.swift:373`, `:391`, `:409`, `agent-terminal-guardrail-tests.swift:154` | Middle-truncated path with full path on focus/hover/VoiceOver, distinct Change names, failure handling |
| REQ-036 | `agent-terminal-start-policy.swift:85`, `agent-terminal-screen.swift:43`, `:71`, `agent-terminal-guardrail-tests.swift:176`, `:195` | Private-mode announcement, hidden setup out of tab order, running shell ends and is tested |
| REQ-037 | `muesli-search-highlight.swift:43`, `:215`, `muesli-theme.swift:313`, `muesli-search-bar.swift:47` | One shared highlight logic, view, token and match count style from 011 consumed unchanged |
| REQ-038 | `meeting-chat-response-view.swift:18`, `meeting-chat-view.swift:154`, `:917`, `chat-popover-chrome.swift:553`, `chat-skills-manager-view.swift:179`, `chat-popover-layout-tests.swift:372` | Shared highlight used in answer, Find, slash and manager, private tint deleted |
| REQ-039 | `muesli-search-bar.swift:47`, `meeting-chat-view.swift:603`, `:609`, `chat-popover-metrics.swift:34` | Find count uses MuesliMatchCount, one style and fixed trailing column |
| REQ-040 | `muesli-search-highlight.swift:117`, `:139`, `meeting-chat-response-view.swift:18`, `muesli-action-panel.swift:580` | Same foreground, weight and background across title, subtitle, description and answer, separate selection plate |
| REQ-041 | `meeting-chat-view.swift:244`, `:371`, `:515`, `muesli-menu-panel.swift:38`, `muesli-action-panel.swift:360` | Menus on shared panel and triggers, only citation popover remains, done-check dropdown scan clean |
| REQ-042 | `chat-popover-metrics.swift:16`, `muesli-theme.swift:338`, `:341`, `:342`, `:140`, `tokens.json:296`, `:305`, `:621`, `:654` | Chat and Markdown roles and metrics exported in tokens.json, convention ratchet does not rise |
| REQ-043 | `chat-popover-metrics.swift:253`, `agent-terminal-start-policy.swift:71` | Dark local app only, no cloud/account/sync flow added, privacy notice states web search off |
| REQ-044 | `screenshot-reference-render-tests.swift:1603`, `scratch/source-map.md:1` | Invented fixtures for all boards and no email addresses or images in tracked packet |
| REQ-045 | `git diff` prose scan and `DESIGN.md:139` | No em dashes or semicolons in added prose, docs, notes or comments |
| REQ-046 | `scratch/review.md:1`, done-check comment scan | New comments explain durable why and name no packet, task, requirement or acceptance id |
| REQ-047 | `agent-terminal-screen.swift:71`, `chat-popover-chrome.swift:243`, `meeting-chat-view.swift:1104`, `muesli-side-panel.swift:34` | Accessibility labels, focus containment, Escape ordering, IME/undo kept and Reduce Motion honored |
| REQ-048 | `app/design-system/DESIGN.md:122`, `app/changelog/v0.1.1.0.md:88`, `app/ARCHITECTURE.md:161`, `app/feature-catalog/meeting-chat/chat-scope.md:1` | Design system, catalog, playbook, changelog, architecture and README updated, checkers at baseline |
| REQ-049 | `app/design-system/components.json:1`, `app/design-system/components/list-row/README.md:5`, `app/design-system/components/model-picker-header/README.md:5`, `app/design-system/components/side-panel/README.md:5`, `app/design-system/components/action-panel/README.md:5`, `app/design-system/components/stepped-slider/README.md:5`, `app/design-system/components/segmented-control/README.md:5`, `scratch/review.md:1` | A1 component folders with five headings, symlinks, tokens, README and HTML anchors and recorded self-review, with the List row title weight slot and the Model picker header component recorded in the manifest and pages |
| REQ-050 | `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`, `scratch/render.log`, `scratch/board-check.md`, `scratch/done-check.log`, `scratch/validate.log` | Build ok line, two gates at or above 3240, render checked set, done-check automated legs and strict validator |
| REQ-051 | `../board-ledger.json`, `scratch/board-check.md:1` | Six 009 rows with source and render hashes, exact viewports, code SHA, Pass decisions and REQ-001 to REQ-036 map |
| REQ-052 | `chat-popover-chrome.swift:636`, `:642`, `muesli-action-bar.swift:37`, `:45`, `:92`, `chat-settings-inspector.swift:237`, `chat-skills-manager-view.swift:118`, `agent-terminal-screen.swift:272`, `:436` | Common actions visible and clickable, Command-K power path, Return reserved for typing and slash review |

<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:verification -->
## Verification evidence

- Build: `scratch/build.log` carries `head=e3928380347048f5d817539284f192a0286ae98c`, the fork ok line naming signature, `com.muesli.app`, no update feed, LocalVQE, fork settings, fork markers and Shortcuts metadata, and `build exit=0`.
- Gate runs: `scratch/gate1.log` and `scratch/gate2.log` each carry `head=e3928380347048f5d817539284f192a0286ae98c`, `gate exit=0`, zero failures and equal counts of `Test run with 3266 tests in 300 suites passed`, at or above the 3240 test floor captured in `scratch/baseline.txt`. No `recorded an issue` line appears.
- Renders: `scratch/render.log` carries `head=e3928380347048f5d817539284f192a0286ae98c`, `SCREENSHOT-RENDER wrote 8 pictures`, the render test passed, `render exit=0` and no recorded issue. `scratch/render-manifest.tsv` lists the six board screens, private Terminal and the shared card gallery. `check_set.py app/assets/screenshots` prints `pngs=272 linked=272 missing_links=0 unlinked=0`, `contact_sheet_images=272 contact_sheet_missing=0`, `blank=0`, the component index lists 86 galleries and the screen index keeps 186 screen pictures. `check_set.py` prints `RESULT: PASS`.
- Checkers: catalog `entries=280 anchors=1114 violations=1` with the known agent-terminal sidebar row as the only baseline finding, playbook `scenarios=280 entries=280 violations=0`, convention `files=1183 skipped=12 violations=0`, README images `readme_images=15 missing=0 unlisted=0 moving=0 stale=0` and `RESULT: PASS`.
- Board check: `scratch/board-check.md` has the six rows for Draft, Docked, Overlay, Slash, Manager and Terminal with the approved source, re-rendered picture, viewport and side-by-side Pass decision.
- Board ledger: `../board-ledger.json` has six complete 009 rows for Draft, Docked, Overlay, Slash, Manager and Terminal with source and render SHA-256 hashes, exact viewports, bound code SHA `e3928380347048f5d817539284f192a0286ae98c`, Pass side-by-side decisions and fixes covering REQ-001 to REQ-036, preserving the four 011 rows.
- Done-check: `scratch/done-check.log` reports OK for all automated legs 1 to 10. The only FAIL lines are the ten unchecked operator Manual and VoiceOver rows in `scratch/manual.md`.
- Validator: `scratch/validate.log` prints `RESULT: PASSED` for `validate.sh <packet> --strict --no-recursive`.

<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:gaps -->
## Recorded differences

- The Slash board draws its matching substring with an underline, while the landed 011 shared highlight uses the one theme background tint required by the shared highlight rule. The functional row layout, ranking and source labels follow the board, and the rendered slash screen uses the shared highlight.
- The rendered Slash and Manager screens show the live template and history-skill descriptions from the fixture catalog, and the render fixture includes the imported Daily custom skill as a sixth scrollable slash row. The static boards use illustrative summary and instruction text from the planning mocks. The layout, sources, badges, ranking and copy contracts match.
- The render fixtures use the fixed SampleLibrary clock and one saved chat for the Docked and conversation shots where the static boards draw illustrative times and three saved chats. Day grouping, row shape and layout match the boards.
- The lane brief forbids dispatching other agents or CLIs, so the three review headings in `scratch/review.md` record a self-review of component architecture, code style and comments rather than a `cli-mistral-vibe` run. No open P0 or P1 finding remains.

<!-- /ANCHOR:gaps -->

---

<!-- ANCHOR:operator -->
## Operator-only manual checks

The manual and VoiceOver rows are listed unchecked in `scratch/manual.md`. They need the installed app after an install when nothing is recording. They cover the six board surfaces, streaming Stop and Escape order, the settings overlay focus return, slash insertion, the hidden skills sentence, Terminal private mode and VoiceOver reading of the changed controls.

<!-- /ANCHOR:operator -->

---

<!-- ANCHOR:integrator -->
## Integrator requests

- Merge the six 009 rows in `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` with the other children's rows without dropping them.
- Update the parent 115 phase map row for `009-chat-window` from Planned to Done at code head `e3928380347048f5d817539284f192a0286ae98c` once the wave lands.
- Keep the design-system `MuesliListRow` `titleWeight` slot, `MuesliModelPickerHeader` molecule, `MuesliActionPanel` fixed header and footer slots, `MuesliSidePanel` badge and key cap slots, and the segmented control and stepped slider unset state when later children rebase on 009.
- The shared 011 highlight uses its background tint in the chat slash list where the audit board drew an underline. Later children adopting the shared highlight should keep the background tint for consistency.

<!-- /ANCHOR:integrator -->
---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The chat window, shared component updates, design-system records, product docs and tests landed on branch `bd-009` in feature commits and review fix commits, each carrying the packet `Spec:` trailer. The renders, indexes, board ledger and packet records follow in the closing commits. The fork build uses the lane cache, the render and both gates use the recovery app cache under the shared slot, and the strict validator checks the closed packet.

<!-- /ANCHOR:how-delivered -->
---

<!-- ANCHOR:decisions -->
## Key decisions

- `MuesliChatLayout` is the single source of the 268, 420, 300 and 988 point layout numbers and exports them into `tokens.json`.
- `MuesliListRow` carries the optional secondary metadata line and a `titleWeight` slot that defaults to medium while the chat history rows opt into semibold, so the history rows reuse the shared component without a page-local row view or a global title weight change.
- `MuesliActionPanel` carries fixed header and footer slots, row highlight terms and optional Return hint so the slash list reuses the shared menu rather than a custom popup.
- The settings Inspector closes over the reading area at 720 points, hides history temporarily and restores sidebar, scroll and trigger focus on dismissal.
- The existing citation `.popover` stays as the only popover in chat code, and every menu continues to use the shared panel and triggers.

<!-- /ANCHOR:decisions -->
---

<!-- ANCHOR:limitations -->
## Known Limitations

- The operator manual and VoiceOver walkthrough rows await an installed build and are not ticked.
- The review in `scratch/review.md` is a recorded self-review because this non-interactive lane brief forbids dispatching other agents or CLIs.
- The slash list uses the shared 011 highlight background tint where the board drew an underline, following the shared highlight requirement over the board's illustrative underline.

<!-- /ANCHOR:limitations -->
