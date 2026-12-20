---
title: "Goal: Phase 113: finish all open and planned work"
description: "The durable directive this loop executes against and the criteria that decide when it is done."
trigger_phrases:
  - "finish all open work loop"
  - "fork wave closeout loop"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/113-loop-finish-all-open-and"
    last_updated_at: "2026-12-19T06:30:00Z"
    last_updated_by: "main-session"
    recent_action: "Drafted the loop that lands every open lane, builds 110, 111 and the Veil port, and runs two review and fix passes"
    next_safe_action: "Run loop.cjs next from the integration checkout root and dispatch the ready items"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "main-2026-12-18"
      parent_session_id: null
    completion_pct: 5
    open_questions: []
    answered_questions: []
---
# Goal: Phase 113: finish all open and planned work

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Land every open and planned packet of the Skilled Transcriber fork into the integration branch fully autonomously: the twelve audit lanes, packets 110 and 111, the Veil port phases, the design review wave (phase parent 115, twelve children planned and built from the operator's 2026-12-19 picks on all 60 mockup boards and the app-wide audit), the identity cleanup (packet 116), two review and fix passes with no open P0 or P1 finding, and a final head that builds, gates, validates and is installed. No step waits for the operator.

### Decisions

| ID | Decision |
|----|----------|
| D1 | Loop: graph. Round cap: at most 80 rounds. No-progress exit: when an item reaches the failure cap, stop, report its failure and the open items as follow-up phases, and leave the integration branch at its last gated head |
| D2 | Workers are DeepSeek V4.1 Flash max through cli-opencode on opencode-go and Mistral 5 Flash max through cli-mistral-vibe, as the operator directed on 2026-12-18. Reviews of the loop contract use cli-mistral-vibe |
| D3 | Every lane builds in its own clone. Only the orchestrator writes the integration checkout, one landing at a time, and each landing is gated by `integ-check.sh` before the next |
| D4 | Open questions inside packets take the packet's stated default, recorded as default pending operator. The loop never stops to ask |
| D5 | Installing is allowed without asking for the rest of 2026-12-18 (no more meetings). Pushing to the public repo and to the private mirror stays the operator's |
| D6 | The design review wave follows the operator's picks: every board marked Build. Charts and visualisations port bklit (bklit.com), micro animations included, to SwiftUI and the app design system. Onboarding draws on Mobbin onboarding patterns while keeping the app's own style. Mockups and audits live in `~/muesli-recovery/proposals/astra-2026-12-19/` and `~/muesli-recovery/builds/audit-*/` |
| D7 | From 2026-12-19 the operator directed DeepSeek V4.1 Flash max (1214) through cli-opencode and Mistral 5 Flash max through cli-mistral-vibe for the remaining work, the design wave included |
| D8 | Maximal parallelism (operator, 2026-12-19): independent lanes run at once on DeepSeek V4.1 Flash max (1214) across both opencode-go accounts, and Mistral 5 Flash max runs as many processes at once as the lanes need, because since 2026-12-19 every Vibe run shares the one keychain sign-in. The design wave builds beside the Veil port instead of after it, and landings stay serial with conflicts resolved at landing |
| D9 | Design system first (operator, 2026-12-19): every change uses and updates the design system (tokens, components.json, component pages, README, the HTML catalogue) and the app's own `app/design-system/DESIGN.md`, kept current. Components follow the atom, molecule and organism architecture with one shared component per pattern. Code follows sk-code style with inline comments that explain the durable why |
| D10 | Identity cleanup (operator, 2026-12-19) is packet 116, built after the design wave and the Veil port land: app/fork is retired by relocating its live parts, all fork naming and the muesli prefix leave paths, assets, types, scripts and docs, and on-disk identifiers (bundle id, Keychain services, data folder, defaults domain) are renamed with a tested first-launch migration. The input method source moves from app/cotypist-input-method into the native sources folder. The local code skill is renamed sk-code-skilled-transcriber. The ai-elements-swift package is removed: its call sites move to our own design system, and only what it lacks (markdown rendering, icons, shimmer) is rebuilt there on our tokens, keeping its Apache-2.0 and Phosphor MIT notices. Upstream licence and attribution text keeps the Muesli name |
| D11 | Every design-system component is one folder with its page, links to its real Swift code and its gallery render (operator, 2026-12-19) |
| D12 | Identity values (operator, 2026-12-19): the reverse-DNS prefix is com.skilled.transcriber for the app, its channels and its helper, and signing stays on team PYJLSWYJ2N, which becomes the build default. Existing data is copied non-destructively from the current production profile. Remote contracts (model hosts, catalog URLs, signed manifests, any iCloud container) keep their names under a reviewed compatibility map |
| D13 | Notes editing and visible actions (operator, 2026-12-19): child 012 makes meeting notes an always-editable Notion-style block editor over Markdown with a persistent toolbar, drag handles, block menu, slash inserter and selection bubble, and every child keeps common actions visible and clickable with Command-K as the power path |
| D14 | The meeting overlay port has the lowest priority (operator, 2026-12-19): its lane pauses after phase 100, and phases 101 to 106 build only after the design wave and the identity cleanup land, rebased onto the renamed tree, before the second review pass |
| D15 | The newly approved design mockups build first (operator, 2026-12-19): the design wave takes the DeepSeek capacity ahead of every other lane, the first whole-app deep review waits until the design wave lands so it reviews the new screens, and the identity cleanup and the overlay follow |
| D16 | Screenshots stay current along the way (operator, 2026-12-19): every design child, the identity cleanup and each overlay phase re-take the renders of what they change, update the indexes and contact sheets and pass the render checker before they close |
| D17 | Overnight autonomy (operator, 2026-12-19 night): the loop runs unattended until all open work, review and verification is perfect. It never waits for an answer and takes the recommended option at every decision point, recording it as default pending operator. A watcher keeps every lane moving so nothing stalls. DeepSeek V4.1 Flash max and Mistral 5 Flash max run at the widest parallelism that still makes progress, and Astra 6.3 at medium effort is used tactically for the hardest problems once its usage resets. Pushes, purchases and installs wait for the operator |
<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] Every lane and planned packet is landed with its records closed and a strict validator pass
- [ ] All eleven design wave children of 115 and the parent are landed, closed, validated and gated, each matching its approved mockup
- [ ] The design system and the app's DESIGN.md are current with every landed change, with zero raw literals, a clean convention check and a passing architecture and code style review per design child
- [ ] Packet 116 is landed: no fork layer, no inherited muesli naming outside licence text, and existing user data migrated on first launch
- [ ] Both review passes end with no open P0 or P1 finding
- [ ] The final head builds, gates twice, validates recursively and is installed
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is volatile progress, not part of the directive.

| Item | State | Evidence |
|------|-------|----------|
| Loop contract | Drafted | `loop.md` |
| operator decisions | recorded | decision-record.md Q001 Q002 via continuity writer |
<!-- /ANCHOR:log -->
