-- Runs inside the existing authoritative expansion tick; no extra loop or remote.
local R={}
local function alive(m)return m.Parent and(m:GetAttribute("RTS_Health")or 0)>0 end
local function set(m,key,value)if m:GetAttribute(key)~=value then m:SetAttribute(key,value)end end
function R.outOfCombat(ship,seconds,clock,serverClock)
 return ship:GetAttribute("RTS_Attacking")~=true
  and clock-(ship:GetAttribute("RTS_LastDamagedAt")or 0)>=seconds
  and serverClock-(ship:GetAttribute("RTS_ActionStartedAt")or 0)>=seconds
end
function R.tick(o,dt,clock,serverClock)
 if dt<=0 or not o.Playing()then return end
 local sources={};local counts={}
 for _,b in o.Buildings:GetChildren()do
  local d=o.C.Buildings[b:GetAttribute("RTS_BuildingType")]
  if d and d.ShipRepairRadius then
   counts[b]=0
   local owner=o.Owner(b)
   if alive(b)and b:GetAttribute("RTS_UnderConstruction")~=true and owner and o.Playing(owner)then
    sources[#sources+1]={Model=b,Def=d,Team=o.Team(b),Position=b:GetPivot().Position}
   end
  end
 end
 for _,ship in o.Units:GetChildren()do
  local def=o.C.Units[ship:GetAttribute("RTS_UnitType")]
  if not def or def.MovementLayer~="Sea"then continue end
  local repairing=false
  local hp,maximum=ship:GetAttribute("RTS_Health")or 0,ship:GetAttribute("RTS_MaxHealth")or 0
  if alive(ship)and hp<maximum and ship:GetAttribute("RTS_Garrisoned")~=true then
   local best,rate;local at=ship:GetPivot().Position
   for _,entry in sources do
    local d=entry.Def;local team=entry.Team
    local delta=Vector2.new(at.X-entry.Position.X,at.Z-entry.Position.Z)
    if team~=nil and team~=0 and team==o.Team(ship)and delta.Magnitude<=d.ShipRepairRadius
     and R.outOfCombat(ship,d.ShipRepairCombatLock,clock,serverClock)
     and(not rate or d.ShipRepairPerSecond>rate)and o.Sight(entry.Model,ship)then
     best=entry.Model;rate=d.ShipRepairPerSecond
    end
   end
   if best then
    -- No yields between eligibility and health write; one source per recipient.
    local value=math.min(maximum,hp+rate*dt)
    ship:SetAttribute("RTS_Health",value)
    local hum=ship:FindFirstChildOfClass("Humanoid");if hum then hum.Health=value end
    counts[best]+=1;repairing=true
   end
  end
  set(ship,"RTS_ShipyardRepairing",repairing)
 end
 for building,count in counts do set(building,"RTS_ShipsRepairing",count)end
end
return R
