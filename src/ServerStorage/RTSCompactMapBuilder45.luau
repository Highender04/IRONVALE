-- Compact semantic layouts; retains the saved-map schema and original authoring tools.
local Builder={}
local Materials=require(game.ReplicatedStorage.RTS.RTSMaterials)
local Themes=require(game.ReplicatedStorage.RTS.RTSMapThemes)
local V=Vector3.new
local C=CFrame.new
local profiles={
 GreenValleyDuel={River=true,Style="Meadow",Feature="orchard"},
 AmberCrossing={River=true,Style="Meadow",Feature="ford"},
 Frostford={River=true,Style="Snow",Feature="pine"},
 HighlandPass={River=false,Style="Riverstone",Feature="cave"},
 StonewakeFord={River=true,Style="Riverstone",Feature="stones"},
 Cinderwatch={River=false,Style="Ash",Feature="beacon"},
 HarvestVale={River=false,Style="Harvest",Feature="fields"},
 KingsRoad={River=false,Style="Meadow",Feature="ruin"},
 Mistfen={River=true,Style="Marsh",Feature="reeds"},
 RedstoneCanyon={River=true,Style="Redstone",Feature="cave"},
 Silverlake={River=true,Style="Lake",Feature="shore"},
 BriarHollow={River=false,Style="Briar",Feature="cave"},
}
local function tag(x,kind)x:SetAttribute("RTS_MapBuilderObject",true);x:SetAttribute("RTS_MapObjectType",kind)end
local function part(parent,name,size,cf,material,color,collide)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Material=material;p.Color=color;p.Anchored=true;p.CanCollide=collide==true;p.CanQuery=collide==true;p.CanTouch=false
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;Materials.apply(p,"Map");p.Parent=parent;return p
end
local function folder(parent,name)local f=Instance.new("Folder");f.Name=name;f.Parent=parent;return f end
local function groundPart(parent,name,size,at,palette)
 local p=part(parent,name,size,C(at),Enum.Material.Slate,palette.Rock,true);tag(p,"Mountain");p:SetAttribute("RTS_BlocksGroundUnits",true);p:SetAttribute("RTS_NoBuild",true);return p
end
local function farm(parent,position,slot,central,palette)
 local p=part(parent,string.format("FarmPlot_%02d_%s",#parent:GetChildren()+1,central and"Centre"or("P"..slot)),V(11,.12,11),C(position),Enum.Material.Ground,palette.Bank,false)
 tag(p,"FarmPlot");p.CanQuery=true;p:SetAttribute("RTS_ObjectType","FarmSpot");p:SetAttribute("RTS_RecommendedPlayerSlot",slot);p:SetAttribute("RTS_CentralContested",central==true);p:SetAttribute("Occupied",false)
 for i=-1,1 do local grain=part(p,"HarvestMarker",V(.32,.7,1.5),C(position+V(i*.65,.42,0)),Enum.Material.Metal,Color3.fromRGB(219,171,61),false);grain.CanQuery=false end
 return p
end
local function tree(parent,x,z,palette,seed)
 local m=Instance.new("Model");m.Name="BoundaryGrove";tag(m,"Tree")
 part(m,"Trunk",V(1.1,5.5,1.1),C(x,2.75,z),Enum.Material.Wood,Color3.fromRGB(94,70,48),true)
 for i=1,3 do
  local p=part(m,"Crown",V(5.8-i*.9,2.7,5.8-i*.9),C(x,4+i*1.7,z),Enum.Material.Grass,palette.Leaves:Lerp(Color3.fromRGB(91,119,64),seed%4*.035),false)
  p.Shape=seed%2==0 and Enum.PartType.Ball or Enum.PartType.Block
 end
 m.Parent=parent
end
local function road(parent,a,b,palette)
 local delta=b-a;if delta.Magnitude<.1 then return end
 local p=part(parent,"WornPath",V(6,.07,delta.Magnitude),CFrame.lookAt((a+b)/2,b),Enum.Material.Ground,palette.Bank,false);tag(p,"Road")
end
local function lookout(parent,x,z,cave,palette)
 local m=Instance.new("Model");m.Name=cave and"FlankCaveLookout"or"BuildableLookout"
 local width,depth,height=28,24,cave and 12 or 7
 if cave then
  for _,side in {-1,1}do groundPart(m,"TunnelWall",V(width,height,3),V(x,height/2,z+side*(depth/2-1.5)),palette)end
  local zone=part(m,"CaveClearance",V(width,10,depth),C(x,5,z),Enum.Material.SmoothPlastic,palette.Rock,false);zone.Transparency=1;zone.CanQuery=false;tag(zone,"CaveZone");zone:SetAttribute("RTS_CaveZone",true)
 else groundPart(m,"RockFoundation",V(width,height-1,depth),V(x,(height-1)/2,z),palette)end
 local top=part(m,"BuildableTerrace",V(width,1,depth),C(x,height-.5,z),Enum.Material.Grass,palette.Grass,true)
 top:SetAttribute("RTS_WalkSurface",true);tag(top,"Plateau")
 -- A wide, low-grade ramp approaches from the outside of the battlefield.
 local side=math.sign(x);local ramp=Instance.new("WedgePart");ramp.Name="LookoutRamp";ramp.Size=V(depth,height,26)
 ramp.CFrame=CFrame.new(x+side*(width/2+13),height/2,z)*CFrame.Angles(0,side<0 and math.pi/2 or -math.pi/2,0)
 ramp.Anchored=true;ramp.Material=Enum.Material.Slate;ramp.Color=palette.Rock;ramp.CanTouch=false
 ramp:SetAttribute("RTS_WalkSurface",true);ramp:SetAttribute("RTS_NoBuild",true);tag(ramp,"Ramp");ramp.Parent=m
 m.Parent=parent
 return height
end
function Builder.rebuild(original,mode,solo)
 local count=mode=="3v3"and 6 or mode=="2v2"and 4 or 2;local perTeam=count/2
 local width,depth=mode=="3v3"and 432 or mode=="2v2"and 352 or(solo and 208 or 232),mode=="3v3"and 352 or mode=="2v2"and 272 or(solo and 168 or 184)
 local name=original.Name;local sourceName=name:gsub("^Solo_","");local seed=0
 for i=1,#sourceName do seed=(seed*31+string.byte(sourceName,i))%65521 end
 local profile=profiles[sourceName]or{River=(original:GetAttribute("RTS_WaterCount")or 0)>0,Style=Themes.MapStyles[sourceName]or"Meadow",Feature=({"ruin","fields","pine","stones","cave","beacon"})[seed%6+1]}
 local palette=Themes.Styles[profile.Style]or Themes.Styles.Meadow
 local castleBase
 for _,x in original:GetDescendants()do if x:IsA("Model")and x:GetAttribute("RTS_MapObjectType")=="Castle"then castleBase=x;break end end
 if not castleBase then
  local canonical=game.ServerStorage.RTSBackups.Before_MapsCombatEconomy_10_2_45.Maps.RTSMaps.AmberCrossing
  for _,x in canonical:GetDescendants()do if x:IsA("Model")and x:GetAttribute("RTS_MapObjectType")=="Castle"then castleBase=x;break end end
 end
 assert(castleBase,"Saved map lacks a Castle template: "..name)
 local map=Instance.new("Model");map.Name=name
 for k,v in original:GetAttributes()do map:SetAttribute(k,v)end
 local ground=part(map,"Ground",V(width,4,depth),C(0,-2,0),palette.Surface and Enum.Material[palette.Surface]or Enum.Material.Grass,palette.Grass,true);map.PrimaryPart=ground
 local static=folder(map,"Static");local landscape=folder(static,"LivingLandscape34");local farms=folder(map,"FarmSpots");local markers=folder(map,"Markers");local roads=folder(static,"CompactPaths")
 local baseX=width/2-36;local spacing=perTeam==1 and 0 or perTeam==2 and 120 or 96
 local starts={}
 for _,side in {-1,1}do for row=1,perTeam do
  local slot=(side==-1 and 0 or perTeam)+row;local z=(row-(perTeam+1)/2)*spacing
  local at=V(side*baseX,.6,z);local castle=castleBase:Clone();castle.Name="Castle_P"..slot
  castle:SetAttribute("RTS_PlayerSlot",slot);castle:SetAttribute("RTS_TeamId",side==-1 and 1 or 2)
  castle:PivotTo(CFrame.lookAt(at,V(-at.X,at.Y,at.Z)));castle.Parent=static
  local spawn=part(markers,"PlayerSpawn_P"..slot,V(5,.2,5),C(side*(baseX-24),.12,z),Enum.Material.SmoothPlastic,palette.Grass,false);spawn.Transparency=1;tag(spawn,"PlayerSpawn")
  spawn:SetAttribute("RTS_PlayerSlot",slot);spawn:SetAttribute("RTS_TeamId",side==-1 and 1 or 2)
  starts[#starts+1]={At=at,Spawn=spawn.Position,Side=side,Z=z}
  farm(farms,V(side*(baseX-24),.08,z-22),slot,false,palette)
  farm(farms,V(side*(baseX-24),.08,z+22),slot,false,palette)
  farm(farms,V(side*(baseX+4),.08,z+30),slot,false,palette)
 end end
 local crossingZ=perTeam==1 and(solo and 33 or 37)or perTeam==2 and 54 or 96
 local riverWidth=profile.River and(18+seed%3*3)or 0
 local bridgeCount=0
 if riverWidth>0 then
  local river=part(static,"River",V(riverWidth,.35,depth),C(0,.02,0),Enum.Material.Glass,Color3.fromRGB(49,112,157),false)
  tag(river,"Water");river:SetAttribute("RTS_BlocksGroundUnits",true);require(game.ReplicatedStorage.RTS.RTSArtStyle).water(river)
  for _,z in {-crossingZ,crossingZ}do
   local bridge=Instance.new("Model");bridge.Name="CompactCrossing";tag(bridge,"Bridge")
   local deck=part(bridge,"BridgeDeck",V(riverWidth+16,1.1,perTeam==1 and 28 or 36),C(0,.55,z),profile.Feature=="ford"and Enum.Material.WoodPlanks or Enum.Material.Cobblestone,palette.Rock,true)
   tag(deck,"Bridge");deck:SetAttribute("RTS_BridgeWalkable",true);bridge.PrimaryPart=deck
   for _,sign in {-1,1}do
    for _,x in {-(riverWidth+12)/2,(riverWidth+12)/2}do part(bridge,"StonePost",V(1,2.5,1),C(x,2.3,z+sign*(deck.Size.Z/2+.6)),Enum.Material.Cobblestone,palette.Rock,false)end
   end
   bridge.Parent=static;bridgeCount+=1
   farm(farms,V(0,1.18,z),0,true,palette)
  end
 else
  -- The direct castle-to-castle line is deliberately blocked; both flanks remain open.
  groundPart(landscape,"CentralBrokenRidge",V(16,10,crossingZ*1.12),V(0,5,0),palette)
  for _,z in {-crossingZ,crossingZ}do
   farm(farms,V(0,.08,z),0,true,palette)
   if profile.Feature=="ruin"then
    for _,x in {-14,14}do groundPart(landscape,"RuinedPier",V(3,8,3),V(x,4,z+10),palette)end
   elseif profile.Feature=="beacon"then
    part(static,"BeaconStandard",V(.5,12,.5),C(0,6,z+11),Enum.Material.Wood,Color3.fromRGB(113,74,43),false)
    part(static,"Pennant",V(4,2,.1),C(2,11,z+11),Enum.Material.Fabric,Color3.fromRGB(145,67,43),false)
   end
  end
 end
 if riverWidth==0 and perTeam>1 then
  for row=1,perTeam do
   local z=(row-(perTeam+1)/2)*spacing
   if math.abs(z)>1 then groundPart(landscape,"LaneRockBarrier",V(14,9,28),V(0,4.5,z),palette)end
  end
 end
 if perTeam>1 then
  for _,side in {-1,1}do for row=1,perTeam do
   local z=(row-(perTeam+1)/2)*(perTeam==2 and 60 or 60)
   farm(farms,V(side*(baseX-97),.08,z),0,true,palette)
  end end
  -- Extra centre fields compensate for the third player's frontage.
  if perTeam==3 then for _,x in {-20,20}do farm(farms,V(x,.08,0),0,true,palette)end end
 end
 local lookoutX=perTeam==1 and 34 or 58
 for _,side in {-1,1}do
  lookout(landscape,side*lookoutX,side*(depth/2-23),profile.Feature=="cave",palette)
 end
 for _,start in starts do
  for _,z in {-crossingZ,crossingZ}do
   local bend=V(start.Side*(riverWidth/2+24),.08,start.Z*.45)
   road(roads,start.Spawn,bend,palette);road(roads,bend,V(start.Side*(riverWidth/2+8),.08,z),palette)
  end
 end
 local grove=folder(landscape,"BoundaryGroves")
 for _,side in {-1,1}do
  for i=1,12 do
   local x=side*(width/2-9-(i%3)*5);local z=-depth/2+9+((i*29+seed)%math.floor(depth-18))
   local clear=true;for _,start in starts do if(Vector2.new(x-start.At.X,z-start.At.Z)).Magnitude<23 then clear=false end end
   for _,f in farms:GetChildren()do if(Vector2.new(x-f.Position.X,z-f.Position.Z)).Magnitude<12 then clear=false end end
   if clear then tree(grove,x,z,palette,seed+i)end
  end
 end
 local landmarks=folder(landscape,"RegionalLandmarks45")
 for _,side in {-1,1}do
  if profile.Feature=="orchard"or profile.Feature=="pine"then
   for i=1,4 do tree(landmarks,side*(38+i*3),side*(depth/2-54),palette,seed+i)end
  elseif profile.Feature=="stones"then
   for i=1,3 do groundPart(landmarks,"StandingStone",V(2.5,3+i,2),V(side*(24+i*5),(3+i)/2,side*14),palette)end
  elseif profile.Feature=="fields"then
   for i=1,8 do part(landmarks,"GrainRow",V(10,.35,.7),C(side*50,.2,side*(depth/2-30)+i),Enum.Material.Grass,Color3.fromRGB(165,142,71),false)end
  elseif profile.Feature=="reeds"then
   for i=1,7 do part(landmarks,"ReedClump",V(.2,2+i%3,.2),C(side*(riverWidth/2+1+i%2),1.3,side*(depth/2-8-i*2)),Enum.Material.Grass,palette.Leaves,false)end
  elseif profile.Feature=="shore"then
   local p=part(landmarks,"ShelteredLanding",V(10,.1,18),C(side*(riverWidth/2+6),.06,0),Enum.Material.Sand,palette.Bank,false);p:SetAttribute("RTS_FutureLanding",true)
  elseif profile.Feature=="cave"then
   for i=1,3 do part(landmarks,"CaveSlateShard",V(2,1.5+i*.3,2),C(side*(lookoutX+5*i),.5,side*(depth/2-8)),Enum.Material.Slate,palette.Rock,false)end
  end
 end
 for _,sign in {-1,1}do
  local x=part(map,"Border_X"..sign,V(4,36,depth+8),C(sign*(width/2+2),16,0),Enum.Material.Slate,palette.Rock,true);tag(x,"Border")
  local z=part(map,"Border_Z"..sign,V(width,36,4),C(0,16,sign*(depth/2+2)),Enum.Material.Slate,palette.Rock,true);tag(z,"Border")
 end
 local central=0;for _,f in farms:GetChildren()do if f:GetAttribute("RTS_CentralContested")then central+=1 end end
 local aspect=profile.River and"Two short crossings around contested bridge fields"or"Two flanks around a broken central ridge"
 aspect..=profile.Feature=="cave"and"; side tunnels and buildable high lookouts."or"; "..profile.Feature.." landmarks and buildable high lookouts."
 map:SetAttribute("RTS_MapContentVersion",DateTime.now().UnixTimestampMillis)
 map:SetAttribute("RTS_MapName",name);map:SetAttribute("RTS_GameMode",mode);map:SetAttribute("RTS_PlayableSizeStuds",width);map:SetAttribute("RTS_Width",width);map:SetAttribute("RTS_Depth",depth)
 map:SetAttribute("RTS_MapFormatVersion","10.2.45-compact-layout");map:SetAttribute("RTS_CompactLayout45",true);map:SetAttribute("RTS_BridgeCount",bridgeCount);map:SetAttribute("RTS_WaterCount",riverWidth>0 and 1 or 0)
 map:SetAttribute("RTS_Description",aspect);map:SetAttribute("RTS_TacticalIdentity",aspect);map:SetAttribute("RTS_TerrainHeight",profile.Feature=="cave"and 12 or 10)
 map:SetAttribute("RTS_CentralFarmCount",central);map:SetAttribute("RTS_FarmPlotCount",#farms:GetChildren());map:SetAttribute("RTS_ForestTrees",#grove:GetChildren())
 map:SetAttribute("RTS_MapSize",perTeam==1 and"Compact"or"Team Compact");map:SetAttribute("RTS_SoloVariant",solo==true)
 return map
end
return Builder
