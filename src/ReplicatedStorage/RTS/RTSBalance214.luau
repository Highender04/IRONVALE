-- Pass 214: unit cost and counter balance. Runs last in Constants, after pass 196.
-- HP, damage and attack intervals of reference units stay at their RTSReferenceDefinitions105 values;
-- prices and multipliers move instead. Numbers and reasoning: docs/balance/README.md.
-- * Swordsman 15 -> 20 gold: had the best damage and HP per gold of any unit.
-- * Knight 35 -> 45 gold: was cheaper than Light Cavalry with more HP, and beat Crossbowmen, its counter.
-- * Crossbowman 40 -> 30 gold: per gold it did less to Knights than plain Bowmen did.
-- * Longbowman 35 -> 25 gold: half a Bowman's damage per gold; the extra range alone did not pay for it.
-- * Gryphon damage 2 -> 4: lost to the Ash Wyvern it is meant to intercept.
-- * Catapult building multiplier .45 -> .65, Ballista .55 -> .35: the anti-troop Ballista knocked down
--   buildings faster than the Catapult.
-- * Pass 216 (docs/audit/2026-12-gameplay.md): bots give up waiting for research before their first wave sooner
--   (TechWaitCap Normal 600 -> 420 s, Hard 540 -> 360 s). AssaultDelay is unchanged, so no bot attacks earlier
--   than before; a bot that is short of research just stops idling for up to 10 minutes.
-- * Bola 25 -> 20 gold, Beast Tamer 90 -> 70 gold: least damage per gold in the roster (docs/balance/table.md).
-- * Rookie bots: in a player's first 3 matches, Easy and Normal bots attack sooner with a smaller first wave,
--   so the first fight comes earlier and is winnable (AI.level in RTSServer picks SingleplayerAI.Rookie).
-- * Each finished Market adds one full-yield Farm (up to 2), so the Market is a mid-game economy choice.
-- * Pass 217 (docs/audit/2026-12-playstyles.md): raids, siege and air.
--   - A Farm destroyed in combat burns its plot for 45 s (Economy.BurntFarmSeconds, enforced in RTSServer),
--     and a Thief's theft takes up to 32 gold instead of 24, so raiding pays.
--   - Catapult range 33 -> 38 and building multiplier .65 -> .8, Castle damage 12.5 -> 10: the Catapult
--     no longer sits 7 studs inside Castle range to do 2.5 DPS. The Trebuchet (43) still outranges the Castle (40).
--   - Gryphon 100 -> 70 gold; Wyvern 100 -> 80 gold and 14.5 -> 20 HP: air had the least damage and HP per gold.
local B={}
B.Units={
 Swordsman={GoldCost=20},
 Knight={GoldCost=45},
 Crossbowman={GoldCost=30},
 Longbowman={GoldCost=25},
 Gryphon={AttackDamage=4,GoldCost=70},
 Wyvern={GoldCost=80,MaxHealth=20},
 Catapult={BuildingDamageMultiplier=.8,AttackRange=38},
 Ballista={BuildingDamageMultiplier=.35},
 Bola={GoldCost=20},
 BeastTamer={GoldCost=70},
}
B.AI={Normal={TechWaitCap=420},Hard={TechWaitCap=360}}
B.Rookie={Easy={AssaultDelay=240,AttackSize=4},Normal={AssaultDelay=180,AttackSize=6,TechBeforeAttack=0,RaidAfter=420}}
B.RookieMatches=3
-- pass 232: until a first win, the tutorial enemy is a small camp: share of a Castle's health and damage, most troops it keeps, and no
-- towers or walls (a wall across the pass would leave a beginner no way in)
B.Newcomer={CastleShare=.35,ArmyCap=4,Builds={Farm=true,House=true,BuildHut=true,Barracks=true}}
B.Castle={Damage=10}
B.TheftGold=32
B.BurntFarmSeconds=45
function B.apply(C)
 if C.Balance214 then return end
 C.Balance214=true
 for id,fields in B.Units do
  local u=C.Units[id]
  if u then
   for k,v in fields do u[k]=v end
   if fields.GoldCost and C.UnitPrices and C.UnitPrices[id]~=nil then C.UnitPrices[id]=fields.GoldCost end
  end
 end
 local levels=C.SingleplayerAI and C.SingleplayerAI.Difficulties
 if levels then for id,fields in B.AI do if levels[id]then for k,v in fields do levels[id][k]=v end end end end
 if levels then
  local rookie={}
  for id,fields in B.Rookie do if levels[id]then rookie[id]=table.clone(levels[id]);for k,v in fields do rookie[id][k]=v end end end
  C.SingleplayerAI.Rookie=rookie;C.SingleplayerAI.RookieMatches=B.RookieMatches;C.SingleplayerAI.Newcomer=B.Newcomer
 end
 if C.Economy then C.Economy.FarmsPerMarket=1;C.Economy.MaxMarketFarms=2;C.Economy.BurntFarmSeconds=B.BurntFarmSeconds end
 if C.Castle then for k,v in B.Castle do C.Castle[k]=v end end
 if C.Theft then
  C.Theft.Gold=B.TheftGold
  local thief=C.Units.Thief -- keep the tooltip's number in step with the value
  if thief and type(thief.Tooltip)=="string"then thief.Tooltip=thief.Tooltip:gsub("up to %d+ treasury gold","up to "..B.TheftGold.." treasury gold")end
 end
end
function B.test()
 local C={UnitPrices={Knight=35,Swordsman=15},Units={Knight={GoldCost=35,MaxHealth=30},Swordsman={GoldCost=15},Gryphon={AttackDamage=2},
  Catapult={BuildingDamageMultiplier=.45,AttackRange=33},Ballista={BuildingDamageMultiplier=.55},Wyvern={GoldCost=100,MaxHealth=14.5},
  Thief={Tooltip="Channel 6 seconds to steal up to 24 treasury gold and damage it."}},Castle={Damage=12.5,AttackRange=40},Theft={Gold=24,Cooldown=16},
  SingleplayerAI={Difficulties={Easy={AssaultDelay=360,AttackSize=6},Normal={TechWaitCap=600,AssaultDelay=240,AttackSize=10},Hard={TechWaitCap=540}}},Economy={}}
 B.apply(C);B.apply(C) -- applying twice changes nothing; missing units are skipped
 assert(C.Units.Knight.GoldCost==45 and C.UnitPrices.Knight==45 and C.Units.Knight.MaxHealth==30)
 assert(C.Units.Swordsman.GoldCost==20 and C.UnitPrices.Swordsman==20 and C.UnitPrices.Crossbowman==nil)
 assert(C.Units.Gryphon.AttackDamage==4 and C.Units.Catapult.BuildingDamageMultiplier==.8 and C.Units.Ballista.BuildingDamageMultiplier==.35)
 local L=C.SingleplayerAI.Difficulties;assert(L.Normal.TechWaitCap==420 and L.Normal.AssaultDelay==240 and L.Hard.TechWaitCap==360)
 local R=C.SingleplayerAI.Rookie;assert(R.Easy.AssaultDelay==240 and R.Easy.AttackSize==4 and R.Normal.AssaultDelay==180 and R.Normal.TechWaitCap==420 and not R.Hard)
 assert(L.Easy.AssaultDelay==360 and C.Economy.FarmsPerMarket==1 and C.Economy.MaxMarketFarms==2)
 assert(C.Units.Catapult.AttackRange==38 and C.Castle.Damage==10 and C.Castle.AttackRange==40 and C.Units.Wyvern.GoldCost==80 and C.Units.Wyvern.MaxHealth==20)
 assert(C.Theft.Gold==32 and C.Theft.Cooldown==16 and C.Economy.BurntFarmSeconds==45 and C.Units.Thief.Tooltip:find("up to 32 treasury",1,true))
 return "RTSBalance214: 8/8 checks passed"
end
return B
