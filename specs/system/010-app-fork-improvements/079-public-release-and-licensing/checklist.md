---
title: "Checklist: public-release-and-licensing"
description: "The working checklist for the public release and licensing plan: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "public release and licensing checklist"
importance_tier: "important"
contextType: "general"
---

# Checklist: public-release-and-licensing

One line per thing that had to be true. A line is only ticked when the command or check beside it ran and its output was read. This packet records the overnight implementation pass and the 2026-12-17 licence layout and SPDX pass applied at the operator's request, while the lawyer review L1-L12 and T062 stay parked in spec section 15, so unverified lines stay open.

## Premise and evidence

- [ ] The request is quoted verbatim and the premise correction states upstream is MIT with `app/LICENSE:1-3` (measured today as `transcriber-app/LICENSE:1-3`).
- [ ] The vendored Apache-2.0 components are named with paths: FluidAudio Qwen3 ASR, AI Elements Swift and the Gemma audio port.
- [ ] The repository visibility is recorded as PUBLIC from `gh repo view` with its created date and current name.
- [ ] The root LICENSE is recorded as MIT, Copyright (c) 2026 Michel Kerkmeester.
- [ ] The packet states it is engineering planning, not legal advice.

## Inventory and notices

- [ ] Every in-tree component has path, license, obligations and modification status in the inventory.
- [ ] Every `Package.resolved` pin is listed or carried by a named phase 0 task.
- [ ] Model weights, fonts and assets have their own rows and are not presented as MIT.
- [ ] The planned layout keeps our MIT root LICENSE with the upstream MIT notice, package-local Apache LICENSE and NOTICE files, and one top-level `THIRD-PARTY-NOTICES`.
- [ ] The SPDX plan names the identifier per file class, keeps existing provenance comments byte-identical and forbids packet ids in comments.

## Originality

- [ ] The derivative-work explanation says plainly that rewording or tweaking derived code does not remove the author's copyright.
- [ ] The blame table records the import command and the `fad49d6` baseline with line counts per area.
- [ ] Nineteen areas are classified and the class counts are stated: 3 MOSTLY OURS, 8 MIXED, 8 MOSTLY UPSTREAM.
- [ ] The caveat about the 16 early patches baked into the import is recorded.

## Rewrite candidates

- [ ] Five candidates are ranked by value over effort and tied to planned packets.
- [ ] The not-worth-it list names MIT code where attribution is cheap.

## Release checklist

- [ ] Privacy covers gitleaks, blocklist, full history, binary assets and a history-rewrite decision, with packet `080-public-history-privacy-scan` named as the full-history scan and decision owner.
- [ ] Trademarks cover the name, logo, brand assets, upstream screenshots, website pages and sponsor links.
- [ ] README credit, CONTRIBUTING, code of conduct and SECURITY.md are planned.
- [ ] Signing identity, notary profile, Sparkle key, feed URL, download URL and bundle identity are named with file:line.
- [ ] About screen shows the app license, upstream credit and all acknowledgements.
- [ ] About screen groups the acknowledgements under its group headings, leaves out the two rows the Licenses card shows, draws Swift packages on one line, names the app in its title, shares `AppTagline.text` with onboarding and states the upstream credit once (commit `44ae18e9`).
- [ ] The notices sheet uses sentence-case titles and `rem()` sizes, opens at the top from View notices and at the model terms from View terms, combines each acknowledgement row into one VoiceOver stop and loads bundled license texts once (commit `44ae18e9`).
- [ ] Render cases 23b, 23c and 23d are added, `23-about-full` uses height 3960, and `36-onboarding-welcome` is left for re-render in the orchestrator's full screenshot set (commit `44ae18e9`).
- [ ] Manual checks in the running app stay open for the operator: Escape closes the notices sheet, VoiceOver reads each acknowledgement row as one stop, and the Licenses card values wrap right-aligned at narrow width.
- [ ] CI plan covers tests, license check, secret scan and link/catalog checks after `076`.

## Phased plan and questions

- [ ] Phases 0 to 6 have owner DeepSeek and concrete first tasks.
- [ ] Q1 to Q8 include vendored FluidAudio versus dependency and the history rewrite decision.
- [ ] The lawyer confirmation list is present.

## Records and boundary

- [ ] `validate.sh <folder> --strict` printed `RESULT: PASSED`.
- [x] The overnight implementation and review-fix changes are recorded; on 2026-12-17 at the operator's request root `LICENSE` gained the upstream MIT block, root `THIRD-PARTY-NOTICES` was completed, `app/NOTICE` got only its path and product-label edits, and all 1,059 tracked source files gained one SPDX line with the `spdx-missing` rule in `convention_check.py` (commits `b074d23`, `0ccf614`, `e6d14270`); `app/LICENSE` and third-party license files stay unchanged while the lawyer review L1-L12 and T062 stay parked in spec section 15.
- [ ] No prohibited path was read and no em dash appears in the packet or the reply.
- [ ] No packet id or task id was placed in a code comment.
