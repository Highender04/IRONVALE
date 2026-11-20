-- Shared tower placement geometry from the same public blueprint used in gameplay.
-- Decorative roofs/click targets do not enlarge physical construction exclusion.
local P={}
local Surface=require(script.Parent.RTSBuildSurface)
local Towers={SentryTower=true,WallTower=true,Watchtower=true,WizardTower=true,Outpost=true,SkywardTower=true,IronboltTower=true}
local cache=setmetatable({},{__mode="k"})
function P.isTower(kind)return Towers[kind]==true end
function P.template(kind,team)
 local assets=script.Parent:FindFirstChild("Visuals")
 return assets and(assets:FindFirstChild("Building_"..kind.."_"..tostring(team or 1))or assets:FindFirstChild("Building_"..kind.."_1"))
end
function P.spec(kind,team)
 if not Towers[kind]then return nil end
 local t=P.template(kind,team);if not t or not t.PrimaryPart then return nil end
 if cache[t]then return cache[t]end
 local cf=t:GetAttribute("RTS_BodyCF99_L1")or t:GetAttribute("RTS_BodyCF99")
 local size=t:GetAttribute("RTS_BodySize99_L1")or t:GetAttribute("RTS_BodySize99")
 if typeof(cf)~="CFrame"or typeof(size)~="Vector3"then return nil end
 local right,up,look=cf.RightVector,cf.UpVector,cf.LookVector
 local width=math.abs(right.X)*size.X+math.abs(up.X)*size.Y+math.abs(look.X)*size.Z
 local depth=math.abs(right.Z)*size.X+math.abs(up.Z)*size.Y+math.abs(look.Z)*size.Z
 local spec={Template=t,BodyCF=cf,BodySize=size,Size=Vector3.new(width,size.Y,depth),
  Offset=Vector3.new(cf.X,0,cf.Z),Lift=t.PrimaryPart.Size.Y/2,
  RootToPivot=t.PrimaryPart.CFrame:ToObjectSpace(t:GetPivot())}
 cache[t]=spec;return spec
end
function P.footprint(kind,team,cf,size)
 local s=P.spec(kind,team)
 return s and cf*CFrame.new(s.Offset)or cf,s and s.Size or size,s
end
function P.resolve(map,kind,team,cf,size,options)
 local at,footprint,s=P.footprint(kind,team,cf,size)
 local supported,reason=Surface.resolve(map,at,footprint,options)
 if not supported then return nil,reason end
 return s and supported*CFrame.new(-s.Offset)or supported,reason
end
local function projection(frame,size,axis)
 return (math.abs(frame.RightVector:Dot(axis))*size.X+math.abs(frame.UpVector:Dot(axis))*size.Y+math.abs(frame.LookVector:Dot(axis))*size.Z)/2
end
function P.noBuild(map,kind,team,cf,size)
 if not P.isTower(kind)then
  local at,footprint=P.footprint(kind,team,cf,size)
  return require(script.Parent.RTSTerrainRules).noBuildAt(map,at.Position,footprint)
 end
 -- Test the actual tower body against protected cave volumes, not an enlarged circular radius.
 local body,dimensions=P.box(kind,team,cf,size)
 for _,zone in require(script.Parent.RTSTerrainRules).zones(map)do if zone.Parent then
  local delta=body.Position-zone.Position;local separated=false
  for _,axis in {Vector3.yAxis,body.RightVector,body.LookVector,zone.CFrame.RightVector,zone.CFrame.LookVector}do
   if math.abs(delta:Dot(axis))>=projection(body,dimensions,axis)+projection(zone.CFrame,zone.Size,axis)-.001 then separated=true;break end
  end
  if not separated then return true end
 end end
 return false
end
function P.box(kind,team,cf,size)
 local s=P.spec(kind,team)
 if s then
  return cf*CFrame.new(0,s.Lift,0)*s.BodyCF,
   Vector3.new(math.max(.1,s.BodySize.X-.08),math.max(.1,s.BodySize.Y-.08),math.max(.1,s.BodySize.Z-.08))
 end
 return cf*CFrame.new(0,size.Y/2,0),size*Vector3.new(.9,.9,.9)
end
-- A single invisible, non-replicated query body is reused; no per-frame part allocation.
local queries=setmetatable({},{__mode="k"})
function P.clearQueries(world)
 local q=queries[world];if q then q.Container:Destroy();queries[world]=nil end
end
function P.parts(kind,team,cf,size,params,world)
 world=world or workspace
 local box,dimensions=P.box(kind,team,cf,size)
 local broad=world:GetPartBoundsInBox(box,dimensions,params)
 if not P.isTower(kind)or #broad==0 then return broad end
 local q=queries[world]
 if not q or not q.Part.Parent then
  local container=Instance.new("Camera");container.Name="RTSPlacementQueries143";container:SetAttribute("RTS_PlacementQuery143",true);container.Parent=world
  local part=Instance.new("Part");part.Name="TowerQuery";part.Anchored=true;part.Transparency=1;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.CastShadow=false;part:SetAttribute("RTS_PlacementQuery143",true);part.Parent=container
  q={Part=part,Container=container};queries[world]=q
 end
 q.Part.Size=dimensions;q.Part.CFrame=box
 return world:GetPartsInPart(q.Part,params)
end
-- Friendly troops do not reserve placement space. Solidification still waits
-- for a clear footprint in the authoritative construction loop.
function P.friendlyUnit(object,team,ownerId)
 if typeof(object)~="Instance"or(team==nil and ownerId==nil)then return nil end
 local model=object
 while model and model~=workspace do
  if model:IsA("Model")and model:GetAttribute("RTS_ObjectType")=="Unit"then
   local owned=ownerId~=nil and model:GetAttribute("RTS_OwnerUserId")==ownerId
   local unitTeam=tonumber(model:GetAttribute("RTS_TeamId"))or 0
   if owned or((tonumber(team)or 0)>0 and unitTeam==team)then return model end
   return nil
  end
  model=model.Parent
 end
end
function P.nearbyFriendlyUnit(units,team,ownerId,position,range)
 if not units or typeof(position)~="Vector3"then return nil end
 for _,unit in units:GetChildren()do
  if P.friendlyUnit(unit,team,ownerId)and(unit:GetAttribute("RTS_Health")or 0)>0
   and unit:GetAttribute("RTS_Garrisoned")~=true then
   local at=unit:GetPivot().Position
   if Vector2.new(at.X-position.X,at.Z-position.Z).Magnitude<=range then return unit end
  end
 end
end
function P.blocks(part,team,ownerId)
 if part.CollisionGroup=="RTSAvatarWater161" then return false end
 if P.friendlyUnit(part,team,ownerId)then return false end
 local model=part.Parent
 while model and model~=workspace do
  if model:IsA("Model")and(model:GetAttribute("RTS_ObjectType")=="Building"or model:GetAttribute("RTS_BuildingType"))then
   -- The physical body reserves unfinished sites too. Decorative click hitboxes
   -- and old hidden foundations must never reserve additional ground.
   if model:GetAttribute("RTS_BodySize99")then
    return part.Name=="RTS_BodyCollider99"or part.CanCollide or part:GetAttribute("RTS_FinalCanCollide")==true
   end
   return part.Name~="RTS_ClickTarget"and(part.CanCollide or part:GetAttribute("RTS_FinalCanCollide")==true
    or model:GetAttribute("RTS_UnderConstruction")==true)
  end
  model=model.Parent
 end
 return part.CanCollide
end
function P.visualSpec(kind,team)
 if kind=="Farm"then return nil end -- Farm footprints scale with their authored plots.
 local s=P.spec(kind,team);if s then return s end
 local t=P.template(kind,team);if not t or not t.PrimaryPart then return nil end
 return {Template=t,Lift=t.PrimaryPart.Size.Y/2,RootToPivot=t.PrimaryPart.CFrame:ToObjectSpace(t:GetPivot())}
end
function P.preview(kind,team)
 local s=P.visualSpec(kind,team);if not s then return nil end
 local m=s.Template:Clone();m.Name="RTS_BuildGhost"
 for _,p in m:GetDescendants()do
  if p:IsA("BasePart")then
   p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
   if p.Transparency<.995 then p.Material=Enum.Material.ForceField;p.Transparency=.40 end
  elseif p:IsA("LuaSourceContainer")or p:IsA("BillboardGui")or p:IsA("SurfaceGui")or p:IsA("Humanoid")
   or p:IsA("ParticleEmitter")or p:IsA("Trail")or p:IsA("Beam")or p:IsA("Sound")or p:IsA("PathfindingModifier")then p:Destroy()end
 end
 m:SetAttribute("RTS_ModelPreview130",true)
 m.Parent=workspace;return m
end
function P.positionPreview(model,kind,team,cf,size,lift)
 local s=model:GetAttribute("RTS_ModelPreview130")and P.visualSpec(kind,team)
 if s then model:PivotTo(cf*CFrame.new(0,s.Lift,0)*s.RootToPivot)
 else model:PivotTo(cf*CFrame.new(0,lift or size.Y/2,0))end
end
return P
