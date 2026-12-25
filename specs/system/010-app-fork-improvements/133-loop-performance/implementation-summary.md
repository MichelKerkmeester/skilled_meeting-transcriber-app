---
title: "Implementation Summary"
description: "Seven rounds are done and seventeen repairs are kept. From round 6 on the loop measures frame times of a real drag, and resizing the window comes first."
trigger_phrases:
  - "loop performance implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/133-loop-performance"
    last_updated_at: "2026-12-25T13:00:00Z"
    last_updated_by: "loop-lead"
    recent_action: "Closed rounds 6 and 7 with the notes editor and the page slot kept"
    next_safe_action: "Repair the list at a wide window and the sidebar during a drag"
    packet_purpose: "Purpose: Find, build, measure and keep speed and memory repairs until two rounds in a row gain less than the bar, and write down what was kept and what was dropped."
    blockers: []
    key_files:
      - "spec.md"
      - "plan.md"
      - "tasks.md"
    session_dedup:
      fingerprint: "sha256:b92fa7ac9f810653f1807b3b2d266d62ff76a1271f1c87f239ac5741a4d832b4"
      session_id: "scaffold-133-loop-performance"
      parent_session_id: null
    completion_pct: 75
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 1 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 133-loop-performance |
| **Completed** | Not completed. Five rounds are done and twelve repairs are kept. The loop ends after round 10 at the latest |
| **Level** | 1 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

Seven rounds are done. Every number is a median, of five runs up to round 4 and of three from round 5 on, in million processor instructions. A frame is one step of a real drag on the optimised build.

| Round | Repair | Before | After |
|-------|--------|--------|-------|
| 1 | The sidebar and the folded chat are left alone while the window changes its width (`dashboard-root-view.swift`, `meeting-chat-view.swift`) | 123 to 371 for one step, by page | 69 to 299 |
| 1 | The speech check at the end of a meeting reads the recording in windows of thirty seconds (`meeting-session.swift`, `system-repair-range-reader.swift`) | 230 MB held for each hour | 2 MB |
| 1 | The custom words prepare each word once (`custom-word-matcher.swift`) | 11.0 s for 5,000 words and 200 entries, debug build | 3.9 s |
| 2 | The header, the foot and the page each read their own values, not the window root (`dashboard-root-view.swift`) | 1,115 to open a folder | 988 |
| 2 | An arrow key draws the rows that change and builds no closed panel (`meetings-row-shell.swift`, `meetings-view.swift`) | 264 for a key | 223 |
| 3 | A click reads the library again only when something was written (`library-read-cache.swift`, `controller.swift`, `main-thread-reads.swift`) | 35 for a refresh without a change | 7 |
| 4 | The Insights cards stand still while the window changes its size (`insights-view.swift`) | 172 for one step | 119 |
| 4 | The open settings section stands still too (`settings-view.swift`) | 182 | 157 |
| 4 | The Models list and its details stand still too, and the columns are measured once (`models-view.swift`, `models-list-layout.swift`) | 299 | 214 |
| 5 | The parts of the meeting page stand still while the window changes its size (`meeting-detail-view.swift`, `meeting-page-shells.swift`) | 303 for one step | 215 |
| 5 | A new sentence of a live meeting reads only the new lines, not the whole transcript (`live-transcript-view.swift`, `transcript-turns.swift`) | 580 a sentence at 160,000 characters, debug build | under 1 |
| 5 | The parts of the Meetings page stand still on a resize and on an arrow key (`meetings-view.swift`, `meetings-page-shells.swift`, `meetings-list-layout.swift`) | 198 for one step, 223 for a key, 972 to open a folder | 156, 179 and 871 |
| 6 | A new width moves the ticks and chips of a note and styles its text again only when a style changes (`notes-block-editor.swift`, `notes-block-decorations.swift`) | 1,062 for a frame of a note of 16 sections, 83 ms | 757 |
| 6 | Opening a meeting reads through the connection the app keeps (`dictation-store.swift`, `speaker-identity-store.swift`) | 5 connections, 695 to open a meeting | none, 662 |
| 6 | The wave, the notch and the transcript panel draw nothing while they are covered (`recording-bar.swift`, `notch-indicator-controller.swift`, `floating-meeting-transcript-panel.swift`) | 60 drawings in two seconds | none |
| 7 | The open meeting page is not made again for each width, and its parts get the width in the same pass (`meeting-page-shells.swift`, `meetings-view.swift`) | 192 for a frame of a short meeting, 23 ms | 161, 16 ms |
| 7 | One layout places every tick, chip and rule of a note (`notes-block-decorations.swift`) | 757 for a frame of a note of 16 sections | 620, 46 ms |

### Phase 133: loop-performance

One agent leads the loop. Workers research narrow questions, each finding gets a second look, and a round builds at most three repairs whose files do not overlap. Each repair carries a test that fails without it, then a review, the suites and a measure of ten pages with five runs each. A repair that does not move its number is taken out again.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| `spec.md`, `plan.md`, `tasks.md` | Created | Scope, method and tasks of the loop |
| `implementation-summary.md` | Created | This summary |
| `description.json`, `graph-metadata.json` | Created | The metadata of this packet |
| `../spec.md`, `../graph-metadata.json` | Not touched | The main session adds the row and the link |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

A worker wrote this packet at the start of round 1. The lead agent owns the loop from here. It weighs the findings, takes the second look, joins the repairs and measures.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| The bar is 5 percent instructions, 10 percent time on a page and 10 percent memory | The brief of the loop sets it |
| At most three repairs a round, whose files do not overlap | One worker per repair and no two repairs in one file |
| A repair that does not move its number is taken out again | A kept repair must earn its place |
| No change the person can see, no push, no install | The limits of the brief win over everything else |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Base measure of ten pages | Done, five runs each, and again after each round |
| Repairs built and kept | Seventeen, each with a test or counter of its own and a review |
| Suites of round 3 | 23 batches, 0 issues |
| Taken out in round 3 | The Settings and Models width repairs moved 0 percent. The action bar repair was stopped before the join, because its forms would draw over each other |
| `validate.sh --strict` on this packet | `RESULT: PASSED` |
| Suites of round 4 | 28 batches, 0 issues |
| Suites of the first two repairs of round 5 | 21 batches, 0 issues |
| Found by the review of the lists | A meeting that ended its processing inside the same minute kept its old state in the list and the preview. Repaired before the join, with a test. The meeting page of the same round had a smaller gap of this kind and got the same repair |
| Closed by a trial in round 5 | The folder drag preference stood at up to 39 percent of a click in the profile. Without it nothing moved, so nothing was built |
| Dropped in round 5 | A limit on the waiting speech checks. The review found that it could stop the live words |
| Known before round 5, not caused by it | An open meeting page stands 8 points off a fresh one after a zoom step. The page before the repair does the same |
| Measure repaired in round 4 | The Models number was General settings until then, and Insights was sometimes measured while it loaded |
| Suites of rounds 6 and 7 | 50 and 21 batches. What is left are issues of the main line itself, named to the lead |
| Dropped in round 6 | The rows that leave the pointer to their plate. Opening a folder went from 871 to 900 and scrolling stayed at 187 |
| Measure repaired in round 6 | The loop now drags the window by hand like steps over notes of a real length, also at 3,800 by 2,050 points, and writes the frame times and the longest frames |
| Known, not caused by the loop | The header of a meeting page now and then stands 3 points lower or higher than on a fresh page. It came up before these rounds too |
| Main measure of round 3 | Going to Meetings 1,073 to 1,045, back to the list 1,110 to 1,080. All other steps within 2 percent |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **The worker engine changed.** Vibe is at its weekly limit until 30 December 2026. DeepSeek takes the jobs until then, which the operator allowed.
2. **A shell needs its list kept true.** The four pages compare a list of values they draw from. A new value of the page has to join that list, or its change shows late. Tests compare each page with a fresh one.
3. **The start of the app is not measured.** No launch line was found in the system log of this Mac, so the gain of a change there is not known.
<!-- /ANCHOR:limitations -->

---
