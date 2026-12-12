# Balance pass 214 (2026-12-12)

Branch `claude/balance-pass` from `main` 01c1557. Full tables: [table.md](table.md). Regenerate them with
`python docs/balance/balance_table.py > docs/balance/table.md`.

## How the numbers were taken

- Final values come from the assembled `ReplicatedStorage.RTS.Constants`, read in Studio Edit mode from the open
  live place. Nothing was edited, played or saved. The live place's `Constants`, `RTSBalance196`,
  `RTSReferenceDefinitions105` and the other RTS modules have the same source size as `main` 01c1557, so the
  assembled values are `main`'s. The snapshot is in [units_before.json](units_before.json).
- The damage model mirrors `RTSCombatRules`: (AttackDamage + best counter bonus) × the target's taken
  multiplier. Research, veterancy, King perks, pets, formations, the Commander aura and terrain are left out.
- "Edge" = equal-gold fight under Lanchester's square law: (DPS × HP ÷ cost²) of A over the same for B.
  Above 1, A wins. It ignores range, so ranged units do better in practice than the edge suggests, and melee
  units do worse.

## Changes (all in `RTSBalance214.luau`, applied last in `Constants`)

| Unit | Stat | Old → new | Why |
|---|---|---|---|
| Swordsman | GoldCost | 15 → 20 | Best damage per gold (8.9 DPS/100g) and HP per gold (10/10g) of any unit. The Marine is the same unit with +1 HP at 20g. Bowmen lost equal-gold fights 0.37 even before range. |
| Knight | GoldCost | 35 → 45 | Cheaper than Light Cavalry (45g) with more HP (30 vs 22). Beat Crossbowmen, which are meant to counter it, 2.3 : 1. |
| Crossbowman | GoldCost | 40 → 30 | Per gold it did less to Knights than plain Bowmen did (0.026 vs 0.033 strength). At 30g it beats Knights 1.28 and keeps level with Bowmen. |
| Longbowman | GoldCost | 35 → 25 | 0.83 DPS for 35g = 2.4 DPS/100g, half the Bowman's 5. The 1.5 s attack interval in `Constants` is overwritten to 3 s by the reference pass, so price is the lever. |
| Gryphon | AttackDamage | 2 → 4 | Billed as the Wyvern interceptor, but the Wyvern (same 100g) killed it first: 12 s vs 16 s. Now 8 s vs 12 s. |
| Catapult | BuildingDamageMultiplier | 0.45 → 0.65 | It fell 102 s to a Castle, against 63 s for the anti-troop Ballista. Now 72 s. |
| Ballista | BuildingDamageMultiplier | 0.55 → 0.35 | Now 96 s to a Castle. Its role is armoured troops and enemy siege. |

The HP, damage and attack intervals of the core roster stay at the values in `RTSReferenceDefinitions105`
("attack intervals verified"), so this pass changes prices and multipliers instead.

## Counter checks (equal-gold edge, >1 = first unit wins)

| Matchup | Before | After |
|---|---|---|
| Spearman vs Knight | 3.86 | 6.38 |
| Halberdier vs Knight | 1.89 | 3.12 |
| Knight vs Bowman | 1.86 | 1.12 |
| Knight vs Crossbowman | 2.30 | **0.78** (was wrong way round) |
| Crossbowman vs Knight | 0.43 | **1.28** |
| Knight vs Longbowman | 5.92 | 1.83 |
| Bowman vs Spearman | 1.73 | 1.73 |
| Bowman vs Swordsman | 0.37 | 0.65 (Bowmen have 25 range against 5; Swordsmen are armoured) |
| Crossbowman vs Swordsman | 0.30 | 0.93 (plus 24 range) |
| Swordsman vs Spearman | 3.32 | 1.87 |
| Gryphon vs Wyvern | 0.66 | **1.32** |
| Siege vs buildings | Ballista > Catapult | Trebuchet > Catapult ≈ Ram > Ballista |

## Flagged, not changed

- **Wyvern can attack aircraft.** The Balance Workshop block sets `Units/Wyvern/CanTargetAir = true`, but the
  Field Manual says Wyverns "cannot attack aircraft". This is an owner Workshop value, so I left it. Owner:
  decide which one is right.
- **ShieldPenetration has no effect on Shieldmen.** `takenMultiplier` returns the Shieldman's
  `DirectDamageTakenMultiplier` (0.32) before it reaches the code that reads `ShieldPenetration`. Ballista (0.6)
  and Crossbowman (0.65) penetration never apply. Crossbows still ignore shields on the primary bolt through
  `NeutralDirectAgainstShields`.
- **Values overwritten before the final Constants.** Examples: `Longbowman.AttackCooldown=1.5` (Constants line 1841)
  becomes 3. `BeastTamer` 130 HP / 4 damage / 230g and `WarHound` 85 HP / 11 damage become 13 / 0.4 / 90g and
  8.5 / 1.1 (reference ×0.1 scale, then a later price). `Castle.Damage=32` (pass 77) becomes 12.5. These are
  intentional layer orders, but the early numbers mislead anyone who reads them.
- **Beast Tamer is weak on paper:** 90g for 13 HP, 0.13 DPS of its own and two 8.5 HP hounds (2.3 DPS/100g in
  total). Its marked-target pursuit is not modelled here. Check it in a playtest before buffing.
- **Keep** fires 1.5 damage every 1.15 s for 180g; it is mainly an economy and garrison building.
  **Wall Tower** fires 1.25. Both were left alone.
- **Pets and bosses have no combat stats.** Pets (`RTSPets`) are ±3–5% perks near the pet. Campaign bosses are
  the `Boss` AI difficulty plus a covenant playstyle, not stronger units.
- Ships were checked (table.md) and left alone; they were tuned recently in the Workshop.

## Not tested

- No Studio playtest (owner rule). Nothing was synced to, saved in or published from the live place.
- What was checked: `RTSBalance214` compiled with `loadstring` in Studio memory and its `test()` passed (3/3).
  Applied to a copy of the assembled live Constants, it gave exactly the old → new values above, and the
  `UnitPrices` were updated too. The edit to `Constants.luau` is one `require` line, before `return C`.
- On sync, Rojo adds a new ModuleScript `ReplicatedStorage.RTS.RTSBalance214`. No manual Studio change is needed.
- AI build orders read prices from Constants, so bots will field slightly fewer Knights and Swordsmen and more
  Crossbowmen and Longbowmen for the same gold. Not checked in a match.
