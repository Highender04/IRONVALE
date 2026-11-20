-- Reusable, anchored Studio scenery; no scripts, owned buildings or neutral armies.
local A={};local Catalog=require(script.Parent.RTSMapWorkshopCatalog57)
local function part(m,name,size,pos,role,material,solid,rotation)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=CFrame.new(pos)*(rotation or CFrame.identity);p.Anchored=true;p.CanTouch=false;p.CanCollide=solid==true
 p.Material=material or Enum.Material.Slate;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p:SetAttribute("RTS_EditorTint",role or"Stone");if solid then p:SetAttribute("RTS_BlocksGroundUnits",true);p:SetAttribute("RTS_NoBuild",true)end;p.Parent=m;return p
end
local function block(m,name,x,y,z,px,py,pz,role,material,solid,rotation)return part(m,name,Vector3.new(x,y,z),Vector3.new(px,py,pz),role,material,solid,rotation)end
local function walk(p)p:SetAttribute("RTS_BuildableSurface",true);p:SetAttribute("RTS_WalkSurface",true);p:SetAttribute("RTS_NoBuild",nil);p:SetAttribute("RTS_BlocksGroundUnits",nil)end
local function cylinder(m,name,r,h,pos,role,material,solid)
 local p=part(m,name,Vector3.new(h,r*2,r*2),pos,role,material,solid,CFrame.Angles(0,0,math.pi/2));p.Shape=Enum.PartType.Cylinder;return p
end
local function beam(m,name,a,b,width,role,solid)
 local mid=(a+b)*.5;local p=part(m,name,Vector3.new(width,width,(b-a).Magnitude),mid,role,Enum.Material.Wood,solid);p.CFrame=CFrame.lookAt(mid,b);return p
end
local function wedge(m,name,size,cf,role,material,solid)
 local p=Instance.new("WedgePart");p.Name=name;p.Size=size;p.CFrame=cf;p.Anchored=true;p.CanTouch=false;p.CanCollide=solid==true;p.Material=material;p:SetAttribute("RTS_EditorTint",role);p.Parent=m
 if solid then p:SetAttribute("RTS_NoBuild",true);p:SetAttribute("RTS_BlocksGroundUnits",true)end;return p
end
local function leaves(m,at,size,role)
 local p=part(m,"Foliage",size,at,role or"Leaves",Enum.Material.Grass,false);p.Shape=Enum.PartType.Ball;return p
end
function A.tint(model,biome)
 local b=Catalog.Biomes[biome]or Catalog.Biomes.Greenlands
 for _,p in model:GetDescendants()do if p:IsA("BasePart")then
  local role=p:GetAttribute("RTS_EditorTint");if role and b[role]then
   p.Color=b[role];if role=="Ground"or role=="Grass"then p.Material=b.Material end
  end
 end end
 model:SetAttribute("RTS_Biome",biome)
end
local function tree(m,style,at,variant)
 local h=12+(variant%3)*1.5
 local trunk=cylinder(m,"Trunk",.85,h*.65,at+Vector3.new(0,h*.325,0),"Wood",Enum.Material.Wood,true)
 if style=="Birch"then trunk.Color=Color3.fromRGB(208,205,184);trunk:SetAttribute("RTS_EditorTint",nil)
  for i=1,5 do local p=block(m,"Bark mark",1.75,.24,.1,at.X,at.Y+i*1.4,at.Z-.85,nil,Enum.Material.Wood,false);p.Color=Color3.fromRGB(67,68,61);p:SetAttribute("RTS_EditorTint",nil)end
 end
 if style=="Dead"then
  for side=-1,1,2 do beam(m,"Bare branch",at+Vector3.new(0,h*.55,0),at+Vector3.new(side*3,h*.85,side*1.5),.65,"Wood",false);beam(m,"Twig",at+Vector3.new(side*2,h*.75,side),at+Vector3.new(side*4,h*.9,side*2),.3,"Wood",false)end
 elseif style=="Pine"then
  for i=0,3 do local r=5-i*.9;local p=leaves(m,at+Vector3.new(0,h*.45+i*2.3,0),Vector3.new(r*2,4,r*2));p.Shape=Enum.PartType.Block;p.CFrame*=CFrame.Angles(0,math.rad(i*27+variant*11),0)end
 elseif style=="Palm"then
  for i=1,7 do local a=i*math.pi*2/7;local tip=at+Vector3.new(math.cos(a)*5,h-1,math.sin(a)*5);beam(m,"Palm frond",at+Vector3.new(0,h,0),tip,1.5,"Leaves",false)end
 else
  for i=1,3 do leaves(m,at+Vector3.new(math.cos(i*2.1+variant)*2,h*.7+i,math.sin(i*2.1+variant)*2),Vector3.new(7,6,7))end
 end
end
local function roof(m,width,depth,y)
 for _,side in {-1,1}do wedge(m,"Roof slope",Vector3.new(width,4,depth/2),CFrame.new(0,y,side*depth/4)*CFrame.Angles(0,side==1 and math.pi or 0,0),"Roof",Enum.Material.WoodPlanks,false)end
 block(m,"Ridge cap",width+.7,.6,.9,0,y+2,0,"Wood",Enum.Material.Wood,false)
end
function A.make(id,biome,options) if id=="Castle"then
  local lib=game.ServerStorage:FindFirstChild("RTSArtistLibrary95")
  local source=lib and lib:FindFirstChild("CastlePreview")
  if source then return require(script.Parent.RTSMapPlacement63).normalize(source:Clone(),id)end
 end

 if Catalog.ImportedAssets78 and Catalog.ImportedAssets78[id]then return require(script.Parent.RTSImportedScenery78).make(id,biome,options)end
 if Catalog.PirateAssets75 and Catalog.PirateAssets75[id]then return require(script.Parent.RTSPirateAssets75).make(id,biome,options)end
 if require(script.Parent.RTSWorkshopTrees73).Types[id]then return require(script.Parent.RTSWorkshopTrees73).make(id,biome,options)end
 if Catalog.MountainStyles72 and Catalog.MountainStyles72[id]then return require(script.Parent.RTSMountainStyles72).make(id,biome,options)end
 options=options or{};local def=Catalog.Tools[id];assert(def,"Unknown workshop asset")
 if Catalog.Detailed69 and Catalog.Detailed69[id]then return require(script.Parent.RTSWorkshopScenery69).make(id,biome,options)end
 if Catalog.ExtraAssets and Catalog.ExtraAssets[id]then return require(script.Parent.RTSMapWorkshopAssets63).make(id,biome,options)end
 local b=Catalog.Biomes[biome]or Catalog.Biomes.Greenlands;local m=Instance.new("Model");m.Name=def.Name
 local variant=math.floor(options.Variant or 1);local h=math.clamp(tonumber(options.Height)or def.Height,0,64)
 local stone=Enum.Material.Rock
 if id=="Tree"or id=="Pine"or id=="Birch"or id=="Palm"or id=="DeadTree"or id=="Forest"then
  local style=(id=="Tree"or id=="Forest")and b.Tree or id=="DeadTree"and"Dead"or id
  if id=="Forest"then for i=1,5 do tree(m,style,Vector3.new(math.cos(i*2.4)*7,0,math.sin(i*2.4)*7),variant+i)end
  else tree(m,style,Vector3.zero,variant)end
 elseif id=="Mountain"or id=="Ridge"then
  h=math.max(12,h);local width,depth=def.Width,def.Depth
  for i=0,3 do local ratio=1-i*.20;local y=h*(.16+i*.21);block(m,"Rock shelf",width*ratio,h*.26,depth*ratio,math.sin(i*2+variant)*width*.035,y,math.cos(i+variant)*depth*.025,"Stone",stone,true,CFrame.Angles(0,math.rad((i%2)*7),0))end
  if biome=="WinterMarch"then block(m,"Snow cap",width*.30,1,depth*.30,0,h*.92,0,"Ground",Enum.Material.Snow,false)end
 elseif id=="Plateau"then
  h=math.max(4,h);block(m,"Cliff face",40,h-.4,40,0,(h-.4)/2,0,"Stone",stone,true)
  local top=block(m,"Flat buildable crown",40,.5,40,0,h-.2,0,"Grass",b.Material,true);walk(top)
  for _,side in {-1,1}do block(m,"Broken edge",3,h*.6,24,side*20,h*.3,-2,"Stone",stone,true)end
 elseif id=="Ramp"then
  local p=wedge(m,"Walkable ramp",Vector3.new(24,math.max(4,h),40),CFrame.new(0,math.max(4,h)/2,0),"Ground",b.Material,true);walk(p)
 elseif id=="Cave"then
  h=math.max(12,h);for _,side in {-1,1}do block(m,"Cave wall",6,h,48,side*15,h/2,0,"Stone",stone,true)end
  local p=block(m,"Cave roof",36,5,48,0,h+2.5,0,"Stone",stone,true);walk(p)
  for i=-1,1,2 do for j=-1,1,2 do block(m,"Entrance buttress",5,h*.7,7,i*16,h*.35,j*24,"Stone",stone,true,CFrame.Angles(0,math.rad(i*j*9),0))end end
  local zone=block(m,"Cave no-build lane",24,h,48,0,h/2,0,nil,nil,false);zone.Transparency=1;zone.CanQuery=false;zone:SetAttribute("RTS_CaveZone",true)
 elseif id=="Bridge"then
  local length=options.Length or 52;local y=h+1.25;local mat=options.Style=="Stone"and Enum.Material.Cobblestone or Enum.Material.WoodPlanks;local role=options.Style=="Stone"and"Stone"or"Wood"
  local deck=block(m,"BridgeDeck",length,1,20,0,y-.5,0,role,mat,true);walk(deck);deck:SetAttribute("RTS_BridgeWalkable",true);deck:SetAttribute("RTS_MapObjectType","Bridge")
  local mod=Instance.new("PathfindingModifier");mod.Label="Bridge";mod.Parent=deck
  -- Wedges rise toward their local +Z end. Both approaches meet the deck exactly.
  local approach=math.max(8,y*2.8)
  for _,side in {-1,1}do
   local ramp=wedge(m,"Dry approach",Vector3.new(20,y,approach),CFrame.new(side*(length/2+approach/2),y/2,0)*CFrame.Angles(0,side==1 and -math.pi/2 or math.pi/2,0),role,mat,true)
   walk(ramp);ramp:SetAttribute("RTS_NoBuild",true)
  end
  for _,side in {-1,1}do
   block(m,"Rail",length,1,.7,0,y+2,side*9.8,role,mat,true)
   for x=-length/2+2,length/2-2,8 do block(m,"Post",.9,3.3,.9,x,y+1.2,side*9.8,role,mat,true)end
  end
  for x=-length/2+5,length/2-5,10 do local p=block(m,"Deck joint",.18,.1,19.7,x,y+.04,0,"Road",mat,false);p.CanQuery=false end
 elseif id=="Boulder"or id=="RockCluster"then
  local count=id=="Boulder"and 1 or 4
  for i=1,count do local r=count==1 and 5 or 2.5+(i%2);block(m,"Weathered rock",r*2,5+i,r*1.7,count==1 and 0 or math.cos(i*2)*5,(5+i)/2,count==1 and 0 or math.sin(i*2)*4,"Stone",stone,true,CFrame.Angles(.05*i,.6*i,.04*i))end
 elseif id=="Bush"then for i=1,4 do leaves(m,Vector3.new(math.cos(i*2)*2,1.3,math.sin(i*2)*2),Vector3.new(4,2.5,4))end
 elseif id=="Reeds"or id=="Flowers"then
  for i=1,15 do local x,z=math.sin(i*2.4)*4,math.cos(i*3.1)*4
   local stalk=block(m,"Stem",.15,id=="Reeds"and 3.5 or 1.2,.15,x,id=="Reeds"and 1.75 or .6,z,"Leaves",Enum.Material.Grass,false)
   if id=="Reeds"then block(m,"Reed head",.4,1,.4,x,3.2,z,"Wood",Enum.Material.Grass,false)
   else local flower=block(m,"Bloom",.65,.3,.65,x,1.25,z,nil,Enum.Material.SmoothPlastic,false);flower.Color=i%2==0 and Color3.fromRGB(210,191,113)or Color3.fromRGB(167,150,176);flower:SetAttribute("RTS_EditorTint",nil)end
  end
 elseif id=="Log"then
  local p=cylinder(m,"Fallen trunk",1.8,14,Vector3.new(0,2,0),"Wood",Enum.Material.Wood,false);p.CFrame=CFrame.new(0,2,0)*CFrame.Angles(0,math.pi/2,0)
  beam(m,"Broken branch",Vector3.new(1,2,0),Vector3.new(3,4.5,2),.8,"Wood",false)
 elseif id=="Stump"then cylinder(m,"Stump",2.4,2.8,Vector3.new(0,1.4,0),"Wood",Enum.Material.Wood,false)
  local cut=cylinder(m,"Cut face",2.2,.12,Vector3.new(0,2.85,0),"Sand",Enum.Material.Wood,false)
  for i=1,5 do beam(m,"Root",Vector3.new(),Vector3.new(math.cos(i*1.25)*3,.4,math.sin(i*1.25)*3),1,"Wood",false)end
 elseif id=="RuinedTower"or id=="WatchRuin"then
  if id=="RuinedTower"then
   cylinder(m,"Tower plinth",8,2,Vector3.new(0,1,0),"Stone",Enum.Material.Cobblestone,true)
   for i=1,8 do local a=i*math.pi/4;block(m,"Broken tower wall",5,9+(i%3)*2,3,math.cos(a)*5.7,(9+(i%3)*2)/2+1,math.sin(a)*5.7,"Stone",Enum.Material.Cobblestone,true,CFrame.Angles(0,-a+math.pi/2,0))end
  else
   for _,x in {-5,5}do for _,z in {-5,5}do block(m,"Timber leg",1.1,13,1.1,x,6.5,z,"Wood",Enum.Material.Wood,true)end end
   block(m,"Lookout deck",13,1,13,0,11,0,"Wood",Enum.Material.WoodPlanks,true);block(m,"Roof awning",15,1,15,0,15,0,"Wood",Enum.Material.WoodPlanks,false)
   for y=1,10,1.4 do block(m,"Ladder rung",2,.3,.5,-4,y,-5.8,"Wood",Enum.Material.Wood,false)end
  end
 elseif id=="BrokenWall"then
  for i=1,6 do local h=4+(i%3)*1.6;block(m,"Masonry",4,h,5,(i-3.5)*4,h/2,math.sin(i)*.4,"Stone",Enum.Material.Cobblestone,true)end
  for i=1,5 do block(m,"Fallen stone",1.8,1.2,2,(i-3)*4,.6,3+(i%2),"Stone",stone,false)end
 elseif id=="RuinedGate"or id=="StoneArch"then
  for _,side in {-1,1}do
   block(m,"Pier footing",6,1.5,8,side*11,.75,0,"Stone",Enum.Material.Cobblestone,true)
   block(m,"Arch pier",4,12,6,side*10,6,0,"Stone",Enum.Material.Cobblestone,true)
  end
  block(m,"Lintel",24,3,6,0,13,0,"Stone",Enum.Material.Cobblestone,true)
  if id=="RuinedGate"then block(m,"Broken crown",7,3,6,-7,16,0,"Stone",stone,true)else block(m,"Keystone",3,4,7,0,13,0,"Accent",Enum.Material.Cobblestone,false)end
 elseif id=="AbbeyRuins"then
  for _,side in {-1,1}do for z=-10,10,10 do block(m,"Broken abbey pier",3,8+(z%3),4,side*14,4,z,"Stone",Enum.Material.Cobblestone,true)end end
  for _,side in {-1,1}do block(m,"Low nave wall",10,3,3,side*9,1.5,12,"Stone",Enum.Material.Cobblestone,true)end
  block(m,"Altar",7,3,4,0,1.5,7,"Stone",Enum.Material.Marble,true)
  for i=1,7 do block(m,"Rubble",2,1+(i%3),2,math.sin(i*4)*9,1,math.cos(i*2)*8,"Stone",stone,false)end
 elseif id=="Obelisk"then
  block(m,"Stepped base",9,1.5,9,0,.75,0,"Stone",Enum.Material.Cobblestone,true);block(m,"Shaft",3,13,3,0,8,0,"Stone",Enum.Material.Slate,true)
  wedge(m,"Broken point",Vector3.new(3,3,3),CFrame.new(0,16,0),"Stone",stone,false)
 elseif id=="Graveyard"then
  for i=1,8 do local x=((i-1)%4-1.5)*5;local z=i<=4 and -5 or 4;block(m,"Headstone",1.5,2.5,.7,x,1.25,z,"Stone",Enum.Material.Slate,false,CFrame.Angles(0,0,math.rad((i%3-1)*9)))end
  for _,side in {-1,1}do block(m,"Boundary fragment",3,2.4,18,side*11,1.2,0,"Stone",Enum.Material.Cobblestone,true)end
 elseif id=="Cottage"or id=="Barn"then
  local width,depth=id=="Barn"and 22 or 16,id=="Barn"and 16 or 14
  block(m,"Neutral building",width,8,depth,0,4,0,id=="Barn"and"Wood"or"Sand",id=="Barn"and Enum.Material.WoodPlanks or Enum.Material.Plaster,true)
  for _,side in {-1,1}do block(m,"Timber frame",.8,8.5,depth+.2,side*(width/2-.7),4.3,0,"Wood",Enum.Material.Wood,false)end
  roof(m,width+2,depth+2,10)
  block(m,"Door",3.5,5,.2,0,2.5,-depth/2-.1,"Wood",Enum.Material.WoodPlanks,false)
  block(m,"Chimney",2,6,2,width*.28,12,depth*.15,"Stone",Enum.Material.Brick,false)
 elseif id=="Well"then
  cylinder(m,"Well rim",3.8,2.5,Vector3.new(0,1.25,0),"Stone",Enum.Material.Cobblestone,true)
  local p=cylinder(m,"Dark water",2.8,.1,Vector3.new(0,2.54,0),"Water",Enum.Material.Glass,false)
  for _,side in {-1,1}do block(m,"Upright",.6,7,.6,side*3.6,3.5,0,"Wood",Enum.Material.Wood,true)end
  beam(m,"Winding beam",Vector3.new(-4,6,0),Vector3.new(4,6,0),.7,"Wood",false)
  block(m,"Bucket",1.1,1.4,1.1,.5,4,0,"Wood",Enum.Material.WoodPlanks,false)
 elseif id=="Camp"then
  for _,side in {-1,1}do
   local p=wedge(m,"Tent canvas",Vector3.new(9,6,8),CFrame.new(side*7,3,side*5)*CFrame.Angles(0,side==1 and math.pi or 0,0),"Sand",Enum.Material.Fabric,true)
   beam(m,"Tent pole",Vector3.new(side*7,0,side*5),Vector3.new(side*7,6,side*5),.4,"Wood",false)
  end
  for i=1,8 do local a=i*math.pi/4;block(m,"Cold fire stone",1,.6,1,math.cos(a)*2,.3,math.sin(a)*2,"Stone",stone,false)end
 elseif id=="Cart"then
  block(m,"Cart bed",10,.7,6,0,2,0,"Wood",Enum.Material.WoodPlanks,false,CFrame.Angles(0,0,.05))
  for _,side in {-1,1}do local p=cylinder(m,"Wheel",2.1,.5,Vector3.new(-1,2,side*3.5),"Wood",Enum.Material.Wood,false);p.CFrame=CFrame.new(-1,2,side*3.5)*CFrame.Angles(0,math.pi/2,0)end
  beam(m,"Cart shaft",Vector3.new(4,2,-2),Vector3.new(8,1,-2),.4,"Wood",false)
 elseif id=="Crates"then
  for i=1,4 do local x=(i%2)*4-2;local z=math.floor((i-1)/2)*4-2;block(m,"Crate",3.2,3.2,3.2,x,1.6,z,"Wood",Enum.Material.WoodPlanks,false);block(m,"Metal binding",3.3,.25,3.3,x,2.2,z,"Stone",Enum.Material.Metal,false)end
 elseif id=="Bonfire"then
  for i=1,8 do local a=i*math.pi/4;block(m,"Fire ring stone",1,.8,1,math.cos(a)*3,.4,math.sin(a)*3,"Stone",stone,false)end
  for i=1,3 do beam(m,"Firewood",Vector3.new(-2,.7,(i-2)),Vector3.new(2,.7,-(i-2)),.7,"Wood",false)end
  local p=block(m,"Ember glow",1.3,.25,1.3,0,.9,0,nil,Enum.Material.Neon,false);p.Color=Color3.fromRGB(208,122,54);p:SetAttribute("RTS_EditorTint",nil)
  local light=Instance.new("PointLight");light.Color=p.Color;light.Brightness=.7;light.Range=10;light.Parent=p
 elseif id=="Castle"then
  block(m,"Courtyard",30,1,28,0,.5,0,"Stone",Enum.Material.Cobblestone,false)
  block(m,"Keep",14,17,12,0,9,3,"Stone",Enum.Material.Cobblestone,false)
  for _,x in {-11,11}do for _,z in {-10,10}do block(m,"Corner tower",7,21,7,x,11,z,"Stone",Enum.Material.Cobblestone,false)
   for j=-1,1 do block(m,"Merlon",1.5,2,1.5,x+j*2.4,22,z-2.8,"Stone",Enum.Material.Cobblestone,false)end
  end end
 elseif id=="FarmPlot"or id=="CentralFarm"then
  require(game.ReplicatedStorage.RTS.RTSFarmArt69).build(m,CFrame.identity,options.FarmStyle69,options.Variant)
  local pad=block(m,"PlotBorder",14,.08,14,0,.04,0,nil,Enum.Material.Ground,false);pad.Color=Color3.fromRGB(116,88,55);pad:SetAttribute("RTS_EditorTint",nil)
  m:ScaleTo(require(game.ReplicatedStorage.RTS.RTSFarmPlots68).markerSize(options.FarmPlotSize).X/14)
 elseif id=="Fishing"then
  local water=cylinder(m,"Fishing water",4,.08,Vector3.new(0,.1,0),"Water",Enum.Material.Glass,false);water.Transparency=.35
  local fish=require(game.ReplicatedStorage.RTS.RTSFishingView107);local shoal=fish.make(m);fish.pose(shoal,CFrame.new(0,.15,0),Vector3.new(8,.1,8),0,0)
 elseif id=="Spawn"or id=="Landing"then
  local p=cylinder(m,"Marker",4,.35,Vector3.new(0,.2,0),id=="Spawn"and"Accent"or"Water",Enum.Material.Neon,false)
  block(m,"Marker pennant",.35,5,.35,0,2.5,0,"Wood",Enum.Material.Wood,false)
 else
  local p=block(m,def.Name,def.Width,.8,def.Depth,0,.4,0,id=="Water"and"Water"or id=="Road"and"Road"or"Grass",id=="Water"and Enum.Material.Glass or b.Material,false)
  local style=Catalog.SurfaceStyles and Catalog.SurfaceStyles[id]
  if style then p.Color=style.Color;p.Material=style.Material;p:SetAttribute("RTS_EditorTint",nil)end
  if id=="Water"or(style and style.Liquid and not style.Lava)then p.Transparency=.25 end
 end
 A.tint(m,biome);m.WorldPivot=CFrame.identity;m:SetAttribute("RTS_MapBuilderObject",true);m:SetAttribute("RTS_EditorAsset57",id)
 local kind="Scenery";if id=="Bridge"then kind="Bridge"elseif id=="Cave"then kind="Cave"elseif id=="Mountain"or id=="Ridge"or id=="Plateau"then kind="Mountain"end
 m:SetAttribute("RTS_MapObjectType",kind)
 if id~="FarmPlot"and id~="CentralFarm"and options.Scale and options.Scale~=1 then m:ScaleTo(math.clamp(options.Scale,.65,1.75))end
 return require(script.Parent.RTSMapPlacement63).normalize(m,id)
end
return A
