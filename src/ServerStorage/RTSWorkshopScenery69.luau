-- Authored-style scenery with shared joinery, masonry and deliberate silhouettes.
-- All props are neutral. Collision uses structural pieces; visual detail remains nonblocking.
local A={}
local V,C,R=Vector3.new,CFrame.new,CFrame.Angles
local Catalog=require(script.Parent.RTSMapWorkshopCatalog57)
local Materials=require(game.ReplicatedStorage.RTS.RTSMaterials)
local function context(m,biome)
 local b=Catalog.Biomes[biome]or Catalog.Biomes.Greenlands
 local function p(name,size,at,role,mat,solid,rot,shape,color)
  local o=Instance.new(shape=="Wedge"and"WedgePart"or"Part");o.Name=name;o.Size=size;o.CFrame=C(at)*(rot or CFrame.identity)
  o.Anchored=true;o.CanCollide=solid==true;o.CanTouch=false;o.CanQuery=true
  o.Color=color or b[role]or b.Stone;o.Material=mat or Enum.Material.Wood
  o.TopSurface=Enum.SurfaceType.Smooth;o.BottomSurface=Enum.SurfaceType.Smooth
  if shape=="Ball"then o.Shape=Enum.PartType.Ball elseif shape=="Cylinder"then o.Shape=Enum.PartType.Cylinder end
  if role then o:SetAttribute("RTS_EditorTint",role)end
  if solid then o:SetAttribute("RTS_BlocksGroundUnits",true);o:SetAttribute("RTS_NoBuild",true)end
  Materials.apply(o,"Map")
  -- Color maps already contain pigment. Lift tints so texture and biome color do not multiply into black.
  local key=o:GetAttribute("RTS_ArtMaterial")
  local lifts={Timber=.42,Foliage=.40,Terracotta=.64,RoofSlate=.34,Cliff=.20,Ashlar=.12}
  local lift=lifts[key]
  if lift then
   local neutral=key=="Terracotta"and Color3.fromRGB(236,225,199)or key=="Timber"and Color3.fromRGB(196,168,122)or Color3.fromRGB(218,224,204)
   o.Color=o.Color:Lerp(neutral,lift)
   if role then o:SetAttribute("RTS_EditorTintLift69",lift);o:SetAttribute("RTS_EditorTintNeutral69",neutral)end
  end
  o.Parent=m;return o
 end
 local function beam(name,a,z,w,role,solid)
  return p(name,V(w,w,(z-a).Magnitude),(a+z)/2,role,Enum.Material.Wood,solid,CFrame.lookAt((a+z)/2,z).Rotation)
 end
 local function cylinder(name,r,h,at,role,mat,solid)
  return p(name,V(h,r*2,r*2),at,role,mat,solid,R(0,0,math.pi/2),"Cylinder")
 end
 local function gable(base,w,d,eave,rise)
  local angle=math.atan(rise/(w/2));local length=math.sqrt((w/2)^2+rise^2)
  for _,side in {-1,1}do
   local o=p("ShingledRoof",V(length,.32,d),base+V(side*w/4,eave+rise/2,0),"Roof",Enum.Material.ClayRoofTiles,false,R(0,0,-side*angle))
   beam("RoofBargeboard",base+V(side*w/2,eave,-d/2),base+V(0,eave+rise,-d/2),.23,"Wood",false)
  end
  p("RidgeCap",V(.32,.25,d+.12),base+V(0,eave+rise+.08,0),"Wood",Enum.Material.Wood,false)
 end
 local function window(base,x,y,z)
  p("WindowRecess",V(1.4,1.65,.12),base+V(x,y,z),nil,Enum.Material.SmoothPlastic,false,nil,nil,Color3.fromRGB(47,58,55))
  for _,s in {-1,1}do p("TimberShutter",V(.4,1.7,.16),base+V(x+s*.91,y,z-.04),"Wood",Enum.Material.WoodPlanks,false)end
  p("WindowSill",V(2.3,.2,.4),base+V(x,y-.9,z),"Stone",Enum.Material.Limestone,false)
  p("WindowMullion",V(.12,1.65,.16),base+V(x,y,z-.1),"Wood",Enum.Material.Wood,false)
 end
 local function house(base,w,d,h,barn)
  p("StoneFooting",V(w+.5,.65,d+.5),base+V(0,.325,0),"Stone",Enum.Material.Limestone,true)
  p("TimberHall",V(w,h,d),base+V(0,h/2+.5,0),barn and"Wood"or"Plaster",barn and Enum.Material.WoodPlanks or Enum.Material.Plaster,true)
  for _,x in {-w/2+.35,0,w/2-.35}do p("FacadeTimber",V(.28,h,.28),base+V(x,h/2+.5,-d/2-.08),"Wood",Enum.Material.Wood,false)end
  for _,y in {.8,h+.3}do p("SillBeam",V(w,.25,.3),base+V(0,y,-d/2-.1),"Wood",Enum.Material.Wood,false)end
  local width=barn and 5 or 2.4
  p("PlankDoor",V(width,4.5,.19),base+V(0,2.75,-d/2-.15),"Wood",Enum.Material.WoodPlanks,false)
  for _,y in {1.4,3.7}do p("DoorIronStrap",V(width-.2,.16,.12),base+V(0,y,-d/2-.28),"Iron",Enum.Material.Metal,false)end
  if not barn then for _,x in {-w*.29,w*.29}do window(base,x,4.2,-d/2-.17)end end
  gable(base,w+1.8,d+1.7,h+.5,barn and 4.4 or 3)
 end
 local function rock(base,w,h,d,yaw)
  local cf=C(base)*R(0,yaw or 0,0)
  local body=p("GraniteRock",V(w*.7,h*.75,d*.86),base+V(0,h*.375,0),"Stone",Enum.Material.Granite,true,R(0,yaw or 0,0))
  for _,side in {-1,1}do
   local o=p("FacetedRock",V(w*.48,h*.88,d*.88),base+V(side*w*.28,h*.44,0),"Stone",Enum.Material.Granite,true,R(0,(yaw or 0)+side*math.pi/2,0),"Wedge")
  end
  p("WeatheredRockCrown",V(w*.58,.35,d*.65),base+V(0,h*.77,0),"Stone",Enum.Material.Slate,false,R(0,yaw or 0,0))
 end
 return b,p,beam,cylinder,gable,house,rock,window
end
function A.tree(m,style,at,variant,biome)
 local b,p,beam,cylinder=context(m,biome)
 local h=12+(variant%3)*1.2
 if style=="Apple"then h=9 elseif style=="Ancient"then h=20 end
 local trunk=cylinder("TreeTrunk",style=="Ancient"and 1.4 or .65,h*.62,at+V(0,h*.31,0),"Wood",Enum.Material.Wood,true)
 for i=1,3 do local a=i*math.pi*2/3+variant*.4;beam("ExposedRoot",at+V(0,.35,0),at+V(math.cos(a)*2.1,.2,math.sin(a)*2.1),.5,"Wood",false)end
 if style=="Birch"then
  trunk.Color=Color3.fromRGB(212,211,190);trunk:SetAttribute("RTS_EditorTint",nil)
  for i=1,4 do p("BirchBarkMark",V(1.28,.18,.08),at+V(0,i*1.4,-.65),nil,Enum.Material.Wood,false,nil,nil,Color3.fromRGB(66,69,63))end
 end
 if style=="Pine"then
  for level=1,3 do local w=9-level*1.65;local y=h*.37+level*2.2
   for _,side in {-1,1}do p("PineFoliage",V(w,3.6,w/2),at+V(0,y,side*w/4),"Leaves",Enum.Material.LeafyGrass,false,R(0,side==1 and math.pi or 0,0),"Wedge")end
  end
 elseif style=="Palm"then
  for i=1,6 do local a=i*math.pi/3;local tip=at+V(math.cos(a)*5.3,h*.8,math.sin(a)*5.3)
   beam("PalmStem",at+V(0,h,0),tip,.2,"Wood",false)
   p("PalmLeaf",V(2.2,.16,5.6),at+V(math.cos(a)*2.6,h*.91,math.sin(a)*2.6),"Leaves",Enum.Material.LeafyGrass,false,R(.25,a,math.sin(a)*.2))
  end
 elseif style=="Dead"then
  for i=1,4 do local a=i*2.4+variant;local tip=at+V(math.cos(a)*3.8,h*.63+i*.6,math.sin(a)*3.8)
   beam("BareBranch",at+V(0,h*.42,0),tip,.38,"Wood",false)
   beam("BranchTip",tip,tip+V(math.cos(a+.6)*1.8,1.3,math.sin(a+.6)*1.8),.16,"Wood",false)
  end
 else
  for i=1,5 do local a=i*2.4+variant*.3;local spread=style=="Ancient"and 5 or 2.5
   local tip=at+V(math.cos(a)*spread,h*.63+(i%3)*.8,math.sin(a)*spread)
   beam("TreeLimb",at+V(0,h*.38,0),tip,.4,"Wood",false)
   p("LeafCanopy",V(style=="Ancient"and 9 or 5.5,3.5,style=="Ancient"and 8 or 5.2),tip+V(0,1.0,0),"Leaves",Enum.Material.LeafyGrass,false,R(0,a,0),"Ball")
   if style=="Apple"then for j=1,2 do p("OrchardFruit",V(.5,.5,.5),tip+V(j-1.4,-.25,j%2-.5),nil,Enum.Material.SmoothPlastic,false,nil,"Ball",Color3.fromRGB(160,69,43))end end
  end
 end
 if biome=="WinterMarch"and style~="Dead"and style~="Palm"then
  p("SettledSnow",V(3.4,.22,3),at+V(0,h*.84,0),nil,Enum.Material.Snow,false,nil,nil,Color3.fromRGB(221,232,231))
 end
end
function A.make(id,biome,o)
 o=o or{};local d=Catalog.Tools[id];assert(d,"Unknown scenery.")
 local m=Instance.new("Model");m.Name=d.Name
 local b,p,beam,cylinder,gable,house,rock,window=context(m,biome)
 local variant=math.floor(o.Variant or 1);local h=math.clamp(tonumber(o.Height)or d.Height or 0,4,64)
 local function at(x,y,z)return V(x,y,z)end
 if id=="Tree"or id=="Pine"or id=="Birch"or id=="Palm"or id=="DeadTree"or id=="Forest"or id=="OrchardTree"or id=="GnarledOak"then
  local style=(id=="Tree"or id=="Forest")and b.Tree or id=="DeadTree"and"Dead"or id=="OrchardTree"and"Apple"or id=="GnarledOak"and"Ancient"or id
  if id=="Forest"then for i=1,5 do A.tree(m,style,at(math.cos(i*2.4)*7,0,math.sin(i*2.4)*7),variant+i,biome)end else A.tree(m,style,Vector3.zero,variant,biome)end
 elseif id=="Mountain"or id=="Ridge"then
  if id=="Mountain"then
   rock(at(-9,0,-6),23,h*.66,24,-.3+variant*.06)
   rock(at(7,0,-3),25,h,23,.35+variant*.04)
   rock(at(1,0,11),24,h*.72,24,-.12)
  else
   for i=1,3 do rock(at(math.sin(i+variant)*2,0,(i-2)*18),20,h*(.58+(i%3)*.15),24,math.sin(i)*.12)end
  end
 elseif id=="Boulder"or id=="RockCluster"or id=="GraniteTor"or id=="RockyBank"then
  local count=id=="Boulder"and 1 or id=="RockCluster"and 3 or id=="GraniteTor"and 3 or 5
  for i=1,count do local high=id=="GraniteTor"and h*(.65+(i%2)*.25)or id=="RockyBank"and 2+(i%3)*.7 or 4+(i%2)
   rock(at(count==1 and 0 or math.cos(i*2.4)*4.4,0,count==1 and 0 or math.sin(i*2.4)*3),id=="GraniteTor"and 14 or 6,high,id=="GraniteTor"and 12 or 5,variant*.2+i*.6)
  end
 elseif id=="Cottage"or id=="Barn"or id=="Bakehouse"then
  local barn=id=="Barn";local w,d= barn and 20 or 14,barn and 14 or 12
  house(Vector3.zero,w,d,barn and 7.4 or 6.4,barn)
  p("HearthChimney",V(1.6,5.7,1.6),at(w*.3,9.8,2),"Stone",Enum.Material.Brick,true)
  p("ChimneyCoping",V(2.1,.4,2.1),at(w*.3,12.8,2),"Stone",Enum.Material.Limestone,false)
  if id=="Bakehouse"then
   p("StoneOven",V(4.5,3.8,4.5),at(8.3,1.9,0),"Stone",Enum.Material.Brick,true)
   p("OvenMouth",V(1.8,1.8,.12),at(8.3,1,-2.31),nil,Enum.Material.SmoothPlastic,false,nil,nil,Color3.fromRGB(49,43,35))
   p("BreadShelf",V(3,.2,1.1),at(6.4,1.3,-5.7),"Wood",Enum.Material.Wood,false)
  end
 elseif id=="Well"or id=="StoneFountain"then
  local r=id=="Well"and 3.4 or 5.3
  cylinder("StoneWellPlinth",r,.65,at(0,.325,0),"Stone",Enum.Material.Limestone,true)
  for i=1,10 do local a=i*math.pi/5;p("BasinMasonry",V(2,1.7,.8),at(math.cos(a)*(r-.7),1.2,math.sin(a)*(r-.7)),"Stone",Enum.Material.Limestone,true,R(0,-a-math.pi/2,0))end
  local water=cylinder("StillWater",r-1.2,.12,at(0,1.1,0),"Water",Enum.Material.Glass,false);water.Transparency=.25
  if id=="Well"then
   for _,side in {-1,1}do p("WellUpright",V(.4,5,.4),at(side*2.9,2.5,0),"Wood",Enum.Material.Wood,false)end
   beam("WindingShaft",at(-3.3,4.5,0),at(3.3,4.5,0),.35,"Wood",false)
   p("WellRope",V(.1,2.5,.1),at(0,3.2,0),"Linen",Enum.Material.Fabric,false)
   gable(Vector3.zero,7.4,4.6,5.1,1.7)
  else
   cylinder("FountainColumn",.75,3.7,at(0,2.1,0),"Stone",Enum.Material.Limestone,true)
   cylinder("UpperBasin",2.2,.4,at(0,4.1,0),"Stone",Enum.Material.Limestone,false)
   for i=1,4 do local a=i*math.pi/2;local stream=p("FountainWater",V(.14,2.8,.14),at(math.cos(a)*1.8,2.9,math.sin(a)*1.8),"Water",Enum.Material.Glass,false);stream.Transparency=.35 end
  end
 elseif id=="TimberFence"or id=="Hedge"or id=="DryStoneWall"then
  if id=="Hedge"then
   for i=-2,2 do p("HedgeFoliage",V(4.4,3.4,3.2),at(i*3.6,1.7,math.sin(i)*.25),"Leaves",Enum.Material.LeafyGrass,true,R(0,i*.1,0),"Ball")end
  elseif id=="TimberFence"then
   for _,x in {-9,0,9}do p("FencePost",V(.55,3.2,.55),at(x,1.6,0),"Wood",Enum.Material.Wood,false)end
   for _,y in {1.0,2.4}do p("FenceRail",V(18.8,.3,.25),at(0,y,0),"Wood",Enum.Material.Wood,false)end
   beam("DiagonalBrace",at(-8,.7,0),at(0,2.6,0),.25,"Wood",false)
  else
   for row=1,3 do for i=1,6 do local x=(i-3.5)*3.2+(row%2)*.5;p("DryStoneBlock",V(3.05,.95,2.6),at(x,(row-.5)*.95,math.sin(i*4+variant)*.2),"Stone",Enum.Material.Slate,true,R(0,math.sin(i+row)*.06,0))end end
  end
 elseif id=="LavenderPatch"or id=="ReedBank"then
  for i=1,16 do local a=i*2.4;local x,z=math.cos(a)*(i%4),math.sin(a)*(i%4)
   local height=id=="ReedBank"and 2.6+(i%3)*.4 or 1.2+(i%3)*.2
   p("PlantStem",V(.1,height,.1),at(x,height/2,z),"Leaves",Enum.Material.Grass,false)
   p("FlowerHead",V(.24,.65,.24),at(x,height,z),id=="ReedBank"and"Wood"or nil,Enum.Material.Grass,false,nil,nil,id=="LavenderPatch"and Color3.fromRGB(146,129,166)or nil)
  end
 elseif id=="MarketStall"or id=="Pavilion"then
  local wide=id=="Pavilion"and 16 or 10;local deep=id=="Pavilion"and 13 or 7
  for _,x in {-wide/2+1,wide/2-1}do for _,z in {-deep/2+1,deep/2-1}do p("AwningPost",V(.36,6.7,.36),at(x,3.35,z),"Wood",Enum.Material.Wood,true)end end
  for _,side in {-1,1}do p("CanvasAwning",V(wide/2+.35,.2,deep+.3),at(side*wide/4,7.0,0),"Linen",Enum.Material.Fabric,false,R(0,0,-side*.2))end
  if id=="MarketStall"then
   p("MerchantCounter",V(9,.45,3.2),at(0,2.2,-1.0),"Wood",Enum.Material.WoodPlanks,true)
   for _,x in {-2.7,0,2.7}do p("ProduceBasket",V(1.8,.5,1.6),at(x,2.6,-1),"Wood",Enum.Material.Wood,false);p("MarketProduce",V(1.4,.45,1.15),at(x,3,-1),"Crop",Enum.Material.LeafyGrass,false)end
  else for _,x in {-5,5}do p("PavilionBench",V(1.7,1.1,7),at(x,.55,0),"Wood",Enum.Material.WoodPlanks,false)end end
 elseif id=="HayStack"then
  for row=1,2 do for i=1,3 do
   local bale=p("HayBale",V(3.2,2.0,2.6),at((i-2)*3.3,(row-.5)*2,0),"Thatch",Enum.Material.Fabric,false)
   for _,z in {-.75,.75}do p("BaleBinding",V(3.25,2.05,.12),bale.Position+at(0,0,z),"Wood",Enum.Material.Wood,false)end
  end end
  p("PitchforkHandle",V(.14,4.2,.14),at(5,2.1,0),"Wood",Enum.Material.Wood,false,R(0,0,.17))
 elseif id=="Apiary"then
  for i=1,3 do local x=(i-2)*4.2
   p("HiveStand",V(2.6,.4,2.7),at(x,.4,0),"Wood",Enum.Material.WoodPlanks,false)
   for j=1,3 do cylinder("WovenHive",1.25-(j-1)*.18,.65,at(x,.8+(j-.5)*.65,0),"Thatch",Enum.Material.Fabric,false)end
   p("HiveEntrance",V(.55,.2,.1),at(x,1,-1.26),nil,Enum.Material.SmoothPlastic,false,nil,nil,Color3.fromRGB(52,44,32))
  end
 elseif id=="Watermill"then
  house(at(-2,0,0),13,12,8,false)
  p("MillChimney",V(1.5,5,1.5),at(-5,11,2),"Stone",Enum.Material.Brick,true)
  local center=at(7.6,5,0);local radius=4.5
  for i=1,12 do local a=i*math.pi/6
   local q=center+at(0,math.cos(a)*radius,math.sin(a)*radius)
   p("WaterwheelPaddle",V(2.0,.35,1.5),q,"Wood",Enum.Material.WoodPlanks,false,R(a,0,0))
   beam("WheelSpoke",center,q,.18,"Wood",false)
  end
  p("WheelAxle",V(3.4,.7,.7),center,"Wood",Enum.Material.Wood,true)
 elseif id=="BellRuin"then
  for _,x in {-5,5}do p("BellTowerPier",V(3,11,5),at(x,5.5,0),"Stone",Enum.Material.Limestone,true)end
  p("BrokenBellLintel",V(13,2.5,5),at(0,11.8,0),"Stone",Enum.Material.Limestone,true)
  local bell=p("OldBell",V(2.6,2.8,2.6),at(0,9.5,0),"Iron",Enum.Material.Metal,false,nil,"Ball")
  for i=1,5 do p("BellTowerRubble",V(1.8,.8,1.4),at(math.cos(i*2)*6,.4,math.sin(i*2)*5),"Stone",Enum.Material.Slate,false,R(0,i*.7,0))end
 elseif id=="RuinedManor"then
  for _,side in {-1,1}do
   for _,z in {-8,0,8}do p("RuinedMasonryPier",V(2.8,5+(z%3),3),at(side*12,(5+(z%3))/2,z),"Stone",Enum.Material.Limestone,true)end
   p("BrokenManorWall",V(8,3,2.2),at(side*8,1.5,10),"Stone",Enum.Material.Cobblestone,true)
  end
  p("ManorHearth",V(4,8,3),at(-8,4,-9),"Stone",Enum.Material.Brick,true)
  beam("FallenRoofBeam",at(-7,.5,-5),at(7,1.0,5),.7,"Wood",false)
 elseif id=="StatueRuin"then
  p("MonumentPlinth",V(7,1,7),at(0,.5,0),"Stone",Enum.Material.Limestone,true)
  p("CarvedPedestal",V(4,2.8,4),at(0,2.4,0),"Stone",Enum.Material.Limestone,true)
  p("StoneTorso",V(2.4,3,1.7),at(.3,5.3,0),"Stone",Enum.Material.Limestone,true,R(0,0,.08))
  p("BrokenCloak",V(3,3.2,1),at(.3,5.2,.9),"Stone",Enum.Material.Slate,false,R(.18,0,0))
  p("FallenCrown",V(1.8,1.3,1.7),at(4.5,.7,-1),"Stone",Enum.Material.Limestone,false,R(.2,.6,.7))
 elseif id=="SplitRidge"then
  for _,side in {-1,1}do
   p("RidgeCore",V(12,h,32),at(side*13,h/2,side*3),"Stone",Enum.Material.Granite,true)
   for i=1,3 do p("RidgeSlopedFace",V(6,h*(.6+i*.08),10),at(side*18,h*(.6+i*.08)/2,(i-2)*10),"Stone",Enum.Material.Granite,true,R(0,side*math.pi/2,0),"Wedge")end
  end
 elseif id=="RockShelter"then
  for _,side in {-1,1}do p("ShelterRockPier",V(6,h,23),at(side*13,h/2,0),"Stone",Enum.Material.Granite,true)end
  local top=p("ShelterRockRoof",V(32,3,24),at(0,h+1.5,0),"Stone",Enum.Material.Slate,true)
  top:SetAttribute("RTS_NoBuild",nil);top:SetAttribute("RTS_BlocksGroundUnits",nil);top:SetAttribute("RTS_BuildableSurface",true);top:SetAttribute("RTS_WalkSurface",true);top:SetAttribute("RTS_CaveRoof",true)
  local zone=p("ShelterProtectedLane",V(20,h,24),at(0,h/2,0),nil,Enum.Material.SmoothPlastic,false);zone.Transparency=1;zone.CanQuery=false;zone:SetAttribute("RTS_CaveZone",true)
 elseif id=="Cart"or id=="Crates"then
  if id=="Cart"then
   p("CartChassis",V(9,.4,5.2),at(0,1.9,0),"Wood",Enum.Material.WoodPlanks,false)
   for _,side in {-1,1}do
    p("CartSide",V(9,1.2,.3),at(0,2.6,side*2.5),"Wood",Enum.Material.WoodPlanks,false)
    local wheel=p("CartWheel",V(.3,3.8,3.8),at(-1.3,1.9,side*2.9),"Wood",Enum.Material.Wood,false,nil,"Cylinder");wheel.CFrame*=R(0,math.pi/2,0)
    beam("CartShaft",at(3.5,1.8,side*1.6),at(7,.7,side*1.6),.22,"Wood",false)
   end
  else
   for i=1,3 do local q=at((i-2)*3.1,1.2,0);p("SupplyCrate",V(2.7,2.4,2.5),q,"Wood",Enum.Material.WoodPlanks,false)
    for _,y in {-.7,.7}do p("CrateIronBand",V(2.8,.16,2.6),q+at(0,y,0),"Iron",Enum.Material.Metal,false)end
    beam("CrateDiagonal",q+at(-1.2,-1,-1.3),q+at(1.2,1,-1.3),.14,"Wood",false)
   end
  end
 else error("No scenery recipe for "..id)end
 m.WorldPivot=CFrame.identity;m:SetAttribute("RTS_MapBuilderObject",true);m:SetAttribute("RTS_MapObjectType",(id=="GraniteTor"or id=="SplitRidge"or id=="Mountain"or id=="Ridge")and"Mountain"or id=="RockShelter"and"Cave"or"Scenery")
 m:SetAttribute("RTS_EditorAsset57",id);m:SetAttribute("RTS_Biome",biome);m:SetAttribute("RTS_ArtRevision69",true)
 if o.Scale and o.Scale~=1 then m:ScaleTo(math.clamp(o.Scale,.65,1.75))end
 return require(script.Parent.RTSMapPlacement63).normalize(m,id)
end
return A
