---
title: "Wednesday queue 2026-12-16"
description: "Operator-facing runbook for Wednesday 2026-12-16: order of work, open questions, workers, closing alignment and standing rules for the app fork improvement packets."
trigger_phrases:
  - "wednesday queue"
  - "2026-12-16 runbook"
  - "app fork improvements order"
importance_tier: "important"
contextType: "general"
---

# Wednesday queue, 2026-12-16

This is the operator-facing runbook for Wednesday 2026-12-16. Work the items in this order and do not skip ahead to a later item while an earlier one waits on a decision.

## Order of work

1. First, do CHK-093 of `specs/system/010-app-fork-improvements/075-sk-code-alignment`: add Swift support to the comment checker and the `/local-skilled-alignment` command. Open questions first: Q1 to Q6. Worker: DeepSeek. Work in an sk-git worktree of the Skilled repo, never in the shared tree. Closing alignment: run `/local-skilled-alignment` report-only from the repository root on the landed Skilled commits (CHK-090), and CHK-093 plus CHK-091 are what make later alignment runs cover Swift.

2. Then run the history privacy scan and record the decision in `specs/system/010-app-fork-improvements/080-public-history-privacy-scan`. Open questions first: Q1 to Q9. Worker: DeepSeek for scanning, blocklist handling, triage and report; the operator decides option (a), (b) or (c), with option (c) recommended. The blocklist is built at run time from `/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli` into temporary files outside the repository and never written to a tracked file. Report only counts, commit ids, categories and role placeholders, never raw names, titles, emails or secrets. Closing alignment: CHK-092 `/local-skilled-alignment` report-only after this packet's commits land.

3. Then land the ready patches. The next-meeting patch is `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scratch/next-meeting.patch`; rebase it onto current main and run its gate first. The token tiers patch is `specs/system/010-app-fork-improvements/061-component-library/001-token-tiers/scratch/token-tiers.patch`; rebase-check it and run its gate first. Open questions first: none (059 has none; the token tiers question is answered). Worker: DeepSeek. Closing alignment: run `/local-skilled-alignment` report-only from the repository root after each patch lands and record the report path.

4. Then `specs/system/010-app-fork-improvements/076-retire-upstream-repin`. Open questions first: Q1 to Q5. Worker: DeepSeek. Closing alignment: CHK-090 `/local-skilled-alignment` report-only after the last phase lands, with the report path in implementation-summary.md.

5. Then `specs/system/010-app-fork-improvements/074-flatten-app-layout` plus the `app/` folder rename in the same release window. Open questions first: Q1 to Q6. Worker: DeepSeek. This packet moves the four packages under `app/`, renames `transcriber-app/` to `app/` and updates every path reference, coordinated with 078. Closing alignment: CHK-090 `/local-skilled-alignment` report-only after the last phase lands.

6. Then tier 1 of `specs/system/010-app-fork-improvements/078-fork-rebrand-and-sponsor-removal`, the visible Skilled Transcriber name and the sponsor removal plan. Open questions first: Q1 to Q7. Worker: DeepSeek for the rename, docs, paths, visual UI, icon and brand design. Closing alignment: CHK-090 `/local-skilled-alignment` report-only after the last phase lands.

7. Then `specs/system/010-app-fork-improvements/081-public-readme-and-docs-marketing`. Open questions first: Q1 to Q4. Worker: DeepSeek for the style study, README draft, docs and the stale-image check, including picking or framing hero visuals. Wait for 074 paths and 078 tier 1 before any doc edit. Closing alignment: CHK-092 `/local-skilled-alignment` report-only after the last phase lands, with the report path in implementation-summary.md.

8. Then `specs/system/010-app-fork-improvements/072-app-docs-to-skill-references` and `specs/system/010-app-fork-improvements/073-prerelease-version-renumber`. For 072, open questions first: Q1, Q2 and Q4 to Q12 (Q3 is retired and Q7 is superseded); worker DeepSeek; closing alignment CHK-090 `/local-skilled-alignment` report-only. For 073, open questions first: Q1 to Q6; worker DeepSeek; closing alignment CHK-090 `/local-skilled-alignment` report-only. Write all paths under `app/` and the app changelog line at `0.1.0.0` under Skilled Transcriber.

9. Then the feature packets 064 to 071, in number order. Each closes with CHK-092 `/local-skilled-alignment` report-only after its work lands, and each has DeepSeek workers for its logic and for any visual UI design.
   - `specs/system/010-app-fork-improvements/064-meeting-now-overlay`: open questions are the nine bullets in its spec (no Q ids); DeepSeek for logic and the visual overlay.
   - `specs/system/010-app-fork-improvements/065-meetings-folders-navigation`: open questions 2 and 4 to 8 (1 and 3 answered); DeepSeek for logic and the visual design.
   - `specs/system/010-app-fork-improvements/066-mic-bleed-transcript`: open questions Q1 to Q8; DeepSeek for logic and the visual and listening check.
   - `specs/system/010-app-fork-improvements/067-call-end-detection`: open questions Q1 to Q12; DeepSeek for logic and the live notice.
   - `specs/system/010-app-fork-improvements/068-today-card-click-actions`: open questions Q1 and Q3 to Q7 (Q2 answered); DeepSeek for logic and the visual row and renders.
   - `specs/system/010-app-fork-improvements/069-item-context-menus`: open questions Q1, Q2 and Q4 to Q8 (Q3 answered); DeepSeek for logic and the anchored menu and renders.
   - `specs/system/010-app-fork-improvements/070-chat-popover-redesign`: open questions OQ-1 to OQ-9; DeepSeek for logic and the visual chat popover.
   - `specs/system/010-app-fork-improvements/071-models-list-row-fields`: open questions Q1 to Q6; DeepSeek for logic and the visual row and detail pane.
   - `specs/system/010-app-fork-improvements/082-today-finished-meetings-collapse`: open questions Q1 to Q8; DeepSeek for logic and the visual Finished group and renders. Builds on the 059 next-meeting patch and 068.
   - `specs/system/010-app-fork-improvements/083-meeting-templates-page`: open questions Q1 to Q12; DeepSeek for the data model, migration, placeholder engine and visual Templates page.

10. Then `specs/system/010-app-fork-improvements/077-sk-code-transcriber-local-mode` and `specs/system/010-app-fork-improvements/079-public-release-and-licensing`. For 077, open questions first: Q1 to Q7, with Q1 recommending the local mode name `local-skilled-transcriber` under the frontmatter-equals-folder rule; worker DeepSeek; closing alignment CHK-092 `/local-skilled-alignment` report-only. For 079, open questions first: Q1 to Q8; worker DeepSeek, including the About screen visual review when phase 3 builds; closing alignment CHK-092 `/local-skilled-alignment` report-only.

## How the run is driven

The operator chose on 2026-12-14 to drive this queue as one autonomous graph loop with `/deep:loop`, drafted and started on Wednesday, not before.

- **Owner:** this phase parent, `specs/system/010-app-fork-improvements`. Its `goal.md` carries the Loop row, and `loop.md` and `loop-state.jsonl` sit beside it.
- **Nested goals:** first amend the parent goal with `/create:goal`. It needs a binding row for each child from 061 to 081, and the retired repin decisions (D1, D2 and D5) removed, because they contradict the never-repin decision. Then give each queue packet its own child goal. Multi-phase packets (074, 078, 080, and maybe 061 and 072) run as child loops with their own goal and cap. Their parent row verifies with `loop.cjs status --packet <child>`, which must report `"stop":"done"`.
- **Workers:** operator, 2026-12-16 evening: "only use deepseek flash high or max through cli opencode with opencode go, fallback to cli vibe deepseek flash only when needed. And dont use claude agents natively". Every worker, visual UI and reviews included, is DeepSeek V4.1 Flash high or max through cli-opencode on opencode-go (`-m opencode-go/deepseek-v4.1-flash#max`), with cli-vibe only when go fails. No native Claude agents, no Opus, no Codex. The orchestrating session runs builds, gates, done checks and landings and verifies worker output, but writes no worker change itself, rebases and conflict fixes included. Mentions of Opus medium in child packet docs are superseded by parent goal D10.
- **Open questions:** take each packet's recommended default. Stop for the operator on one-way decisions: the 080 history rewrite or new public repo, the bundle ID change, repo and folder renames, and any deletion of user data.
- **Landing:** each verified item lands in full: commit, push the public repo, AI Systems mirror and push, and a hidden install after the no-recording check.
- **Done for an item:** its build, both gates, strict packet validation and its closing `/local-skilled-alignment` run all pass.
- **Session handovers:** start the orchestrator under `skilled-loop`, so a handover can hop. At the nudge: save continuity on this parent, write the handoff note naming `/deep:loop :auto --spec-folder=specs/system/010-app-fork-improvements` and every running worker, stop or unwatch background tasks, then prepare. The receiver resumes the recorded loop with no redraft. Test one hop first, and fall back to compaction if hopping still fails.
- **Folder rename:** `AI Systems/Skilled Transcriber Meeting Transcriptions` becomes `AI Systems/Skilled Transcriber` after 078 tier 1, as one AI Systems commit, while no session or worker runs inside it (078 Q5). It is a one-way step, so the loop stops for the go-ahead.

## Standing rules

Hidden installs: after any install relaunch the app hidden in the background with `open -g -j`, never activate or bring it to the front, and stop it by recorded pid with `kill -TERM` when needed.

No recording check: before every install check through `transcriber-cli` that nothing is recording; if a recording is live, skip the install and record it as deferred.

AI Systems mirror: every landed commit is mirrored to the AI Systems repo `AI Systems/Skilled Transcriber Meeting Transcriptions` under its own policy; never rewrite its history without a separate AI Systems decision.

Patch-only versions: move versions by one patch step only, raising the third segment and resetting the fourth, and do not invent a minor or major bump inside a landing.

Fixtures-only renders: every screenshot and render uses invented fixture data and a synthetic `CFFIXED_USER_HOME`, never real meetings, people, titles or emails, and no local screenshot is copied into a tracked file.
