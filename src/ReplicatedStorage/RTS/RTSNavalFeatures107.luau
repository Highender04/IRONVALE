-- Naval-only additions. Existing recruitment, research, prices and damage pipelines remain authoritative.
local N={}
N.AdmiralRadius=32
N.AdmiralDamage=1.08
function N.apply(C)
 local d=table.clone(C.Units.PatrolShip)
 for k,v in {DisplayName='Admiral Ship',GoldCost=380,TrainTime=60,Housing=4,MaxHealth=800,WalkSpeed=10,AttackDamage=20,AttackRange=38,AttackCooldown=4.4,AggroRange=44,VisionRadius=46,CombatClass='Naval',CanAttackUnits=true,CanAttackBuildings=true,Ranged=true,Role='Fleet flagship',Tooltip='Unique flagship with the fleet’s strongest direct hit. Nearby friendly armed ships gain 8% damage against troops and buildings. Multiple Admirals do not stack. Lava requires Obsidian Hulls.',CounterHint='Slow reload. Focus the Admiral first to remove its fleet bonus.',RequiresBuilding='NavalResearch',NavalBeam=6.5,NavalLength=14,NavalClearance=6.3}do d[k]=v end
 d.Tags={Navy=true};d.BonusDamage={};d.RequiresUpgrades=nil;d.NavalWeapon='Cannon'
 C.Units.AdmiralShip=d;C.UnitLimits.Overrides.AdmiralShip=1;C.UnitRoles.AdmiralShip={Role=d.Role,StrongAgainst='Coastal targets and fleet engagements',WeakAgainst='Focused fire and fast flanks'}
 if not table.find(C.Buildings.OceanDock.Trains,'AdmiralShip')then table.insert(C.Buildings.OceanDock.Trains,'AdmiralShip')end
 local harbor=C.Buildings.OceanDock
 for _,kind in {"FishingBoat","Ferry"} do
  if not table.find(harbor.Trains,kind) then table.insert(harbor.Trains,kind) end
 end
 C.Buildings.SeaMine={DisplayName='Moored Naval Mine',Factory='SeaMine',Category='Navy',GoldCost=60,BuildTime=8,BuildWeight=.25,MaxHealth=65,Size=Vector3.new(3.5,.5,3.5),PlacementPivotHeight=.1,FoundationHeight76=.12,VisionRadius=0,Trap=true,WaterTrap107=true,TriggerRadius107=4.5,TrapDamage107=26,TrapEdgeDamageMultiplier169=.55,Description='One-use naval defense. Damage is strongest at the centre and drops toward the edge. Scouts and Patrol Ships can reveal it. Build in open water within Builder reach of shore.'}
 C.Features.SeaMine=true;C.BuildingLimits.SeaMine=4
 if not table.find(C.BuildMenuOrder,'SeaMine')then table.insert(C.BuildMenuOrder,table.find(C.BuildMenuOrder,'OceanDock')+1,'SeaMine')end
end
function N.shipMultiplier(def,target)
 -- Target types share the same base ship damage. Resistances still belong to the target.
 return 1
end
function N.admiralMultiplier(unit,target,units)
 if unit:GetAttribute('RTS_TargetLayer')~='Sea'then return 1 end
 local team=unit:GetAttribute('RTS_TeamId');if not team or team<=0 then return 1 end
 local at=unit:GetPivot().Position
 for _,a in units:GetChildren()do
  if a~=unit and a:GetAttribute('RTS_UnitType')=='AdmiralShip'and a:GetAttribute('RTS_TeamId')==team and(a:GetAttribute('RTS_Health')or 0)>0 and a:GetAttribute('RTS_Garrisoned')~=true then
   local delta=a:GetPivot().Position-at
   if Vector2.new(delta.X,delta.Z).Magnitude<=N.AdmiralRadius then return N.AdmiralDamage end
  end
 end
 return 1
end
function N.waterPlacement(map,cf,size)
 if not map or map:GetAttribute('RTS_NavalEnabled')~=true then return nil,'This battlefield does not support naval defenses.'end
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={map};params.IgnoreWater=false
 local surface
 for _,x in {-.45,0,.45}do for _,z in {-.45,0,.45}do
  local at=cf:PointToWorldSpace(Vector3.new(x*size.X,0,z*size.Z))
  local hit=workspace:Raycast(Vector3.new(at.X,cf.Y+32,at.Z),Vector3.new(0,-96,0),params)
  local p=hit and hit.Instance
  if not p or p:GetAttribute('RTS_MapObjectType')~='Water'or p:GetAttribute('RTS_Lava63')then return nil,'Place the whole mine in open water, away from land, bridges and lava.'end
  if not surface then surface=hit.Position.Y elseif math.abs(surface-hit.Position.Y)>.3 then return nil,'Choose a level water surface.'end
 end end
 return CFrame.new(cf.X,surface,cf.Z)*cf.Rotation
end
return N
