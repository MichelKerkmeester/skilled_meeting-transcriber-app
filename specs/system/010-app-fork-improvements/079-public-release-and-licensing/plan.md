---
title: "Implementation Plan: Phase 79: public-release-and-licensing"
description: "How the public release and licensing plan is executed: verify visibility and inventory, set the license layout and THIRD-PARTY-NOTICES, add SPDX headers, build the About acknowledgements, scan history for privacy, order optional rewrites, and release after 078 with owner DeepSeek."
trigger_phrases:
  - "public release and licensing plan"
  - "phase 79 plan"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 79: public-release-and-licensing

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Markdown specs, Swift/SwiftUI app, shell scripts, Python checkers, GitHub Actions, gitleaks, git |
| **Files** | This packet's documents plus the overnight implementation files under `app/`, `scripts/` and `.github/workflows/`, plus the 2026-12-17 operator-approved root `LICENSE`, root `THIRD-PARTY-NOTICES`, `app/NOTICE`, SPDX headers and `convention_check.py` changes; the lawyer review L1-L12 and T062 stay parked in `spec.md` section 15 |
| **Related scan** | `080-public-history-privacy-scan` owns the full-history scan report and the decision phase 4 consumes |
| **Testing** | `validate.sh --strict`, a new license/notice check script, `convention_check.py`, the app gate, `verify_update_flow.sh`, gitleaks and the blocklist scan; `logic_diff.py` was retired by `076` |
| **Owner** | DeepSeek for every phase; visual review (Opus medium) only for the About screen render in phase 3 |
| **Mode** | Implemented within the overnight directive; licence layout and SPDX pass applied 2026-12-17 at the operator's request; lawyer review L1-L12 and T062 stay parked in `spec.md` section 15 |

### Overview

The repository is already public (`PUBLIC`, created 2026-12-02) and its root license is MIT, Copyright (c) 2026 Michel Kerkmeester. The upstream project is MIT, Copyright (c) 2026 Pranav Hari; the Apache-2.0 obligations come from vendored third-party code (FluidAudio Qwen3 ASR, AI Elements Swift, the Hugging Face Gemma audio port). The plan therefore corrects the premise, builds one authoritative inventory and notice file, adds per-file SPDX identifiers, shows the upstream and third-party credits in About, scans the public history for private data, and only then performs the optional rewrites whose value is product plus ownership, followed by a release with our own identity after `078`. This plan is engineering planning, not legal advice; a lawyer confirms the list in `spec.md` section 13 before distribution.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- [ ] Visibility, remote and name confirmed with `gh repo view` and recorded in this packet
- [ ] The 3,007 tracked files, 189 commits and 1,771 blamed text files baseline recorded (the 2026-12-14 baseline was 2,880 files and 153 commits)
- [ ] Every UNKNOWN license row in `spec.md` section 4 has been read from the pinned checkout or model card
- [ ] Operator answers Q1 to Q8 and names the lawyer review timing
- [ ] Phase order agreed with `074`, `076` and `078` so paths are edited once

### Definition of Done

- [ ] All seven packet documents validate with `validate.sh <folder> --strict` printing `RESULT: PASSED`
- [ ] The overnight commits change app sources, tests, catalog, playbook, changelog, scripts and CI; on 2026-12-17 at the operator's request root `LICENSE`, root `THIRD-PARTY-NOTICES`, `app/NOTICE`, the SPDX headers and `convention_check.py` were updated as recorded in `spec.md` section 15 while `app/LICENSE`, third-party license files and `DCO` stay unchanged and L1-L12 and T062 stay parked
- [ ] The inventory, originality table with class counts, rewrite ranking, release checklist and phased plan are complete and internally consistent
- [ ] Every row of `acceptance-criteria.md` is `Met`, `Waived` or `Superseded` before this packet closes
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Planned License Layout

```text
repo root
  LICENSE                         MIT (Michel Kerkmeester) + upstream MIT notice block (Pranav Hari)
  THIRD-PARTY-NOTICES             one list of every component, license, change statement and notice text
  CONTRIBUTING.md, CODE_OF_CONDUCT.md, SECURITY.md
  README.md                       credits the upstream project, links LICENSE and THIRD-PARTY-NOTICES
  app/  (flattened; the 2026-12-14 measurement used transcriber-app/)
    LICENSE                       upstream MIT file, unchanged
    NOTICE                        upstream notices; path lines and product labels only may follow 074/078
    native/.../qwen3-asr/  Apache-2.0 LICENSE-Apache-2.0 and SPDX Apache-2.0 headers
    ai-elements-swift/            Apache-2.0 LICENSE, NOTICE, licenses/ and SPDX headers
    native/.../gemma-audio-evaluation/  Apache-2.0 LICENSE and SPDX headers
    native/.../transcriber-llm/ MIT LICENSE from eastriver and SPDX MIT headers
    native/.../resources/licenses/ bundled package licenses and notices
    native/.../resources/fonts/ Inter OFL.txt
    native/.../resources/med-asr/ Google HAI-DEF terms and prohibited-use policy
```

### Policy Rules

- MIT attribution is satisfied by keeping the upstream copyright and permission notice with substantial portions. No rewrite is required for license compliance on MIT code.
- Apache-2.0 files keep their license and NOTICE, carry a change statement under 4(b), and are identified by SPDX `Apache-2.0`. Replacing one with a package dependency does not remove the dependency's Apache obligations.
- SPDX lines go after the `MODULE:` header as `fork/code-conventions.md:343-348` shows, preserve existing provenance comments byte-identical, and never contain packet ids, task ids or spec paths.
- Only fresh expression is solely ours. The originality classification guides where a rewrite has value; it is never used to strip an attribution.
- Release waits for `078` rebrand, `074` paths, phase 1 layout, phase 2 SPDX, phase 3 About, phase 4 privacy scan and the phase 5 release pipeline rewrite. The public state of the repository is treated as live from day one.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 0: Inventory and visibility check (logic owner, DeepSeek)

Confirm `gh repo view ... --json visibility` prints `PUBLIC` and record the current name (`meeting-transcription_agent-skill`), remote URL and created date. Enumerate `Package.resolved` (24 pins on 2026-12-17; 27 before `078` removed `TelemetryDeck`), every in-tree LICENSE/NOTICE/resource license, LocalVQE/ggml runtime libraries and model cards. Read each license text from the pinned checkout and fill every UNKNOWN row in `spec.md` section 4. Do not edit license files. Records: updated inventory notes in a later build packet, or this packet's context on approval.

First tasks: T001 visibility and baseline, T002 pin and model license read, T003 record the operator answers to Q1 to Q8.

### Phase 1: License layout and THIRD-PARTY-NOTICES (logic owner, DeepSeek)

After operator approval, and coordinated with `074` (folder paths, `transcriber-app/` to `app/`) and `078` (Skilled Transcriber name, sponsor and brand removal), edit `LICENSE` to append the upstream MIT notice block verbatim; keep `app/LICENSE` unchanged; keep every Apache LICENSE and NOTICE file where it lives; create root `THIRD-PARTY-NOTICES` with every component, version or commit, license, modification status, Apache 4(b) change statement, model attribution and full license/NOTICE text or pointer; add a check script that verifies required files and sync with the inventory and `Package.resolved`; update README credits and license links. Only path lines or product labels in NOTICE files follow `074`/`078`; terms and copyrights never change. Records: diff of each license/notice file, check script output.

First tasks: T010 draft THIRD-PARTY-NOTICES from section 4; T011 add upstream MIT notice block and check script; T012 update README credit and links.

### Phase 2: SPDX headers (logic owner, DeepSeek)

Define the home-to-SPDX mapping from section 4 and 5: MIT for root skill/scripts/references, fork tooling, our app code and upstream-derived MIT Swift files; Apache-2.0 for `qwen3-asr/*.swift`, `ai-elements-swift` sources, `gemma-audio-evaluation/*.swift`; ISC or MIT for icon artwork as origin dictates; keep eastriver notice with MIT in `transcriber-llm`. Apply as a comment-only pass after 074/078 settle paths. Place the SPDX line after the MODULE header or at the top where no header exists, keep old license and provenance comments byte-identical, and never add packet or task ids. Update `convention_check.py` and its tests to expect the SPDX line and allow existing vendored headers, then prove zero logic change with `logic_diff.py`. Records: `logic_diff.py` output `logic_changes=0`, `convention_check.py` violations 0, gate twice.

First tasks: T020 write the mapping and patch script in a scratch copy; T021 update convention checker; T022 run the logic diff and gate.

### Phase 3: About-screen acknowledgements (logic owner, DeepSeek; visual review Opus medium)

Build an acknowledgements source from `THIRD-PARTY-NOTICES`; update `about-view.swift` to show our MIT license with upstream MIT credit, the complete acknowledgements list, a way to read full notices (sheet, scroll or bundled text), our repository link, model terms entry points, and no upstream donate or GitHub links. Keep `078`'s rebrand changes consistent. Add or update the About test and screenshot render. Records: test output, About render, notice parity check with `THIRD-PARTY-NOTICES`.

First tasks: T030 add acknowledgements model and parity test; T031 update About view and render; T032 update about feature catalog and playbook rows.

### Phase 4: Privacy history scan (logic owner, DeepSeek; operator decides)

Packet `080-public-history-privacy-scan` owns the detailed read-only scan: gitleaks or trufflehog over all refs and the working tree; the name, meeting-title, email and company-domain blocklist from `transcriber-cli speakers people` and `transcriber-cli meetings list` in temporary files outside the repository; tracked files, `git log -p --all`, commit messages, screenshots and audio binaries; every hit triaged; and the operator decision among accept, rewrite or fresh repository (080 Q6). Rotate any live credential first. Record the sanitized report with counts and commit ids in 080. This plan's phase 4 consumes that report and decision.

First tasks: T040 follow 080's secret scan; T041 follow 080's blocklist scan; T042 record 080's decision.

### Phase 5: Optional rewrites, ordered (logic owner, DeepSeek; visual owner Opus medium for UI)

Execute only the ranked candidates in `spec.md` section 7 inside their tied packets: (1) fresh release pipeline scripts for our repo, signing, download URL, appcast and Sparkle key; (2) replace vendored FluidAudio Qwen3 ASR with the FluidAudio Swift package plus thin adapter only after streaming/model parity tests; (3) fresh first-party UI components only for screens already scheduled by the Raycast redesign, `061`, `064` to `071`; (4) chat and Markdown primitives if `061`/`070` scope allows, otherwise keep AI Elements Swift with notices; (5) the fresh About screen in phase 3. Record every stop decision where MIT attribution is already cheap. Records: per-candidate tests, gate and build, license inventory update.

First tasks: T050 release pipeline rewrite plan and patch; T051 FluidAudio dependency parity pilot; T052 choose whether the UI/chat rewrite is in scope or deferred with reason.

### Phase 6: Public release after 078 and 080's decision (logic owner, DeepSeek; operator for Apple account, keys and release approval)

Confirm `074`, `076`, `078`, 080's chosen option, phases 1 to 4 and the release pipeline are done. Replace upstream constants: sign identity, notary profile, bundle ID, CloudKit container, download URL, GitHub repo, Sparkle feed URL and a newly generated Sparkle EdDSA key; keep license/NOTICE files intact through the rebrand. Run CI (app tests, license check, gitleaks, link and catalog checkers). Build, sign, notarize, staple, verify `verify_update_flow.sh`, tag and publish with upstream credit and notice links. Records: CI logs, signed bundle and DMG verification, update flow proof, release notes, rollback steps.

First tasks: T060 replace upstream identity constants and Sparkle key; T061 run release verification and record evidence; T062 publish tagged release after operator go-ahead.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- Packet validation: `bash validate.sh <folder> --strict` prints `RESULT: PASSED`; after `repair-derived.cjs --folder <folder> --apply`, validate again.
- Boundary check: `git status --porcelain` shows the expected overnight implementation and review-fix changes plus the 2026-12-17 operator-approved root `LICENSE`, root `THIRD-PARTY-NOTICES`, `app/NOTICE`, SPDX headers and `convention_check.py`; `app/LICENSE`, third-party license files and `DCO` stay unchanged while L1-L12 and T062 stay parked in `spec.md` section 15.
- Phase 1 check script: asserts root LICENSE contains both MIT notices; every Apache LICENSE/NOTICE file exists; `THIRD-PARTY-NOTICES` covers every inventory row and every `Package.resolved` pin; bundled resource licenses exist and match source copies.
- Phase 2: `python3 app/fork/conversion/logic_diff.py` reports `logic_changes=0`; `convention_check.py` reports `violations=0`; header audit shows every tracked source has an SPDX line except explicitly listed non-code files.
- Phase 3: About view test pins the acknowledgements list against `THIRD-PARTY-NOTICES`; a screenshot render confirms the About layout; manual VoiceOver pass.
- Phase 4: follow `080-public-history-privacy-scan`; gitleaks exits clean or every finding is reviewed; blocklist scan reports zero hits or each hit is resolved; the report carries only counts, commit ids, categories and role placeholders, never real names.
- Phase 5 and 6: app gate twice, `scripts/fork.sh build` prints its `ok` line for UI/release changes; `verify_update_flow.sh` passes against the new feed; `codesign` and notarization checks pass; CI green.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- `078-fork-rebrand-and-sponsor-removal`: owns the Skilled Transcriber name, sponsor and brand removal and the `app/` folder rename with 074; license terms and credits stay through it.
- `074-flatten-app-layout`: moves `transcriber-app/native/*` and renames `transcriber-app/` to `app/`; path lines in NOTICE files and plans follow it; do license file path updates once.
- `080-public-history-privacy-scan`: owns the full-history scan report and decision; phase 4 consumes it and phase 6 waits for the chosen option.
- `076-retire-upstream-repin`: deletes fork merge tooling and the conversion GitHub workflow; no license conflict.
- `061-component-library`, `063`, `064` to `071`, Raycast redesign `040` to `059`: scope the UI and chat rewrite candidates.
- `Package.resolved` pins, the build cache, `scripts/build_localvqe.sh` and model cards: source of truth for dependency and model license texts.
- `gh` CLI and GitHub repository settings: visibility, repository name, security advisories, release URLs.
- Apple Developer account, Developer ID certificate, notary profile, Sparkle EdDSA key pair and payment or runner budget for CI: operator-owned inputs.
- `specs/system/privacy-scan.md`: blocklist method and report shape to reuse for phase 4.
- A qualified lawyer: confirms the section 13 list before phase 6.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

This packet writes only its seven documents in the new `079-public-release-and-licensing/` folder; deleting that folder restores the tree and no tracked file is touched. Later phases are separate commits: license layout text changes, SPDX header passes (`logic_diff.py` certifies zero logic change) and About/release changes can each be reverted in reverse order without touching models or user data. A git history rewrite or fresh repository (080's option under phase 4) is irreversible and its rollback, backup and approval steps live in `080-public-history-privacy-scan/spec.md` section 7; publishing or deleting a GitHub release also needs the operator's go-ahead. No secret is rotated or published by this plan without the operator's action.
<!-- /ANCHOR:rollback -->
