// RETIRED 2026-12-18. The rotation loop this drove was replaced by the
// lane convention before it ran, and the mirror folder and worker models
// it names are gone. Kept as a record, not maintained.
export const meta = {
  name: 'transcriber-loop-node-rotation',
  description: 'Drive graph loop child rotations (Opus high review, Opus medium fixes) for the given Skilled Transcriber nodes until land as is',
  whenToUse: 'Skilled Transcriber UI loop nodes whose seed is verified; args: {nodes: ["056", ...]}',
  phases: [
    { title: 'Rotate', detail: 'per node: review then design, state-driven from loop.cjs, cap 4 rounds' },
  ],
}

const REPO = `${process.env.HOME}/MEGA/Development/AI Systems/AI Systems/Skilled Transcriber Meeting Transcriptions`
const LOOP = 'specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop'
const LOOPCJS = '.skilled/skills/system-deep-loop/deep-loop/scripts/loop.cjs'
const CAP = 4

const NODES = {
  '053': { pkt: '053-raycast-background-tint', what: 'a warm off-black surface ladder a little darker than #141110 (sidebar #0D0B0A, page #110F0D, raised #1A1715, hover #1E1B18, chip fill #221E1B, selected row #282421, hairline #262220) used app-wide through the theme tokens, with windows, panels, sheets, popovers and the floating composer following it, every text role at 4.5:1 or better on every surface, and the full screenshot set re-rendered', ref: 'decision 1 in specs/system/context/screenshots/decision-pages/next-wave-decisions/index.html (the user picked a warm tint slightly darker than #141110), the packet spec and the Raycast style reference' },
  '052': { pkt: '052-raycast-layout-user-feedback-1', what: 'Meetings list pane with full markdown notes and nothing cut off; a 240 pt meetings column beside an open meeting (Option-Command-Up/Down, Option-Command-L, returns via Command-K and a header button, absent for meetings opened from Chat); audio player with more color and contrast in Info Blue (never coral); People with separated named and unnamed voices and hero headers, amber Action needed for unnamed', ref: 'the user requests above and the landed Raycast screens' },
  '055': { pkt: '055-raycast-dictionary-list', what: 'Dictionary as a Raycast one-line list: inline edit, threshold and tag chips (Default chip shown as approved), Command-K with filters, sort, tags, bulk actions, Select all', ref: 'approved option 2A in specs/system/context/screenshots/decision-pages/next-wave-decisions/index.html section 2' },
  '056': { pkt: '056-raycast-models-list', what: 'Models as one grouped searchable list with a detail pane and status chips; every update that deletes files first asks; an active model with an update keeps its Active mark', ref: 'approved option 3A in specs/system/context/screenshots/decision-pages/next-wave-decisions/index.html section 3' },
  '057': { pkt: '057-raycast-shortcuts-table', what: 'Shortcuts as one grouped table with key-cap recorder cells, conflict notes, Fixed rows, search by action or key; no default shortcut or hotkey registration changed', ref: 'approved option 4A in specs/system/context/screenshots/decision-pages/next-wave-decisions/index.html section 4' },
  '058': { pkt: '058-transcriber-cli-ui-inspection', what: 'transcriber-cli ui commands (windows, navigate, snapshot, tree, focus, key, click) where Skilled Transcriber draws and drives its own window, off by default, local only, snapshots private (0600) at the given path; this is tooling, so review it as code with sk-code, not as visual design', ref: 'the packet spec and the security rules above', code: true },
}

const STEP = {
  type: 'object',
  properties: {
    item: { type: 'string' },
    recorded_status: { type: 'string' },
    check_output: { type: 'string' },
    verdict: { type: 'string' },
    p0: { type: 'integer' },
    p1: { type: 'integer' },
    fixed: { type: 'integer' },
    findings: { type: 'array', items: { type: 'string' } },
  },
  required: ['item', 'recorded_status', 'check_output'],
}
const NEXT = {
  type: 'object',
  properties: {
    round: { type: 'integer' },
    stop: { type: 'string' },
    item: { type: 'string', description: 'id of the first ready item, or none' },
    area: { type: 'string' },
  },
  required: ['round', 'stop', 'item'],
}

const COMMON = `Repo (nested public git repo, cwd for every command): ${REPO}. Build against current nested main (git log -1).
Never stage or commit in the main tree, never reset --hard, never launch or quit the installed Skilled Transcriber, never capture the real screen. Renders use fixture data only; view every PNG you add. No em dashes or semicolons in prose you write; never put packet, task or spec ids in code comments.
Nested main moves while nodes land: git -C <repo> rev-parse --short main is the truth when you write a patch. gate.sh serializes gates machine-wide with a lock, so a gate may wait before it starts: run gates in the background and wait for them. Run builds and renders with nice -n 10.
Loop runner: node ${LOOPCJS} (from the repo root). Gate runner: bash ${LOOP}/scripts/gate.sh <clone> <log> <cache>; for a run that fails only in timing suites: bash ${LOOP}/scripts/gate.sh --rerun <clone> <failed log> <same path with -flakes before .log> <cache>.`

async function nextOf(n, child) {
  return agent(`Run exactly this from ${REPO} and report the JSON fields: node ${LOOPCJS} next --packet ${child}. Return round, stop, the id of the first ready item (or "none") and its area (or "").`,
    { label: `${n} next`, phase: 'Rotate', agentType: 'opus-low', schema: NEXT })
}

async function review(n, node, child, round) {
  const reviewer = node.code ? 'opus-medium' : 'opus-high'
  const skill = node.code
    ? `Load sk-code (${process.env.HOME}/MEGA/Development/AI Systems/.skilled/skills/sk-code/ via its ROUTER; Swift uses the universal floor) and transcriber-app/AGENTS.md.`
    : `Load sk-design first (${process.env.HOME}/MEGA/Development/AI Systems/.skilled/skills/sk-design/SKILL.md and ROUTER.md); Style Reference transcriber-app/design-system/styles/raycast/DESIGN.md plus styles/mapping.md.`
  return agent(`${COMMON}

You are the ${node.code ? 'code' : 'Opus high design'} reviewer for graph loop node ${n}, round ${round}. READ ONLY except your review note and the loop record command. ${skill}
Node: ${node.what}. Judge against ${node.ref}. Clone ~/transcriber-recovery/${n}, patch specs/system/010-app-fork-improvements/${node.pkt}/scratch/${n}.patch, round notes in ${child}/rounds/ (read the latest design note), renders and ~/transcriber-recovery/${n}-work/sbs/. Check every P0 and P1 of ${child}/rounds/r${round - 1}-review.md is really fixed. If ${LOOP}/scratch/deepseek-${n}-review.md exists, weigh its confirmed findings as an independent DeepSeek code lens: confirm or reject each one in your note. User rules: caret only, no focus ring on fields in the Raycast screens; keyboard first; the standing alignment rules at the end of ~/transcriber-recovery/mockups/DESIGNER-BRIEF.md (catalog, playbook, docs, sk-code, changelog bullet). Screenshots: the patch must carry a re-rendered full set, so a repo picture that is stale against the code (old logo, old sidebar width, old colors) is a P1.
Severity: P0 = blocker (broken flow, data loss, privacy or security hole, a rule the user named), P1 = must fix before landing (visible mismatch to the reference, missing ask, keyboard dead end, doc not aligned); minor is listed but not counted. Do not raise new P1s on matters an earlier round already judged acceptable unless the code changed them.
Write ${child}/rounds/r${round}-review.md: findings (P0 and P1 with file:line and fix, minor separately), then "Verdict: land as is" (p0=0 and p1=0) or "Verdict: land after fixes" (p0=0, p1>0) or "Verdict: rework" (p0>0), one or more "EVIDENCE <absolute path>" lines naming files you read, and last line "COUNTS p0=<n> p1=<n>".
Then run node ${LOOPCJS} next --packet ${child} for the review item's area and record: node ${LOOPCJS} record --packet ${child} --item review --area '<area>' --run --p0 <p0> --p1 <p1> --fixed 0. Return item "review", verdict, p0, p1, one line per P0 or P1 finding, the printed row status and the check line from its output tail.`,
    { label: `${n} r${round} review`, phase: 'Rotate', agentType: reviewer, schema: STEP })
}

async function design(n, node, child, round, clean) {
  const body = clean
    ? `The round ${round} review in ${child}/rounds/r${round}-review.md says land as is. Write ${child}/rounds/r${round}-design.md with one sentence saying the round was clean and a last line FIXED 0. Change nothing else.`
    : `Read ~/transcriber-recovery/mockups/DESIGNER-BRIEF.md (standing alignment rules at its end) and load ${node.code ? 'sk-code' : 'sk-design and the sk-code universal floor'}. Node: ${node.what}.
Fix every P0 and P1 finding of ${child}/rounds/r${round}-review.md in ~/transcriber-recovery/${n}, plus cheap minors where safe. Keep catalog, playbook, USER-GUIDE.md, READMEs and the changelog bullet in transcriber-app/changelog/v0.8.6-fork.1.md aligned. Re-render the FULL reference screenshot set on the final tree and copy every picture that differs from the repo copy, not only this node's screens (skip 23-about-full and time-dependent text), update the screens index and contact sheet, and get RESULT: PASS from check_set.py; view every changed PNG (fixture data only).
Hand back: build LAST from the final tree with TRANSCRIBER_FORK_CACHE=~/Library/Caches/transcriber-fork-recovery-${n} scripts/fork.sh build (ok line, and the stage app newer than every Swift file); write specs/system/010-app-fork-improvements/${node.pkt}/scratch/${n}.patch against current main AFTER the last Swift edit and confirm git apply --check on a clean main checkout; gate twice with the gate runner into ~/transcriber-recovery/${n}-work/loop/r${round}-*.log (rerun flakes with --rerun); write ${child}/rounds/r${round}-design.md with a short summary, exactly two lines GATE <absolute full-run log path> and a last line FIXED <n> (P0 and P1 of this review you resolved). Check with bash ${LOOP}/scripts/node-check.sh design ${n} until it prints OK.`
  return agent(`${COMMON}

You are the ${clean ? 'Opus medium' : 'Opus high'} ${node.code ? 'implementer' : 'designer'} for graph loop node ${n}, round ${round} design step.
${body}
Then run node ${LOOPCJS} next --packet ${child} for the design item's area and record: node ${LOOPCJS} record --packet ${child} --item design --area '<area>' --run --p0 0 --p1 0 --fixed <FIXED>. If the row is failed, fix what the check names and record again. Return item "design", the final row status, the check line and fixed.`,
    { label: `${n} r${round} design`, phase: 'Rotate', agentType: clean ? 'opus-medium' : 'opus-high', schema: STEP })
}

async function drive(n) {
  const node = NODES[n]
  const child = `${LOOP}/nodes/${n}`
  const steps = []
  let lastVerdict = null
  for (let i = 0; i < CAP * 2 + 2; i++) {
    const st = await nextOf(n, child)
    if (!st) return { node: n, stop: 'unknown', steps }
    if (st.stop !== 'continue') return { node: n, stop: st.stop, round: st.round, lastVerdict, steps }
    if (st.item === 'review') {
      const r = await review(n, node, child, st.round)
      steps.push(r)
      if (!r || r.recorded_status !== 'verified') return { node: n, stop: `blocked at r${st.round} review`, steps }
      lastVerdict = r.verdict
      log(`${n} round ${st.round}: ${r.verdict} (p0=${r.p0} p1=${r.p1})`)
    } else if (st.item === 'design') {
      const d = await design(n, node, child, st.round, lastVerdict === 'land as is')
      steps.push(d)
      if (!d || d.recorded_status !== 'verified') return { node: n, stop: `blocked at r${st.round} design`, steps }
    } else {
      return { node: n, stop: `unexpected ready item ${st.item}`, steps }
    }
  }
  return { node: n, stop: 'step limit', lastVerdict, steps }
}

const nodes = (args && args.nodes) || []
log(`driving nodes ${nodes.join(', ')}`)
const results = await pipeline(nodes, n => drive(n))
return results.map(r => r && { node: r.node, stop: r.stop, lastVerdict: r.lastVerdict, steps: (r.steps || []).filter(Boolean).map(s => `${s.item} ${s.verdict || ''} ${s.recorded_status} ${s.fixed ?? ''}`.trim()) })
