# Pets expansion, Royal Pet Chest, new Pets menu (+ map and visual audit)

Branch `claude/pets-expansion` from `main` 2e74662.

## Changes
- **RTSPets**: 4 new species (40 pets now). Each perk uses an effect key the server already reads through `RTSKingPerks:modifier`, so no `RTSServer` change is needed.
  - Tortoise: DamageTaken ×0.95
  - Hawk: AttackSpeed ×1.04
  - Cat: Damage ×1.03
  - Dragonling: SplashRadius ×1.12

  Perks stay small sidegrades, and rarity is still cosmetic only.
- **Royal Pet Chest**: costs 900 Royal Gold only, with no Robux product, so it isn't pay-to-win.
  - Odds: Rare 55, Epic 35, Legendary 10, and never Common. The odds are listed in the menu.
  - Stored in the new field `Data.Pets.RoyalChests`. `normalize` defaults it to 0 for old profiles.
  - `P.Chests` describes both chest kinds. `open`, `buyChest`, `addChests` and `roll` take an optional `kind` that defaults to `"Pet"`, so every existing caller keeps working: daily rewards, match rewards and Robux products.
  - The self-check now covers Royal odds, never rolling a Common from a Royal chest, Royal open and buy, and buying with no gold.
- **RTSProfileService**: the `OpenPetChest` and `BuyPetChest` value picks the chest kind. Only `nil`, `"Pet"` or `"Royal"` are accepted; anything else returns "Unknown chest." The buy message names the chest.
- **RTSPetArt**: block models and 4 rarity coats for each new species.
- **RTSPetsClient**: the menu is rebuilt; the code that makes pets follow you is unchanged.
  - Header: "Found X / 40" and your gold.
  - Showcase of the equipped pet, turning in 3D, with Put away.
  - Two chest cards, each with a turning 3D chest, a count badge, the odds, Open, and Buy with gold.
  - Robux chest buttons, unchanged.
  - Species filter chips.
  - Collection cards: rarity border, an EQUIPPED tag, and dark silhouettes plus "???" for pets you haven't found.
  - Chest reveal: the chest shakes, bursts in the rarity colour, then the pet spins in with NEW! and Equip / Continue. Reduced Motion skips the shake.
  - The Home "Pets" button shows a red dot and "N chests to open!".

## Tested (disposable copy `C:\claude\IRONVALE-test-main.rbxl`, never the live place, not saved)
- The 4 changed scripts were pushed into the copy. In Play mode there were no script errors, and the `RTSPets` self-check passed (it runs on require).
- The menu renders with 10 filter chips, 40 cards with silhouettes, and both chest cards with their odds.
- The server rejects `BuyPetChest "Bogus"` with "Unknown chest.".
- **Not tested:** the reveal animation and a real chest open. The test player had 0 chests and the profile service isn't reachable from the command bar to grant some. To test, give your own test account a chest (win a match, or claim daily day 4), then open it.

## Owner, before publishing
- Nothing to change in Studio for pets. The Royal chest has no developer product.

## Map audit (all 35 maps: 31 in `RTSMaps` + 4 in `RTSSoloMaps`)
`RTSMapValidation.check` passes on every map in its own mode. That covers spawns, castles, farms, the middle farm, bridges and dry ground. Other findings:
1. **saltwind coast**: a stray **unanchored** `Part` (4×1×2, Sand red) at (224, 85.5, -18). It falls when the match starts. Anchor it or delete it in Studio.
2. **Shipwreck Cove has 22,509 parts** and **Volcano 1v1 has 11,105 parts**; the other maps have 600–4,700. Expect frame drops on phones. Most of the weight is `StudVoxels189` and the FloodTiles folders. Consider merging voxels into meshes, or lowering detail on Low quality.
3. The invisible colliders are on purpose (tree trunk collision, hidden castle merlons). No action needed.

## Battle lighting (RTSEnvironment134, client)
Correction to the first audit: Edit mode shows Studio's stored Lighting, but at runtime `RTSEnvironment134` sets the real values. Measured in a Sandbox battle:

| Setting | Before | After |
|---|---|---|
| OutdoorAmbient (fill light) | palette value, e.g. (128,124,120) | 12% darker, so shaded faces separate from lit ones |
| EnvironmentSpecularScale (metal shine) | 0.15 | 0.50 |
| Colour grade saturation / contrast | 0.08 / 0.12 | 0.16 / 0.18 |
| Bloom intensity / threshold | 0.30 / 1.60 | 0.42 / 1.15 (Ash 0.55) |

Lobby values are unchanged. Verified in a Sandbox battle in the test copy: all four new values applied, and there were no new errors in the console. The screen-capture tool rendered the 3D view black during play, so there is no screenshot comparison; judge it by eye in Studio.

## Still for the owner (Studio content)
- **The lobby is the flattest scene.** Its authored attributes `RTS_LobbyAmbient112` = (106,111,124) and `RTS_LobbyOutdoor112` = (158,152,137) are very bright. Try about (70,76,96) and (130,126,118).
- **Materials:** Plastic and SmoothPlastic are about 30% of map parts (Pine Highlands). Swap ground and rock to Grass, Rock and Ground materials in Studio.
- **Battles:** hit feedback (flash, dust, small shake, brighter trails) belongs to the `claude/battle-feel` work.

## Fix: green film over every map (RTSWorldLook201)
The horizon's `Far underlay` plane (2048×2048, BlockMesh ×4, so 8,192 studs wide) was placed at `Field - 0.6`. `fieldHeight` returns about 6 on these maps, so the plane sat 5.4 studs **above** the Ground top and covered the whole battlefield: a green film from above, a green sky from ground level. It's now placed at `min(Field or Sea, 0) - 1.5` in ground space. The owner confirmed in the test copy (Amberleaf Hollow) that the film is gone. The horizon hills are unchanged.

## Gameplay and Home screen pass
- **Battle feel** (RTSVisualWorld, RTSBattleFX): the hit flash is stronger (fill 0.62 → 0.5, a thin white outline, 0.12 → 0.16 s). There are more sparks per hit (5/10 → 7/14), and every hit now kicks up a small dust puff. The particle budget and Low-quality halving are unchanged.
- **Less walking** (RTSServer `V9.moveSpeedMultiplierForUnit`): troops that aren't attacking and haven't been hit for 6 s march ×1.25 (`V9.MarchBoost`, `V9.MarchCalm`). Fights run at normal speed, and the existing ×1.4 speed cap still applies.
- **Home for new players** (RTSHomeShell112): profiles with 0 finished matches see only Multiplayer and Singleplayer (with Tutorial). Beat This Siege, Army Sandbox and Survival appear after the first finished match.
- **Home redo** (RTSRewardsShop189, RTSPetsClient): the right column of eight stacked cards is now a 2×4 grid of icon tiles. Any child of `HomeRewards` with a `HomeTile` attribute joins it. On phones it's still one row of icons. Pets is a tile with a turning 3D icon of the equipped pet (a Fox when none).
- **Phones** (RTSWorldLook201): on touch-only devices or Low quality, the scenery around the map uses 16-stud blocks without shadows and skips the far mountain ring. On desktop it's unchanged at about 12k parts.

Tested in the test copy (`IRONVALE-test-main.rbxl`, not saved):
- A fresh profile shows 2 mode cards, and the tile grid renders with the Pets fox icon.
- The scenery builds on desktop (11,936 parts) with the ground plane at -1.5.
- No new console errors.
- **Not tested:** the march speed-up in an actual walk, the phone horizon on a real phone, and the hit effects in a live fight.
