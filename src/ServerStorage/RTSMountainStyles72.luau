-- Optional mountain art, revision72. No existing catalogue id is replaced.
-- Original solid CSG templates; native materials; no downloaded scripts or external mesh dependencies.
local A={Version="10.2.72",Types={}}
local V,C,R=Vector3.new,CFrame.new,CFrame.Angles
local catalog=require(script.Parent.RTSMapWorkshopCatalog57)
local library=script.Parent.RTSMountainShapes72
for id in catalog.MountainStyles72 do A.Types[id]=true end
local function solid(m,template,name,size,at,material,color,role,yaw,walk)
 local p=library[template]:Clone();p.Name=name;p.Size=size;p.CFrame=C(at)*R(0,yaw or 0,0)
 p.Anchored=true;p.CanCollide=true;p.CanTouch=false;p.CanQuery=true;p.CastShadow=true
 p.Material=material;p.MaterialVariant="";p.UsePartColor=true;p.Color=color
 p:SetAttribute("RTS_MountainMaterial72",true)
 if role then p:SetAttribute("RTS_EditorTint",role);p:SetAttribute("RTS_EditorTintLift69",.10);p:SetAttribute("RTS_EditorTintNeutral69",Color3.fromRGB(182,185,176))end
 if walk then
  p:SetAttribute("RTS_WalkSurface",true);p:SetAttribute("RTS_BuildableSurface",true);p:SetAttribute("RTS_NoBuild",nil);p:SetAttribute("RTS_BlocksGroundUnits",nil)
 else p:SetAttribute("RTS_NoBuild",true);p:SetAttribute("RTS_BlocksGroundUnits",true)end
 p.Parent=m;return p
end
function A.make(id,biome,o)
 assert(A.Types[id],"Unknown optional mountain style")
 o=o or{};local def=catalog.Tools[id];local b=catalog.Biomes[biome]or catalog.Biomes.Greenlands
 local m=Instance.new("Model");m.Name=def.Name
 local variant=math.clamp(math.floor(tonumber(o.Variant)or 1),1,3)
 local h=math.clamp(tonumber(o.Height)or def.Height,8,64)
 local stone=b.Stone:Lerp(Color3.fromRGB(182,185,176),.10)
 local dark=stone:Lerp(Color3.fromRGB(62,69,72),.14)
 local grass=b.Grass
 local mat=biome=="AridMesa"and Enum.Material.Sandstone or biome=="Ashlands"and Enum.Material.Basalt or Enum.Material.Rock
 local shift=(variant-2)
 local function peak(name,x,z,w,d,height,index,yaw,color)
  return solid(m,"Peak"..(((index or variant)-1)%3+1),name,V(w,height,d),V(x,height/2,z),mat,color or stone,"Stone",yaw or 0)
 end
 local function ledge(name,x,z,w,d,height,yaw,role,color)
  local body=solid(m,"Cliff"..variant,name.." face",V(w,height,d),V(x,height/2,z),mat,color or stone,role or"Stone",yaw or 0)
  local cap=solid(m,"Crown"..variant,name.." clearing",V(w*.94,.42,d*.94),V(x,height+.12,z),b.Material,grass,"Grass",yaw or 0,true)
  return body,cap
 end
 if id=="HighlandMassif72"then
  peak("Main summit",3,-3,34,30,h,variant,.08*shift)
  peak("West shoulder",-13,3,27,27,h*.70,variant+1,-.18)
  peak("Eastern buttress",15,9,24,25,h*.52,variant+2,.2)
  peak("Front foothill",-2,15,31,21,h*.33,variant+1,0,dark)
 elseif id=="AlpineNeedle72"then
  local p=peak("Alpine horn",2,-2,28,27,h,variant,.10*shift)
  local cap=library["SnowCap"..variant]:Clone()
  local dims=cap:GetAttribute("RelativeSize72");local offset=cap:GetAttribute("RelativeOffset72")
  cap.Name="Snow follows summit";cap.Size=p.Size*dims;cap.CFrame=p.CFrame*C(offset*p.Size)
  cap.Anchored=true;cap.CanCollide=false;cap.CanTouch=false;cap.CanQuery=true;cap.UsePartColor=true
  cap.Material=Enum.Material.Snow;cap.MaterialVariant="";cap.Color=Color3.fromRGB(222,231,231);cap:SetAttribute("RTS_MountainMaterial72",true);cap.Parent=m
  peak("Alpine shoulder",-8,8,29,25,h*.47,variant+1,-.15,dark)
  peak("Talus foot",11,11,21,22,h*.25,variant+2,.22)
 elseif id=="TwinPeaks72"then
  peak("Western summit",-14,-3,32,35,h,variant,-.12)
  peak("Eastern summit",14,2,32,31,h*(.76+variant*.025),variant+1,.16)
  peak("Rock saddle",0,6,36,27,h*.36,variant+2,0,dark)
 elseif id=="SerratedRidge72"then
  for i=1,4 do local high=({.58,1,.79,.48})[i]*h
   peak("Ridge summit "..i,math.sin(i*1.7+variant)*2.3,(i-2.5)*16,26,29,high,i+variant,math.sin(i)*.08)
  end
  solid(m,"Cliff"..variant,"Continuous ridge foot",V(23,h*.17,64),V(0,h*.085,0),mat,dark,"Stone",0)
 elseif id=="Escarpment72"then
  ledge("Upper meadow",0,0,27,56,h,0)
  for i=1,3 do peak("Cliff buttress "..i,11,(i-2)*17,16,23,h*(.68+(i%2)*.10+shift*.025),i+variant,math.pi/2,stone)end
 elseif id=="CanyonButte72"then
  local ochre=Color3.fromRGB(168,126,85)
  mat=Enum.Material.Sandstone
  solid(m,"Cliff"..variant,"Sandstone lower terrace",V(44,h*.36,38),V(0,h*.18,0),mat,ochre:Lerp(Color3.fromRGB(196,154,103),.25),"Stone",0)
  solid(m,"Cliff"..variant,"Dark sediment band",V(40-shift*1.2,h*.17,35+shift*.4),V(0,h*.395,0),mat,ochre:Lerp(Color3.fromRGB(116,81,60),.23),"Stone",0)
  solid(m,"Cliff"..variant,"Upper sandstone face",V(37+shift*.8,h*.58,32-shift*.7),V(0,h*.71,0),mat,ochre:Lerp(Color3.fromRGB(204,171,120),.25),"Stone",0)
  solid(m,"Crown"..variant,"Mesa summit",V(34,.42,29),V(0,h+.12,0),Enum.Material.Sandstone,Color3.fromRGB(196,165,113),"Sand",0,true)
  peak("Low scree bank",17,9,17,25,h*.29,variant+1,.1,ochre)
 elseif id=="BasaltColumns72"then
  for row=-1,1 do for col=-1,1 do
   local x=col*9+(row%2)*4.5;local z=row*8
   local height=h*math.clamp(.56+((col*5+row*3+variant*2)%7)*.065,.5,1)
   solid(m,"Column","Basalt column",V(11,height,11),V(x,height/2,z),Enum.Material.Basalt,Color3.fromRGB(92,103,104):Lerp(stone,.20+(col+1)*.035),"Stone",math.pi/6)
  end end
  solid(m,"Cliff"..variant,"Basalt foot",V(34,h*.15,30),V(0,h*.075,0),Enum.Material.Basalt,Color3.fromRGB(84,92,93),"Stone",0)
 elseif id=="MountainPass72"then
  for _,side in {-1,1}do
   -- All collision stays outside the protected central16-stud passage.
   peak(side<0 and"West pass summit"or"East pass summit",side*24,0,29,40,h*(side<0 and(1-shift*.035)or(.83+shift*.06)),variant+(side<0 and 0 or 1),0)
   peak("Outer pass shoulder",side*28,14,23,29,h*.43,variant+2,0,dark)
  end
 end
 if id=="AlpineNeedle72"then
  m["Snow follows summit"]:SetAttribute("RTS_AlpineVariant75",variant)
  require(script.Parent.RTSAlpineTip75).fix(m)
 end
 -- Fit ordinary style footprints. The pass retains its measured opening.
 if id~="MountainPass72"then
  local cf,size=m:GetBoundingBox();local factor=math.min(def.Width*.98/size.X,def.Depth*.98/size.Z);local ratio=V(factor,1,factor)
  for _,p in m:GetDescendants()do if p:IsA("BasePart")then
   local relative=p.Position-cf.Position;p.Size*=ratio;p.CFrame=C(relative*ratio+V(0,cf.Position.Y,0))*p.CFrame.Rotation
  end end
 end
 m.WorldPivot=CFrame.identity;m:SetAttribute("RTS_MapBuilderObject",true);m:SetAttribute("RTS_EditorAsset57",id)
 m:SetAttribute("RTS_MapObjectType","Mountain");m:SetAttribute("RTS_Biome",biome);m:SetAttribute("RTS_MountainStyle72",id)
 if o.Scale and o.Scale~=1 then m:ScaleTo(math.clamp(o.Scale,.65,1.75))end
 return require(script.Parent.RTSMapPlacement63).normalize(m,id)
end
return A
