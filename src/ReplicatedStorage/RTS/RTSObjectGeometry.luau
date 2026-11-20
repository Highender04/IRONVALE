-- Shared oriented building surfaces. Decorative bounds remain intact; no collision changes.
local Geometry={}
function Geometry.bounds(target)
 if target:IsA("BasePart")then return target.CFrame,target.Size end
 local root=target.PrimaryPart
 if root then
  local cf,size=target:GetAttribute("RTS_BodyCF99"),target:GetAttribute("RTS_BodySize99")
  if typeof(cf)=="CFrame"and typeof(size)=="Vector3"then return root.CFrame*cf,size end
 end
 return target:GetBoundingBox()
end
function Geometry.closest(position,target)
 local cf,size=Geometry.bounds(target);local p=cf:PointToObjectSpace(position);local half=size*.5
 return cf:PointToWorldSpace(Vector3.new(math.clamp(p.X,-half.X,half.X),math.clamp(p.Y,-half.Y,half.Y),math.clamp(p.Z,-half.Z,half.Z)))
end
function Geometry.distance(position,target)
 return (position-Geometry.closest(position,target)).Magnitude
end
function Geometry.approach(position,target,range,padding)
 local cf,size=Geometry.bounds(target);local p=cf:PointToObjectSpace(position);local half=size*.5
 local q=Vector3.new(math.clamp(p.X,-half.X,half.X),math.clamp(p.Y,-half.Y,half.Y),math.clamp(p.Z,-half.Z,half.Z))
 local away=Vector3.new(p.X-q.X,0,p.Z-q.Z)
 if away.Magnitude<.05 then
  if half.X-math.abs(p.X)<half.Z-math.abs(p.Z)then
   q=Vector3.new(p.X<0 and-half.X or half.X,q.Y,q.Z);away=Vector3.new(p.X<0 and-1 or 1,0,0)
  else
   q=Vector3.new(q.X,q.Y,p.Z<0 and-half.Z or half.Z);away=Vector3.new(0,0,p.Z<0 and-1 or 1)
  end
 else away=away.Unit end
 return cf:PointToWorldSpace(q+away*math.max(padding or 2.35,(range or 4)-.75))
end
return Geometry
