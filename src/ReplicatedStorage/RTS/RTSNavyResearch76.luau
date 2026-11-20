-- Naval progression uses the established paid, cancellable per-match research jobs.
local N={}
N.Order={"RiverPatrolPlans76","NavalGunnery76","CruiserDesign76","BattleshipDesign76","HullBracing","NetWeaving","ObsidianHulls","NavalFireControl76","NavalHullMastery76"}
N.Covenant={Name="Admiralty Charter",Playstyle="Fleets and coastal control",Summary="Durable, faster-built fleets; slower land armies",Icon="House",
 Description="All sea units gain 10% maximum health and train 10% faster. Armed ships deal 8% more damage. Research and normal recruitment costs still apply; advanced ships are not unlocked for free.",
 Tradeoff="Ground military takes 15% longer to recruit. Lava sailing requires Obsidian Hulls.",
 Counterplay="Pressure the coast before research completes, defend landing beaches and use shore defenses against the fleet.",
 KingRule="Armed ships within the deployed King's aura attack 10% faster. Global fleet bonuses remain if the King falls.",
 Modifiers={{Effect="MaxHealth",Group="Navy76",Multiplier=1.10},{Effect="TrainTime",Group="Navy76",Multiplier=.90},{Effect="Damage",Group="ArmedNavy76",Multiplier=1.08},{Effect="TrainTime",Group="LandMilitary76",Multiplier=1.15},{Effect="AttackSpeed",Group="ArmedNavy76",Multiplier=1.10,Scope="Aura"}},
 AIPreference={"RiverScout","ArrowGalley","PatrolShip","Destroyer"}}
local gates={ArrowGalley="RiverPatrolPlans76",FireBarge="NavalGunnery76",Destroyer="NavalGunnery76",Cruiser="CruiserDesign76",Battleship="BattleshipDesign76"}
function N.apply(C)
 C.Buildings.NavalResearch={DisplayName="Naval Research Facility",Factory="NavalResearch",Category="Navy",GoldCost=150,BuildTime=30,BuildWeight=1.5,MaxHealth=700,Size=Vector3.new(18,11,16),PlacementPivotHeight=.4,FoundationHeight76=.8,VisionRadius=32,ProvidesUpgrades=true,
  Description="A coastal chart house for ship designs and fleet research. Start with Scouts and Patrol Ships; unlock stronger vessels in order. Final doctrine: choose firepower OR stronger hulls for this match. Existing dock research is also available here."}
 C.Features.NavalResearch=true;C.BuildingLimits.NavalResearch=1
 if not table.find(C.BuildMenuOrder,"NavalResearch")then table.insert(C.BuildMenuOrder,(table.find(C.BuildMenuOrder,"OceanDock")or #C.BuildMenuOrder)+1,"NavalResearch")end
 local function research(id,name,cost,time,needs,description,effects,excludes)
  C.Upgrades[id]={DisplayName=name,Building="NavalResearch",GoldCost=cost,ResearchTime=time,RequiresUpgrades=needs,Effects=effects or{},Description=description,Navy76=true,ExcludesUpgrades=excludes}
  if not table.find(C.UpgradeOrder,id)then table.insert(C.UpgradeOrder,id)end
 end
 research("RiverPatrolPlans76","Patrol Boat Plans",80,35,{},"Unlock River Patrol Boats at River Docks. Scouts, Fishing Skiffs, Transports and the basic Ocean Patrol Ship are available from the start.")
 research("NavalGunnery76","Naval Gunnery",150,50,{"RiverPatrolPlans76"},"Unlock River Gunboats and Dockyard Destroyers. Existing hull sizes, costs and production times remain.")
 research("CruiserDesign76","Cruiser Design",240,65,{"NavalGunnery76"},"Unlock Cruisers at the Ocean Dockyard. Powerful fleet support that still needs an escort.")
 research("BattleshipDesign76","Battleship Design",350,85,{"CruiserDesign76"},"Unlock Battleships and the Admiral Ship at the Ocean Dockyard and the two final fleet doctrines. Choose only one final doctrine per match.")
 research("NavalFireControl76","Final Doctrine: Fire Control",240,60,{"BattleshipDesign76"},"All current and future armed ships deal 8% more damage. Permanently excludes Hull Mastery for this match.",{NavalDamageMultiplier=1.08},{"NavalHullMastery76"})
 research("NavalHullMastery76","Final Doctrine: Hull Mastery",240,60,{"BattleshipDesign76"},"All current and future sea units gain 10% maximum health, preserving their current health percentage. Permanently excludes Fire Control for this match.",{NavalHealthMultiplier=1.10},{"NavalFireControl76"})
 for kind,upgrade in gates do
  local needs=table.clone(C.Units[kind].RequiresUpgrades or{});if not table.find(needs,upgrade)then table.insert(needs,upgrade)end;C.Units[kind].RequiresUpgrades=needs
  C.Units[kind].Tooltip..=" Requires "..C.Upgrades[upgrade].DisplayName.." at a Naval Research Facility."
 end
 for _,id in {"HullBracing","NetWeaving","ObsidianHulls"}do
  local d=C.Upgrades[id];d.Buildings=table.clone(d.Buildings or{d.Building})
  if not table.find(d.Buildings,"NavalResearch")then table.insert(d.Buildings,"NavalResearch")end
 end
 C.NavyResearchOrder76=table.clone(N.Order)
 C.Buildings.OceanDock.DisplayName="Ocean Dockyard"
 C.Buildings.OceanDock.Description="Build on a low, clear shore beside a river, lake or ocean with room to launch a Fishing Skiff. Warships need enough water for their own hulls. Two maximum."
end
function N.unitAllowed(C,kind,has)
 local d=C.Units[kind];if not d then return false,"Unavailable unit."end
 for _,id in d.RequiresUpgrades or{}do if not has(id)then return false,"Research "..C.Upgrades[id].DisplayName.." at a Naval Research Facility."end end
 return true
end
function N.researchAllowed(C,id,has,pending)
 local r=C.Upgrades[id];if not r or not r.Navy76 then return true end
 for _,need in r.RequiresUpgrades or{}do if not has(need)then return false,"Requires "..C.Upgrades[need].DisplayName.."."end end
 for _,other in r.ExcludesUpgrades or{}do
  if has(other)then return false,"The other final fleet doctrine is already chosen for this match."end
  if pending and pending(other)then return false,"The other final fleet doctrine is being researched. Cancel it first."end
 end
 return true
end
return N
