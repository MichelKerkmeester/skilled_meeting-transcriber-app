---
title: "Achievements"
description: "Achievements turn library milestones into tiered badges on eight tracks, celebrate one newly reached tier in a card and list every track in the Achievements section of Insights."
trigger_phrases:
  - "achievements"
  - "achievement unlocked"
  - "contribution milestone prompt"
  - "milestone prompt"
  - "star on github prompt"
version: 1.1.0.0
---

# Achievements

## 1. OVERVIEW

Achievements turn library milestones into tiered badges on eight tracks: meetings captured, hours transcribed, words dictated, notes written, people met, dictionary terms, templates used and day streak. Each track has six tiers with a count, a title and the date it was unlocked.

When a refresh of the history totals crosses a new tier, the dashboard shows one celebration card for the highest new tier. The card carries the badge, the tier title, what the next tier asks, a progress bar, the tier steps, the GitHub star and coffee asks the user has not given yet, Later and View in Insights. Insights lists every track in its Achievements section, and a tile opens the same card as a detail with Share image.

---

## 2. HOW IT WORKS

`AchievementTrack` holds the tier goals. The first meeting tier stays at 25 and the first word tier at 1,000, the old contribution milestones. `achievementTotals` in the store reads whole hours recorded, meetings with written notes, distinct templates and distinct people met from completed meetings, and `refreshHistoryStats` adds the word total, the meeting total, the longest streak and the dictionary term count.

`AchievementLedger` keeps the unlock dates in `AppConfig` under `achievement_ledger`. Its first complete scan seeds every tier the library already reached without a celebration, so a long-time user never sees a burst of old milestones. A later scan that crosses several tiers celebrates only the highest one, and the earlier track in order breaks a tie. A date stays after a deletion lowers a count. The ledger also stores which track still waits for its celebration, so a tier reached while no window is open, or just before the app quits, is celebrated on a later launch until the user answers the card. `refreshAchievements` shows at most one celebration per launch, and further unlocks in that launch wait in Insights. A gallery tile of an earned tier shows its date and how close the next tier is, or Every tier when none is left. A measure Insights also totals has the colour of its total. Share image on the detail card waits, with its reason, until the period has something to draw.

The star and coffee asks open the fork repository and the maintainer's coffee page. A click is stored in `contributionGitHubStarClicked` or `contributionBuyMeCoffeeClicked`, and the cards stop showing that ask. The Spread the word group of the About page, shown once the library has at least 1,000 dictated words, keeps its Post on X and LinkedIn text from `ContributionSocialShare`.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/transcriber-core/achievements.swift` | Shared | line 11: AchievementTrack declares the tracks, tiers, ledger and backfill |
| `native/sources/native-app/design-system/organisms/achievement-card.swift` | Handler | The badge, the celebration and detail card and the Insights gallery |
| `native/sources/native-app/controller.swift` | Handler | `refreshAchievements` records unlocks and offers one celebration per launch |
| `native/sources/native-app/dashboard-root-view.swift` | Handler | Shows the celebration card |
| `native/sources/native-app/insights-view.swift` | Handler | Places the Achievements section and the detail card |
| `native/sources/transcriber-core/dictation-store.swift` | Shared | `achievementTotals` reads the meeting based tracks |
| `native/sources/native-app/contribution-milestone-prompt.swift` | Shared | line 9: ContributionMilestoneAction keeps the support links. Line 30: ContributionSocialShare keeps the word-milestone share text and URLs |
| `native/sources/native-app/models.swift` | Shared | `AppConfig` stores the ledger and the clicked flags |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/achievement-tests.swift` | Automated test | Checks tier math, silent backfill, one celebration per unlock, a celebration no one saw, kept dates, the config round trip and the gallery render |
| `native/tests/transcriber-tests/contribution-milestone-tests.swift` | Automated test | Checks the share text and the completed word milestone |

---

## 4. SOURCE METADATA

- Group: Search and insights
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `search-and-insights/contribution-milestone.md`
- Origin: fork-changed (insights-achievements)

Related references:
- [insights.md](insights.md) - Shows the Achievements section
- [insights-share.md](insights-share.md) - Saves the image the detail card shares
