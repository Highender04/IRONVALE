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
local B={}
B.Units={
 Swordsman={GoldCost=20},
 Knight={GoldCost=45},
 Crossbowman={GoldCost=30},
 Longbowman={GoldCost=25},
 Gryphon={AttackDamage=4},
 Catapult={BuildingDamageMultiplier=.65},
 Ballista={BuildingDamageMultiplier=.35},
}
B.AI={Normal={TechWaitCap=420},Hard={TechWaitCap=360}}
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
end
function B.test()
 local C={UnitPrices={Knight=35,Swordsman=15},Units={Knight={GoldCost=35,MaxHealth=30},Swordsman={GoldCost=15},Gryphon={AttackDamage=2},
  Catapult={BuildingDamageMultiplier=.45},Ballista={BuildingDamageMultiplier=.55}},
  SingleplayerAI={Difficulties={Normal={TechWaitCap=600,AssaultDelay=240},Hard={TechWaitCap=540}}}}
 B.apply(C);B.apply(C) -- applying twice changes nothing; missing units are skipped
 assert(C.Units.Knight.GoldCost==45 and C.UnitPrices.Knight==45 and C.Units.Knight.MaxHealth==30)
 assert(C.Units.Swordsman.GoldCost==20 and C.UnitPrices.Swordsman==20 and C.UnitPrices.Crossbowman==nil)
 assert(C.Units.Gryphon.AttackDamage==4 and C.Units.Catapult.BuildingDamageMultiplier==.65 and C.Units.Ballista.BuildingDamageMultiplier==.35)
 local L=C.SingleplayerAI.Difficulties;assert(L.Normal.TechWaitCap==420 and L.Normal.AssaultDelay==240 and L.Hard.TechWaitCap==360)
 return "RTSBalance214: 4/4 checks passed"
end
return B
