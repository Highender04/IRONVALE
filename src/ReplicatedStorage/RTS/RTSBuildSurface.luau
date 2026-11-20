-- Shared physical standing/placement support. Preview and server use the same surfaces.
local S={};local cache=setmetatable({},{__mode="k"})
local function authoredDeck(p)
 return p and p:IsA("BasePart")and(p:GetAttribute("RTS_BridgeWalkable")==true or p:GetAttribute("RTS_MapObjectType")=="Bridge")
end
function S.deck(p)
 if typeof(p)~="Instance"then return false end
 if authoredDeck(p)then return true end
 local parent=p.Parent
 for _=1,3 do
  if not parent then break end
  if authoredDeck(parent:FindFirstChild("BridgeDeck"))then return true end
  parent=parent.Parent
 end
 return false
end
local function surfaces(map)
 local ground=map:FindFirstChild("Ground");local e=cache[map]
 if not e or e.Ground~=ground or os.clock()>e.Refresh then
  local parts={};if ground then parts[1]=ground end
  for _,p in map:GetDescendants()do if p:IsA("BasePart")and(authoredDeck(p)or p:GetAttribute("RTS_WalkSurface")==true)then parts[#parts+1]=p end end
  local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Include;ray.FilterDescendantsInstances=parts;ray.RespectCanCollide=true
  e={Ground=ground,Ray=ray,Refresh=os.clock()+2};cache[map]=e
 end
 return e
end
-- Placement cursors raycast the same eligible support set as server resolve.
function S.raycast(map,origin,direction,options)
 if not map or not map.Parent then return nil end
 return(options and options.World or workspace):Raycast(origin,direction,surfaces(map).Ray)
end
function S.sample(map,position,options)
 if not map or not map.Parent then return nil end
 options=options or{};local e=surfaces(map)
 local rise,drop=options.Rise or 8,options.Drop or 28
 local hit=(options.World or workspace):Raycast(position+Vector3.new(0,rise,0),Vector3.new(0,-drop,0),e.Ray)
 if hit and hit.Normal.Y>=(options.MinimumNormal or .999)then return hit end
end
function S.inside(map,position)
 local ground=map and map:FindFirstChild("Ground")
 if not ground or typeof(position)~="Vector3"then return false end
 local p=ground.CFrame:PointToObjectSpace(position)
 return p.X==p.X and p.Y==p.Y and p.Z==p.Z and math.abs(p.X)<=ground.Size.X/2-.05 and math.abs(p.Z)<=ground.Size.Z/2-.05 and p.Y>-12 and p.Y<96
end
local liquids=setmetatable({},{__mode="k"})
local cellSize=16
local empty={}
local function liquidKey(x,z)return x..":"..z end
local function dropLiquids(map)
 local entry=liquids[map]
 if not entry then return end
 liquids[map]=nil
 for _,connection in entry.Connections or {} do connection:Disconnect()end
end
local function isLiquid(p)
 return p:IsA("BasePart") and p:GetAttribute("RTS_MapObjectType")=="Water"
end
local function liquidGrid(map)
 local entry=liquids[map]
 if entry and os.clock()<entry.Refresh then return entry end
 dropLiquids(map)
 local runtime=map:GetAttribute("RTS_RuntimeBattlefield")==true
 entry={Cells={},Refresh=runtime and math.huge or os.clock()+2}
 for _,p in map:GetDescendants() do
  if not isLiquid(p) then continue end
  local cf,half=p.CFrame,p.Size/2
  local horizontalRight,horizontalUp,horizontalFront=cf.RightVector,cf.UpVector,cf.LookVector
  local rx=math.abs(horizontalRight.X)*half.X+math.abs(horizontalUp.X)*(half.Y+1)+math.abs(horizontalFront.X)*half.Z
  local rz=math.abs(horizontalRight.Z)*half.X+math.abs(horizontalUp.Z)*(half.Y+1)+math.abs(horizontalFront.Z)*half.Z
  for x=math.floor((cf.X-rx)/cellSize),math.floor((cf.X+rx)/cellSize) do
   for z=math.floor((cf.Z-rz)/cellSize),math.floor((cf.Z+rz)/cellSize) do
    local key=liquidKey(x,z)
    local cell=entry.Cells[key]
    if not cell then cell={};entry.Cells[key]=cell end
    cell[#cell+1]=p
   end
  end
 end
 if runtime then
  local function invalidateLiquid(p)if isLiquid(p)then dropLiquids(map)end end
  entry.Connections={map.DescendantAdded:Connect(invalidateLiquid),map.DescendantRemoving:Connect(invalidateLiquid),
   map.Destroying:Connect(function()dropLiquids(map)end)}
 end
 liquids[map]=entry
 return entry
end
function S.liquidsNear(map,position,radius)
 local cells=liquidGrid(map).Cells
 local result,seen={},{}
 for x=math.floor((position.X-radius)/cellSize),math.floor((position.X+radius)/cellSize) do
  for z=math.floor((position.Z-radius)/cellSize),math.floor((position.Z+radius)/cellSize) do
   for _,part in cells[liquidKey(x,z)] or empty do
    if not seen[part] then
     seen[part]=true;result[#result+1]=part
    end
   end
  end
 end
 return result
end
function S.liquidAt(map,position)
 local cells=liquidGrid(map).Cells
 local cell=cells[liquidKey(math.floor(position.X/cellSize),math.floor(position.Z/cellSize))]
 for _,w in cell or empty do if w.Parent then local q=w.CFrame:PointToObjectSpace(position)
  if math.abs(q.X)<w.Size.X/2 and math.abs(q.Z)<w.Size.Z/2 and position.Y>=w.Position.Y-w.Size.Y/2-1 and position.Y<w.Position.Y+w.Size.Y/2+.06 then return w end
 end end
end
function S.resolve(map,cf,size,options)
 options=options or{}
 if not map then return nil,"Battlefield is unavailable."end
 if not S.inside(map,cf.Position)then return nil,"Keep the full footprint inside the battlefield edge."end
 for _,x in {-size.X/2,size.X/2}do for _,z in {-size.Z/2,size.Z/2}do
  if not S.inside(map,(cf*CFrame.new(x,0,z)).Position)then return nil,"Keep the full footprint inside the battlefield edge."end
 end end
 local hit=S.sample(map,cf.Position,options)
 if not hit then return nil,"Choose level ground or a bridge deck."end
 if hit.Instance:GetAttribute("RTS_NoBuild")==true and not options.AllowNoBuild then return nil,"This natural route must remain clear."end
 local result=CFrame.new(cf.Position.X,hit.Position.Y,cf.Position.Z)*cf.Rotation
 if S.liquidAt(map,hit.Position)then return nil,"This surface is covered by liquid. Use a supported dry platform or bridge."end
 if not options.PointOnly then
  local isBridge=authoredDeck(hit.Instance)
  local nx,nz=isBridge and math.max(2,math.ceil(size.X/4))or 2,isBridge and math.max(2,math.ceil(size.Z/4))or 2
  for ix=0,nx do for iz=0,nz do
   local p=(result*CFrame.new((ix/nx-.5)*(size.X+.4),0,(iz/nz-.5)*(size.Z+.4))).Position
   local h=S.sample(map,p,{Rise=2,Drop=4,World=options.World})
   if not h or S.liquidAt(map,h.Position)or(isBridge and not authoredDeck(h.Instance))or math.abs(h.Position.Y-result.Y)>.18
    or(h.Instance:GetAttribute("RTS_NoBuild")==true and not options.AllowNoBuild)then
    return nil,isBridge and"The whole footprint must fit on a level bridge deck."or"The whole footprint needs level, supported ground."
   end
  end end
 end
 return result,hit.Instance
end
local riverCache=setmetatable({},{__mode="k"})
function S.waterAccess(map,position,radius,options)
 if not map or map:GetAttribute("RTS_NavalEnabled")~=true then return false end
 options=options or{};radius=radius or 18
 local cacheEntry=riverCache[map]
 if not cacheEntry then
  local waters={};for _,p in map:GetDescendants()do if p:IsA("BasePart")and p:GetAttribute("RTS_MapObjectType")=="Water"then waters[#waters+1]=p end end
  local box=OverlapParams.new();box.FilterType=Enum.RaycastFilterType.Include;box.FilterDescendantsInstances={map};box.RespectCanCollide=true
  local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Include;ray.FilterDescendantsInstances={map};ray.RespectCanCollide=true
  cacheEntry={Waters=waters,Box=box,Ray=ray,Results={}};riverCache[map]=cacheEntry
 end
 local key=math.round(position.X)..":"..math.round(position.Y)..":"..math.round(position.Z)..":"..radius
 local cached=cacheEntry.Results[key]
 if cached and os.clock()-cached.At<.5 then return cached.Result,cached.Point end
 local world=options.World or workspace
 for _,w in cacheEntry.Waters do
  if math.abs(position.Y-(w.Position.Y+w.Size.Y/2))>2.5 then continue end
  for r=2,radius,2 do for i=0,11 do
   local angle=i*math.pi/6;local at=position+Vector3.new(math.cos(angle)*r,0,math.sin(angle)*r)
   local p=w.CFrame:PointToObjectSpace(at)
   if math.abs(p.X)>w.Size.X/2-2.6 or math.abs(p.Z)>w.Size.Z/2-2.6 then continue end
   local centre=Vector3.new(at.X,w.Position.Y+2,at.Z);local blocked=false
   for _,part in world:GetPartBoundsInBox(CFrame.new(centre),Vector3.new(4,3.4,4),cacheEntry.Box)do if part.CanCollide then blocked=true;break end end
   local origin=position+Vector3.new(0,2,0)
   if not blocked and not world:Raycast(origin,centre-origin,cacheEntry.Ray)then
    cacheEntry.Results[key]={At=os.clock(),Result=true,Point=centre};return true,centre
   end
  end end
 end
 cacheEntry.Results[key]={At=os.clock(),Result=false};return false
end
function S.belowSupport(part,cf,support)
 if typeof(support)~="Instance"or not support:IsA("BasePart")then return false end
 local s=part.Size;local c=part.CFrame
 local top=part.Position.Y+(math.abs(c.UpVector.Y)*s.Y+math.abs(c.RightVector.Y)*s.X+math.abs(c.LookVector.Y)*s.Z)/2
 return top<=cf.Position.Y+.12
end
function S.belowDeck(part,cf,support)return S.deck(support)and S.belowSupport(part,cf,support)end
-- Immediate invalidation is used by authoring; runtime keeps the bounded cache.
function S.invalidate(map)cache[map]=nil;riverCache[map]=nil;dropLiquids(map) end
return S

