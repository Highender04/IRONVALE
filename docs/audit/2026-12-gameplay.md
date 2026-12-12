# IRONVALE gameplay research, December 2026

Scope: the match itself (pace, economy, roster, tech, maps and modes, controls, feedback). Playstyle balance (rush, boom, turtle, raid, siege, air) is in [2026-12-playstyles.md](2026-12-playstyles.md). Growth, monetisation and tech are in [2026-12-audit.md](2026-12-audit.md).

All numbers come from the assembled `ReplicatedStorage.RTS.Constants`, read in Studio Edit mode from the open live place, plus the source on `claude/game-audit`. They include balance pass 214 (`RTSBalance214`), which is merged on `main` but not yet synced to the live place. Nothing was played, edited or saved in the live place.

**Scoring:** impact (1-5) × ease (1-5).
- **Numbers** = a change to existing values only.
- **Mechanic** = new code or new rules.
- **Content** = owner work in Studio.

## Top 10

| # | Finding | Type | Impact | Ease | Score |
|---|---|---|---|---|---|
| 1 | Matches have no end clock: a Castle must fall, and the design target is 30/45 min | Mechanic | 5 | 3 | 15 |
| 2 | The first real fight against a bot comes at 3-6 minutes; Normal bots can idle up to 10 | Numbers + small mechanic | 4 | 4 | 16 |
| 3 | Swiftplay already exists but isn't the default; it should be the quick match | Numbers/config | 4 | 4 | 16 |
| 4 | The Castle is a fortress: 9.8 DPS, two-shots infantry, holds 10 troops and gets repaired | Numbers | 4 | 3 | 12 |
| 5 | Map vote shows raw file names ("Map by quinten200411", "saltwind coast") | Content | 3 | 5 | 15 |
| 6 | The results screen doesn't say why you won or lost | Mechanic | 4 | 3 | 12 |
| 7 | Market investments lose to Farms at every stage | Numbers | 3 | 4 | 12 |
| 8 | 45 units, 42 buildings and 70 upgrades (53 in the Blacksmith) for a Roblox audience | Mechanic | 4 | 2 | 8 |
| 9 | Fog of war forgets enemy buildings the moment they leave vision | Mechanic | 3 | 3 | 9 |
| 10 | Overlapping or weak units: Bola, Beast Tamer, Hornbearer, four siege engines | Numbers | 2 | 4 | 8 |

**Changed on the branch:** #2, #3, #5, #6, #7 and #10 are built (see "What I changed"). #1, #4, #8 and #9 are still proposals.

---

## 1. Matches have no end clock

- **Evidence:**
  - `checkVictory` (`RTSServer.server.luau:5078`) ends a match only when one team has the last standing Castle.
  - `C.Match.TargetDurationMinutes = {30,45}` (`Constants.luau:1667`) is read nowhere in the code.
  - Only the sandbox has a time limit (`RTSSandbox.luau:11`, 180 s).
- **Why it matters:**
  - GameAnalytics' 2025 Roblox report puts the median game session at about 10 minutes, and sees retention rise above about 19 minutes per session ([GameAnalytics](https://www.gameanalytics.com/cn/reports/2025-roblox-report), [summary](https://gamedevreports.substack.com/p/gameanalytics-key-roblox-and-roblox)). A 30-minute 1v1 that can stall longer is over the session most players have.
  - Clash Royale settled on a fixed 3-minute match plus overtime, with faster elixir at the end and a tiebreak on tower health ([Supercell, Nov 2019 update](https://supercell.com/en/games/clashroyale/blog/release-notes/november-update)).
  - Battle Aces was built around a full competitive RTS match in about 10 minutes ([PC Gamer](https://www.pcgamer.com/games/rts/battle-aces-lets-you-play-a-full-competitive-rts-match-in-just-10-minutes/)).
- **Change (mechanic):** a soft clock per mode.
  - Suggested lengths: 1v1 15 min, team modes 20 min, Swiftplay 10 min.
  - At the clock, "Siege Hour" starts: income doubles, and Castles can no longer be repaired.
  - After 3 more minutes, the team with the higher total Castle HP share wins, and the reason is shown on the results screen.
  - The clock values go in `Constants.Match`, which `RTSLiveConfig216` can make live-tunable.
- **Risk:** medium. It changes how every match ends. Bots need to push before the clock (they already have `AssaultDelay` and wave logic).

## 2. Time to the first fight against a bot

- **Evidence:**
  - `SingleplayerAI.Difficulties` (`Constants.luau:1789-1801`) sets the first assault at Easy 360 s, Normal 240 s, Hard 180 s and Boss 150 s.
  - The first wave also waits for research: Normal needs 2 upgrades, Hard 3. The cap is `TechWaitCap` Normal 600 s, Hard 540 s (`RTSServer.server.luau:7269`, `RTSBotTactics.techReady`).
  - A Normal bot short on research could idle for up to **10 minutes** before its first wave.
  - The guided opening is 8 steps (`RTSOpeningGuide.luau:84`). The audit's #6 already proposes a fight in under 90 s.
- **Change:**
  - **Numbers, done:** `TechWaitCap` Normal 600 → 420 s, Hard 540 → 360 s, in `RTSBalance214`. `AssaultDelay` is untouched, so no bot attacks earlier than its delay. It just stops waiting for research.
  - **Numbers, proposed:** for a player's first 3 matches, Easy `AssaultDelay` 360 → 240 and Normal 240 → 180, with smaller first waves (`AttackSize` 6 → 4).
  - **Mechanic, proposed:** a 2-3 unit scout raid on the player's Farms at about 90 s. It's harmless, but it gives an early fight and teaches defending.
- **Risk:** low for the done part. Medium for new players, so it needs a playtest.

## 3. Lead with Swiftplay

- **Evidence:**
  - `C.Match.Swiftplay = {IncomeMultiplier=2, StartingGoldMultiplier=2, TrainTimeMultiplier=0.5}`.
  - The default queue is `DefaultMode="1v1"`.
  - Swift modes exist (`RTSMatchModes86`), and the pass 216 featured mode already rotates them.
- **Change (config):**
  - Make "Quick match" queue Swift1v1 / Swift2v2 by default, and keep the classic mode as "Full war".
  - Pair it with #1 (a 10-minute clock for Swiftplay).
  - That's the Stormgate idea: lower the skill floor and the time cost, not the ceiling ([PC Gamer](https://pcgamer.com/games/rts/stormgate-developers-say-they-want-to-lower-the-rts-skill-floor-not-the-skill-ceiling-its-okay-to-be-a-high-skill-game)).
- **Risk:** low. It's a queue split, so watch queue times.

## 4. The Castle is too strong for early pushes

- **Evidence:**
  - `C.Castle` has MaxHealth 175, Damage 12.5 every 1.27 s (9.8 DPS), range 40, and holds 10 troops.
  - Most infantry has 13-16 HP, so the Castle kills one every 2.5 s.
  - Ten Swordsmen deal 0.87 DPS each to buildings (docs/balance table). They need about 20 s on a Castle and lose about 8 men in that time, before garrison fire and repair (Builder 0.5 HP/s, Repairman 1 HP/s).
  - A Catapult needs 72 s alone (`docs/balance/README.md`).
  - Together with #1, the defender is heavily favoured, so matches stall into turtling.
- **Change (numbers, needs a playtest):** try Castle Damage 12.5 → 9, so infantry survives one more shot. Or keep 12.5 and drop it to 9 only after minute 10, which needs the clock from #1.
- **Risk:** medium. It moves every early fight. This is the value to test first if matches run long.

## 5. Map names in the vote

- **Evidence:**
  - `RTSMapVoteServer.server.luau:362` sends `Name = template.Name`.
  - The client's `displayMap` (`RTSMatchClient.client.luau:284`) only strips `Solo_` and splits camelCase.
  - So players vote on "Map by quinten200411", "Volcano 1v1 By lightburt", "Rocky Forest 2v2 by LightBurt" and "saltwind coast".
- **Change:**
  - **Content:** rename the 4 map templates in Studio. Credit the makers in the map's description instead.
  - **Also needed:** update the references in `RTSCampaign` (AltMaps), `RTSOpeningGround160` and `C.Expansion.NavalMaps`, which use the names as keys.
  - **Alternative (small mechanic):** a `RTS_DisplayName` attribute read by `displayMap`.
- **Risk:** low, but a rename must update those three key tables in the same change.

## 6. Say why the match was won or lost

- **Evidence:**
  - The results screen (`RTSMatchClient.client.luau:390-412`) shows Victory/Defeat, the time and 4 totals: gold earned, troops lost, enemies defeated and buildings destroyed.
  - There's no timeline, no turning point and no advice.
- **Research:** post-game screens that teach use an army-value graph over time plus a few rule-based tips, such as idle workers or unused control groups ([Iron Curtain design docs](https://iron-curtain-engine.github.io/iron-curtain-design-docs/player-flow/post-game.html)). Age of Empires players ask for losses and per-fight efficiency, not just totals ([AoE forums](https://forums.ageofempires.com/t/is-posssible-to-get-a-better-match-summary-with-more-specific-statics/256838)).
- **Change (mechanic):**
  - Sample each player's army value and income every 15 s on the server, and draw a two-line graph on the results screen.
  - Add 2 tips picked by simple rules:
    - "Your Builder was idle for 2:10";
    - "You had 3 Farms, they had 6";
    - "8 troops died to the Castle: bring siege".
- **Risk:** low. The data already exists on the server.

## 7. Market investments lose to Farms

- **Evidence (economy):**
  - Starting gold is 100. The Castle pays 20 g/min.
  - A Farm costs 10 g and pays 15 g/min, so it pays back in 40 s. Its upgrade (25 g) takes it to 25 g/min.
  - The first 3 Farms give full yield; Farm n beyond that yields 1/(1+0.35×(n−3)), so the 4th gives 74% and the 5th 59% (`RTSGameplayRules.farmYield`).
  - A Keep costs 180 g for 20 g/min.
  - The Market costs 150 g. Its investments lock 150/300/600 g for 210 s at 20% profit, or 25% researched (`C.Investments`). 150 g earns 30 g, which is 8.6 g/min.
  - Even a fourth, diminished Farm (11 g/min for 10 g) beats it per gold. Only the Merchant Charter perk (35%) makes the Market a plan.
- **Healthy parts to keep:**
  - Farm diminishing returns and Loans (100-400 g at 25% interest) are good anti-snowball tools. Researchers recommend mostly built-in, subtle diminishing returns over rubber-banding ([Wayward Strategy](https://waywardstrategy.com/2020/07/06/anti-snowball-design/), [GameDev.net](https://nene.gamedev.net/forums/topic/698684-rts-design-techniques)).
  - Veterancy is mild (+10% at Elite).
- **Change (numbers, proposed):** let a Market lift the full-yield Farm cap from 3 to 4 (5 with two Markets). That makes it the mid-game economy choice instead of a trap.
  - Smaller alternative: base investment profit 20 → 25% and researched 25 → 30%. The Charter's 35% still leads, but the gap shrinks.
- **Risk:** low to medium. Bots plan Markets late (`SingleplayerAI.Late.Markets=2`), so they benefit too.

## 8. Too much to learn at once

- **Evidence:**
  - 45 units, 42 buildings, 70 upgrades, 8 spells and 8 King perks (live Constants).
  - 53 of the 70 upgrades are bought at the Blacksmith.
- **Research:**
  - Battle Aces cuts each match to an 8-unit deck picked before the match ([PC Gamer](https://www.pcgamer.com/games/rts/battle-aces-deckbuilding-rts-hands-on-preview/)).
  - Roblox strategy hits (Tower Defense Simulator, Toilet Tower Defense) gate units behind a small loadout ([The Gamer](https://www.thegamer.com/roblox-best-tower-defense-games/)).
- **Change (mechanic, bigger):**
  - For casual and Swiftplay, a "war band" of about 10 units, picked in the lobby. Presets exist per King perk (perks already carry an `AIPreference` list).
  - Keep the full roster for "Full war" and Ranked.
  - Smaller step: the Blacksmith shows only the upgrades for units you own.
- **Risk:** medium to high. It touches build menus and bots.

## 9. Fog of war forgets buildings

- **Evidence:** `C.FogOfWar = {HideEnemyBuildings=true, MemorySeconds=0}`. `MemorySeconds` is read nowhere in the code. A scouted enemy base disappears as soon as the scout leaves.
- **Change (mechanic):** show last-seen "ghost" buildings until a unit sees the spot again. That's standard in classic RTS, and it makes the Scout (vision 68) and Watchtower (vision 62) worth their gold.
- **Risk:** low. It's client-side drawing of data the client already received.

## 10. Units nobody needs, and overlaps

- **Evidence** (`docs/balance/table.md`, after pass 214):
  - Bola: 0.53 DPS per 100 g. Its job is a 3 s root on cavalry (`RTSUnitTexts201.luau:27`).
  - Beast Tamer: 0.15 DPS per 100 g of its own, plus two hounds (2.3 DPS/100 g total).
  - Hornbearer: +8% damage for 6 s, limit 1.
  - Four siege engines (Catapult, Ballista, Trebuchet, Ram), two flyers that overlap (Gryphon, Wyvern), and Knight vs Light Cavalry at the same 45 g.
- **Change (numbers, after a playtest):**
  - Bola root 3 → 4 s, or cost 25 → 20.
  - Beast Tamer cost 90 → 70.
  - Merge roles in the war-band presets (#8) rather than delete units.
- **Risk:** low. Check in a playtest first; the root and the hound hunt aren't in the paper model.

---

## Controls, maps and feel (checked, no big gap)

- **Controls:**
  - Desktop has control groups (Ctrl+1-9), attack-move (Q), patrol (P), follow (F), queueing (Shift), double-click same-type select, 4 formations and 3 stances (`C.Controls`, `C.Formations`, `C.Stances`).
  - Touch has Select army, Find idle Builder and Select castle buttons (`RTSHud.luau:82`) and a saved-groups panel (`RTSClient.client.luau:3911`).
  - Orders take up to 128 units.
  - **Not verified on a phone:** how many taps a control group or attack-move takes on touch. That's worth a device pass.
- **Maps:**
  - 20 PvP maps: 1v1 (5 plus story), 2v2 (6), 3v3 (6) and 1 FFA, plus 6 story, 3 survival and 1 siege map.
  - 7 PvP maps have water (`RTS_NavalEnabled`).
  - 1v1 maps are about 360 × 260 studs. A Swordsman (13.5 studs/s) crosses one in about 25 s, which is fine.
  - **Owner housekeeping:** `RTSSoloMaps` has only 4 solo versions, and `ServerStorage.RTSMapDrafts` holds about 50 drafts and autosaves in the live place.
- **AI:** it plans in Early (to 4 min), Mid (to 12 min) and Late phases. It guards the centre Farms (Normal 3, Hard 4 troops), raids from 300 s (Normal) or 180 s (Hard), and answers siege with Ironbolt Towers. That's solid. The only gap found is #2.
- **Feel:**
  - `RTSBattleFX`, `RTSBattleFeedbackView`, veterancy stars and the wounded state (speed ×0.85 under 25% HP) exist.
  - Readability in a 100-unit fight wasn't checked, since that needs a playtest.

## What I changed

| # | Commit | Change |
|---|---|---|
| 2 | `8929b7d` | `TechWaitCap` Normal 600 → 420 s, Hard 540 → 360 s (`RTSBalance214`). |
| 2 | `ddc8c47` | Rookie bots for a player's first 3 matches: Easy attacks at 240 s with 4 troops (was 360 s, 6); Normal at 180 s with 6 and no research wait (was 240 s, 10). `AI.level` reads the opponent's `RTS_Matches`. Hard and Boss are unchanged. |
| 10 | `ddc8c47` | Bola 25 → 20 gold, Beast Tamer 90 → 70 gold. The Bola root stays 3 s, because its role text (tooltip-cleanup branch) says 3 seconds. |
| 7 | `ddc8c47` | Each finished Market adds one full-yield Farm, up to 2 (`farmYield(C,index,markets)`). The Market's stats panel shows the bonus. |
| 3 | `2cca9ad` | The Play page opens on Swiftplay; the classic speed is labelled "Full war". A party of three falls back to Full war. |
| 5 | `6f82c47` | `RTSMapNames216`: Tidewater Crossing, Volcano Pass, Rocky Forest, Saltwind Coast. The maker is credited in the map inspector. Template names are unchanged. |
| 6 | `577d67b` | The server samples army value per team and Farms per player every 15 s and counts troops killed by Castle fire. The results screen shows a you-vs-strongest-enemy bar graph and one tip. |

- `RTSBalance214` is already applied last in `Constants` (`Constants.luau:2137`), so the change reaches the final values.
- Its `test()` passes 6/6 in Studio Edit. All edited files compile in Studio Edit (big files patched onto the live source). The sampler was tested with fake folders, and the map-name self-test passes.
- Applied to a copy of the live Constants: Bola 20, Beast Tamer 70, rookie Easy 240 s/4, rookie Normal 180 s/6, Easy itself still 360 s.
- Owner may want to rename the four map templates in Studio later. The friendly names are only in code for now.
- No playtest.

## Sources

- [GameAnalytics 2025 Roblox report](https://www.gameanalytics.com/cn/reports/2025-roblox-report) · [summary](https://gamedevreports.substack.com/p/gameanalytics-key-roblox-and-roblox)
- [Supercell: Clash Royale November 2019 update](https://supercell.com/en/games/clashroyale/blog/release-notes/november-update) · [Game Developer: deconstructing Clash Royale](https://www.gamedeveloper.com/design/clash-royale---deconstructing-supercell-s-next-billion-dollar-game)
- [PC Gamer: Battle Aces, a full RTS match in 10 minutes](https://www.pcgamer.com/games/rts/battle-aces-lets-you-play-a-full-competitive-rts-match-in-just-10-minutes/) · [Battle Aces deck preview](https://www.pcgamer.com/games/rts/battle-aces-deckbuilding-rts-hands-on-preview/)
- [PC Gamer: Stormgate lowers the skill floor](https://pcgamer.com/games/rts/stormgate-developers-say-they-want-to-lower-the-rts-skill-floor-not-the-skill-ceiling-its-okay-to-be-a-high-skill-game)
- [Wayward Strategy: anti-snowball design](https://waywardstrategy.com/2020/07/06/anti-snowball-design/) · [Game Developer: comebacks and marginal advantages](https://gamedeveloper.com/design/gameflow-some-pseudomathematics-about-comebacks-marginal-advantages-and-increasing-entropy-in-competitive-games) · [GameDev.net RTS design techniques](https://nene.gamedev.net/forums/topic/698684-rts-design-techniques)
- [Iron Curtain post-game design](https://iron-curtain-engine.github.io/iron-curtain-design-docs/player-flow/post-game.html) · [AoE forum: better match summary](https://forums.ageofempires.com/t/is-posssible-to-get-a-better-match-summary-with-more-specific-statics/256838)
- [The Gamer: best Roblox tower defense games](https://www.thegamer.com/roblox-best-tower-defense-games/)
