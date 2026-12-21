---
title: "Decision Record: Phase 113: loop-finish-all-open-and"
description: "Operator decisions and their verbatim answers for this packet."
trigger_phrases:
  - "113-loop-finish-all-open-and operator decisions"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/113-loop-finish-all-open-and"
    last_updated_at: "2026-12-20T14:13:14.735Z"
    last_updated_by: "decision-record-writer"
    recent_action: "Recorded operator decisions"
    next_safe_action: "Review the recorded operator decisions"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "decision-record-writer"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Decision Record: Phase 113: loop-finish-all-open-and

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | Astra medium draws mockup boards for all four scopes: Veil overlay surfaces, Settings as a page, Header bar edit states and Sidebar after removals. | Mockup runs touch no code, so all four could run beside the lanes. | None | specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/loop.md |
| Q002 | Packet 119 permanently deletes the removed features' data (visual-memory, feedback-captures and their tables) on first launch, with no backup and no Trash. | Not stated. | None | specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/loop.md |
| Q003 | Add baseline skip lines for land-veil, land-118 and land-119 so the loop records them as verified. | Not stated. | none | loop.md baseline lines, loop-state.jsonl |
| Q004 | Allow one private mirror push past the mass-deletion gate for the Time Turner and Vidshots removal, that push only. | Not stated. | none | private mirror commit bc74efeb4, live-sync.txt record |
| Q005 | Run an Astra medium redesign lane for the six d1220 boards beside the serial 116 build, mockups only outside the repo, with a fresh Vibe review after. | Not stated. | none | builds/redesign-1221 work folder, loop item for the d1220 builds |
| Q006 | The Settings side nav and narrow header nav use the app's eight sections, with Models and Shortcuts as rows. | Not stated. | none | builds/redesign-1221 Settings and Widgets boards, loop item for the d1220 builds |
| Q007 | The agent skill folder is sk-cli-skilled-transcriber, because the agent drives the app through the CLI. The code skill stays sk-code-skilled-transcriber. | The operator said it is driven by CLI tooling. | The 2026-12-20 name sk-skilled-transcriber for the agent skill | verify.sh land-116 skill check, 116 child 006 plan |
| Q008 | The skill folders are sk-cli--skilled-transcriber and sk-code--skilled-transcriber with two hyphens after the prefix, while the SKILL.md name fields stay sk-cli-skilled-transcriber and sk-code-skilled-transcriber. | Not stated. | Q007, the single-hyphen agent skill folder sk-cli-skilled-transcriber | verify.sh land-116 skill check, 116 child 006 plan |
| Q009 | A full-width primary Start meeting button sits at the top of the sidebar on every page, starts a new meeting transcription in one click and turns into a live recording pill that opens the meeting. | The operator wants a prominent one-click way to start a meeting transcription, reachable from all pages. | none | open-findings.md 2026-12-21 11:08 entry, first app lane after land-116 |
| Q010 | Meeting detection fails three ways: no start prompt, wrong start prompts, and recording that continues after the call ends. | Not stated. | none | open-findings.md 2026-12-21 11:12 entry, detection app lane after land-116 |
| Q011 | The detection lane reproduces and fixes the failures with Google Meet in the browser and Slack huddles first. | Not stated. | none | open-findings.md 2026-12-21 11:12 entry, detection app lane after land-116 |
| Q012 | The loop is rebound to the reviewed contract whose land-116 check expects the double-hyphen skill folders. | Not stated. | none | verify.sh land-116, loop ledger rebind row 2026-12-21, scratch/review-21-answer.txt |
| Q013 | Milestones become achievements shown in Insights, and an unlock still opens a centred modal, restyled as an achievement card with a View in Insights action. | The operator wants the milestone popup to become part of an achievement system integrated into Insights. | none | open-findings.md 2026-12-21 12:38 entry, achievement app lane after land-116 |
| Q014 | The Star on GitHub and Buy Me a Coffee asks appear both at the unlock moment and on the achievement detail in Insights, read as the unlock modal since the modal stays. | Not stated. | none | open-findings.md 2026-12-21 12:38 entry, achievement app lane after land-116 |
| Q015 | An achievement unlock opens the centred modal restyled as an achievement card with star, coffee, View in Insights and Later, the Insights detail shows star and coffee too, and there is no toast. | Not stated. | none | open-findings.md 2026-12-21 12:38 entry, achievement app lane after land-116 |
| Q016 | Clicking a transcript speaker opens a people picker that assigns every line of that speaker by default, with a Just this line option, and reserved labels such as Others assign per line only. | The operator wants to assign people from the transcript. | none | open-findings.md 2026-12-21 12:50 entry, speaker app lane after land-116 |
| Q017 | The 2026-12-21 redesign boards are reviewed on the existing design review page as a new group, with Build, Maybe or Skip and a note per board, read back before the build lanes. | Not stated. | none | review page https://claude.ai/artifact/Ex6aZSeJwSeqUZSWUCCGyS picks collection, r1221 group |
| Q018 | Before the Codex originator rename in 116 child 007, one live Codex request with originator skilled-transcriber is sent on the operator's signed-in token and its response recorded. It returned HTTP 200, so the rename goes ahead. | Not stated. | none | lanes/originator-provider-test.md, identity-prompt.md, 116 child 007 |
| Q019 | Open Transcriber work runs at maximum parallelism, with Astra 6.3 medium implementing the designs and UI and feature lanes building beside the running identity lane. | Not stated. | none | lanes/wave1221 briefs and runner, lanes w120 to w127 |
| Q020 | After three fix rounds on the same symptom, w126 drops the standalone room-gone end so a closed tab only corroborates an end again. It keeps the quit-client, liveness, re-acquire, stale-read and duplex fixes. The closed-tab case waits for the operator live capture. | Not stated. | none | lanes/wave1221/w126-prompt.md round 4, packet 126 spec |
| Q021 | Work blocked by the Astra usage limit runs on Claude Opus at medium effort instead of waiting for the reset, so the six design lanes w120 to w125 moved to Opus medium at 18:47. | Not stated. | Q019, for lanes blocked by the Astra limit | lanes/wave1221/wave-run.sh opus engine, run-claude-lane.sh |
| Q022 | Opus medium is not used again after the batch of six design lanes started at 18:47. When each of those sessions ends, the lane continues on another engine. | Not stated. | Q021 | lanes/wave1221/opus-to-astra.sh |
| Q023 | Design and UI work that Opus would have taken goes to GPT-6.3 Astra at medium effort whenever Astra is available. | Not stated. | Q021 | lanes/wave1221/opus-to-astra.sh, wave-run.sh astra engine |
<!-- /ANCHOR:operator-decisions -->

---

<!-- ANCHOR:operator-answers-verbatim -->
## Appendix: Verbatim Operator Answers

Each appendix item uses the same id as its operator decision. The options are included so the record preserves the full offered choice set.

### Q001
<!-- source: claude:af811587-b0ef-4e68-8879-8227d0030be7:toolu_01JK6s76NJ4mxam5NsGofW3S:0 -->

Question:
```text
Which of today's design-heavy requests should Astra medium draw mockup boards for? They'd use the same flow as the 2026-12-19 batch: boards first, you pick, then a build lane. The mockup runs touch no code, so they can start now beside the lanes that are running.
```

Options:
```text
Veil overlay surfaces (Recommended)
Settings as a page
Header bar edit states
Sidebar after removals
```

Answer:
```text
Veil overlay surfaces (Recommended), Settings as a page, Header bar edit states, Sidebar after removals
```

### Q002
<!-- source: chat:af811587-b0ef-4e68-8879-8227d0030be7:permanent-delete-119 -->

Question:
```text
Packet 119 removes Time Turner and Vidshots: should their user data be backed up before removal?
```

Options: none

Answer:
```text
Btw for features were deprecating dont backup but permandelete
```

### Q003
<!-- source: claude:ba209267-9fb2-43ce-9307-7a9510f75776:toolu_01D1R3nttjBLoBA9BPNVMQrR:0 -->

Question:
```text
land-veil, land-118 and land-119 landed and were gated on integ before the loop took their baselines, so the loop refuses to record them as verified. Each one's verify passes now: land-veil says OK at head 98c2af91, land-118 says OK, and land-119 is waiting on its gate. Add three 'baseline: skip <item> because it landed and gated before its baseline was taken' lines to loop.md (same form as the ten skips you approved on 2026-12-19), rebind, and record all three?
```

Options:
```text
Add the three skips (Recommended)
Skip only veil and 118
Don't skip
```

Answer:
```text
Add the three skips (Recommended)
```

### Q004
<!-- source: claude:ba209267-9fb2-43ce-9307-7a9510f75776:toolu_01LztSjLF9MF2pUpjoGDVpX2:0 -->

Question:
```text
The private mirror push is blocked by gate:mass-deletion: it removes 108 tracked files (ceiling 100). Every path is part of the Time Turner and Vidshots removal: 58 Swift source and test files, the captures and screen-memory catalog and playbook pages, the vidshot pill component and 6 renders. Public already has these deletions (pushed as 367a8b18 and e9a0678d). Allow a one-push override with SPECKIT_ALLOW_MASS_DELETION=1 for this push only?
```

Options:
```text
Allow this one push (Recommended)
Don't push the private mirror
```

Answer:
```text
Allow this one push (Recommended)
```

### Q005
<!-- source: claude:cba13b33-af61-4590-8944-5bed49da6a9a:toolu_01XDMz4wrshzp4jofQ3sbXoz:0 -->

Question:
```text
Build-116 must run one child at a time, and app-code lanes would conflict with its renames. One parallel lane is safe: Astra medium designs the six d1220 boards that still need a design (the four 'maybe' boards, the wide Settings side nav, Widgets-Gallery). It writes mockups only, outside the repo, and a fresh Vibe session reviews them. Start it now?
```

Options:
```text
Start Astra redesigns (Recommended)
Also queue app fixes
Keep it serial
```

Answer:
```text
Start Astra redesigns (Recommended)
```

### Q006
<!-- source: claude:cba13b33-af61-4590-8944-5bed49da6a9a:toolu_01A12Ye7b1eP2SVVeuSX7RvN:0 -->

Question:
```text
The redesigned Settings boards show 6 sections (Models and Shortcuts as header buttons, plural Dictations). The app today has 8 sections (general, dictation, meetings, appearance, experimental, models, shortcuts, about). Which should the side nav use?
```

Options:
```text
8 sections, like the app (Recommended)
6 sections, like the boards
```

Answer:
```text
8 sections, like the app (Recommended)
```

### Q007
<!-- source: claude:cba13b33-af61-4590-8944-5bed49da6a9a:toolu_01EXqwWmzktWVwpSJ8sWt3hu:0 -->

Question:
```text
Rename the agent skill folder (the one that teaches an AI to run the app) from sk-skilled-transcriber to sk-cli-skilled-transcriber before child 006 builds it? The code skill stays sk-code-skilled-transcriber.
```

Options:
```text
sk-cli-skilled-transcriber (Recommended)
Keep sk-skilled-transcriber
```

Answer:
```text
sk-cli-skilled-transcriber (Recommended)
```

### Q008
<!-- source: claude:cba13b33-af61-4590-8944-5bed49da6a9a:toolu_012NCXWzSCgRPqnJupRd9TsW:0 -->

Question:
```text
The Agent Skills standard (used by Claude Code, OpenCode and Pi) and this repo's own name checker likely reject consecutive hyphens in a skill name, and the name must match its folder. Use sk-cli--skilled-transcriber and sk-code--skilled-transcriber anyway?
```

Options:
```text
Test first, then decide (Recommended)
Double dash anyway
Keep single dashes
```

Answer:
```text
Just folder name is enough tho
```

### Q009
<!-- source: claude:f84fc933-6df2-42f6-a6c2-ee872aa54849:toolu_011qtiCpge9NWhreCSemXKvP:0 -->

Question:
```text
Where should the always-visible 'Start meeting' button go? Today New meeting only shows in empty states and the Meetings page (Command-N). Whichever you pick, it starts a new meeting transcription in one click from any page, and while a meeting records it turns into a live pill with the timer that opens the meeting.
```

Options:
```text
Sidebar top (Recommended)
Page header, right side
Floating button, bottom right
```

Answer:
```text
Sidebar top (Recommended)
```

### Q010
<!-- source: claude:f84fc933-6df2-42f6-a6c2-ee872aa54849:toolu_01GHrRqez8QBPSocrtWBn3nu:0 -->

Question:
```text
What goes wrong with automatic meeting start and end detection? Pick all that apply. The code has detection for calendar events, call apps and mic or camera use, plus several end signals, so knowing the symptom tells the lane where to look.
```

Options:
```text
No start prompt
Wrong start prompt
Keeps recording after call
Stops too early
```

Answer:
```text
Keeps recording after call, Wrong start prompt, No start prompt
```

### Q011
<!-- source: claude:f84fc933-6df2-42f6-a6c2-ee872aa54849:toolu_01GHrRqez8QBPSocrtWBn3nu:1 -->

Question:
```text
Which call apps did you see it with?
```

Options:
```text
Google Meet (browser)
Zoom app
Slack huddle
Teams
```

Answer:
```text
Google Meet (browser), Slack huddle
```

### Q012
<!-- source: claude:f84fc933-6df2-42f6-a6c2-ee872aa54849:toolu_01SEetouC6hfBNaJH9fNQSUR:0 -->

Question:
```text
May I re-approve (rebind) the finish loop contract after the skill folder check change? The land-116 check in verify.sh now expects sk-cli--skilled-transcriber and sk-code--skilled-transcriber. An independent Vibe review passed every item with no flaws, but loop.cjs refuses a rebind for a protected-file change until you approve it.
```

Options:
```text
Approve rebind (Recommended)
Show me the diff first
```

Answer:
```text
Approve rebind (Recommended)
```

### Q013
<!-- source: claude:f84fc933-6df2-42f6-a6c2-ee872aa54849:toolu_01WRXNGrq8zeNRgWBZASXcsq:0 -->

Question:
```text
When someone reaches a milestone (like 200 meetings), what should they see? Today a centred modal pops up with Star on GitHub, Buy Me a Coffee and Later.
```

Options:
```text
Quiet toast (Recommended)
Keep the modal
No popup at all
```

Answer:
```text
Keep the modal
```

### Q014
<!-- source: claude:f84fc933-6df2-42f6-a6c2-ee872aa54849:toolu_01WRXNGrq8zeNRgWBZASXcsq:1 -->

Question:
```text
Where do the Star on GitHub and Buy Me a Coffee asks go?
```

Options:
```text
Achievement detail only (Recommended)
Toast and detail
Drop them
```

Answer:
```text
Toast and detail
```

### Q015
<!-- source: claude:f84fc933-6df2-42f6-a6c2-ee872aa54849:toolu_01DvYPfAGfaNnJ42j3E8pJ2p:0 -->

Question:
```text
For the achievement unlock, you picked 'Keep the modal' and 'Toast and detail' for the Star on GitHub and Buy Me a Coffee asks. Which did you mean?
```

Options:
```text
Modal plus detail (Recommended)
Toast plus detail
Modal and toast
```

Answer:
```text
Modal plus detail (Recommended)
```

### Q016
<!-- source: claude:f84fc933-6df2-42f6-a6c2-ee872aa54849:toolu_011oBudK1BSPGsDyFZjep2Qm:0 -->

Question:
```text
How should assigning a person from the transcript work? Clicking a speaker name (You, Others, Alex) would open a people picker with search and 'New person'. Note: 'Others' is today one channel for everyone remote, which the app refuses to name as one person.
```

Options:
```text
Speaker plus line (Recommended)
Whole speaker only
Per line only
```

Answer:
```text
Speaker plus line (Recommended)
```

### Q017
<!-- source: claude:f84fc933-6df2-42f6-a6c2-ee872aa54849:toolu_01TbZJrT4bRnkkK8CtmeGdSB:0 -->

Question:
```text
The 2026-12-21 redesign set (50 artboards over six boards: Templates-Clean, Settings-General, Settings-Narrow, Insights-Overview, Board-Loading, Widgets-Gallery) is drawn and Vibe-reviewed, but you haven't picked yet. How do you want to review it?
```

Options:
```text
Review page (Recommended)
Open the folder
Approve all as drawn
```

Answer:
```text
Review page (Recommended)
```

### Q018
<!-- source: claude:78ab0e4e-868f-4e39-8300-f33e0401dd4b:toolu_019pp2wyQvtstGQp41SX9XBX:0 -->

Question:
```text
Identity child 007 is blocked on one gate: proof that OpenAI accepts a renamed Codex originator ('muesli' to 'skilled-transcriber'). I tested it. The OpenAI authorize page accepts any originator value, even an invented one, and pi and cline already send their own originators ('pi', 'cline') to the same Codex backend every day. I have not sent a live request on your token. Accept this as the provider confirmation so the lane renames it?
```

Options:
```text
Accept, rename (Recommended)
Also run a live test
Keep 'muesli'
```

Answer:
```text
Also run a live test
```

### Q019
<!-- source: chat:78ab0e4e-868f-4e39-8300-f33e0401dd4b:d19c2f6c-ddf5-8150-be35-a253e3e00a06 -->

Question: none

Options: none

Answer:
```text
Max parallel for open transcriver work use astra 6.3 medium for design implementation make sure we can do both implementation of ui an features alongside running work somehow
```

### Q020
<!-- source: claude:c2d1916a-103d-4494-9c3c-8e293a5aa564:w126-path -->

Question:
```text
Meeting detection (w126) has had three fix rounds, and each review finds new edge cases in the same place: deciding that a closed browser Meet tab means the call ended. The third review found two P1s. A minimized window can read as 'tab gone' and stop a live call, and the code that reads browser tabs is never run by any test. Getting it right depends on how each browser exposes its tabs to Accessibility, which only a live capture can show. My rule is to stop after three failed fixes of the same symptom and escalate. How should w126 continue?
```

Options:
```text
Drop tab-gone end (Recommended)
Fourth fix round
Hold w126 for capture
```

Answer:
```text
Drop tab-gone end (Recommended)
```

### Q021
<!-- source: chat:c2d1916a-103d-4494-9c3c-8e293a5aa564:opus-for-astra-blocked -->

Question: none

Options: none

Answer:
```text
use opus medium for things blocked by astra
```

### Q022
<!-- source: chat:c2d1916a-103d-4494-9c3c-8e293a5aa564:q022 -->

Question: none

Options: none

Answer:
```text
Dont use opus medium again after this batch
```

### Q023
<!-- source: chat:c2d1916a-103d-4494-9c3c-8e293a5aa564:q023 -->

Question: none

Options: none

Answer:
```text
Use astra 6.3 medium for those kind of tasks if available
```

<!-- /ANCHOR:operator-answers-verbatim -->
