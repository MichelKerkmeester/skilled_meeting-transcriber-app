---
title: "Feature Specification: Phase 75: sk-code-alignment"
description: "All code aligned with sk-code, and the stacks sk-code does not own yet, Swift first, added to it. Two tracks: a Swift surface in the shared Skilled repo, then this repo's code aligned to it once the app layout is flattened."
trigger_phrases:
  - "sk code alignment"
  - "phase 75 sk code"
  - "swift standards in sk code"
  - "swift surface sk-code-skilled"
  - "code conventions alignment"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 75: sk-code-alignment

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, the operator asked for it on 2026-12-14 |
| **Status** | Done: closed on 2026-12-18 in the s075 lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-14 |
| **Branch** | `s075` in the lane clone at `~/transcriber-recovery/lanes/s075/src`; commits are local and not pushed |
| **Parent Spec** | ../spec.md |
| **Phase** | 75 |
| **Predecessor** | 073-prerelease-version-renumber; 074-flatten-app-layout is planned on disk as of 2026-12-14, and Track B waits for it |
| **Successor** | None |
| **Handoff Criteria** | This packet validates with `RESULT: PASSED`, Q1 to Q6 defaults are recorded in `scratch/decisions.md` pending the operator, and Track A's own packet `specs/sk-code/code-surfaces/008-sk-code-swift` exists in the s075 Skilled clone naming every file it adds or edits. Push and the shared-checkout landing stay with the operator. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

### Scope Boundary

> The s075 lane built both tracks on 2026-12-18. Track A lives in the Skilled scratch clone at `~/transcriber-recovery/lanes/s075/skilled` on branch `s075`, commit `91c0c177a6a14e357b2661f9b056c6a140d80692`. Track B changes are in this clone on branch `s075`. The planning scope below is the record of 2026-12-14 and is superseded by the lane brief for delivery.

**Scope Boundary**: two tracks and nothing else. Track A is a change in the shared Skilled repository: a Swift language surface inside `.skilled/skills/sk-code/sk-code-skilled/`, its routing entries, its checklist, its playbook scenario and its release. Track B is this repository's own code aligned to the result, with an inventory, a fix order and a ratchet. This packet documents both, names the files and the checks, and changes no code.

**Dependencies**:

- `013-code-conventions`, which wrote the Swift form of the sk-code rules into `app/fork/code-conventions.md` (today `transcriber-app/fork/code-conventions.md`) because sk-code named no Swift surface.
- `059-ui-ux-improvement-loop/scripts/node-check.sh:30-31`, which holds the only live ratchet numbers today (`CONV_SRC_MAX=21`, `CONV_TESTS_MAX=0`).
- `061-component-library`, whose enforcement phase is the ratchet model this packet copies.
- `074-flatten-app-layout`, planned, which moves `transcriber-app/native/*` to the `app/` root and
  touches `convention_check.py`'s exclusion roots and `code-conventions.md` in the same pass. Track B
  cannot start before it lands.
- `078-fork-rebrand-and-sponsor-removal`, which names the app Skilled Transcriber and renames the
  app folder to `app/` with 074. Track B waits for that rename so its paths are written once under
  `app/`; internal `Skilled Transcriber*` identifiers stay until 078 tier 3 decides on them.
- The Skilled checkout at `~/MEGA/Development/Skilled`, read only for this packet.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Operator Request (verbatim, 2026-12-14)

> "Also all code alligned with sk code skilled. For stacks not already supported by sk code skilled like .swift we update sk code skilled to support it"

### New Operator Decision (verbatim, 2026-12-14)

> "I do not expext to ever repin from source and only take ideas / logic from upstream if they improve a feature we use or add something new we want too"

The upstream project is no longer tracked as a source to repin or merge; it is a reference for ideas only. Upstream-derived code is now our own code and follows the rules in this packet, like every other fork source file. No code tree is excluded to avoid an upstream merge conflict. Legal notices stay: `LICENSE`, `NOTICE`, `DCO` and attribution lines are untouched. Retirement of the repin tooling is planned in `076-retire-upstream-repin`.

### New Operator Decisions (verbatim, 2026-12-14)

> "Skilled Transcriber will be the name of our app."

> "when we renamed we should also rename transcriber-app folder to /app"

> "And ofcourse update all path references"

The product is Skilled Transcriber, its short label is Transcriber and its CLI is `skilled-transcriber`; the bundle ID, the `transcriber-cli` binary, the skill name and the repository names stay open (078 Q2 to Q5). The app folder becomes `app/` with every path reference updated (074 and 078), and the packages are flattened under it. Future-state paths in this packet use `app/`; the measured block below keeps the `transcriber-app/` paths and internal identifiers it read on 2026-12-14.

### Problem Statement

sk-code owns no Swift. The universal floor says so in one line:
"sk-code does not own Go, React/Next.js server code, generic Node.js, React Native or Swift"
(`.skilled/skills/sk-code/shared/references/universal/code-quality-standards.md:161`, surface `UNKNOWN`).

This repository learned that in phase 13 and worked around it. `013-code-conventions/spec.md:69`
records the fact ("sk-code names no Swift surface") and `:77` quotes the exclusion line. The
workaround was a repo-local document, `app/fork/code-conventions.md` (today `transcriber-app/fork/code-conventions.md`), holding "the Swift form
of each sk-code rule that applies" (`013-code-conventions/spec.md:47`), plus a repo-local checker.

Three costs follow:

1. **The rules are repo-local.** Every other repository and every new session meets Swift with no
   standard at all, because `sk-code-skilled` routes only TypeScript, JavaScript, Python, shell, Rust
   and config (`.skilled/skills/sk-code/sk-code-skilled/SKILL.md:18-26`).
2. **The rules can drift.** `app/fork/code-conventions.md` restates rules whose authority is
   the skill. A change to the shared comment rules leaves the repo copy stale, and nothing compares
   the two.
3. **The enforcement is partial.** `convention_check.py` covers `app/native/sources` and
   `tests` only after 074 (measured today at `native/Sources` and `Tests`,
   `059-ui-ux-improvement-loop/scripts/node-check.sh:159-164`). `ai-elements-swift`,
   `cotypist-input-method` and the repository's own `scripts/` are outside the ratchet, so 6 further
   violations sit where no gate looks (section 4.1).

### Purpose

Add Swift to `sk-code-skilled` as a first class language surface, shaped exactly like the six that
exist, so the standard lives in one place and every session gets it. Then align this repository's
code to that surface, with the counts measured, a fix order by size and risk, and a ratchet that
falls to zero and stays there.

The order is not negotiable. Track A first: aligning code to a standard that does not exist yet
would freeze the repo-local copy into place. Track B after `074-flatten-app-layout` and `078`'s
app folder rename: fixing comments and headers in files that are about to move and be rewritten
spends the work twice.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:supported -->
## 3. WHAT SK-CODE-SKILLED SUPPORTS TODAY

Read on 2026-12-14 from the Skilled checkout, read only. Surface version is 2.3.1.0
(`.skilled/skills/sk-code/sk-code-skilled/SKILL.md:5`), hub version is 3.12.11.0
(`.skilled/skills/sk-code/SKILL.md:5`). A path with no prefix below is under `sk-code-skilled/`, and
one starting `../` is in the hub folder `sk-code/`.

### 3.1 Languages and stacks

| Language | Reference set | Checklist | Playbook scenario |
|----------|---------------|-----------|-------------------|
| TypeScript | `references/typescript/style-guide/{overview-strict-and-naming,formatting-imports-and-coexistence}.md`, `quality-standards/` (3 parts), `quick-reference/` (2 parts) | `assets/checklists/typescript-checklist.md` | `OC-001` |
| JavaScript | `references/javascript/style-guide.md`, `quality-standards/` (2 parts), `quick-reference.md` | `assets/checklists/javascript-checklist.md` plus `js-css-style/` (3 parts) | `OC-010` |
| Python | `references/python/{style-guide,quality-standards,quick-reference}.md` | `assets/checklists/python-checklist.md` | `OC-002` |
| Shell | `references/shell/style-guide/` (2), `quality-standards/` (2), `quick-reference/` (2) | `assets/checklists/shell-checklist.md` | `OC-003` |
| Rust | `references/rust/style-guide/` (7), `quality-standards/` (5), `quick-reference/` (5) | `assets/checklists/rust-checklist/` (4 parts) | `OC-009` |
| Config (JSON, JSONC, YAML) | `references/config/{style-guide,quality-standards,quick-reference}.md` | `assets/checklists/config-checklist.md` | `OC-004` |

The list is stated twice and guarded: `SKILL.md:18-26` (detection) and
`ROUTER.md:71-82` (`INTENT_SIGNALS`), with the resource sets at `ROUTER.md:84-170`
(`RESOURCE_MAP`). The six folders are the language set the stack-folder guard knows
(`assets/scripts/verify_stack_folders.py:15`), and an extra folder there is an "orphan
references folder" and a gate failure (`:31-34`).

### 3.2 How one language surface is built

A language is not prose. It is eight wired parts, and a new language needs all eight:

| # | Part | Where it lives | Python as the example |
|---|------|----------------|-----------------------|
| 1 | Reference trio | `references/<lang>/` | `style-guide.md`, `quality-standards.md`, `quick-reference.md` |
| 2 | Quality checklist | `assets/checklists/` | `python-checklist.md`, loaded from `SKILL.md:192` |
| 3 | Intent signal | `ROUTER.md:71-82` | `"PYTHON": {"weight": 1, "keywords": ["python", ".py", "docstring"]}` |
| 4 | Resource set | `ROUTER.md:84-170` | the three paths, in load order |
| 5 | Detection marker | `../mode-registry.json:82` | `.py` in the SKILLED `fileMarkers` |
| 6 | Quality row | `../mode-registry.json:96` | `{"extensions": [".py"], "file": ".../python-checklist.md"}` |
| 7 | Leaf list | `../leaf-manifest.json`, `sk-code-skilled` entry | every resource as a typed leaf |
| 8 | Playbook scenario | `manual-testing-playbook/language-standards/` | `python-standards.md`, id `OC-002` |

Two guards keep the eight honest. `verify-router-sync.cjs` leg 2 fails when the surface
`RESOURCE_MAP` and the hub's union differ, and its orphan leg fails on "any reference or asset doc that
no router names" (`ROUTER.md:54-61`). `verify-doc-claims.cjs` fails when a surface count in the prose
disagrees with `mode-registry.json` (`SKILL.md:134-137`). A release also carries a changelog file per
version (`changelog/v2.3.1.0.md` and siblings) and a version field in `SKILL.md:5` (`2.3.1.0`), `README.md:8` (`1.0.12.0`) and
`ROUTER.md:9` (`1.0.5.0`).

The single gate for all four guards is `scripts/run-all-drift-guards.sh`, "the single entry point that
runs all four as one gate" (`SKILL.md:154`), and it exits non-zero when any fails.

### 3.3 Rules every language shares

| Rule | Authority |
|------|-----------|
| Naming: descriptive, no abbreviations, one concept one name, booleans read as questions, plural collections, per-language identifier scheme | `references/shared/universal-patterns/naming-and-commenting.md:48-173`, scheme table at `:148-157` |
| Comments explain WHY, never WHAT, and describe the code as it is now | `naming-and-commenting.md:177-227`; `.skilled/skills/sk-code/sk-code-quality/references/code-style-guide.md:85-117` |
| Capital first letter on every inline comment sentence | `naming-and-commenting.md:185-188` |
| A comment sits on the line before the code it describes | `naming-and-commenting.md:248-259` |
| At most 3 comments per 10 lines (a surface-set budget) | `naming-and-commenting.md:181` |
| No commented-out code | `code-style-guide.md:85-117`; `../shared/references/universal/code-quality-standards.md:114`, rule `floor.commented-out-code` |
| File header identifying the component (the `MODULE:` banner form) | `assets/checklists/universal-checklist.md:44-60`; marker prose at `:48-52` |
| Numbered ALL-CAPS section dividers, first divider starts at 1 | `references/shared/universal-patterns/organization-security-and-examples.md:67-69` |
| No ephemeral-artifact pointer in a comment (spec folder, packet, phase, task, requirement, checklist, ADR, ticket id) | `code-style-guide.md:119-123`; hard-block gate at `naming-and-commenting.md:265-276` |
| A deliberate shortcut carries a `ceiling:` marker naming its limit and upgrade trigger | `naming-and-commenting.md:233-246` |
| Severity tiers: P0 blocks completion, P1 needs approval to defer, P2 is tracked | `../shared/references/universal/code-quality-standards.md:62-76`; each surface checklist assigns a tier per rule |
<!-- /ANCHOR:supported -->

---

<!-- ANCHOR:measured-behavior -->
### 3.4 Measured Behavior

Read on 2026-12-14, planning only. No code was edited and no app was run. Commands here keep the
pre-rename `transcriber-app/` paths they were read from; Track B runs after the `app/` rename.

```text
$ cd transcriber-app && python3 -I fork/conversion/convention_check.py native/Sources | tail -7
header-missing=11
comment-lowercase=1
comment-trailing=9
comment-issue-id=0
comment-history=90 (advice)
files=529 skipped=0
violations=21

$ python3 -I fork/conversion/convention_check.py native/Tests | tail -7
header-missing=0
comment-lowercase=0
comment-trailing=0
comment-issue-id=0
comment-history=12 (advice)
files=385 skipped=0
violations=0

$ python3 -I fork/conversion/convention_check.py native/ai-elements-swift | tail -7
header-missing=1
comment-lowercase=0
comment-trailing=0
comment-issue-id=0
comment-history=0 (advice)
files=25 skipped=0
violations=1

$ cd .. && python3 -I transcriber-app/fork/conversion/convention_check.py scripts | tail -7
header-missing=5
comment-lowercase=0
comment-trailing=0
comment-issue-id=0
comment-history=0 (advice)
files=7 skipped=0
violations=5

$ python3 -I transcriber-app/fork/conversion/convention_check.py transcriber-app/scripts | tail -7
header-missing=0
comment-lowercase=0
comment-trailing=0
comment-issue-id=0
comment-history=0 (advice)
files=57 skipped=0
violations=0
```

On 2026-12-14 the `scripts` run read 7 checker files. Commit `4a9e42c` (2026-12-15) added `scripts/render_summary.py`, `scripts/resummarize_meetings.py` and three `tests/test_*.py` files, so that command on today's tree prints `header-missing=7`, `violations=7` and `files=9`.

```text
$ find transcriber-app -type f -name "*.swift" | wc -l        936
$ for d in transcriber-app/native/*/; do printf '%s ' "$d"; find "$d" -type f -name "*.swift" | wc -l; done
transcriber-app/native/ai-elements-swift/ 23
transcriber-app/native/cotypist-input-method/ 0
transcriber-app/native/ 907
transcriber-app/native/xcode/ 0
$ for ext in m h c py sh json yml; do printf '%s ' "$ext"; find transcriber-app -type f -name "*.$ext" | wc -l; done
m 5
h 4
c 1
py 33
sh 39
json 11
yml 1
$ find transcriber-app \( -name ".swiftlint*" -o -name ".swift-format" -o -name ".swiftformat" \)
(nothing)
$ find transcriber-app -type f \( -name "*.ts" -o -name "*.tsx" -o -name "*.js" -o -name "*.jsx" -o -name "*.mjs" -o -name "*.cjs" \) | wc -l
0
```

The lint-config `find` scopes to `transcriber-app` so it reproduces from the repository root. The four matching files under `specs/system/context/repositories/` sit in the git-ignored context clones, not app files.

The 21 counts equal the live ratchet, `CONV_SRC_MAX=21` and `CONV_TESTS_MAX=0`
(`059-ui-ux-improvement-loop/scripts/node-check.sh:30-31`), so the ratchet is at its ceiling and any
new violation in those two trees fails the gate. The 21 split by rule and folder:

| Folder | header-missing | comment-trailing | comment-lowercase |
|--------|----------------|------------------|-------------------|
| `Sources/transcriber-core/qwen3-asr` | 6 | 8 | 1 |
| `Sources/gemma-audio-evaluation` | 3 | 1 | 0 |
| `Sources/transcriber-native-app` | 1 | 0 | 0 |
| `Sources/transcriber-llm` | 1 | 0 | 0 |

Produced by `cd transcriber-app && python3 -I fork/conversion/convention_check.py native/Sources --verbose`, with each finding grouped by rule and folder.

`comment-history` is advice only and never changes the exit status: `convention_check.py:851-858`
sums the four violation rules alone.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:gaps -->
## 4. THE GAP LIST

### 4.1 Per stack in this repository

| Stack | Files | sk-code-skilled support | What is missing |
|-------|-------|-------------------------|-----------------|
| Swift (app, core, CLI, tests) | 936 under `transcriber-app` (907 in `transcriber-native`, 23 in `ai-elements-swift`, 6 standalone benchmark scripts under `transcriber-app/scripts` from `find transcriber-app/scripts -type f -name "*.swift" \| wc -l`) | **None.** `../shared/references/universal/code-quality-standards.md:161` excludes it; no `references/swift`, no checklist, no `SWIFT` intent, no `.swift` marker in `mode-registry.json:82`, no `swift` in `verify_stack_folders.py:15` | The whole surface: trio, checklist, router, detection, leafs, playbook, changelog. Plus SwiftUI, concurrency, swift-testing and a lint choice, which no existing language covers either |
| SwiftUI and `@Observable` state | 79 files named `*view*.swift` and 107 files declaring `struct .*: View` under `transcriber-native` (`find transcriber-app/native -type f -name "*view*.swift" \| wc -l` and `grep -rl --include="*.swift" "struct .*: View" transcriber-app/native \| wc -l`) | None | No surface owns declarative UI state, view decomposition, or a value-ownership rule. `sk-code-frontend` covers web markup and CSS only |
| Objective-C and C | 5 `.m`, 4 `.h`, 1 `.c`: `cotypist-input-method`, the `audio-graph-exception-bridge` and `local-vqe-bridge` sources with their `include/` headers, and the `audio-graph-test-support` and `headless-presentation-test-support` tests | **None.** No `references/c` or `references/objc`; `verify_stack_folders.py:15` knows neither | A header and comment form, a nullability and ARC rule, and whether this is its own surface or a sub-scope of the Swift one (Q2) |
| Python | 33 under `transcriber-app` (16 in `fork/conversion`, `find transcriber-app/fork/conversion -type f -name "*.py" \| wc -l`), 5 Python files at the repo root in `scripts/` (7 checker files there counting 2 `.sh`, `find scripts -type f -name "*.py" \| wc -l` on 2026-12-14. Commit `4a9e42c` added 2 Python scripts and 3 tests, so today `find scripts -type f -name "*.py" \| wc -l` prints 7 and `find tests -type f -name "*.py" \| wc -l` prints 3) | **Full.** `references/python/` trio, `python-checklist.md`, `OC-002` | Nothing structural. The repo's own header form (`# MODULE:`) already matches the checker (`convention_check.py:638`), while the 5 root Python scripts carry `# COMPONENT:` headers where the checker expects `# MODULE:` |
| Shell | 39 under `transcriber-app`, of which `transcriber-app/scripts` is clean | **Full.** `references/shell/` six parts, `shell-checklist.md`, `OC-003` | Nothing structural. The repo deliberately omits `set -euo pipefail` from 6 of 41 scripts (`013-code-conventions/spec.md:107`) and `convention_check.py` checks only the shell header (`643-645`) |
| JSON | 11 under `transcriber-app` plus spec-folder descriptors | **Full** as config: `references/config/` trio, `config-checklist.md` | Nothing. Descriptors are validated by system-spec-kit, not by sk-code, which is the documented split |
| YAML | 1 | Partly: config covers `.yaml`/`.yml` | Nothing for this repo; the one file is `xcode/project.yml`, an XcodeGen project spec |
| JavaScript and TypeScript | 0 | **Full** | Nothing. The stack is absent, so the six-part sets go unused here |

### 4.2 What a Swift surface needs, by analogy

The six existing surfaces say what the shape is. Swift needs the same eight parts, with these
contents, each one anchored to what this repository already does:

| Part | Swift content | Evidence in this repo |
|------|---------------|-----------------------|
| `references/swift/style-guide/` | File names in kebab-case; the `// MODULE: <Name>` banner between two rule lines; `// MARK: - N. NAME` dividers, only in files of 200 lines or more, numbering restarting per file; one type per file named after it; imports grouped, then shortcuts, then types, then logic; `UpperCamelCase` types, `lowerCamelCase` members, no `UPPER_SNAKE` constants | `transcriber-app/native/Sources/native-app/models-list-layout.swift:1-7` (banner, then `// MARK: - 1. IMPORTS`), dividers at `:11, :23, :76, :113`; the kebab rule and the 200-line threshold at `013-code-conventions/spec.md:89-90, 101` |
| `references/swift/quality-standards/` | Optionals and force unwrap, access control, value versus reference types, error handling, `async`/`await` and actor isolation, `@MainActor` on view models, sendability | No repo document covers this today; `fork/code-conventions.md` stops at comments, headers and names |
| `references/swift/quick-reference/` | Snippets: the banner, the divider set, a test skeleton, a SwiftUI view skeleton, the lint commands | None exists |
| `assets/checklists/swift-checklist.md` | P0: header, divider form, no `print` in app code, no force unwrap outside tests. P1: naming, one type per file, `@MainActor` placement. P2: file length, import order | The header and comment rules already have a machine form in `convention_check.py` |
| `assets/checklists/` (UI part or a section) | SwiftUI: view decomposition, `@State` versus `@Binding` versus `@Observable`, environment use, no layout literal without a token, previews | `061-component-library` will hold the repo-side token rules; the surface holds the general rule |
| Testing | swift-testing (`@Test`, `#expect`, `#require`, suites), fixtures, no network, naming a suite after the file | 381 Swift files under `Tests` (`find transcriber-app/native/Tests -type f -name "*.swift" \| wc -l`), 764 tests in 35 suites cited from `013-code-conventions`, not re-run here |
| Lint tool choice | One, recommended (Q1) | No config exists today (`013-code-conventions/spec.md:103, 122`) |
| Automated checker | The five rules of `convention_check.py`, generalised: `header-missing`, `comment-lowercase`, `comment-trailing`, `comment-issue-id`, `comment-history` (advice) | `transcriber-app/fork/conversion/convention_check.py:24-27` (banner, suffixes, skip set), `:58-64` (rule order), `:641-642` (header test), `:602-621` (lowercase), `:660-666` (trailing), `:667-670` (issue id, history), `:851-858` (exit status) |

The checker's rules are exactly the sk-code floor plus one local rule, which is the argument for
promoting them rather than keeping a repo copy:

| `convention_check.py` rule | sk-code rule it implements |
|----------------------------|----------------------------|
| `header-missing` | `universal-checklist.md:44-60` file header, in the Swift banner form |
| `comment-lowercase` | `naming-and-commenting.md:185-188` capital first letter, with the code-name and directive exemptions at `convention_check.py:602-621` |
| `comment-trailing` | `naming-and-commenting.md:248-259` comment before the code |
| `comment-issue-id` | `code-style-guide.md:119-123` no ephemeral pointer, ticket-id half |
| `comment-history` | `code-style-guide.md:117` describe the code as it is now, never how it got there |
| scope and skip set | `naming-and-commenting.md:181` budget applies to code, so vendored and generated trees stay out (Q3) |

What it does not check, and a Swift surface should either add or state as manual: naming, file names,
divider form and numbering, file length, force unwrap, `print`, and SwiftUI or concurrency rules.
<!-- /ANCHOR:gaps -->

---

<!-- ANCHOR:tracks -->
## 5. TWO TRACKS

### 5.1 Track A: the Swift surface in the shared Skilled repo

**Proposed packet**: `specs/sk-code/code-surfaces/008-sk-code-swift` in the Skilled repository, the
next entry after `007-sk-code-rust` and its own Level 2 or 3 packet under that repo's own convention.
A separate packet is mandatory: sk-code-skilled is shared by every session on this Mac and by every
repository that reaches it through a symlink, so this is not a change this repo can carry. Objective-C
either joins it as a sub-scope or takes `009-sk-code-objective-c` (Q2).

**Blast radius**: every session and every repository that loads `sk-code`. A `.swift` marker in
`mode-registry.json:82` makes the SKILLED fallback match Swift work everywhere, so a wrong rule reaches
everyone at once. The surface's own gate (four drift guards, `run-all-drift-guards.sh`) must exit 0,
the router-sync union must match exactly, and the doc-claims surface count stays at three surfaces.

**What that packet must carry**, because a language is eight parts (section 3.2):

| Deliverable | Detail |
|-------------|--------|
| Reference set | `references/swift/style-guide/`, `quality-standards/`, `quick-reference/`, split the way Rust splits, or flat like Python if the set stays under about six files |
| Checklist | `assets/checklists/swift-checklist.md`, P0/P1/P2, plus a SwiftUI and a testing section |
| Routing | `SWIFT` in `ROUTER.md:71-82` and its resource set in `RESOURCE_MAP`; the same prose in `SKILL.md:47-124`, and the selector line at `:18-26` extended with `.swift`, plus `.m` and `.h` if Q2 folds them in |
| Detection and quality | `../mode-registry.json:82` (`.swift`, `.m`, `.h`) and a `quality.checklists` row at `:85-104` |
| Leafs | the `sk-code-skilled` leaf entry in `../leaf-manifest.json` |
| Guard | `swift` added to `assets/scripts/verify_stack_folders.py:15`, and a `verify_alignment_drift.py` Swift header marker if the marker check is cheap |
| Playbook | `manual-testing-playbook/language-standards/swift-standards.md`, next free id `OC-013`, plus its row in `manual-testing-playbook.md:49-57`, and the hub `benchmark/` note only if the benchmark set changes |
| Changelog and version | `changelog/v2.4.0.0.md`, and version `2.4.0.0` in `SKILL.md:5`, `README.md:8`, `ROUTER.md:9`. A new language is more than a patch; the value is Q5 |
| Checker | the five `convention_check.py` rules as a documented asset script under `assets/scripts/`, so every repo runs one checker rather than a copy (Q6) |

### 5.2 Track B: aligning this repository

Starts after `074-flatten-app-layout` and `078`'s app folder rename land, and after
`061-component-library` stops rewriting the same views. The paths below are written for the settled
tree under `app/`; today's measured `transcriber-app/native/` paths lose both the `transcriber-app/` root and
the `native/` segment, and `074` already plans the `convention_check.py` exclusion roots that move with it.

| # | Work | Size and risk |
|---|------|---------------|
| 1 | Widen the scope: add `app/ai-elements-swift` and the repo-root `scripts/` to the ratchet, then fix those 6 | Small, low risk. `ai-elements-swift` is upstream-derived own code and follows the rules (Q3); the 5 script headers are one line each (`# COMPONENT:`) |
| 2 | `Sources/transcriber-core/qwen3-asr`: 6 headers, 8 trailing comments, 1 lowercase | Medium, low risk. Comment-only edits in an upstream-derived tree. Q3 makes it our own code and it follows the rules, with its licence and attribution lines untouched |
| 3 | The reference-scenario folders: `gemma-audio-evaluation` (3 headers, 1 trailing), `transcriber-native-app` (1), `transcriber-llm` (1) | Small, low risk |
| 4 | Replace `app/fork/code-conventions.md` with a pointer to the Skilled surface, keeping the kebab rule and the 200-line threshold if the surface adopts them | Small, medium risk: it is the document 013 promised, so its removal needs a record |
| 5 | Add the checker rules the surface gained (naming and divider checks, if it ships them) as a dry run over the whole tree, and record the first count | Medium, medium risk |
| 6 | Audit Python and shell against their existing checklists (`shellcheck`, docstrings, header form, the `set -euo pipefail` decision 013 deferred), and record each gap as a fix or a decision | Medium, low risk: no new rules, only the ones sk-code already owns |
| 7 | Ratchet: extend `node-check.sh:30-31` to per-rule ceilings over the widened scope, count down to zero, then hard-fail each rule at zero, exactly as `061/006-enforcement-and-migration/spec.md:90` states ("counts may fall but never rise, and switch a rule to a plain fail once it reaches zero") | Small, low risk once the counts are zero |
| 8 | Formatter adoption, if Q6 says yes: `swift format` over 936 files is one mechanical commit and a large diff | Large, high churn. Last, on its own commit, after everything else is clean |

**Cross-packet rule.** A baseline captured before `061` or `074` lands is stale by definition. Track B
captures its numbers from the tree on the day it starts, and the numbers in section 3.4 are a planning
reading, not a baseline to hold.
<!-- /ANCHOR:tracks -->

---

<!-- ANCHOR:scope -->
## 6. SCOPE

### In Scope (this packet)

- This packet's own seven documents: the two tracks, their files, their order, their checks, their
  open questions.

### Out of Scope (this packet)

- Any edit under `~/MEGA/Development/Skilled`: it is read only here.
- Any edit to app code, tests, `app/fork/code-conventions.md`, `node-check.sh` or a changelog.
- Any commit, stage or push in either repository.
- The Track A and Track B implementation packets themselves.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `specs/system/010-app-fork-improvements/075-sk-code-alignment/spec.md` | Create | This specification |
| `.../075-sk-code-alignment/plan.md` | Create | The phased plan and the owners |
| `.../075-sk-code-alignment/tasks.md` | Create | Concrete first tasks with their checks |
| `.../075-sk-code-alignment/checklist.md` | Create | The working checklist |
| `.../075-sk-code-alignment/acceptance-criteria.md` | Create | The closure gate |
| `.../075-sk-code-alignment/description.json` | Create | Packet descriptor |
| `.../075-sk-code-alignment/graph-metadata.json` | Create | Graph record |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 7. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The packet names sk-code-skilled's six supported languages with their reference sets, and the eight parts every language surface carries with a `file:line` in the Skilled repo |
| REQ-002 | The packet names every stack in this repository, with counts, and says for each whether sk-code-skilled supports it |
| REQ-003 | The Swift gap is specified as a surface, not a wish: style and naming (kebab-case, `MODULE:` banner, `// MARK: - N.` dividers), SwiftUI patterns, concurrency, swift-testing, one lint tool with a recommendation, and a checker whose rules are `convention_check.py`'s with `file:line` |
| REQ-004 | Track A names its Skilled packet path, its deliverables, its validators, its playbook entry, its changelog and its version bump, and states its blast radius as every session and every repo using sk-code |
| REQ-005 | Track B is a sequence: an inventory of current violations per rule, a fix order by size and risk, a ratchet, and a stated dependency on `061-component-library` and `074-flatten-app-layout` |
| REQ-006 | The plan puts Track A before Track B and names DeepSeek as the owner in every phase, with no visual owner |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-007 | The open questions cover the lint choice, the Objective-C scope, vendored code, the repo document's fate, the version bump and where the checker lives |
| REQ-008 | Every count in this packet was measured on 2026-12-14 and the command that produced it is written beside it |
| REQ-009 | This packet validates with `RESULT: PASSED` and changes nothing outside its own folder |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 8. SUCCESS CRITERIA

- **SC-001**: A reader who has never seen sk-code can say what a language surface is made of, from section 3.2 alone.
- **SC-002**: Each of the eight repository stacks is marked supported, partly supported or absent, with a count and a reason.
- **SC-003**: The Swift surface's file list and rule list are complete enough for the Skilled packet to be written from them without a second research pass.
- **SC-004**: Track B's table orders work by size and risk and names what invalidates a baseline.
- **SC-005**: `validate.sh --strict` prints `RESULT: PASSED` and every acceptance criterion is `Met`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 9. RISKS AND DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A `.swift` detection marker misroutes another repo's Swift work to SKILLED rules that do not fit an iOS app | Wrong standards applied silently in every repo | The surface states its scope in one line at the top, and the marker lands only when the checklist behind it exists |
| Risk | The Swift surface is written from this repo's habits and calls them sk-code rules | The shared standard becomes one project's taste | Every rule cites its general authority (section 3.3) or is marked Swift-specific with a reason |
| Risk | Track B starts before `074` lands | Comments and headers are redone on files that move, twice the work | The dependency is stated in the plan and in the task order, not just here |
| Risk | Lint adoption reformats 936 files | One unreadable diff, and blame noise for every later fix | Lint last, alone, on its own commit, after the ratchet is zero (Q1, Q6) |
| Risk | An upstream-derived tree is excluded to avoid a merge conflict that no longer exists | 16 violations stay hidden and the rules stay partial | The decision of 2026-12-14 makes upstream-derived code our own code; it follows the rules, and any exclusion names a genuine third-party licence or provenance reason |
| Risk | A code-convention edit touches a licence or attribution line | A legal notice changes | Keep `LICENSE`, `NOTICE`, `DCO` and all attribution texts byte-identical; editing is limited to headers and comments in code, and the checker's skip set stays for third-party notices only |
| Dependency | `061-component-library` | Rewrites the views Track B would touch | Track B starts after its migration phase |
| Dependency | `074-flatten-app-layout` | Moves and renames the same Swift files | Track B starts after it, and re-captures its counts |
| Dependency | `078-fork-rebrand-and-sponsor-removal` | Names the product Skilled Transcriber and renames the app folder to `app/` with 074 | Track B waits for the rename and writes planned paths under `app/`; internal `Skilled Transcriber*` identifiers stay until tier 3 |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

| ID | Question | Why it matters | Proposed default |
|----|----------|----------------|------------------|
| Q1 | swift-format or SwiftLint? | It decides what "formatted" means for every Swift file and whether a new toolchain dependency enters the build | **swift-format**: it ships with the Swift toolchain (`swift format lint --recursive`), needs no Homebrew binary or Ruby, and covers layout. Comment hygiene is not a formatter rule at all, so `convention_check.py` stays the comment gate. Revisit SwiftLint only for opt-in rules such as `force_unwrapping`, as a later addition, never both at once |
| Q2 | Is Objective-C and C (5 `.m`, 4 `.h`, 1 `.c`) a sub-scope of the Swift surface or its own `009` packet? | Ten files do not earn a surface, but `.h` needs a header form or the checker flags it | Fold `.m` and `.h` into the Swift packet as a short section plus the same header form the checker already accepts (`convention_check.py:639-640`), and revisit if the tree grows |
| Q3 | Is vendored code in scope? `ai-elements-swift` has `upstream/`, `LICENSE` and `NOTICE`; `transcriber-core/qwen3-asr` looks like a port | Upstream is an ideas reference only, so there is no merge conflict to avoid; upstream-derived code is now our own code and follows the rules | Follow the rules. Upstream-derived code, including `ai-elements-swift` and `qwen3-asr`, is fixed like every other source file; no path is excluded to keep an upstream merge clean. Legal notices (`LICENSE`, `NOTICE`, `DCO`, attribution files and lines) stay byte-identical. A genuinely third-party path may be excluded only for a named licence or provenance reason, never for a repin |
| Q4 | Does `app/fork/code-conventions.md` stay, become a pointer, or go? | Phase 013 promised it; a stale copy is worse than none, but deleting a promised deliverable needs a record | Shorten it to a pointer at the Swift surface, keeping the kebab rule and the file-length thresholds if the surface does not adopt them, with one dated line on why |
| Q5 | What version does sk-code-skilled take for a new language? | A new surface is a capability, not a fix, but the surface follows a four-part version | `2.4.0.0`, with the hub unchanged unless its own prose changes. If the hub's `SKILL.md:3` description moves, the hub takes a patch (3.12.12.0) and the two releases are separate |
| Q6 | Does this repository adopt the formatter, and where does the shared Swift checker ship? | 936 files reformatted is a large unreviewable diff. `013` already decided no formatter ran. A repo-local checker copy would drift from the shared one | Ship the checker as `assets/scripts/verify_swift_conventions.py` in `sk-code-skilled` as one shared copy, not a repo copy. Adopt `swift format lint` as a gate without `--in-place` first. Measure the diff, then decide the reformat as its own packet. The comment checker and the ratchet carry the alignment either way |
<!-- /ANCHOR:questions -->
