-- Water works from the naval expansion. Applied last in Constants (after the owner overrides).
-- Only the Work Boat builds them (RTSWorkerRules); Builders keep every land building.
local D={}
local function copy(t)local r={}for k,v in t do r[k]=type(v)=="table"and copy(v)or v end return r end
function D.apply(C)
 C.Buildings.CoastalBattery={
  DisplayName="Coastal Battery",Factory="CoastalBattery",GoldCost=90,BuildTime=22,BuildWeight=1.5,
  MaxHealth=90,MaxLevel=1,Size=Vector3.new(10,8,10),VisionRadius=44,WaterWorks=true,
  Ranged=true,AttackRange=40,AttackCooldown=3.5,ProjectileSpeed=110,Damage=10,
  CanTargetGround=false,CanTargetAir=false,CanTargetSea=true,
 }
 local battery=C.Buildings.CoastalBattery
 battery.Description=string.format("Shore cannon that fires only at ships: %g damage every %g s at range %g. Cannot hit land or air units. Two per player. Built by a Work Boat.",battery.Damage,battery.AttackCooldown,battery.AttackRange)

 C.Buildings.FishingHarbor={
  DisplayName="Fishing Harbor",Factory="FishingHarbor",GoldCost=60,BuildTime=16,BuildWeight=1.5,
  MaxHealth=70,MaxLevel=1,Size=Vector3.new(12,6,12),VisionRadius=40,WaterWorks=true,WaterPlacement=true,
  FishingBonusRadius=50,FishingMultiplier=1.5,
 }
 local harbor=C.Buildings.FishingHarbor
 harbor.Description=string.format("Place on open water. Your Fishing Skiffs gathering within %g studs earn %d%% more gold. Several harbors do not stack. Two per player. Built by a Work Boat.",harbor.FishingBonusRadius,math.floor((harbor.FishingMultiplier-1)*100+.5))

 C.Buildings.HarborChainPost={
  DisplayName="Harbor Chain Post",Factory="HarborChainPost",GoldCost=35,BuildTime=12,BuildWeight=1,
  MaxHealth=120,MaxLevel=1,Size=Vector3.new(6,8,6),VisionRadius=30,WaterWorks=true,
  ChainMaxSpan=70,ChainBlockMargin=3,
 }
 local post=C.Buildings.HarborChainPost
 post.Description=string.format("Build two posts with water between them, up to %g studs apart: a chain links them automatically. Enemy ships cannot pass; your own ships can. Destroy a post to break the chain. Four posts per player. Built by a Work Boat.",post.ChainMaxSpan)

 if C.Buildings.SeaMine then C.Buildings.SeaMine.WaterWorks=true end

 for _,id in {"CoastalBattery","FishingHarbor","HarborChainPost"}do
  C.Features[id]=true
  C.BuildingPrices[id]=C.Buildings[id].GoldCost
  if not table.find(C.BuildMenuOrder,id)then
   table.insert(C.BuildMenuOrder,(table.find(C.BuildMenuOrder,"NavalResearch")or #C.BuildMenuOrder)+1,id)
  end
 end
 C.BuildingLimits.CoastalBattery=2
 C.BuildingLimits.FishingHarbor=2
 C.BuildingLimits.HarborChainPost=4

 -- Work Boat: the Builder of the water, trained at the Dockyard for a Builder's price.
 local boat=copy(C.Units.FishingBoat)
 boat.DisplayName="Work Boat";boat.GoldCost=C.Units.Builder.GoldCost;boat.TrainTime=C.Units.Builder.TrainTime
 boat.ArtKind="FishingBoat";boat.CanBuild=true;boat.Role="Water builder"
 boat.Strength="Building water structures";boat.Weakness="Any armed ship"
 boat.Tooltip="Builds water structures: Coastal Battery, Fishing Harbor, Harbor Chain Posts and Naval Mines. Builders cannot build these."
 boat.CounterHint="Strong: "..boat.Strength.."\nWeakness: "..boat.Weakness
 C.Units.WorkBoat=boat
 C.UnitPrices.WorkBoat=boat.GoldCost
 if C.UnitRoles then C.UnitRoles.WorkBoat={Role=boat.Role,StrongAgainst=boat.Strength,WeakAgainst=boat.Weakness}end
 local yard=C.Buildings.OceanDock
 if yard and yard.Trains and not table.find(yard.Trains,"WorkBoat")then table.insert(yard.Trains,1,"WorkBoat")end
 if yard and yard.TrainDisplayNames then yard.TrainDisplayNames.WorkBoat="Work Boat"end
end
return D
