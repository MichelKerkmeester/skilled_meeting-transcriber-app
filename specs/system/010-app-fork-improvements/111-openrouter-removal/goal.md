---
title: "Goal: Phase 111: openrouter-removal"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "openrouter removal goal"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/111-openrouter-removal"
    last_updated_at: "2026-12-19T03:00:00Z"
    last_updated_by: "b111-session"
    recent_action: "Removed OpenRouter from the app, CLI, tests and docs and recorded the packet"
    next_safe_action: "Operator reviews b111, installs when idle and ticks the manual row"
    blockers:
      - "Manual row needs the installed app when nothing is recording"
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "b111-2026-12-19"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions: []
---
# Goal: Phase 111: openrouter-removal

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Remove OpenRouter from the app, the CLI and the docs, keep the generic custom OpenAI-compatible endpoint and its headers working, migrate old OpenRouter config and stored selections to a supported default without losing unrelated settings, delete a stored OpenRouter credential on load, update tests, catalog, playbook and renders, and close the packet with two gates and strict validation.

### Decisions

| ID | Decision |
|----|----------|
| D1 | OpenRouter is removed from every source, CLI, setting, onboarding, status bar, analytics and doc surface |
| D2 | The generic Custom LLM OpenAI-compatible and Anthropic-format endpoint stays, with custom headers and API key command support |
| D3 | Old config and stored selections resolve OpenRouter to the supported default, keep unrelated settings and strip removed keys on load |
| D4 | Stored OpenRouter vault credential and legacy auth file are deleted on load, retrying after a delete failure |
| D5 | No new migration notice is added because the app has no config-migration notice pattern |
| D6 | OpenRouter-only suites are deleted, mixed suites use supported providers and hosted dictation policy coverage is ported to OpenAI in a registered suite |
| D7 | Catalog and playbook OpenRouter entries are removed, later MUE ids close up, anchors are re-pointed, and the changed Provider menu render is re-taken |
| D8 | Work stays local on branch `b111` with no push and no install, manual checks deferred to the operator |
<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] OpenRouter code, settings, UI, CLI, analytics and docs are removed while the generic Custom LLM path stays
- [x] Old OpenRouter config and stored selections fall back to supported defaults and a stored credential is deleted on load
- [x] OpenRouter-only suites are deleted, mixed suites are adapted and `HostedDictationPolicyTests` is registered and passing
- [x] Catalog, playbook, convention and README-image checkers pass, and the Provider menu render is re-taken with `check_set.py` PASS
- [x] Fork build prints its ok line and both gates pass with equal counts of 3194 tests in 294 suites
- [x] `validate.sh --strict` prints `RESULT: PASSED` and the manual row stays with the operator
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

| Item | State | Evidence |
|------|-------|----------|
| Goal authored | Done | This packet's `spec.md`, `plan.md`, `tasks.md`, `acceptance-criteria.md` |
| Work | Done | Commits `f12ec960` and `209853b1`, evidence in `implementation-summary.md` |
| Operator row | Open | Manual checks in the running app stay with the operator after an install |
<!-- /ANCHOR:log -->
