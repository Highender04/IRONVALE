-- Shared landscape restrictions; cached per live map, never per frame or per template.
local Rules={}
local cache=setmetatable({},{__mode="k"})
function Rules.zones(map)
 if cache[map]then return cache[map]end
 local zones={}
 for _,p in map:GetDescendants()do if p:IsA("BasePart")and p:GetAttribute("RTS_CaveZone")then table.insert(zones,p)end end
 cache[map]=zones;return zones
end
function Rules.noBuildAt(map,position,size)
 if not map then return false end
 size=size or Vector3.zero
 for _,p in Rules.zones(map)do if p.Parent then
  local at=p.CFrame:PointToObjectSpace(position)
  local radius=math.max(size.X,size.Z)/2
  if at.Y<p.Size.Y/2+.2 and math.abs(at.X)<p.Size.X/2+radius and math.abs(at.Z)<p.Size.Z/2+radius then return true end
 end end
 return false
end
local sight=setmetatable({},{__mode="k"})
function Rules.clearSight(map,from,to)
 if not map then return true end
 local params=sight[map]
 if not params then
  local static=map:FindFirstChild("Static");local landscape=static and static:FindFirstChild("LivingLandscape34")
  if map:GetAttribute("RTS_HandAuthored55")==true then landscape=static end
  if not landscape then return true end
  params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include
  params.FilterDescendantsInstances={landscape};params.RespectCanCollide=true;sight[map]=params
 end
 local start=from+Vector3.new(0,2,0);local finish=to+Vector3.new(0,2,0)
 return workspace:Raycast(start,finish-start,params)==nil
end
return Rules