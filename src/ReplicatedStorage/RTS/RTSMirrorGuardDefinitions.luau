-- Mirror Guard: a late, slow, expensive shield knight whose mirror shield throws arrows and wizard bolts back.
-- Owner + friend design, balanced 2026-12 (docs/research/mirror/balance.md):
-- * Reflects only the kinds in M.Reflects (bows and magic). Crossbow bolts, siege stones, splash spells and melee
--   are never reflected, so crossbows, catapults, cavalry and swords stay its counters.
-- * Each reflection spends 1 of M.Crystals crystals; one comes back every M.CrystalRegen seconds. A reflection is one
--   flash of the mirror that sends back up to M.ShotsPerCrystal arrows or bolts. At IRONVALE's scale an arrow is ~7% of
--   a troop's health, so one crystal per arrow did nothing; a timed flash was abused by synchronised Longbow volleys
--   (20 Longbowmen lost to their own arrows). Sandbox runs 2026-12-19, docs/research/mirror/balance.md.
-- * A reflected shot hits nobody on the guard's side and flies back at the shooter for M.ReflectDamage of its damage.
--   The return shot is not a projectile of its own kind, so it can never be reflected again.
-- * Allies in a narrow cone behind the guard (seen from the shooter) are covered too. Only the nearest guard that
--   covers a target is asked, and it reflects only if it has a crystal: two guards never cover one shot or one unit twice.
-- Server: RTSMirrorGuard (ServerScriptService). Runs last in Constants, after pass 225, from the final values.
local M={}
M.Crystals=3
M.CrystalRegen=4.5 -- seconds per crystal (owner-tunable; the first draft had 2s, which made small archer groups useless)
M.ReflectDamage=.5 -- share of the shot's damage sent back at the shooter
M.ShotsPerCrystal=5 -- shots one crystal (one flash) sends back (1 = the first draft: one arrow per crystal)
M.ConeRange=10 -- studs behind the guard that are covered
M.ConeAngle=60 -- full cone angle in degrees, centred on the line from the shooter through the guard
M.Shoulder=2.5 -- an ally this close to the guard counts as beside it, whatever the angle
-- shots of a flash each kind uses: an arrow 1, a wizard bolt a whole crystal (with 1 like arrows, 6 Wizards (360g)
-- lost to one guard and 4 Swordsmen (140g) in the sandbox: magic must stay a real answer)
M.Reflects={Bowman=1,Longbowman=1,MountedArcher=1,Wizard=2,WizardTower=2}
-- Final stats, at the post-pass-214 scale (Swordsman 20g/15hp, Knight 45g/30hp, Shieldman 20g/38hp).
M.Stats={
 GoldCost=60,TrainTime=24,Housing=2,
 MaxHealth=55,WalkSpeed=13.5,
 AttackDamage=2,AttackRange=5,AttackCooldown=1.4,AggroRange=18,VisionRadius=32,
 RangedDamageTakenMultiplier=.4, -- steel plate: arrows that are not reflected still bite less (crossbows ignore it)
 SplashDamageTakenMultiplier=1.25, -- a tall shield is a big target for stones and blasts
}
local function copy(t)local r={}for k,v in t do r[k]=type(v)=="table"and copy(v)or v end return r end

-- Pure geometry (XZ plane): does a guard standing at g cover a target at t from a shooter at s?
function M.covers(g,t,s,cfg)
 cfg=cfg or M
 local tg=Vector3.new(g.X-t.X,0,g.Z-t.Z);local d=tg.Magnitude
 if d<=.05 then return true end -- the guard itself
 if d>cfg.ConeRange then return false end
 local ts=Vector3.new(s.X-t.X,0,s.Z-t.Z)
 if ts.Magnitude<=d then return false end -- the shooter stands between them: the shield is behind the target
 if d<=cfg.Shoulder then return true end
 return tg.Unit:Dot(ts.Unit)>=math.cos(math.rad(cfg.ConeAngle/2))
end
-- Of the guards {Position=,Object=} near a target, the one asked about this shot: the nearest that covers it.
function M.pick(guards,t,s,cfg)
 local best,bestD=nil,math.huge
 for _,g in guards do
  if M.covers(g.Position,t,s,cfg)then
   local d=Vector3.new(g.Position.X-t.X,0,g.Position.Z-t.Z).Magnitude
   if d<bestD then best,bestD=g,d end
  end
 end
 return best
end
-- Crystal bookkeeping from (count, next regen time); returns the up-to-date pair.
function M.refill(count,regenAt,now,cfg)
 cfg=cfg or M
 count=count or cfg.Crystals
 while count<cfg.Crystals and regenAt and now>=regenAt do count+=1;regenAt+=cfg.CrystalRegen end
 if count>=cfg.Crystals then return cfg.Crystals,nil end
 return count,regenAt
end
function M.spend(count,regenAt,now,cfg)
 cfg=cfg or M
 count,regenAt=M.refill(count,regenAt,now,cfg)
 if count<1 then return false,count,regenAt end
 return true,count-1,regenAt or now+cfg.CrystalRegen
end

function M.apply(C)
 if C.Units.MirrorGuard then return end
 local base=C.Units.Shieldman
 local u=copy(base)
 for k,v in M.Stats do u[k]=v end
 u.DisplayName="Mirror Guard"
 u.DirectDamageTakenMultiplier=nil -- unlike the Shieldman, swords and lances hit it in full
 u.CombatClass="ShieldInfantry" -- crossbows' NeutralDirectAgainstShields bolts ignore its arrow armour
 u.Tags={Infantry=true,Armored=true}
 u.BonusDamage={}
 u.CanAttackUnits=true;u.CanAttackBuildings=true
 u.BuildingDamageMultiplier=.4
 u.RequiresBuilding="Armory"
 u.MirrorCrystals=M.Crystals
 u.Role="Mirror shield: reflects arrows and magic"
 u.Tooltip=string.format("Slow shield knight. Its mirror reflects arrows and wizard bolts back at the shooter for %d%% damage, covering allies in a narrow cone behind it. %d crystals, one returns every %gs. Crossbow bolts, siege, Lightning, Meteor, Siegebreaker and melee go straight through. Requires an Armory.",
  math.floor(M.ReflectDamage*100+.5),M.Crystals,M.CrystalRegen)
 C.Units.MirrorGuard=u
 C.UnitRoles.MirrorGuard={Role=u.Role,StrongAgainst="Bowmen, Longbowmen and Wizards aiming at it or the troops behind it",WeakAgainst="Crossbows, cavalry, melee, siege and massed archers that drain its crystals"}
 u.CounterHint="Strong: "..C.UnitRoles.MirrorGuard.StrongAgainst.."\nWeakness: "..C.UnitRoles.MirrorGuard.WeakAgainst
 C.UnitPrices.MirrorGuard=u.GoldCost
 C.UnitLimits.Overrides.MirrorGuard=C.UnitLimits.Overrides.MirrorGuard or 3
 local barracks=C.Buildings.Barracks
 if not table.find(barracks.Trains,"MirrorGuard")then table.insert(barracks.Trains,"MirrorGuard")end
 local armory=C.Buildings.Armory
 armory.UnlocksUnits=armory.UnlocksUnits or{}
 if not table.find(armory.UnlocksUnits,"MirrorGuard")then table.insert(armory.UnlocksUnits,"MirrorGuard")end
 C.MirrorGuard={Crystals=M.Crystals,CrystalRegen=M.CrystalRegen,ReflectDamage=M.ReflectDamage,ShotsPerCrystal=M.ShotsPerCrystal,ConeRange=M.ConeRange,ConeAngle=M.ConeAngle,Shoulder=M.Shoulder,Reflects=table.clone(M.Reflects)}
end

function M.test()
 local V=Vector3.new
 local s=V(0,0,-30) -- shooter to the north
 assert(M.covers(V(0,0,0),V(0,0,0),s),"the guard covers itself")
 assert(M.covers(V(0,0,0),V(0,0,6),s),"straight behind, in range")
 assert(not M.covers(V(0,0,0),V(0,0,12),s),"behind but out of range")
 assert(not M.covers(V(0,0,0),V(8,0,6),s),"outside the 60 degree cone")
 assert(M.covers(V(0,0,0),V(2,0,0),s),"shoulder to shoulder")
 assert(not M.covers(V(0,0,0),V(0,0,-6),s),"in front of the guard is not covered")
 local a,b={Position=V(0,0,0)},{Position=V(0,0,4)}
 assert(M.pick({a,b},V(0,0,6),s)==b,"only the nearest covering guard is asked")
 -- crystals: 3, spend 3, empty; one back after 4.5s, all back after 13.5s
 local ok,c,at=M.spend(nil,nil,0);assert(ok and c==2 and at==4.5)
 ok,c,at=M.spend(c,at,1);ok,c,at=M.spend(c,at,2);assert(ok and c==0)
 ok=M.spend(c,at,3);assert(not ok,"empty mirror reflects nothing")
 c,at=M.refill(0,4.5,4.6);assert(c==1 and at==9)
 c,at=M.refill(0,4.5,14);assert(c==3 and at==nil)
 assert(not M.Reflects.Crossbowman and not M.Reflects.Catapult and not M.Reflects.Trebuchet and not M.Reflects.Ballista)
 local C={Units={Shieldman={DisplayName="Shieldman",DirectDamageTakenMultiplier=.32,Tags={},BonusDamage={}},Knight={GoldCost=45,TrainTime=21}},
  UnitRoles={},UnitPrices={},UnitLimits={Overrides={}},Buildings={Barracks={Trains={"Shieldman"}},Armory={UnlocksUnits={"Halberdier"}}}}
 M.apply(C);M.apply(C)
 local u=C.Units.MirrorGuard
 assert(u.DirectDamageTakenMultiplier==nil and u.RequiresBuilding=="Armory"and #C.Buildings.Barracks.Trains==2)
 assert(u.GoldCost>=C.Units.Knight.GoldCost and u.TrainTime>=C.Units.Knight.TrainTime,"at or above the Knight's tier")
 assert(C.MirrorGuard.CrystalRegen==4.5 and C.UnitPrices.MirrorGuard==u.GoldCost)
 return "RTSMirrorGuardDefinitions: 9/9 checks passed"
end
return M
