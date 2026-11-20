-- Authored 10.2.30 expansion. Offline Studio builder only; the runtime loads saved templates.
-- Existing RTSMapBuilder_Source and all original templates are deliberately left in place.
local Pack={}
local SS=game:GetService("ServerStorage")
local RTS=game.ReplicatedStorage.RTS
local Materials=require(RTS.RTSMaterials)
local Art=require(RTS.RTSArtStyle)
local C=Color3.fromRGB
Pack.Styles=require(RTS.RTSMapThemes).Styles
Pack.Definitions={
{Name="StonewakeFord",Mode="1v1",Style="Riverstone",River=36,Bridges={{-154,18},{0,38},{154,18}},Landmark="stepping",Pattern="stone",Aspect=[=[A broad stone ford supports the main army while two slim flank bridges reward raids.]=],Theme=[=[The Broken Ford]=],Rotation=0,Economy="standard",Lanes={}},
{Name="Cinderwatch",Mode="1v1",Style="Ash",River=44,Bridges={{-168,26},{-28,18},{148,30}},Landmark="beacon",Pattern="ash",Aspect=[=[Black basalt spurs split the approaches; choose a sheltered flank or the narrow beacon crossing.]=],Theme=[=[The Burnt Watch]=],Rotation=90,Economy="standard",Lanes={}},
{Name="HarvestVale",Mode="1v1",Style="Harvest",River=0,Bridges={},Landmark="granary",Pattern="harvest",Aspect=[=[An open land battle with exposed forward fields. Cavalry can raid around the central granary ruins.]=],Theme=[=[The Golden Commons]=],Rotation=0,Economy="forward",Lanes={-108,0,108}},
{Name="KingsRoad",Mode="1v1",Style="Meadow",River=0,Bridges={},Landmark="tollhouse",Pattern="road",Aspect=[=[A wide paved main road passes a ruined tollhouse; outer tracks let armies flank a defended centre.]=],Theme=[=[The Old Toll Road]=],Rotation=90,Economy="standard",Lanes={-160,0,160}},
{Name="Mistfen",Mode="1v1",Style="Marsh",River=52,Bridges={{-186,18},{-62,22},{62,22},{186,18}},Landmark="fen",Pattern="marsh",Aspect=[=[Four reed-lined crossings spread the front. Low ruins create separate rally pockets on both banks.]=],Theme=[=[The Reedwater March]=],Rotation=0,Economy="standard",Lanes={}},
{Name="RedstoneCanyon",Mode="1v1",Style="Redstone",River=40,Bridges={{-112,24},{112,24}},Landmark="quarry",Pattern="canyon",Aspect=[=[Two canyon passes face one another across the river. Sandstone walls shelter assembly areas between the passes.]=],Theme=[=[The Red Quarry]=],Rotation=90,Economy="standard",Lanes={}},
{Name="Silverlake",Mode="1v1",Style="Lake",River=80,Bridges={{-168,22},{0,30},{168,22}},Landmark="harbor",Pattern="lake",Aspect=[=[Long bridges cross a broad lake outlet. Committing siege to the middle leaves distant shoreline routes exposed.]=],Theme=[=[The Silver Shore]=],Rotation=0,Economy="standard",Lanes={}},
{Name="BriarHollow",Mode="1v1",Style="Briar",River=0,Bridges={},Landmark="ridge",Pattern="briar",Aspect=[=[A wooded central ridge blocks the direct route. Two looping trails meet behind the hill for flanks and retreats.]=],Theme=[=[The Thorn Crown]=],Rotation=90,Economy="standard",Lanes={-112,112}},
{Name="FourBanners",Mode="2v2",Style="Meadow",River=0,Bridges={},Landmark="banners",Pattern="four",Aspect=[=[An open four-corner battlefield with a ruined central watch. Allies can reinforce through the rear lane or race across the commons.]=],Theme=[=[The Banner Commons]=],Rotation=0,Economy="standard",Lanes={-144,144}},
{Name="MasonryReach",Mode="2v2",Style="Riverstone",River=44,Bridges={{-148,42},{0,18},{148,42}},Landmark="quarry",Pattern="masonry",Aspect=[=[Broad outer causeways carry team armies; the narrow middle crossing threatens reinforcements and siege lines.]=],Theme=[=[The Mason's March]=],Rotation=0,Economy="standard",Lanes={}},
{Name="SaltwindCoast",Mode="2v2",Style="Coast",River=64,Bridges={{-178,24},{-16,34},{164,20}},Landmark="wreck",Pattern="coast",Aspect=[=[A sheltered harbour lane and an exposed shingle lane offer different approaches. Wrecks and rocks leave room for raids.]=],Theme=[=[The Saltwind Shore]=],Rotation=90,Economy="standard",Lanes={}},
{Name="OakheartBasin",Mode="2v2",Style="Forest",River=0,Bridges={},Landmark="basin",Pattern="oak",Aspect=[=[A central wooded rise creates a ring of open meadow. Split around it or combine armies before the enemy team can reinforce.]=],Theme=[=[The Oak Ring]=],Rotation=0,Economy="standard",Lanes={-122,122}},
{Name="Wheatmere",Mode="2v2",Style="Harvest",River=40,Bridges={{-192,24},{-64,24},{64,24},{192,24}},Landmark="market",Pattern="wheat",Aspect=[=[Four evenly spaced crossings link exposed grain fields. The strongest economy requires holding ground beyond the safe starting farms.]=],Theme=[=[The Grain March]=],Rotation=90,Economy="forward",Lanes={}},
{Name="AshenDivide",Mode="2v2",Style="Ash",River=48,Bridges={{-176,30},{-20,20},{152,34}},Landmark="beacon",Pattern="divide",Aspect=[=[Staggered crossings and long ash ridges separate the team fronts. A central cut-through connects the two battles.]=],Theme=[=[The Grey Divide]=],Rotation=0,Economy="standard",Lanes={}},
{Name="Frostgate",Mode="2v2",Style="Snow",River=56,Bridges={{-172,20},{0,44},{172,20}},Landmark="snowgate",Pattern="snow",Aspect=[=[A broad frozen-stone causeway supports a team push, while two narrow pine passes let smaller armies circle behind it.]=],Theme=[=[The Winter Gates]=],Rotation=90,Economy="standard",Lanes={}},
{Name="CopperGorge",Mode="2v2",Style="Redstone",River=36,Bridges={{-192,34},{-64,18},{64,18},{192,34}},Landmark="mine",Pattern="copper",Aspect=[=[Four crossings alternate broad flanks with tight inner lanes. Copper terraces divide army staging and protect counterattacks.]=],Theme=[=[The Copper Terraces]=],Rotation=0,Economy="standard",Lanes={}},
{Name="AbbeyFields",Mode="2v2",Style="Briar",River=0,Bridges={},Landmark="abbey",Pattern="abbey",Aspect=[=[A ruined abbey has four open gates and a central courtyard. Control it for staging or bypass its walls through the outer fields.]=],Theme=[=[The Open Abbey]=],Rotation=90,Economy="standard",Lanes={-176,0,176}}
}
local function folder(parent,name)local f=Instance.new("Folder");f.Name=name;f.Parent=parent;return f end
local function part(parent,name,size,cf,material,color,collide)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Material=material;p.Color=color;p.Anchored=true
 p.CanCollide=collide==true;p.CanTouch=false;p.CanQuery=collide==true;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 Materials.apply(p,"Map");p.Parent=parent;return p
end
local function tag(o,kind)o:SetAttribute("RTS_MapBuilderObject",true);o:SetAttribute("RTS_MapObjectType",kind)end
local function point(x,z,y)return Vector3.new(x,y or .09,z)end
local function line(parent,a,b,width,material,color)
 local d=b-a;if d.Magnitude<.1 then return end
 local p=part(parent,"Road",Vector3.new(width,.12,d.Magnitude),CFrame.lookAt((a+b)/2,b),material,color,false);tag(p,"Road");return p
end
local function segDistance(x,z,a,b)
 local dx,dz=b.X-a.X,b.Z-a.Z;local t=math.clamp(((x-a.X)*dx+(z-a.Z)*dz)/math.max(.001,dx*dx+dz*dz),0,1)
 return Vector2.new(x-a.X-t*dx,z-a.Z-t*dz).Magnitude
end
function Pack.buildOne(name)
 local d for _,v in Pack.Definitions do if v.Name==name then d=v;break end end;assert(d,"Unknown map")
 assert(not SS.RTSMaps:FindFirstChild(name),"Map already exists; never overwrite a saved template")
 local palette=Pack.Styles[d.Style];local m=Instance.new("Model");m.Name=d.Name
 local ground=part(m,"Ground",Vector3.new(560,4,560),CFrame.new(0,-2,0),palette.Surface and Enum.Material[palette.Surface]or Enum.Material.Grass,palette.Grass,true)
 m.PrimaryPart=ground
 local static=folder(m,"Static");local farms=folder(m,"FarmSpots");local markers=folder(m,"Markers")
 m:SetAttribute("RTS_MapName",name);m:SetAttribute("RTS_GameMode",d.Mode);m:SetAttribute("RTS_MapSize","Large");m:SetAttribute("RTS_PlayableSizeStuds",560)
 m:SetAttribute("RTS_MapFormatVersion","10.2.30");m:SetAttribute("RTS_MapPack","Marches30");m:SetAttribute("RTS_Description",d.Aspect);m:SetAttribute("RTS_TacticalIdentity",d.Aspect)
 m:SetAttribute("RTS_Theme",d.Theme);m:SetAttribute("RTS_ArtMapName",name);m:SetAttribute("RTS_ReferenceArt",18);m:SetAttribute("RTS_MaterialVersion",27)
 m:SetAttribute("RTS_LaunchReady",false);m:SetAttribute("RTS_AuditErrorCount",1);m:SetAttribute("RTS_LayoutOrientation",d.Rotation);m:SetAttribute("RTS_LandBattle",d.River==0)
 m.Parent=SS.RTSMaps -- small shell first; sections below are built off-tree, then inserted separately.
 local base=SS.RTSMaps.AmberCrossing;local castleBase=base.Static:FindFirstChild("Castle_P1")
 local farmBase=base.FarmSpots:GetChildren()[1];local spawnBase=base.Markers:GetChildren()[1]
 local starts,plots,routes={},{},{}
 local zs=d.Mode=="2v2"and{-136,136}or{0};local slot=0
 for _,side in {-1,1}do for _,z in zs do
  slot+=1;local team=side==-1 and 1 or 2
  local castle=castleBase:Clone();castle.Name="Castle_P"..slot;castle:SetAttribute("RTS_PlayerSlot",slot);castle:SetAttribute("RTS_TeamId",team)
  castle:PivotTo(CFrame.new(side*195,.6,z)*CFrame.Angles(0,side*math.pi/2,0));castle.Parent=static
  local start=point(side*161,z,.22);starts[#starts+1]={Side=side,Z=z,Slot=slot,Castle=point(side*195,z,.6),Spawn=start}
  local spawn=spawnBase:Clone();spawn.Name="PlayerSpawn_P"..slot;spawn.CFrame=CFrame.new(start);spawn:SetAttribute("RTS_PlayerSlot",slot);spawn:SetAttribute("RTS_TeamId",team);spawn.Parent=markers
  local offsets={{-48,-38},{-48,38},{30,-62},{30,62}}
  if d.Economy=="forward"then offsets[5]={-113,-50};offsets[6]={-113,50}
  else offsets[5]={-98,-54};offsets[6]={-98,54}end
  for i,o in offsets do local pos=point(side*(195+o[1]),z+o[2],.18)
   local f=farmBase:Clone();f.Name="FarmPlot_P"..slot.."_"..i;f.CFrame=CFrame.new(pos);f:SetAttribute("RTS_RecommendedPlayerSlot",slot);f:SetAttribute("Occupied",false);f.Color=palette.Bank:Lerp(C(126,106,69),.65);f.Parent=farms
   plots[#plots+1]=pos;routes[#routes+1]={start,point(pos.X,pos.Z),6}
  end
 end end
 local roads=Instance.new("Folder");roads.Name="AuthoredRoadNetwork"
 local function route(a,b,w)
  routes[#routes+1]={a,b,(w or 12)/2};line(roads,a,b,w or 12,d.Pattern=="road"and Enum.Material.Cobblestone or Enum.Material.Ground,palette.Bank)
 end
 local function waterBridge(z,width,index)
  local model=Instance.new("Model");model.Name="Crossing_"..index;tag(model,"Bridge")
  local length=d.River+32;local stone=d.Landmark=="stepping"or d.Pattern=="masonry"or d.Pattern=="snow"
  local material=stone and Enum.Material.Limestone or Enum.Material.WoodPlanks
  local tint=stone and palette.Rock or C(221,196,155)
  local deck=part(model,"BridgeDeck",Vector3.new(length,1,width),CFrame.new(0,.5,z),material,tint,true)
  deck:SetAttribute("RTS_BridgeWalkable",true);tag(deck,"Bridge");model.PrimaryPart=deck
  for i=1,math.floor(length/8)do
   part(model,stone and"StoneCourse"or"DeckPlank",Vector3.new(7.5,.14,width-.8),CFrame.new(-length/2+i*8-4,1.05,z),material,tint:Lerp(C(255,255,255),i%3*.025),false)
  end
  for _,x in {-length/2+3,length/2-3}do for _,sign in {-1,1}do
   part(model,"CrossingPost",Vector3.new(1.3,4,1.3),CFrame.new(x,2,z+sign*(width/2+.6)),stone and Enum.Material.Limestone or Enum.Material.WoodPlanks,tint,false)
  end end
  for _,sign in {-1,1}do part(model,"CrossingRail",Vector3.new(length-6,.55,.55),CFrame.new(0,3.2,z+sign*(width/2+.6)),material,tint,false)end
  model.Parent=static
 end
 if d.River>0 then
  local river=part(static,"River",Vector3.new(d.River,.35,560),CFrame.new(0,.05,0),Enum.Material.Glass,C(43,105,168),false);tag(river,"Water");river:SetAttribute("RTS_BlocksGroundUnits",true);Art.water(river)
  local banks=Instance.new("Folder");banks.Name="RiverBanks"
  for _,s in {-1,1}do part(banks,"WornRiverbank",Vector3.new(10,.12,560),CFrame.new(s*(d.River/2+5),.04,0),Enum.Material.Sand,palette.Bank,false)end;banks.Parent=static
  for i,b in d.Bridges do waterBridge(b[1],b[2],i)end
  for _,start in starts do
   for _,b in d.Bridges do
    local shore=point(start.Side*(d.River/2+21),b[1]);local via
    if d.Pattern=="canyon"or d.Pattern=="divide"or d.Pattern=="masonry"then via=point(start.Side*140,b[1])
    else via=point(start.Side*106,start.Z)end
    route(point(start.Spawn.X,start.Z),via,12);route(via,shore,12)
   end
  end
 else
  for _,z in d.Lanes do
   local a,b=point(-161,z),point(161,z);route(a,b,d.Pattern=="road"and 20 or 14)
   for _,start in starts do route(point(start.Spawn.X,start.Z),point(start.Side*161,z),12)end
  end
 end
 if d.Mode=="2v2"then for _,s in {-1,1}do route(point(s*248,-218),point(s*248,218),10);for _,z in zs do route(point(s*161,z),point(s*248,z),10)end end end
 roads.Parent=static;task.wait()
 local function safe(x,z,r)
  if math.abs(x)+r>263 or math.abs(z)+r>263 then return false end
  if d.River>0 and math.abs(x)<d.River/2+r+2 then return false end
  for _,s in starts do if (Vector2.new(x-s.Castle.X,z-s.Castle.Z)).Magnitude<35+r then return false end end
  for _,p in plots do if Vector2.new(x-p.X,z-p.Z).Magnitude<14+r then return false end end
  for _,rte in routes do if segDistance(x,z,rte[1],rte[2])<r+rte[3]+3 then return false end end
  return true
 end
 local function safeBox(x,z,sx,sz)
  local hx,hz=sx/2,sz/2
  if math.abs(x)+hx>262 or math.abs(z)+hz>262 then return false end
  if d.River>0 and math.abs(x)-hx<d.River/2+2 then return false end
  local function close(p,r)
   local dx=math.max(0,math.abs(p.X-x)-hx);local dz=math.max(0,math.abs(p.Z-z)-hz)
   return dx*dx+dz*dz<r*r
  end
  for _,s in starts do if close(s.Castle,29)then return false end end
  for _,p in plots do if close(p,14)then return false end end
  for _,v in routes do
   local pad=v[3]+3;local a,b=v[1],v[2];local low,high=0,1
   local hit=true
   for _,axis in {{"X",x,hx+pad},{"Z",z,hz+pad}}do
    local delta=b[axis[1]]-a[axis[1]];local pos=a[axis[1]]-axis[2]
    if math.abs(delta)<.001 then if math.abs(pos)>axis[3]then hit=false;break end
    else local t1=(-axis[3]-pos)/delta;local t2=(axis[3]-pos)/delta;if t1>t2 then t1,t2=t2,t1 end
     low=math.max(low,t1);high=math.min(high,t2);if low>high then hit=false;break end
    end
   end
   if hit then return false end
  end
  return true
 end
  local function rock(parent,x,z,sx,sz,h,yaw,force)
  if not force and not safeBox(x,z,sx,sz)then local found=false;for _,dz in {0,-24,24,-48,48,-72,72}do for _,dx in {0,-16,16,-32,32}do if safeBox(x+dx*math.sign(x),z+dz,sx,sz)then x,z=x+dx*math.sign(x),z+dz;found=true;break end end;if found then break end end;if not found then return end end
  local p=part(parent,"BorderRock",Vector3.new(sx,h,sz),CFrame.new(x,h/2-1,z)*CFrame.Angles(0,math.rad(yaw or 0),0),Enum.Material.Slate,palette.Rock,true)
  tag(p,"Mountain");p:SetAttribute("RTS_BlocksGroundUnits",true)
  for i=1,2 do part(parent,"SlateLedge",Vector3.new(sx*(1.06-i*.1),2,sz*(1.06-i*.1)),p.CFrame*CFrame.new(0,h*(i*.2-.45),0),Enum.Material.Slate,palette.Rock:Lerp(C(255,255,255),.04*i),false)end
 end
 local function tree(parent,x,z,scale,pine)
  scale=scale or 1;if not safe(x,z,4*scale)then return end
  local model=Instance.new("Model");model.Name=pine and"Pine"or"Oak";tag(model,"Tree");model:SetAttribute("RTS_BlocksGroundUnits",true)
  part(model,"Trunk",Vector3.new(1.8,10,1.8)*scale,CFrame.new(x,5*scale,z),Enum.Material.WoodPlanks,C(150,127,98),true)
  for tier=1,3 do local w=(10-tier*1.7)*scale
   part(model,"Canopy",Vector3.new(w,4.5*scale,w),CFrame.new(x,(8+tier*2.5)*scale,z),Enum.Material.SmoothPlastic,palette.Leaves:Lerp(C(137,159,98),tier*.035),false)
  end
  if d.Style=="Snow"then part(model,"SnowCap",Vector3.new(4.5,1.2,4.5)*scale,CFrame.new(x,17*scale,z),Enum.Material.Snow,C(239,246,246),false)end
  model.Parent=parent
 end
 local function ruin(parent,x,z,size,rotation)
  local g=Instance.new("Model");g.Name="RuinArcade";tag(g,"Ruin")
  local cf=CFrame.new(x,0,z)*CFrame.Angles(0,math.rad(rotation or 0),0)
  for _,s in {-1,1}do
   local p=part(g,"MasonryPier",Vector3.new(3,11,4),cf*CFrame.new(s*(size/2),5.5,0),Enum.Material.Limestone,palette.Rock,true);p:SetAttribute("RTS_BlocksGroundUnits",true)
   part(g,"BrokenCapital",Vector3.new(4.5,1.3,5.5),cf*CFrame.new(s*(size/2),11,0),Enum.Material.Limestone,palette.Rock,false)
  end
  part(g,"ArchLintel",Vector3.new(size+4,2.2,4),cf*CFrame.new(0,11.5,0),Enum.Material.Limestone,palette.Rock,false)
  g.Parent=parent
 end
 local identity=Instance.new("Folder");identity.Name="RegionalLandmarks"
 if d.River==0 then
  if d.Landmark=="ridge"or d.Landmark=="basin"then rock(identity,0,0,d.Landmark=="ridge"and 42 or 76,84,26,0,true)
   for _,s in {-1,1}do for _,z in {-32,0,32}do tree(identity,s*10,z,.9,true)end end
  elseif d.Landmark=="abbey"then
   -- Four broad open gates; the courtyard contains no centre obstruction.
   for _,x in {-48,48}do for _,z in {-32,32}do part(identity,"AbbeyWall",Vector3.new(4,12,34),CFrame.new(x,6,z),Enum.Material.Limestone,palette.Rock,true)end;ruin(identity,x,0,30,90)end
   for _,z in {-50,50}do for _,x in {-33,33}do part(identity,"AbbeyWall",Vector3.new(30,10,4),CFrame.new(x,5,z),Enum.Material.Limestone,palette.Rock,true)end;ruin(identity,0,z,32,0)end
   for _,x in {-28,28}do for _,z in {-28,28}do part(identity,"CloisterFoundation",Vector3.new(10,.18,10),CFrame.new(x,.1,z),Enum.Material.Cobblestone,palette.Rock,false)end end
  elseif d.Landmark=="banners"then
   rock(identity,0,0,42,54,13,0,true)
   for _,x in {-30,30}do for _,z in {-35,35}do part(identity,"StandardPole",Vector3.new(.7,15,.7),CFrame.new(x,7.5,z),Enum.Material.WoodPlanks,C(158,133,94),false);part(identity,"OldBanner",Vector3.new(5,4,.2),CFrame.new(x+2,12,z),Enum.Material.Fabric,C(195,164,102),false)end end
  else
   ruin(identity,0,-32,30,0);ruin(identity,0,32,30,0)
   for _,z in {-42,42}do part(identity,d.Landmark=="granary"and"GranaryFloor"or"TollhouseFloor",Vector3.new(38,.2,20),CFrame.new(0,.12,z),Enum.Material.Cobblestone,palette.Rock,false)end
  end
 else
  -- The battlefield identity sits between crossings, never on a bridge throat.
  for _,side in {-1,1}do
   if d.Landmark=="quarry"then
    for _,z in {-44,44}do rock(identity,side*90,z,24,36,15,0,false)end
   elseif d.Landmark=="beacon"then
    for _,z in {-104,92}do if safe(side*100,z,12)then
     rock(identity,side*100,z,18,20,18,0,true);part(identity,"ColdBeacon",Vector3.new(5,2,5),CFrame.new(side*100,18,z),Enum.Material.Metal,C(93,101,104),false)
    end end
   elseif d.Landmark=="harbor"or d.Landmark=="wreck"then
    local z=d.Landmark=="wreck"and-234 or 232
    local hull=part(identity,"CarvelHull",Vector3.new(12,3,27),CFrame.new(side*(d.River/2+20),1.5,z)*CFrame.Angles(0,side*.35,0),Enum.Material.WoodPlanks,C(170,143,107),false)
    for _,sx in {-1,1}do part(identity,"HullGunwale",Vector3.new(.6,2.5,27),hull.CFrame*CFrame.new(sx*5.8,2,0),Enum.Material.WoodPlanks,C(134,111,86),false)end
    part(identity,"BrokenMast",Vector3.new(1,15,1),hull.CFrame*CFrame.new(0,8,0)*CFrame.Angles(.18,0,.25),Enum.Material.WoodPlanks,C(158,130,94),false)
    line(identity,point(side*(d.River/2+10),z),point(side*(d.River/2+44),z),8,Enum.Material.WoodPlanks,C(206,179,135))
   elseif d.Landmark=="market"then
    for _,z in {-128,128}do if safe(side*92,z,12)then ruin(identity,side*92,z,20,90)end end
   elseif d.Landmark=="snowgate"then
    for _,z in {-100,100}do if safe(side*98,z,18)then ruin(identity,side*98,z,26,90)end end
   else
    for _,z in {-130,130}do if safe(side*80,z,13)then ruin(identity,side*80,z,20,90)end end
   end
  end
 end
-- Distinct landmarks use passage piers outside reserved crossing throats.
 if d.Landmark=="snowgate"or d.Pattern=="masonry"or d.Landmark=="stepping"then
  for _,side in {-1,1}do for _,b in d.Bridges do
   ruin(identity,side*(d.River/2+42),b[1],b[2]+12,90)
  end end
 elseif d.Landmark=="market"then
  for _,side in {-1,1}do
   local cx=side*195
   part(identity,"MarketDais",Vector3.new(30,.2,18),CFrame.new(cx,.12,0),Enum.Material.Cobblestone,palette.Rock,false)
   for _,xx in {-11,11}do for _,zz in {-6,6}do part(identity,"CanopyPost",Vector3.new(.7,7,.7),CFrame.new(cx+xx,3.5,zz),Enum.Material.WoodPlanks,C(164,137,99),false)end end
   part(identity,"MarketAwning",Vector3.new(26,.5,15),CFrame.new(cx,7.2,0),Enum.Material.Fabric,C(219,184,112),false)
   for _,xx in {-7,7}do part(identity,"GrainCrate",Vector3.new(4,3,4),CFrame.new(cx+xx,1.6,0),Enum.Material.WoodPlanks,C(190,160,116),false)end
  end
 elseif d.Landmark=="fen"then
  for _,side in {-1,1}do
   for _,z in {-124,124}do
    part(identity,"SunkenFoundation",Vector3.new(20,.2,18),CFrame.new(side*60,.1,z),Enum.Material.Cobblestone,palette.Rock,false)
    for _,off in {-7,7}do if safeBox(side*60,z+off,3,3)then part(identity,"BrokenPier",Vector3.new(3,3,3),CFrame.new(side*60,1.5,z+off),Enum.Material.Limestone,palette.Rock,true)end end
   end
  end
 end
  identity.Parent=static;task.wait()
 local shapes={
  stone={{88,-62,24,22,12},{88,62,24,22,12}},
  ash={{112,-212,28,38,24},{92,80,26,32,22}},
  canyon={{104,0,26,68,24}},
  lake={{98,-224,30,24,14},{104,92,25,32,13}},
  masonry={{90,-70,20,30,17},{90,70,20,30,17}},
  divide={{114,-100,24,48,24},{114,82,24,40,21}},
  copper={{95,-126,30,24,18},{95,126,30,24,18}},
  coast={{112,96,28,36,16},{116,-94,24,28,12}},
  snow={{106,-100,26,24,14},{106,100,26,24,14}},
  briar={{70,-218,26,20,13},{70,218,26,20,13}},
  oak={{90,-210,28,24,14},{90,210,28,24,14}},
  four={{98,0,26,34,13}},
  abbey={{108,-230,26,22,13},{108,230,26,22,13}},
 }
 local landforms=Instance.new("Folder");landforms.Name="AuthoredLandforms"
 for _,p in shapes[d.Pattern]or{}do for _,side in {-1,1}do rock(landforms,side*p[1],p[2],p[3],p[4],p[5],0,false)end end
 landforms.Parent=static
 local groves=Instance.new("Folder");groves.Name="GrovesAndShelterbelts"
 local dense=d.Style=="Forest"or d.Style=="Briar";local pine=d.Style=="Snow"or d.Style=="Forest"
 local centers=dense and{{78,-206},{78,206},{128,-70},{128,70},{222,-230},{222,230}}or{{74,-228},{74,228},{218,-225},{218,225}}
 for _,p in centers do for _,side in {-1,1}do for i=1,4 do tree(groves,side*(p[1]+(i%2)*10-5),p[2]+math.floor((i-1)/2)*10-5,.78+(i%3)*.08,pine)end end end
 groves.Parent=static;task.wait()
 local dress=Instance.new("Folder");dress.Name="LocalCharacter"
 if d.Pattern=="marsh"or d.Pattern=="lake"then
  for _,side in {-1,1}do for z=-248,248,24 do local x=side*(d.River/2+3)
   local near=false;for _,b in d.Bridges do if math.abs(z-b[1])<b[2]/2+8 then near=true end end
   if not near then for i=1,3 do part(dress,"RiverReed",Vector3.new(.35,2+i*.7,.35),CFrame.new(x+side*i,.8+i*.35,z+i*1.7)*CFrame.Angles(0,0,side*.12),Enum.Material.SmoothPlastic,palette.Leaves,false)end end
  end end
 elseif d.Pattern=="harvest"or d.Pattern=="wheat"then
  for _,side in {-1,1}do for _,z in {-236,236}do
   part(dress,"StubbleField",Vector3.new(64,.1,32),CFrame.new(side*130,.06,z),Enum.Material.Ground,C(191,165,105),false)
   for row=1,5 do part(dress,"HarvestRow",Vector3.new(58,.5,.7),CFrame.new(side*130,.3,z-14+row*5),Enum.Material.Fabric,C(210,178,103),false)end
   for i=1,3 do local hay=part(dress,"HayBale",Vector3.new(3,3,4),CFrame.new(side*(100+i*5),1.5,z+10),Enum.Material.Fabric,C(211,178,105),false);hay.Shape=Enum.PartType.Cylinder end
  end end
 end
 dress.Parent=static
 local edge=Instance.new("Folder");edge.Name="CoastalCliffs"
 for side=1,4 do for i=1,10 do
  local along=-280+(i-.5)*56;local x,z=0,0
  if side==1 then x,z=along,-287 elseif side==2 then x,z=along,287 elseif side==3 then x,z=-287,along else x,z=287,along end
  local cf=CFrame.new(x,7+(i%3)*3,z)
  local size=side<=2 and Vector3.new(58,24,24)or Vector3.new(24,24,58)
  part(edge,"CliffOutcrop",size,cf,Enum.Material.Slate,palette.Rock,false)
  part(edge,"SlateLedge",Vector3.new(size.X*.86,6,size.Z*.86),cf*CFrame.new(0,14,0),Enum.Material.Slate,palette.Rock:Lerp(C(255,255,255),.07),false)
 end end
 edge.Parent=static
 for side=1,4 do local size=side<=2 and Vector3.new(560,32,4)or Vector3.new(4,32,560)
  local p=part(m,"Border_"..side,size,CFrame.new(side==3 and-282 or side==4 and 282 or 0,12,side==1 and-282 or side==2 and 282 or 0),Enum.Material.Slate,palette.Rock,true);p.Transparency=1
 end
 if d.Rotation~=0 then m:PivotTo(CFrame.new(0,-2,0)*CFrame.Angles(0,math.rad(d.Rotation),0))end
 m:SetAttribute("RTS_FarmPlotCount",#plots);m:SetAttribute("RTS_RecommendedFarmPlots",#starts*4);m:SetAttribute("RTS_WaterCount",d.River>0 and 1 or 0);m:SetAttribute("RTS_BridgeCount",#d.Bridges)
 m:SetAttribute("RTS_AuditWarningCount",0);m:SetAttribute("RTS_V9Ready",true)
 local bounds={}for _,start in starts do local cf=CFrame.Angles(0,math.rad(d.Rotation),0);bounds[#bounds+1]={Slot=start.Slot,Start=tostring(cf:PointToWorldSpace(start.Spawn))}end
 return m,{Name=name,Mode=d.Mode,Descendants=#m:GetDescendants(),Farms=#plots,Bridges=#d.Bridges,Identity=d.Aspect,Starts=bounds}
end
return Pack
