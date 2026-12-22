export const meta = {
  name: 'transcriber-notes-full-markdown',
  description: 'Full markdown in the Skilled Transcriber notes pane: Opus high build in a clone, then code and design review rounds until clean',
  whenToUse: 'Pre-work for the final-audit node of the Skilled Transcriber UI loop: the notes renderer gap the user named',
  phases: [
    { title: 'Build', detail: 'Opus high designer implements full markdown blocks in a clone, tests, renders, one gate' },
    { title: 'Review', detail: 'Opus high code lens and design lens in parallel, P0/P1 findings' },
    { title: 'Fix', detail: 'Opus high fixer resolves merged findings, regates' },
  ],
}

const REPO = `${process.env.HOME}/MEGA/Development/AI Systems/AI Systems/Skilled Transcriber Meeting Transcriptions`
const LOOP = 'specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop'
const CLONE = '~/transcriber-recovery/md'
const WORK = '~/transcriber-recovery/md-work'
const CACHE = '~/Library/Caches/transcriber-fork-recovery-md'
const PATCH = `${LOOP}/scratch/audit-markdown.patch`
const ROUNDS = 3

const COMMON = `Repo (nested public git repo): ${REPO}. Work ONLY in the clone ${CLONE} (cache ${CACHE}, work folder ${WORK}); never stage, commit or edit in the main tree, never reset --hard anything, never launch or quit the installed Skilled Transcriber, never capture the real screen (no screencapture, CGWindowList or ScreenCaptureKit). Never read meeting-notes/, local-settings.json or config.json under the skill, or anything under ~/Library/Application Support/Skilled Transcriber. Renders and tests use fixture data only, with no real names, email addresses or meeting content; view every PNG you make. No em dashes or semicolons in prose you write. Never put packet, task, spec or finding ids in code comments; keep the durable why.
Machine rules: run builds and renders with nice -n 10. Run tests only through the loop gate runner, which serializes gates machine-wide with a queue (a gate may wait before it starts, so run it in the background and wait): bash ${REPO}/${LOOP}/scripts/gate.sh ${CLONE} <log> ${CACHE}; when the full run fails only in timing suites (Computer use settings, StreamingVadController, Speaker view wiring, MeetingHookRunner, Dictionary CLI write, Dictionary external change, feedback capture time limits), rerun them with bash ${REPO}/${LOOP}/scripts/gate.sh --rerun ${CLONE} <failed log> <same path with -flakes before .log> ${CACHE}, which reruns each failed suite alone and serially. Build: from the clone, TRANSCRIBER_FORK_CACHE=${CACHE} nice -n 10 scripts/fork.sh build must print its ok line.`

const GOAL = `The user asked for the meeting notes pane to show a "full markdown summary with everything in it". The renderer is MeetingNotesView in transcriber-app/native/Sources/native-app/meeting-notes-view.swift (block parsing by line prefix, inline parsing in markdown-inline-parser.swift). Today it handles # to ### headings, "- " bullets, "- [ ]" and "- [x]" checkboxes, > quotes and numbered lists, but drops or garbles: "* " and "+ " bullets (and their checkbox forms), #### to ###### headings, thematic breaks (---, ***, ___ on their own line, not confused with a setext underline or a list), fenced code blocks (\`\`\` and ~~~, optional language, content shown verbatim and monospaced, never inline-parsed), GitHub tables (header row, delimiter row with :--- / :---: / ---: alignment, body rows, escaped pipes, inline markdown in cells, wide tables that must not overflow the pane), nested lists by indentation (2 or 4 spaces, mixed ordered and unordered), and hard line breaks. Also check what other markdown a model summary commonly emits (links, inline code, bold and italic combinations, strikethrough, images as alt text) and that every block still reads well in compact mode and at the page edge alignment the meetings list uses.
The same notes markdown is shown in the meetings list pane (MeetingNotesView compact), the meeting page and possibly Chat answers (meeting-chat-response-view.swift): find every caller, keep them consistent, and if Chat renders markdown with its own parser that has the same gaps, close them there too through one shared block parser rather than two copies.
Design: Raycast style reference transcriber-app/design-system/styles/raycast/DESIGN.md plus transcriber-app/design-system/styles/mapping.md and transcriber-app/AGENTS.md typography rules (the existing notes type scale, tokens from theme.swift, no new hex values, code blocks and tables on the raised surface token with the list hairline, monospaced font from the theme). Keyboard and selection behaviour of the notes stay as they are. Performance: parsing stays linear and must not reparse per frame; measure a long fixture (for example 2000 lines) and state the time.`

const BUILD_PROMPT = `${COMMON}

You are the Opus high designer and implementer for this change. Load sk-design first (${process.env.HOME}/MEGA/Development/AI Systems/.skilled/skills/sk-design/SKILL.md and its ROUTER.md) and the sk-code universal floor for Swift (${process.env.HOME}/MEGA/Development/AI Systems/.skilled/skills/sk-code/ via its ROUTER). Read ~/transcriber-recovery/mockups/DESIGNER-BRIEF.md (standing alignment rules at its end).
${GOAL}
Setup: if ${CLONE} does not exist, git clone the repo into it and check out its current main (git -C ${REPO} rev-parse --short main); if it exists, inspect it and continue its work, never reset it.
Do:
1. Read the renderer, the inline parser, every caller and the existing tests first. Write the block parser as a pure, testable function (lines in, blocks out) if it is not already one.
2. Implement every missing block above with tests per block plus edge cases (setext versus rule, a table without a delimiter row stays text, an unclosed fence runs to the end, nested list depth, checkbox under * and +, pipes inside inline code, very long cells).
3. Renders: add a fixture meeting whose notes use every construct and render the notes pane (list pane compact) and the meeting page with it through the existing screenshot render harness, into ${WORK}/renders/; do not copy pictures into the repo's assets yet (a separate background tint change will re-render the whole set first; the final copy happens when this lands). Make before and after side-by-sides in ${WORK}/sbs/.
4. Docs: update the feature catalog entry and manual testing playbook scenario that cover meeting notes rendering, the source README if it lists the parser, and add one changelog bullet to transcriber-app/changelog/v0.8.6-fork.1.md (no new version).
5. Build with nice, then one full gate into ${WORK}/loop/gate1.log, rerunning timing flakes as described. Commit your work locally in the clone (one commit, any message, it is never pushed).
6. Write the patch against the main the clone is based on: git -C ${CLONE} diff --binary <base>..HEAD > ${REPO}/${PATCH}, and confirm git apply --check of it against a temp index of that base in the main repo.
Return a summary of what was missing and what you built, the files changed, the tests added, the long-fixture parse time, the render paths, the gate result line (and rerun line), and the patch path.`

const REVIEW_SCHEMA = {
  type: 'object',
  properties: {
    verdict: { type: 'string', enum: ['land as is', 'land after fixes', 'rework'] },
    p0: { type: 'integer' },
    p1: { type: 'integer' },
    findings: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          severity: { type: 'string', enum: ['P0', 'P1', 'minor'] },
          where: { type: 'string', description: 'file:line or render path' },
          issue: { type: 'string' },
          fix: { type: 'string' },
        },
        required: ['severity', 'where', 'issue', 'fix'],
      },
    },
    evidence: { type: 'array', items: { type: 'string' } },
  },
  required: ['verdict', 'p0', 'p1', 'findings', 'evidence'],
}

const LENSES = [
  {
    key: 'code',
    prompt: `Lens: CODE CORRECTNESS. Load sk-code (${process.env.HOME}/MEGA/Development/AI Systems/.skilled/skills/sk-code/ via its ROUTER; Swift uses the universal floor) and transcriber-app/AGENTS.md. Try hard to break the parser: write throwaway inputs in your head or in a scratch test you do not keep, and trace them through the code. Cover setext versus thematic break, lists that start with * + - and 1. and 1), nested and mixed lists, checkboxes under every bullet, fences with backticks and tildes and info strings and unclosed fences, tables (alignment, escaped pipes, pipes in inline code, ragged rows, a lone pipe line, no delimiter row), headings 1 to 6 with and without closing #s, block quotes containing lists, hard breaks, CRLF input, empty input, a 2000 line input. Check performance claims, that the renderer never reparses per frame, that tests cover the public surface (happy path plus one edge per block) without mirroring the implementation, that no ids sit in comments, and that the docs and changelog bullet match the code.`,
  },
  {
    key: 'design',
    prompt: `Lens: VISUAL AND UX DESIGN. Load sk-design first (${process.env.HOME}/MEGA/Development/AI Systems/.skilled/skills/sk-design/SKILL.md and ROUTER.md); Style Reference transcriber-app/design-system/styles/raycast/DESIGN.md plus styles/mapping.md and the typography rules in transcriber-app/AGENTS.md. View every render and side-by-side in ${WORK}. Judge hierarchy of headings 1 to 6 against the existing notes scale, list indentation and bullet glyphs, code block and table surfaces and hairlines (theme tokens only, no new hex), table column alignment, wide table behaviour (no overflow past the pane, readable), rule weight, spacing rhythm between blocks, compact list pane versus meeting page, text contrast at least 4.5:1, selection and keyboard unchanged. Also confirm the fixture data is fictional.`,
  },
]

function reviewPrompt(lens, round) {
  return `${COMMON}

You are an Opus high reviewer, round ${round}, for the full markdown notes change. READ ONLY: do not edit the clone, the repo or the patch. Clone ${CLONE}, patch ${REPO}/${PATCH}, renders and side-by-sides in ${WORK}, gate logs in ${WORK}/loop/.
${GOAL}
${lens.prompt}
Severity: P0 = blocker (broken notes, lost or garbled content, privacy leak, crash, a rule the user named), P1 = must fix before landing (a markdown construct still missing or mis-rendered, visible mismatch to the reference, overflow, missing test for a block, docs or changelog not aligned, gate not passing), minor = nice to have. Do not re-raise matters an earlier round accepted unless the code changed them.
Return the verdict ("land as is" only with p0=0 and p1=0, "land after fixes" for p0=0 and p1>0, "rework" for p0>0), the counts, every finding with where, issue and fix, and the files you read as evidence.`
}

function fixPrompt(round, findings) {
  return `${COMMON}

You are the Opus high fixer, round ${round}, for the full markdown notes change in ${CLONE}. Load sk-design and the sk-code universal floor. Read ~/transcriber-recovery/mockups/DESIGNER-BRIEF.md.
${GOAL}
Fix every P0 and P1 below, and cheap minors where safe. Keep tests, renders (${WORK}/renders and sbs), catalog, playbook, README and the changelog bullet aligned. Then build with nice, run one full gate into ${WORK}/loop/r${round}-gate.log (rerun timing flakes as described), amend or add a local commit, and rewrite ${REPO}/${PATCH} against the same base, confirming git apply --check on a temp index of that base.
Findings (merged from the code and design reviewers):
${JSON.stringify(findings, null, 1)}
Return what you fixed per finding, anything you rejected and why, the gate and rerun lines, and the patch path.`
}

phase('Build')
const built = await agent(BUILD_PROMPT, { label: 'md build', phase: 'Build', agentType: 'opus-high' })
if (!built) return { stop: 'build agent failed' }
log('build done; starting review rounds')

const history = []
for (let round = 1; round <= ROUNDS; round++) {
  phase('Review')
  const reviews = await parallel(LENSES.map(l => () =>
    agent(reviewPrompt(l, round), { label: `md r${round} review ${l.key}`, phase: 'Review', agentType: 'opus-high', schema: REVIEW_SCHEMA })
      .then(r => r && { lens: l.key, ...r })))
  const ok = reviews.filter(Boolean)
  const blocking = ok.flatMap(r => r.findings.filter(f => f.severity !== 'minor').map(f => ({ lens: r.lens, ...f })))
  const minors = ok.flatMap(r => r.findings.filter(f => f.severity === 'minor').map(f => ({ lens: r.lens, ...f })))
  history.push({ round, verdicts: ok.map(r => `${r.lens}: ${r.verdict} p0=${r.p0} p1=${r.p1}`), blocking: blocking.length, minors: minors.length })
  log(`round ${round}: ${ok.map(r => `${r.lens} ${r.verdict} p0=${r.p0} p1=${r.p1}`).join(', ')}`)
  if (ok.length < LENSES.length) {
    log(`round ${round}: ${LENSES.length - ok.length} reviewer(s) returned nothing; treating the round as not clean`)
  }
  if (ok.length === LENSES.length && blocking.length === 0) {
    return { stop: 'clean', rounds: history, minors, built }
  }
  phase('Fix')
  const fixed = await agent(fixPrompt(round, [...blocking, ...minors]), { label: `md r${round} fix`, phase: 'Fix', agentType: 'opus-high' })
  history[history.length - 1].fix = fixed ? String(fixed).slice(0, 1500) : 'fixer failed'
  if (!fixed) return { stop: `fixer failed at round ${round}`, rounds: history }
}
return { stop: 'capped', rounds: history }