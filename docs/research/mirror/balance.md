# Mirror Guard balance (2026-12-19)

A slow, expensive shield knight with a mirror shield. It sends arrows and wizard bolts back at the shooter.
Rules and numbers: `src/ReplicatedStorage/RTS/RTSMirrorGuardDefinitions.luau` (final values in `Constants.MirrorGuard`).
Server logic: `src/ServerScriptService/RTSMirrorGuard.luau`, called from `fireProjectile` in `RTSServer`.

## Final numbers

| | Mirror Guard | Knight (for comparison) |
|---|---|---|
| Cost / train time | **60 g / 24 s**, 2 housing, limit 3 | 45 g / 21 s |
| Health | 55 | 30 |
| Speed | 13.5 (slow; Shieldman is 14) | |
| Melee | 2 damage every 1.4 s (weak) | |
| Ranged damage taken | x0.4 | |
| Splash damage taken | x1.25 (siege and spells hurt it more) | |
| Unlock | Barracks, needs the **Armory** | |

Mirror (all in `Constants.MirrorGuard`, owner-tunable):

- `Crystals = 3`, `CrystalRegen = 4.5` s per crystal. Spent crystals on the shield go dark.
- `ShotsPerCrystal = 5`: one crystal is one flash of the mirror. Each arrow uses 1 shot of the flash. Each wizard bolt uses 2 shots (`Reflects` table).
- `ReflectDamage = 0.5`: the shot flies back at the shooter for half its damage. That return shot can never be reflected again.
- `ConeRange = 10` studs, `ConeAngle = 60`°, `Shoulder = 2.5` studs. Allies behind or beside the guard (seen from the shooter) are covered.
- No stacking: only the nearest guard that covers a shot is asked.
- Reflected: Bowman, Longbowman, Mounted Archer, Wizard, Wizard Tower.
- Never reflected: crossbow bolts, catapult and trebuchet stones, siege splash, Lightning, Meteor, Siegebreaker, melee. These never enter `fireProjectile`'s reflect check, because their kind isn't in `Reflects` or they don't go through it.

## Why one crystal is not one arrow

At IRONVALE's final scale a bowman hits for 1 damage and a troop has 15-38 health, so one arrow is about 7% of a troop.
With the literal rule (one crystal per arrow, one crystal back every 4.5 s), the mirror blocked 3 arrows and then about 1 every 4.5 s.
Eight bowmen fire 8 arrows a second, so the mirror did nothing measurable.

Things tried, in sandbox order:

1. One crystal per arrow, cheaper and tankier stats. Lost to 8 bowmen every time. The bowmen shoot the swordsmen, and the guard soaks nothing.
2. A 0.6 s window per crystal (everything in the window is reflected). Beat 8 bowmen. But 20 Longbowmen lost to their own synchronised volleys (172 reflections), so this was rejected as volley abuse.
3. **A flash of N shots per crystal.** Volley-proof: big groups still burn through it in a second. Final value N = 5. With N = 4 it only scraped a win against 8 bowmen.
4. Wizard bolts at 1 shot each: one guard and 4 swordsmen (140 g) beat 6 wizards (360 g) with the guard almost untouched, which made wizards useless. At a whole crystal per bolt, the wizards won with nothing lost (no different from a Shieldman). **2 shots per bolt** sits in between.

Setting `ShotsPerCrystal = 1` and all `Reflects` values to 1 gives back the literal first draft.

## Sandbox results (final build)

Army Sandbox, Field layout. Side A is always **1 Mirror Guard + 4 Swordsmen (140 g)**. "Blocked" is damage the mirror stopped. "Returned" is damage sent back at the shooters.

| Enemy (cost) | Result | Survivors | Flashes | Shots reflected | Blocked | Returned |
|---|---|---|---|---|---|---|
| 8 Bowmen (160 g) | **A wins** (3 of 3 runs) | Guard alone, 28 / 35 / 48 of 55 hp | 10-11 | 49-53 | 49-53 | 25-27 |
| 20 Bowmen (400 g) | B wins (2 of 2) | 19 bowmen | 5 | 25 | 25 | 12.5 |
| 20 Longbowmen (500 g) | B wins (2 of 2) | 18 longbowmen | 7 | 35 | 87.5 | 43.8 |
| 10 Crossbowmen (300 g) | B wins | 10 crossbowmen | 0 | 0 | 0 | 0 |
| 6 Wizards (360 g) | B wins (2 of 2) | 5 wizards | 4 | 8 bolts | 44 | 22 |
| 6 Knights (270 g) | B wins | 6 knights | 0 | 0 | 0 | 0 |
| 6 Light Cavalry (270 g) | B wins | 5 riders | 0 | 0 | 0 | 0 |
| 4 Catapults (360 g) | B wins | 4 catapults | 0 | 0 | 0 | 0 (unaffected) |

Controls, same layout, no Mirror Guard:

- Shieldman + 4 Swordsmen vs 8 Bowmen: A won with 2 alive.
- 4 Swordsmen vs 8 Bowmen: B won with 8 alive.
- Shieldman + 4 Swordsmen vs 6 Wizards: B won with 6 alive.

Against wizards, the guard costs them a unit and blocks 44 splash damage, where a Shieldman blocks nothing. They still win, so wizards stay a real answer.

How the targets were met:

- **Clearly beats ~8 bowmen:** won all 3 runs, with the guard left at 28-48 hp.
- **Loses to 20+ bowmen or longbowmen:** it loses clearly, and 20 longbowmen lose 2 units to their own arrows.
- **About 10 crossbowmen beat it:** they win with no losses.
- **About 6 knights or light cavalry beat it cheaply:** they win with 0-1 losses.
- **Meaningfully reduces wizard splash without making wizards useless:** see above.
- **Catapults unaffected:** 0 reflections.

Screenshots: `sandbox-vs-8-bowmen.jpg` (cyan mirror flash), `sandbox-vs-6-wizards.jpg` (taken on an earlier tuning, same visuals), `sandbox-vs-4-catapults.jpg` (far camera), `model-front.jpg` and `model-back.jpg`.

## Bots

The AI trains Mirror Guards at the Barracks once it has an Armory. It does so when the enemy has at least 4 reflectable shooters (bows and wizards), crossbows are under half of those, and it has fewer than 2 guards.

## Not tested

- Full matches where the AI actually decides to build the guard. The rule is in place but was not played out.
- Mounted Archer and Wizard Tower reflections. The same code path is used, but no sandbox run was done.
- Fire Rain, Lightning, Meteor and Siegebreaker against a guard in play. They are excluded in code, but were not played.
- Two or more guards together (the no-stacking rule is unit-tested in `test()`, but was not played).
- Crystal recolouring seen up close in a client. The flash was seen in game, but the crystals were not checked at close range.
- Only one run each for crossbows, knights, light cavalry and catapults (none were close).

## Manual Studio content (owner must save the place)

- `ServerStorage.RTSStudUnits189.StudVoxel_MirrorGuard` (38 parts) exists only in the place, not in the repo.
- Backups of every patched live script: `ServerStorage.RTSBackups.Before_MirrorGuard`.
- The live `RTSUnitMotion`, `RTSAudio`, `RTSVisualWorld`, `RTSServer` and `Constants` already had live-only edits that are in no branch. The Mirror Guard edits were added around them, so these five files differ from the repo by those older edits only.
