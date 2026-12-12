# Pass 216: live systems, design note

These are the audit items the owner picked (12 Dec 2026). The goal was the smallest working version of each: server-authoritative and validated, with a default for every value, so the game behaves as before until the owner fills in IDs or publishes config values.

## Where the code lives

| Piece | File | Runs on |
|---|---|---|
| Shared rules (week/day clocks, siege window, featured mode, daily deals, clan goal, patron) with a self-test | `ReplicatedStorage/RTS/RTSLiveOps216.luau` | both |
| Live-tunable values and the tutorial A/B hook | `ServerScriptService/RTSLiveConfig216.luau` | server |
| Badges, the friend co-play bonus, the group reward and the rating nudge | `ServerScriptService/RTSSocial216.luau` | server |
| Weekly clan goal (stored on the clan record) | `ServerScriptService/RTSClanGoal216.luau` | server |
| Remote `LiveOps216` (RemoteFunction) and the world attributes | `ServerScriptService/RTSLiveOps216.server.luau` | server |
| The "Live" panel in the lobby | `StarterPlayer/StarterPlayerScripts/RTSLiveHub216.client.luau` | client |
| Hooks: match results, chapters, sieges | `RTSProfileService` (`addMatch`, `completeChapter`, `recordSiege`) | server |

`RTSServer` and `RTSClient` are not touched by these systems.

All player state is saved in `Data.Live216`, normalized in `RTSProfileService`.

## 7. Weekly live siege and a rotating limited-time mode

**Live siege:**
- It runs at a fixed weekly time: by default Sunday 18:00-19:00 UTC. The day, hour and length come from the `WeeklySiegeWeekday`, `WeeklySiegeHourUTC` and `WeeklySiegeMinutes` live config keys.
- It uses this week's existing "Beat This Siege" challenge (`RTSSieges.current`).
- The server publishes the window as `RTS.RTS_LiveSiegeStart216` / `RTS_LiveSiegeEnd216`, and the Live panel shows a countdown.
- **Reward:** finishing the week's siege while the window is open gives the "Siege Night" event crest (cosmetic) the first time, and 100 Royal Gold once per week. `recordSiege` checks the window against the server clock.

**Featured mode:**
- One mode from `{SwiftFFA, Coop2v2, Swift1v1, Swift2v2}` is featured each week, rotating by week number.
- The server publishes `RTS.RTS_FeaturedMode216`.
- Finishing a qualified match in that mode multiplies its Season XP by `FeaturedModeXPMultiplier` (default 2).

## 8. Cosmetic monetisation (cosmetic only)

**Daily deals:**
- Each UTC day, 4 Royal Gold skins are 25% off (`ShopRotationSize`). The pick is seeded by the day number, so every server agrees.
- Buying goes through `LiveOps216:BuyDeal`. The server checks that the skin is in today's deals, then charges the discounted price. Ownership rules come from `RTSCosmetics189.buy`.

**Starter pack (49 R$, developer product):**
- Contents: the "Starter Banner" crest plus 300 Royal Gold.
- It's offered only for 24 hours after the player's first finished match, and only until bought. A repeat purchase is still granted, but adds just the gold.

**Skin packs:** developer products in `RTSStore190.Bundles`, which the Skins menu already shows as "Coming soon" while their ID is 0. They bundle existing skins that are otherwise sold for Royal Gold:

| Pack | Price | Contents |
|---|---|---|
| Crest Collection | 250 R$ | Silver Rim, Ember Crown, Raven Sigil, Gold Rim |
| Frost Pack | 500 R$ | Frost Vanguard + Frost Hold |
| Sun Pack | 500 R$ | Sun Legion + Sun Court |
| Grand Armoury | 1,250 R$ | the Orc, Frost and Sun unit and building sets and the four crests |

**Royal Patron (subscription, 199 R$/month):**
- The server checks `MarketplaceService:GetUserSubscriptionStatusAsync` on join and every 10 minutes, and sets `RTS_Patron216`.
- Patron benefits:
  - 40 Royal Gold a day, claimed in the Live panel;
  - +50% Season XP on qualified matches;
  - the "Patron Crest" cosmetic, kept after the subscription ends.
- None of these affect battles.

**No paid random items are added.** The Robux Pet Chests stay behind the PolicyService gate from commit 92526c2.

## 9. Weekly clan goal

- Each clan has one shared bar per week (`RTSSieges.week`). It's stored on the clan record in `RTS_Clans_v1` and updated atomically with `UpdateAsync`.
- A qualified match by a clan member adds clan XP: a win adds 30, a loss adds 10. The target is `ClanGoalTarget` (default 3000).
- When the bar is full, every member who played at least one qualified match for the clan that week can claim one chest. It holds 1 Pet Chest (free, earned by playing, so no paid randomness) and 150 Royal Gold.
- The claim is checked on the server against the clan record and saved in the profile, so it can be claimed once per week.

## 1. Social

- **Badges** (`RTSSocial216.Badges`, ID 0 = off):
  - FirstWin, TenMatches, ChapterComplete, StoryComplete, FirstLiveSiege and ClanWin (a multiplayer win while in a clan).
  - Each is awarded once through `BadgeService:AwardBadge`, remembered in the profile, and retried on a failed call.
- **Friend co-play bonus:** +50% Season XP (`CoPlayXPBonus`) when another player on the same battle server who is in the match is a Roblox friend. Friendships are cached when players join, so match results never wait on a web call.
- **Group reward:** with `RTSSocial216.GroupId` set, a player who is in the group gets 100 Royal Gold once, on join.
- **Rating nudge:** Roblox has no API to open its rating dialog. After a player's first win, the Live panel shows a one-time note asking them to like the game on its page. It's controlled by `RatingPromptEnabled`.
