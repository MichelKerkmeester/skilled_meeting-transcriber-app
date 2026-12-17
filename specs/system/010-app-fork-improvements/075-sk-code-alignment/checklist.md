---
title: "Checklist: sk-code-alignment"
description: "The working checklist for the two tracks: what must be true before the Swift surface is shippable, and before this repo's code is called aligned."
trigger_phrases:
  - "sk code alignment checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: sk-code-alignment

One line per thing that had to be true. A line is only ticked when the command or the read beside it
ran and its output was read. This packet is planning and scaffold only, so every line is open.

## What sk-code-skilled supports today

- [ ] The six supported languages are listed with their reference sets, checklists and playbook ids.
- [ ] The eight parts of a language surface are named, each with its file in the Skilled repo.
- [ ] The shared rules are quoted with `file:line`: header, dividers, naming, comment floor, ephemeral pointers, tiers.
- [ ] The guards that would fail on a half-wired language are named with their entry point.

## The gap list

- [ ] Every stack in this repository has a count and a support verdict.
- [ ] Swift's absence is proven, not asserted: the exclusion line, the missing folder, the missing marker.
- [ ] The Swift surface's eight parts each carry a content note anchored to a repo example.
- [ ] The checker's five rules are mapped to the sk-code rule each one implements, with `file:line`.
- [ ] What the checker does not cover is listed as manual, not left implied.

## Track A

- [ ] The Skilled packet path is proposed and matches that repo's own convention.
- [ ] The blast radius is stated: every session and every repo that loads sk-code.
- [ ] The deliverables include validators, playbook, changelog and a version bump.
- [ ] The `.swift` detection marker is flagged as the one entry that changes behaviour everywhere.
- [ ] The one lint tool recommendation has a reason, not a preference.

## Track B

- [ ] Current violations are counted per rule, per folder, from a named command.
- [ ] The fix order is by size and risk, smallest and safest first.
- [ ] Upstream-derived code is treated as our own code and follows the rules; legal notices (`LICENSE`, `NOTICE`, `DCO`, attribution) stay untouched, and any exclusion names a third-party licence or provenance reason, never an upstream merge.
- [ ] The ratchet is described as falling to zero and then hard-failing.
- [ ] The dependency on `061-component-library`, `074-flatten-app-layout` and `078`'s app folder rename (Skilled Transcriber and `app/`) is stated where the baseline is captured, not only in prose.

## Order and owners

- [ ] Track A precedes Track B in the plan and in the task numbering.
- [ ] Every phase names DeepSeek as owner and no phase needs a visual owner.
- [ ] The first tasks are concrete enough to run without re-reading the spec.

## Evidence and records

- [ ] Every count in `spec.md` was measured on 2026-12-14 and its command is written beside it.
- [ ] The packet validates with `RESULT: PASSED`.
- [ ] No file outside this packet's folder changed, and nothing was staged or committed.
- [ ] No em dash appears in any file of this packet.
