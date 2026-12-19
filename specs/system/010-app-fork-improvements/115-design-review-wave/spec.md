---
title: "Feature Specification: Design review wave"
description: "The approved design review wave: eleven Level 2 child phases that build the 60 approved boards, the audit findings, the bklit chart look and motion, the Mobbin onboarding patterns and one shared design-system search highlight."
trigger_phrases:
  - "design review wave"
  - "design review phase parent"
  - "approved design boards"
  - "bklit chart motion"
  - "mobbin onboarding patterns"
  - "shared search highlight"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/115-design-review-wave"
    last_updated_at: "2026-12-19T07:50:00Z"
    last_updated_by: "design-plan-parent"
    recent_action: "Planned eleven child phases and listed search highlight call sites"
    next_safe_action: "Plan each child in its own lane, starting with 011"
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
| **Priority** | P1, operator approved all 60 design review boards to build on 2026-12-19 |
| **Status** | Planned: parent authored in the design lane on 2026-12-19, eleven child plans pending parallel runs, build not started |
| **Created** | 2026-12-19 |
| **Branch** | `design` |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | system/010-app-fork-improvements |
| **Predecessor** | 113-loop-finish-all-open-and |
| **Successor** | None |
| **Handoff Criteria** | Eleven Level 2 child packets exist and validate with Status `Planned: ...`. Build starts with 011 for the shared design-system components, the one search highlight, the chart roles and other new tokens, then 001 to 010 in number order. Each child closes on two passing gate runs, its screens re-rendered with a side-by-side check against its approved board, and its `scripts/done-check.sh` passing every automated leg |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The operator reviewed 60 approved design boards on 2026-12-19 and marked every board Build. They cover the meeting page, Insights, onboarding, the library pages, sheets and global search, the floating surfaces, sidebar and empty states, the meetings area, the chat window, settings, shortcuts and models, and the component library. Eight audit groups also recorded High, Medium and Low findings with a render as evidence. The app still draws the earlier screens, several surfaces tint search matches in separate private ways, charts have no shared motion language, and no single packet owns the path from approved board to verified build. The approval page also carried two operator notes: bring the bklit chart look and micro animations into SwiftUI and the design system, and draw on the Mobbin onboarding patterns while keeping the app's own style. The refreshed page added the requirement that search highlight styling be consistent across the app.

### Purpose
Plan the whole review wave as one phase parent with eleven Level 2 child packets. Each child turns its approved boards and findings into requirements, builds the surface, re-renders its screens against its board, passes the gates twice and closes on its done-check. Child 011 lands the shared component, chart and highlight foundation first, then children 001 to 010 build the approved screens on that foundation.

> **Phase-parent note:** This spec.md is the ONLY authored document at the parent level. All detailed planning, task breakdowns, checklists and decisions live in the child phase folders listed in the Phase Documentation Map below. This keeps the parent from drifting stale as phases execute and pivot.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Eleven child phase folders under this parent, each a full Level 2 packet with Status `Planned: ...`, planned from its approved boards and findings:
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
- Every child packet contains `spec.md`, `plan.md`, `tasks.md`, `acceptance-criteria.md`, `checklist.md`, `description.json`, `graph-metadata.json` and `scripts/done-check.sh` modelled on `specs/system/010-app-fork-improvements/112-merged-meetings-browser/scripts/done-check.sh`. `implementation-summary.md` is written when the work lands.
- All 60 approved boards are approved design source for their surface. Children 001 to 003 treat every board in their proposal folder as approved design. Children 004 to 011 turn every High and Medium audit finding into a requirement, mocked or not. Every Low finding becomes a requirement too unless a later packet replaces the area, in which case the child cites that packet and the reason.
- The bklit chart reference directs 002 and every chart in the wave. 002 requirements carry the exact motion values from section "Motion" of `bklit-chart-research.md`: load reveals of 1100 ms with cubic-bezier(0.85, 0, 0.15, 1), bar stagger ending in about 1.2 s with the same easing, heatmap column sweep of 1100 ms with 450 ms cell fade and settle, sparkline draw of 900 ms, pie tick ring light-up of 1.4 s ease-out, crosshair and dot spring with stiffness 300 and damping 30, tooltip follow with damping 20 and 120 ms fade-out delay, data and range morph of 500 ms with rolling digits, diagonal shimmer skeleton, and reduced motion mapped to `accessibilityReduceMotion` that skips reveals and springs and snaps bars. Chart roles belong in the design system tokens from 011: grid, axis label, crosshair, series and five-step sequential scale. Use the app type scale with tabular digits and never import bklit's indigo series colour.
- The Mobbin onboarding research directs 003. Its requirements name the adopted patterns per step, the three avoided patterns and the gaps that need original design: the model download screen, the shortcut recording field with key caps that fill as keys are pressed, and the macOS Accessibility and Screen Recording permission screens. Keep the app's own style and private local behaviour.
- Cross-cutting requirements in section 5: one shared design-system search highlight, build order, operator rules, child acceptance and source coverage counts.

### Out of Scope
- Creating or editing any child folder in this parent run. Parallel child runs write their own folders from the parent commit.
- Building or rendering the redesign in this parent run. This run writes the parent trio, the search highlight call-site ledger and the parent map row only.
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
| `specs/system/010-app-fork-improvements/115-design-review-wave/001-meeting-page/` through `011-component-library-and-search-highlight/` | Create | Children | Eleven Level 2 planned packets with spec, plan, tasks, acceptance criteria, checklist, metadata and done-check |
| `app/muesli-native/sources/`, `app/muesli-native/tests/`, `app/design-system/`, `app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/`, `app/assets/screenshots/` | Modify/Create | Children | Child-owned app code, tests, design-system entries, docs, playbook, changelog and re-rendered screens |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:phase-map -->
## PHASE DOCUMENTATION MAP

> This spec uses phased decomposition. Each phase is an independently executable child spec folder. All implementation details (plan, tasks, checklist, decisions, continuity) live inside the phase children.

| Phase | Folder | Focus | Status |
|-------|--------|-------|--------|
| 1 | `001-meeting-page/` | Approved meeting page: Notes, Transcript, Recording, Processing and Narrow boards. Title, people avatar stack and person card, folder chip, integrated player, readable notes document, speaker gutter transcript with time links, live Notes beside transcript, honest processing progress and narrow single pane | Planned: child planned in the design wave on 2026-12-19, build not started |
| 2 | `002-insights-bklit-charts/` | Approved Insights redesign and bklit chart reimplementation in SwiftUI: period control, daily activity chart, calendar heatmap and streaks, app and meeting type breakdowns, separate word rankings, first-dictation state, narrow layout, local PNG share, exact motion values and chart tokens | Planned: child planned in the design wave on 2026-12-19, build not started |
| 3 | `003-onboarding/` | Approved first run: seven steps in six views. Welcome and use cases, model cards and download, shortcut keyboard preview, shared permission and meeting behavior view, live practice dictation, finish next actions, with Mobbin patterns per step and original design for the gaps | Planned: child planned in the design wave on 2026-12-19, build not started |
| 4 | `004-library-pages/` | Library pages from audit-library: People unnamed voices and compact rows, Dictations match tint and period filters, Dictionary tags and selection, Templates repair and preview, 5 boards and 27 findings including 4 High and 14 Medium | Planned: child planned in the design wave on 2026-12-19, build not started |
| 5 | `005-sheets-and-global-search/` | Sheets and global search from audit-sheets: global search panel results, actions, excerpts, sort and counts, Granola import, speaker assignment, older meeting review, meeting templates empty state, cleanup presets, new contact and device pairing, 6 boards and 22 findings including 3 High and 12 Medium | Planned: child planned in the design wave on 2026-12-19, build not started |
| 6 | `006-floating-surfaces/` | Floating surfaces from audit-floating: call-end and signal-lost notices, Meeting now overlay sources and states, live instruction review, Vidshot failure and retained media, Quill answer controls, recording indicator styles, 6 boards and 30 findings including 8 High and 13 Medium | Planned: child planned in the design wave on 2026-12-19, build not started |
| 7 | `007-sidebar-empty-and-experimental/` | Sidebar, empty states and experimental surfaces from audit-experimental: Time Turner setup, Vidshots blocked reason, empty Meetings, People and Dictations, Dictionary suggestions, sidebar Settings update row, compact rail and overlay, 6 boards and 23 findings including 6 High and 10 Medium | Planned: child planned in the design wave on 2026-12-19, build not started |
| 8 | `008-meetings-area/` | Meetings area from audit-browse: browser column widths, nested columns, compact rail, Today and capture ownership, meeting search matches, folder menus, empty library, activity and Privacy, global search route to 005, 6 boards and 42 findings including 10 High and 21 Medium | Planned: child planned in the design wave on 2026-12-19, build not started |
| 9 | `009-chat-window/` | Separate chat window from audit-chat: fresh draft selection, saved conversation identity, history search, streaming Stop and Escape, model picker, docked and overlay settings, markdown links, skills menu slash search, skills manager, Terminal warning and private mode, 6 boards and 30 findings including 6 High and 15 Medium | Planned: child planned in the design wave on 2026-12-19, build not started |
| 10 | `010-settings-shortcuts-models/` | Settings, shortcuts and models from audit-settings: settings search and source counts, summary backend disclosure, dictation provider and model, meetings sections, appearance, experimental, shortcuts conflict recapture and repair, About and update, models shared file uses and removal, 6 boards and 36 findings including 6 High and 23 Medium | Planned: child planned in the design wave on 2026-12-19, build not started |
| 11 | `011-component-library-and-search-highlight/` | Component library and one shared search highlight from audit-components: recording alerts, capture mode failure, button focus and disabled states, field and editor validation, the remaining component findings, the shared search highlight component and theme token with test, chart roles and other new tokens, 4 boards and 67 findings including 7 High and 29 Medium. Builds first | Planned: child planned in the design wave on 2026-12-19, build not started |

### Phase Transition Rules

- Build order is `11`, then `1`, `2`, `3`, `4`, `5`, `6`, `7`, `8`, `9`, `10`. Child 011 lands the shared design-system components, the one search highlight and its theme token, the chart roles and any other shared token first, so every later child consumes them.
- Each phase MUST pass `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh <folder> --strict --no-recursive` independently before the next phase begins.
- Every child starts as a full Level 2 packet with Status `Planned: ...` and stays planned until its build lane closes it. Each child run writes only its own folder. The parent owner updates the parent map status after a child closes.
- Parent spec tracks aggregate progress via this map.
- Use `/speckit:resume [parent-folder]/[NNN-phase]/` to resume a specific phase.
- Run `validate.sh --recursive` on parent to validate all phases as an integrated unit after the child folders exist.

### Phase Handoff Criteria

| From | To | Criteria | Verification |
|------|-----|----------|--------------|
| Parent plan | 011-component-library-and-search-highlight | Parent map and search highlight call-site ledger exist and 011 is planned as a Level 2 packet | `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/115-design-review-wave/011-component-library-and-search-highlight --strict --no-recursive` prints `RESULT: PASSED` |
| 011-component-library-and-search-highlight | 001-meeting-page | Shared design-system search highlight, chart roles and other new shared components and tokens land with tests | 011 validator prints `RESULT: PASSED`, its component and highlight tests pass and 001 consumes the shared names |
| 001-meeting-page | 002-insights-bklit-charts | 001 closes with two green gates, re-taken screens, side-by-side board check and done-check green except operator manual rows | `bash specs/system/010-app-fork-improvements/115-design-review-wave/001-meeting-page/scripts/done-check.sh` prints no automated FAIL |
| 002-insights-bklit-charts | 003-onboarding | 002 closes with exact bklit motion values, chart tokens consumed, two green gates, re-taken screens, side-by-side board check and done-check green except operator manual rows | `bash specs/system/010-app-fork-improvements/115-design-review-wave/002-insights-bklit-charts/scripts/done-check.sh` prints no automated FAIL |
| 003-onboarding | 004-library-pages | 003 closes with adopted Mobbin patterns named per step, original design for the gaps, two green gates, re-taken screens, side-by-side board check and done-check green except operator manual rows | `bash specs/system/010-app-fork-improvements/115-design-review-wave/003-onboarding/scripts/done-check.sh` prints no automated FAIL |
| 004-library-pages | 005-sheets-and-global-search | 004 closes with shared search highlight adopted and private tinting deleted, two green gates, re-taken screens, side-by-side board check and done-check green except operator manual rows | `bash specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages/scripts/done-check.sh` prints no automated FAIL |
| 005-sheets-and-global-search | 006-floating-surfaces | 005 closes with shared search highlight adopted in global search, the legacy snippet tint deleted or the route retired with a citation, two green gates, re-taken screens, side-by-side board check and done-check green except operator manual rows | `bash specs/system/010-app-fork-improvements/115-design-review-wave/005-sheets-and-global-search/scripts/done-check.sh` prints no automated FAIL |
| 006-floating-surfaces | 007-sidebar-empty-and-experimental | 006 closes with two green gates, re-taken screens, side-by-side board check and done-check green except operator manual rows | `bash specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/scripts/done-check.sh` prints no automated FAIL |
| 007-sidebar-empty-and-experimental | 008-meetings-area | 007 closes with two green gates, re-taken screens, side-by-side board check and done-check green except operator manual rows | `bash specs/system/010-app-fork-improvements/115-design-review-wave/007-sidebar-empty-and-experimental/scripts/done-check.sh` prints no automated FAIL |
| 008-meetings-area | 009-chat-window | 008 closes with shared search highlight adopted in meetings search, two green gates, re-taken screens, side-by-side board check and done-check green except operator manual rows | `bash specs/system/010-app-fork-improvements/115-design-review-wave/008-meetings-area/scripts/done-check.sh` prints no automated FAIL |
| 009-chat-window | 010-settings-shortcuts-models | 009 closes with shared search highlight adopted and private chat tinting deleted, two green gates, re-taken screens, side-by-side board check and done-check green except operator manual rows | `bash specs/system/010-app-fork-improvements/115-design-review-wave/009-chat-window/scripts/done-check.sh` prints no automated FAIL |
| 010-settings-shortcuts-models | Done | 010 closes last with shared search highlight adopted in settings and shortcuts, two green gates, re-taken screens, side-by-side board check and done-check green except operator manual rows | `bash specs/system/010-app-fork-improvements/115-design-review-wave/010-settings-shortcuts-models/scripts/done-check.sh` prints no automated FAIL and `validate.sh --recursive` on the parent prints `RESULT: PASSED` for all folders |
<!-- /ANCHOR:phase-map -->

---

<!-- ANCHOR:questions -->
## 4. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive parent run:

1. Build order is 011 first, then 001 to 010 in number order, as the operator directed.
2. The parent run writes only the parent trio, the search highlight call-site ledger and the parent map row. The eleven child folders are left for the parallel child runs named in the plan prompt.
3. Each child is a full Level 2 planned packet with `spec.md`, `plan.md`, `tasks.md`, `acceptance-criteria.md`, `checklist.md`, `description.json`, `graph-metadata.json` and `scripts/done-check.sh` modelled on 112. Status starts `Planned: ...`.
4. The parent marker is `SPECKIT_LEVEL: phase` and `description.json` level is `phase`, so the lean trio validates before child folders exist and after they land.
5. The raw source counts are recorded in section 5.5. Every High and Medium finding is a requirement. Every Low finding is a requirement unless a later child packet replaces the area, which the child cites.
6. Search highlight ownership: 011 defines the one design-system component, theme token and test. 001, 004, 005, 008, 009 and 010 adopt it and delete private tinting in their own call sites. 005 owns the global search panel and the legacy `search-results-view.swift` snippet. 009 owns the shared chat view answer tint even where the floating Ask panel draws it, and 008 owns only the floating panel shell from audit-browse.
7. Manual and VoiceOver checks that need the installed app stay deferred to the operator and are the only allowed open items in a child done-check.
8. Local planning commits use no `--no-verify`, no attribution lines and no push.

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
| CC-2 | Every child that shows search results uses the 011 component and deletes its private tinting. This covers 001 transcript search, 004 Dictations and Dictionary and People, 005 global search and legacy search results, 008 meetings search and activity counts, 009 chat answer and find and slash search, and 010 settings search and Shortcuts search. No private `highlighted`, `highlightTerms`, `snippetText` or `subtitleHighlights` implementation remains. | 001, 004, 005, 008, 009, 010, 011 |
| CC-3 | Match counts use the one `MuesliMatchCount` style from 011. Counts distinguish occurrences from records, keep a fixed trailing column where the board shows one, and count each visible item once. | 001, 004, 005, 008, 009, 010, 011 |
| CC-4 | The shared highlight applies to title, subtitle, excerpt, note and answer text with the same foreground and background treatment. Selection plate, citation highlight and playback line tint stay separate states and never imitate a search match. | 001, 004, 005, 008, 009, 010, 011 |

#### Search highlight call-site ledger

Command run at base head `929d6237`: `rg -n -i 'highlight|searchMatch|tint' app/muesli-native/sources`. Every search-highlight match found is listed here with its owning child. The same scan also returns unrelated style or state tint matches such as button and segmented-control tint, focus highlight, playback row tint, capture region highlight and citation range. Those keep their existing state roles and are not search highlights. They change only in the child that owns that surface and only through design-system tokens.

| Call site | Today | Required change | Owner |
|-----------|-------|-----------------|-------|
| `app/muesli-native/sources/muesli-native-app/meeting-detail-view.swift:251, 365, 897, 916, 925, 1044, 1048, 1052` | Transcript find bar stores `searchHighlight` and passes `highlightedRange` to `MeetingTranscriptView` | Use the 011 shared highlight and keep citation range and playback line tint as separate states | 001 |
| `app/muesli-native/sources/muesli-native-app/meeting-detail-view.swift:3469, 3488, 3496, 3532, 3555, 3558, 3716, 3717, 3737, 3743, 3822` | Bubble `attributedText` calls `SearchExcerptHighlight.attributed` for find words, citation and playback states share highlighted range | Replace the find-word tint at 3822 with the shared component and delete the local helper dependency. Keep citation and playback highlights distinct | 001 |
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

### 5.2 Build order

1. `011-component-library-and-search-highlight` lands first: the shared design-system search highlight component, its theme token and test, the chart roles in tokens, the match count style and the shared component fixes from audit-components.
2. `001` to `010` follow in number order. Every later child consumes the 011 names and does not duplicate them.
3. A child that touches a shared file owned by an earlier child reads its landed change first and keeps its contract. A child that finds a missing shared token or component records it as a requirement for 011 or its own child, never as a private raw value.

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

### 5.4 Child acceptance

Every child's acceptance criteria include:

1. Its screens are re-rendered at the approved sizes and a side-by-side check against each of its approved boards is recorded with the render paths and the result.
2. The fork build prints its `ok` line and two full gate runs pass with zero failures and equal test counts at or above the baseline in its spec.
3. Its `scripts/done-check.sh` passes every automated leg. Only Manual and VoiceOver rows tied to the installed app may remain open for the operator.
4. `validate.sh <folder> --strict --no-recursive` prints `RESULT: PASSED`.
5. Its source coverage matches section 5.5: every board and every High, Medium and Low finding is either a requirement or has a citation to a later packet that replaces the area.
6. Its search highlight call sites from section 5.1 use the 011 shared component and none of its private tinting remains.

### 5.5 Source coverage counts

Requirement source counts from the approved boards and the eight audit groups. Children 001 to 003 have proposal boards only. Children 004 to 011 have audit boards plus the High, Medium and Low findings listed in their `AUDIT.md`.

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
| **Total** | | **60** | **50** | **137** | **90** |
<!-- /ANCHOR:requirements -->

---

## RELATED DOCUMENTS

- **Operator picks**: `/Users/michelkerkmeester/muesli-recovery/proposals/astra-2026-12-19/operator-picks.md` (all 60 boards approved to build on 2026-12-19)
- **Proposals**: `proposals/astra-2026-12-19/meeting/`, `insights/` and `onboarding/` with `png/`, `project/*.dc.html` and `DESIGN-NOTES.md`
- **Audits**: `builds/audit-library`, `audit-sheets`, `audit-floating`, `audit-experimental`, `audit-browse`, `audit-chat`, `audit-settings` and `audit-components` with `AUDIT.md`, `png/`, `project/` and `DESIGN-NOTES.md`
- **Chart reference**: `proposals/astra-2026-12-19/bklit-chart-research.md`
- **Onboarding research**: `proposals/astra-2026-12-19/mobbin-onboarding-research.md`
- **Current renders**: `app/assets/screenshots/screens/dark/` and `app/assets/screenshots/screens/index.md`
- **Design system**: `app/design-system/README.md`, `tokens/tokens.json` and `components/`
- **Model packets**: `specs/system/010-app-fork-improvements/112-merged-meetings-browser/` and `110-design-system-conformance/`
- **Parent map**: `specs/system/010-app-fork-improvements/spec.md`
- **Phase children**: See sub-folders `NNN-*/` once the parallel child runs create them
- **Graph Metadata**: See `graph-metadata.json` for `derived.last_active_child_id` pointer
