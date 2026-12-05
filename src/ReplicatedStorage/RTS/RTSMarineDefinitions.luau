-- Marines: ordinary land troops from the Marine Barracks. While one of their own ships is within
-- their vision they fight harder; out of sight of their ships they fight worse
-- (server attribute RTS_FleetSupport true/false, set by RTSMarineFleet).
-- Applied last in Constants, so values derive from the final Swordsman/Crossbowman/Wizard/Barracks.
local D={}
local function copy(t)local r={}for k,v in t do r[k]=type(v)=="table"and copy(v)or v end return r end
D.FleetSupport={Damage=1.2,AttackSpeed=1.15,LostDamage=.85,LostAttackSpeed=.9}
function D.apply(C)
 local fleet=D.FleetSupport
 local damage,speed=math.floor((fleet.Damage-1)*100+.5),math.floor((fleet.AttackSpeed-1)*100+.5)
 local lostDamage,lostSpeed=math.floor((1-fleet.LostDamage)*100+.5),math.floor((1-fleet.LostAttackSpeed)*100+.5)
 local buff=string.format("Deals %d%% more damage and attacks %d%% faster while one of your ships is within its vision, but %d%% less damage and %d%% slower attacks when it sees none",damage,speed,lostDamage,lostSpeed)

 local marine=copy(C.Units.Swordsman)
 marine.DisplayName="Marine";marine.GoldCost=20;marine.MaxHealth=16;marine.AttackDamage=2.2;marine.TrainTime=11
 marine.Tags={Infantry=true};marine.FleetSupport=fleet
 marine.Role="Fleet infantry"
 marine.Tooltip="Sword infantry from the Marine Barracks. "..buff.."."
 C.Units.Marine=marine
 C.UnitRoles.Marine={Role="Fleet infantry",StrongAgainst="Spearmen and troops near the coast",WeakAgainst="Crossbows and focused ranged fire"}

 local gunner=copy(C.Units.Crossbowman)
 gunner.DisplayName="Marine Gunner";gunner.GoldCost=55;gunner.MaxHealth=16;gunner.TrainTime=15
 -- Same hit as a Wizard, but one target and no splash.
 gunner.AttackDamage=C.Units.Wizard.AttackDamage;gunner.AttackCooldown=C.Units.Wizard.AttackCooldown
 gunner.AttackRange=18;gunner.AggroRange=24;gunner.ProjectileSpeed=150
 gunner.BonusDamage={};gunner.ShieldPenetration=nil;gunner.NeutralDirectAgainstShields=nil
 gunner.Tags={Infantry=true};gunner.FleetSupport=fleet
 gunner.Role="Fleet pistol"
 gunner.Tooltip="Pistol marine from the Marine Barracks. Hits as hard as a Wizard, one target at a time, at shorter range. "..buff.."."
 C.Units.MarineGunner=gunner
 C.UnitRoles.MarineGunner={Role="Fleet pistol",StrongAgainst="Single tough targets",WeakAgainst="Fast melee that closes the short range"}

 for _,kind in {"Marine","MarineGunner"}do
  local r=C.UnitRoles[kind];C.Units[kind].CounterHint="Strong: "..r.StrongAgainst.."\nWeakness: "..r.WeakAgainst
  C.UnitPrices[kind]=C.Units[kind].GoldCost
 end

 local hall=copy(C.Buildings.Barracks)
 hall.DisplayName="Marine Barracks";hall.Factory="MarineBarracks";hall.GoldCost=70;hall.BuildTime=16
 hall.MaxLevel=1;hall.Trains={"Marine","MarineGunner"};hall.ProvidesUpgrades=false
 hall.Description=string.format("Trains Marines and Marine Gunners. Marines deal %d%% more damage and attack %d%% faster while one of your ships is within their vision. Can be built anywhere.",damage,speed)
 C.Buildings.MarineBarracks=hall
 C.Features.MarineBarracks=true
 C.BuildingPrices.MarineBarracks=hall.GoldCost
 if not table.find(C.BuildMenuOrder,"MarineBarracks")then
  -- Navy tab, right after the naval research facility
  table.insert(C.BuildMenuOrder,(table.find(C.BuildMenuOrder,"NavalResearch")or #C.BuildMenuOrder)+1,"MarineBarracks")
 end
end
return D
