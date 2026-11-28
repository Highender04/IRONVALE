-- Final naval catalogue presentation, after the owner's balance overrides.
-- Stable IDs preserve art, research, saves and existing movement behavior.
local D={}
function D.apply(C)
 local names={FishingBoat="Fishing Skiff",Ferry="Transport Ship",RiverScout="Scout Ship",ArrowGalley="Patrol Boat",FireBarge="Gunboat"}
 for id,name in names do C.Units[id].DisplayName=name end
 local yard=C.Buildings.OceanDock
 yard.DisplayName="Dockyard"
 yard.Trains={"FishingBoat","RiverScout","Ferry","SiegeFerry","PatrolShip","Destroyer","Cruiser","Battleship","AdmiralShip"}
 yard.TrainDisplayNames=names
 -- Sort final prices, including Balance Workshop edits, without changing any price.
 table.sort(yard.Trains,function(a,b)
  local x,y=C.Units[a].GoldCost,C.Units[b].GoldCost
  return x==y and C.Units[a].DisplayName<C.Units[b].DisplayName or x<y
 end)
 yard.Description="Produces Fishing Skiffs, Scout Ships, transports and warships. Build on a supported shore beside water or lava. Each vessel needs room to launch; lava requires Obsidian Hulls. Two maximum."
 local repair=C.Buildings.Dock
 repair.DisplayName="Shipyard";repair.Trains=nil;repair.TrainDisplayNames=nil
 repair.ProvidesUpgrades=false
 repair.ShipRepairRadius=C.Buildings.Well.HealingRadius
 repair.ShipRepairPerSecond=C.Units.Surgeon.HealPerSecond
 repair.ShipRepairCombatLock=C.Buildings.Well.CombatLockSeconds
 repair.Description=string.format("Repairs nearby friendly ships only: %g HP/s within %g studs, after %g seconds without taking damage or attacking. Overlapping Shipyards do not stack. No recruitment or research. Build on a supported water or lava shore.",repair.ShipRepairPerSecond,repair.ShipRepairRadius,repair.ShipRepairCombatLock)
 for _,level in C.BuildingLevels.Dock or{}do
  level.Production=nil
  level.Summary=string.format("+%g HP; reinforced repair wharf. Repair rate and range are unchanged.",level.HP or 0)
 end
 -- The retired compact warships stay as legacy definitions, never in a producer.
 for _,building in C.Buildings do if building.Trains then
  for i=#building.Trains,1,-1 do if building.Trains[i]=="ArrowGalley"or building.Trains[i]=="FireBarge"then table.remove(building.Trains,i)end end
 end end
 for _,r in C.Upgrades do
  if r.Building=="Dock"then r.Building="OceanDock"end
  if r.Buildings then
   local list={};for _,kind in r.Buildings do
    kind=kind=="Dock"and"OceanDock"or kind
    if not table.find(list,kind)then list[#list+1]=kind end
   end;r.Buildings=list
  end
  for _,field in {"Description","Eligible"}do if type(r[field])=="string"then
   r[field]=r[field]:gsub("Ocean Dockyard","Dockyard"):gsub("River Fishing Skiff","Fishing Skiff"):gsub("River Transport","Transport Ship"):gsub("River Scout","Scout Ship"):gsub("River Dock vessels","compact boats"):gsub("River Docks","Dockyards"):gsub("River Dock","Dockyard")
  end end
 end
 -- Preserve the existing paid research path, without promising removed recruits.
 C.Upgrades.RiverPatrolPlans76.DisplayName="Naval Foundations"
 C.Upgrades.RiverPatrolPlans76.Description="Foundation for Naval Gunnery and advanced warship designs. Fishing Skiffs, Scout Ships, Transport Ships, Siege Ferries and Patrol Ships need no research."
 C.Upgrades.NavalGunnery76.Description="Unlocks Destroyers at the Dockyard and opens the path to Cruiser Design."
 local rigs=C.Upgrades.RiverLightRigs160
 rigs.DisplayName="Light Rigs";rigs.Eligible="Fishing Skiffs, Scout Ships and Transport Ships"
 rigs.Description="Fishing Skiffs, Scout Ships and ordinary Transport Ships sail 8% faster. Siege Ferry is unchanged."
 for _,m in rigs.Modifiers78 or{}do m.Units={"RiverScout","FishingBoat","Ferry"}end
 C.Upgrades.ExpandedTransportDecks.Eligible="Transport Ships"
end
return D
