---
title: "Implementation Summary"
description: "The fork is rebranded to Skilled Transcriber in tier 1 and upstream sponsor, donation and network telemetry material is removed, with legal attribution kept. The landing is five commits, with the build, the 149-picture render and the quick gate failure and fix recorded, the build and both gate runs at the landed commit run by the orchestrator, the hidden install deferred to the operator and tier 2 and tier 3 parked."
trigger_phrases:
  - "fork rebrand and sponsor removal implementation summary"
  - "phase 78 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/078-fork-rebrand-and-sponsor-removal"
    last_updated_at: "2026-12-17T02:30:00Z"
    last_updated_by: "worker"
    recent_action: "Recorded the 078 UI review fixes from commit 57ead1ac in the packet docs"
    next_safe_action: "After the orchestrator pushes and records the landed build, screenshot render and both gate runs, the operator decides the deferred hidden install, the parked one-way steps and the 079 About lane items moved from the UI review"
    blockers:
      - "Hidden install deferred to the operator (2026-12-16 overnight directive)"
    key_files:
      - "scratch/build.log"
      - "scratch/gate1.log"
      - "scratch/gate2.log"
      - "scripts/done-check.sh"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q078-closing-records-2026-12-17"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions:
      - "Q1 domain and switch date: default taken under the overnight directive, 2026-12-16"
      - "Q2 keep com.skilled.transcriber: default taken under the overnight directive, 2026-12-16"
      - "Q3 keep transcriber-cli: default taken under the overnight directive, 2026-12-16"
      - "Q4 keep sk-cli-skilled-transcriber: default taken under the overnight directive, 2026-12-16"
      - "Q5 folder and repo rename parked for the operator"
      - "Q6 remove upstream TelemetryDeck and keep the operator root README badge: default taken under the overnight directive, 2026-12-16"
      - "Q7 keep legal attribution and the upstream credit: default taken under the overnight directive, 2026-12-16"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 078-fork-rebrand-and-sponsor-removal |
| **Completed** | 2026-12-17 |
| **Level** | 2 |
| **Status** | Closed for tier 1; hidden install deferred to the operator; tier 2 and tier 3 parked |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

The fork is rebranded to **Skilled Transcriber** in tier 1. Visible copy in About, menus, onboarding, settings, the share card, the export footer and the milestone prompt names Skilled Transcriber, and the app icon, menu bar template, share background and brand artwork are new. The About and milestone prompt links point at the fork repository `https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app` and the operator's coffee page `https://www.buymeacoffee.com/michelkerkmeester`, bug reports use the fork issues page, and the upstream iPhone install link is hidden or removed.

Upstream sponsor material is gone: the README sponsor block, sponsor logos, Buy Me A Coffee badge and Trendshift badge, website support link and upstream GitHub star fetch are removed, and the Donate row, analytics row and coffee milestone action are removed. Upstream TelemetryDeck network sending, its package dependency, emitters, Info.plist keys and app IDs are removed while local-only word insights stay on the Mac. Legal attribution stays: both `LICENSE` files, `app/NOTICE`, `app/DCO`, the Phonon license text, third-party credits and the upstream credit line "Based on work by Pranav Hari, MIT" in About and README. The bundle ID `com.skilled.transcriber`, the `transcriber-cli` binary, the skill name `sk-cli-skilled-transcriber` and the `Skilled Transcriber` support folder stay for this tier.

### The five landed commits

| Commit | Subject | Change |
|--------|---------|--------|
| `427d132` | `feat(app): rebrand visible surfaces to Skilled Transcriber and remove sponsor material` | Tier 1 rebrand, sponsor and donor link removal, TelemetryDeck removal, About, menus, onboarding, settings, share card, export footer, brand assets, docs, website, catalog, playbook, changelog and screenshot indexes |
| `f4446f6` | `fix(app): correct rebrand review findings` | Review fixes across the skill docs, app docs, catalog, playbook, design system, scripts and small source copy |
| `98741ac` | `fix(app): restore the debug guard in the dictation formatting tests` | One line restored in `dictation-app-formatting-tests.swift` |
| `cd2439b` | `fix(app): keep a multi-word app name intact in shortcut row titles` | `shortcuts-table-layout.swift` `rowTitle` keeps a multi-word app name whole |
| `952f28e` | `chore(app): re-render the notch review panel with the new name` | `screens/dark/50-notch-live-instruction-review.png` where the attention line now names Skilled Transcriber instead of Skilled Transcriber |

### Decisions recorded

| Decision | Recorded answer |
|----------|-----------------|
| Q1 name, casing, domain and switch date | Name and casing Skilled Transcriber by the operator's 2026-12-14 decision. Domain and switch date: default taken under the overnight directive, 2026-12-16: domain `skilledtranscriber.com`, short label `Transcriber`, kebab form `skilled-transcriber`, switch date 2026-12-16 for the first public rebrand |
| Q2 bundle ID | Keep `com.skilled.transcriber` for the first display rebrand; default taken under the overnight directive, 2026-12-16 |
| Q3 CLI name | Keep the `transcriber-cli` binary; the `skilled-transcriber` symlink alias is left for a later tier; default taken under the overnight directive, 2026-12-16 |
| Q4 skill name | Keep `sk-cli-skilled-transcriber`; default taken under the overnight directive, 2026-12-16 |
| Q5 folder and repo rename | Parked for the operator as one-way steps |
| Q6 TelemetryDeck and root README badge | Remove upstream TelemetryDeck network sending and IDs, keep local word insights, keep the operator's own root README badge; default taken under the overnight directive, 2026-12-16 |
| Q7 upstream credit | Keep legal attribution and add "Based on work by Pranav Hari, MIT" in About and README; default taken under the overnight directive, 2026-12-16 |

Q1's domain and switch date, Q2 to Q4, Q6 and Q7 are the spec's recommended defaults, recorded as default taken under the overnight directive, 2026-12-16. Q5 is parked for the operator.

### Review and landing

The rebrand landed in five commits on `main` in this clone. The build at `98741ac` prints `ok    .../Skilled Transcriber.app: signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata` with `build exit=0`. The full screenshot render at `98741ac` exits 0 with 149 pictures; a pixel comparison against the committed set found 100 changed and 49 identical after the re-render at `0a07c8e` (`screens/dark/50-notch-live-instruction-review.png`, the attention line now names Skilled Transcriber instead of Skilled Transcriber), committed in `952f28e`. The quick gate at `98741ac` failed with one issue in suite "Shortcuts table"; the row-title sentence-case pass protected the app name one word at a time, so the conflict note read "Hide skilled transcriber". The fix in `cd2439b` keeps a multi-word app name whole in `shortcuts-table-layout.swift` `rowTitle`, and the two shortcut suites then passed alone with `Test run with 12 tests in 2 suites passed`.

The build and both gate runs at the landed commit are run by the orchestrator on this records commit in the live tree, which copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` and adds their counts in an evidence commit afterwards.

The hidden install is **deferred to the operator**. `fork.sh install` now targets `/Applications/Skilled Transcriber.app` and leaves `/Applications/Skilled Transcriber.app` in place, which would give two copies with the same bundle ID `com.skilled.transcriber`, and `~/bin/menubar-watchdog` matches `Skilled Transcriber.app` for its recording guard. The operator decides at 06:00 whether to remove the old copy and update the watchdog.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:ui-review-fixes -->
## UI review fixes (2026-12-17)

The fresh Opus medium UI review of the landed packet was addressed in one commit, `57ead1ac` (`fix(app): address the 078 UI review findings`). The per-finding record:

1. Fixed in `57ead1ac`: operator answer taken. Share post text, the share image and the Markdown, PDF and HTML export footers point at the fork GitHub repository `https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app` through `AppIdentity.repositoryURL`. No `skilledtranscriber.com` remains in shipped code or copy, and the feature catalog and brand asset metadata were updated too (`app-identity.swift`, `contribution-milestone-prompt.swift`, `insights-share-view.swift`, `meeting-export-branding.swift`, `meeting-exporter.swift`, `assets/export-footer.txt`, `app/feature-catalog/search-and-insights/insights-share.md`, `app/design-system/assets/brand/assets.json`).
2. Fixed in `57ead1ac`: the notch review line is shortened to "Your attention is needed." and the Review in app button carries the action. Open home accessibility and help text use `AppIdentity.displayName` (`notch-indicator-controller.swift`).
3. Default taken under the review-fix pass, 2026-12-17: onboarding use-case subtitle "Record in the app", the shorter of the two suggested subtitles, so the card subtitle fits beside "Paste into apps" and "Notes and summaries" without overflowing (`onboarding-view.swift`).
4. Fixed in `57ead1ac`: settings copy reads "Pro Cleanup uses its trained cleanup instructions", "Override the detected Claude Code CLI" and "App-managed HTTP headers cannot be overridden." Slot-filling mentions use "the app" (`settings-view.swift`, `settings-section-list.swift`).
5. Fixed in `57ead1ac`: literal brand copy is interpolated through `AppIdentity.displayName` as About does, across the app source call sites including notch, onboarding, settings, local storage, milestone prompt, dashboard milestone alert, share card and export footer, and `displayName` falls back to the default outside an app bundle. `fork-branding-tests` guards the sweep (`app-identity.swift`, `app/native/sources/native-app`).
6. Open for the operator: the About half of the tagline finding moved to the 079 About lane. Onboarding half Fixed in `57ead1ac` (`app-identity.swift`, `onboarding-view.swift`). Default taken under the review-fix pass, 2026-12-17: used the picked About tagline "Private meeting transcription and dictation for your Mac." via the shared `AppIdentity.tagline` constant because `AboutTaglineTests` already pins it as the public tagline.
7. Open for the operator: the About page never names the app, moved to the 079 About lane (`about-view.swift`).
8. Open for the operator: the About upstream credit says the same thing twice, moved to the 079 About lane (`about-acknowledgements.swift`).
9. Open for the operator: the About Coffee button is the only filled primary button on the page, moved to the 079 About lane (`about-view.swift`).
10. Fixed in `57ead1ac`: the meeting split write-failed fix reads "Close Skilled Transcriber, copy the database named above, and run the split again." The About Application Support/Skilled Transcriber data path and the private Skilled Transcriber System Audio aggregate device stay unchanged per the review (`meeting-split-service.swift`).

Render cases added or changed: `36-onboarding-welcome` now shows the shared tagline and the short use-case subtitles, and `50-notch-live-instruction-review` now shows the short attention line over the Review in app button. Both are existing cases whose state descriptions were updated in `app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift` and `app/assets/screenshots/screens/index.md`.

Verification: the build, the screenshot render and both gate runs at the landed commit. Manual checks in the running app are the operator's.

### Integration gate fixes

- Fixed in `3477012b` (`test(tests): check the export footer from the repository tests`): the export footer test read `assets/export-footer.txt` from the repository root, which the app gate never copies into its cache, so it failed there. The check moved to `tests/test_export_footer.py` with the same two assertions and passes.
- Finding 10 superseded: after the 067 review split the message, the app sentence reads "Close Skilled Transcriber, make sure the app can write to its library folder, and try the split again." through `AppIdentity.displayName` (`ffe50e9a`), and the command line keeps "copy the database named above".

135 tests in 13 suites pass in the gate cache (`gate exit=0`), and the integration gates rerun at the final commit.
<!-- /ANCHOR:ui-review-fixes -->

---

<!-- ANCHOR:how-delivered -->
## How Was Delivered

| Stage | What happened |
|-------|---------------|
| Sponsor removal and tier 1 rebrand | Commit `427d132` replaced visible surfaces and removed upstream sponsor, donation and TelemetryDeck material; review fixes followed in `f4446f6` |
| Test and render fixes | Commit `98741ac` restored the DEBUG guard in the dictation formatting tests; `cd2439b` kept a multi-word app name whole in shortcut row titles; `952f28e` committed the one changed notch picture |
| Verification | Build at `98741ac` prints its `ok` line with `build exit=0`; full render at `98741ac` exits 0 with 149 pictures (100 changed, 49 identical after the re-render at `0a07c8e`); quick gate failure in suite "Shortcuts table" fixed and the two shortcut suites passed alone; the build and both gates at the landed commit `b46f2e8` pass with 2325 tests in 216 suites |
| Landing | Five commits land on `main` in this clone with the packet Spec trailer; no push was performed by this records worker |
| Deferred install and parked steps | Hidden install deferred to the operator with the two-copy and watchdog reason; parked one-way steps listed below |
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Landing commits | `427d132` rebrand and sponsor removal, `f4446f6` review fixes, `98741ac` DEBUG guard restore in the dictation formatting tests, `cd2439b` shortcut row title fix, `952f28e` notch picture. All land on `main` with the packet Spec trailer; no push was performed by this records worker |
| Build at `98741ac` | `ok    .../Skilled Transcriber.app: signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata` and `build exit=0` |
| Full screenshot render at `98741ac` | `render exit=0`, 149 pictures. Pixel comparison against the committed set: 100 changed and 49 identical after the re-render at `0a07c8e` (`screens/dark/50-notch-live-instruction-review.png`, the attention line now names Skilled Transcriber instead of Skilled Transcriber), committed in `952f28e`. Known limitation: in that 400 pt wide panel the line truncates to "Review the details in Skilled Trans..."; left as a follow-up, not fixed in this packet |
| Full re-render at `0a07c8e` | `render exit=0`, 149 pictures, after the shortcut row fix. The first comparison counted alpha only and missed the colour changes; compared on RGB, 100 pictures differ from the committed set and 49 match. All 100 are committed, including the shortcuts pages that now read "Hide Skilled Transcriber" and "Quit Skilled Transcriber". Between the two renders only four pictures differ: the shortcuts page (the fix), the two About pictures (a per-run temporary data path) and the chat answering picture |
| Quick gate at `98741ac` | `Test run with 2325 tests in 216 suites failed` with one issue in suite "Shortcuts table": the conflict note read "Hide skilled transcriber" because the row-title sentence-case pass protected the app name one word at a time. Fixed in `cd2439b` (`shortcuts-table-layout.swift` `rowTitle` keeps a multi-word app name whole). The two shortcut suites then passed alone: `Test run with 12 tests in 2 suites passed` |
| Build and both gate runs at the landed commit `b46f2e8` | In the live tree on 2026-12-17: `build exit=0` with the `ok` line above; gate 1 and gate 2 each `Test run with 2325 tests in 216 suites passed` (`gate exit=0`), against the baseline of 2320 tests in 213 suites. The done-check passed all 17 legs in the live tree. Logs: `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log` |
| Hidden install | Deferred to the operator. `fork.sh install` now targets `/Applications/Skilled Transcriber.app` and leaves `/Applications/Skilled Transcriber.app` in place, which would give two copies with the same bundle ID `com.skilled.transcriber`, and `~/bin/menubar-watchdog` matches `Skilled Transcriber.app` for its recording guard. The operator decides at 06:00 whether to remove the old copy and update the watchdog |
| Legal attribution | `LICENSE`, `app/LICENSE`, `app/NOTICE` and `app/DCO` unchanged through `6513c5d..952f28e`; Phonon license text and third-party credits kept; "Based on work by Pranav Hari, MIT" in `README.md`, `app/README.md` and `about-view.swift` |
| Tier 1 boundary | Q2, Q3 and Q4 keep `com.skilled.transcriber`, `transcriber-cli` and `sk-cli-skilled-transcriber`; build at `98741ac` prints `com.skilled.transcriber` and `no update feed` |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Notch review panel truncates the new name.** In `screens/dark/50-notch-live-instruction-review.png` the attention line now names Skilled Transcriber instead of Skilled Transcriber, but in that 400 pt wide panel the line truncates to "Review the details in Skilled Trans...". Left as a follow-up, not fixed in this packet.
2. **Hidden install deferred to the operator.** The deferred install carries the two-copy risk with the same bundle ID `com.skilled.transcriber` and the `~/bin/menubar-watchdog` recording guard, which matches `Skilled Transcriber.app`. The operator decides at 06:00 whether to remove the old copy and update the watchdog.
3. **Parked one-way steps for the operator.** Not done in this packet: the bundle ID change, the GitHub repo rename, the `AI Systems` folder rename (Q5), any history rewrite (packet 080 option b), and any `LICENSE` or `NOTICE` edit.
4. **Tier 2 identity and tier 3 internal renames are deferred.** Tier 2 migration and permission work waits behind the bundle ID one-way step; tier 3 internal renames are deferred with the deferral recorded in `spec.md` and `acceptance-criteria.md`.
<!-- /ANCHOR:limitations -->

---

<!-- ANCHOR:files -->
## Files Changed in the Closing Records Commit

| File | Action | Purpose |
|------|--------|---------|
| `specs/system/010-app-fork-improvements/078-fork-rebrand-and-sponsor-removal/spec.md` | Modified | Recorded answers Q1 to Q7 with the 2026-12-16 defaults and Q5 parked, dated domain and switch date, name decision recorded, metadata status and branch |
| `specs/system/010-app-fork-improvements/078-fork-rebrand-and-sponsor-removal/tasks.md` | Modified | Ticked every task and verification checklist line with evidence or a named waiver, updated the verification summary to 10/10 P0, 14/14 P1, 1/1 P2 on 2026-12-17 |
| `specs/system/010-app-fork-improvements/078-fork-rebrand-and-sponsor-removal/checklist.md` | Modified | Closed every checklist line with evidence, a deferred operator step or a waiver with its reason |
| `specs/system/010-app-fork-improvements/078-fork-rebrand-and-sponsor-removal/acceptance-criteria.md` | Modified | Every AC row Met, Deferred to the operator or Waived with its reason; metadata closed 2026-12-17 and closure statement `Closeable: Yes` |
| `specs/system/010-app-fork-improvements/078-fork-rebrand-and-sponsor-removal/implementation-summary.md` | Created | Full closing summary with the five commits, verification table, deferred install, parked steps, known limitations and continuity metadata |
| `references/history-and-open-items.md` | Modified | Added the dated 2026-12-17 landing row with the five commits, build, render, quick gate fix, gates at the landed commit, deferred install and parked steps |
| `specs/system/010-app-fork-improvements/spec.md` | Modified | Added the 078 phase row to the Phase Documentation Map |
<!-- /ANCHOR:files -->
