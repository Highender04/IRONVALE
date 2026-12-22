-- Supported firing positions for ground units. Range remains centre-to-centre.
local A={};A.__index=A
local function flat(a,b)return Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude end
function A.new(o)return setmetatable({O=o,Rejected=setmetatable({},{__mode="k"}),Positions=require(script.Parent.RTSBuildingApproach104).new(o)},A)end
function A:release(unit,token)
 self.Positions:release(unit,token)
 local row=self.Rejected[unit];if not token or row and row.Token==token then self.Rejected[unit]=nil end
end
function A:reset()table.clear(self.Rejected);self.Positions:reset()end
function A:reject(unit,target,point,token)
 if not self.O.Valid(unit,token)then return end
 self.Positions:release(unit,token)
 local row=self.Rejected[unit]
 if not row or row.Target~=target or row.Token~=token then row={Target=target,Token=token,Points={}};self.Rejected[unit]=row end
 row.Points[#row.Points+1]=point;if #row.Points>6 then table.remove(row.Points,1)end
end
function A:contact(unit,target,from,range,minimum,token)
 return from and self.O.Valid(unit,token)and target.Parent
  and self.O.Distance(from,target)<=range and self.O.Distance(from,target)>=minimum
  and self.O.Sight(unit,target,from)
end
-- pass 233: spots on several ranks around the target, a body apart, nearest to the troop first.
function A.spots(centre,from,outer,inner,step)
 local rows={};local base=math.atan2(from.Z-centre.Z,from.X-centre.X);local radius=outer
 for _=1,5 do
  local turn=step/math.max(radius,step)
  for i=0,math.floor(math.pi/turn)do for side=-1,(i==0 and -1 or 1),2 do
   local a=base+i*turn*side
   local at=Vector3.new(centre.X+math.cos(a)*radius,from.Y,centre.Z+math.sin(a)*radius)
   rows[#rows+1]={Point=at,Cost=flat(from,at)}
  end end
  radius-=step;if radius<inner then break end
 end
 table.sort(rows,function(a,b)return a.Cost<b.Cost end)
 return rows
end
-- Nearest standing spot that can actually see a moving target (another troop). No reservation: nil = no view from here.
function A:view(unit,target,range,minimum,token)
 local o=self.O;local from,centre=o.Position(unit),o.Target(target)
 if not from or not centre or not o.Valid(unit,token)then return end
 local body=o.Radius(unit);local size=Vector3.new(body*2,5,body*2)
 for i,row in A.spots(centre,from,math.max(minimum+.4,range-.6),math.max(minimum+.4,range*.4),math.max(4,body*2))do
  if i>40 then return end
  if i%6==0 then task.wait();if not o.Valid(unit,token)or not target.Parent then return end end
  local cf=o.Surface(row.Point,size)
  if cf and o.InBounds(cf.Position)and o.Clear(cf,size,unit)and o.Sight(unit,target,cf.Position+Vector3.new(0,3,0))then return cf.Position+Vector3.new(0,3,0)end
 end
end
function A:claim(unit,target,range,minimum,token)
 local o=self.O;local from,centre=o.Position(unit),o.Target(target)
 if not from or not centre or not target.Parent or not o.Valid(unit,token)then return end
 -- pass 233: a troop that can already shoot stays put, even shoulder to shoulder; it books its place when that is free
 if self:contact(unit,target,from,range,minimum,token)then self.Positions:currentContact(unit,target,from,token);return from end
 local body=o.Radius(unit);local size=Vector3.new(body*2,5,body*2)
 local cf,extent=o.Bounds(target);local floor=cf.Position.Y-extent.Y/2
 local outer=math.max(minimum+.2,range-.4)
 local step=(o.SpacingRadius and o.SpacingRadius(unit)or body)*2+.15
 local rows=A.spots(centre,Vector3.new(from.X,math.max(from.Y,floor+3),from.Z),outer,math.max(minimum+.2,math.min(extent.X,extent.Z)/2+body),step)
 local rejected=self.Rejected[unit]
 local checked=0
 for _,row in rows do
  if not self.Positions:available(unit,target,row.Point)then continue end -- a friend stands or is heading there
  checked+=1
  if checked%6==0 then task.wait();if not o.Valid(unit,token)or not target.Parent then return end end
  local cf=o.Surface(row.Point,size)
  if cf and o.InBounds(cf.Position)and o.Clear(cf,size,unit)then
   local at=cf.Position+Vector3.new(0,3,0);local distance=o.Distance(at,target);local excluded=false
   if rejected and rejected.Target==target and rejected.Token==token then for _,bad in rejected.Points do if math.abs(at.Y-bad.Y)<4 and flat(at,bad)<math.max(1.7,body)then excluded=true;break end end end
   if not excluded and distance<=range-.05 and distance>=minimum+.05 and o.Sight(unit,target,at)
    and self.Positions:settle(unit,target,at,token)then return at end
  end
 end
end
return A