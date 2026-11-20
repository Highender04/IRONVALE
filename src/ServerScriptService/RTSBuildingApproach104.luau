-- Supported melee frontage. Current clear contact takes precedence over a perfect slot.
local Service={};Service.__index=Service
local function flat(a,b)return Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude end
function Service.new(o)return setmetatable({O=o,Slots=setmetatable({},{__mode="k"}),Rejected=setmetatable({},{__mode="k"}),Grid=require(script.Parent.RTSReservationGrid129).new(4),SurfaceCache={},SurfaceUntil=0,Metrics={SurfaceHits=0,SurfaceMisses=0}},Service)end
function Service:drop(unit)self.Grid:remove(unit);self.Slots[unit]=nil end
function Service:put(unit,slot)self.Slots[unit]=slot;self.Grid:put(unit,slot,self:personal(unit))end
function Service:surface(point,size)
 local now=os.clock();if now>=self.SurfaceUntil then self.SurfaceCache={};self.SurfaceUntil=now+.12 end
 local row=self.SurfaceCache[point];local hit=row and row[size]
 if hit~=nil then self.Metrics.SurfaceHits+=1;return hit or nil end
 self.Metrics.SurfaceMisses+=1;local result=self.O.Surface(point,size)
 if not row then row={};self.SurfaceCache[point]=row end;row[size]=result or false
 return result
end
function Service:personal(unit)return self.O.SpacingRadius and self.O.SpacingRadius(unit)or self.O.Radius(unit)end
function Service:release(unit,token)
 local slot,row=self.Slots[unit],self.Rejected[unit]
 if not token or slot and slot.Token==token then self:drop(unit) end
 if not token or row and row.Token==token then self.Rejected[unit]=nil end
end
function Service:reset()table.clear(self.Slots);table.clear(self.Rejected);self.Grid:clear();self.SurfaceCache={};self.SurfaceUntil=0 end
function Service:reject(unit,target,point,token)
 if not self.O.Valid(unit,token)then return false end
 local slot=self.Slots[unit]
 if slot and(slot.Token~=token or slot.Target~=target)then return false end
 self:drop(unit)
 local row=self.Rejected[unit]
 if not row or row.Target~=target or row.Token~=token then row={Target=target,Token=token,Points={}};self.Rejected[unit]=row end
 if point then row.Points[#row.Points+1]=point;if #row.Points>6 then table.remove(row.Points,1)end end
end
function Service:excluded(unit,target,point,token)
 local row=self.Rejected[unit];if not row or row.Target~=target or row.Token~=token then return false end
 for _,p in row.Points do if math.abs(p.Y-point.Y)<4 and flat(p,point)<self:personal(unit)*2+.12 then return true end end
 return false
end
function Service:live(other,slot)
 if not slot.Target.Parent or(slot.Target:GetAttribute("RTS_Health")or 0)<=0 or not self.O.Valid(other,slot.Token)or other:GetAttribute("RTS_Garrisoned")==true then self:drop(other);return false end
 local at=self.O.Position(other)
 if at then
  local distance=flat(at,slot.Point);local now=os.clock()
  if distance<=1.2 or distance<(slot.Distance or math.huge)-.15 then slot.Distance=distance;slot.ProgressAt=now
  elseif now-(slot.ProgressAt or now)>(self.O.ReservationIdle or 4.5)then self:drop(other);return false end
 end
 return true
end
function Service:available(unit,target,point)
 local body=self:personal(unit)
 for _,entry in self.Grid:near(target,point,body+.12)do
  local other,slot=entry.Unit,entry.Slot
  if other~=unit and self.Slots[other]==slot and slot.Target==target and self:live(other,slot)
   and other:GetAttribute("RTS_Garrisoned")~=true and other:GetAttribute("RTS_TeamId")==unit:GetAttribute("RTS_TeamId")
   and math.abs(point.Y-slot.Point.Y)<5 and flat(point,slot.Point)<body+self:personal(other)+.12 then return false end
 end
 return true
end
function Service:settle(unit,target,point,token)
 if not self.O.Valid(unit,token)or not target.Parent or not self:available(unit,target,point)then return false end
 local old=self.Slots[unit]
 local same=old and old.Token==token and old.Target==target and flat(old.Point,point)<.1
 local at=self.O.Position(unit)
 self:put(unit,{Target=target,Token=token,Point=point,
  ProgressAt=same and old.ProgressAt or os.clock(),
  Distance=same and old.Distance or at and flat(at,point)})
 return true
end
-- An attacker already at a clear face takes precedence over an unoccupied future reservation.
function Service:currentContact(unit,target,point,token)
 if not self.O.Valid(unit,token)or not target.Parent then return false end
 local body=self:personal(unit);local displaced={}
 for _,entry in self.Grid:near(target,point,body+.12)do
  local other,slot=entry.Unit,entry.Slot
  if other~=unit and self.Slots[other]==slot and slot.Target==target and self:live(other,slot)and other:GetAttribute("RTS_Garrisoned")~=true
   and other:GetAttribute("RTS_TeamId")==unit:GetAttribute("RTS_TeamId")
   and math.abs(point.Y-slot.Point.Y)<5 and flat(point,slot.Point)<body+self:personal(other)+.12 then
   local at=self.O.Position(other)
   if at and flat(at,slot.Point)<=1.2 then return false end
   displaced[#displaced+1]=other
  end
 end
 for _,other in ipairs(displaced)do self:drop(other) end
 self:put(unit,{Target=target,Token=token,Point=point,ProgressAt=os.clock(),Distance=0});return true
end
function Service:claim(unit,target,range,token,retry)
 local o=self.O;local pos=o.Position(unit);if not pos or not target.Parent or not o.Valid(unit,token)then return end
 local body=o.Radius(unit);local personal=self:personal(unit);local size=Vector3.new(body*2,5,body*2)
 local crowded=false
 local function supported(point,current)
  local cf=self:surface(point,size)
  if not cf or not o.InBounds(cf.Position)or not o.Clear(cf,size,unit)then return end
  if not current and self:excluded(unit,target,cf.Position+Vector3.new(0,3,0),token)then return end
  local at=cf.Position+Vector3.new(0,3,0)
  if o.Distance(at,target)<=range-.05 and o.Sight(unit,target,at)then
   if current or self:available(unit,target,at)then return at end
   crowded=true
  end
 end
 -- Do not make a troop already in a clear fighting position circle the building.
 local current=supported(pos,true)
 if current and self:currentContact(unit,target,current,token)then return current end
 local old=self.Slots[unit]
 if (not retry or retry==0)and old and old.Token==token and old.Target==target then
  local valid=supported(old.Point);if valid then return valid end
 end
 local cf,extent=o.Bounds(target);local half=extent*.5
 -- Stay safely outside collision, but do not spend the full reach on unnecessary standoff.
 local gap=math.max(body+.18,math.min(range-.35,body+.85))
 local outer=range-.35
 local gaps={gap}
 -- Use the unit's real melee reach for additional ranks; never place inside its body clearance.
 if outer-gap>=personal*2+.12 then
  gaps[#gaps+1]=outer
  if outer-gap>=personal*4+.24 then gaps[#gaps+1]=(gap+outer)*.5 end
 end
 local points,seen={},{}
 local function candidate(offset)
  local p=cf:PointToWorldSpace(offset);p=Vector3.new(p.X,math.max(pos.Y,cf.Position.Y-half.Y+3),p.Z)
  local key=string.format("%.2f:%.2f",p.X,p.Z);if seen[key]then return end;seen[key]=true
  points[#points+1]={Point=p,Cost=flat(p,pos)}
 end
 local near=cf:PointToObjectSpace(pos)
 -- Nearest projection first; then distributed frontage instead of just five fixed slots per face.
 for _,standOff in gaps do for _,side in {-1,1}do
  local gap=standOff
  candidate(Vector3.new(side*(half.X+gap),0,math.clamp(near.Z,-half.Z,half.Z)))
  candidate(Vector3.new(math.clamp(near.X,-half.X,half.X),0,side*(half.Z+gap)))
  local nz=math.clamp(math.floor(extent.Z/(personal*2+.12)),1,32)
  local nx=math.clamp(math.floor(extent.X/(personal*2+.12)),1,32)
  for i=0,nz do candidate(Vector3.new(side*(half.X+gap),0,(i/nz-.5)*extent.Z))end
  for i=0,nx do candidate(Vector3.new((i/nx-.5)*extent.X,0,side*(half.Z+gap)))end
 end end
 table.sort(points,function(a,b)if math.abs(a.Cost-b.Cost)>.001 then return a.Cost<b.Cost end;return a.Point.X==b.Point.X and a.Point.Z<b.Point.Z or a.Point.X<b.Point.X end)
 local skip=self.Rejected[unit]and 0 or math.min(retry or 0,4);local checked=0
 for _,row in points do
  checked+=1
  if checked%12==0 then task.wait();if not o.Valid(unit,token)or not target.Parent then return end end
  local at=supported(row.Point)
  if at then
   if skip>0 then skip-=1
   elseif self:settle(unit,target,at,token)then return at end
  end
 end
 -- A retry must not skip the only available entrance/contact point.
 if skip>0 then for _,row in points do
  checked+=1
  if checked%12==0 then task.wait();if not o.Valid(unit,token)or not target.Parent then return end end
  local at=supported(row.Point);if at and self:settle(unit,target,at,token)then return at end
 end end
 local slot=self.Slots[unit]
 if not(slot and slot.Waiting and slot.Target==target and slot.Token==token)then self:drop(unit) end
 return nil,crowded and"Occupied"or"Blocked"
end
-- Waiting troops use supported ground outside fighting reach and keep their deliberate target.
-- Admission is retried by the existing attack task; there is no second order controller.
function Service:holding(unit,target,range,token)
 local o=self.O;local pos=o.Position(unit)
 if not pos or not target.Parent or not o.Valid(unit,token)then return end
 local body=self:personal(unit);local physical=o.Radius(unit);local size=Vector3.new(physical*2,5,physical*2)
 local function supported(point)
  local cf=self:surface(point,size);if not cf or not o.InBounds(cf.Position)or not o.Clear(cf,size,unit)then return end
  local at=cf.Position+Vector3.new(0,3,0);local distance=o.Distance(at,target)
  if distance>=range+1 and distance<=range+10 and not self:excluded(unit,target,at,token)
   and self:available(unit,target,at)then return at end
 end
 local function reserve(at)
  if at and self:settle(unit,target,at,token)then self.Slots[unit].Waiting=true;return at end
 end
 local old=self.Slots[unit]
 if old and old.Waiting and old.Token==token and old.Target==target then local at=reserve(supported(old.Point));if at then return at end end
 local here=reserve(supported(pos));if here then return here end
 local cf,extent=o.Bounds(target);local half=extent*.5;local gap=range+math.max(2,body*2+.5)
 local near=cf:PointToObjectSpace(pos);local rows={}
 local function add(x,z)
  local at=cf:PointToWorldSpace(Vector3.new(x,0,z));at=Vector3.new(at.X,math.max(pos.Y,cf.Position.Y-half.Y+3),at.Z)
  rows[#rows+1]={Point=at,Cost=flat(at,pos)}
 end
 for _,side in {-1,1}do
  add(side*(half.X+gap),math.clamp(near.Z,-half.Z,half.Z))
  add(math.clamp(near.X,-half.X,half.X),side*(half.Z+gap))
  for _,f in {-.9,-.45,0,.45,.9}do add(side*(half.X+gap),half.Z*f);add(half.X*f,side*(half.Z+gap))end
 end
 table.sort(rows,function(a,b)return a.Cost<b.Cost end)
 for i,row in rows do
  if i%6==0 then task.wait();if not o.Valid(unit,token)or not target.Parent then return end end
  local at=reserve(supported(row.Point));if at then return at end
 end
end
return Service
