-- Preserve the area outside a smaller brush when it intersects an existing tile.
local Brush={};local V=Vector3.new
local function eligible(p,kind)
 local t=p:GetAttribute("RTS_MapObjectType")
 return p:IsA("BasePart")and(t=="Ground"or t=="Road"or t=="Water")and(not kind or t==kind)
end
function Brush.at(container,position,kind)
 local best,y
 if not container then return end
 for _,p in container:GetDescendants()do if eligible(p,kind)then
  local q=p.CFrame:PointToObjectSpace(position)
  if math.abs(q.X)<=p.Size.X/2+.001 and math.abs(q.Z)<=p.Size.Z/2+.001 then
   local top=p.Position.Y+p.Size.Y/2;if not y or top>y then best=p;y=top end
  end
 end end
 return best
end
function Brush.trim(container,position,width,kind)
 local x0,x1,z0,z1=position.X-width/2,position.X+width/2,position.Z-width/2,position.Z+width/2
 local plans={}
 for _,p in container:GetDescendants()do if eligible(p,kind)then
  local a,b,c,d=p.Position.X-p.Size.X/2,p.Position.X+p.Size.X/2,p.Position.Z-p.Size.Z/2,p.Position.Z+p.Size.Z/2
  local loX,hiX,loZ,hiZ=math.max(a,x0),math.min(b,x1),math.max(c,z0),math.min(d,z1)
  if hiX-loX>.001 and hiZ-loZ>.001 then plans[#plans+1]={Part=p,Rects={{a,loX,c,d},{hiX,b,c,d},{loX,hiX,c,loZ},{loX,hiX,hiZ,d}}}end
 end end
 for _,plan in plans do local p=plan.Part;local parent=p.Parent
  for i,r in plan.Rects do if r[2]-r[1]>.001 and r[4]-r[3]>.001 then
   local copy=p:Clone();copy.Name=(p:GetAttribute("RTS_MapObjectType")or"Tile").."_Brush_"..game.HttpService:GenerateGUID(false):sub(1,8)
   local size=V(r[2]-r[1],p.Size.Y,r[4]-r[3]);local at=V((r[1]+r[2])/2,p.Position.Y,(r[3]+r[4])/2);local delta=at-p.Position
   copy.Size=size;copy.CFrame=CFrame.new(at)*p.CFrame.Rotation
   for _,child in copy:GetDescendants()do if child:IsA("BasePart")then
    child.CFrame+=delta
    if child.Name=="LiquidNavigation"or child.Name=="WaterNavigation"then child.Size=V(size.X,child.Size.Y,size.Z)
    elseif child.Name=="CoolingCrust"then child.Size=V(math.max(.05,size.X-.2),child.Size.Y,math.max(.05,size.Z-.2))end
   end end
   copy.Parent=parent
  end end
  p.Parent=nil
 end
end
return Brush
