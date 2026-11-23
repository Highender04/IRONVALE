-- Harbor buildings from the naval expansion. Applied last in Constants (after the owner overrides).
-- Coastal Battery: fires only at ships. Lighthouse: sea vision, reveals naval mines, faster friendly ships.
local D={}
function D.apply(C)
 C.Buildings.CoastalBattery={
  DisplayName="Coastal Battery",Factory="CoastalBattery",GoldCost=90,BuildTime=22,BuildWeight=1.5,
  MaxHealth=90,MaxLevel=1,Size=Vector3.new(10,8,10),VisionRadius=44,
  Ranged=true,AttackRange=40,AttackCooldown=3.5,ProjectileSpeed=110,Damage=10,
  CanTargetGround=false,CanTargetAir=false,CanTargetSea=true,
 }
 local battery=C.Buildings.CoastalBattery
 battery.Description=string.format("Shore cannon that fires only at ships: %g damage every %g s at range %g. Cannot hit land or air units. Two per player.",battery.Damage,battery.AttackCooldown,battery.AttackRange)

 C.Buildings.Lighthouse={
  DisplayName="Lighthouse",Factory="Lighthouse",GoldCost=45,BuildTime=14,BuildWeight=1,
  MaxHealth=60,MaxLevel=1,Size=Vector3.new(8,14,8),VisionRadius=80,
  RevealsWaterTraps=40,ShipSpeedRadius=40,ShipSpeedMultiplier=1.1,
 }
 local light=C.Buildings.Lighthouse
 light.Description=string.format("Sees %g studs far and reveals enemy naval mines within %g studs. Your ships within %g studs sail %d%% faster. No attack. One per player.",light.VisionRadius,light.RevealsWaterTraps,light.ShipSpeedRadius,math.floor((light.ShipSpeedMultiplier-1)*100+.5))

 C.Buildings.FishingHarbor={
  DisplayName="Fishing Harbor",Factory="FishingHarbor",GoldCost=60,BuildTime=16,BuildWeight=1.5,
  MaxHealth=70,MaxLevel=1,Size=Vector3.new(12,6,12),VisionRadius=40,
  FishingBonusRadius=50,FishingMultiplier=1.5,
 }
 local harbor=C.Buildings.FishingHarbor
 harbor.Description=string.format("Your Fishing Skiffs gathering within %g studs earn %d%% more gold. Several harbors do not stack. Two per player.",harbor.FishingBonusRadius,math.floor((harbor.FishingMultiplier-1)*100+.5))

 C.Buildings.HarborChainPost={
  DisplayName="Harbor Chain Post",Factory="HarborChainPost",GoldCost=35,BuildTime=12,BuildWeight=1,
  MaxHealth=120,MaxLevel=1,Size=Vector3.new(6,8,6),VisionRadius=30,
  ChainMaxSpan=70,ChainBlockMargin=3,
 }
 local post=C.Buildings.HarborChainPost
 post.Description=string.format("Build two posts with water between them, up to %g studs apart: a chain links them automatically. Enemy ships cannot pass; your own ships can. Destroy a post to break the chain. Four posts per player.",post.ChainMaxSpan)

 for _,id in {"CoastalBattery","Lighthouse","FishingHarbor","HarborChainPost"}do
  C.Features[id]=true
  C.BuildingPrices[id]=C.Buildings[id].GoldCost
  if not table.find(C.BuildMenuOrder,id)then
   table.insert(C.BuildMenuOrder,(table.find(C.BuildMenuOrder,"NavalResearch")or #C.BuildMenuOrder)+1,id)
  end
 end
 C.BuildingLimits.CoastalBattery=2
 C.BuildingLimits.Lighthouse=1
 C.BuildingLimits.FishingHarbor=2
 C.BuildingLimits.HarborChainPost=4
end
return D
