---
title: "Implementation Plan: Phase 75: sk-code-alignment"
description: "How Swift becomes a sk-code-skilled language surface in the shared Skilled repo, then how this repo's code is aligned to it: the eight-part surface, the checker, the release, and a ratchet that waits for the layout flatten."
trigger_phrases:
  - "sk code alignment plan"
  - "swift surface plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 75: sk-code-alignment

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift and SwiftUI, with Objective-C and C as a sub-scope; Python, shell and JSON as the already-supported side |
| **Repositories** | This one (Skilled Transcriber), and the shared Skilled checkout at `~/MEGA/Development/Skilled` |
| **Track A files** | `.skilled/skills/sk-code/sk-code-skilled/`: `references/swift/`, `assets/checklists/swift-checklist.md`, `ROUTER.md`, `SKILL.md`, `manual-testing-playbook/`, `changelog/`; plus `../mode-registry.json`, `../leaf-manifest.json`, `assets/scripts/verify_stack_folders.py` |
| **Track B files** | `app/fork/conversion/` (checker and exclusions), `059-ui-ux-improvement-loop/scripts/node-check.sh`, `app/fork/code-conventions.md`, the app's comment-only fixes, including upstream-derived code |
| **Testing** | Track A: `scripts/run-all-drift-guards.sh` exit 0, the playbook scenario, `validate.sh --strict`. Track B: `convention_check.py` per rule, the Swift gate twice, `fork.sh build` |

### Overview

A language in sk-code-skilled is eight wired parts, not a document (spec section 3.2). So Track A is
not "write a Swift guide": it is a reference trio, a checklist, a router intent, a resource set, a
detection marker, a quality row, a leaf list and a playbook scenario, behind four drift guards that
fail if any one is missing or disagrees. The proposed packet is
`specs/sk-code/code-surfaces/008-sk-code-swift` in the Skilled repo, next after `007-sk-code-rust`.

Track B is smaller than it looks: the tree already holds 21 violations in `transcriber-native` and 6 more
outside the ratchet, and the comment rules are machine-checkable. The only large move is the optional
formatter adoption, and that is deliberately last.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] Q1 to Q6 answered, or each left with its proposed default accepted in writing
- [ ] The Skilled checkout is writable for Track A and clean enough to branch from, which the operator confirms
- [ ] `074-flatten-app-layout` and `078`'s app folder rename have landed, named for Track B only

### Definition of Done
- [ ] Track A: the Skilled packet validates, `run-all-drift-guards.sh` exits 0, and `sk-code-skilled` carries a new changelog and version
- [ ] Track B: every in-scope rule is at zero and hard-failing, and the Swift gate passes twice
- [ ] A fresh session asked to add a Swift file cites the new surface without reading this repo
- [ ] Every row of `acceptance-criteria.md` is `Met`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

Track A adds one language to an existing shape. Nothing in the hub's routing contract moves: still
three surfaces, still one `graph-metadata.json`, still the surface-owned `RESOURCE_MAP` whose union
the router-sync guard compares.

```text
sk-code-skilled/
  references/swift/                       new: style-guide/ quality-standards/ quick-reference/
  assets/checklists/swift-checklist.md    new: P0/P1/P2, plus SwiftUI and testing sections
  assets/scripts/verify_swift_conventions.py   new: the five checker rules as a shipped asset (Q6)
  ROUTER.md                               edit: SWIFT intent + resource set
  SKILL.md                                edit: description, detection line, reference map, checklist map
  manual-testing-playbook/language-standards/swift-standards.md   new: OC-013
  changelog/v2.4.0.0.md                   new: the release note (version is Q5)
../mode-registry.json                     edit: .swift/.m/.h fileMarkers, one quality row
../leaf-manifest.json                     edit: the sk-code-skilled leaves
```

Track B changes no structure. It widens the checker's scope, replaces a repo document with a pointer,
and turns a count into a ceiling that reaches zero.

### The Swift rule set, in one table

| Area | Rule |
|------|------|
| File names | kebab-case, one type per file named after it; `main.swift` and `Package.swift` keep their names (`013-code-conventions/spec.md:101`) |
| Header | three lines: rule, `// MODULE: <Name>`, rule; a licence or provenance line stays below it, byte-identical (`:89`) |
| Sections | `// MARK: - N. NAME`, restarting at 1 per file, only in files of 200 lines or more (`:90`) |
| Ordering | imports, shortcuts, then types, then logic. The dividers label the order a file already has; they never reorder it (`:91`) |
| Comments | sk-code floor: WHY, capital, before the code, no ephemeral pointer, no history, no commented-out code |
| Naming | `UpperCamelCase` types, `lowerCamelCase` members, no `UPPER_SNAKE` constants; identifiers never renamed by a convention pass (`:100`) |
| SwiftUI | state ownership (`@State`, `@Binding`, `@Observable`, `@Environment`), view decomposition, no layout literal without a token |
| Concurrency | `async`/`await`, actors, `@MainActor` on a view model that drives UI, sendable boundaries named |
| Testing | swift-testing (`@Test`, `#expect`, `#require`, suites named after the file), fixtures over network |
| Lint | one tool. Recommended default in Q1 |
| Checker | the five `convention_check.py` rules, with its exemption list, as the shipped asset script |
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Track A first, all of it. Track B starts only after `074-flatten-app-layout` and `078`'s app folder
rename land, with paths under `app/`. Every phase is logic work and the owner is DeepSeek; no phase
needs a visual owner, and Opus medium is not used.

### Track A - the Swift surface (Skilled repo)

**Phase A0: Decisions (DeepSeek).** Answer Q1 to Q6 and record them in the Skilled packet's own
`decision-record.md`. Records: the six answers with their reasons.

**Phase A1: The reference trio (DeepSeek).** Write `references/swift/style-guide/` (naming, file names,
header, dividers, formatting, imports), `quality-standards/` (optionals, access control, value versus
reference, errors, concurrency, SwiftUI state), `quick-reference/` (banner, dividers, a view skeleton,
a test skeleton, lint commands). Every rule cites its authority or says it is Swift-specific and why.
Records: the three folders.

**Phase A2: The checklist (DeepSeek).** `assets/checklists/swift-checklist.md` with the P0/P1/P2
tiers, a SwiftUI section and a testing section, each rule traceable to a reference line. Records: the
checklist.

**Phase A3: The routing (DeepSeek).** `ROUTER.md` intent and resource set, `SKILL.md` description and
reference map, `../mode-registry.json` file markers and quality row, `../leaf-manifest.json` leaves,
and `swift` in `assets/scripts/verify_stack_folders.py:15`. Records: the five edited files.

**Phase A4: The checker and its guard (DeepSeek).** Ship the five rules as
`assets/scripts/verify_swift_conventions.py` with its test beside the other verifier tests, and add a
Swift header marker to `verify_alignment_drift.py` if it is a marker check and not a rewrite. Records:
the script, its test, the guard change.

**Phase A5: The playbook (DeepSeek).** `manual-testing-playbook/language-standards/swift-standards.md`
as `OC-013`, plus its row in `manual-testing-playbook.md`. The scenario asks for a Swift review and
expects the surface's full resource set. Records: the scenario and its row.

**Phase A6: Release and validation (DeepSeek).** `changelog/v<next>.md`, the version strings, the
Skilled packet's own documents, then `run-all-drift-guards.sh` and both repositories' validators.
Records: the guard output and the two `RESULT` lines.

### Track B - this repo (after the flatten)

**Phase B0: Baseline (DeepSeek).** Re-run `convention_check.py` over the widened scope from the tree as
it stands after 074 and 078's rename (under `app/`), and write the per-rule, per-folder table. Records:
the table and the exact commands.

**Phase B1: The small fixes (DeepSeek).** The 5 root script headers, the four reference-scenario
folders, and `ai-elements-swift`'s 1 finding. Comment and header edits only. Records: the new counts.

**Phase B2: Upstream-derived code follows the rules (DeepSeek).** Under the decision of 2026-12-14
upstream-derived code is our own code, so fix the `qwen3-asr` 15 and `ai-elements-swift`'s 1 like the
rest, with `LICENSE`, `NOTICE`, `DCO` and attribution lines byte-identical. A genuinely third-party
path may be excluded only for a stated licence or provenance reason in `exclusions.txt`, never for
an upstream merge. Records: the run showing the remaining count is zero or excluded by named licence.

**Phase B3: Python and shell audit (DeepSeek).** Run the existing Python and shell checklists over the
tree, plus `shellcheck`, and record each gap as a fix or a decision: docstrings, header form, the
strict-mode omission 013 deferred. Records: `records/python-shell.md`.

**Phase B4: Ratchet (DeepSeek).** Extend `node-check.sh:30-31` to the widened scope with one ceiling
per rule, count down, and hard-fail each rule at zero. Records: the gate output at each step.

**Phase B5: Records and the pointer (DeepSeek).** `app/fork/code-conventions.md` becomes the pointer
Q4 decides, the feature catalog and playbook follow, and the changelog gets its line. Records: the
edits and the gate run twice.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- The surface is tested by the guards, not by reading: `run-all-drift-guards.sh` covers router sync,
  stack folders, alignment and doc claims, and it fails on a missing leaf or a dead path.
- The playbook scenario is the routing test: a Swift prompt must load the full set and no generic tier.
- The checker is tested on mutants, as `fork/conversion/test_convention_check.py` already does: one
  fixture per rule, one per exemption (a code name, a directive, a Swift literal).
- The ratchet is tested by adding one violation and watching the gate fail, then removing it, the same
  proof `061/006-enforcement-and-migration/spec.md:119` states for its own ratchet.
- Track B's proof is the count per rule and the Swift gate twice, never a diff size.
- Upstream-derived code is tested like the rest; legal notices are checked byte-identical after the comment pass.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- The Skilled checkout, writable for Track A, and its own spec-folder convention and validators.
- `074-flatten-app-layout`, `078`'s app folder rename and `061-component-library` for Track B's start.
- A Swift toolchain that carries `swift format` (Q1), and the existing `swift test` gate for proof.
- No new runtime, no network, no credential: the checker and the guards are offline.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Track A lands as its own commits in the Skilled repo. Reverting them restores the six-language state
exactly, because the surface only adds files and entries; no existing rule is edited to make room. The
one thing to revert in order is `mode-registry.json`: while the `.swift` marker exists, every repo's
Swift work routes to the new surface.

Track B is comment and header edits plus one ratchet number. Reverting the commit restores the
counts, and no behaviour changes because no code line moves; a comment-only diff proves it, and
`076-retire-upstream-repin` retires `logic_diff.py` with the repin tooling.
<!-- /ANCHOR:rollback -->
