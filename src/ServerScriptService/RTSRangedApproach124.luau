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
  and self.O.Sight(unit,target,from)and self.Positions:currentContact(unit,target,from,token)
end
function A:claim(unit,target,range,minimum,token)
 local o=self.O;local from,centre=o.Position(unit),o.Target(target)
 if not from or not centre or not target.Parent or not o.Valid(unit,token)then return end
 if self:contact(unit,target,from,range,minimum,token)then return from end
 local body=o.Radius(unit);local size=Vector3.new(body*2,5,body*2)
 local cf,extent=o.Bounds(target);local floor=cf.Position.Y-extent.Y/2
 local away=Vector3.new(from.X-centre.X,0,from.Z-centre.Z);away=away.Magnitude>.01 and away.Unit or Vector3.zAxis
 local rows={};local outer=math.max(minimum+.2,range-.4)
 for _,radius in {outer,math.max(minimum+.2,outer-body*2)}do
  for _,degrees in {0,15,-15,30,-30,60,-60,90,-90,135,-135,180}do
   local v=CFrame.Angles(0,math.rad(degrees),0):VectorToWorldSpace(away)
   local at=centre+v*radius;at=Vector3.new(at.X,math.max(from.Y,floor+3),at.Z)
   rows[#rows+1]={Point=at,Cost=flat(from,at)}
  end
 end
 table.sort(rows,function(a,b)return a.Cost<b.Cost end)
 local rejected=self.Rejected[unit]
 for i,row in rows do
  if i%6==0 then task.wait();if not o.Valid(unit,token)or not target.Parent then return end end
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