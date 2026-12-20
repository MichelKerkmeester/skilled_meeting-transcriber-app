---
title: "Feature Specification: Design review wave"
description: "The approved design review wave: twelve Level 2 child phases that build the 69 approved boards, the audit findings, the bklit chart look and motion, the Mobbin onboarding patterns, the always-editable notes block editor and one shared design-system search highlight."
trigger_phrases:
  - "design review wave"
  - "design review phase parent"
  - "approved design boards"
  - "bklit chart motion"
  - "mobbin onboarding patterns"
  - "notes block editor"
  - "shared search highlight"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/115-design-review-wave"
    last_updated_at: "2026-12-19T16:45:00Z"
    last_updated_by: "design-012"
    recent_action: "Added A7 child 012 and updated the wave map and counts"
    next_safe_action: "Land 011, build 001 to 010, then build 012 after 001"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "design-plan-parent"
      parent_session_id: null
    completion_pct: 0
    open_questions:
      - "Each child records its own open questions and defaults in its spec.md"
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: phase-parent-spec | v2.3 -->

<!-- SPECKIT_LEVEL: phase -->

# Feature Specification: Design review wave

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator approved all 69 design review boards to build on 2026-12-19 |
| **Status** | In Progress: parent authored in the design lane on 2026-12-19 and amended with operator amendments A1 and A7, children 001 to 009, 011 and 012 built and merged on 2026-12-20, child 010 still in review, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-19 |
| **Branch** | `design` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | system/010-app-fork-improvements |
| **Predecessor** | 113-loop-finish-all-open-and |
| **Successor** | None |
| **Handoff Criteria** | Twelve Level 2 child packets exist and validate with Status `Planned: ...`. Build order is 011 first, landed as a tested foundation commit, then 001 to 010 built in parallel from that commit, with one integrator for shared files (controllers, render routing, manifest, exports, indexes), then 012 built after 001 because it lives inside the meeting page. Each child closes on two passing gate runs, its screens re-rendered with a side-by-side decision recorded in the board ledger against its approved board, and its `scripts/done-check.sh` passing every automated leg |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The operator reviewed 60 approved design boards on 2026-12-19 and marked every board Build. They cover the meeting page, Insights, onboarding, the library pages, sheets and global search, the floating surfaces, sidebar and empty states, the meetings area, the chat window, settings, shortcuts and models, and the component library. Nine more notes editor boards were added and marked Build the same day as operator amendment A7. The 69 boards cover those surfaces plus the always-editable notes block editor. Eight audit groups also recorded High, Medium and Low findings with a render as evidence. The app still draws the earlier screens, several surfaces tint search matches in separate private ways, charts have no shared motion language and notes still hide editing behind an edit mode and shortcut menus, and no single packet owns the path from approved board to verified build. The approval page also carried two operator notes: bring the bklit chart look and micro animations into SwiftUI and the design system, and draw on the Mobbin onboarding patterns while keeping the app's own style. The refreshed page added the requirement that search highlight styling be consistent across the app, and amendment A7 added the rule that common actions stay always visible and clickable with Command-K as the power path.

### Purpose
Plan the whole review wave as one phase parent with twelve Level 2 child packets. Each child turns its approved boards and findings into requirements, builds the surface, re-renders its screens against its board, proves its board ledger rows, passes the gates twice and closes on its done-check. Child 011 lands the shared component, chart, highlight and component folder foundation first as a tested commit. Then children 001 to 010 build the approved screens in parallel from that commit with one integrator for shared files (controllers, render routing, manifest, exports, indexes), and child 012 builds after 001 because it lives inside the meeting page and replaces the mode-based notes editor.

> **Phase-parent note:** This spec.md is the ONLY authored document at the parent level. All detailed planning, task breakdowns, checklists and decisions live in the child phase folders listed in the Phase Documentation Map below. This keeps the parent from drifting stale as phases execute and pivot.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Twelve child phase folders under this parent, each a full Level 2 packet with Status `Planned: ...`, planned from its approved boards and findings:
  - `001-meeting-page`, from `proposals/astra-2026-12-19/meeting`
  - `002-insights-bklit-charts`, from `proposals/astra-2026-12-19/insights` and `bklit-chart-research.md`
  - `003-onboarding`, from `proposals/astra-2026-12-19/onboarding` and `mobbin-onboarding-research.md`
  - `004-library-pages`, from `builds/audit-library`
  - `005-sheets-and-global-search`, from `builds/audit-sheets`
  - `006-floating-surfaces`, from `builds/audit-floating`
  - `007-sidebar-empty-and-experimental`, from `builds/audit-experimental`
  - `008-meetings-area`, from `builds/audit-browse`
  - `009-chat-window`, from `builds/audit-chat`
  - `010-settings-shortcuts-models`, from `builds/audit-settings`
  - `011-component-library-and-search-highlight`, from `builds/audit-components`
  - `012-notes-block-editor`, from `proposals/astra-2026-12-19/notes-editor`, `proposals/astra-2026-12-19/notes-editor-refs/` and operator amendment A7
- Every child packet contains `spec.md`, `plan.md`, `tasks.md`, `acceptance-criteria.md`, `checklist.md`, `description.json`, `graph-metadata.json` and `scripts/done-check.sh` modelled on `specs/system/010-app-fork-improvements/112-merged-meetings-browser/scripts/done-check.sh`. `implementation-summary.md` is written when the work lands.
- All 69 approved boards are approved design source for their surface. Children 001 to 003 treat every board in their proposal folder as approved design. Children 004 to 011 turn every High and Medium audit finding into a requirement, mocked or not. Every Low finding becomes a requirement too unless a later packet replaces the area, in which case the child cites that packet and the reason. Child 012 treats the nine notes editor boards as approved design and maps the always-editable block editor, its Markdown round trip and the TextKit 2 single-view engine decision with a spike first.
- The bklit chart reference directs 002 and every chart in the wave. 002 requirements carry the exact motion values from section "Motion" of `bklit-chart-research.md`: load reveals of 1100 ms with cubic-bezier(0.85, 0, 0.15, 1), bar stagger ending in about 1.2 s with the same easing, heatmap column sweep of 1100 ms with 450 ms cell fade and settle, sparkline draw of 900 ms, pie tick ring light-up of 1.4 s ease-out, crosshair and dot spring with stiffness 300 and damping 30, tooltip follow with damping 20 and 120 ms fade-out delay, data and range morph of 500 ms with rolling digits, diagonal shimmer skeleton, and reduced motion mapped to `accessibilityReduceMotion` that skips reveals and springs and snaps bars. Chart roles belong in the design system tokens from 011: grid, axis label, crosshair, series and five-step sequential scale. Use the app type scale with tabular digits and never import bklit's indigo series colour.
- The Mobbin onboarding research directs 003. Its requirements name the adopted patterns per step, the three avoided patterns and the gaps that need original design: the model download screen, the shortcut recording field with key caps that fill as keys are pressed, and the macOS Accessibility and Screen Recording permission screens. Keep the app's own style and private local behaviour.
- Cross-cutting requirements in section 5: one shared design-system search highlight, build order from the 011 foundation commit with 012 after 001, board ledger, operator rules, child acceptance and source coverage counts.
- Operator amendment A1 folded into child 011: one folder per component under `app/design-system/components/<name>/` with its moved README, relative symlinks to its real Swift files and gallery PNG, a dedicated gallery render per component, extended `DesignSystemCatalogTests`, the `app/DESIGN.md` pointer and expanded `app/design-system/DESIGN.md` contents, and the search highlight explicit range and attributed input API.
- Operator amendment A7 folded into child 012: an always-editable Notion-style notes block editor inside the meeting page with no edit mode, a persistent formatting toolbar and narrow overflow, hover plus and grip handles, drag with drop indicator and one-step cross-owner action item moves, keyboard Move to, block action menu and slash inserter as `MuesliActionPanel`, a selection bubble and Ask suggestion card with Accept and Discard through the app's own Ask model, action items with owner, due and timestamp chips, timestamp links that seek the player, visible page actions and the action bar pattern for the transcript tab and meetings list, a lossless Markdown round trip with a corpus test, and the rule that common actions stay always visible and clickable with Command-K as the power path.
- A machine-readable board ledger at `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`, pinned before any child closes, with the board counts 5, 4, 6, 5, 6, 6, 6, 6, 6, 6, 4, 9 in child order. Its rows, set equality, real interactive flows, two passing child gates, automated done-checks and review rules are defined in section 5.6.

### Out of Scope
- Creating or editing any child folder in this parent planning run. Parallel child runs wrote their own folders from the parent commit. The later A1 amendment run updated child 011 and this parent spec, and the A7 amendment run added child 012 and updated this parent spec, description and graph metadata only.
- Building or rendering the redesign in this parent run. The amendment runs update the parent spec and child 011 and child 012 planning packets only.
- Operator amendments A2 to A6, namely identity cleanup with migration, the input method move into the native sources, folding `ai-elements-swift` into the app, renaming the local code skill and the identity decisions and inventory. Packet 116 holds A2 to A6 after the design wave and the Veil port land. Lanes keep using `scripts/fork.sh` and the current names until then.
- Any cloud, account, sharing or sync flow. Everything stays on this Mac.
- Native dropdowns, menus, pop-up buttons or context menus. Every menu goes through `MuesliActionPanel`.
- Light mode or any appearance other than Dark.
- Any change to an earlier closed packet. Children cite earlier decisions instead of reopening them.
- Push to a remote, install or release.

### Files to Change
This parent planning run writes the parent folder and the parent map row. The child packets listed below are written by their own parallel runs.

| File Path | Change Type | Phase | Description |
|-----------|-------------|-------|-------------|
| `specs/system/010-app-fork-improvements/115-design-review-wave/spec.md` | Create | Parent | Lean phase parent spec, phase map, cross-cutting requirements and search highlight call-site ledger |
| `specs/system/010-app-fork-improvements/115-design-review-wave/description.json` | Create | Parent | Parent identity and planning keywords |
| `specs/system/010-app-fork-improvements/115-design-review-wave/graph-metadata.json` | Create | Parent | Parent rollup and child pointer fields |
| `specs/system/010-app-fork-improvements/spec.md` | Modify | Parent | Register 115 row in the parent map |
| `specs/system/010-app-fork-improvements/graph-metadata.json` | Modify | Parent | Add 115 to the parent children list |
| `specs/system/010-app-fork-improvements/115-design-review-wave/001-meeting-page/` through `012-notes-block-editor/` | Create | Children | Twelve Level 2 planned packets with spec, plan, tasks, acceptance criteria, checklist, metadata and done-check |
| `app/muesli-native/sources/`, `app/muesli-native/tests/`, `app/design-system/`, `app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/`, `app/assets/screenshots/` | Modify/Create | Children | Child-owned app code, tests, design-system entries, docs, playbook, changelog and re-rendered screens |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:phase-map -->
## PHASE DOCUMENTATION MAP

> This spec uses phased decomposition. Each phase is an independently executable child spec folder. All implementation details (plan, tasks, checklist, decisions, continuity) live inside the phase children.

| Phase | Folder | Focus | Status |
|-------|--------|-------|--------|
| 1 | `001-meeting-page/` | Approved meeting page: Notes, Transcript, Recording, Processing and Narrow boards. Title, people avatar stack and person card, folder chip, integrated player, readable notes document, speaker gutter transcript with time links, live Notes beside transcript, honest processing progress and narrow single pane | Done: built and merged in the design wave at code commit 05f4498ada3676a906720b08bf89aa79d4a0e6ba, manual checks in the running app deferred to the operator |
| 2 | `002-insights-bklit-charts/` | Approved Insights redesign and bklit chart reimplementation in SwiftUI: period control, daily activity chart, calendar heatmap and streaks, app and meeting type breakdowns, separate word rankings, first-dictation state, narrow layout, local PNG share, exact motion values and chart tokens | Done: built and merged in the design wave at code commit 6eb1e492b9e62c0ff7414b2b4a337bb9081e10ed, manual checks in the running app deferred to the operator |
| 3 | `003-onboarding/` | Approved first run: seven steps in six views. Welcome and use cases, model cards and download, shortcut keyboard preview, shared permission and meeting behavior view, live practice dictation, finish next actions, with Mobbin patterns per step and original design for the gaps | Done: built and merged in the design wave at code commit 89abfcf669364a9a6e74d642bcf7384a35d393, manual checks in the running app deferred to the operator |
| 4 | `004-library-pages/` | Library pages from audit-library: People unnamed voices and compact rows, Dictations match tint and period filters, Dictionary tags and selection, Templates repair and preview, 5 boards and 27 findings including 4 High and 14 Medium | Done: built and merged in the design wave at code commit 3237e6b39c217515961e1764f4e5dc98e3b56cd0, manual checks in the running app deferred to the operator |
| 5 | `005-sheets-and-global-search/` | Sheets and global search from audit-sheets: global search panel results, actions, excerpts, sort and counts, Granola import, speaker assignment, older meeting review, meeting templates empty state, cleanup presets, new contact and device pairing, 6 boards and 22 findings including 3 High and 12 Medium | Done: built and merged in the design wave at code commit 233c9de0cd77740d6010f11d36e84d3cc43bd1f5, manual checks in the running app deferred to the operator |
| 6 | `006-floating-surfaces/` | Floating surfaces from audit-floating: call-end and signal-lost notices, Meeting now overlay sources and states, live instruction review, Vidshot failure and retained media, Quill answer controls, recording indicator styles, 6 boards and 30 findings including 8 High and 13 Medium | Done: built and merged in the design wave at code commit 6acc1a7f9aa3dd20ceeace582292dc4b2107c9d5, manual checks in the running app deferred to the operator |
| 7 | `007-sidebar-empty-and-experimental/` | Sidebar, empty states and experimental surfaces from audit-experimental: Time Turner setup, Vidshots blocked reason, empty Meetings, People and Dictations, Dictionary suggestions, sidebar Settings update row, compact rail and overlay, 6 boards and 23 findings including 6 High and 10 Medium | Done: built and merged in the design wave at code head b8b72101ce818cbb549f70400747bd97ee2d24d8, manual checks in the running app deferred to the operator |
| 8 | `008-meetings-area/` | Meetings area from audit-browse: browser column widths, nested columns, compact rail, Today and capture ownership, meeting search matches, folder menus, empty library, activity and Privacy, global search route to 005, 6 boards and 42 findings including 10 High and 21 Medium | Done: built and merged in the design wave at code commit df45b2206120f984f7ced82b8f23c6bf4bec4a97, manual checks in the running app deferred to the operator |
| 9 | `009-chat-window/` | Separate chat window from audit-chat: fresh draft selection, saved conversation identity, history search, streaming Stop and Escape, model picker, docked and overlay settings, markdown links, skills menu slash search, skills manager, Terminal warning and private mode, 6 boards and 30 findings including 6 High and 15 Medium | Done: built and merged in the design wave at code head 49a3be62fedc265fa2b4e17015aaabaf43548a71, manual checks in the running app deferred to the operator |
| 10 | `010-settings-shortcuts-models/` | Settings, shortcuts and models from audit-settings: settings search and source counts, summary backend disclosure, dictation provider and model, meetings sections, appearance, experimental, shortcuts conflict recapture and repair, About and update, models shared file uses and removal, 6 boards and 36 findings including 6 High and 23 Medium | Planned: child planned in the design wave on 2026-12-19, build not started |
| 11 | `011-component-library-and-search-highlight/` | Component library and one shared search highlight from audit-components: recording alerts, capture mode failure, button focus and disabled states, field and editor validation, the remaining component findings, the shared search highlight component and theme token with range and attributed input API and route tests, chart roles and other new tokens, the A1 component folders with relative Swift source and gallery symlinks, dedicated gallery render per component, extended catalog tests, the app DESIGN.md pointer and expanded DESIGN.md contents, 4 boards and 67 findings including 7 High and 29 Medium. Builds first as the tested foundation commit | Done: built and merged as the design wave foundation at code commit 8b2355280938b12866e7895fb9b0b1e15bbcfb0c, manual checks in the running app deferred to the operator |
| 12 | `012-notes-block-editor/` | Approved notes block editor from proposals/astra-2026-12-19/notes-editor and operator amendment A7: always-editable Markdown notes with no edit mode, local autosave, persistent MuesliNotesToolbar and narrow overflow, hover plus and grip handles, drag with drop indicator and one-step cross-owner action item moves, keyboard Move to, block action menu and slash inserter as MuesliActionPanel, selection bubble and Ask suggestion card with Accept and Discard, action items as blocks with owner, due and timestamp chips, timestamp links that seek the player, visible page actions and action bar pattern for the transcript tab and meetings list, lossless Markdown round trip with a corpus test, TextKit 2 single-view engine decision and spike first, undo, IME, VoiceOver and Reduce Motion, 9 boards. Builds after 001 | Done: built and merged in the design wave at code commit 0249be22e3583cfe16981ec0084fcc75291375a3, manual checks in the running app deferred to the operator |

### Phase Transition Rules

- 011 first, landed as a tested foundation commit, then 001 to 010 built in parallel from that commit, with one integrator for shared files (controllers, render routing, manifest, exports, indexes), and then 012 built after 001 because it lives inside the meeting page. Child 011 lands the shared design-system components, the one search highlight and its theme token, the chart roles, the component folders and any other shared token first, so every parallel consumer consumes them from that SHA. Child 012 consumes the landed 011 and 001 names.
- Each child MUST pass `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh <folder> --strict --no-recursive` independently before its build lane closes it. Parallel consumers fork from the 011 foundation commit and do not wait for another child in number order. Child 012 forks after 001 lands.
- Every child starts as a full Level 2 packet with Status `Planned: ...` and stays planned until its build lane closes it. Each child run writes only its own folder, and shared-file changes go through the one integrator. The parent owner updates the parent map status after a child closes.
- Parent spec tracks aggregate progress via this map.
- Use `/speckit:resume [parent-folder]/[NNN-phase]/` to resume a specific phase.
- Run `validate.sh --recursive` on parent to validate all phases as an integrated unit after the child folders exist.

### Phase Handoff Criteria

| From | To | Criteria | Verification |
|------|-----|----------|--------------|
| Parent plan | 011-component-library-and-search-highlight | Parent map, board ledger requirement and search highlight call-site ledger exist and 011 is planned as a Level 2 packet | `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/115-design-review-wave/011-component-library-and-search-highlight --strict --no-recursive` prints `RESULT: PASSED` |
| 011-component-library-and-search-highlight | 001 to 010 (parallel) | 011 first, landed as a tested foundation commit, then 001 to 010 built in parallel from that commit, with one integrator for shared files (controllers, render routing, manifest, exports, indexes), then 012 after 001. 011 lands the shared design-system search highlight, chart roles, other shared components and tokens, component folders, dedicated galleries, catalog tests and DESIGN.md with its app pointer. Each consumer records the foundation SHA and landed names | 011 validator prints `RESULT: PASSED`, its component, highlight, catalog and layout tests pass, the foundation commit is behind a passing gate run, and each child records the foundation SHA and landed names |
| 001-meeting-page | 012-notes-block-editor | 001 lands the meeting page frame, notes surface, search highlight consumption, action bar and transcript surfaces. 012 starts after 001, records the landed names and extends the notes pane, notes search target, page action row, action bar and meetings action bar pattern through the integrator | 001 validator prints `RESULT: PASSED`, 012 records 001's landed commit and names in `scratch/011-001-api.md`, and 012's shared-file deltas pass through the integrator |
| 001 to 010 (parallel) and 012 after 001 | Done | Each child closes independently on two passing gate runs, re-taken screens, a side-by-side board decision and complete board ledger rows, and its done-check green except operator manual rows. The integrator lands shared-file deltas and re-renders after conflict resolution | Every child `scripts/done-check.sh` prints no automated FAIL, the board ledger has set equality with all 69 approved boards and real interactive flows, two passing child gates per child, and `validate.sh --recursive` on the parent prints `RESULT: PASSED` for all folders |
<!-- /ANCHOR:phase-map -->

---

<!-- ANCHOR:questions -->
## 4. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive parent run:

1. 011 first, landed as a tested foundation commit, then 001 to 010 built in parallel from that commit, with one integrator for shared files (controllers, render routing, manifest, exports, indexes), then 012 built after 001 because it lives inside the meeting page, as the operator directed in amendment A1, amendment A7 and the advisor landing order.
2. The parent plan run wrote only the parent trio, the search highlight call-site ledger and the parent map row. The eleven original child folders were left for the parallel child runs named in the plan prompt. The A1 amendment run updated this parent spec and child 011 only. The A7 amendment run added child 012, updated this parent spec, description.json and graph-metadata.json, the phase map, the build order, the child count and the board ledger counts. It wrote no other child folder.
3. Each child is a full Level 2 planned packet with `spec.md`, `plan.md`, `tasks.md`, `acceptance-criteria.md`, `checklist.md`, `description.json`, `graph-metadata.json` and `scripts/done-check.sh` modelled on 112. Status starts `Planned: ...`.
4. The parent marker is `SPECKIT_LEVEL: phase` and `description.json` level is `phase`, so the lean trio validates before child folders exist and after they land.
5. The raw source counts are recorded in section 5.5. Every High and Medium finding is a requirement. Every Low finding is a requirement unless a later child packet replaces the area, which the child cites.
6. Search highlight ownership: 011 defines the one design-system component, theme token and test, plus the explicit range and attributed content API, the UI-free core FTS boundary and route parity tests. 001, 004, 005, 008, 009 and 010 adopt it and delete private tinting in their own call sites. 005 owns the global search panel and the legacy `search-results-view.swift` snippet. 009 owns the shared chat view answer tint even where the floating Ask panel draws it, and 008 owns only the floating panel shell from audit-browse.
7. Manual and VoiceOver checks that need the installed app stay deferred to the operator and are the only allowed open items in a child done-check.
8. Local planning commits use no `--no-verify`, no attribution lines and no push.
9. Operator amendment A1 belongs to this wave and is folded into 011. Operator amendment A7 belongs to this wave and is folded into 012. Operator amendments A2 to A6 belong to packet 116 after the design wave and the Veil port land. Lanes keep using `scripts/fork.sh` and current names until then.
10. The machine-readable board ledger lives at `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` and is populated by the build lanes before any child closes, with 69 rows across the twelve children including the 9 notes editor boards.
11. Child 012 uses the design notes recommendation of one TextKit 2 text view for continuous selection, input composition and undo, with a spike task first. Its riskiest part is preserving Markdown, source links and selection through cross-block edits and undo. The rejected alternative is a stack of per-block text views.
12. The A7 amendment run edited only the 115 parent spec, description.json and graph-metadata.json plus the new child 012. The track root `specs/system/010-app-fork-improvements/spec.md` and its graph metadata were left to the parent owner, and no other child folder was touched.

Open questions for the operator:

- None at parent level. Each child's own defaults and open questions live in its own spec.
<!-- /ANCHOR:questions -->

---

<!-- ANCHOR:requirements -->
## 5. CROSS-CUTTING REQUIREMENTS

These requirements apply to the parent and to every child they touch. Each child copies the rules that touch it into its own `spec.md` requirements and its acceptance rows.

### 5.1 Search highlight consistency

| ID | Requirement | Applies to |
|----|-------------|------------|
| CC-1 | One design-system search highlight exists: a shared component plus a theme token with one colour, weight and background treatment, explicit case and diacritic rules and one match count style. It is defined once in `app/muesli-native/sources/muesli-native-app/design-system/` with a test that pins the colour, weight, background, case and diacritic matching and the match count wording. | 011 defines it, every search surface adopts it |
| CC-2 | Every child that shows search results uses the 011 component and deletes its private tinting. This covers 001 transcript search and notes search target, 004 Dictations and Dictionary and People, 005 global search and legacy search results, 008 meetings search and activity counts, 009 chat answer and find and slash search, 010 settings search and Shortcuts search, and 012 notes blocks. No private `highlighted`, `highlightTerms`, `snippetText` or `subtitleHighlights` implementation remains. | 001, 004, 005, 008, 009, 010, 011, 012 |
| CC-3 | Match counts use the one `MuesliMatchCount` style from 011. Counts distinguish occurrences from records, keep a fixed trailing column where the board shows one, and count each visible item once. | 001, 004, 005, 008, 009, 010, 011, 012 |
| CC-4 | The shared highlight applies to title, subtitle, excerpt, note, block text and answer text with the same foreground and background treatment. Selection plate, citation highlight and playback line tint stay separate states and never imitate a search match. | 001, 004, 005, 008, 009, 010, 011, 012 |

#### Search highlight call-site ledger

Command run at base head `929d6237`: `rg -n -i 'highlight|searchMatch|tint' app/muesli-native/sources`. Every search-highlight match found is listed here with its owning child. The same scan also returns unrelated style or state tint matches such as button and segmented-control tint, focus highlight, playback row tint, capture region highlight and citation range. Those keep their existing state roles and are not search highlights. They change only in the child that owns that surface and only through design-system tokens.

| Call site | Today | Required change | Owner |
|-----------|-------|-----------------|-------|
| `app/muesli-native/sources/muesli-native-app/meeting-detail-view.swift:251, 365, 897, 916, 925, 1044, 1048, 1052` | Transcript find bar stores `searchHighlight` and passes `highlightedRange` to `MeetingTranscriptView` | Use the 011 shared highlight and keep citation range and playback line tint as separate states | 001 |
| `app/muesli-native/sources/muesli-native-app/meeting-detail-view.swift:3469, 3488, 3496, 3532, 3555, 3558, 3716, 3717, 3737, 3743, 3822` | Bubble `attributedText` calls `SearchExcerptHighlight.attributed` for find words, citation and playback states share highlighted range | Replace the find-word tint at 3822 with the shared component and delete the local helper dependency. Keep citation and playback highlights distinct | 001 |
| `app/muesli-native/sources/muesli-native-app/meeting-notes-view.swift:11, 63, 91, 105, 106, 112, 113, 114` | `highlightedRange` tints the whole notes block with `surfaceSelected` and scrolls it into view | 001 routes the notes search target through the 011 shared highlight, and 012 renders the shared highlight ranges on the editable notes blocks it replaces, keeping selection plate, citation range and playback tint separate | 001 installs, 012 adopts on notes blocks |
| `app/muesli-native/sources/muesli-native-app/dictionary-list-layout.swift:89, 91` | Private `DictionaryListLogic.highlightTerms` returns the whole trimmed query | Delete it and use the shared terms and matching rules from 011 | 004 |
| `app/muesli-native/sources/muesli-native-app/dictionary-view.swift:396, 1236, 1237, 1313, 1366, 1368` | Dictionary rows pass private highlight terms and call `SearchExcerptHighlight.attributed` in word and replacement cells | Adopt the shared highlight component and delete the private terms and helper calls | 004 |
| `app/muesli-native/sources/muesli-native-app/people-table-layout.swift:241, 242, 243` | `PeopleTable.highlightTerms` repeats the Dictionary helper | Delete the duplicate and use the shared terms from 011 | 004 |
| `app/muesli-native/sources/muesli-native-app/people-table.swift:61, 112, 149` | Name cell and locked Contacts name call `SearchExcerptHighlight.attributed` | Adopt the shared highlight component | 004 |
| `app/muesli-native/sources/muesli-native-app/people-view.swift:380` | Passes `PeopleTable.highlightTerms(search)` into the table | Use the shared highlight component terms | 004 |
| `app/muesli-native/sources/muesli-native-app/dictations-view.swift:27, 43, 168, 176, 192` | Search results carry `searchMatchCounts` and the search bar uses `MuesliMatchCount.total`, no per-hit tint | Adopt the shared highlight in dictionary-style matches per board Matches, use one match count style and show occurrences apart from dictations | 004 |
| `app/muesli-native/sources/muesli-native-app/activity-list-layout.swift:99` | Shared activity row uses `MuesliMatchCount.accessory` for a count | One count style comes from 011 and both 004 Dictations and 008 activity rows adopt it | 011 |
| `app/muesli-native/sources/muesli-native-app/global-search-panel.swift:10, 11, 14, 16, 20, 57, 59, 80, 546, 710` | Defines the local `SearchExcerptHighlight` enum with `MuesliTheme.searchMatch` background and uses it for global search rows | Move the one shared implementation and token into the design system with 011, delete the local enum and call the shared component | 005 |
| `app/muesli-native/sources/muesli-native-app/global-search-layout.swift:127` | Global search row accessories show `MuesliMatchCount.accessory` | Use the 011 count style, keep the count in its fixed trailing column and never count a title twice | 005 |
| `app/muesli-native/sources/muesli-core/global-search-match-text.swift:15, 26, 27, 49, 66` | Reads FTS highlight marks into match summary counts and excerpts | Keep count plumbing, align label and excerpt rules with the shared highlight and count style | 005 |
| `app/muesli-native/sources/muesli-core/global-search-index.swift:321, 326, 335, 336, 350` | FTS5 `highlight` SQL returns marked match text and counts | Keep the FTS marker boundary, adopt shared term rules and count wording | 005 |
| `app/muesli-native/sources/muesli-core/global-search-service.swift:106, 121, 145, 160, 172` | Builds marked excerpts and applies match summaries | Keep count and excerpt plumbing, align with the shared highlight and title match per finding Q2 | 005 |
| `app/muesli-native/sources/muesli-native-app/global-search-worker.swift:80` | Worker forwards `matchSummaries` | Keep the boundary and the shared count style | 005 |
| `app/muesli-native/sources/muesli-native-app/search-results-view.swift:172, 248, 293, 295` | Private `snippetText` bold accented match differs from every other surface | Delete `snippetText` and use the shared highlight, or retire this legacy route with a citation in 005 and 008 | 005 |
| `app/muesli-native/sources/muesli-native-app/meetings-view.swift:372, 649, 683, 691, 695, 2599` | Meetings search stores `matchCounts`, searches the index and shows `MuesliMatchCount.total`, no title or preview tint | Adopt the shared highlight in title, subtitle and preview match ranges, keep one count style and preserve query focus | 008 |
| `app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift:179, 218` | Meeting row accessories show `MuesliMatchCount.accessory` and compute `matchCounts` | Use the shared count style and pass shared highlight terms to the row | 008 |
| `app/muesli-native/sources/muesli-native-app/activity-feed-view.swift:33, 53, 188, 203, 216` | Activity search stores `searchMatchCounts` and uses `MuesliMatchCount.total` | Adopt the shared highlight and count style for activity rows | 008 |
| `app/muesli-native/sources/muesli-native-app/meeting-chat-response-view.swift:15, 16, 20, 60, 62, 70` | Private `MeetingChatView.highlighted` tints answer runs with `MuesliTheme.searchMatch` | Delete the private helper and use the shared highlight component | 009 |
| `app/muesli-native/sources/muesli-native-app/meeting-chat-view.swift:151, 154, 1154, 1199, 1538` | Find in chat uses `SearchExcerptHighlight.terms` and `.attributed` for questions and answers | Adopt the shared component and count style in chat find and slash search, mark title prefixes first and matching substrings consistently | 009 |
| `app/muesli-native/sources/muesli-native-app/settings-section-list.swift:379, 417, 421, 445, 446` | Settings search uses `SearchExcerptHighlight.terms` and `.attributed` for row title and detail | Adopt the shared highlight component in settings search | 010 |
| `app/muesli-native/sources/muesli-native-app/settings-window.swift:458` | Settings search header result uses `SearchExcerptHighlight.attributed` | Adopt the shared highlight component and count style | 010 |
| `app/muesli-native/sources/muesli-native-app/shortcuts-table-layout.swift:176, 413` | Shortcuts search filters rows and counts but does not tint matches | Adopt the shared highlight in shortcut rows and use the shared match count style | 010 |
| `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift:299, 302, 303` | `searchMatchOpacity` and `searchMatch` are Mist at hover tint | Replace with the one shared highlight theme token, one colour and one background treatment, exported to tokens.json | 011 |
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift:92, 93, 170, 171` | `subtitleHighlights` calls the app-local `SearchExcerptHighlight.attributed` | Point the row at the shared design-system highlight for subtitle, title and excerpt slots | 011 |
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-search-bar.swift:47, 58, 65` | `MuesliMatchCount` defines the accessory label wording | Own the one match count style and its test | 011 |
| `app/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-field-style.swift:46, 69` | `restingText` hook lets a table cell pass tinted resting text | Keep the hook and route its search usage through the shared highlight | 011 |
| `app/muesli-native/sources/muesli-native-app/muesli-inline-table.swift:76` | `MuesliInlineTextCell` `restingText` hook for a tinted search match | Keep the hook and document its shared highlight use | 011 |

Test surfaces that pin the current behaviour and move or change with 011: `app/muesli-native/tests/muesli-tests/search-excerpt-highlight-tests.swift` and `app/muesli-native/tests/muesli-tests/muesli-search-bar-tests.swift`, plus the highlight assertions in `dictionary-list-layout-tests.swift`.

The ledger is rescanned on new Veil and 115 surfaces by filtering and attributed text usage, not just symbol names. The 011 shared highlight accepts explicit ranges and existing attributed content as well as plain queries, preserves links, markdown, grapheme boundaries and selection, and keeps core FTS5 marker parsing and counts free of UI dependencies. The route parity tests cover folded accents and case, emoji, joined, multiple and overlapping terms, truncated FTS snippets, no match, clearing, focus, singular and plural counts and equivalent rendered runs per route. Ordinary selection and syntax styles are excluded.

### 5.2 Build order

1. 011 first, landed as a tested foundation commit, then 001 to 010 built in parallel from that commit, with one integrator for shared files (controllers, render routing, manifest, exports, indexes), then 012 built after 001. `011-component-library-and-search-highlight` lands the shared design-system search highlight component with its range and attributed input API, its theme token and tests, the chart roles in tokens, the match count style, the component folders with relative Swift source and gallery symlinks, dedicated gallery renders, the extended `DesignSystemCatalogTests`, the `app/DESIGN.md` pointer, the expanded `DESIGN.md` content and the shared component fixes from audit-components.
2. `001` to `010` fork from that SHA and build in parallel. Every child consumes the 011 names and does not duplicate them. Each child records the foundation SHA and landed names before writing. The integrator owns shared controllers, render routing, manifest, exports, feature numbers, track map and generated indexes, applies lane deltas from one queue, re-renders after conflict resolution and lands shared-file changes. Keep 011 responsible through final gallery reconciliation.
3. `012-notes-block-editor` builds after `001-meeting-page` lands because it lives inside the meeting page and replaces the mode-based notes editor. It records 001's landed commit and the 011 and 001 names before writing, consumes them and does not duplicate them. Its shared-file deltas in `meeting-detail-view.swift`, `meeting-notes-view.swift`, `meetings-view.swift` and the design system go through the integrator, including the board 9 action bar pattern that extends 001 and 008.
4. Do not remove APIs while callers still need them. Migrate all callers in one compiling change or use short-lived forwarding wrappers with a deletion check. A child that touches a shared file reads its landed change or the integrator's merged contract first and keeps it. A child that finds a missing shared token or component records it as a requirement for 011 or its own child, never as a private raw value.

### 5.3 Operator rules

| ID | Rule | Applies to |
|----|------|------------|
| CC-5 | Every dropdown, picker or menu goes through the app's `MuesliActionPanel`. Never a native `NSMenu`, `NSPopUpButton`, SwiftUI `Menu`, `.pickerStyle(.menu)`, `.contextMenu` or `.popover` where a panel belongs. | Every child |
| CC-6 | Design-system tokens only. No raw colour, radius, spacing, type or motion literal. `DesignSystemConventionTests` and its ratchet in `design-system-baseline.tsv` enforce it. A new value is a theme role or component token with its manifest and tokens.json export. | Every child |
| CC-7 | Dark only. Everything stays on this Mac. No cloud, account, sharing or sync flow. | Every child |
| CC-8 | No real names, email addresses or private meeting content in tracked files. Use invented fixtures like the renders. | Every child |
| CC-9 | No em dashes and no semicolons in prose, docs, notes and copy. | Every child and this parent |
| CC-10 | Code comments explain the durable why only and never name packet, task, requirement or acceptance ids. | Every child |
| CC-11 | Keep the app's existing accessibility, keyboard, focus, IME, undo and Reduce Motion behaviour. Any motion or chart animation honours `accessibilityReduceMotion`. | Every child |
| CC-12 | Each child updates the design-system manifest and README entry, feature catalog, manual testing playbook, changelog and architecture docs its change touches, and keeps the anchor and scenario checkers at baseline. | Every child |
| CC-14 | Common actions are always visible and clickable. Command-K stays as the power path, and no common action is reachable only through a shortcut menu. Return stays reserved for typing. | Every child and this parent, operator amendment A7 |
| CC-15 | Design system first. Every child uses and updates the design system: tokens in `app/design-system/tokens`, `components.json`, a component page per new or changed component, the README five-heading entries, the HTML catalogue `muesli-design-system.html`, and the sections of `app/design-system/DESIGN.md` it touches (011 creates it as the app style reference: tokens, type scale, spacing, radii, motion including the bklit chart motion, component tiers, the search highlight and the dark theme rules). Components follow the atom, molecule and organism tiers with one shared component per pattern and no page-local copies. Code follows `sk-code` with inline comments that explain the durable why. Each child's tasks end with a Mistral review of its component architecture, code style and comments, and its checklist has a row for each. | Every child |

### 5.4 Child acceptance

Every child's acceptance criteria include:

1. Its screens are re-rendered at the approved sizes and a side-by-side check against each of its approved boards is recorded with the render paths and the result.
2. The fork build prints its `ok` line and two full gate runs pass with zero failures and equal test counts at or above the baseline in its spec.
3. Its `scripts/done-check.sh` passes every automated leg. Only Manual and VoiceOver rows tied to the installed app may remain open for the operator.
4. `validate.sh <folder> --strict --no-recursive` prints `RESULT: PASSED`.
5. Its source coverage matches section 5.5: every board and every High, Medium and Low finding is either a requirement or has a citation to a later packet that replaces the area.
6. Its search highlight call sites from section 5.1 use the 011 shared component and none of its private tinting remains.
7. Its board ledger rows in section 5.6 are complete and set equal to its approved source boards, with real interactive flows, two passing child gate runs and its automated done-checks passing. A collage, screenshot viewer, repeated render or deferred board cannot close a child.
8. Its design system changes are recorded in tokens, `components.json`, a component page per new or changed component, the README, `muesli-design-system.html` and the `DESIGN.md` sections it touches, and its tasks end with Mistral reviews of component architecture, code style and comments with a checklist row for each.

### 5.5 Source coverage counts

Requirement source counts from the approved boards and the eight audit groups. Children 001 to 003 and 012 have proposal boards only. Children 004 to 011 have audit boards plus the High, Medium and Low findings listed in their `AUDIT.md`.

| Child | Source folder | Mockup boards | High | Medium | Low |
|-------|---------------|---------------|------|--------|-----|
| 001-meeting-page | `proposals/astra-2026-12-19/meeting` | 5 | 0 | 0 | 0 |
| 002-insights-bklit-charts | `proposals/astra-2026-12-19/insights` | 4 | 0 | 0 | 0 |
| 003-onboarding | `proposals/astra-2026-12-19/onboarding` | 6 | 0 | 0 | 0 |
| 004-library-pages | `builds/audit-library` | 5 | 4 | 14 | 9 |
| 005-sheets-and-global-search | `builds/audit-sheets` | 6 | 3 | 12 | 7 |
| 006-floating-surfaces | `builds/audit-floating` | 6 | 8 | 13 | 9 |
| 007-sidebar-empty-and-experimental | `builds/audit-experimental` | 6 | 6 | 10 | 7 |
| 008-meetings-area | `builds/audit-browse` | 6 | 10 | 21 | 11 |
| 009-chat-window | `builds/audit-chat` | 6 | 6 | 15 | 9 |
| 010-settings-shortcuts-models | `builds/audit-settings` | 6 | 6 | 23 | 7 |
| 011-component-library-and-search-highlight | `builds/audit-components` | 4 | 7 | 29 | 31 |
| 012-notes-block-editor | `proposals/astra-2026-12-19/notes-editor` | 9 | 0 | 0 | 0 |
| **Total** | | **69** | **50** | **137** | **90** |

### 5.6 Board ledger

| ID | Requirement | Applies to |
|----|-------------|------------|
| CC-13 | A machine-readable board ledger at `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` pins the approved source set for the wave. In child order the board counts are 5, 4, 6, 5, 6, 6, 6, 6, 6, 6, 4, 9, from `proposals/astra-2026-12-19/meeting`, `proposals/astra-2026-12-19/insights`, `proposals/astra-2026-12-19/onboarding`, `builds/audit-library`, `audit-sheets`, `audit-floating`, `audit-experimental`, `audit-browse`, `audit-chat`, `audit-settings`, `audit-components` and `proposals/astra-2026-12-19/notes-editor` respectively. Each board row records its unique source id and source hash, exact viewport, proposed region for comparisons, fixture and state, production route, owner, test, actual render and render hash, code SHA, side-by-side decision and fixes. Every audit finding maps to its own row. The ledger requires set equality with the approved source folders and real interactive flows. A child closes only on two passing child gate runs plus its automated done-checks and complete ledger rows. A collage, screenshot viewer, repeated render or deferred board cannot close a child. Review is Dark at board size, narrow and wide, with empty, loading and error states, keyboard, accessibility and reduced motion. | 001 to 012 |

### 5.7 Follow-on packet 116

Operator amendments A2 to A6 belong to packet 116, which lands after the design wave and the Veil port. They cover the identity cleanup and rename with migration, the input method move into the native sources, folding `ai-elements-swift` into the app, renaming the local code skill and the identity decisions and inventory from the advisor answer. They are not part of 115. Lanes keep using `scripts/fork.sh` and the current names until packet 116 lands. Packet 116 regenerates link text from its rename mapping because Git moves do not rewrite link text.
<!-- /ANCHOR:requirements -->

---

## RELATED DOCUMENTS

- **Operator picks**: `/Users/michelkerkmeester/muesli-recovery/proposals/astra-2026-12-19/operator-picks.md` (all 60 boards approved on 2026-12-19, plus the 9 notes editor boards approved the same day, 69 in total)
- **Proposals**: `proposals/astra-2026-12-19/meeting/`, `insights/`, `onboarding/` and `notes-editor/` with `png/`, `project/*.dc.html` and `DESIGN-NOTES.md`
- **Operator references**: `proposals/astra-2026-12-19/notes-editor-refs/` read for design direction only, never copied into tracked files
- **Audits**: `builds/audit-library`, `audit-sheets`, `audit-floating`, `audit-experimental`, `audit-browse`, `audit-chat`, `audit-settings` and `audit-components` with `AUDIT.md`, `png/`, `project/` and `DESIGN-NOTES.md`
- **Chart reference**: `proposals/astra-2026-12-19/bklit-chart-research.md`
- **Onboarding research**: `proposals/astra-2026-12-19/mobbin-onboarding-research.md`
- **Operator amendments**: `/Users/michelkerkmeester/muesli-recovery/lanes/design-briefs/amendments.md` (A1 in 011, A7 in 012, A2 to A6 in packet 116)
- **Advisor answer**: `/Users/michelkerkmeester/muesli-recovery/builds/astra-planner/answer-1.md` sections "Landing order and capacity", "Boards, search and architecture" and "Component layout"
- **Board ledger**: `board-ledger.json` under this parent, populated by the build lanes before any child closes
- **Follow-on packet**: packet 116 holds operator amendments A2 to A6
- **Current renders**: `app/assets/screenshots/screens/dark/` and `app/assets/screenshots/screens/index.md`
- **Design system**: `app/design-system/README.md`, `tokens/tokens.json` and `components/`
- **Model packets**: `specs/system/010-app-fork-improvements/112-merged-meetings-browser/` and `110-design-system-conformance/`
- **Parent map**: `specs/system/010-app-fork-improvements/spec.md`
- **Phase children**: See sub-folders `NNN-*/` once the parallel child runs create them
- **Graph Metadata**: See `graph-metadata.json` for `derived.last_active_child_id` pointer
