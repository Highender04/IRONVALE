-- Unit standing clearance is physical clearance, not construction-placement clearance.
local Collision=require(script.Parent.RTSCollision)
local Walls=require(game.ReplicatedStorage.RTS.RTSWallRules108)
local S={};S.__index=S
function S.new(o)return setmetatable({O=o,BoundsCache=setmetatable({},{__mode="k"})},S)end
function S:bounds(object)
 local cached=self.BoundsCache[object];local t=os.clock()
 if not cached or t-cached.At>.1 then
  local cf,size=self.O.Bounds(object);cached={CF=cf,Size=size,At=t};self.BoundsCache[object]=cached
 end
 return cached.CF,cached.Size
end
function S:clear(cf,size,unit)
 local o=self.O;local team=unit and unit:GetAttribute("RTS_TeamId")or 0
 local centre=cf.Position+Vector3.new(0,size.Y/2,0)
 local ignored={o.Units,o.Effects};if unit and typeof(unit)=="Instance"then ignored[#ignored+1]=unit end
 local function inspect(folder)
  if not folder then return true end
  for _,b in ipairs(folder:GetChildren())do
   if b:IsA("Model")and(b:GetAttribute("RTS_Health")or 0)>0 then
    if Walls.friendly(b,team)then ignored[#ignored+1]=b
    else
     local frame,extent=self:bounds(b);local at=frame:PointToObjectSpace(centre)
     local dx,dz=math.max(0,math.abs(at.X)-extent.X/2),math.max(0,math.abs(at.Z)-extent.Z/2)
     local inside=math.abs(at.Y)<(extent.Y+size.Y)/2-.1 and dx<size.X/2-.08 and dz<size.Z/2-.08
     -- Existing Auto/Open gates only expose the actual passage; the flanking towers remain solid.
     local gate=b:GetAttribute("RTS_BuildingType")=="Gatehouse"and b:GetAttribute("RTS_TeamId")==team
      and b:GetAttribute("RTS_UnderConstruction")~=true and b:GetAttribute("RTS_GateMode")~="Locked"
     if gate then local door=b:FindFirstChild("GateDoor",true);if door then ignored[#ignored+1]=door end
     elseif inside then return false end
    end
   end
  end
  return true
 end
 if not inspect(o.Buildings)or not inspect(o.Castles)then return false end
 local params=OverlapParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances=ignored
 params.RespectCanCollide=true;params.CollisionGroup=o.Group and o.Group(unit)or Collision.unitGroup(team)
 local support=o.Surface.sample(o.Map(),cf.Position,{Rise=1,Drop=3,MinimumNormal=.64})
 for _,p in ipairs(workspace:GetPartBoundsInBox(CFrame.new(centre)*cf.Rotation,size*Vector3.new(.94,.94,.94),params))do
  if not(support and(p==support.Instance or o.Surface.belowSupport(p,cf,support.Instance)))then return false end
 end
 return true
end
return S