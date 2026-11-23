-- Fishing Harbor: Fishing Skiffs gathering within range of a completed friendly harbor earn more.
-- Called from the existing fishing pass in RTSExpansionService.tick; bonuses do not stack.
local H={}
local function alive(m)return m.Parent~=nil and(m:GetAttribute("RTS_Health")or 0)>0 end
function H.list(o)
 local list={}
 for _,b in o.Buildings:GetChildren()do
  local d=o.C.Buildings[b:GetAttribute("RTS_BuildingType")]
  if d and d.FishingMultiplier and alive(b)and b:GetAttribute("RTS_UnderConstruction")~=true then
   local team=o.Team(b)
   if team~=nil and team~=0 then list[#list+1]={Team=team,At=b:GetPivot().Position,Radius=d.FishingBonusRadius,Multiplier=d.FishingMultiplier}end
  end
 end
 return list
end
function H.multiplier(o,boat,harbors)
 local best=1;local team=o.Team(boat);local at=boat:GetPivot().Position
 for _,h in harbors do
  if h.Team==team and h.Multiplier>best and Vector2.new(at.X-h.At.X,at.Z-h.At.Z).Magnitude<=h.Radius then best=h.Multiplier end
 end
 return best
end
return H
