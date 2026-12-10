# Battle feel: siege blasts, projectile impacts, death knockback, damage numbers

Branch `claude/battle-feel` (from `main` cc13561). The change is client-side and cosmetic: no server, network or balance change.

## What changes in a fight

| Before | After |
|---|---|
| A catapult splash showed as a flat, opaque yellow disc ([before-02](research/battle-audit/before-02-clash-default-cam.jpg)). | It is now a **siege blast**: a flash core, a shockwave ring, voxel earth and grass chunks thrown in arcs, dust and smoke, a short orange light, a camera shake scaled by distance, and an explosion sound. |
| Arrows, bolts and spell balls vanished silently when they landed. | Each **lands with an impact**: arrows a dirt puff and splinters, bolts a bigger puff with sparks, war arrows embers, wizard bolts an ember burst with a ring and a light, cannon shots powder smoke. |
| A dying unit fell in place, then 8 small cubes shrank. | It is **knocked back** 2 studs with a hop, away from the nearest enemy, while it falls, then bursts into team-coloured voxel chunks and dust. |
| Health just went down. | Every hit sparks. A **heavy hit** (a fifth of the unit's health, or a kill) pops a big damage number: gold when your side dealt it, red when you took it. |
| The catapult stone trailed a long grey stick. | The stone now trails a short dust wake. |

Close camera, same 28 v 28 Army Sandbox fight:

| Before | After |
|---|---|
| ![](research/battle-audit/before-03-clash-close.jpg) | ![](research/battle-audit/after-t7.0.jpg) |
| ![](research/battle-audit/before-02-clash-default-cam.jpg) | ![](research/battle-audit/after-t15.0.jpg) |

More frames: `after-t5.25.jpg` and `after-t15.75.jpg`. A 12-second clip is in [after-fight-close.mp4](research/battle-audit/after-fight-close.mp4).

The damage numbers are `AlwaysOnTop` in the game. Studio's MCP screen capture leaves out `AlwaysOnTop` billboards (unit health bars too), so they were switched to depth-tested for the proof captures only.

## Files

- `src/ReplicatedStorage/RTS/RTSBattleFX.luau` (new ModuleScript): pooled impact effects. It also holds the projectile classifier, which mirrors the parts made in `RTSServer` `fireProjectile`, with an assert self-check.
- `src/ReplicatedStorage/RTS/RTSVisualWorld.luau`: hooks hits, numbers, knockback, landings, blasts and the death burst into the existing replica code. The per-unit `HitSparks` emitter and the 8-part tweened death poof are removed, so the new effects create no new parts.
- `src/ReplicatedStorage/RTS/RTSTerrainPresentation140.luau`: flat voxel ground tops use Plastic instead of SmoothPlastic (one line, client-only, restored by `T.restore` like before).
- `src/ServerScriptService/RTSServer.server.luau` (shared): `fireProjectile` sets `RTS_Arc` on bow and siege shots; the siege stone's server tween is now one straight line (the client draws the curve).
- `src/ServerScriptService/RTSWorldStream.luau`: forwards `RTS_Arc` in the effect packet.
- `src/ReplicatedStorage/RTS/RTSAudio.luau`: a new `Blast` sound kind with `rbxasset://sounds/impact_explosion_03.mp3`. That file ships with every client, so there is no asset upload.

## Performance budget (mobile is about 80% of players)

- Every particle effect comes from **one hidden anchor part** with shared ParticleEmitters, so no effect creates a part or emitter. The death burst uses one extra emitter per team colour (two in practice).
- A **token bucket** caps emitted particles at 360/s, or 140/s on Low quality. Low quality also halves each burst and turns the flash lights off.
- There are at most 4 big blasts per 0.5 s (more fall back to a small dust puff), 3 pooled PointLights without shadows, and 8 pooled damage numbers (4 on Low).
- Every effect is culled beyond 200 studs from the camera. The shake respects `RTS_ReducedMotion`.
- **Measured** in the test copy: the same 28 v 28 Field fight, 21 one-second samples each, using temporary timing hooks that were in the test copy only. `RTSVisualWorld` render time averaged 3.10 ms per frame on `main` and 3.23 ms on this branch (peak 7.43 and 7.19). WorldDelta handling was 14.4 ms/s on both. Frame rate stayed at 60 on both. Phone fps is **not measured**.

## Audit (roblox-visual-polish checklist, battle areas, before → after)

| Area | Weight | Before | After | Note |
|---|---|---|---|---|
| Combat VFX & feedback | 2 | 2 | 4.5 | Before: a flat yellow disc for splash, silent landings and a tiny poof. Now also first-contact clashes, arcing arrows and stones, stone ground shadows and fireball trails. |
| Unit readability | 3 | 4 | 4.5 | Team discs and cloth read well. The hit flash is softer, so team colours survive crowded fights. |
| Lighting | 2 | 4 | 4 | Preset A is active at runtime (ClockTime 15.6, Realistic, CC .12/.08, Bloom .3/1.6). |
| Ground & terrain | 3 | 3 | 4 | The white haze patch (sun glare on SmoothPlastic) is gone; scorch marks after blasts. Grass is still flat at the close camera. |
| Post-effects | 1 | 3 | 3.5 | A depth-of-field effect that follows the zoom softens the far map in battle (not on Low or in the lobby). Measured on, not yet looked at. |
| Performance | 1 | 3 | 3 | No regression in Studio; phones not measured. |

The UI, lobby and camera were not re-audited in this pass.

## Ranked fix plan (battle feel first)

- [x] **1. Siege and splash blasts** instead of the flat neon disc (this PR).
- [x] **2. Projectile impacts** for arrows, bolts, embers, magic and cannon shots (this PR).
- [x] **3. Death knockback** and a voxel chunk burst in team colour (this PR).
- [x] **4. Damage numbers** on heavy hits and kills, pooled and capped (this PR).
- [x] **5. Camera shake and an explosion sound** on nearby siege blasts (this PR).
- [x] **6. First-contact clash** (done). The first melee hit of a front (no clash within 30 studs in the last 8 s) plays a dust ring, a spark spray, a shockwave, a short shake and a lower, louder clang. In the 28 v 28 test: 99 melee hits, 2 big clashes.
- [x] **7. Arrows and siege stones arc** (done). `fireProjectile` stamps a visual-only `RTS_Arc` attribute (peak height, fire time, flight time); `RTSWorldStream` forwards it; `RTSVisualWorld` adds a parabola to the streamed straight path and points the arrow along the curve. Bowmen and Longbowmen lob (peak 2.5 to 7 studs), Crossbowmen fire almost flat (0.5 to 1.5), and catapult and trebuchet stones now fly a smooth curve instead of the old two-segment V. Damage, hit timing and line-of-sight are unchanged. **Touches the shared `RTSServer` file** (5 lines in `fireProjectile`).
- [x] **8. Sound layering** (done; assets uploaded 2026-12-09). Six new battle sounds made with ElevenLabs.
- [x] **9. Scorch marks** (done). Each siege blast leaves a soft dark burn (a smoke-texture decal), held 1 s, faded over 4 s. Pooled: 6 at most (Low 3), the oldest reused.
- [x] **10. Ground glare** (done). The lower-left white haze was the low sun reflecting off SmoothPlastic ground: `RTSTerrainPresentation140` turns battlefield ground into SmoothPlastic (visual audit fix 1). Flat tops now get Plastic, which keeps the flat stud colours but drops the glare, and the grass reads a little less lime. Cliffs and sides keep SmoothPlastic. Before/after: [haze](research/battle-audit/ground-haze-before-smoothplastic.jpg), [no haze](research/battle-audit/ground-haze-after-plastic.jpg). Turning environment specular to 0 did **not** remove it; the Grass material also removed it but adds a photo texture the art pass moved away from.
- [x] **12. Softer hit flash** (done). The hit Highlight went from 0.35 to 0.62 fill transparency. In crowded fights whole squads flashed beige and lost their team colour ([before](research/battle-audit/after2-scorch-old-flash.jpg), [after](research/battle-audit/after2-soft-flash.jpg)).
- [x] **13. Stone shadows, launch dust, fireball trails** (done, client-only). A lobbed catapult or trebuchet stone casts a soft round shadow on the ground (raycast to `RTSMap`), smaller and fainter the higher the stone, so the top-down camera can read where it will land; skipped on Low. The arm kicks up dust when it fires (`FX.launch`). Wizard fire orbs get a short glowing `Arcane` trail.
- [x] **14. Sounds fade with distance** (done). A positioned battle sound plays only within about 55 studs of the camera's focus, plus a quarter of the zoom distance; volume falls off linearly to that edge and drops further when zoomed out (to 0.66 at the default zoom, 0.3 at most). Voices are capped at 8 (was 12); Blade, Bow and ArrowHit are about 20% quieter. In the 24 v 24 Field fight, 77 sounds played 55 to 68 studs from the focus at about a fifth of their old volume.
- [x] **15. Diorama focus** (done, `RTSEnvironment134`). A `DepthOfFieldEffect` named IronvaleFocus follows the zoom every frame (focus = zoom distance, in-focus radius up to 50, far blur 0.22). It is off on Low, off in the lobby, and steps aside while the cutscene's own focus effect exists. Nobody has looked at it yet: screen capture shows only the UI.
- [x] **16. Cloud shadows** (done, `RTSTerrainPresentation140`). Soft cloud shadows drift slowly across the battlefield. One tiling image (`assets/textures/cloud_shadow.png`, made by `make_cloud_shadow.py`, uploaded as image 90745079535490) is laid as a world-aligned `Texture` on every open ground top and grass cap, and `T.step` scrolls them all at 10 Hz (2.6 by 1.1 studs/s). Hidden on Low; frozen under reduced motion; units and buildings are not shaded. Proving Grounds: 588 ground tops, 0.68 ms per update (about 7 ms per second). The image loads (moderation approved). Strength (`CLOUD_ALPHA=.5`) and tile size (320 studs) are guesses: nobody has seen it yet.
- [x] **17. Terrain surfaces** (done, `RTSTerrainPresentation140`). Grass tops get large soft sun-dried and lush patches (image 73044947345486, 260-stud tile), so a field is no longer one flat green. Cliff and rock block sides get blocky stone with strata seams, darker toward each block's base (image 114369301166611, 24-stud tile). Both come from `assets/textures/make_terrain_textures.py`. The grass, flower and stone scatter is denser (10-stud grid, 60% filled, cap 2600 parts, was 12, 50% and 1600). Cloud drift is now 5 Hz. Hidden on Low. Map by quinten200411: 1717 surface textures, 1185 cloud textures. In Edit mode a 4×4 grid of 37-stud tiles showed no seams. Before: [Amberleaf Hollow](research/battle-audit/terrain-before-amberleaf.jpg); after: [quinten map](research/battle-audit/terrain-after-quinten.jpg), [sandbox](research/battle-audit/terrain-after-sandbox.jpg).
- [x] **18. Border and mountains** (done, `RTSTerrainPresentation140`). The land past the playable rectangle gets the battlefield's meadow, patch and drifting cloud textures, plus a ring of pine clusters (boulders on ash and desert maps) that thins out and grows taller with distance. The landscape is CanQuery=false, so trees find open land from the parts' exact footprints and never stand on water or ridges. Pine Highlands: 120 trees (2 parts each) from 232 tries, on Balanced; High places about twice as many; Low shows none. Mountains are shaded by height: darker at the foot, lighter toward the peaks. Snow or grass caps now go on rock steps from 3.5 studs wide (was 5), and also on older-style rock maps. Snow maps get softer cloud shadows (0.72). Ground patches are softer (0.45). Before: [border](research/battle-audit/border-before-pine.jpg); after: [border](research/battle-audit/border-after-pine.jpg), [mountains](research/battle-audit/mountains-after-pine.jpg).
- [ ] **11. Phone check.** Run Low and Balanced quality on a real phone during a 28 v 28 fight.

## Battle sounds (ElevenLabs)

Made with ElevenLabs Sound Effects v3, four takes per prompt. I picked the takes with the sharpest attack and a single hit, trimmed the silence before the hit, faded the tail, and normalized them. The files are mono OGG, 7 to 29 KB each, in `assets/sfx/`.

| File | Sound | Plays when |
|---|---|---|
| `blast.ogg` (3.0 s) | catapult boulder hitting earth | a siege blast lands (replaces the engine explosion) |
| `arrow1.ogg`, `arrow2.ogg` (0.5 s) | arrow thunk into a wooden shield | an arrow or bolt lands (a new cue) |
| `clang1.ogg`, `clang2.ogg` (0.8 s) | sword on shield clang | a melee or cavalry attack (replaces the pitched `Sword Impact`) |
| `fall.ogg` (1.5 s) | an armoured soldier falling | a unit dies (a new cue) |
| `bow1.ogg`, `bow2.ogg` (0.75 s) | longbow string twang and arrow whoosh | a bow or crossbow shot is released (replaces the `Sword Impact` pitched to 1.7) |
| `magic1.ogg`, `magic2.ogg` (1.3 s) | fireball fire burst | a wizard fire orb lands (a new cue, `MagicHit`) |

In `RTSAudio`, the `SFX` table at the top holds the asset ids. A random take plays each time, at ±10% pitch. While a list is empty, the old sound plays; the two new cues (arrow hit and fall) stay silent. So this branch is safe to merge before the upload. The existing 12-voice cap and per-cue cooldowns apply (arrow hit 0.12 s, fall 0.3 s).

**Test:** I pointed a test copy at the local files (`rbxasset://sounds/ironvale_*.ogg`, copied into Studio's content folder) and ran the 28 v 28 sandbox fight. In about 20 s it played 290 cues, and every one loaded and played: 34 arrow hits, 48 blade clangs, 16 cavalry clangs, 28 blasts, 30 falls, plus the old bow, impact, magic and siege cues. I checked this from the play log; I can't hear the mix, so the volumes still need a listen.

**Licence:** these were made on an ElevenLabs **free** plan. ElevenLabs' free tier does not grant commercial use and requires attribution. Before a monetized game ships them, the owner should check ElevenLabs' current terms or upgrade to a paid plan.

**Upload:** done on 2026-12-09 under the game owner's account (user 5091457932). Ids: blast 77586536237454, arrow1 103749820891734, arrow2 111735147110249, clang1 125433964083659, clang2 132753883464648, fall 99718432081689. Second batch, same day and account: bow1 137075547217318, bow2 108443012733739, magic1 123263538881859, magic2 99347329344714. All four load in the test copy (`IsLoaded`, 0.75 s and 1.3 s); in a 16 s fight the bow cue played 23 times. They were in Roblox moderation review at upload time; until approved they may not play. Not yet heard in a real playtest.

## Playtest steps (what I ran)

1. I copied `outputs/f.rbxl` to `C:\claude\ironvale-battle-test\IRONVALE-Battle-Test.rbxl` and opened it in Studio. This is a disposable copy, never saved or published, and not the live place 78519905614067.
2. I synced every script from this branch into the copy through a local file server and `ScriptEditorService:UpdateSourceAsync`. A check confirmed 0 scripts differed from the branch.
3. **Test-copy only:** the unpublished copy cannot reach DataStores, so `RTSProfileService` errored on `GetDataStore` and stopped the server script. In the copy, `self.Store` falls back to an in-memory table when `game.PlaceId==0`. **This is not in the repo.** Do the same in your own test copy, or test in a published test place.
4. In Play mode I clicked Skip tutorial, closed the daily reward and opened Army Sandbox. I called `SandboxAction:InvokeServer("Set", {Layout="Field", A={Shieldman=6,Swordsman=6,Knight=4,Bowman=6,Wizard=2,Catapult=4}, B={Spearman=6,Halberdier=4,LightCavalry=4,Crossbowman=6,Longbowman=4,Catapult=4}})`, then `"Start"`.
5. Cameras: default, focus (0,3,-45) + offset (0,79.5,56); close, offset (0,30,26). Both are bound with `BindToRenderStep` on the client.
6. Second pass (clash, scorch, ground, flash): same steps in a fresh copy of the test place. A temporary counter in the copy only counted clashes (99 calls, 2 big). All six uploaded sound ids load from Roblox (`IsLoaded`, lengths 3.0/0.5/0.5/0.8/0.8/1.5 s). The 75 sandbox ground tiles came out Plastic. No new errors in the output (the `203785492` asset-type warning and `[ART98] Missing source` lines were there before).
7. Third pass (arcs): same fight in the same test copy. Per-frame tracking on the client: 66 arrows rose 1.5 studs on average above their straight line (max 3.2; each is seen only ~9 frames, and tracking starts mid-flight), 19 siege stones rose 4.8 on average (max 5.5), and wizard orbs stayed flat as intended. No new errors. Screen capture rendered no 3D view in this Studio session, so there is no arc screenshot.
9. Fourth pass (shadows, launch dust, fireball trails): same fight. 15 stones, every one with a shadow on the ground tiles (y 0.08) and always below the stone (gap 4.4 to 11.3 studs); 8 of 8 fire orbs had the trail. No new errors. No screenshot (the capture shows no 3D view in this session).
8. Results: no script errors in the output. All four effects are visible in a real fight, and the timing is as listed above.

## Owner steps before merge or publish

- Review the clip and the frames. Taste-check the blast size and the colours of the damage numbers.
- After merging, patch 7 scripts into the live place with the hash-check method (backup in `ServerStorage.RTSBackups`): new ModuleScript `ReplicatedStorage.RTS.RTSBattleFX`, plus `RTSVisualWorld`, `RTSAudio`, `RTSTerrainPresentation140` (needs images 90745079535490, 73044947345486 and 114369301166611, owned by the same account), `RTSEnvironment134`, and the server scripts `RTSServer` and `RTSWorldStream` (server and client must update together, or arcs simply stay flat). No Studio content, asset or map changes are needed.
- Nothing was pushed, merged, saved or published.
