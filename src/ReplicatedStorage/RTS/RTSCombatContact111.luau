-- Contact geometry for ground melee. A root is above a Farm's low crop collider.
-- This allowance removes root-height error without granting attacks through terrain.
local Geometry=require(script.Parent.RTSObjectGeometry)
local Contact={}
function Contact.distance(position,target)
 local q=Geometry.closest(position,target)
 local dx,dz=position.X-q.X,position.Z-q.Z
 local vertical=math.max(0,math.abs(position.Y-q.Y)-3)
 return math.sqrt(dx*dx+dz*dz+vertical*vertical)
end
function Contact.point(position,target)
 return Geometry.closest(position+Vector3.new(0,.4,0),target)
end
return Contact
