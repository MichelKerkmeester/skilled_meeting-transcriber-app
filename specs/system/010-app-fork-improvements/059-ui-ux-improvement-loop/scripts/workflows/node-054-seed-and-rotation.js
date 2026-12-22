export const meta = {
  name: 'Skilled Transcriber-054-shared-search-node',
  description: 'Graph loop node 054: seed design of the shared search bar, then Opus high review and fix rounds until land as is',
  phases: [
    { title: 'Seed', detail: 'Opus high designer finishes 054 in its clone and records the seed' },
    { title: 'Rotate', detail: 'Opus high review and fixes, up to 4 rounds' },
  ],
}

const REPO = `${process.env.HOME}/MEGA/Development/AI Systems/AI Systems/Skilled Transcriber Meeting Transcriptions`
const LOOP = 'specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop'
const CHILD = `${LOOP}/nodes/054`
const PKT = 'specs/system/010-app-fork-improvements/054-raycast-shared-search'
const LOOPCJS = '.skilled/skills/system-deep-loop/deep-loop/scripts/loop.cjs'
const CAP = 4

const STEP = {
  type: 'object',
  properties: {
    recorded_status: { type: 'string', description: 'status field of the row loop.cjs record printed: verified or failed' },
    check_output: { type: 'string', description: 'the node-check.sh line the runner stored' },
    summary: { type: 'string' },
    fixed: { type: 'integer' },
  },
  required: ['recorded_status', 'check_output', 'summary'],
}
const REVIEW = {
  type: 'object',
  properties: {
    verdict: { type: 'string', enum: ['land as is', 'land after fixes', 'rework'] },
    p0: { type: 'integer' },
    p1: { type: 'integer' },
    findings: { type: 'array', items: { type: 'string' } },
    recorded_status: { type: 'string' },
    check_output: { type: 'string' },
  },
  required: ['verdict', 'p0', 'p1', 'findings', 'recorded_status', 'check_output'],
}

const COMMON = `Repo (nested public git repo, cwd for every command): ${REPO}. Nested main moves while you work (the 058 CLI inspection commit lands on e04239f now, the warm tint 053 later): git -C <repo> rev-parse --short main is the truth when you write a patch. gate.sh serializes gates machine-wide with a lock, so a gate may wait before it starts: run gates in the background and wait for them. Run builds and renders with nice -n 10.
Never stage or commit in the main tree, never reset --hard, never launch or quit the installed Skilled Transcriber, never capture the real screen. Renders use fixture data only; view every PNG you add. No em dashes or semicolons in prose you write; never put packet, task or spec ids in code comments.
Loop runner: node ${LOOPCJS} (run from the repo root). Child loop packet: ${CHILD}. Gate runner: bash ${LOOP}/scripts/gate.sh <clone> <log> <cache> and, for a run that fails only in timing suites, bash ${LOOP}/scripts/gate.sh --rerun <clone> <failed log> <same path with -flakes before .log> <cache>. Node check: bash ${LOOP}/scripts/node-check.sh <subcommand> 054.`

const DESIGN_BRIEF = `Read ~/transcriber-recovery/mockups/DESIGNER-BRIEF.md fully (wave 2 update and the Standing alignment rules at its end) and load sk-design (${process.env.HOME}/MEGA/Development/AI Systems/.skilled/skills/sk-design/SKILL.md and ROUTER.md); load sk-code's universal floor for Swift. Style Reference: transcriber-app/design-system/styles/raycast/DESIGN.md plus styles/mapping.md. Clone ~/transcriber-recovery/054 (create it from the repo at current main if missing), cache ~/Library/Caches/transcriber-fork-recovery-054 (TRANSCRIBER_FORK_CACHE), work folder ~/transcriber-recovery/054-work. Packet ${PKT} (create it Level 2 with spec, plan, tasks, acceptance-criteria and implementation-summary; validate strict from ${process.env.HOME}/MEGA/Development/AI Systems with bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh <packet> --strict and get RESULT: PASSED).

What the user asked for (verbatim intent): "make search inputs more consistent"; for search "list the amount of matches per item, for example a name is mentioned 50 times in meeting a"; "search modal transitions in too slow, just do fade no move animation, and when triggering it no need for blue input focused border, just active input + caret".
Build:
1. One shared search bar view (for example TranscriberSearchBar) composed from the existing shared pieces (.transcriberField with leadingSymbol magnifyingglass, font 14, chrome .bare; .transcriberListSearchBar(); TranscriberScopeChipLabel with .transcriberScopeChip()), with a placeholder, optional scope chip, optional trailing count, Escape clears then hands focus back, and caret only on focus: no focus ring or border of any color. Adopt it on every list screen on main EXCEPT dictionary-view, models-view and shortcuts-view, which other nodes are rewriting and will adopt it when they rebase; document its API in the source README so they can.
2. Match counts: every global search result row shows how many times the query matches in that item as a gray accessory ("50 matches", "1 match"): meeting = title, notes and transcript combined; dictation = its text; person = meetings mentioning them. Counts come from the search index or one query per search, never a per-render scan, so typing stays fast (measure and state it). Default sort stays by date with a Sort by matches option in the scope chip. The same counts appear in the Meetings list search and other list searches where an item can match more than once.
3. Excerpts: show a sentence that contains the match with the match highlighted; skip attendee and email-list lines.
4. Global search panel: opens and closes with an opacity-only fade of about 120 to 150 ms, no slide or scale, honoring Reduce Motion (instant); if it is a system sheet that cannot fade, replace it with a custom overlay panel. On open the field is simply active with a blinking caret.
Tests for counting, excerpt choice, sort, and the transition settings; renders of the global search panel (counts, excerpt, empty, sort by matches) and two list screens with the shared bar; side-by-sides in 054-work/sbs. Update catalog entries, playbook scenarios, USER-GUIDE.md and READMEs; add a changelog bullet into transcriber-app/changelog/v0.8.6-fork.1.md (no new version).`

const HANDBACK = (noteName) => `Hand back for the loop: build LAST from the final tree into your cache (scripts/fork.sh build with TRANSCRIBER_FORK_CACHE=~/Library/Caches/transcriber-fork-recovery-054 must print its ok line, and ~/Library/Caches/transcriber-fork-recovery-054/stage/Skilled Transcriber.app must be newer than every Swift file); write ${PKT}/scratch/054.patch against current main AFTER the last Swift edit and confirm git apply --check on a clean checkout of main; run the gate twice with the loop gate runner into ~/transcriber-recovery/054-work/loop/ (rerun flakes with --rerun); write ${CHILD}/rounds/${noteName} with a short summary, exactly two lines GATE <absolute log path> (the full-run logs) and a last line FIXED <n>. Check it yourself with the node check until it prints OK.`

phase('Seed')
const seed = await agent(`${COMMON}

You are the Opus high designer for graph loop node 054 (shared search bar, match counts, sentence excerpts, fast fade search panel), seed step.
An earlier designer was interrupted mid-seed. ~/transcriber-recovery/054 already holds its work: a local commit "node 054 work" on e04239f plus uncommitted changes, all backed up in ${PKT}/scratch/wip-interrupted2-on-e04239f.patch. Continue from that work: read git log, git status and the full diff first, judge it against the brief below, keep what is right and finish or fix the rest. Never reset, re-clone or discard it. Before your final build and gates, if main moved past your clone's base, commit your work locally and rebase onto main, keeping both sides' intent in any conflict.
${DESIGN_BRIEF}

${HANDBACK('seed-design.md')} The subcommand is seed.
Then record the seed: if ${CHILD}/loop-state.jsonl does not exist run node ${LOOPCJS} rebind --packet ${CHILD} first; then run node ${LOOPCJS} record --packet ${CHILD} --item seed --run --p0 0 --p1 0 --fixed 0 and read the printed row. If its status is failed, fix what the check names and record again (the runner accepts a retry while the latest row is failed). Return the final row status and the check line from its output tail.`,
  { label: '054 seed design', phase: 'Seed', agentType: 'opus-high', schema: STEP })

if (!seed || seed.recorded_status !== 'verified') {
  return { node: '054', stop: 'blocked at seed', seed }
}

phase('Rotate')
const rounds = []
let lastVerdict = null
for (let round = 1; round <= CAP; round++) {
  const rev = await agent(`${COMMON}

You are the Opus high design reviewer for graph loop node 054, round ${round}. READ ONLY except your review note and the loop record command. Load sk-design first. Review clone ~/transcriber-recovery/054, patch ${PKT}/scratch/054.patch, the latest round note in ${CHILD}/rounds/, the renders and ~/transcriber-recovery/054-work/sbs/, against the user's asks: consistent search inputs everywhere (one shared bar, caret only, no focus ring), per-item match counts from the index without slowing typing, sentence excerpts instead of email lists, search panel opacity-only fade of about 120 to 150 ms with no slide or scale and Reduce Motion honored. ${round > 1 ? `Check every finding of ${CHILD}/rounds/r${round - 1}-review.md is really fixed.` : ''} Also check the standing alignment rules at the end of ~/transcriber-recovery/mockups/DESIGNER-BRIEF.md (catalog, playbook, docs, changelog bullet) and that dictionary-view, models-view and shortcuts-view were left alone.
Severity: P0 = blocker (broken flow, data loss, privacy leak, a rule the user named such as a focus ring), P1 = must fix before landing (visible mismatch, missing ask, keyboard dead end, slow typing, doc not aligned); minor is listed but not counted.
Write ${CHILD}/rounds/r${round}-review.md: findings (P0 and P1 with file:line and fix, minor separately), then the line "Verdict: land as is" (p0=0 and p1=0) or "Verdict: land after fixes" (p0=0, p1>0) or "Verdict: rework" (p0>0), one or more lines "EVIDENCE <absolute path>" naming files you read, and last line "COUNTS p0=<n> p1=<n>".
Then run node ${LOOPCJS} next --packet ${CHILD} to read the ready review item's area, and record: node ${LOOPCJS} record --packet ${CHILD} --item review --area '<area>' --run --p0 <p0> --p1 <p1> --fixed 0. Return the verdict, counts, one line per P0 or P1 finding, the printed row status and the check line.`,
    { label: `054 r${round} review`, phase: 'Rotate', agentType: 'opus-high', schema: REVIEW })
  if (!rev || rev.recorded_status !== 'verified') {
    rounds.push({ round, review: rev })
    return { node: '054', stop: `blocked at r${round} review`, rounds }
  }
  lastVerdict = rev.verdict
  log(`054 round ${round}: ${rev.verdict} (p0=${rev.p0} p1=${rev.p1})`)

  const clean = rev.verdict === 'land as is'
  const design = await agent(`${COMMON}

You are the ${rev.verdict === 'land as is' ? 'Opus medium' : 'Opus high'} designer for graph loop node 054, round ${round} design step.
${clean
    ? `The round ${round} review in ${CHILD}/rounds/r${round}-review.md says land as is. Write ${CHILD}/rounds/r${round}-design.md with one sentence saying the round was clean and a last line FIXED 0. Change nothing else.`
    : `${DESIGN_BRIEF}

Fix every P0 and P1 finding of ${CHILD}/rounds/r${round}-review.md in ~/transcriber-recovery/054 (${rev.verdict === 'rework' ? 'rework verdict: rebuild what the review says is wrong from scratch where needed' : 'land after fixes'}), and cheap minors where safe.
${HANDBACK(`r${round}-design.md`)} The subcommand is design; FIXED is the number of this review's P0 and P1 findings you resolved.`}
Then run node ${LOOPCJS} next --packet ${CHILD} to read the ready design item's area, and record: node ${LOOPCJS} record --packet ${CHILD} --item design --area '<area>' --run --p0 0 --p1 0 --fixed <FIXED>. If the row is failed, fix what the check names and record again. Return the final row status, the check line and the FIXED count.`,
    { label: `054 r${round} design`, phase: 'Rotate', agentType: clean ? 'opus-medium' : 'opus-high', schema: STEP })
  rounds.push({ round, review: rev, design })
  if (!design || design.recorded_status !== 'verified') {
    return { node: '054', stop: `blocked at r${round} design`, rounds }
  }
  if (clean) {
    return { node: '054', stop: 'done', rounds }
  }
}
return { node: '054', stop: 'capped', lastVerdict, rounds }
