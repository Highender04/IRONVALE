-- One-off authored composition recipe. Not a runtime map generator.
-- Reuses LightBurt's scenery templates; never modifies his maps or Workshop code.
local R={}
local V,C,A=Vector3.new,CFrame,CFrame.Angles
function R.build(original,reference)
 local out=Instance.new("Model");out.Name="Pine Highlands"
 for k,v in original:GetAttributes()do out:SetAttribute(k,v)end
 out.WorldPivot=original:GetPivot()
 local groups={}
 for _,name in {"Static","TerrainTiles","Markers","FarmSpots","NavalSites"}do
  local f=Instance.new("Folder");f.Name=name;f.Parent=out;groups[name]=f
 end
 original.Ground:Clone().Parent=out
 for _,v in original:GetChildren()do if v.Name:match("^Border_")then v:Clone().Parent=out end end
 local prototypes={}
 for _,v in reference.Static:GetChildren()do
  local id=v:GetAttribute("RTS_EditorAsset57")
  if id and not prototypes[id]then prototypes[id]=v end
 end
 local placement=require(game.ServerStorage.RTSMapPlacement63)
 local palette=require(game.ServerStorage.RTSMapWorkshopAssets57)
 local geometry={}
 local function box(m)
  local cf,s=m:GetBoundingBox()
  return {X=cf.Position.X,Z=cf.Position.Z,W=s.X,D=s.Z}
 end
 local function stamp(id,x,z,yaw,scale,height,y)
  local source=assert(prototypes[id],"Missing reference scenery: "..id)
  local m=source:Clone();m:PivotTo(C.identity)
  if scale and scale~=1 then m:ScaleTo(m:GetScale()*scale)end
  if height then
   local sy=height/m:GetExtentsSize().Y
   for _,p in m:GetDescendants()do if p:IsA("BasePart")then
    local q=p.CFrame;p.Size=V(p.Size.X,p.Size.Y*sy,p.Size.Z)
    p.CFrame=C.new(q.Position*V(1,sy,1))*q.Rotation
   end end
  end
  placement.normalize(m,id)
  if id~="Pine"and id~="Cherry"and id~="DeadTree"then palette.tint(m,"PineHighlands")end
  m:PivotTo(C.new(x,y or 0,z)*A(0,math.rad(yaw or 0),0))
  m:SetAttribute("RTS_MapBuilderObject",true);m:SetAttribute("RTS_DesignPass133",true)
  m.Parent=groups.Static
  return m
 end
 local function pair(id,x,z,yaw,scale,height,y)
  local a=stamp(id,x,z,yaw,scale,height,y)
  local b=stamp(id,-x,-z,(yaw or 0)+180,scale,height,y)
  return a,b
 end
 -- The two offset spines intercept the Castle-to-Castle line, leaving a valley and outer flanks.
 local rocks={
  {-32,0,36,30,-7},{-40,-26,38,38,9},{-30,-51,32,27,-13},{-48,-72,27,20,18},
  {-26,14,25,20,21},{-52,-10,23,15,-14}
 }
 for _,q in rocks do
  local a,b=pair("Mountain",q[1],q[2],q[5],q[3]/30,q[4])
  geometry[#geometry+1]=box(a);geometry[#geometry+1]=box(b)
 end
 -- Broken corner masses rather than a straight perimeter wall.
 for _,q in {{-122,-98,26,22,12},{-121,97,27,26,-19},{-131,57,17,15,8},{-128,-33,16,13,-10}}do
  local a,b=pair("Mountain",q[1],q[2],q[5],q[3]/30,q[4]);geometry[#geometry+1]=box(a);geometry[#geometry+1]=box(b)
 end
 -- Climbable six-stud overlooks, with exactly matched eighteen-stud-wide ramps.
 local a,b=pair("Plateau",90,62,0,1)
 local crown=6.0375
 pair("Ramp",90,32,0,1)
 local plateauBoxes={box(a),box(b)}
 local castles={}
 for slot=1,2 do
  local m=original.Static:FindFirstChild("Castle_P"..slot):Clone()
  local sign=slot==1 and 1 or -1
  m:PivotTo(C.new(98*sign,.6,-38*sign)*A(0,math.rad(slot==1 and 90 or -90),0))
  m.Parent=groups.Static;castles[slot]=m
  local spawn=original.Markers:FindFirstChild("PlayerSpawn_P"..slot):Clone()
  spawn.CFrame=C.lookAt(V(74*sign,.15,-38*sign),V(98*sign,.15,-38*sign));spawn.Parent=groups.Markers
 end
 local template=original.FarmSpots:FindFirstChildWhichIsA("BasePart");local farmPositions={}
 local function farm(x,z,y,slot,name)
  local p=template:Clone();p.Name=name;p.CFrame=C.new(x,y or .14,z);p.Size=V(14,.25,14)
  p:SetAttribute("RTS_HomePlayerSlot",slot);p:SetAttribute("RTS_CentralContested",false)
  p:SetAttribute("RTS_FarmPlotSize68","Normal");p:SetAttribute("RTS_FarmStyle69","Wheat")
  p:SetAttribute("RTS_MapObjectType","FarmPlot");p:SetAttribute("RTS_ObjectType","FarmSpot")
  p:SetAttribute("Occupied",false);p.CanCollide=false;p.CanTouch=false
  p.Parent=groups.FarmSpots;farmPositions[#farmPositions+1]=V(x,y or .14,z)
 end
 local homes={{96,-76},{119,-5},{71,-72},{72,5},{90,62}}
 for i,q in homes do
  local y=i==5 and crown+.14 or .14
  farm(q[1],q[2],y,1,"PineField_P1_"..i)
  farm(-q[1],-q[2],y,2,"PineField_P2_"..i)
 end
 farm(0,0,.14,nil,"PineField_Centre")
 -- Two mirrored fishing tarns. They preserve optional fishing without forcing bridge funnels.
 local waterSource
 for _,p in original.TerrainTiles:GetChildren()do if p:IsA("BasePart")and p:GetAttribute("RTS_MapObjectType")=="Water"then waterSource=p;break end end
 assert(waterSource,"Original water stamp required")
 local lakes={}
 for _,sign in {1,-1}do
  for ix=-3,3 do for iz=-1,1 do
   if math.abs(ix)==3 and math.abs(iz)==1 then continue end
   local p=waterSource:Clone();p.Name="Tarn_"..sign.."_"..ix.."_"..iz
   p.Size=V(8,.4,8);p.CFrame=C.new((16+ix*8)*sign,0,(-88+iz*8)*sign)
   p:SetAttribute("RTS_EditorCell",nil);p:SetAttribute("RTS_WaterClass73","River")
   p:SetAttribute("RTS_LiquidType63","LakeWater");p:SetAttribute("RTS_LiquidTop64",.2)
   p:SetAttribute("RTS_MapBuilderObject",true);p.CanCollide=false;p.Parent=groups.TerrainTiles
  end end
  lakes[#lakes+1]={X=16*sign,Z=-88*sign,W=56,D=24}
  local source=original.NavalSites:FindFirstChildWhichIsA("BasePart")
  if source then local marker=source:Clone();marker.Name="PineTarnFishing_"..sign;marker.CFrame=C.new(16*sign,.5,-88*sign);marker.Parent=groups.NavalSites end
 end
 pair("AbbeyRuins",-83,-99,17,.70)
 pair("RuinedTower",57,-105,-12,.65)
 pair("BrokenWall",-10,29,68,.60)
 local routes={
  {{-98,38},{-67,38},{-52,33},{-10,29},{0,0},{10,-29},{52,-33},{67,-38},{98,-38}},
  {{-98,38},{-111,7},{-101,-28},{-78,-59},{-69,-101},{-18,-108},{58,-108},{87,-83},{98,-38}}
 }
 local mirrored={};for _,p in routes[2]do mirrored[#mirrored+1]={-p[1],-p[2]}end;routes[#routes+1]=mirrored
 local function segment(x,z,a,b)
  local dx,dz=b[1]-a[1],b[2]-a[2];local t=math.clamp(((x-a[1])*dx+(z-a[2])*dz)/(dx*dx+dz*dz),0,1)
  return math.sqrt((x-a[1]-dx*t)^2+(z-a[2]-dz*t)^2)
 end
 local function nearBox(x,z,q,margin)return math.abs(x-q.X)<q.W/2+margin and math.abs(z-q.Z)<q.D/2+margin end
 local function clear(x,z,r)
  for _,f in farmPositions do if math.abs(x-f.X)<10+r and math.abs(z-f.Z)<10+r then return false end end
  for _,m in castles do local p=m:GetPivot().Position;if math.abs(x-p.X)<23+r and math.abs(z-p.Z)<22+r then return false end end
  for _,q in geometry do if nearBox(x,z,q,r)then return false end end
  for _,q in plateauBoxes do if nearBox(x,z,q,r+2)then return false end end
  for _,q in lakes do if nearBox(x,z,q,r+2)then return false end end
  for _,path in routes do for i=2,#path do if segment(x,z,path[i-1],path[i])<7+r then return false end end end
  for _,sign in {1,-1}do if math.abs(x-90*sign)<13+r and math.abs(z-32*sign)<18+r then return false end end
  return true
 end
 -- Curated forest pockets with repeatable jitter; both sides receive exact rotational pairs.
 local random=Random.new(133)
 local clusters={{110,85,19},{109,-101,14},{65,21,18},{12,54,17},{-9,-49,15},{-106,-20,18},{-76,-96,18},{-66,72,17}}
 local trees={};local attempts=0
 while #trees<72 and attempts<2200 do
  attempts+=1;local q=clusters[(attempts-1)%#clusters+1];local x=q[1]+random:NextNumber(-q[3],q[3]);local z=q[2]+random:NextNumber(-q[3],q[3])
  if math.abs(x)>128 or math.abs(z)>107 or not clear(x,z,2.1)or not clear(-x,-z,2.1)then continue end
  local spaced=true;for _,v in trees do if (V(x,0,z)-v).Magnitude<4.8 or (V(x,0,z)+v).Magnitude<4.8 then spaced=false;break end end
  if not spaced then continue end
  local id=#trees%10==0 and"DeadTree"or"Pine"
  pair(id,x,z,random:NextNumber(0,360),random:NextNumber(.90,1.18))
  trees[#trees+1]=V(x,0,z)
 end
 local stones=0
 for _=1,500 do
  if stones>=16 then break end
  local x,z=random:NextNumber(-119,119),random:NextNumber(-101,101)
  if not clear(x,z,5.5)or not clear(-x,-z,5.5)then continue end
  local crowded=false;for _,t in trees do if (V(x,0,z)-t).Magnitude<8 or(V(x,0,z)+t).Magnitude<8 then crowded=true;break end end
  if not crowded then pair(stones%3==0 and"Boulder"or"RockCluster",x,z,random:NextNumber(0,360),.55);stones+=1 end
 end
 out:SetAttribute("RTS_Description","A winding pine valley between broken rocky ridges. Hold the central Farm, flank through the woods, or fortify the low overlooks. Five scattered home plots per side; two fishing tarns.")
 out:SetAttribute("RTS_MapContentVersion",DateTime.now().UnixTimestampMillis)
 out:SetAttribute("RTS_EditorRevision59",(original:GetAttribute("RTS_EditorRevision59")or 0)+1)
 out:SetAttribute("RTS_MapStyle133","LightBurt-inspired pine valley")
 out:SetAttribute("RTS_DesignPass133",true);out:SetAttribute("RTS_StyleReference133",reference.Name)
 out:SetAttribute("RTS_LaunchReady",false)
 out:SetAttribute("RTS_NavalEnabled",true);out:SetAttribute("RTS_NavalMode59","Auto")
 out:SetAttribute("RTS_EditedAt59",DateTime.now().UnixTimestampMillis)
 return out,{Trees=#trees*2,RockPairs=stones,Routes=routes,PlateauHeight=crown}
end
return R
