-- Marine fleet support: a marine fights harder while a living friendly ship is within its vision, worse while none is.
-- Runs inside the authoritative expansion tick (no extra loop or remote), throttled to 4 Hz.
-- RTSServer reads RTS_FleetSupport in its damage and attack-speed calculations.
local M={Next=0}
local function alive(m)return m.Parent~=nil and(m:GetAttribute("RTS_Health")or 0)>0 end
function M.supported(o,unit,def,ships)
 if not alive(unit)or unit:GetAttribute("RTS_Garrisoned")==true then return false end
 local team=o.Team(unit);if team==nil or team==0 then return false end
 local at=unit:GetPivot().Position;local radius=def.VisionRadius or 34
 for _,ship in ships do
  if ship.Team==team and Vector2.new(at.X-ship.At.X,at.Z-ship.At.Z).Magnitude<=radius then return true end
 end
 return false
end
function M.tick(o,clock)
 if clock<M.Next then return end
 M.Next=clock+.25
 local ships,marines={},{}
 for _,u in o.Units:GetChildren()do
  local d=o.C.Units[u:GetAttribute("RTS_UnitType")]
  if d then
   if d.MovementLayer=="Sea"then if alive(u)then ships[#ships+1]={Team=o.Team(u),At=u:GetPivot().Position}end
   elseif d.FleetSupport then marines[#marines+1]={Unit=u,Def=d}end
  end
 end
 for _,m in marines do
  local on=#ships>0 and M.supported(o,m.Unit,m.Def,ships)
  if m.Unit:GetAttribute("RTS_FleetSupport")~=on then m.Unit:SetAttribute("RTS_FleetSupport",on)end
 end
end
return M
