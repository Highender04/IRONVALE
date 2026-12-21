# Bot defence: choke points and buildings (pass 230)

Branch `claude/bot-defence`. Files: `src/ServerScriptService/RTSServer.server.luau` (bot brain) and
`src/ReplicatedStorage/RTS/RTSBotTactics.luau` (rules plus their tests). No unit stats, costs or config values changed.

## What the bots do now

1. **Find the choke point.** Once per match, in the background, the bot walks the route its troops would take
   to the enemy (the same pathfinding as before: ramps and bridges yes, water and mountains no). Every 6 studs it
   measures how wide the walkable ground is, using the same floor, cliff, water and obstacle test that unit movement uses.
   The choke is the narrowest stretch on the bot's own half of the route, at least 35 studs from home, at most 170 studs out,
   and 30 studs wide or less. A single rock beside the road doesn't count, because the stretch has to stay narrow over 3 samples.
   No narrow stretch means open ground, and then the bot keeps its old rally point.
2. **Hold it.** With 8 or more troops, a home guard of 2 to 4 (shields, spears and archers, never horses or siege)
   stays at the choke's mouth in the battle formation (shields and spears in front, archers behind) and never joins waves.
   The rest of the army gathers 12 studs behind the guard instead of next to the Castle.
3. **Fight at the choke.** When enemies come within 45 studs of the line, the guard and every troop at home fight there.
   Melee steps out to block on a 28-stud leash, so it doesn't chase past the choke. Archers keep their place behind the line.
   Waves don't launch while that fight is on.
4. **Defend buildings.** A building or Castle that loses health counts as under fire for 8 seconds. While it does, the bot
   looks for attackers within 75 studs of it instead of 30, so archers and siege firing from range are found too
   (around the Castle: 95 instead of 70). Every troop at home answers. A wave or raid that is out is called back only when the
   troops at home can't outweigh the attackers by 20%, and the nearest group comes back first. A troop that is already
   fighting off an attacker isn't given a new order every tick.
5. **Fortify the choke.** Sentry and other shooting towers and Wall Towers go just behind the choke's mouth.
   Snare and caltrop traps go in the narrow part, spread out so they don't stack. With a choke, the bot adds a second
   Sentry Tower once it has a Barracks and 220 gold, and builds 3 traps instead of 2.
6. **No cheating.** The bot uses the same placement checks, gold costs, pathfinding and attack orders as before, so it plays by
   the same server rules as a player. It only sees enemies the way it did before (`aiEnemyUnits` and `canSee`), and the choke
   comes from map geometry, not from enemy positions.

## Rule tests

`RTSBotTactics.test()` went from 22 to 33 checks: open field (no choke), one rock (no choke), a bridge (found),
the mouth on our side, a gate too close to home, a narrower pass on the enemy half (ignored), a short map,
home-guard sizes, and who gets called back (home only, home plus the nearest group, everyone).
`bash tools/check/check.sh` passes: selene, luau-lsp (no unknown globals or syntax errors), and all lune rule checks.

## Studio playtests (live place, Hard bot, Singleplayer 1v1)

To get a fixed map, I moved the other maps out of `RTSMaps` on the play server only (that change ends with the playtest),
then joined through the normal `QueueAction` and `MatchAction` remotes. After stopping, the edit place still has all 32 maps.

| Map | What the bot found | What it did |
|---|---|---|
| Pine Highlands (mountains, ramps) | `Choke point: 27 studs wide, 48 studs from home along the road (route 114). Holding its mouth at (-42, 34).` | 2 Bowmen in formation at (-48,32) and (-49,35), the army rallying behind at (-56,35). Sentry Tower built at (-51,42), beside the mouth. 3 Snare Traps at the choke (-30,35). They all landed on the same spot, which is now fixed (see below). |
| Snowy Valley (mountain pass) | `Choke point: 12 studs wide, 96 studs from home along the road (route 203). Holding its mouth at (-64, -31).` | 2 Bowmen in formation at (-69,-26) and (-67,-24), the army rallying at (-71,-17). |
| Map by quinten200411 (2 bridges) | `Choke point: none (open ground, 23 samples over 134 studs).` | Correct: the castles at (±108,0) meet through the open middle, and both bridges, at (78,73) and (-64,65), are side routes. The bot keeps its old rally line. |

**Reaction tests.** I couldn't steer a real army into the bot's base: my test troops, ordered through the normal remote,
got stuck near my own Barracks ("Blocked"). So I placed copies of my own units (team 1) on the play server,
and the bot treated them as attackers. The copies aren't registered with combat, so they take no damage. These tests show
what the bot decides and how fast it moves, not who wins the fight.

- **Pine Highlands, attackers at the choke:** within 4 s, 16 bot troops had the objective `Defend` and stood on the attackers
  at (-24..-4, 15..40). The snare traps count as buildings, so the building-defence path fired here, not the choke fight.
- **Snowy Valley, attackers next to a farm while a raid and a wave were out:**
  `[RTS AI] Base under attack (1760 vs 41 at home): calling the army back to defend.` was printed twice, once for the wave and
  once for the raid. Within 4 s the raiders at (-2,-89) and the wave at (22..39,-103) had switched to `Defend`.
  In an earlier run, the raiders were home at (-72,23) about 12 s after the attack started.

![Pine Highlands choke](pine-highlands-choke.jpg)

The screenshot is the player's view of the Pine Highlands choke area. Fog of war hides the bot's troops from the player,
so the positions above come from the server.

## Not tested

- A real fight at a choke between two armies, including whether the choke fight (`Holding the line`) beats a real attack.
- How the home guard changes win rates. It takes 2 to 4 troops out of each wave once the bot has 8 or more.
- Story chapters, 2v2 and FFA bots. The same code runs there, but I didn't play them.
- Easy and Normal difficulty. All tests used Hard.

## Fix found in testing

All 3 traps went on the exact same spot, because flat traps don't block each other's footprint. Trap placement now skips
any spot within 3.5 studs of a trap of the same kind. This is patched in the repo and the live place, but I didn't replay it.
