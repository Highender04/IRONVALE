-- War Wagon: an armoured cart from the Siege Workshop that carries up to four ranged foot troops
-- (Bowmen, Crossbowmen). Passengers are hidden and safe inside (the shared garrison system, rule in
-- C.Garrison.Units); the wagon shoots for them. Each shot deals what its passengers would have dealt in
-- the same time, with their own research and counter bonuses, times WagonDamageMultiplier (RTSServer
-- attackDamage). An empty wagon does not attack. When the wagon is destroyed its passengers step out.
-- Derived from the final Battering Ram and Bowman values, so it follows the Balance Workshop.
-- Applied after RTSHarborDefinitions and before RTSBalance196 (which also speeds up its training).
local D={}
D.Capacity=4
D.DamageMultiplier=.8 -- passengers deal 20% less than on foot: protection and armour have a price
local function copy(t)local r={}for k,v in t do r[k]=type(v)=="table"and copy(v)or v end return r end
function D.apply(C)
 local ram,bow=C.Units.BatteringRam,C.Units.Bowman
 local w=copy(ram)
 w.DisplayName="War Wagon"
 w.GoldCost=math.floor(ram.GoldCost*.9/5+.5)*5
 w.MaxHealth=math.floor(ram.MaxHealth*.85+.5)
 w.AttackDamage=1 -- placeholder: the real hit is computed from the passengers
 w.AttackCooldown=1.5
 w.AttackRange=math.floor(math.min(bow.AttackRange,C.Units.Crossbowman.AttackRange)*.85+.5) -- a little shorter than on foot
 w.AggroRange=w.AttackRange+4
 w.Ranged=true;w.CanAttackUnits=true;w.CanAttackBuildings=true
 w.BonusDamage={}
 w.RangedDamageTakenMultiplier=.6 -- planked sides stop some arrows; melee and siege hit it fully
 w.WagonCapacity=D.Capacity;w.WagonDamageMultiplier=D.DamageMultiplier
 w.Role="Armoured ranged carrier"
 local cut=math.floor((1-D.DamageMultiplier)*100+.5)
 w.Tooltip=string.format("Carries up to %d Bowmen or Crossbowmen. Right-click the wagon with them selected to load; they are safe inside and the wagon fires for them, %d%% weaker than on foot. Empty wagons do not attack. Takes less damage from arrows, but melee troops wreck it. Passengers step out when it is destroyed.",D.Capacity,cut)
 w.CounterHint="Strong: ranged duels and protecting archers\nWeakness: cavalry and melee that reach it"
 C.Units.WarWagon=w
 C.UnitRoles.WarWagon={Role=w.Role,StrongAgainst="Ranged duels and protecting archers",WeakAgainst="Cavalry and melee that reach it"}
 C.UnitPrices.WarWagon=w.GoldCost
 C.UnitLimits.Overrides.WarWagon=2
 C.Garrison.Units=C.Garrison.Units or{}
 C.Garrison.Units.WarWagon={Capacity=D.Capacity,Allowed="Ranged"}
 local ramSize=C.ModelDimensions99 and C.ModelDimensions99.BatteringRam
 if ramSize then
  C.ModelDimensions99.WarWagon=ramSize
  w.CollisionSize=ramSize.Root;w.NavigationRadius=ramSize.Root.X*.5+.15
 end
 local shop=C.Buildings.SiegeWorkshop
 if not table.find(shop.Trains,"WarWagon")then table.insert(shop.Trains,"WarWagon")end
 shop.Description="Produces rams, catapults and War Wagons."
end
return D
