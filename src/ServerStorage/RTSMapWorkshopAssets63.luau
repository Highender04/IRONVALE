-- Purpose-built expanded scenery. Solid route barriers use a small number of collision pieces.
local A={};local V,C,R=Vector3.new,CFrame.new,CFrame.Angles
function A.make(id,biome,o)
 local catalog=require(script.Parent.RTSMapWorkshopCatalog57);local d=catalog.Tools[id];local b=catalog.Biomes[biome]or catalog.Biomes.Greenlands
 o=o or{};local m=Instance.new("Model");m.Name=d.Name
 local h=math.max(4,o.Height or d.Height or 16);local variant=math.floor(o.Variant or 1)
 local rng=Random.new(variant*7919+#id*37)
 local function p(name,size,at,role,mat,solid,rot,shape)
  local x=Instance.new(shape=="Wedge"and"WedgePart"or"Part");x.Name=name;x.Size=size;x.CFrame=C(at)*(rot or CFrame.identity)
  x.Anchored=true;x.CanTouch=false;x.CanCollide=solid==true;x.Color=b[role]or b.Stone;x.Material=mat or Enum.Material.Rock
  if shape=="Ball"then x.Shape=Enum.PartType.Ball end
  x.TopSurface=Enum.SurfaceType.Smooth;x.BottomSurface=Enum.SurfaceType.Smooth;x:SetAttribute("RTS_EditorTint",role)
  if solid then x:SetAttribute("RTS_BlocksGroundUnits",true);x:SetAttribute("RTS_NoBuild",true)end;x.Parent=m;return x
 end
 local function walk(x)x:SetAttribute("RTS_BlocksGroundUnits",nil);x:SetAttribute("RTS_NoBuild",nil);x:SetAttribute("RTS_WalkSurface",true);x:SetAttribute("RTS_BuildableSurface",true)end
 local function beam(name,a,z,w,role,solid)
  return p(name,V(w,w,(z-a).Magnitude),(a+z)/2,role,Enum.Material.Wood,solid,CFrame.lookAt((a+z)/2,z).Rotation)
 end
 local function stone(at,size,rot)return p("Weathered stone",size,at,"Stone",Enum.Material.Rock,true,rot)end
 local function column(x,z,height,radius)
  local x=p("Carved column",V(height,radius*2,radius*2),V(x,height/2,z),"Stone",Enum.Material.Limestone,true,R(0,0,math.pi/2));x.Shape=Enum.PartType.Cylinder;return x
 end
 if id=="AlpinePeak"or id=="CragRidge"or id=="SandstoneMesa"or id=="CoastalCliff"or id=="TerracedHill"then
  local tiers=id=="TerracedHill"and 3 or 5
  for i=0,tiers-1 do
   local f=1-i*(id=="CragRidge"and .12 or .16);local th=h/tiers+.15
   local x=stone(V(math.sin(i*2+variant)*1.1,th/2+i*h/tiers,math.cos(i+variant)*.8),V(d.Width*f,th,d.Depth*f),R(0,math.rad((i%2)*4),0))
   if id=="SandstoneMesa"then x.Material=Enum.Material.Sandstone;x.Color=Color3.fromRGB(179-i*6,138-i*4,95-i*3);x:SetAttribute("RTS_EditorTint",nil)
   elseif id=="TerracedHill"then x.Material=b.Material;x.Color=b.Grass;x:SetAttribute("RTS_EditorTint","Grass");walk(x)end
   if i==tiers-1 and(id=="SandstoneMesa"or id=="CoastalCliff")then walk(x)end
  end
  if id=="AlpinePeak"then
   p("Snow ridge",V(13,2,12),V(0,h+.6,0),nil,Enum.Material.Snow,false).Color=Color3.fromRGB(225,234,235)
   for side=-1,1,2 do p("Peak slope",V(13,h*.65,17),V(side*4,h*.8,0),"Stone",Enum.Material.Slate,true,R(0,side*math.pi/2,0),"Wedge")end
  end
 elseif id=="BasaltSpire"then
  for i=1,7 do local a=i*2.4;local y=h*(.45+(i%3)*.2)
   local x=stone(V(math.cos(a)*7,y/2,math.sin(a)*7),V(5,y,5),R(0,a,0));x.Material=Enum.Material.Basalt;x.Color=Color3.fromRGB(61+i*3,68+i*2,75+i);x:SetAttribute("RTS_EditorTint",nil)
  end
 elseif id=="RockArch"or id=="CavernMouth"or id=="Aqueduct"then
  local archHeight=id=="Aqueduct"and 15 or h
  if id=="Aqueduct"then
   for _,x in {-17,0,17}do column(x,0,archHeight,2.1);stone(V(x,1,0),V(6,2,10))end
   for _,x in {-8.5,8.5}do stone(V(x,archHeight,0),V(17,3,8))end
  else
   local width=id=="CavernMouth"and 42 or 38;local depth=id=="CavernMouth"and 44 or 12
   for _,side in {-1,1}do
    stone(V(side*(width/2-3.5),archHeight/2,0),V(7,archHeight,depth),R(0,side*.04,0))
    stone(V(side*(width/2-2),archHeight*.3,0),V(7,archHeight*.6,depth+3),R(0,side*.08,0))
   end
   local roof=stone(V(0,archHeight+1.5,0),V(width,4,depth));walk(roof);roof:SetAttribute("RTS_CaveRoof",true)
   local zone=p("Protected passage",V(width-14,archHeight,depth),V(0,archHeight/2,0),nil,nil,false);zone.Transparency=1;zone.CanQuery=false;zone:SetAttribute("RTS_CaveZone",true)
  end
 elseif id=="Volcano"then
  for i=1,10 do local a=i*math.pi/5;local size=V(14,h*(.65+(i%3)*.1),14)
   local x=stone(V(math.cos(a)*15,size.Y/2,math.sin(a)*15),size,R(0,a,0));x.Material=Enum.Material.Basalt
  end
  local x=p("Crater embers",V(18,.3,18),V(0,h*.4,0),nil,Enum.Material.Neon,false);x.Color=Color3.fromRGB(208,72,24)
 elseif id=="Dune"then
  for _,side in {-1,1}do local x=p("Windward slope",V(30,h,18),V(0,h/2,side*9),"Sand",Enum.Material.Sand,true,R(0,side==1 and math.pi or 0,0),"Wedge");walk(x)end
 elseif id=="Willow"or id=="Cypress"or id=="AncientOak"then
  local height=id=="Cypress"and 22 or id=="AncientOak"and 18 or 15
  local trunk=p("Trunk",V(id=="AncientOak"and 3 or 1.5,height*.65,1.8),V(0,height*.325,0),"Wood",Enum.Material.Wood,true)
  for i=1,6 do local a=i*math.pi/3;beam("Root",V(0,.4,0),V(math.cos(a)*3,.25,math.sin(a)*3),.8,"Wood",false)end
  if id=="Cypress"then
   for i=1,5 do p("Evergreen crown",V(6-i*.65,7,6-i*.65),V(0,8+i*2.2,0),"Leaves",Enum.Material.Grass,false,nil,"Ball")end
  else
   for i=1,7 do local a=i*2.4;local radius=id=="AncientOak"and 6 or 4.5;local tip=V(math.cos(a)*radius,height*.75+(i%3),math.sin(a)*radius)
    beam("Branch",V(0,height*.5,0),tip,.7,"Wood",false);p("Leaf crown",V(7,5,7),tip,"Leaves",Enum.Material.Grass,false,nil,"Ball")
    if id=="Willow"then p("Hanging fronds",V(2.8,6,2.8),tip+V(0,-3,0),"Leaves",Enum.Material.Grass,false,nil,"Ball")end
   end
  end
 elseif id=="FernPatch"or id=="LilyPatch"then
  for i=1,9 do local a=i*2.4;local at=V(math.cos(a)*(i%3+1),.15,math.sin(a)*(i%3+1))
   if id=="LilyPatch"then p("Lily leaf",V(2,.12,1.6),at,"Leaves",Enum.Material.Grass,false,R(0,a,0),"Ball")
   else for j=1,4 do beam("Fern frond",at,at+V(math.cos(a+j)*2,1.2,math.sin(a+j)*2),.35,"Leaves",false)end end
  end
 elseif id=="Driftwood"then
  for i=1,5 do beam("Bleached branch",V(-5+i,.5,i-3),V(4,1+(i%2),i-4),.4+i*.12,"Sand",false)end
 elseif id=="CrystalCluster"or id=="BasaltRocks"then
  for i=1,7 do local a=i*2.3;local height=id=="CrystalCluster"and(3+i%3*2)or(2+i%3)
   local x=stone(V(math.cos(a)*4,height/2,math.sin(a)*4),V(2.5,height,2.5),R(.07*i,a,.05*i))
   if id=="CrystalCluster"then x.Material=Enum.Material.Glass;x.Color=Color3.fromRGB(126+i*5,119+i*3,153+i*4);x:SetAttribute("RTS_EditorTint",nil)
   else x.Material=Enum.Material.Basalt
    local glow=p("Cooling seam",V(1.6,.1,.18),x.Position+V(0,height/2,0),nil,Enum.Material.Neon,false);glow.Color=Color3.fromRGB(197,82,35)
   end
  end
 elseif id=="FallenPillar"then
  local x=p("Fallen column",V(15,4,4),V(0,2.2,0),"Stone",Enum.Material.Limestone,true,R(0,.12,.05));x.Shape=Enum.PartType.Cylinder
  for _,side in {-1,1}do stone(V(side*8,1.7,0),V(2,4,5),R(0,.1,0))end
 elseif id=="RuinedKeep"then
  for _,side in {-1,1}do for i=1,3 do
   stone(V(side*13,3+i%2*2,(i-2)*8),V(3,6+i%2*4,7))
   stone(V((i-2)*8,2+(i%3),side*12),V(7,4+(i%3)*2,3))
  end end
  for i=1,8 do p("Rubble",V(2,1,2),V(math.cos(i*2)*8,.5,math.sin(i*2)*8),"Stone",Enum.Material.Rock,false,R(0,i,0))end
 elseif id=="Shrine"or id=="BannerStones"then
  for i=0,2 do walk(stone(V(0,.4+i*.7,0),V(12-i*2,.8,12-i*2)))end
  if id=="Shrine"then
   for _,x in {-3,3}do column(x,0,7,1)end
   p("Shrine canopy",V(10,2,8),V(0,8,0),"Stone",Enum.Material.Slate,true)
   p("Carved altar",V(3,3,3),V(0,3,0),"Accent",Enum.Material.Limestone,true)
  else
   stone(V(0,3,0),V(3,4,3));beam("Standard",V(0,2,0),V(0,9,0),.3,"Wood",false);p("Pennant",V(3,2,.08),V(1.5,7.5,0),"Roof",Enum.Material.Fabric,false)
  end
 elseif id=="StandingStones"then
  for i=1,7 do local a=i*math.pi/4;stone(V(math.cos(a)*9,3+i%2,math.sin(a)*9),V(2.6,6+i%2*2,2),R(0,a,(i%3-1)*.06))end
 elseif id=="StoneSteps"then
  for i=0,7 do local rise=(i+1)*h/8;walk(p("Stone step",V(18,rise,3.5),V(0,rise/2,(i-3.5)*3.5),"Stone",Enum.Material.Cobblestone,true))end
 elseif id=="ShoreJetty"then
  for _,x in {-5,5}do for _,z in {-10,0,10}do p("Pier post",V(.9,3,.9),V(x,1.5,z),"Wood",Enum.Material.Wood,true)end end
  walk(p("Pier deck",V(13,.5,26),V(0,2,0),"Wood",Enum.Material.WoodPlanks,true))
  for z=-11,11,3 do p("Deck seam",V(12,.08,.12),V(0,2.3,z),"Road",Enum.Material.Wood,false)end
 elseif id=="SupplyWagon"then
  p("Wagon bed",V(12,1,7),V(0,2.4,0),"Wood",Enum.Material.WoodPlanks,false)
  for _,x in {-4,4}do for _,z in {-3.8,3.8}do
   local wheel=p("Wheel",V(.6,4,4),V(x,2,z),"Wood",Enum.Material.Wood,false,R(0,math.pi/2,0));wheel.Shape=Enum.PartType.Cylinder
  end end
  p("Canvas cover",V(10,4.5,6.8),V(0,5,0),"Sand",Enum.Material.Fabric,false,nil,"Ball")
 elseif id=="FishingHut"or id=="WatchCamp"then
  p("Timber cabin",V(12,6,10),V(0,3,0),"Wood",Enum.Material.WoodPlanks,true)
  for _,side in {-1,1}do p("Shingled roof",V(8,.5,12),V(side*3.3,7,0),"Roof",Enum.Material.WoodPlanks,false,R(0,0,-side*.35))end
  p("Door",V(3,4,.2),V(0,2,-5.1),"Road",Enum.Material.Wood,false)
  for i=1,5 do beam("Net rack",V(8,i*.9,0),V(8,i*.9,7),.14,"Wood",false)end
  beam("Rack post",V(8,0,0),V(8,5,0),.4,"Wood",false);beam("Rack post",V(8,0,7),V(8,5,7),.4,"Wood",false)
  if id=="WatchCamp"then for i=1,4 do p("Supply crate",V(2,2,2),V(-9,1,(i-2.5)*3),"Wood",Enum.Material.WoodPlanks,false)end end
 else error("Unknown expanded scenery: "..id)end
 for _,x in m:GetDescendants()do if x:IsA("BasePart")then
  -- Stable variants change weathering and silhouette details without randomizing collision on reload.
  x.Color=x.Color:Lerp(Color3.fromRGB(115,111,102),rng:NextNumber(0,.055))
 end end
 m.WorldPivot=CFrame.identity;m:SetAttribute("RTS_MapBuilderObject",true);m:SetAttribute("RTS_EditorAsset57",id)
 m:SetAttribute("RTS_EditorVariant63",variant);m:SetAttribute("RTS_Biome",biome);m:SetAttribute("RTS_MapObjectType",d.Category=="Terrain"and"Mountain"or"Scenery")
 if id=="CavernMouth"or id=="RockArch"then m:SetAttribute("RTS_MapObjectType","Cave")end
 if o.Scale and o.Scale~=1 then m:ScaleTo(math.clamp(o.Scale,.65,1.75))end
 return require(script.Parent.RTSMapPlacement63).normalize(m,id)
end
return A