-- Applied after the existing roster/research extensions and before owner balance overrides.
local D={}
function D.apply(C)
 local T=require(script.Parent.RTSTransportRules)
 local foot=C.Units.Ferry
 foot.TransportCapacity=C.Expansion.FerryCapacity
 foot.TransportUpgrade=T.CapacityUpgrade;foot.UpgradedTransportCapacity=16
 foot.Role="Troop transport";C.UnitRoles.Ferry.Role=foot.Role
 foot.Tooltip="Carries six friendly foot troops, or 16 after Expanded Transport Decks (40G). No Kings, cavalry, siege or Beast Tamer packs. Board and disembark beside a clear, low shore. Passengers are lost if the ship sinks."
 local boat=table.clone(foot)
 for key,value in {DisplayName="Siege Ferry",NavalClass="Ocean",GoldCost=90,TrainTime=28,Housing=3,MaxHealth=40,WalkSpeed=8,
  NavalBeam=4.4,NavalLength=9.5,NavalClearance=2.5,NavalDraft=.8,CombatClass="Transport",TransportCapacity=2,SiegeTransport=true,NoResearchUpgrades=true,
  Role="Siege transport",Strength="Moving two siege engines across water",Weakness="Unarmed; needs escorts",Tooltip="Carries exactly two friendly siege engines. No foot troops, cavalry or Kings. Fixed capacity; no research upgrades. Harbor only. Board and disembark beside a clear shore with enough room for the engines. Passengers are lost if sunk."}do boat[key]=value end
 boat.TransportUpgrade=nil;boat.UpgradedTransportCapacity=nil;boat.RequiresUpgrades=nil;boat.RequiresBuilding=nil
 boat.Tags={Navy=true};boat.BonusDamage={};boat.CounterHint="Unarmed; protect the ferry and secure a wide landing site."
 C.Units.SiegeFerry=boat;C.UnitRoles.SiegeFerry={Role=boat.Role,StrongAgainst=boat.Strength,WeakAgainst=boat.Weakness}
 C.UnitLimits.Overrides.SiegeFerry=2;C.UnitPrices.SiegeFerry=boat.GoldCost
 local harbor=C.Buildings.OceanDock
 harbor.TrainDisplayNames={FishingBoat="Fishing Skiff",Ferry="Transport Ship",SiegeFerry="Siege Ferry"}
 if not table.find(harbor.Trains,"SiegeFerry")then table.insert(harbor.Trains,"SiegeFerry")end
 local id=T.CapacityUpgrade
 C.Upgrades[id]={DisplayName="Expanded Transport Decks",Building="NavalResearch",Buildings={"Dock","OceanDock"},GoldCost=40,ResearchTime=0,
  Branch78="Naval",Tree78={Row=1,Column=1},Icon78="Anchor",Navy76=true,RequiresUpgrades={},Effects={},Focus145={Capability="TransportCapacity"},Eligible="Transport Ships from either dock",
  Description="Increase ordinary Transport Ship capacity from 6 to 16 foot troops. Applies to current and future transports. Siege Ferry remains fixed at two siege engines and cannot carry foot troops."}
 local first=#C.UpgradeOrder+1
 for i,key in C.UpgradeOrder do if C.Upgrades[key].Branch78=="Naval"then first=i;break end end
 table.insert(C.UpgradeOrder,first,id)
 table.insert(C.NavyResearchOrder76,1,id)
end
return D
