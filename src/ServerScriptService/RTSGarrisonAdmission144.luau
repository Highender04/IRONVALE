-- Admission leases prevent repeated/group orders from overbooking a shelter.
-- Existing garrison travel, hiding, bonuses and safe exits remain authoritative.
local Admission={};Admission.__index=Admission
function Admission.new(options)
 return setmetatable({O=options,Tickets=setmetatable({},{__mode="k"})},Admission)
end
function Admission:current(unit,ticket)
 return ticket and unit.Parent and ticket.Building.Parent and self.O.Valid(unit,ticket.Token)
  and unit:GetAttribute("RTS_Garrisoned")~=true
  and(ticket.Building:GetAttribute("RTS_Health")or 0)>0
  and ticket.Building:GetAttribute("RTS_UnderConstruction")~=true
  and self.O.Friendly(ticket.Owner,ticket.Building)and self.O.Allowed(unit,ticket.Building)
end
function Admission:releaseUnit(unit,ticket)
 if not ticket or self.Tickets[unit]==ticket then self.Tickets[unit]=nil end
end
function Admission:pending(building)
 local count=0
 for unit,ticket in self.Tickets do
  if not self:current(unit,ticket)then self:releaseUnit(unit,ticket)
  elseif ticket.Building==building then count+=1 end
 end
 return count
end
function Admission:reserve(owner,unit,building,token)
 local ticket={Owner=owner,Building=building,Token=token};self.Tickets[unit]=ticket;return ticket
end
function Admission:reset()table.clear(self.Tickets)end
function Admission:group(owner,objects,building)
 local o=self.O
 if typeof(objects)~="table"or #objects>200 or typeof(building)~="Instance"or not building.Parent
  or(building:GetAttribute("RTS_Health")or 0)<=0 or building:GetAttribute("RTS_UnderConstruction")==true
  or not o.Friendly(owner,building)or not o.Rule(building)then return end
 local candidates,seen={},{};local already=0
 for i=1,#objects do
  local unit=objects[i]
  if typeof(unit)=="Instance"and not seen[unit]and unit.Parent and(unit:GetAttribute("RTS_Health")or 0)>0
   and unit:GetAttribute("RTS_Garrisoned")~=true and o.Owned(owner,unit)and o.Allowed(unit,building)then
   seen[unit]=true
   local ticket=self.Tickets[unit]
   if self:current(unit,ticket)and ticket.Building==building then already+=1
   else candidates[#candidates+1]=unit end
  end
 end
 local position=o.Position(building);if not position then return end
 table.sort(candidates,function(a,b)
  local ap,bp=o.Position(a),o.Position(b)
  local ad=ap and(ap-position).Magnitude or math.huge;local bd=bp and(bp-position).Magnitude or math.huge
  if ad~=bd then return ad<bd end
  return tostring(a:GetAttribute("RTS_NetworkId")or a.Name)<tostring(b:GetAttribute("RTS_NetworkId")or b.Name)
 end)
 local entered=0;local limit=o.Rule(building).Capacity or 0
 for _,unit in candidates do
  if o.Count(building)+self:pending(building)>=limit then break end
  if o.Enter(owner,unit,building,true)then entered+=1 end
 end
 if entered>0 then o.Info(owner,"Entering garrison · "..entered..(entered==1 and" troop"or" troops"))
 elseif already>0 then return
 elseif #candidates==0 then o.Info(owner,"No selected troops can enter this building.")
 else o.Info(owner,"This garrison is full or already reserved by approaching troops.")end
end
return Admission
