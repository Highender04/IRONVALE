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
end
function B.test()
 local C={UnitPrices={Knight=35,Swordsman=15},Units={Knight={GoldCost=35,MaxHealth=30},Swordsman={GoldCost=15},Gryphon={AttackDamage=2},
  Catapult={BuildingDamageMultiplier=.45},Ballista={BuildingDamageMultiplier=.55}}}
 B.apply(C);B.apply(C) -- applying twice changes nothing; missing units are skipped
 assert(C.Units.Knight.GoldCost==45 and C.UnitPrices.Knight==45 and C.Units.Knight.MaxHealth==30)
 assert(C.Units.Swordsman.GoldCost==20 and C.UnitPrices.Swordsman==20 and C.UnitPrices.Crossbowman==nil)
 assert(C.Units.Gryphon.AttackDamage==4 and C.Units.Catapult.BuildingDamageMultiplier==.65 and C.Units.Ballista.BuildingDamageMultiplier==.35)
 return "RTSBalance214: 3/3 checks passed"
end
return B
