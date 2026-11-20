-- One terrain-following wall profile for authority, ghosts and replicated stonework.
local G={}
local Surface=require(script.Parent.RTSBuildSurface)
local Gates=require(script.Parent.RTSGateLayout)
local waters=setmetatable({},{__mode="k"})
local function waterParts(map)
 if not waters[map]then
  local out={};for _,p in map:GetDescendants()do if p:IsA("BasePart")and p:GetAttribute("RTS_MapObjectType")=="Water"then out[#out+1]=p end end
  waters[map]=out
 end
 return waters[map]
end
local function flat(v)return Vector3.new(v.X,0,v.Z)end
function G.endpointInset(frame,kind,towards,C,model)
 local overlap=.22
 if kind=="Gatehouse"then
  local delta=flat(towards-frame.Position)
  local axis=delta.Magnitude>.01 and frame:VectorToObjectSpace(delta.Unit)or Vector3.xAxis
  return C.Buildings.Gatehouse.Size.X/(2*math.max(.01,math.abs(axis.X)))-overlap
 end
 local cf=model and model:GetAttribute("RTS_WallSocketCF106")
 local size=model and model:GetAttribute("RTS_WallSocketSize106")
 local direction=flat(towards-frame.Position)
 if typeof(cf)~="CFrame"or typeof(size)~="Vector3"or direction.Magnitude<.01 then
  return C.Buildings.WallTower.WallEndInset
 end
 -- An inscribed shaft ellipse gives a safe overlap at every tower rotation,
 -- including diagonal links; a square trim bounding box leaves corner gaps.
 local socket=frame*cf
 local origin=socket:PointToObjectSpace(frame.Position)
 local axis=socket:VectorToObjectSpace(direction.Unit)
 local rx,rz=math.max(.2,size.X/2),math.max(.2,size.Z/2)
 local aa=(axis.X/rx)^2+(axis.Z/rz)^2
 local bb=2*(origin.X*axis.X/(rx*rx)+origin.Z*axis.Z/(rz*rz))
 local cc=(origin.X/rx)^2+(origin.Z/rz)^2-1
 local discriminant=bb*bb-4*aa*cc
 if aa<1e-6 or discriminant<0 then return C.Buildings.WallTower.WallEndInset end
 local edge=(-bb+math.sqrt(discriminant))/(2*aa)
 return math.max(.3,edge-overlap)
end
function G.plan(map,a,kindA,b,kindB,C,options)
 options=options or{};local def=C.Buildings.WallTower;local cfg=C.Walls
 local pa,pb=a.Position,b.Position;local delta=flat(pb-pa);local distance=delta.Magnitude
 if distance<8 then return nil,"Towers are too close to connect."end
 if distance>def.LinkRange then return nil,string.format("Wall limit: %d studs (selected %.1f).",def.LinkRange,distance)end
 if kindA=="Gatehouse"and not Gates.gateSide(a,pb,def.LinkRange,C.Buildings.Gatehouse.Size.X)
  or kindB=="Gatehouse"and not Gates.gateSide(b,pa,def.LinkRange,C.Buildings.Gatehouse.Size.X)then return nil,"Connect to the side of a Gatehouse, along the wall line."end
 for _,endpoint in {{a,kindA,pb},{b,kindB,pa}}do
  if endpoint[2]=="Gatehouse"then
   local relative=endpoint[1]:PointToObjectSpace(endpoint[3])
   local sideDepth=math.abs(relative.Z)*C.Buildings.Gatehouse.Size.X/(2*math.max(.01,math.abs(relative.X)))
   if sideDepth>C.Buildings.Gatehouse.Size.Z/2-def.WallThickness/2 then
    return nil,"Align the Gatehouse with the wall so it joins a side pillar."
   end
  end
 end
 local ay=options.BaseA or pa.Y-(kindA=="Gatehouse"and .5 or .7)
 local by=options.BaseB or pb.Y-(kindB=="Gatehouse"and .5 or .7)
 if math.abs(by-ay)>cfg.MaxRise or math.abs(by-ay)/distance>cfg.MaxSlope then return nil,"Use an intermediate tower on this steep ascent."end
 local ia=G.endpointInset(a,kindA,pb,C,options.ModelA)
 local ib=G.endpointInset(b,kindB,pa,C,options.ModelB)
 local length=distance-ia-ib;if length<2 then return nil,"Leave more room between these fortifications."end
 local axis=delta.Unit;local start=flat(pa)+axis*ia;local finish=flat(pb)-axis*ib
 local count=math.ceil(length/cfg.SectionLength);local step=length/count
 local rows={};local low,high=math.huge,-math.huge
 for i=1,count do
  local along=ia+(i-.5)*step;local p=flat(pa)+axis*along
  local expected=ay+(by-ay)*along/distance
  local hit=Surface.sample(map,Vector3.new(p.X,math.max(ay,by)+2,p.Z),{Rise=cfg.MaxRise,Drop=cfg.MaxRise*2+40,World=options.World,MinimumNormal=math.cos(math.rad(C.TerrainControls.MaxSlopeDegrees))})
  if not hit then return nil,"The wall needs supported ground or a bridge along its whole length."end
  local base=hit.Position.Y
  if math.abs(base-expected)>cfg.MaxRise then return nil,"The terrain falls away too far. Use another tower."end
  if not Surface.deck(hit.Instance)then
   for _,water in waterParts(map)do
    local q=water.CFrame:PointToObjectSpace(hit.Position)
    if math.abs(q.X)<water.Size.X/2 and math.abs(q.Z)<water.Size.Z/2 and base<water.Position.Y+water.Size.Y/2+.25 then return nil,"Walls need a bridge deck to cross water."end
   end
  end
  local top=math.max(expected,base)+def.WallHeight
  rows[#rows+1]={Z=length/2-(i-.5)*step,Base=base-.35,Top=top,Length=step+.08}
  low=math.min(low,base-.35);high=math.max(high,top+1.8)
 end
 local mid=(start+finish)/2;local y=(low+high)/2
 local cf=CFrame.lookAt(Vector3.new(mid.X,y,mid.Z),Vector3.new(finish.X,y,finish.Z))
 for _,row in rows do row.Base-=y;row.Top-=y end
 return {CF=cf,Length=length,Height=high-low,Thickness=def.WallThickness,Rows=rows,Distance=distance}
end
function G.build(plan,piece)
 -- The axis is an invisible query/pivot volume. Only the stepped masonry collides.
 local root=piece("WallAxis",Vector3.new(plan.Thickness,plan.Height,plan.Length),CFrame.new(),false)
 root.Transparency=1;root.CanQuery=false
 for _,row in plan.Rows do
  local h=row.Top-row.Base
  piece("WallSegment",Vector3.new(plan.Thickness,h,row.Length),CFrame.new(0,(row.Top+row.Base)/2,row.Z),true)
  piece("WallCap",Vector3.new(plan.Thickness+.5,.55,row.Length+.08),CFrame.new(0,row.Top+.28,row.Z),true)
  piece("Merlon",Vector3.new(plan.Thickness+.7,1.55,math.min(1.35,row.Length*.6)),CFrame.new(0,row.Top+1,row.Z),true)
 end
 return root
end
return G
