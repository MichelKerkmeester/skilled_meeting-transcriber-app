---
title: "Loop: finish all open and planned fork work"
description: "Items, dependencies and verify commands for landing every open lane, the planned packets, the Veil port and two review and fix passes."
trigger_phrases:
  - "finish all open work loop"
importance_tier: "important"
contextType: "general"
---

# Loop: finish all open and planned fork work

Every landing item writes the integration checkout and is verified by landed commits with the packet's Spec trailer, closed spec records with a strict validator pass, and an integration build and gate log whose head contains the landed work. Build items run in their own clones and do not write this checkout.

| id | after | executor | mutates | evidence bar | verify |
|---|---|---|---|---|---|
| land-112 | | orchestrator (main session) landing | yes | Is 112 landed, closed, validated and gated on the integration head? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh land-112 |
| land-reca | land-112 | orchestrator (main session) landing, lane by cli-opencode deepseek-v4.1-flash max | yes | Are 004 to 020 records lane packets landed, closed, validated and gated? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh land-recA |
| land-recb | land-reca | orchestrator (main session) landing, lane by cli-mistral-vibe mistral-5-flash | yes | Are the 023 to 055 records lane packets landed, closed, validated and gated? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh land-recB |
| land-recc | land-recb | orchestrator (main session) landing, lane by cli-opencode deepseek-v4.1-flash max | yes | Are the 005 to 085 records lane packets landed, closed, validated and gated? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh land-recC |
| land-recd | land-recc | orchestrator (main session) landing, lane by cli-mistral-vibe mistral-5-flash | yes | Are 052 (superseded by 089), 059 (superseded) and 080 (closed with no history rewrite) recorded as the operator decided in landed.log, landed, validated and gated? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh land-recD |
| land-fixa | land-112 | orchestrator (main session) landing, lane by cli-mistral-vibe mistral-5-flash | yes | Are the 001, 002, 003, 011, 031 and 032 fixes landed, closed, validated and gated? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh land-fixA |
| land-fixb | land-112 | orchestrator (main session) landing, lane by cli-opencode deepseek-v4.1-flash max | yes | Are the 053 and 056 fixes landed, closed, validated and gated? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh land-fixB |
| land-t030 | land-112 | orchestrator (main session) landing, lane by cli-mistral-vibe mistral-5-flash | yes | Are 030's child phases 002 terminal screen and 003 privacy guardrails landed, closed, validated and gated, with 001 and the parent closed? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh land-t030 |
| land-p096 | land-112 | orchestrator (main session) landing, lane by cli-opencode deepseek-v4.1-flash max | yes | Are the Xcode previews landed, closed, validated and gated? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh land-p096 |
| land-records | land-112 | orchestrator (main session) landing | yes | Are 087 to 095 and 107 to 109, built and landed before this loop, closed and validated with their Status lines no longer naming a build branch? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh land-records |
| build-110 | land-112 | cli-opencode deepseek-v4.1-flash max | no | Does the 110 lane clone hold its committed packet and a summary? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh build-110 |
| land-110 | build-110 | orchestrator (main session) landing | yes | Is 110 landed, closed, validated and gated? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh land-110 |
| build-111 | land-110 | cli-opencode deepseek-v4.1-flash max | no | Does the 111 lane clone hold its planned and built packet and a summary? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh build-111 |
| land-111 | build-111 | orchestrator (main session) landing | yes | Is 111 landed, closed, validated and gated? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh land-111 |
| land-c061 | land-111, land-fixb, land-t030, land-p096 | orchestrator (main session) landing, lane by cli-opencode deepseek-v4.1-flash max | yes | Are 061's child phases 002 to 006 each landed, closed, validated and gated, with 001 and the parent closed? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh land-c061 |
| land-s075 | land-112 | orchestrator (main session) landing, lane by cli-mistral-vibe mistral-5-flash | yes | Is 075 Track B landed and gated, with Track A committed beyond origin/main on branch s075 of a clean Skilled scratch clone, including verify_swift_conventions.py? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh land-s075 |
| land-l077 | land-112 | orchestrator (main session) landing, lane by cli-opencode deepseek-v4.1-flash max | yes | Is the local transcriber skill mode landed, closed, validated and gated? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh land-l077 |
| land-r086 | land-112 | orchestrator (main session) landing, lane by cli-mistral-vibe mistral-5-flash | yes | Is the Veil research landed with all ten planned port packets 097 to 106 scaffolded? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh land-r086 |
| build-veil | land-r086, land-c061 | cli-opencode deepseek-v4.1-flash max and cli-mistral-vibe mistral-5-flash lanes | no | Does the Veil port lane summary report every port packet 097 to 106? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh build-veil |
| land-veil | build-veil | orchestrator (main session) landing | yes | Are all ten Veil port packets closed and validated, and each one not superseded landed and gated? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh land-veil |
| plan-115 | | cli-opencode deepseek-v4.1-flash max (1214) planning lane, plan review by cli-mistral-vibe mistral-5-flash max | no | Is phase parent 115 scaffolded in the design lane with all eleven children 001 to 011 planned from the operator's design review picks and passing strict validation? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh plan-115 |
| build-115 | plan-115, land-veil | cli-opencode deepseek-v4.1-flash max (1214) build lane, design review per child by cli-mistral-vibe mistral-5-flash max | no | Does the design lane summary report every child 001 to 011 of 115? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh build-115 |
| land-115 | build-115 | orchestrator (main session) landing | yes | Are all eleven 115 children and the parent closed, validated, landed and gated? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh land-115 |
| review-1 | land-112 | cli-mistral-vibe mistral-5-flash deep review run by an orchestrator | no | Does the first deep review summary carry a REVIEWED-HEAD on HEAD, a COUNTS line and one FINDING line per P0 and P1? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh review-1 |
| fix-review-1 | review-1, land-veil, land-recd, land-fixa, land-s075, land-l077 | orchestrator (main session) landing, fixes by cli-opencode deepseek-v4.1-flash max | yes | Is every P0 and P1 the review 1 summary lists fixed by a commit after the reviewed head that names it, or rejected citing a path:line on HEAD, with the afterfix1 gate containing every fix commit? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh fix-review-1 |
| review-2 | fix-review-1, land-115 | cli-mistral-vibe mistral-5-flash and cli-opencode deepseek-v4.1-flash max review lanes | no | Does the second review summary carry a REVIEWED-HEAD that contains the fix-review-1 gate head, a COUNTS line and one FINDING line per P0 and P1? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh review-2 |
| fix-review-2 | review-2 | orchestrator (main session) landing, fixes by cli-opencode deepseek-v4.1-flash max | yes | Is every P0 and P1 the review 2 summary lists fixed by a commit after the reviewed head that names it, or rejected citing a path:line on HEAD, with the afterfix2 gate containing every fix commit? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh fix-review-2 |
| final-head | fix-review-2, land-records | orchestrator (main session) landing, sweeps by cli-opencode deepseek-v4.1-flash max | yes | Does the clean final head re-run clean on recursive strict validation, the convention, catalog, playbook, README-image and licence checkers, the MIT header list and the private term scan, carry a head-bound sweep log for done-checks and renders, build and gate at HEAD itself, and leave no packet or child phase open? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh final-head |
| install | final-head | orchestrator (main session) landing | no | Is the installed app built from the final head? | bash specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh install |

protected: specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh
failure cap: 3
baseline: skip land-112 because it landed and gated before the contract was pinned, and its verify passed at the integration head (operator approved 2026-12-19)
baseline: skip land-records because it landed and gated before the contract was pinned, and its verify passed at the integration head (operator approved 2026-12-19)
baseline: skip land-reca because it landed and gated before the contract was pinned, and its verify passed at the integration head (operator approved 2026-12-19)
baseline: skip land-recb because it landed and gated before the contract was pinned, and its verify passed at the integration head (operator approved 2026-12-19)
baseline: skip land-recc because it landed and gated before the contract was pinned, and its verify passed at the integration head (operator approved 2026-12-19)
baseline: skip land-recd because it landed and gated before the contract was pinned, and its verify passed at the integration head (operator approved 2026-12-19)
baseline: skip land-fixa because it landed and gated before the contract was pinned, and its verify passed at the integration head (operator approved 2026-12-19)
baseline: skip land-fixb because it landed and gated before the contract was pinned, and its verify passed at the integration head (operator approved 2026-12-19)
baseline: skip land-t030 because it landed and gated before the contract was pinned, and its verify passed at the integration head (operator approved 2026-12-19)
baseline: skip land-p096 because it landed and gated before the contract was pinned, and its verify passed at the integration head (operator approved 2026-12-19)
baseline: skip land-s075 because it landed and gated before the contract was pinned, and its verify passed at the integration head (operator approved 2026-12-19)
baseline: skip land-110 because it landed and gated before the contract was pinned, and its verify passed at the integration head (operator approved 2026-12-19)
baseline: skip land-l077 because it landed and gated before the contract was pinned, and its verify passed at the integration head (operator approved 2026-12-19)
baseline: skip land-r086 because it landed and gated before the contract was pinned, and its verify passed at the integration head (operator approved 2026-12-19)
baseline: skip land-111 because it landed before its start row, so the baseline verify ran after the landing; its after111 gate passed at 37a6ec9e (operator approved 2026-12-19)
baseline: skip land-c061 because it landed and its afterc061 gate ran before land-111 made it ready, so its baseline verify runs after the landing (operator approved 2026-12-19)

The final-head verify runs the recursive validator over the whole track, so record it with LOOP_VERIFY_TIMEOUT_MS=600000.
