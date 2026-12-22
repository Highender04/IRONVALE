-- Server-owned ranged visibility, including inert combat models stored below Cameras.
local Sight={}
local colliders=setmetatable({},{__mode='k'})
local function intersects(a,b,cf,size)
 local p,q=cf:PointToObjectSpace(a),cf:PointToObjectSpace(b)
 local delta=q-p;local half=size*.5;local low,high=0,1
 for _,axis in {'X','Y','Z'}do
  local v=delta[axis];local at=p[axis];local h=half[axis]
  if math.abs(v)<.000001 then if math.abs(at)>h then return false end
  else
   local enter,leave=(-h-at)/v,(h-at)/v;if enter>leave then enter,leave=leave,enter end
   low=math.max(low,enter);high=math.min(high,leave);if low>high then return false end
  end
 end
 return high>.0001 and low<.9999
end
Sight.intersects=intersects
-- Towers shoot over walls: a defensive building's shots are never blocked by wall pieces (its own or anyone's).
Sight.Walls={Wall=true,LinkedWall=true,WallTower=true,Gatehouse=true}
function Sight.clear(attacker,target,origin,destination,map,buildings,castles)
 if not origin or not destination then return false end
 local delta=destination-origin;if delta.Magnitude<.01 then return true end
 local included={workspace.Terrain};if map then table.insert(included,map)end
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances=included;params.IgnoreWater=true;params.RespectCanCollide=true
 -- Raycast the actual map and terrain; authoritative Camera descendants need the exact box tests below.
 local at=origin
 for _=1,6 do
  local hit=workspace:Raycast(at,destination-at,params)
  if not hit then break end
  if hit.Instance==target or hit.Instance:IsDescendantOf(target)then break end
  if hit.Instance~=attacker and not hit.Instance:IsDescendantOf(attacker)then return false end
  at=hit.Position+delta.Unit*.03
 end
 local fromBuilding=attacker and attacker:GetAttribute('RTS_BuildingType')~=nil
 local team=attacker and attacker:GetAttribute('RTS_TeamId') -- pass 233: troops also shoot over their own side's walls
 for _,folder in {buildings,castles}do if folder then for _,model in folder:GetChildren()do
  if model~=attacker and model~=target and model:IsA('Model')and not(Sight.Walls[model:GetAttribute('RTS_BuildingType')]and(fromBuilding or team~=nil and model:GetAttribute('RTS_TeamId')==team))and(model:GetAttribute('RTS_Health')or 0)>0 and model:GetAttribute('RTS_UnderConstruction')~=true then
   local bounds,size=model:GetBoundingBox()
   if intersects(origin,destination,bounds,size)then
    local parts=colliders[model]
    if not parts then parts={};for _,p in model:GetDescendants()do if p:IsA('BasePart')then parts[#parts+1]=p end end;colliders[model]=parts end
    for _,p in parts do if p.Parent and p.CanCollide and intersects(origin,destination,p.CFrame,p.Size)then return false end end
   end
  end
 end end end
 return true
end
return Sight
