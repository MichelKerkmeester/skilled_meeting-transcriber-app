---
title: "Checklist: sk-code-alignment"
description: "The working checklist for the two tracks: what must be true before the Swift surface is shippable, and before this repo's code is called aligned."
trigger_phrases:
  - "sk code alignment checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: sk-code-alignment

One line per thing that had to be true. A line is only ticked when the command or the read beside it ran and its output was read. The packet was closed on 2026-12-18 in the s075 lane. Track A lives in the Skilled scratch clone on branch `s075` at `91c0c177a6a14e357b2661f9b056c6a140d80692`, and Track B lives in this clone on branch `s075`. Operator-only steps stay open at the end.

## What sk-code-skilled supports today

- [x] The six supported languages are listed with their reference sets, checklists and playbook ids. Evidence: `spec.md` section 3.1, re-read against the Skilled checkout.
- [x] The eight parts of a language surface are named, each with its file in the Skilled repo. Evidence: `spec.md` section 3.2 and `scratch/shape.txt`, which names all 8 parts and 28 bullet rows of paths.
- [x] The shared rules are quoted with `file:line`: header, dividers, naming, comment floor, ephemeral pointers, tiers. Evidence: `spec.md` section 3.3.
- [x] The guards that would fail on a half-wired language are named with their entry point. Evidence: `spec.md` section 3.2 names `verify-router-sync.cjs` and `verify-doc-claims.cjs` and the `run-all-drift-guards.sh` entry point, confirmed by `records/guards.log`.

## The gap list

- [x] Every stack in this repository has a count and a support verdict. Evidence: `spec.md` section 4.1.
- [x] Swift's absence is proven, not asserted: the exclusion line, the missing folder, the missing marker. Evidence: `spec.md` section 4.1 and the Skilled commit `91c0c177a6a14e357b2661f9b056c6a140d80692` which adds `references/swift/`, `SWIFT` routing and the `.swift` marker.
- [x] The Swift surface's eight parts each carry a content note anchored to a repo example. Evidence: `spec.md` section 4.2 and the finished files in `scratch/shape.txt`.
- [x] The checker's five rules are mapped to the sk-code rule each one implements, with `file:line`. Evidence: `spec.md` section 4.2 table and the shared `verify_swift_conventions.py`.
- [x] What the checker does not cover is listed as manual, not left implied. Evidence: `spec.md` section 4.2 last paragraph and `records/python-shell.md`.

## Track A

- [x] The Skilled packet path is proposed and matches that repo's own convention. Evidence: `specs/sk-code/code-surfaces/008-sk-code-swift` in the s075 Skilled clone, validator `RESULT: PASSED`.
- [x] The blast radius is stated: every session and every repo that loads sk-code. Evidence: `spec.md` section 5.1.
- [x] The deliverables include validators, playbook, changelog and a version bump. Evidence: `scratch/shape.txt`, `changelog/v2.3.2.0.md`, versions `2.3.2.0`, `1.0.13.0`, `1.0.6.0` and `1.2.6.0`.
- [x] The `.swift` detection marker is flagged as the one entry that changes behaviour everywhere. Evidence: `spec.md` section 5.1, `mode-registry.json` file markers and `scratch/shape.txt` part 5.
- [x] The one lint tool recommendation has a reason, not a preference. Evidence: `scratch/decisions.md` Q1 and Q6.

## Track B

- [x] Current violations are counted per rule, per folder, from a named command. Evidence: `records/baseline.tsv` produced from `convention_check.py app --verbose` and `convention_check.py scripts --verbose`.
- [x] The fix order is by size and risk, smallest and safest first. Evidence: `spec.md` section 5.2 and `plan.md` section 4.
- [x] Upstream-derived code is treated as our own code and follows the rules. Legal notices stay untouched, and any exclusion names a third-party licence or provenance reason, never an upstream merge. Evidence: `records/vendored.md` and the operator decision "Mixed" in `../076-retire-upstream-repin/spec.md:326` keeping the five exclusions.
- [x] The ratchet is described as falling to zero and then hard-failing. Evidence: `059-ui-ux-improvement-loop/scripts/node-check.sh` per-rule ceilings and `records/ratchet-proof.txt`.
- [x] The dependency on `061-component-library`, `074-flatten-app-layout` and `078`'s app folder rename (Skilled Transcriber and `app/`) is stated where the baseline is captured. Evidence: `scratch/order.txt` records that 074 and 078 tier 1 landed, 061 is Draft with no landing commit, and the settled paths are under `app/`.

## Order and owners

- [x] Track A precedes Track B in the plan and in the task numbering. Evidence: `plan.md` section 4 and `tasks.md` phases 1 to 6.
- [x] Every phase names DeepSeek as owner and no phase needs a visual owner. Evidence: `plan.md` section 4.
- [x] The first tasks are concrete enough to run without re-reading the spec. Evidence: `tasks.md` T001 to T004 and T050 to T057.

## Evidence and records

- [x] Every count in `spec.md` was measured on 2026-12-14 and its command is written beside it. Evidence: `spec.md` section 3.4 and 4.1, with the later tree counted in `records/baseline.tsv`.
- [x] The packet validates with `RESULT: PASSED`. Evidence: `records/validate.log`.
- [x] No file outside this packet's folder changed, and nothing was staged or committed. Evidence: the planning phase of 2026-12-14. Superseded by the s075 lane brief, whose Track B list is `scripts/`, `059-ui-ux-improvement-loop/scripts/node-check.sh`, `references/code-conventions.md`, `references/README.md` and `app/fork/README.md`, and whose Track A lives in the Skilled scratch clone.
- [x] No em dash appears in any file of this packet. Evidence: checked on the final packet files on 2026-12-18.

## Operator items left open

- [ ] Confirm the Q1 to Q6 defaults recorded in `scratch/decisions.md` in writing.
- [ ] Push the Skilled scratch-clone commit `91c0c177a6a14e357b2661f9b056c6a140d80692` and land `008-sk-code-swift` in the shared checkout.
- [ ] Add the Swift convention checker as the S1 check in the private local-skilled-alignment surface map, which is absent from the scratch clone.
- [ ] Confirm or amend the hub release version and generated artifacts for the hub routing entries, which stay at 3.12.13.0 in this lane.
