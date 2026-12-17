---
title: "Feature Specification: Phase 77: sk-code-muesli-local-mode"
description: "A private local sk-code surface for the Skilled Transcriber app, local-skills/local-skilled-transcriber, wired like A. Nobel's local-webflow: detection markers, a reference map for Swift/SwiftUI, testing, build/install/land, privacy, docs alignment and repo scripts, workflow doctrine, playbook, changelog at 0.1.0.0 and benchmark. Planning and scaffold only."
trigger_phrases:
  - "sk code muesli local mode"
  - "phase 77 local muesli"
  - "local-skilled-transcriber"
  - "muesli sk-code surface"
  - "local mode like local-webflow"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 77: sk-code-muesli-local-mode

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, the operator asked on 2026-12-14 |
| **Status** | Planned, planning and scaffold only |
| **Created** | 2026-12-14 |
| **Branch** | none; this packet writes its own seven documents and nothing else |
| **Parent Spec** | ../spec.md |
| **Phase** | 77 of 77 |
| **Predecessor** | 076-retire-upstream-repin |
| **Successor** | None |
| **Handoff Criteria** | This packet validates with `RESULT: PASSED`, the operator answers Q1 to Q7, and a later build can scaffold the mode from this reference map without a second research pass. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the design, rule inventory, wiring plan and phased plan for one private local sk-code surface, described as the "sk-code TRANSCRIBER surface". It names the files it will read, the rules that move, where they move from, how the four runtimes see it, and the validators and routing probes that prove it.

It does **not** create the mode, edit `app/AGENTS.md`, `CONTRIBUTING.md`, any skill reference, the 059 loop scripts, any runtime link, `~/.zshrc` or the shared Skilled checkout. The A. Nobel project and the Skilled repo are read only. No file is staged or committed.

**Dependencies**:

- `075-sk-code-alignment` Track A, the generic Swift surface in the shared Skilled repo (`sk-code-skilled`), which the Skilled Transcriber Swift rules point at instead of restating.
- `074-flatten-app-layout` and `078-fork-rebrand-and-sponsor-removal`, which move the four packages from `muesli-app/native/` to the `app/` root, rename the folder to `app/`, name the product Skilled Transcriber and update every path reference, so detection markers cover the settled `app/` paths.
- `076-retire-upstream-repin`, which reduces `scripts/fork.sh` to `status`, `build` and `install` and retires the pin and merge flow the mode must not describe.
- `073-prerelease-version-renumber`, which starts every changelog at `0.1.0.0`.
- `061-component-library`, the token tiers, component tiers, render sheet and design-system convention suite the UI reference points at.
- `059-ui-ux-improvement-loop` scripts, the filtered gate and the land checks the testing and land references document.
- `072-app-docs-to-skill-references`, which decides which app documents become skill references and which stay in place.
- The Skilled checkout at `~/MEGA/Development/Skilled`, read only for this packet.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Operator Request (verbatim, 2026-12-14)

> "when all is done, we want to create a sk-code-muesli but it needs to be a local mode like sk code webflow as seen in anobel folder on this macbook"

### New Operator Decisions (verbatim, 2026-12-14)

> "Skilled Transcriber will be the name of our app."

> "when we renamed we should also rename muesli-app folder to /app"

> "And ofcourse update all path references"

The product is Skilled Transcriber, its short label is Transcriber and its CLI is `skilled-transcriber`; the bundle ID, the `muesli-cli` binary, the skill name and the repository names stay open (078 Q2 to Q5). The app folder becomes `app/` with every path reference updated in 074 and 078, and the packages are flattened under it. This packet therefore proposes the local mode name `local-skilled-transcriber` under the frontmatter-equals-folder rule, with the earlier `local-muesli` and `sk-code-muesli` names kept in Q1 for the operator to decide. Future-state paths in this packet use `app/` and `local-skills/local-skilled-transcriber/`; the measured local-webflow block keeps its own paths.

### Reference (read only)

`~/MEGA/Development/Websites/A. Nobel & Zn./local-skills/local-webflow`, a private local skill the operator built for the A. Nobel project. It declares itself the "sk-code WEBFLOW surface" (`SKILL.md:3`), carries no executable process (read-only tools, `SKILL.md:4`), and reaches the shared `sk-code` hub through the advisor and surface detection, not through any hub file.

### Problem Statement

This repository has a second body of code beside the meeting-library operator skill: the Skilled Transcriber app under `app/` (read today at `app/`), its Swift packages, its build, test gate, install and land procedure, the 061 component library, the 059 loop scripts and the repo's Python and shell scripts. Its rules live scattered across `app/AGENTS.md` (292 lines), `app/CONTRIBUTING.md`, `app/fork/code-conventions.md`, the 059 scripts, the skill references and the history file. sk-code now owns generic code standards, and 075 Track A adds generic Swift to `sk-code-skilled`, but sk-code owns nothing Skilled Transcriber-specific: the design system tokens and settings rules, the filtered gate and its checkers, the `fork.sh` build and install procedure, the forbidden paths and the catalog/playbook/changelog alignment.

Phase 13 worked around the gap with a repo-local document (`app/fork/code-conventions.md`), and 075 plans to replace that with a pointer to Skilled. A local sk-code surface gives the Skilled Transcriber rules the same architecture A. Nobel gave its Webflow rules: one private skill folder, read-only evidence, discovered by the advisor and detected ahead of the SKILLED fallback by the hub.

### Purpose

Design the `local-skilled-transcriber` mode from the local-webflow pattern, with citations: how local-webflow is structured and wired, what the Skilled Transcriber mode should carry, which existing rules move into it and which stay, how each runtime here finds it, and a phased plan that waits for 075 Track A, 074, 076 and 078 before scaffolding.

### What This Packet Deliberately Does Not Decide

The name (`local-skilled-transcriber`, `local-muesli` or `sk-code-muesli`) and whether the generic Swift rules live in Skilled or only locally are open questions Q1 and Q2 (section 7). The proposed default for both is stated and derived from the wiring contract, not assumed as final. Under the new product name Skilled Transcriber, the recommendation is `local-skilled-transcriber`: it starts with `local-`, equals its folder and satisfies the `sk-create-skill` frontmatter-equals-folder rule (`SKILL.md` `name` must equal the folder name).
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior: how local-webflow works

Read on 2026-12-14, read only, nothing edited or installed.

#### Structure

`local-skills/local-webflow/` in the A. Nobel project holds:

```text
SKILL.md                  name: local-webflow, "sk-code WEBFLOW surface", allowed-tools [Read, Bash, Grep, Glob], version 1.1.3.0
README.md                 at-a-glance, how routing works, FAQ, verification, related documents
graph-metadata.json       skill_id local-webflow, family sk-code, surface_detection, edges, domains, intent_signals
references/               workflow-implement.md, workflow-debug.md, workflow-verify.md, css/, html/, javascript/, implementation/, performance/, deployment/, debugging/, verification/, shared/, animation/
assets/                   checklists (webflow-debugging-checklist.md, webflow-verification-checklist.md), patterns/, templates/, scripts/, integrations/, animation/
changelog/                README plus v1.0.0.0.md through v1.1.3.0.md
manual-testing-playbook/  manual-testing-playbook.md plus four category folders (13 routing scenarios WF-001 to WF-013)
benchmark/                reports/README.md plus two dated runs (2026-07-10--router-mode-a--router, 2026-07-10--live-mode-b--live)
```

It has no `ROUTER.md`, no `leaf-manifest.json`, no `description.json` and no `scripts/` folder. Its machine routing lives in `SKILL.md` section 2b (`SKILL.md:55-219`), a fenced python block with `DEFAULT_RESOURCE`, `INTENT_SIGNALS` and `RESOURCE_MAP`. Its `SKILL.md` section 2 is the human reference map (`SKILL.md:24-53`), and the line for the workflow trio says no root-level trio is assumed (`SKILL.md:53`), while `references/workflow-implement.md` (v2.1.1.0), `workflow-debug.md` and `workflow-verify.md` still sit at the references root. The shared Skilled copies are now v2.1.7.0 (`workflow-implement.md:9`) and v2.2.8.0 (`workflow-verify.md:9`), so the local copies have drifted. The Skilled Transcriber mode should not copy that drift.

#### Wiring

1. **Private skill folder.** The skill lives in the project's own `local-skills/` folder and is tracked in that project's git repo (observed: `git ls-files local-skills` in A. Nobel lists `local-skills/local-webflow/...`). Its folder name starts with `local-`.
2. **One gitignored symlink in the shared skills root.** `~/MEGA/Development/Skilled/.skilled/skills/local-webflow` is a symlink to `~/MEGA/Development/Websites/A. Nobel & Zn./local-skills/local-webflow`. The Skilled `.gitignore:233` ignores `/.skilled/skills/local-*`, so the link never dirties the Skilled repo. The pre-commit private-skill gate refuses a staged `local-*` path under the skill roots (`.skilled/scripts/git-hooks/README.md:24`), so a private skill cannot be published by accident.
3. **Trusted root environment variable.** `~/.zshrc:75` sets `SPECKIT_PRIVATE_SKILL_ROOTS` to two folders, one under `Obsidian Plugin/local-skills` and one `A. Nobel & Zn./local-skills`. Without the containing folder in that variable, advisor scans skip the link (`sk-code/README.md:173`, `private-skill-containment.md:22`). The launcher forwards the variable to its daemon child (`private-skill-containment.md:24`), so a daemon started without it skips every private skill.
4. **Runtime symlinks in the project.** A. Nobel's `.claude`, `.opencode`, `.pi`, `.vibe`, `.codex`, `.cursor` and `.devin` are symlinks to the shared Skilled checkout, and `.skilled` points at `Skilled/.skilled`. Skilled's `.claude/skills`, `.opencode/skills` and `.pi/skills` are symlinks to `../.skilled/skills` (`Skilled/.claude/skills`, `.opencode/skills`, `.pi/skills`). So the single `local-webflow` symlink in `.skilled/skills` reaches Claude Code, OpenCode and Pi automatically. Vibe is the exception: `Skilled/.vibe/skills` is a generated directory of per-skill links, the generator leaves out a top-level `local-*` source and preserves an existing `local-*` link rather than pruning it (`.vibe/SYNC.md:49`, `:102`), and A. Nobel has no `local-webflow` link in `.vibe/skills` (observed). Mirroring A. Nobel exactly leaves Vibe without the mode.
5. **Advisor identity and detection block.** `graph-metadata.json` names `skill_id: local-webflow`, `family: sk-code`, `category: frontend`, and a top-level `surface_detection` with `label: WEBFLOW`, `role: specific`, `pathMarkers: ["src/0_html/", "src/1_css/", "src/2_javascript/", "nobel_assets/"]` and `contentMarkers: ["--vw-"]` (`graph-metadata.json:3-11`). Its `edges.siblings` names `sk-code` at weight 0.5 with the context "frontend evidence applied by the generic code implementation workflow" (`:15-21`).

#### Routing

- **Direct advisor route.** The local advisor scores a prompt against `domains` and `intent_signals` in `graph-metadata.json` and returns `local-webflow` directly; no other skill detects, bundles or projects its routing map (`README.md:69-77`). Observed: `skill-advisor.cjs advisor_recommend` on the prompt "implement a webflow frontend component in src/2_javascript" returned `local-webflow` first (score 0.660879, confidence 0.8939), with `sk-code` second (0.612504).
- **sk-code surface detection.** `sk-code`'s registry declares that a skill outside the hub whose `graph-metadata.json` names family `sk-code` and carries `surface_detection` is always a specific surface (`Skilled/.skilled/skills/sk-code/mode-registry.json:20`). Detection tries the hub's own specific surfaces, then outside skills sorted by `skill_id`, then the single SKILLED fallback (`stack-detection.md:57-75`). The external block rules are in `stack-detection.md:92-130`; the skill-root metadata check skips `local-*` folders, so the block is checked by hand (`:112-128`).
- **Workspace hint and per-file labels.** The OpenCode plugin `declaredSurfaces` reads hub `surfaceDetection` blocks and the trusted `local-*` links' `graph-metadata.json` frames (`Skilled/.opencode/plugins/system-skilled-advisor.js:806-838`), and `detectWorkspaceSurface` returns the first matching label as the `surfaceHint` sent to the advisor (`:862-885`, `:1278`). `sk-code-quality`'s `quality-gate.cjs` labels each changed file through the same declarations (`stack-detection.md:134-143`).
- **Observed nuance.** A direct `compiled-route.cjs --hub sk-code --prompt "update the webflow css animation and javascript in src/2_javascript"` probe from the A. Nobel root returned only `sk-code-frontend`, with and without `--surface-hint WEBFLOW`. The advisor route and the workspace surface hint are the observed working path; phase 4 of the plan verifies the exact reader that must return TRANSCRIBER for a Swift change here.
- **No hub edit.** Adding a private surface needs no change to `sk-code/SKILL.md`, `mode-registry.json`, `hub-router.json` or `leaf-manifest.json`; the hub's files never name it (`sk-code/README.md:166-181`). `SKILL.md:39-53` still lists exactly three hub surfaces, and `SKILL.md:120` keeps one `graph-metadata.json` per hub.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope (this packet)

- The seven documents of this packet: the request and reference, the local-webflow study with citations, the proposed local mode and its reference map, the migration table, the wiring plan, the phased plan, the first tasks, the checklist, the acceptance criteria and the open questions.

### Out of Scope (this packet)

- Creating `local-skills/local-skilled-transcriber/` or any file in it.
- Editing `app/AGENTS.md`, `app/CONTRIBUTING.md`, `app/fork/code-conventions.md`, any skill reference, any 059 script or any app source.
- Editing the Skilled checkout, adding any symlink, editing `~/.zshrc` or changing `SPECKIT_PRIVATE_SKILL_ROOTS`.
- Editing the A. Nobel project, staging or committing anything.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `specs/system/010-app-fork-improvements/077-sk-code-muesli-local-mode/spec.md` | Create | This specification |
| `.../077-sk-code-muesli-local-mode/plan.md` | Create | The phased plan and owner |
| `.../077-sk-code-muesli-local-mode/tasks.md` | Create | Concrete first tasks with checks |
| `.../077-sk-code-muesli-local-mode/checklist.md` | Create | The working checklist |
| `.../077-sk-code-muesli-local-mode/acceptance-criteria.md` | Create | The closure gate |
| `.../077-sk-code-muesli-local-mode/description.json` | Create | Packet descriptor |
| `.../077-sk-code-muesli-local-mode/graph-metadata.json` | Create | Graph record |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:proposed-mode -->
## 4. PROPOSED LOCAL MODE: `local-skills/local-skilled-transcriber/`

### 4.1 Name and path

Mirror A. Nobel: the folder sits in the project's `local-skills/` folder and is tracked there. The wiring convention requires the folder name (and the `SKILL.md` frontmatter `name`, which must match the folder name, `sk-create-skill/SKILL.md:143-146`) to start with `local-`, because private-skill discovery only follows top-level `local-*` entries (`private-skill-containment.md:22`) and the skill-root metadata check skips `local-*` folders (`stack-detection.md:112`). The default is therefore `local-skills/local-skilled-transcriber/` with `name: local-skilled-transcriber` and the description "sk-code TRANSCRIBER surface: ...". `local-skilled-transcriber` is the recommendation because it starts with `local-` and matches the new product name; `local-muesli` is the old proposed name and `sk-code-muesli` remains the informal name, and either disk name would need the containment rule and runtime discovery changed (Q1).

### 4.2 Proposed structure

```text
local-skills/local-skilled-transcriber/
├── SKILL.md                     contract, detection markers, reference map, SMART ROUTING 2b, non-negotiables
├── README.md                    at-a-glance, how routing works, FAQ, verification, related documents
├── graph-metadata.json          skill_id local-skilled-transcriber, family sk-code, surface_detection TRANSCRIBER, edges.siblings sk-code
├── references/
│   ├── workflow-implement.md    same shared doctrine as sk-code (symlink or pointer, not a stale copy)
│   ├── workflow-debug.md
│   ├── workflow-verify.md
│   ├── swift/
│   │   └── skilled-transcriber-swift.md      Skilled Transcriber Swift specifics; generic Swift points at sk-code-skilled from 075 Track A
│   ├── swiftui/
│   │   ├── design-system.md     MuesliTheme tokens, rem, dark-only, Raycast mapping, fonts
│   │   ├── components.md        061 token/atom/molecule/organism tiers, action panel, settings rows, list rows
│   │   └── settings-and-finite.md  settings definitions, MuesliSettingControl, Finite Settings UI and voice
│   ├── testing/
│   │   ├── swift-testing.md     swift-testing conventions, fixtures, no network
│   │   ├── gate.md              TEST_FILTERS, 059 gate.sh queue and flake rerun, build ok line
│   │   └── screenshots.md       MUESLI_SCREENSHOT_RENDER=1, synthetic CFFIXED_USER_HOME, render sheet
│   ├── build-and-land.md        fork.sh status/build/install, LocalVQE, xcodebuild/App Intents, status.sh, land, install rules
│   ├── privacy.md               fixtures only, forbidden paths, telemetry, public repo boundaries
│   ├── docs-alignment.md        catalog, playbook, changelogs at 0.1.0.0, screenshots, checkers, DOCS line
│   ├── python-and-shell.md      repo script rules; points at sk-code-skilled Python and shell references
│   ├── app-internals.md         SQLite/data rules, Ask Meetings, recording lifecycle, Gemma evaluation builds
│   ├── debugging.md             gate log reading, flake rerun, build cache traps, muesli-cli ui inspection
│   └── verification.md          gate twice, build ok, three checkers, screenshots, manual playbook
├── assets/
│   ├── checklists/              skilled-transcriber-debugging-checklist.md, skilled-transcriber-verification-checklist.md
│   └── templates/               SwiftUI view, swift-testing suite, catalog entry, playbook scenario
├── changelog/
│   ├── README.md
│   └── v0.1.0.0.md              first release per 073 (pre-release line)
├── manual-testing-playbook/
│   ├── manual-testing-playbook.md
│   └── <category>/              scenario files with ids MU-001 and up
└── benchmark/
    ├── README.md
    └── reports/
        └── README.md            run index; local-webflow has two dated run folders
```

The folder mirrors local-webflow's shape (SKILL.md with a machine-readable section 2b, references by domain, assets on demand, changelog, manual testing playbook, benchmark). It differs from a normal standalone skill class S (`sk-create-skill/SKILL.md:98-130`) by omitting `ROUTER.md`, `leaf-manifest.config.json` and `leaf-manifest.json`, because the private-skill checks skip `local-*` and local-webflow does the same. Phase 1 confirms whether any validator needs those files anyway.

### 4.3 Detection markers

Markers must be specific to this repository; a bare `.swift` marker would claim every Swift repository on this Mac because the skill link lives in the shared Skilled skills root and the advisor sees it from every project.

```json
"surface_detection": {
  "label": "TRANSCRIBER",
  "role": "specific",
  "pathMarkers": [
    "app/",
    "muesli-native/",
    "ai-elements-swift/",
    "cotypist-input-method/",
    "muesli-xcode/",
    "scripts/fork.sh"
  ],
  "contentMarkers": [
    "MuesliTheme",
    "muesliSettingDefinitions",
    "muesli-cli",
    "TEST_FILTERS"
  ]
}
```

- `app/` covers the settled `app/<package>` paths after 074 and 078 (today `muesli-app/native/<package>`); the package-name markers catch a path that omits the app folder, and `scripts/fork.sh` catches build work from the skill root.
- `.swift under muesli-native` is expressed as a path marker plus the content markers, not as a `.swift` extension marker.
- `family: sk-code` and `role: specific` are required for sk-code's shared detection to read the block (`stack-detection.md:92-111`); `label` `TRANSCRIBER` must differ from every hub label (SKILLED, FRONTEND, CI) and from WEBFLOW. It replaces the earlier `MUESLI` label with the product rename.
- `intent_signals` and `domains` must carry phrases a user actually types, such as "muesli app", "muesli view", "muesli theme", "muesli settings definition", "muesli fork build", "fork.sh install", "muesli screenshot render", "muesli gate", not the skill name repeated (`sk-create-skill/SKILL.md:87`).

### 4.4 Reference map

| Domain | What the reference holds | Source it distills |
|--------|--------------------------|--------------------|
| Swift style and quality | Skilled Transcriber file names (kebab-case), the `// MODULE: <Name>` three-line header, numbered `// MARK: - N.` dividers in files of 200 lines or more, comment exemptions, brand words, Objective-C and C form. Generic Swift style, quality standards, SwiftUI state and concurrency, and the checklist point at the shared Skilled Swift surface from 075 Track A instead of repeating it | `app/fork/code-conventions.md:57-171`, `:172-233`, `:234-279`; `013-code-conventions/spec.md`; 075 Track A `spec.md:285-311` |
| SwiftUI app patterns | Single Dark appearance; `MuesliTheme` semantic colors, spacing, radius and font tokens; `rem(_:)` zoom tokens; Inter through `MuesliTheme` and `AppFonts`; `design-system/styles/mapping.md` role map and `MuesliModeStyleTests`; the 061 token, atom, molecule and organism tiers; `SettingsRow`, `SettingsSectionHeading`, `SettingsNote`, list rows, action bar, action panel; component render sheet and `DesignSystemConventionTests` ratchet; settings definitions in `muesli-settings-definitions.swift`, `MuesliSettingControl(controller:id:)`, `SettingsPresentationCatalog`, `settingsModelAvailability`, `setSettingFromUI` and `applySetting`, `voiceRestriction`, `publicDiscovery` | `app/AGENTS.md:145-197`, `:199-227`, `:228-282`; `app/design-system/README.md`; `061-component-library/spec.md:65-106`; `061-component-library/research.md:406` |
| Testing conventions | swift-testing (`@Test`, `#expect`, `#require`, suites named after the file, fixtures not network); `TEST_FILTERS` in `scripts/fork.sh:133-330` (a new suite is added in the same commit); the filtered gate read from `TEST_FILTERS` (`059-ui-ux-improvement-loop/scripts/gate.sh:42`, `:109`, queue and lock at `:48-101`); flake rerun `--rerun`; the screenshot render harness (`MUESLI_SCREENSHOT_RENDER=1`, synthetic `CFFIXED_USER_HOME`, serialized suite, `SCREENSHOT-RENDER wrote N pictures`, opt-in outside the gate; `screenshot-reference-render-tests.swift:6-30`, `:70`, `:120`); the three checkers (catalog anchors, playbook scenarios, convention) and the convention ratchet (`059.../scripts/node-check.sh:30-31`, `:153-164`) | `app/AGENTS.md:3-66`, `:284-292`; `app/CONTRIBUTING.md:157-179`; 075 `spec.md:248-277` |
| Build, install and land | `fork.sh status`, `build`, `install` after 076; build runs from the copy under `~/Library/Caches/muesli-fork/src`; LocalVQE runtime completeness (`muesli_localvqe_runtime_is_complete`, no missing-runtime override for signed builds); xcodebuild/Shortcuts metadata path (`MUESLI_USE_XCODE_BUILD=1`, `xcodegen`); signed app verification (signature, bundle ID, `SUFeedURL` empty, settings, fork markers, Shortcuts metadata); `status.sh`; the land sequence (build, gate twice, checkers, docs, commit with body and Spec trailer, mirror); install rules (refuses while Skilled Transcriber runs, dated app and config backups, one-line undo, settings added only when unset; install only on the operator's yes and when nothing is recording; `INSTALL installed` or `INSTALL deferred <reason>` in the land note; installed binary must equal staged build) | `scripts/fork.sh:12-19`, `:133`, `:450`, `:717`, `:761-764`; `app/fork/README.md:135-167`; `app/AGENTS.md:3-37`, `:67-91`; `059.../goal.md:50-51`; `059.../scripts/node-check.sh:288-315`; `references/history-and-open-items.md:179`, `:181` |
| Privacy rules | Fixtures only; never read `meeting-notes/`, `local-settings.json`, `config.json` or `~/Library/Application Support/Muesli`; never commit database files, private transcripts or query results with user content; synthetic fixtures for tests and provider requests; no real meeting content, names or email addresses in tracked files, screenshots or commits; telemetry anonymous and off the production channel for dev builds; test databases in temp support folders | `AGENTS.md:13-35`; `SKILL.md:82-88`; `app/AGENTS.md:92-109`, `:38-44`; `app/CONTRIBUTING.md:104-123`; `059.../spec.md:132`; `075.../tasks.md:179-180` |
| Docs alignment | One catalog entry per behavior with anchored file and symbol, one playbook scenario per entry, both checkers at baseline (`check_catalog_anchors.py`, `check_playbook_scenarios.py`); changelog bullet per change in the skill `changelog/` and the app `app/changelog/`, both pre-release lines from `0.1.0.0` per 073; screenshot reference set and `app/assets/screenshots/screens/index.md` when a page changes; README, ARCHITECTURE, skill references, `USER-GUIDE.md` and `DOCS` line alignment; 072 app-docs-to-skill-references targets | `073.../spec.md:60`, `:261`, `:291`; `059.../goal.md:50`; `059.../scripts/node-check.sh:153-164`, `:195-223`; `app/fork/README.md:98`, `:212-213`; `072.../spec.md` |
| Python and shell for repo scripts | Point at `sk-code-skilled`'s Python and shell references and checklists; Skilled Transcriber header forms (`# MODULE:` / `# COMPONENT:`), `shellcheck`, the `set -euo pipefail` decision 013 left open, and the 075 Track B audit scope (root `scripts/`, `app/scripts/`, `app/fork/conversion/`). No copy of the generic rules | `075.../spec.md:242-243`, `:312-327`; `app/fork/code-conventions.md:191-233` |

### 4.5 Workflow doctrine

The mode is read-only evidence (`allowed-tools: [Read, Bash, Grep, Glob]`, as local-webflow `SKILL.md:4`), not a worker. Its implement, debug and verify phases are the shared `sk-code` doctrine in `sk-code/shared/references/workflow-implement.md`, `workflow-debug.md` and `workflow-verify.md`. Unlike local-webflow's stale copies, `local-skilled-transcriber` should link or point at that single shared source so the doctrine stays one file per phase (`sk-code/SKILL.md:151`). `SKILL.md` section 2b maps intents (`IMPLEMENTATION`, `CODE_QUALITY`, `DEBUGGING`, `VERIFICATION`, `TESTING`, `BUILD_AND_LAND`, `UI_DESIGN_SYSTEM`, `SETTINGS`, `PRIVACY`, `DOCS_ALIGNMENT`, `LANGUAGE_STANDARDS`) to the Skilled Transcriber references above.

### 4.6 Manual testing playbook, changelog, benchmark and graph metadata

- **Manual testing playbook:** its own `manual-testing-playbook/manual-testing-playbook.md` and category folders, in local-webflow's shape, with scenarios that check routing (a Skilled Transcriber Swift prompt routes to TRANSCRIBER and loads the right reference), detection markers in a workspace, and the verification checklists (fixtures only, gate, build, checkers).
- **Changelog:** `changelog/v0.1.0.0.md` as the first entry on the pre-release line, with `changelog/README.md`, identity phrases, `version` key and a shape check with `check_changelog_shape.py`, per 073. Local-webflow starts at v1.0.0.0; this mode follows 073's `0.1.0.0` rule instead. `SKILL.md` frontmatter version equals the newest entry.
- **Benchmark:** local-webflow has `benchmark/reports/README.md` and two dated run folders (`2026-07-10--router-mode-a--router`, `2026-07-10--live-mode-b--live`). The mode carries the same layout (`benchmark/README.md`, `benchmark/reports/README.md`, dated `<YYYY-MM-DD>--<subject>--<variant>` folders) and records the phase 4 routing run there.
- **Graph metadata:** `schema_version: 2`, `skill_id: local-skilled-transcriber`, `family: sk-code`, `category: app`, `surface_detection` as in 4.3, `edges.siblings` naming `sk-code` (weight 0.5), `domains`, `intent_signals`, `derived.trigger_phrases`, `key_topics`, `key_files`, `source_docs`, `entities` and `causal_summary`, mirroring local-webflow `graph-metadata.json:1-110`.
<!-- /ANCHOR:proposed-mode -->

---

<!-- ANCHOR:migration -->
## 5. WHAT MOVES INTO THE MODE AND WHAT STAYS

The rule is one source per rule: a rule that the mode owns is written once in the mode, and the old document keeps a pointer or only its non-code content. Nothing here is edited by this packet; the table is the phase 2 work list.

| Source today | Moves into the mode | Stays where it is |
|--------------|---------------------|-------------------|
| `app/AGENTS.md` | Build caches and SwiftPM scratch rules (`:3-33`), App Intents/xcodebuild build path (`:34-37`), documentation and commit conventions that are code-work rules (`:38-44`, DCO pointer), parallel dev lanes (`:45-66`), LocalVQE runtime (`:67-91`), SQLite/local data rules (`:92-109`), Ask Meetings rules (`:110-144`), typography and design system (`:145-197`), native UI and recording lifecycle (`:199-227`), Finite Settings UI and voice (`:228-282`), Gemma evaluation builds (`:284-292`) | A short app contract pointing at `local-skilled-transcriber` for the code rules, the app's architecture and database-schema pointers, and the legal notices (LICENSE, NOTICE, DCO) which stay byte-identical |
| `app/CONTRIBUTING.md` | Local development build requirements and commands (`:7-103`), telemetry rules (`:104-123`), release signing and LocalVQE notes (`:125-141`), SwiftPM cache (`:143-155`), test commands (`:157-179`) | Contributor legal and community contract: Pull Requests (`:180-189`), Contribution License (`:191-204`), DCO (`:206-235`), AI-Assisted Contributions (`:237-250`) |
| 059 loop scripts | Filtered gate mechanics from `gate.sh` (`:42`, `:48-127`: TEST_FILTERS read, one-gate lock and queue, flake rerun log, `gate exit=` line) into `references/testing/gate.md` and `verification.md`; checker baselines and ratchet ceilings from `node-check.sh` (`:30-31`, `:153-164`) into `testing` and `docs-alignment`; land checks (`:288-315`: two GATE logs, mirrored commit, INSTALL line, installed binary equals staged build) into `build-and-land.md`; `DOCS` line and change-set rules (`:217-256`) into `docs-alignment.md` | The loop-specific code stays in the 059 packet (`child_round`, verdict parser, node graph checks, seed/design/land subcommands, `goal.md` and `loop.md`). The scripts remain the runnable implementation; the mode documents their rules and names them as commands |
| `references/` of `sk-muesli-meetings` | No meeting-library procedure moves. The mode's `privacy.md`, `verification.md` and `build-and-land.md` cite the developer-facing facts: app at `/Applications/Muesli.app`, bundled CLI at `/Applications/Muesli.app/Contents/MacOS/muesli-cli` (not on `PATH`), `muesli-cli ui` inspection, `scripts/status.sh`, backup-before-write, forbidden paths and `meeting-notes/` | All operator procedure stays in `SKILL.md`, `ROUTER.md` and `references/*.md` (filing, recaps, templates and vocabulary, data model, improving meetings, CLI capabilities, system map, history). The local mode links to them as read-only sources and never restates meeting-library steps |
| `app/fork/code-conventions.md` | The Skilled Transcriber Swift, Objective-C/C, Python, shell and file-name rules (`:57-279`) review into the mode's Swift and language references; after 075 Track B the generic parts point at `sk-code-skilled` and the file becomes a pointer (075 `spec.md:323`) | The conversion-specific sections that die with the repin tooling (`:280-310` "what is never touched" tied to upstream merges) are retired by 076, not moved; the file shrinks to a pointer to the mode and the Skilled Swift surface |
| App docs and design-system docs | `app/design-system/README.md` and `styles/mapping.md` remain the visual reference; the mode's `design-system.md` links them and states the engineering rules (tokens, `rem`, dark-only, tests). 072 decides the 8 moved / 48 deleted app docs | The design-system visual reference, `ARCHITECTURE.md`, `database-schema.md`, `app/README.md`, the feature catalog and the playbook stay app/skill docs; the mode points at them |

What never moves: `LICENSE`, `NOTICE`, `DCO`, attribution lines, meeting data, the operator's `local-settings.json`, `config.json`, `meeting-notes/` and `~/Library/Application Support/Muesli`. The mode is read-only evidence, so it carries rules and pointers, not app code or copies of the scripts.
<!-- /ANCHOR:migration -->

---

<!-- ANCHOR:wiring -->
## 6. WIRING PLAN

This repository's runtime links, observed on 2026-12-14:

```text
.skilled  -> ~/MEGA/Development/Skilled/.skilled
.opencode -> ../../.opencode     (skills -> /Users/.../Skilled/.opencode/skills -> ../.skilled/skills)
.pi       -> ../../.pi           (skills -> /Users/.../Skilled/.pi/skills -> ../.skilled/skills)
.vibe     -> ../../.vibe         (-> /Users/.../Skilled/.vibe, whose skills is a generated link directory)
.claude   absent at this root    (outer AI Systems/.claude/skills -> /Users/.../Skilled/.claude/skills -> ../.skilled/skills)
```

Steps to wire the mode (phase 3, not this packet):

1. **Create the folder under the repo:** `local-skills/local-skilled-transcriber/` at this repository root, tracked like A. Nobel's `local-skills/local-webflow` (observed tracked in git). Its tracked files carry no meeting content, no email addresses and no colleague names (`AGENTS.md:35`); a checklist row and the public-repo scan guard that.
2. **Add the gitignored link in the shared skills root:**
   `ln -s "~/MEGA/Development/AI Systems/AI Systems/Muesli Meeting Transcriptions/local-skills/local-skilled-transcriber" "~/MEGA/Development/Skilled/.skilled/skills/local-skilled-transcriber"`.
   The link is ignored by `Skilled/.gitignore:233` (`/.skilled/skills/local-*`), which is exactly how `local-webflow` is linked (observed). The Skilled working tree stays clean, and the private-skill pre-commit gate refuses any staged `local-*` path.
3. **Trust the root for advisor processes:** append this repo's `local-skills` folder to `SPECKIT_PRIVATE_SKILL_ROOTS` in `~/.zshrc:75`, keeping the two existing roots. Without it, the advisor skips a link whose target is outside the skills root (`sk-code/README.md:173`, `private-skill-containment.md:22-24`). Open a new shell or restart the advisor daemon; the launcher forwards the variable to the daemon child (`private-skill-containment.md:24`). Then refresh with `node .skilled/bin/skill-advisor.cjs skill_graph_scan --trusted` and smoke-test `advisor_recommend` (`sk-create-skill/SKILL.md:88-90`).
4. **Runtime visibility:**
   - **Claude Code:** `.claude/skills` at the shared Skilled root points at `../.skilled/skills`, so `local-skilled-transcriber` appears once the symlink exists. This repo has no root `.claude` link; if Claude Code is run from this root, add `.claude -> ../../.claude` as A. Nobel did (`.claude -> Skilled/.claude`), or rely on the outer `AI Systems/.claude/skills` link which resolves to the same directory.
   - **OpenCode and Pi:** `.opencode/skills` and `.pi/skills` resolve to `Skilled/.opencode/skills` and `Skilled/.pi/skills`, both symlinks to `../.skilled/skills`. No extra link is needed.
   - **Vibe:** `.vibe/skills` is generated. `sync-runtime-mirrors` leaves out a `local-*` source and preserves an existing `local-*` link without pruning it (`.vibe/SYNC.md:49`, `:102`). A. Nobel's `.vibe/skills` has no `local-webflow` link (observed), so mirroring A. Nobel leaves Vibe without the mode. If Vibe must see it, add the preserved link `Skilled/.vibe/skills/local-skilled-transcriber -> ../../.skilled/skills/local-skilled-transcriber` once (Q4).
   - **No `.codex`, `.cursor` or `.devin` link exists at this repo root** (observed); nothing to change there.
5. **Graph metadata:** `family: sk-code`, `surface_detection` label `TRANSCRIBER`, role `specific`, markers from 4.3. The skill-root metadata check `ci-skill-root-metadata.cjs` skips `local-*` folders (`stack-detection.md:112`; `sk-code/README.md:166-176`), so the block is checked by hand against `stack-detection.md:92-130`.
6. **Routing proof:** a routing test that shows (a) `advisor_recommend` returns `local-skilled-transcriber` for a Skilled Transcriber Swift prompt, (b) the workspace surface hint and `quality-gate.cjs --explain` label a Skilled Transcriber Swift file TRANSCRIBER ahead of SKILLED, and (c) `sk-code` loads the mode's resources for a change under `app/`. The observed `compiled-route.cjs` probe nuance (section 2) is checked in the same test rather than assumed.
<!-- /ANCHOR:wiring -->

---

<!-- ANCHOR:requirements -->
## 7. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The packet quotes the operator request and names the read-only reference path |
| REQ-002 | The packet states how local-webflow is structured and wired, with file:line citations to its SKILL.md, graph-metadata.json, README.md, the Skilled symlink and ignore rule, SPECKIT_PRIVATE_SKILL_ROOTS, the runtime links, and the sk-code external-surface contract |
| REQ-003 | The packet proposes the local mode's path, structure, detection markers (native and flattened paths, `.swift` under the packages, `scripts/fork.sh`), reference map (Swift, SwiftUI, testing, build/install/land, privacy, docs alignment, Python/shell), workflow doctrine, playbook, changelog at 0.1.0.0, benchmark and graph metadata |
| REQ-004 | The packet lists what moves into the mode from app/AGENTS.md, CONTRIBUTING.md, the 059 loop scripts, the skill references and code-conventions, and what stays, with citations |
| REQ-005 | The packet gives the wiring plan for this repo's `.claude`, `.opencode`, `.pi`, `.vibe` and the absent runtimes, mirroring A. Nobel, including the symlink, the trusted-root variable and the Vibe exception |
| REQ-006 | The packet phases the work: wait for 075 Track A, 074 and 076; scaffold; migrate; wire and route; validate with skill validators and a routing test; docs; owner DeepSeek in every phase, with concrete first tasks |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-007 | The open questions cover the name (`local-skilled-transcriber`, `local-muesli` or `sk-code-muesli`) under the frontmatter-equals-folder rule and whether generic Swift rules live in Skilled or only locally, with proposed defaults |
| REQ-008 | Every citation is to a file and line read on 2026-12-14, and observations distinguish confirmed readings from inference |
| REQ-009 | This packet validates with `RESULT: PASSED` and changes nothing outside its own folder |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 8. SUCCESS CRITERIA

- **SC-001**: A reader can state how local-webflow reaches the advisor and sk-code from section 2 alone, naming the symlink, the env var, the runtime links and the graph-metadata block.
- **SC-002**: A reader can name every reference the Skilled Transcriber mode should carry and the source rule it distills, without a second research pass.
- **SC-003**: Every rule in the migration table has a destination or a reason to stay, and no meeting-library procedure is duplicated into the code mode.
- **SC-004**: The wiring plan names each runtime present here, the one symlink, the one env-var addition and the Vibe exception.
- **SC-005**: The phases and tasks are runnable after 075 Track A, 074 and 076 land, with DeepSeek as owner.
- **SC-006**: `validate.sh --strict` prints `RESULT: PASSED` and every acceptance criterion is `Met` or named not done.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 9. RISKS AND DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A `.swift` or generic folder marker claims Swift work in other repos | Wrong surface applied outside this project | Use only repo-specific path and content markers (4.3) and test in a non-Skilled-Transcriber workspace that the hint stays empty |
| Risk | The local link lives in the shared Skilled checkout and reaches every project on this Mac | Another repo sees TRANSCRIBER if markers are loose | The symlink is gitignored (`Skilled/.gitignore:233`); markers are Skilled Transcriber-specific; A. Nobel's `local-webflow` already sets this precedent |
| Risk | Generic Swift rules are duplicated between Skilled and the local mode | Drift, the exact cost 075 names | Q2 default: Skilled owns generic Swift; the mode points at it and keeps only Skilled Transcriber specifics |
| Risk | Workflow doctrine is copied and goes stale | The model applies an old implement/debug/verify contract | Symlink or point at the single shared `sk-code/shared/references/workflow-*.md`; local-webflow's v2.1.1.0 copies stand as a warning |
| Risk | The mode is created before 074 and 078 settle the tree | Markers and paths name `muesli-app/` or `native/` that disappears | Phase 0 waits for 074, 078, 075 Track A and 076; markers cover the settled `app/` shape |
| Risk | A tracked local skill carries a private name or meeting fact | The public repo boundary breaks | Fixtures only, roles never names, privacy checklist row and public-repo scan before commit |
| Risk | Editing `~/.zshrc`, the shared Skilled checkout or runtime links is a machine-global change | Affects other projects and sessions | Phase 3 is operator-approved; the symlink is the only Skilled-side write and is gitignored; the env change is one appended path |
| Risk | `compiled-route.cjs` does not emit the external surface by itself (observed) | The routing proof looks green while the hub route ignores the mode | Phase 4 tests the advisor recommendation, the workspace surface hint and the quality-gate file label, and records what each returns |
| Dependency | 075 Track A (Swift surface in Skilled) | The mode has no generic Swift target to point at | Phase 0 waits; Q2 names the fallback if Track A slips |
| Dependency | 074 flatten, 078 rename, 076 repin retirement | Paths and `fork.sh` commands change; product is Skilled Transcriber and folder is `app/` | Phase 0 waits and re-reads the tree before scaffolding |
| Dependency | 061 component library, 059 scripts, 073 changelog line, 072 docs decision | The UI, gate, changelog and docs references cite their outcome | Phase 2 reads the landed state; references point, not copy where those packets own the detail |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

| ID | Question | Why it matters | Proposed default |
|----|----------|----------------|------------------|
| Q1 | Should the mode name become `local-skilled-transcriber` (or a similar `local-*` name), or stay `local-muesli` or `sk-code-muesli`? | Private-skill discovery only follows top-level `local-*` links (`private-skill-containment.md:22`), the skill-root gate skips `local-*` (`stack-detection.md:112`), and `SKILL.md` `name` must equal the folder name (`sk-create-skill/SKILL.md:143-146`). Under the new product name Skilled Transcriber, a fresh `local-*` name matches the product and satisfies the frontmatter-equals-folder rule; the old `local-muesli` still carries the old product name | Recommend `local-skills/local-skilled-transcriber/`, `name: local-skilled-transcriber`, description "sk-code TRANSCRIBER surface: ...", and detection label `TRANSCRIBER`. Keep `sk-code-muesli` as the informal name only. If the operator keeps `local-muesli`, the frontmatter name must equal that folder exactly; if `sk-code-muesli` is wanted on disk, the containment rule, discoverer and runtime mirrors would all change, which is a Skilled change, not a local one |
| Q2 | Do the generic Swift rules (style, quality standards, SwiftUI state, concurrency, swift-testing) live in the shared Skilled `sk-code-skilled` surface (075 Track A) or only in this local mode? | Duplicating them means two authorities that drift; putting them only locally starves other Swift work | Skilled owns the generic Swift surface; `local-skilled-transcriber` points at it and keeps only Skilled Transcriber-specific Swift rules (banner, divs, file names, brand words, ratchet, project layout). If Track A slips, a temporary local reference carries the gap with a removal date |
| Q3 | Does the mode symlink or point at the shared workflow trio, or copy it like local-webflow? | Local-webflow's copies are at v2.1.1.0 while `sk-code/shared` is at v2.1.7.0/v2.2.8.0, already drifted | Symlink or point at `sk-code/shared/references/workflow-{implement,debug,verify}.md` (one source, per `sk-code/SKILL.md:151`); no forked copies |
| Q4 | Should Vibe get the mode? | `.vibe/skills` skips `local-*` sources and A. Nobel has no `local-webflow` link there (observed) | Mirror A. Nobel (Vibe without it) unless the operator uses Vibe for this repo; then add the preserved `local-skilled-transcriber` link under `Skilled/.vibe/skills` once |
| Q5 | Is `local-skills/local-skilled-transcriber/` tracked in this public repo or gitignored? | A. Nobel tracks its `local-skills/` (observed); this repo is public and carries no meeting content, names or emails (`AGENTS.md:35`) | Track it, with fixtures-only and privacy checks; it holds rules and pointers, no meeting data |
| Q6 | Does `app/AGENTS.md` become a pointer to the mode, or stay complete? | Two copies drift; the file is 292 lines and is read by app sessions today | After phase 2, slim it to a pointer plus app identity, architecture and database-schema pointers, and the legal notices; record the change in the timeline |
| Q7 | Does the mode ship a benchmark run with it, or only the benchmark layout? | Local-webflow has two dated runs; a routing run proves the mode routes | Create the layout in phase 1 and record one routing run from phase 4 in `benchmark/reports/<date>--routing--local/` |
<!-- /ANCHOR:questions -->
