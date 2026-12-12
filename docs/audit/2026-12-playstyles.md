# IRONVALE playstyles: balance and fun, December 2026

**What this covers:** which strategies exist today, which work, which are dead, and how to get 4-6 viable and fun playstyles.

**Where the numbers come from:** the assembled `ReplicatedStorage.RTS.Constants`, read in Studio Edit from the open place, with `RTSBalance214` applied as on `claude/game-audit`. Unit stats are from `docs/balance/table.md`.

**Caveat:** every fight result here is paper maths, not a playtest. Nothing was played, edited or saved in Studio.

## Ranked summary

| # | Proposal | Type | Work | Playtest? |
|---|---|---|---|---|
| 1 | Make King's Hill a real objective: holding it pays gold, every match (#B1) | New mechanic | M | Yes |
| 2 | **Built.** Burnt Farms: a raided Farm plot can't be rebuilt for 45 s; Thief theft 24 → 32 (#A1) | Small mechanic + numbers | S | Yes |
| 3 | **Built.** Siege fix: Catapult range 33 → 38, building multiplier .65 → .8; Castle damage 12.5 → 10 (#A2) | Numbers | S | Yes |
| 4 | Doctrine pick at minute 5: a second, smaller choice (#B2) | New mechanic | M | Yes |
| 5 | **Built.** Revive air: Gryphon 100 → 70 g, Wyvern 100 → 80 g and HP 14.5 → 20 (#A3) | Numbers | S | Yes |
| 6 | Tone down Citizen Levy (25% → 15% cheaper) and buff the Keep's income (20 → 30 g/min) (#A4) | Numbers | S | Light |
| 7 | Mid-match events: Dusk raid, Harvest fair, Supply caravan (#B3) | New mechanic | M-L | Yes |
| 8 | Mercenary camp: hire neutral troops on the map (#B4) | New mechanic | L | Yes |
| 9 | King levels up from fights (hero growth) (#B5) | New mechanic | M | Yes |
| 10 | Hornbearer 45 → 35 g, horn bonus +8% → +12% (#A5) | Numbers | S | Light |

The biggest lever is **#1 with #3**. Today the safe plan is to sit behind the Castle. An objective in the middle that pays out, plus siege that can actually break a Castle, gives the raider, the siege player and the boomer a reason to leave home.

---

## 1. Today's playstyles, from the data

### The baseline numbers

**Economy:**
- Players start with 100 gold, and the Castle pays 20 g/min.
- A Farm costs 10 g and pays 15 g/min, so it pays back in 40 s. The first 3 are at full yield; after that they yield 74%, then 59%, and so on.
- Farms are limited by farm spots: about 13 on a 1v1 map, 29 on a 3v3 map. So the economy is mostly **taken by map control**, not built.

**The Castle** has 175 HP, deals 12.5 damage every 1.27 s (9.8 DPS) at **range 40**, and can fire at air. Each garrisoned troop adds 4% fire rate, up to 20%. Repairs are free.

**Buildings:**

| Building | Cost | Build time | Trains |
|---|---|---|---|
| Barracks | 45 g | 14 s | Swordsman, Spearman, Shieldman, Halberdier, Commander, Hornbearer, Bandit, Thief |
| Archery Range | 45 g | 14 s | Bowman, Crossbowman, Longbowman, Bola |
| Stable | 40 g | 20 s | Scout, Light Cavalry, Knight, Mounted Archer, Beast Tamer |
| Siege Workshop | 120 g | 28 s | Ram, Catapult, Ballista, War Wagon |
| Trebuchet Workshop | 150 g | 40 s | Trebuchet |
| Aviary | 100 g | 22 s | Gryphon, Wyvern |

- Battle train time is ×0.8.
- **Playstyles (King covenants):** you pick 1 of 8 (`King.MaxPerks=1`). Vanguard Oath, Citizen Levy and Ironbound Order are free. Border Raiders costs 75 Royal Gold; Siegewright Guild, Merchant Charter and Admiralty Charter cost 100; Ember Covenant costs 125 (`RTSProgressionRules87`).
- **Bots** build the units in their covenant's `AIPreference` list (`RTSServer.server.luau:6032`).

### Each playstyle

| Playstyle (covenant) | What it does in numbers | Verdict |
|---|---|---|
| **Infantry rush** (Vanguard Oath, free default; Citizen Levy, free) | Barracks plus 5 Swordsmen ≈ 145 g, so the first wave comes at about 2:00-2:30. Swordsmen do 6.67 DPS/100 g, the best among units used early. Vanguard adds +20% attack speed. Levy makes Swords 15 g (8.9 DPS/100 g) and trains 35% faster. | **Dominant early, but it can't finish.** Against a Castle, 10 Swords deal about 8.7 DPS to a 175 HP Castle. That takes about 20 s, and the Castle kills one Sword every 2.5 s. So a rush wins fights on the field and loses at the gate. |
| **Farm boom** (Merchant Charter) | Farm upgrade costs 30% less, investments pay 35%, and Markets now add full-yield Farms (pass 216). The ceiling is the farm spots you hold. The Keep pays 20 g/min for 180 g, so it pays back in **9 min**. | **Viable but invisible.** Booming means taking the centre Farms, which every style already does (bots: `CentreRush`). The Keep is a dead economy building. |
| **Turtle** (no covenant; towers + Castle) | Wall: 15 g for 93.5 HP (6.2 HP per gold). Sentry Tower: 40 g, 2.9 DPS. Wall Tower: 20 g. Plus the Castle's 9.8 DPS, 10-troop garrison and free repair. | **Too strong.** Nothing on the map forces you out, and there's no end clock (see the gameplay report, #1). Turtling can't lose quickly, so it can't win quickly either. Matches drag. |
| **Cavalry/thief raid** (Border Raiders) | Light Cavalry: 45 g, speed 22, but only 0.95 DPS against buildings (a Farm takes 31 s each). Bandit: 25 g, steals 24 g every 16 s. Thief steals treasury gold (+50% and a faster channel with the covenant). | **Weak payoff.** A Farm costs 10 g and takes 10 s to rebuild, and a Builder costs 10 g. A successful raid costs the victim about 20 g and a few seconds. A raider needs targets that hurt. |
| **Elite core** (Ironbound Order, free) | Knight (45 g, 30 HP): +25% HP, +15% damage. Shieldman (20 g) takes 0.32× direct damage: about 119 effective HP against arrows for 20 g and 2 housing. | **Viable, with a clear counter:** Spearmen (+3.2 vs cavalry, so 21 DPS/100 g against Knights) and splash (Shieldmen take 1.5× splash). Healthy. |
| **Siege push** (Siegewright Guild) | Against a 175 HP Castle: a Catapult does 2.5 DPS, **range 33 < Castle 40**, so it takes 70 s inside Castle fire. A Ram does 2 DPS with 240 HP and takes 0.35× arrows, so it survives about 69 s and kills the Castle in 87 s alone. A Trebuchet does 5 DPS at **range 43 > 40**, taking 35 s and staying safe, but needs 150 g + 40 s for its workshop. Siegewright adds +25% building damage and 35% faster building. | **Only the Trebuchet works.** The Catapult is outranged by the thing it exists to kill. Plain Swordsmen deal more building damage per gold (4.3/100 g) than a Catapult (2.8/100 g). |
| **Caster** (Ember Covenant) | Wizard: 60 g, 4.58 DPS/100 g, splash radius 6, +1.2 vs cavalry. 8 spells cost 40-100 g, with a 16-32 s prep and 35-90 s cooldowns. Ember: +35% splash, spells prepare 35% faster. | **Viable support,** and the natural answer to Levy blobs and Shieldmen. Healthy. |
| **Air** (Aviary) | Gryphon: 100 g, 2 DPS/100 g, 16 HP. Wyvern: 100 g, 1.67 DPS/100 g, 14.5 HP. Every archer, Wizard, Bola, Beast Tamer and the Castle can hit air. | **Dead.** The worst damage per gold, the worst HP per gold, and everything shoots it. |
| **Beast handler** | Beast Tamer: 70 g (pass 216) plus 2 hounds at 0.96 DPS each, about 2.9 DPS/100 g, mark and hunt. | Niche. Fine as a flavour pick, not a plan. |
| **Naval** (Admiralty Charter) | 7 of 20 PvP maps have water. | Map-locked. Fine as is: a covenant you pick on water maps. |

### Who beats whom (paper, mid-game, equal gold)

Each row says how that playstyle does against each column. **W** = usually wins, **L** = usually loses, **=** = even or depends on play. The reasons are in the table above.

|  | Rush | Boom | Turtle | Raid | Elite | Siege | Caster | Air |
|---|---|---|---|---|---|---|---|---|
| **Rush** | = | W (field) | L (at the gate) | W | L (Shieldmen) | W | L (splash) | W |
| **Boom** | L early | = | = | W (more Farms) | = | L late | = | W |
| **Turtle** | W | = | = | W | W | **L only to Trebuchet** | = | W |
| **Raid** | L | L (low payoff) | L | = | L (Spears) | W (catch siege) | = | W |
| **Elite** | W | = | L | W | = | = | L (splash) | W |
| **Caster** | W | = | L | = | W | = | = | W |
| **Air** | L | L | L | L | L | L | L | = |

**What the table shows:**
- **Turtle** has no bad matchup except a late Trebuchet. The Castle is the strongest unit in the game.
- **Raid** has no good matchup except catching siege. Its targets are too cheap.
- **Air** loses to everything.
- The **Rush → Elite/Caster → Rush** triangle is healthy, but it only decides the field, never the match.

---

## 2. What well-loved RTS games do (patterns, not copies)

- **A rush / boom / turtle triangle where every corner works.** Players credit Age of Empires II's longevity to all three being viable. They also note that rushes are stronger at low skill, so a dominant rush poisons beginner play ([AoE forums](https://forums.ageofempires.com/t/meta-boom/234898?page=5), [Medium: Turtle < Expand < Rush](https://medium.com/how-to-be-good-at-real-time-strategy-games/how-to-be-good-at-real-time-strategy-games-pt-1-41012b02eb52)). In IRONVALE, the turtle corner has no counter.
- **Map-control objectives that drain the side that sits back.** In Company of Heroes, holding most victory points drains the enemy's score, so fights happen at the points instead of at bases ([Prima: point types](https://primagames.com/eguides/company-of-heroes-2-eguide/multiplayer-maps/map-strategy/point-types), [coh2.org](https://coh2.org/guides/107552/know-your-map-victory-point-mechanics)). IRONVALE already has King's Hill, but it only pays a Pet Chest.
- **A meaningful mid-match choice.** Age of Empires IV's landmarks make each age-up a choice between an economic and a military path, picked against your opponent ([Windows Central interview](https://windowscentral.com/age-empires-4-preview-event-interview), [Tom's Guide](https://www.tomsguide.com/news/age-of-empires-iv-preview)). IRONVALE picks once, before the match, and only one covenant.
- **Asymmetry inside a shared frame.** "Semi-symmetrical" factions that share most rules but have a few signature differences ([Tom's Guide](https://www.tomsguide.com/news/age-of-empires-iv-preview), [History Hit review](https://www.historyhit.com/gaming/age-of-empires-iv-review/)). IRONVALE's covenants already work like this, and that's the right base.
- **Heroes that grow, plus soft anti-snowball rules.** In Warcraft III, heroes gain levels from fighting; neutral camps give less experience as heroes grow; upkeep taxes very large armies. The designer defended upkeep as "a really good dilemma" ([Warcraft wiki: Hero](https://warcraft.wiki.gg/wiki/Hero_unit), [Warcraft III evolution guide](https://warcraft.wiki.gg/wiki/Warcraft_III_evolution_guide)). IRONVALE's King has an aura but never grows.
- **Events and phases against sameness.** Use a mix of small and large events, keep disruptive ones rare, and use match phases to make games feel different ([Game Developer: event-driven design](https://www.gamedeveloper.com/design/how-event-driven-game-design-keeps-the-player-guessing), [Game Developer: phases in games](https://www.gamedeveloper.com/design/phases-in-games)).
- **Comebacks stay possible, but subtly.** See the gameplay report's sources ([Wayward Strategy](https://waywardstrategy.com/2020/07/06/anti-snowball-design/)).
- **Counters must be usable, not just exist.** StarCraft II's design director on counters that exist but go unused, and on attack timings that can't be defended without specific chokes ([Game Informer interview](https://gameinformer.com/b/features/archive/2010/04/08/an-extensive-interview-with-starcraft-ii-design-director), [PC Gamer interview](https://pcgamer.com/starcraft-ii-heart-of-the-swarm-mega-interview-with-dustin-browder)).

---

## 3. Proposals

### A. Balance fixes, so 5-6 styles are viable (numbers, all in `RTSBalance214` or a pass 217)

**A1. Raids that hurt (small mechanic + numbers). Playtest.**
- **Change:** a destroyed Farm leaves its plot **burnt for 45 s**, so it can't be rebuilt. Bandit theft goes 24 → 32 gold.
- **Why:** a raid would cost the victim about 45 s × 15 g/min ≈ 11 g of lost income plus the Farm, and pull defenders out.
- **Files:**
  - `RTSServer` farm-spot placement check: one attribute, `RTS_BurntUntil`, on the spot;
  - `C.Economy` value;
  - the Bandit theft value (`C.Theft` or the Bandit's definition).

**A2. Siege that can break a Castle (numbers). Playtest.**
- **Catapult** range 33 → 38 (still inside Castle range 40 and short of the Trebuchet's 43). Building multiplier .65 → .8: (8+3.5) × .8 = 9.2 per 3 s ≈ 3.1 DPS, so a Castle falls in 57 s, not 70.
- **Castle damage** 12.5 → 10: infantry (13-16 HP) then survives a second shot. The Castle still holds against a lone rush (8 DPS).
- The **Trebuchet** stays the safe, slow, expensive option.

**A3. Revive air (numbers). Playtest.**
- **Gryphon** 100 → 70 g. Its job is fast interception, and at 70 g it's 2.9 DPS/100 g.
- **Wyvern** 100 → 80 g, HP 14.5 → 20. A splash bomber, it needs to survive one volley.
- **Optional:** Castle `CanTargetAir` stays, but its damage against air is ×0.6, so air can raid near a Castle and still pay for it.

**A4. Even out the free covenants (numbers). Light playtest.**
- **Citizen Levy** discount 25% → 15%: Swords go from 15 g to 17 g, about 7.8 DPS/100 g. That keeps the identity (cheap, fast) without being the best value in the game.
- **Keep income** 20 → 30 g/min: it pays back in 6 min, not 9. That gives boom and turtle players a real mid-game investment, and gives raiders a juicy target.

**A5. Support units (numbers). Light playtest.** Hornbearer 45 → 35 g; `C.Army.HornDamage` 1.08 → 1.12.

**What these fix in the table:**
- Turtle gets a real counter (A2) and an objective pulling it out (B1).
- Raid gets a payoff (A1).
- Air becomes a niche pick (A3).
- The free covenants stop being strictly best early (A4).

### B. New fun options that fit existing systems

**B1. King's Hill becomes an objective, not a lottery (M).**
- **Today** (`RTSKingsHill.luau`): 35% of matches get a circle; a lone King holds it for 15 s and wins one Pet Chest; bot Kings never count.
- **Proposal:**
  - Every PvP match gets the circle. It reappears every 4 min.
  - Holding it with the King plus at least 3 troops pays **+40 gold** to the holder's team, plus a short reveal of the enemy base.
  - Keep the Pet Chest as a once-per-day cosmetic bonus.
  - Bots contest it from Normal up.
- **Effect:** it gives the raider and the rusher something to fight over, and gives the turtle a cost for staying home. That's the Company of Heroes lesson.
- **Files:** `RTSKingsHill`, the `RTSServer` gold grant, AI target selection (`RTSServer`, the rally logic), and `RTSKingsHillFX` (visuals already exist).

**B2. A doctrine pick at minute 5 (M).**
- **Proposal:** a second, smaller choice of 1 from 3, shown to each player at 5:00, so the match gets a mid-game decision (the AoE IV landmark lesson). Examples:
  - **Granary:** +1 full-yield Farm.
  - **Forward Camp:** Outposts cost 25% less.
  - **Sappers:** siege building damage +15%.
  - **Hunters' Pact:** +1 hound per Beast Tamer.
  - **Watchfires:** Watchtower vision +20%.
- **Free for everyone,** so it isn't pay-to-win.
- **Files:** a new `RTSDoctrines217` definitions module, a server remote with validation, a small HUD card, and bots picking from their covenant's preference.

**B3. Mid-match events (M-L).** One event per match, at 7-10 min, announced 20 s ahead. Keep them rare and readable.
- **Dusk Raid:** 60 s of reduced vision (×0.7); raiders +15% speed.
- **Harvest Fair:** Farms yield ×1.5 for 60 s; raids hurt more.
- **Supply Caravan:** a neutral wagon crosses the map; killing it pays 80 g; cavalry's natural job.
- **Files:** a new server module, `RTSWorldLook201` for the Dusk lighting, and the `RTSServer` economy and fog hooks.

**B4. Mercenary camp (L).** A neutral camp on some maps. Pay 60 g to hire 3 troops of a type you can't train yet (for example Halberdiers early). It gives rushers and raiders a burst option. Files: map markers, a new server module, and `RTSArmyService` ownership.

**B5. The King grows (M).**
- **Proposal:** the King earns experience from nearby kills. At levels 2, 3 and 4 his aura radius grows (30 → 34 → 38) and his covenant aura effect gets +5% per level.
- **Soft anti-snowball:** experience from killing lower-value units shrinks, after the Warcraft III pattern. Losing the King resets his levels.
- **Files:** `RTSKingPerks`, `RTSArmyService`, and a HUD badge.

**B6. Cheaper options that fit today's code:**
- **Centre Farms bonus:** the map's middle Farm cluster yields +25%. Numbers plus a map attribute. It makes the existing bot `CentreRush`/`CentreGuard` behaviour a strategy for players too.
- **Bounty:** destroying an enemy Keep pays 60 g. Numbers plus one hook in `RTSBattleFeedback:hit`.

---

## What changed in code

Pass 217 built #2, #3 and #5 on `claude/game-audit`. Everything else here is still a proposal.

| Change | Where |
|---|---|
| A Farm destroyed in combat (0 HP) burns its plot for 45 s. The server refuses a Farm there with "This plot was burnt in a raid. It can be farmed again in N s." The plot turns dark and its label counts down ("BURNT 45s"). Bots skip burnt plots. Selling a Farm or a new round doesn't burn anything. | `RTSServer` (`V9.plotBurnt`, `releaseFarmSpot`, Farm placement, AI plot picks); `Economy.BurntFarmSeconds` in `RTSBalance214` |
| Theft takes up to 32 gold (was 24); the Thief tooltip number follows the value. | `RTSBalance214` (`C.Theft.Gold`) |
| Catapult range 33 → 38 and building multiplier .65 → .8; Castle damage 12.5 → 10. | `RTSBalance214` |
| Gryphon 100 → 70 gold; Wyvern 100 → 80 gold, HP 14.5 → 20. | `RTSBalance214` |

**Correction:** the 24-gold steal belongs to the **Thief** (`C.Theft`), not the Bandit. Bandits don't steal; they fight. Section 1 above has the original wording.

**Checks run:**
- `rojo build` passes.
- In Studio Edit, read-only: `RTSServer` with these edits compiles on top of the live source.
- `RTSBalance214.test()` passes 8/8.
- Applied to a copy of the live Constants, the final values are: Catapult range 38 and multiplier 0.8; Castle damage 10 at range 40; Gryphon 70 g; Wyvern 80 g and 20 HP; theft 32; burnt plots 45 s; Thief tooltip "up to 32".

**Not tested:** nothing was played. Still unchecked:
- the burn timer and its label in a live match;
- whether a Catapult at 38 range feels right against towers;
- whether air is now too strong.

## Sources

- [AoE forums: Meta Boom](https://forums.ageofempires.com/t/meta-boom/234898?page=5) · [Medium: Turtle < Expand < Rush](https://medium.com/how-to-be-good-at-real-time-strategy-games/how-to-be-good-at-real-time-strategy-games-pt-1-41012b02eb52) · [Game Developer: balance of power in RTS](https://www.gamedeveloper.com/design/the-balance-of-power-progression-and-equilibrium-in-real-time-strategy-games)
- [Windows Central: Age of Empires IV developer interview](https://windowscentral.com/age-empires-4-preview-event-interview) · [Tom's Guide: semi-symmetrical civilizations](https://www.tomsguide.com/news/age-of-empires-iv-preview) · [History Hit: AoE IV review](https://www.historyhit.com/gaming/age-of-empires-iv-review/)
- [Prima: Company of Heroes 2 point types](https://primagames.com/eguides/company-of-heroes-2-eguide/multiplayer-maps/map-strategy/point-types) · [coh2.org: victory point mechanics](https://coh2.org/guides/107552/know-your-map-victory-point-mechanics)
- [Warcraft wiki: Hero unit](https://warcraft.wiki.gg/wiki/Hero_unit) · [Warcraft III evolution guide](https://warcraft.wiki.gg/wiki/Warcraft_III_evolution_guide)
- [Game Developer: event-driven design](https://www.gamedeveloper.com/design/how-event-driven-game-design-keeps-the-player-guessing) · [Game Developer: phases in games](https://www.gamedeveloper.com/design/phases-in-games)
- [Game Informer: StarCraft II design director interview](https://gameinformer.com/b/features/archive/2010/04/08/an-extensive-interview-with-starcraft-ii-design-director) · [PC Gamer: Browder interview](https://pcgamer.com/starcraft-ii-heart-of-the-swarm-mega-interview-with-dustin-browder)
- [Wayward Strategy: anti-snowball design](https://waywardstrategy.com/2020/07/06/anti-snowball-design/)
