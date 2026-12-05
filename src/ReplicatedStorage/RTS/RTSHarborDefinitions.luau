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
 battery.Description=string.format("Shore cannon that fires only at ships: %g damage every %g s at range %g. Cannot hit land or air units. No limit, like towers. Built by a Work Boat.",battery.Damage,battery.AttackCooldown,battery.AttackRange)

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

 -- Chain Buoy: an orange float on open water that carries the chain. It links like a post, but holds
 -- two chains, so buoys strung across open water make one barrier line. As tough as a wall
 -- (MaxHealth follows LinkedWall in RTSBalance196, which runs after this file).
 C.Buildings.ChainBuoy={
  DisplayName="Chain Buoy",Factory="ChainBuoy",GoldCost=25,BuildTime=8,BuildWeight=.5,
  MaxHealth=C.Buildings.LinkedWall.MaxHealth,MaxLevel=1,Size=Vector3.new(4,3,4),PlacementPivotHeight=.1,FoundationHeight76=.12,
  VisionRadius=20,WaterWorks=true,WaterPlacement=true,ChainMaxSpan=post.ChainMaxSpan,ChainBlockMargin=3,ChainLinks=2,ChainAnchor=.8,
 }
 C.Buildings.ChainBuoy.Description=string.format("Place on open water. Links by chain to another buoy or a Harbor Chain Post up to %g studs away; each buoy holds two chains, so a row of buoys closes a whole bay. As tough as a wall. Eight per player. Built by a Work Boat.",post.ChainMaxSpan)

 if C.Buildings.SeaMine then C.Buildings.SeaMine.WaterWorks=true end

 for _,id in {"CoastalBattery","FishingHarbor","HarborChainPost","ChainBuoy"}do
  C.Features[id]=true
  C.BuildingPrices[id]=C.Buildings[id].GoldCost
  if not table.find(C.BuildMenuOrder,id)then
   table.insert(C.BuildMenuOrder,(table.find(C.BuildMenuOrder,"NavalResearch")or #C.BuildMenuOrder)+1,id)
  end
 end
 C.BuildingLimits.FishingHarbor=2
 C.BuildingLimits.HarborChainPost=4
 C.BuildingLimits.ChainBuoy=8

 -- Work Boat: the Builder of the water, trained at the Dockyard for a Builder's price.
 local boat=copy(C.Units.FishingBoat)
 boat.DisplayName="Work Boat";boat.GoldCost=C.Units.Builder.GoldCost;boat.TrainTime=C.Units.Builder.TrainTime
 boat.ArtKind="FishingBoat";boat.CanBuild=true;boat.Role="Water builder"
 boat.Strength="Building water structures";boat.Weakness="Any armed ship"
 boat.Tooltip="Builds water structures: Coastal Battery, Fishing Harbor, Harbor Chain Posts, Chain Buoys and Naval Mines. Builders cannot build these."
 boat.CounterHint="Strong: "..boat.Strength.."\nWeakness: "..boat.Weakness
 C.Units.WorkBoat=boat
 C.UnitPrices.WorkBoat=boat.GoldCost
 if C.UnitRoles then C.UnitRoles.WorkBoat={Role=boat.Role,StrongAgainst=boat.Strength,WeakAgainst=boat.Weakness}end
 local yard=C.Buildings.OceanDock
 if yard and yard.Trains and not table.find(yard.Trains,"WorkBoat")then table.insert(yard.Trains,1,"WorkBoat")end
 if yard and yard.TrainDisplayNames then yard.TrainDisplayNames.WorkBoat="Work Boat"end

 -- Fire Ship: an unarmed hull the size of a Patrol Ship, packed with pitch and slower than one. It
 -- explodes when it touches an enemy ship, an enemy water structure or an enemy Harbor Chain
 -- (RTSFireShip, expansion tick): enemy ships in the blast lose half their current health, a chain
 -- it reaches is cut at once and can only be raised again after ChainRepairSeconds.
 local fire=copy(C.Units.RiverScout);local patrol=C.Units.PatrolShip
 fire.DisplayName="Fire Ship";fire.GoldCost=40;fire.TrainTime=15;fire.MaxHealth=14;fire.Housing=1
 for _,k in {"NavalClass","NavalBeam","NavalLength","NavalClearance","NavalDraft"}do fire[k]=patrol[k]end -- Patrol Ship hull
 fire.WalkSpeed=math.floor(patrol.WalkSpeed*.7*10+.5)/10
 fire.ArtKind="PatrolShip";fire.AttackDamage=0;fire.AttackRange=0;fire.CanAttackUnits=false;fire.CanAttackBuildings=false
 fire.CanTargetSea=false;fire.CanTargetGround=false;fire.CanTargetAir=false;fire.AggroRange=0;fire.NavalWeapon=nil
 fire.FireShip={TriggerRange=6,BlastRadius=12,BuildingDamage=60,ChainRepairSeconds=30}
 fire.Role="Fire ship";fire.Strength="Big ships, packed fleets, Harbor Chains and water structures";fire.Weakness="Any ship that sinks it before contact"
 fire.Tooltip=string.format("Sail it into enemy ships, a Harbor Chain or water structures: it explodes on contact. Every enemy ship within %d studs loses half its current health, water structures take %d damage, and an enemy chain it reaches is cut at once (it can be raised again after %d s). Slow, cannot attack, burns up in the blast. Max 7.",fire.FireShip.BlastRadius,fire.FireShip.BuildingDamage,fire.FireShip.ChainRepairSeconds)
 fire.CounterHint="Strong: "..fire.Strength.."\nWeakness: "..fire.Weakness
 C.Units.FireShip=fire
 C.UnitPrices.FireShip=fire.GoldCost
 if C.UnitRoles then C.UnitRoles.FireShip={Role=fire.Role,StrongAgainst=fire.Strength,WeakAgainst=fire.Weakness}end
 if C.UnitLimits and C.UnitLimits.Overrides then C.UnitLimits.Overrides.FireShip=7 end
 if yard and yard.Trains and not table.find(yard.Trains,"FireShip")then
  table.insert(yard.Trains,(table.find(yard.Trains,"RiverScout")or 1)+1,"FireShip")
 end
 if yard and yard.TrainDisplayNames then yard.TrainDisplayNames.FireShip="Fire Ship"end
end
function D.test(C)
 local f=C.Units.FireShip
 assert(f and f.FireShip and f.CanAttackUnits==false and f.MovementLayer=="Sea"and f.ArtKind=="PatrolShip",'fire ship definition')
 assert(f.NavalLength==C.Units.PatrolShip.NavalLength and f.WalkSpeed<C.Units.PatrolShip.WalkSpeed and C.UnitLimits.Overrides.FireShip==7,'fire ship: patrol size, slower, max 7')
 local buoy=C.Buildings.ChainBuoy
 assert(buoy and buoy.WaterPlacement and buoy.WaterWorks and buoy.ChainMaxSpan and buoy.MaxHealth==C.Buildings.LinkedWall.MaxHealth,'chain buoy: water, chain, wall health')
 assert(table.find(C.Buildings.OceanDock.Trains,"FireShip")and table.find(C.Buildings.OceanDock.Trains,"WorkBoat"),'dockyard roster')
 return "RTSHarborDefinitions: fire ship and roster ok"
end
return D
