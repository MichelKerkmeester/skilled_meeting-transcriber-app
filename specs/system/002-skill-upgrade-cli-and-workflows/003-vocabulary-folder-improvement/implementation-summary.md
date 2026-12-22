---
title: "Implementation Summary"
description: "The Skilled Transcriber skill now finds vocabulary misses across meetings, exports a key-free dictionary, states that custom words do not reach meeting transcripts and reviews the folder tree against the filing rules."
trigger_phrases:
  - "vocabulary folder improvement implementation summary"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/002-skill-upgrade-cli-and-workflows/003-vocabulary-folder-improvement"
    last_updated_at: "2026-12-01T19:52:48Z"
    last_updated_by: "generate-context"
    recent_action: "Closed review round 3 on the router amendment"
    next_safe_action: "None, packet complete"
    packet_purpose: "Purpose: A session can find vocabulary misses across meetings, propose entries safely, and review the folder tree against the rules, with the real reach of custom words stated plainly."
    blockers: []
    key_files:
      - "ROUTER.md"
      - "SKILL.md"
      - "AGENTS.md"
    session_dedup:
      fingerprint: "sha256:633460724705152f958392f446475c0cde4e2b5547b4bf59abb5c1f677f7d886"
      session_id: "transcriber-skill-upgrade-2026-12-01"
      parent_session_id: null
    session_ref:
      runtime: "claude"
      sessionId: "daa8b8f3-72c8-49b4-a6bb-05f20bd2f267"
      workspace: "~/MEGA/Development/AI Systems/AI Systems/Skilled Transcriber Meetings"
      savedAt: "2026-12-01T19:52:48Z"
      locatorKind: "transcript_path"
      version: 1
    completion_pct: 100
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
| **Spec Folder** | 003-vocabulary-folder-improvement |
| **Completed** | 2026-12-01 |
| **Level** | 1 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

The vocabulary reference no longer claims that custom words fix meeting transcripts. They do not: meetings from 29 November to 1 December still hold a misheard form of the operator's name 28 times, and upstream issue #414 confirms the dictionary applies to dictation only. A new script finds those misses, and a folder review checks whether the tree still fits the filing rules.

### Phase 3: vocabulary-folder-improvement

`python3 -I scripts/vocabulary.py scan` reads the database read-only and counts each entry's misheard form per meeting. `export` writes a dictionary for `transcribe --dictionary` that holds only `word`, `replacement` and `matching_threshold`, so no key from `config.json` can travel with it. Ask to "review my vocabulary" or "review my folder structure" and the router opens the matching section. Both reviews propose. The operator approves a new entry and creates any folder in the app.

The release moved one patch step to 1.1.2.0, with the catalog, playbook, guides, history and leaf manifest updated to match.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| `scripts/vocabulary.py` | Created | Key-free dictionary export and mishearing scan |
| `references/templates-and-vocabulary.md` | Modified | Scope of custom words corrected, section 5 vocabulary review |
| `references/filing.md` | Modified | Section 4 structure review |
| `references/system-map.md`, `references/history-and-open-items.md` | Modified | Folder list, two timeline rows, open item 6 |
| `ROUTER.md`, `SKILL.md` | Modified | Keywords, references, version 1.1.2.0 |
| `feature-catalog/improvement/`, `manual-testing-playbook/improvement/` | Created | Four catalog entries and scenarios IMP-001 to IMP-004 |
| `feature-catalog/feature-catalog.md`, `manual-testing-playbook/manual-testing-playbook.md` | Modified | Root sections for the new entries |
| `changelog/v1.1.2.0.md` | Created | Release note |
| `README.md`, `USER-GUIDE.md`, `context/README.md` | Modified | Guides and version line |
| `leaf-manifest.json`, `leaf-aliases.json` | Modified | Regenerated on a scratch copy |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The phase copied every file it edits into `scratch/` first. Those copies now sit in `context/spec-scratch/` (git-ignored). The script was written in the style of `collect_meetings.py`, with the database opened in `mode=ro`, then run against the live library. The documents followed, and the leaf manifest was regenerated on a copy so the live folder stayed clean until the result checked out.

T009's Verify clause was amended during the phase. The clause as it stands in `tasks.md`, a count above 0 in both `README.md` and `USER-GUIDE.md`, is the one that passed.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| `export` writes three named fields rather than copying the vocabulary block | `config.json` holds API keys, and a whitelist cannot leak a field nobody named |
| `scan` skips matches equal to the replacement | Otherwise the right name itself would count as a miss of its own entry |
| `export` exits 2 when `custom_words` is missing | A Skilled Transcriber update that renames the key should stop the work with a named error |
| Reviews propose and never change entries or folders | Vocabulary values and folders stay the operator's, and the app owns folder creation |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| `vocabulary.py scan --from 2026-11-29 --to 2026-12-01` | The misheard name 28 times across five meetings. An earlier "25" was an addition slip, corrected everywhere |
| `vocabulary.py export` | Every entry has exactly `word`, `replacement` and `matching_threshold`, file mode 600, grep for api, key or token prints 0, exit 2 on a missing key |
| `validate_skill_package.py . --strict` on a copy | PASS, exit 0 |
| `ci-skill-root-metadata.cjs` on a copy | No drift |
| `validate_document.py` on every edited doc | 0 issues |
| `bash scripts/status.sh` | Exit 0, no `FAIL` line |
| Router on "review my folder structure" | Selects `references/filing.md` |
| DeepSeek review round 1 (`deepseek-flash` via `vibe`, redacted copy) | `export.json` exit_code 0, outcome finished, REQUESTED_CHANGES. Fixed here: `scan` exits 1 when `--from` is after `--to`, `export` refuses an `--output` inside Skilled Transcriber's folder, and the vocabulary review points at §4 rather than the template section |
| Script after the fixes | Reversed range: exit 1. `--output` at Skilled Transcriber's `config.json`: exit 1, and the file's modified time is unchanged. Export to a temp folder: exit 0, 34 entries, mode 600. The scan still reports 28 |
| Declined: casefolding the replacement check | Folding case would make a casing-only entry such as `Skilled Transcriber` to `Skilled Transcriber` count nothing. The comment in the script now says why the check stays case-sensitive |
| DeepSeek review round 2 | `export.json` exit_code 0, outcome finished, COMMENTED with no P0 or P1. All eight fixes and both declines verified. Three of five P2s fixed: `DB=` moved above the table that uses it, full CLI path in the IMP-001 and IMP-002 steps, "cli help" added to the router. A first attempt failed on a backend 502 and was rerun |
| Amendment: review fixes on the operator's request | Router: whole-word matching, prose and machine lists identical for all nine intents, missing references reported. `AGENTS.md`: the summary call named as the one outside-service exception, the new references and script in its load list, registry and file map. System map: `transcriber-cli` defined once as the full app path |
| Router regression over 86 prompts | 6 changed, all intended: "remove the duplicate meeting", "how do I set up the Skilled Transcriber client" and "reprofile my settings" no longer misroute. "what happened today" and "open items for me this week" now reach the recap reference. IMP-004 now loads `filing.md` alone, as its scenario expects |
| Router missing-file check | A renamed mapped reference returns `missing_resources` with `needs_disambiguation`, and the existing files load as before |
| DeepSeek review round 3 (router and contract amendment) | `export.json` exit_code 0, outcome finished, REQUESTED_CHANGES with 2 P1 and 10 P2. Fixed: "improvements" lost its route, `SKILL.md` stated the boundary without the summary-call exception, -ing forms, hyphen boundaries, curly apostrophes, double-counted overlapping keywords, a distinct `MISSING_RESOURCE` load level, read-only loads of `data-model.md` and the history file in `AGENTS.md`, the `transcriber-cli` replacement sentence, and "summaries of". Declined: filtering missing files before ranking, because a missing reference is meant to stop the route and be reported |
| Router regression after round 3 | 102 prompts against the previous fix: 11 changed, all better. IMP-004 again also loads `improving-meetings.md` after `filing.md`, as it did before this session |
| Correction | An earlier note here said `context/README.md` fails the strict document validator. It does not: every document validator passes it with 0 issues, and the file records no failure |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Custom words still miss meeting transcripts.** Until upstream issue #414 is fixed, the dictionary helps only through a reading copy made with `transcribe --dictionary`. Past meetings keep their mishearings.
2. **Router keywords still decide routing.** Whole-word matching ended the substring traps, but a request phrased in words no intent lists still returns `UNKNOWN_FALLBACK`, which asks the operator to name the meetings. Add the phrase to both keyword lists when that happens.
<!-- /ANCHOR:limitations -->

---
