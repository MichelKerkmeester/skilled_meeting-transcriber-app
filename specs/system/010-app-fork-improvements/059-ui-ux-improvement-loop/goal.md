---
title: "Goal: Graph loop for iterative Skilled Transcriber UI and UX improvement"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "ui ux improvement loop goal"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/059-ui-ux-improvement-loop"
    last_updated_at: "2026-12-18T21:00:00Z"
    last_updated_by: "recd-lane"
    recent_action: "Closed the packet as superseded, the loop never started"
    next_safe_action: "None in this packet"
    blockers: []
    key_files:
      - "loop.md"
      - "scripts/node-check.sh"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "loop-prepare-2026-12-12"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
# Goal: Graph loop for iterative Skilled Transcriber UI and UX improvement

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Bring every open Skilled Transcriber Raycast UI and UX item to a landed, reviewed state that matches the approved mockups, through a bounded graph loop of Opus medium designers and Opus medium design reviewers.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Loop: graph. Round cap: at most 1 round, because a graph runs in one round; each node iterates in its own child loop under nodes/, capped at 4 rotations per node and 3 for the final audit, so the whole run is bounded at 9 seeds, 36 node rotations, 9 lands, 1 real-window pass and 3 audit rotations. No-progress exit: when a child loop stops no_progress or capped, or an item fails and cannot pass its bar in this run, the graph stops blocked on that node and the open findings go to the operator as follow-ups; nodes that do not depend on it may still finish first. |
| D2 | Nodes and order: 050 Chat, 052 notes, meetings column and People, 058 transcriber-cli ui and 060 changelog tracking start at once (the 060 seed already runs in-session); the 053 tint designs after 050, 052 and 060 land; 054 shared search after the tint lands; 055 Dictionary, 056 Models and 057 Shortcuts after the search lands; real-window checks after every node lands, using 058; the final audit last. |
| D3 | Each node iteration: an Opus medium designer with sk-design loaded works in its own clone ~/transcriber-recovery/NNN with TRANSCRIBER_FORK_CACHE=~/Library/Caches/transcriber-fork-recovery-NNN, following ~/transcriber-recovery/mockups/DESIGNER-BRIEF.md; then an Opus medium design reviewer with sk-design loaded gives a verdict. Land as is closes the node, land after fixes loops back to the designer, rework reopens it. 058 uses an Opus medium implementer and an Opus medium reviewer, both with sk-code. 060 uses an Opus medium implementer with sk-doc and sk-code and an Opus medium reviewer with sk-doc, since neither is UI design review. |
| D4 | Models: workers are Opus medium. Opus medium is used only for the design reviewer and the final audit, under the standing approval for Skilled Transcriber UI review. No Opus xhigh or max. |
| D5 | Landing, one node at a time: git apply --check on nested main, scripts/fork.sh build, the filtered gate twice (a dictionary relay flake reruns its suite alone into a -flakes log), a changelog bullet in the pending release entry (skill changelog/, app transcriber-app/changelog/ once 060 creates it), feature catalogs and manual testing playbooks updated for changed behavior (root and transcriber-app/), SKILL.md, README.md, USER-GUIDE.md, references/ and transcriber-app/README.md aligned, code following sk-code, commit with a body and the node's Spec trailer, push nested, mirror to AI Systems, install only when transcriber-cli meetings list shows nothing recording. Never reset --hard; never stage the uncommitted DESIGN.md edit in the main tree. |
| D6 | Takeover: the loop takes over every node not landed when it starts. A node an in-session agent landed first passes its design item through its landed commit, and its land item still needs nodes/NNN/land.md with two passing GATE logs run on main and an INSTALL line; a node with work in its clone resumes from that clone in its seed item. 050 had landed as 85782c0 when this loop was drafted. |
| D7 | Convergence: the loop is done when every node's last review says land as is, every node has landed and the final whole-app Opus medium audit against the mockups finds no gap ranked above minor. |
| D8 | Design nodes write only their own clone and their own nodes/ folder, so they are declared non-mutating here and at most two run at once; land items, the real-window checks and the final audit write the shared tree or the installed app and run one at a time. |
| D9 | The land verify and the final audit check the doc obligations of D5 cheaply: a commit of the change adds a changelog bullet, or, for a node that landed before 060 (050 at 85782c0, 052 if it lands first), its landed commit is an ancestor of 060's land commit and 060's entry adds a bullet naming its screen, with no follow-up commit; app source changes come with transcriber-app/ catalog or playbook changes and skill script changes with root ones; every DOCS path the land or fix note names is touched by the change; the catalog anchor, playbook and sk-code convention checkers stay at or under 42, 0, 21 and 0. |
| D10 | Execution mode: :auto, chosen by the operator. The loop starts after the current in-session wave lands, with no approval step: the workflow checks the contract, pins it with rebind and runs round one. |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `node .skilled/skills/system-deep-loop/deep-loop/scripts/loop.cjs status --packet specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop` prints `"stop":"done"` with 20 of 20 items done.
- [ ] `bash specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/node-check.sh land NNN` exits 0 for 050, 052, 053, 054, 055, 056, 057, 058 and 060.
- [ ] The final audit child loop status prints `"stop":"done"` and its last audit note reads `GAPS blocker=0 major=0`.

Closure note, 2026-12-18 (recD lane): the packet closes as superseded by operator decision (Q001 in `decision-record.md`). These criteria are moot, not met, and stay unticked: the loop never started, the runner and the `nodes/` folders are absent at HEAD (ADR-004), and the vehicle was replaced by the parent Wednesday-queue loop and then by the 2026-12-17 UI wave lane convention (ADR-001), which produced the packets this loop planned. The frozen decisions above stand as the record of the draft; D4 is outranked by parent goal D10 (ADR-002).
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is VOLATILE. It is not part of the directive, it is not copied
into the objective, and it is expected to grow. Progress, evidence, deviations
and findings belong here.

### Progress

| Item | State | Evidence |
|------|-------|----------|
| Loop contract drafted | Done | `loop.cjs check` on the packet and on each nodes/ child prints ok true, observed 2026-12-12 in the old checkout. Not reproducible at HEAD: the runner and the nodes/ folders are absent (decision-record.md ADR-004) |
| Loop run | Superseded, never started | Closed as superseded 2026-12-18 in the recD lane, decision-record.md ADR-001. The lane convention of parent goal D10 produced the packets this loop planned |

### Deviations and findings

| Item | Note |
|------|------|
| Design node verify | The contract's child-loop verify is a status grep for done. The design items also pass when the node already landed, so the loop can take over nodes the in-session agents finish first (D6). The final audit keeps the plain status grep. |
| Review-first rotation | Each child rotation runs review before design, after a seed design. A design-first round would always end with findings and nothing fixed, which the runner reads as no_progress after round one. |
<!-- /ANCHOR:log -->
