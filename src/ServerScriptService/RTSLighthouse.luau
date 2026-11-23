-- Lighthouse ship support: friendly ships near a completed Lighthouse sail faster.
-- Runs inside the authoritative expansion tick (no extra loop or remote), throttled to 4 Hz.
-- RTSServer.moveSpeedMultiplierForUnit reads RTS_LighthouseBoost; mine reveal lives in trapVisible.
local L={Next=0}
local function alive(m)return m.Parent~=nil and(m:GetAttribute("RTS_Health")or 0)>0 end
function L.lights(o)
 local list={}
 for _,b in o.Buildings:GetChildren()do
  local d=o.C.Buildings[b:GetAttribute("RTS_BuildingType")]
  if d and d.ShipSpeedRadius and alive(b)and b:GetAttribute("RTS_UnderConstruction")~=true then
   local team=o.Team(b)
   if team~=nil and team~=0 then list[#list+1]={Team=team,At=b:GetPivot().Position,Radius=d.ShipSpeedRadius}end
  end
 end
 return list
end
function L.boosted(o,ship,lights)
 if not alive(ship)then return false end
 local team=o.Team(ship);local at=ship:GetPivot().Position
 for _,light in lights do
  if light.Team==team and Vector2.new(at.X-light.At.X,at.Z-light.At.Z).Magnitude<=light.Radius then return true end
 end
 return false
end
function L.tick(o,clock)
 if clock<L.Next then return end
 L.Next=clock+.25
 local lights=L.lights(o)
 for _,u in o.Units:GetChildren()do
  local d=o.C.Units[u:GetAttribute("RTS_UnitType")]
  if d and d.MovementLayer=="Sea"then
   local on=#lights>0 and L.boosted(o,u,lights)
   if u:GetAttribute("RTS_LighthouseBoost")~=on then u:SetAttribute("RTS_LighthouseBoost",on)end
  end
 end
end
return L
