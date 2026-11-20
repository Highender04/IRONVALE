-- Compact, point-symmetric tactical layouts. The original authoring tools stay intact.
local B={}
local Materials=require(game.ReplicatedStorage.RTS.RTSMaterials)
local Themes=require(game.ReplicatedStorage.RTS.RTSMapThemes)
local Art=require(game.ReplicatedStorage.RTS.RTSArtStyle)
local V=Vector3.new;local CF=CFrame.new
local profiles={
 AmberCrossing={Style="Meadow",Layout="ford",River=16,Description="Split timber crossings and a sheltered central field; low bank spurs let walls close a flank."},
 Frostford={Style="Snow",Layout="islands",River=20,Description="Three ice-cut channels around stone islands; exposed central fields reward infantry screens."},
 Thornwood={Style="Forest",Layout="forest",Description="Dense interior groves divide the advance into woodland lanes and a wider southern clearing."},
 HighlandPass={Style="Riverstone",Layout="tunnel",Description="A roofed central mountain pass and two outer saddles; short tunnel fighting competes with exposed high lookouts."},
 StonewakeFord={Style="Riverstone",Layout="stepping",River=16,Description="Offset stone fords, island field and detached rock shoulders; control the island or turn the outer crossing."},
 Cinderwatch={Style="Ash",Layout="caldera",Description="A broken caldera encloses two contested fields; broad breaches and raised shoulders offer different wall lines."},
 HarvestVale={Style="Harvest",Layout="commons",Description="Stone-bound farm commons and shallow earth banks; more central fields, but several openings to raid them."},
 KingsRoad={Style="Meadow",Layout="ruins",Description="A ruined toll fort blocks the royal road; flank the masonry or contest the fields beside its broken gates."},
 Mistfen={Style="Marsh",Layout="causeway",River=24,Description="A broad wetland and narrow central causeway between two outer bridges; watch the reed-lined approaches."},
 RedstoneCanyon={Style="Redstone",Layout="canyon",River=16,Description="Red quarry walls turn the approach twice; high shelves overlook the river and a low cave crosses beneath a shoulder."},
 Silverlake={Style="Lake",Layout="lake",River=28,Description="A broad central inlet with two wide shoreline crossings; recessed landings reserve future water access."},
 BriarHollow={Style="Briar",Layout="hollow",Description="An enclosed central hollow and twin side tunnels; build on the shoulders or keep the low raiding routes open."},
 GreenValleyDuel={Style="Meadow",Layout="orchard",Description="Orchard ridges divide two short approaches; a contested central orchard rewards early control."},
}
local teams={
 ["2v2"]={"RavenMarsh","SunscarReach","TwinRivers","CopperGorge","FourBanners","MasonryReach","SaltwindCoast","Wheatmere","AshenDivide","Frostgate","OakheartBasin","AbbeyFields"},
 ["3v3"]={"ThreeCrowns","WhitewaterLeague","OakheartLeague","CopperCrown","BannerHeath","AbbeyMarch","SaltwindBanners","HarvestLeague","EmberFront","ReedwaterFront","KingsFerry","BrokenMarch"},
}
local basis={"Mistfen","HarvestVale","Frostford","RedstoneCanyon","Thornwood","KingsRoad","Silverlake","GreenValleyDuel","Cinderwatch","AmberCrossing","BriarHollow","HighlandPass"}
for mode,names in teams do for i,name in names do
 local def=table.clone(profiles[basis[i]]);def.TeamVariant=i;profiles[name]=def
end end
profiles.SilverConfluence={Style="Lake",Layout="islands",River=24,TeamVariant=3,Description="A central river island joins three fronts; outer stone crossings keep a team from sealing the whole battlefield."}
local function tag(x,kind)x:SetAttribute("RTS_MapBuilderObject",true);x:SetAttribute("RTS_MapObjectType",kind)end
local function folder(parent,name)local x=Instance.new("Folder");x.Name=name;x.Parent=parent;return x end
local function part(parent,name,size,cf,mat,color,collide)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Anchored=true;p.Material=mat;p.Color=color
 p.CanCollide=collide==true;p.CanQuery=collide==true;p.CanTouch=false;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 Materials.apply(p,"Map");p.Parent=parent;return p
end
local function rock(parent,name,size,x,z,height,palette,angle)
 local m=Instance.new("Model");m.Name=name;tag(m,"Mountain")
 local origin=CF(x,0,z)*CFrame.Angles(0,angle or 0,0)
 local heights={height*.55,height*.30,height*.15};local widths={1,.88,.69};local at=0
 for i,h in heights do
  local tint=palette.Rock:Lerp(Color3.fromRGB(126,139,139),i*.045)
  local p=part(m,i==1 and"RockFootprint"or"LayeredSlateLedge",V(size.X*widths[i],h,size.Z*widths[i]),origin*CF(0,at+h/2,0),Enum.Material.Slate,tint,true)
  tag(p,"Mountain");p:SetAttribute("RTS_NoBuild",true);p:SetAttribute("RTS_BlocksGroundUnits",true)
  if i==1 then m.PrimaryPart=p end;at+=h
 end
 m.Parent=parent;return m.PrimaryPart
end
local function road(parent,a,b,palette,width)
 local delta=b-a;if delta.Magnitude<.1 then return end
 local p=part(parent,"WornPath",V(width or 5,.06,delta.Magnitude),CFrame.lookAt((a+b)/2,b),Enum.Material.Ground,palette.Bank,false);tag(p,"Road")
end
local function tree(parent,x,z,palette,index,pine)
 local m=Instance.new("Model");m.Name="InteriorWoodland";tag(m,"Tree")
 part(m,"TreeTrunk",V(.9,6.5,.9),CF(x,3.25,z),Enum.Material.Wood,Color3.fromRGB(116,89,63),true)
 for j=1,3 do
  local w=pine and 7.4-j*1.1 or(j==2 and 7.2 or 5.8)
  local p=part(m,"Canopy",V(w,pine and 3.0 or 3.5,w),CF(x,4.8+j*1.65,z),Enum.Material.LeafyGrass,palette.Leaves:Lerp(Color3.fromRGB(106,132,83),(index%4)*.025),false)
  if not pine then p.Shape=Enum.PartType.Ball end
 end
 for _,side in {-1,1}do
  part(m,"Branch",V(.3,2.7,.3),CF(x+side*.55,5.1,z)*CFrame.Angles(0,0,side*.5),Enum.Material.Wood,Color3.fromRGB(116,89,63),false)
 end
 m.Parent=parent
end
local function farm(parent,pos,slot,central,palette)
 local p=part(parent,"FarmPlot_"..(#parent:GetChildren()+1),V(12,.12,12),CF(pos),Enum.Material.Ground,palette.Bank,false)
 tag(p,"FarmPlot");p.CanQuery=true;p:SetAttribute("RTS_ObjectType","FarmSpot");p:SetAttribute("RTS_RecommendedPlayerSlot",slot)
 p:SetAttribute("RTS_CentralContested",central==true);p:SetAttribute("Occupied",false)
 for i=-1,1 do part(p,"HarvestMarker",V(.3,.6,1.5),CF(pos+V(i*.65,.35,0)),Enum.Material.Metal,Color3.fromRGB(214,174,76),false)end
 return p
end
local function shelf(parent,x,z,height,palette,cave)
 local m=Instance.new("Model");m.Name=cave and"CaveShoulder"or"HighGroundShelf"
 local width,depth=20,18
 if cave then
  for _,side in {-1,1}do rock(m,"CaveWall",V(width,1,2),x,z+side*8,height,palette)end
  local zone=part(m,"CaveClearance",V(width,math.max(6,height-1),14),CF(x,(height-1)/2,z),Enum.Material.SmoothPlastic,palette.Rock,false)
  zone.Transparency=1;zone.CanQuery=false;zone:SetAttribute("RTS_CaveZone",true);tag(zone,"CaveZone")
 else rock(m,"TerraceRock",V(width,1,depth),x,z,height-1,palette)end
 local deck=part(m,"BuildableTerrace",V(width,1,depth),CF(x,height-.5,z),Enum.Material.Grass,palette.Grass,true)
 deck:SetAttribute("RTS_WalkSurface",true);tag(deck,"Plateau")
 local ramp=Instance.new("WedgePart");ramp.Name="TerraceRamp";ramp.Size=V(depth,height,20)
 local sign=x<0 and -1 or 1
 ramp.CFrame=CF(x+sign*20,height/2,z)*CFrame.Angles(0,sign<0 and math.pi/2 or -math.pi/2,0)
 ramp.Anchored=true;ramp.Material=Enum.Material.Slate;ramp.Color=palette.Rock;ramp.CanTouch=false
 ramp:SetAttribute("RTS_WalkSurface",true);ramp:SetAttribute("RTS_NoBuild",true);tag(ramp,"Ramp");Materials.apply(ramp,"Map");ramp.Parent=m
 m.Parent=parent
end
local function bridge(parent,z,riverWidth,width,palette,timber,clearance)
 local m=Instance.new("Model");m.Name="TacticalCrossing";tag(m,"Bridge")
 local y=clearance or .65
 local p=part(m,"BridgeDeck",V(riverWidth+14,1.2,width),CF(0,y,z),timber and Enum.Material.WoodPlanks or Enum.Material.Cobblestone,palette.Rock,true)
 m.PrimaryPart=p;tag(p,"Bridge");p:SetAttribute("RTS_BridgeWalkable",true)
 -- Posts lie outside the supported deck footprint and never block its buildable centre.
 for _,side in {-1,1}do for _,x in {-(riverWidth+12)/2,(riverWidth+12)/2}do
  part(m,"CrossingPost",V(.8,2.1,.8),CF(x,y+1.5,z+side*(width/2+.6)),timber and Enum.Material.Wood or Enum.Material.Limestone,palette.Rock,false)
 end end
 m:SetAttribute("RTS_FutureBoatClearance",math.max(0,y-.6));m:SetAttribute("RTS_ReservedCrossing",true);m.Parent=parent
 return y+.6
end
local function profileFor(name,original)
 local key=name:gsub("^Solo_","")
 if profiles[key]then return profiles[key],key end
 local seed=0;for i=1,#key do seed=(seed*31+key:byte(i))%65521 end
 local keys={"Thornwood","KingsRoad","HighlandPass","HarvestVale","Cinderwatch","BriarHollow","AmberCrossing","Frostford","StonewakeFord","Mistfen","RedstoneCanyon","Silverlake"}
 local def=table.clone(profiles[keys[seed%#keys+1]])
 def.Style=Themes.MapStyles[key]or def.Style;def.TeamVariant=seed%12+1
 return def,key
end
function B.rebuild(original,mode,solo)
 local perTeam=mode=="3v3"and 3 or mode=="2v2"and 2 or 1
 local width=perTeam==3 and 336 or perTeam==2 and 272 or solo and 152 or 168
 local depth=perTeam==3 and 264 or perTeam==2 and 216 or solo and 124 or 136
 local profile,key=profileFor(original.Name,original)
 local palette=Themes.Styles[profile.Style]or Themes.Styles.Meadow
 local castleBase
 for _,c in original:GetDescendants()do if c:IsA("Model")and c:GetAttribute("RTS_MapObjectType")=="Castle"then castleBase=c;break end end
 assert(castleBase,"No Castle template in "..original.Name)
 local map=Instance.new("Model");map.Name=original.Name
 for k,v in original:GetAttributes()do map:SetAttribute(k,v)end
 local ground=part(map,"Ground",V(width,5,depth),CF(0,-2.5,0),palette.Surface and Enum.Material[palette.Surface]or Enum.Material.Grass,palette.Grass,true);map.PrimaryPart=ground
 local static=folder(map,"Static");local landscape=folder(static,"LivingLandscape34")
 local paths=folder(static,"TacticalRoads47");local groves=folder(landscape,"TacticalGroves47");local farms=folder(map,"FarmSpots");local markers=folder(map,"Markers")
 local starts={};local baseX=width/2-26;local spacing=perTeam==3 and 82 or 94
 for _,side in {-1,1}do for row=1,perTeam do
  local slot=(side==-1 and 0 or perTeam)+row;local z=(row-(perTeam+1)/2)*spacing
  local at=V(side*baseX,.6,z);local castle=castleBase:Clone();castle.Name="Castle_P"..slot
  castle:SetAttribute("RTS_PlayerSlot",slot);castle:SetAttribute("RTS_TeamId",side==-1 and 1 or 2)
  castle:PivotTo(CFrame.lookAt(at,V(-at.X,at.Y,at.Z)));castle.Parent=static
  local spawn=part(markers,"PlayerSpawn_P"..slot,V(4,.1,4),CF(side*(baseX-21),.1,z),Enum.Material.SmoothPlastic,palette.Grass,false)
  spawn.Transparency=1;tag(spawn,"PlayerSpawn");spawn:SetAttribute("RTS_PlayerSlot",slot);spawn:SetAttribute("RTS_TeamId",side==-1 and 1 or 2)
  starts[#starts+1]={At=at,Spawn=spawn.Position,Side=side,Z=z}
  for _,dz in {-24,24}do
   farm(farms,V(side*baseX,.08,z+dz),slot,false,palette)
   farm(farms,V(side*(baseX-22),.08,z+dz),slot,false,palette)
  end
 end end
 local riverWidth=profile.River or 0;local layout=profile.Layout
 local crossing=solo and 25 or perTeam==1 and 28 or perTeam==2 and(riverWidth>0 and 42 or 28)or 64
 local bridgeCount=0;local caveCount=0;local trees=0
 if riverWidth>0 then
  local river=part(static,"River",V(riverWidth,.32,depth),CF(0,-.03,0),Enum.Material.Glass,Color3.fromRGB(63,119,151),false)
  tag(river,"Water");river:SetAttribute("RTS_BlocksGroundUnits",true);Art.water(river)
  for _,z in {-crossing,crossing}do
   local top=bridge(static,z,riverWidth,layout=="causeway"and 18 or layout=="lake"and 26 or 22,palette,layout=="ford",.65)
   farm(farms,V(0,top+.08,z),0,true,palette);bridgeCount+=1
  end
  if layout=="islands"or layout=="stepping"or layout=="causeway"then
   local top=bridge(static,0,riverWidth,layout=="stepping"and 14 or 18,palette,false,.65);bridgeCount+=1
   farm(farms,V(0,top+.08,0),0,true,palette)
  end
  -- Paired banks obstruct a direct Castle lane even on three-crossing maps.
  for _,side in {-1,1}do
   local bankX=side*(riverWidth/2+9)
   local bankZ=(layout=="islands"or layout=="stepping"or layout=="causeway")and side*7 or 0
   rock(landscape,"BankShoulder",V(8,1,layout=="lake"and 20 or 18),bankX,bankZ,7,palette)
  end
 else
  if layout=="tunnel"then
   -- Tunnel side walls run across the direct route; roof stays above all ground units.
   for _,side in {-1,1}do rock(landscape,"MountainTunnelWall",V(28,1,5),0,side*12,14,palette)end
   local roof=part(landscape,"TunnelRoof",V(28,2,29),CF(0,13,0),Enum.Material.Slate,palette.Rock,true);tag(roof,"Mountain");roof:SetAttribute("RTS_NoBuild",true)
   local zone=part(landscape,"MountainCaveZone",V(28,11,19),CF(0,5.5,0),Enum.Material.SmoothPlastic,palette.Rock,false)
   zone.Transparency=1;zone:SetAttribute("RTS_CaveZone",true);tag(zone,"CaveZone");caveCount+=1
   -- A pillar makes the short tunnel a dog-leg, not a straight Castle rush lane.
   rock(landscape,"TunnelPillar",V(5,1,5),0,0,11,palette)
  elseif layout=="caldera"or layout=="hollow"then
   for _,side in {-1,1}do
    rock(landscape,"HollowWall",V(10,1,22),side*14,0,layout=="hollow"and 10 or 7,palette)
    rock(landscape,"BrokenRim",V(12,1,6),side*7,side*math.min(18,crossing-10),8,palette)
   end
   rock(landscape,"CentralHearth",V(8,1,10),0,0,5,palette)
  elseif layout=="ruins"then
   for _,side in {-1,1}do
    rock(landscape,"RuinedCurtain",V(7,1,24),side*9,side*5,9,palette)
    rock(landscape,"BrokenGatePier",V(6,1,6),side*15,-side*19,12,palette)
   end
  elseif layout=="commons"then
   rock(landscape,"CommonsSpine",V(10,1,26),0,0,4,palette)
   for _,side in {-1,1}do rock(landscape,"DryStoneBank",V(23,1,3),side*18,side*13,3,palette)end
  else
   rock(landscape,"CentralBrokenRidge",V(layout=="forest"and 12 or 15,1,34),0,0,layout=="orchard"and 7 or 10,palette)
   if layout=="forest"then
    for _,side in {-1,1}do rock(landscape,"WoodlandSpur",V(12,1,6),side*14,side*18,5,palette)end
   end
  end
  for _,z in {-crossing,crossing}do farm(farms,V(0,.08,z),0,true,palette)end
  if layout=="commons"then for _,side in {-1,1}do farm(farms,V(side*22,.08,-side*26),0,true,palette)end end
 end
 -- Larger fronts have additional contestable ground without moving their Castles farther away.
 if perTeam>1 then
  for _,side in {-1,1}do for row=1,perTeam do
   local z=(row-(perTeam+1)/2)*48
   farm(farms,V(side*(riverWidth/2+38),.08,z),0,true,palette)
  end end
  -- Interrupt every original teammate-to-opponent straight lane, retaining a broad turn around it.
  if riverWidth==0 then for row=1,perTeam do
   local z=(row-(perTeam+1)/2)*spacing
   if math.abs(z)>22 then rock(landscape,"FrontageRock",V(12,1,14),0,z,8,palette)end
  end end
 end
 -- Buildable high ground is separated from the Castles and central Farm footprints.
 local shelfX=perTeam==1 and 17 or 48
 local shelfZ=depth/2-14
 for _,side in {-1,1}do
  local cave=layout=="canyon"or layout=="hollow"
  shelf(landscape,side*shelfX,side*shelfZ,cave and 12 or 8,palette,cave)
  if cave then caveCount+=1 end
 end
 if layout=="lake"then
  for _,side in {-1,1}do
   local landing=part(static,"ReservedLanding",V(10,.1,15),CF(side*(riverWidth/2+6),.05,-side*(depth/2-11)),Enum.Material.Sand,palette.Bank,false)
   landing:SetAttribute("RTS_FutureLanding",true);tag(landing,"Landing")
  end
 end
 for _,start in starts do
  local bend=V(start.Side*(riverWidth/2+20),.09,start.Z*.35)
  road(paths,start.Spawn,bend,palette,6)
  for _,z in {-crossing,crossing}do road(paths,bend,V(start.Side*(riverWidth/2+6),.09,z),palette,5)end
 end
 local function clear(x,z)
  if math.abs(x)>width/2-7 or math.abs(z)>depth/2-7 then return false end
  for _,start in starts do if Vector2.new(x-start.At.X,z-start.At.Z).Magnitude<20 then return false end end
  for _,f in farms:GetChildren()do if Vector2.new(x-f.Position.X,z-f.Position.Z).Magnitude<10 then return false end end
  -- Keep marked road corridors and ramp landings open for full mixed-army formations.
  for _,p in paths:GetChildren()do local q=p.CFrame:PointToObjectSpace(V(x,0,z));if math.abs(q.X)<7 and math.abs(q.Z)<p.Size.Z/2+4 then return false end end
  for _,p in landscape:GetDescendants()do if p:IsA("BasePart")and p.CanCollide then local q=p.CFrame:PointToObjectSpace(V(x,0,z));if math.abs(q.X)<p.Size.X/2+3 and math.abs(q.Z)<p.Size.Z/2+3 then return false end end end
  return riverWidth==0 or math.abs(x)>riverWidth/2+3
 end
 -- Interior woodland islands, not just trees along the outside wall.
 local density=layout=="forest"and 18 or layout=="orchard"and 14 or 9
 for i=1,density do
  local side=1
  local x=side*(19+(i%3)*6);local z=side*((i*13%math.floor(depth-20))-depth/2+10)
  if clear(x,z)and clear(-x,-z)then tree(groves,x,z,palette,i,profile.Style=="Snow");tree(groves,-x,-z,palette,i,profile.Style=="Snow");trees+=2 end
 end
 for i=1,6 do
  local x=-(15+(i%3)*5);local z=depth/2-24-(math.floor((i-1)/3)*6)
  if clear(x,z)and clear(-x,-z)then tree(groves,x,z,palette,i,profile.Style=="Snow");tree(groves,-x,-z,palette,i,profile.Style=="Snow");trees+=2 end
 end
 for i=1,8*perTeam do
  local side=1
  local x=side*(width/2-7-(i%2)*4);local z=-depth/2+8+(i*23%(depth-16))
  if clear(x,z)and clear(-x,-z)then tree(groves,x,z,palette,i,profile.Style=="Snow");tree(groves,-x,-z,palette,i,profile.Style=="Snow");trees+=2 end
 end
 for _,sign in {-1,1}do
  local x=part(map,"Border_X"..sign,V(3,12,depth+6),CF(sign*(width/2+1.5),4,0),Enum.Material.Slate,palette.Rock,true);tag(x,"Border")
  local z=part(map,"Border_Z"..sign,V(width,12,3),CF(0,4,sign*(depth/2+1.5)),Enum.Material.Slate,palette.Rock,true);tag(z,"Border")
 end
 local central=0;for _,f in farms:GetChildren()do if f:GetAttribute("RTS_CentralContested")then central+=1 end end
 local description=profile.Description
 if perTeam>1 then description..=" Team frontage adds "..perTeam.." forward field pairs and separate defensive shoulders."end
 map:SetAttribute("RTS_MapContentVersion",DateTime.now().UnixTimestampMillis)
 map:SetAttribute("RTS_MapName",map.Name);map:SetAttribute("RTS_GameMode",mode);map:SetAttribute("RTS_MapFormatVersion","10.2.47-tactical")
 map:SetAttribute("RTS_TacticalLayout47",true);map:SetAttribute("RTS_CompactLayout45",nil);map:SetAttribute("RTS_LayoutOrientation",0)
 map:SetAttribute("RTS_Width",width);map:SetAttribute("RTS_Depth",depth);map:SetAttribute("RTS_PlayableSizeStuds",width)
 map:SetAttribute("RTS_MapSize",solo and"Practice Compact"or perTeam==1 and"Duel Compact"or"Team Tactical")
 map:SetAttribute("RTS_TacticalIdentity",description);map:SetAttribute("RTS_Description",description)
 map:SetAttribute("RTS_CentralFarmCount",central);map:SetAttribute("RTS_FarmPlotCount",#farms:GetChildren())
 map:SetAttribute("RTS_BridgeCount",bridgeCount);map:SetAttribute("RTS_WaterCount",riverWidth>0 and 1 or 0);map:SetAttribute("RTS_CaveCount",caveCount)
 map:SetAttribute("RTS_LandBattle",riverWidth==0);map:SetAttribute("RTS_ClimbableRidges",2);map:SetAttribute("RTS_DefensiveClearings",perTeam*2)
 map:SetAttribute("RTS_ForestTrees",trees);map:SetAttribute("RTS_TerrainHeight",14);map:SetAttribute("RTS_SoloVariant",solo==true)
 map:SetAttribute("RTS_LivingLandscape",47);map:SetAttribute("RTS_NaturalDefences",47);map:SetAttribute("RTS_MaterialVersion",Materials.Version)
 map:SetAttribute("RTS_HomeBoundaryPoint",V(0,0,0));map:SetAttribute("RTS_HomeBoundaryNormal",V(1,0,0))
 return map
end
return B



