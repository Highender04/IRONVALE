-- Original low-poly coastal scenery. Native geometry, existing materials and palm art.
local A={};local V,C,R=Vector3.new,CFrame.new,CFrame.Angles
local Catalog=require(script.Parent.RTSMapWorkshopCatalog57)
local Materials=require(game.ReplicatedStorage.RTS.RTSMaterials)
local function context(m,biome)
 local b=Catalog.Biomes[biome]or Catalog.Biomes.Greenlands
 local function p(name,size,at,role,mat,solid,rot,shape,color)
  local q=Instance.new(shape=="Wedge"and"WedgePart"or shape=="Truss"and"TrussPart"or"Part")
  q.Name=name;q.Size=size;q.CFrame=C(at)*(rot or CFrame.identity);q.Anchored=true;q.CanCollide=solid==true;q.CanTouch=false;q.CanQuery=true
  q.Material=mat or Enum.Material.WoodPlanks;q.Color=color or b[role]or b.Stone
  if shape=="Cylinder"then q.Shape=Enum.PartType.Cylinder end
  if role then q:SetAttribute("RTS_EditorTint",role)end
  if solid then q:SetAttribute("RTS_NoBuild",true);q:SetAttribute("RTS_BlocksGroundUnits",true)end
  Materials.apply(q,"Map")
  if role=="Wood"then
   local neutral=Color3.fromRGB(196,168,122);q.Color=q.Color:Lerp(neutral,.42)
   q:SetAttribute("RTS_EditorTintLift69",.42);q:SetAttribute("RTS_EditorTintNeutral69",neutral)
  end
  q.Parent=m;return q
 end
 local function beam(name,a,z,width,role,solid)
  return p(name,V(width,width,(z-a).Magnitude),(a+z)/2,role,Enum.Material.Wood,solid,CFrame.lookAt((a+z)/2,z).Rotation)
 end
 local function disc(name,w,d,h,at,role,mat,solid)
  return p(name,V(h,w,d),at,role,mat,solid,R(0,0,math.pi/2),"Cylinder")
 end
 return p,beam,disc,b
end
local function walk(p,bridge)
 p:SetAttribute("RTS_WalkSurface",true);p:SetAttribute("RTS_BuildableSurface",true);p:SetAttribute("RTS_NoBuild",nil);p:SetAttribute("RTS_BlocksGroundUnits",nil)
 if bridge then p:SetAttribute("RTS_BridgeWalkable",true)end
 return p
end
local function palm(m,biome,at,scale,angle)
 local t=require(script.Parent.RTSWorkshopTrees73).make("Palm",biome,{Scale=scale,Variant=1})
 t:PivotTo(C(at)*R(0,angle or 0,0));t.Parent=m
 -- The stamped group owns selection; existing palm trunk and foliage collision is retained.
 t:SetAttribute("RTS_MapBuilderObject",nil);return t
end
function A.make(id,biome,o)
 o=o or{};local def=assert(Catalog.Tools[id],"Unknown pirate asset")
 local h=tonumber(o.Height);if not h or h<=0 then h=def.Height end;h=math.clamp(h or 0,0,64)
 local length=math.clamp(tonumber(o.Length)or def.Depth,16,84)
 if id=="PirateWoodBridge75"then
  local opts=table.clone(o);opts.Style="Wood";opts.Length=length;opts.Height=math.max(h,(o.BoatClearance or 5)+1.5);opts.Scale=1
  local bridge=require(script.Parent.RTSMapWorkshopAssets57).make("Bridge",biome,opts)
  local _,rope= context(bridge,biome)
  for _,side in {-1,1}do local q=rope("Coastal rope handrail",V(-length/2+1,opts.Height+2.7,side*9.5),V(length/2-1,opts.Height+2.7,side*9.5),.16,"Sand",false);q.Material=Enum.Material.Fabric;q.MaterialVariant=""end
  bridge.Name=def.Name;bridge:SetAttribute("RTS_EditorAsset57",id);bridge:SetAttribute("RTS_PirateAsset75",true)
  if o.Scale and o.Scale~=1 then bridge:ScaleTo(math.clamp(o.Scale,.65,1.75))end;return bridge
 end
 local m=Instance.new("Model");m.Name=def.Name
 local p,beam,disc,b=context(m,biome)
 local sand=Color3.fromRGB(210,190,142);local iron=Color3.fromRGB(76,83,84);local dark=Color3.fromRGB(68,54,42)
 local variant=math.clamp(math.floor(tonumber(o.Variant)or 1),1,3)
 local function crate(at,s)
  s=s or 1;p("Cargo crate",V(2.7,2.5,2.5)*s,at+V(0,1.25*s,0),"Wood",Enum.Material.WoodPlanks,true)
  for _,y in {.4,2.1}do p("Crate binding",V(2.8,.16,2.6)*s,at+V(0,y*s,0),nil,Enum.Material.Metal,false,nil,nil,iron)end
  beam("Diagonal crate brace",at+V(-1.1,.35,-1.3)*s,at+V(1.1,2.2,-1.3)*s,.14*s,"Wood",false)
 end
 local function barrel(at,s)
  s=s or 1;disc("Barrel staves",2.4*s,2.4*s,3*s,at+V(0,1.5*s,0),"Wood",Enum.Material.WoodPlanks,true)
  for _,y in {.35,1.5,2.65}do disc("Barrel iron hoop",2.5*s,2.5*s,.13*s,at+V(0,y*s,0),nil,Enum.Material.Metal,false).Color=iron end
  disc("Barrel lid",2.1*s,2.1*s,.12*s,at+V(0,3.05*s,0),"Wood",Enum.Material.WoodPlanks,false)
 end
 local function flag(at,height)
  p("Pennant pole",V(.18,height,.18),at+V(0,height/2,0),"Wood",Enum.Material.Wood,true)
  local q=p("Weathered pirate pennant",V(2.5,1.7,.08),at+V(1.2,height-.9,0),nil,Enum.Material.Fabric,false,nil,nil,Color3.fromRGB(56,61,58))
  for _,side in {-1,1}do beam("Crossed pennant mark",at+V(.6,height-.9+side*.45,-.06),at+V(1.8,height-.9-side*.45,-.06),.11,nil,false).Color=Color3.fromRGB(217,208,179)end
 end
 local function hull(at,w,l,broken)
  p("Exposed keel",V(w*.52,.65,l*.86),at+V(0,.45,0),"Wood",Enum.Material.WoodPlanks,true)
  for _,side in {-1,1}do
   local segments=broken and 3 or 5
   for i=1,segments do local z=-l*.37+(i-1)*l*.74/math.max(1,segments-1)
    local hh=2.3+((i+variant)%3)*.45
    p("Broken hull planks",V(.5,hh,l/(segments+1)),at+V(side*w*.44,hh/2+.45,z),"Wood",Enum.Material.WoodPlanks,true,R(0,0,-side*.12))
    beam("Exposed ship rib",at+V(side*w*.2,.5,z),at+V(side*w*.45,hh+1,z),.32,"Wood",false)
   end
  end
  p("Broken bow",V(w*.76,2,l*.17),at+V(0,1.1,-l*.43),"Wood",Enum.Material.WoodPlanks,true,R(0,math.pi,0),"Wedge")
  p("Stern remnant",V(w*.72,1.8,1),at+V(0,1.25,l*.41),"Wood",Enum.Material.WoodPlanks,true,R(0,.08,0))
 end
 local function rock(at,size,angle,solid)
  return p("Faceted coastal rock",size,at,"Stone",Enum.Material.Rock,solid~=false,R(.07,angle or 0,-.04),"Wedge")
 end
 local function island(w,d,height,grassy)
  height=math.max(1,height)
  walk(disc("Rounded sand foundation",w,d,height*.35,V(0,height*.175,0),"Sand",Enum.Material.Sand,true))
  walk(disc("Landing beach shelf",w*.92,d*.92,height*.55,V(0,height*.275,0),"Sand",Enum.Material.Sand,true))
  walk(disc(grassy and"Tropical island crown"or"Round sand crown",w*.77,d*.75,height-.25,V(0,(height-.25)/2,0),grassy and"Grass"or"Sand",grassy and b.Material or Enum.Material.Sand,true))
  walk(disc("Level island top",w*.77,d*.75,.3,V(0,height-.15,0),grassy and"Grass"or"Sand",grassy and b.Material or Enum.Material.Sand,true))
  local rise=height*.45;local run=d*.35
  local ramp=p("Beach approach",V(8,rise,run),V(0,height*.55+rise/2,-d*.32),grassy and"Grass"or"Sand",grassy and b.Material or Enum.Material.Sand,true,nil,"Wedge")
  walk(ramp);ramp:SetAttribute("RTS_BuildableSurface",nil)
 end
 if id=="RoundIsland75"or id=="PalmIsland75"or id=="RockyIsland75"then
  island(def.Width,def.Depth,math.max(2,h),true)
  if id=="PalmIsland75"then
   palm(m,biome,V(-def.Width*.21,h,-def.Depth*.02),.75,.3);palm(m,biome,V(def.Width*.2,h,def.Depth*.16),.65,2)
  elseif id=="RockyIsland75"then
   for i=1,4 do local a=i*1.8;rock(V(math.cos(a)*def.Width*.27,h*.6,math.sin(a)*def.Depth*.27),V(6,3+i%2,5),a)end
  end
 elseif id=="RoundSand75"then island(def.Width,def.Depth,math.max(1,h),false)
 elseif id=="SandPatch75"then walk(disc("Rounded sand patch",10,8,.14,V(0,.07,0),"Sand",Enum.Material.Sand,true))
 elseif id=="CoastalCliff75"then
  h=math.max(4,h);disc("Solid coastal cliff core",32,21,h-.3,V(0,(h-.3)/2,0),"Stone",Enum.Material.Rock,true)
  for i=0,7 do local a=i*math.pi/4;rock(V(math.cos(a)*14,h*.43,math.sin(a)*8),V(9,h*.86,7),-a)end
  walk(disc("Rounded buildable cliff ledge",34,23,.45,V(0,h-.05,0),"Grass",b.Material,true))
 elseif id=="Shipwreck75"or id=="BrokenHull75"or id=="BuriedWreck75"or id=="BoatWreck75"then
  if id=="BoatWreck75"then
   hull(V(),3.2,6,true);beam("Lost rowing oar",V(-1.9,.5,-2.4),V(1.9,.8,-.6),.14,"Wood",false)
  elseif id=="BuriedWreck75"then
   hull(V(0,-1,0),12,25,true);walk(disc("Sand burying the hull",19,23,1.4,V(2,.7,1.4),"Sand",Enum.Material.Sand,true))
   beam("Buried broken mast",V(0,1,0),V(-5,5,3),.6,"Wood",true)
  else
   local broken=id=="BrokenHull75";local w,l=broken and 11 or 14,broken and 21 or 32;hull(V(),w,l,broken)
   if not broken then
    beam("Snapped main mast",V(0,.7,2),V(1.8,8,3),.7,"Wood",true)
    beam("Fallen spar",V(-w*.7,2.9,-5),V(w*.4,1.8,4),.35,"Wood",false)
    p("Torn sail",V(4,3,.08),V(1.5,4.2,3),nil,Enum.Material.Fabric,false,R(0,.25,.2),nil,Color3.fromRGB(202,190,151))
    barrel(V(-2,.8,8),.8)
   end
  end
 elseif id=="PiratePier75"or id=="HarborPlatform75"then
  h=math.max(2,h);local w=id=="PiratePier75"and 11 or 24;local l=id=="PiratePier75"and length or 22
  walk(p("Walkable harbor deck",V(w,.55,l),V(0,h,0),"Wood",Enum.Material.WoodPlanks,true))
  for _,side in {-1,1}do
   for z=-l/2+1,l/2-1,math.max(6,l/5)do
    p("Mooring timber pile",V(.7,h+1.7,.7),V(side*(w/2-.55),(h+1.7)/2,z),"Wood",Enum.Material.Wood,true)
    p("Mooring cap",V(.95,.2,.95),V(side*(w/2-.55),h+1.8,z),nil,Enum.Material.Metal,false,nil,nil,iron)
   end
   beam("Rope side rail",V(side*(w/2-.55),h+1.35,-l/2+1),V(side*(w/2-.55),h+1.35,l/2-1),.13,"Sand",false)
  end
  for z=-l/2+1,l/2-1,2 do p("Deck plank seam",V(w-.2,.035,.065),V(0,h+.29,z),nil,Enum.Material.Wood,false,nil,nil,dark)end
  if id=="HarborPlatform75"then
   crate(V(-7,h+.3,4));barrel(V(-7,h+.3,-3),.9)
   beam("Harbor crane upright",V(6,h,-5),V(6,h+6,-5),.6,"Wood",true)
   beam("Harbor crane jib",V(6,h+5.5,-5),V(1,h+6.2,-5),.4,"Wood",false)
   beam("Hoist rope",V(1,h+6.2,-5),V(1,h+2,-5),.08,"Sand",false)
  end
 elseif id=="PirateWatchtower75"then
  local top=math.max(10,h);for _,x in {-4.5,4.5}do for _,z in {-4.5,4.5}do
   p("Timber lookout leg",V(.8,top,.8),V(x,top/2,z),"Wood",Enum.Material.Wood,true)
  end end
  walk(p("Lookout deck",V(11,.55,11),V(0,top-1,0),"Wood",Enum.Material.WoodPlanks,true))
  for _,side in {-1,1}do
   beam("Diagonal tower bracing",V(side*4.5,1,-4.5),V(-side*4.5,top-2,-4.5),.3,"Wood",false)
   beam("Lookout rope rail",V(side*5,top+.4,-5),V(side*5,top+.4,5),.13,"Sand",false)
  end
  p("Climbable timber ladder",V(2,top,2),V(0,top/2,-5.4),"Wood",Enum.Material.Wood,true,nil,"Truss")
  for _,side in {-1,1}do p("Patched lookout awning",V(6,.3,12),V(side*2.6,top+3,0),"Sand",Enum.Material.Fabric,false,R(0,0,-side*.25))end
  flag(V(4.3,top+1,4),4)
 elseif id=="IslandShack75"then
  walk(p("Raised shack floor",V(17,.5,13),V(0,.75,0),"Wood",Enum.Material.WoodPlanks,true))
  p("Shack rear wall",V(17,6,.45),V(0,3.8,6),"Wood",Enum.Material.WoodPlanks,true)
  for _,side in {-1,1}do
   p("Shack side wall",V(.45,5.5,12),V(side*8,3.5,0),"Wood",Enum.Material.WoodPlanks,true)
   p("Porch post",V(.5,6.3,.5),V(side*6.5,3.9,-5.7),"Wood",Enum.Material.Wood,true)
   p("Palm-thatch roof",V(9.4,.45,15),V(side*4.1,7.7,0),"Sand",Enum.Material.Fabric,false,R(0,0,-side*.22))
  end
  barrel(V(5,1,-2),.8);p("Shuttered shack window",V(3,2,.2),V(0,4.2,5.7),nil,Enum.Material.Wood,false,nil,nil,dark)
 elseif id=="TreasureRuin75"then
  walk(disc("Treasure sand clearing",18,16,.18,V(0,.09,0),"Sand",Enum.Material.Sand,true))
  for i=1,5 do local a=i*1.1;p("Broken treasure masonry",V(3.5,2+i%3,2.2),V(math.cos(a)*7,(2+i%3)/2,math.sin(a)*6),"Stone",Enum.Material.Cobblestone,true,R(0,-a,0))end
  p("Treasure chest",V(3.6,1.9,2.4),V(0,1.15,0),"Wood",Enum.Material.WoodPlanks,true)
  p("Open chest lid",V(3.8,.35,2.6),V(0,2.55,.8),"Wood",Enum.Material.WoodPlanks,false,R(-.8,0,0))
  for _,x in {-1.25,1.25}do p("Chest iron strap",V(.18,2,2.5),V(x,1.15,0),nil,Enum.Material.Metal,false,nil,nil,iron)end
  for i=1,5 do disc("Dull gold treasure",.55,.55,.12,V(math.sin(i*2)*1.15,2.15,math.cos(i)*.55),"Accent",Enum.Material.Metal,false)end
 elseif id=="PirateCargo75"then
  crate(V(-3,0,-2));crate(V(-3,2.5,-2),.75);crate(V(0,0,2),.85)
  barrel(V(3.2,0,-1));barrel(V(3.5,0,2.5),.75)
  for i=1,3 do disc("Rope coil",2+i*.35,2+i*.35,.09,V(-3,.1*i,3),"Sand",Enum.Material.Fabric,false)end
 elseif id=="PalmCluster75"then
  palm(m,biome,V(-6,0,-3),.9,.2);palm(m,biome,V(5,0,3),.75,2.2);palm(m,biome,V(2,0,-5),.65,4)
 elseif id=="CoastalRuins75"then
  for _,side in {-1,1}do
   p("Weathered ruin footing",V(6,1,6),V(side*9,.5,0),"Stone",Enum.Material.Cobblestone,true)
   p("Broken arch pier",V(3.8,8,4),V(side*9,4.5,0),"Stone",Enum.Material.Cobblestone,true)
   for z=5,9,4 do p("Fallen coastal wall",V(4,2.5+z%3,3),V(side*9,(2.5+z%3)/2,z),"Stone",Enum.Material.Rock,true,R(0,.12*side,0))end
  end
  p("Old arch lintel",V(20,2.1,4.5),V(0,8.8,0),"Stone",Enum.Material.Cobblestone,true)
  for i=1,6 do rock(V((i-3.5)*3,.6,-4-(i%2)*2),V(2.1,1.2,2),i,false)end
 elseif id=="PirateCamp75"then
  for _,side in {-1,1}do
   p("Patched camp canvas",V(6.5,.24,9),V(-5+side*2.8,3.3,-3),"Sand",Enum.Material.Fabric,false,R(0,0,-side*.65))
   p("Camp support post",V(.35,4.5,.35),V(-5+side*4,2.25,-3),"Wood",Enum.Material.Wood,true)
  end
  crate(V(5,0,-5));barrel(V(7.8,0,-2),.9);flag(V(8,0,5),6)
  for i=1,8 do local a=i*math.pi/4;rock(V(math.cos(a)*2,.4,5+math.sin(a)*2),V(.9,.7,.9),a,false)end
  beam("Cold camp firewood",V(-1,.4,4),V(1,.5,6),.5,"Wood",false)
 else error("Missing pirate asset recipe: "..id)end
 m.WorldPivot=CFrame.identity;m:SetAttribute("RTS_MapBuilderObject",true);m:SetAttribute("RTS_EditorAsset57",id);m:SetAttribute("RTS_Biome",biome);m:SetAttribute("RTS_PirateAsset75",true);m:SetAttribute("RTS_EditorVariant63",variant)
 m:SetAttribute("RTS_MapObjectType",Catalog.Tools[id].Category=="Terrain"and"Mountain"or"Scenery")
 if o.Scale and o.Scale~=1 then m:ScaleTo(math.clamp(o.Scale,.65,1.75))end
 return require(script.Parent.RTSMapPlacement63).normalize(m,id)
end
return A
