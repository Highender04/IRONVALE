-- Editor authoring extension. Templates are baked; ordinary match starts do no terrain search.
-- The original builders, Castle slots, footprints, water routes and economy remain authoritative.
local B={}
local V,CF=Vector3.new,CFrame.new
local Themes=require(game.ReplicatedStorage.RTS.RTSMapThemes)
local Materials=require(game.ReplicatedStorage.RTS.RTSMaterials)
local function rgb(r,g,b)return Color3.fromRGB(r,g,b)end
-- Terrain uses restrained native surfaces. The older very pale palette was designed
-- to tint texture images and washes out when used directly on native materials.
local terrainColors={
 Meadow={rgb(88,130,64),rgb(92,103,111),rgb(58,96,48),rgb(131,118,88)},
 Forest={rgb(61,102,51),rgb(84,95,89),rgb(48,85,43),rgb(115,103,76)},
 Snow={rgb(222,233,237),rgb(120,142,159),rgb(78,109,107),rgb(162,163,154)},
 Riverstone={rgb(88,121,70),rgb(92,103,111),rgb(63,97,54),rgb(130,120,96)},
 Ash={rgb(99,107,66),rgb(86,79,79),rgb(79,91,58),rgb(111,96,77)},
 Harvest={rgb(123,140,66),rgb(106,111,97),rgb(84,111,49),rgb(155,130,81)},
 Marsh={rgb(79,111,76),rgb(92,104,100),rgb(64,99,69),rgb(114,110,80)},
 Redstone={rgb(132,134,81),rgb(147,97,73),rgb(94,109,58),rgb(153,121,84)},
 Lake={rgb(88,130,76),rgb(95,112,121),rgb(62,104,62),rgb(151,138,104)},
 Briar={rgb(75,112,64),rgb(96,104,96),rgb(56,91,48),rgb(125,110,81)},
}
local profiles={
 AmberCrossing={"ford","Meadow","Willow Banks","Two timber crossings approach sheltered meadows around broken bank ridges.",.40},
 Frostford={"islands","Snow","Icebound Narrows","A narrow middle crossing and two broad flanks split the ice-cut banks.",.34},
 Thornwood={"forest","Forest","The Splitwood","Woodland pockets and hooked ridges split the advance into winding forest lanes.",.62},
 HighlandPass={"tunnel","Riverstone","The Hollow Mountain","A dog-leg cave gives the shortest route; outer saddles and high terraces offer alternatives.",.36},
 StonewakeFord={"stepping","Riverstone","Three Stone Ways","A bare central crossing offers a raid route while the outer fields anchor wider crossings.",.38},
 Cinderwatch={"caldera","Ash","The Broken Caldera","Broken volcanic rims surround contested fields; gaps offer several defensive wall lines.",.30},
 HarvestVale={"commons","Harvest","The Divided Commons","Low banks divide open farming clearings, with several broad approaches instead of one road.",.38},
 KingsRoad={"ruins","Meadow","The Fallen Toll","Broken masonry interrupts the royal road; flank through smaller clearings beside the ruin.",.44},
 Mistfen={"causeway","Marsh","Reedbank Causeways","Reed pockets shelter the bank approaches; take the small central path or commit to an outer crossing.",.47},
 RedstoneCanyon={"canyon","Redstone","The Quarry Bends","Red rock shoulders turn river approaches; low caves and high shelves create distinct positions.",.30},
 Silverlake={"lake","Lake","The Sheltered Inlet","Raised crossings, low shore clearings and protected headlands divide land and river play.",.40},
 BriarHollow={"hollow","Briar","The Thorn Bowl","A broken central bowl and roofed side shoulders create separate entry points and wall anchors.",.56},
 GreenValleyDuel={"orchard","Meadow","Orchard Shoulders","Orchard groves separate home and forward clearings around a short broken ridge.",.50},
 SilverConfluence={"islands","Lake","The Three Fronts","Three separate crossing fronts connect protected team clearings around river shoulders.",.40},
}
local basis={"Mistfen","HarvestVale","Frostford","RedstoneCanyon","Thornwood","KingsRoad","Silverlake","GreenValleyDuel","Cinderwatch","AmberCrossing","BriarHollow","HighlandPass"}
for mode,names in {
 ["2v2"]={"RavenMarsh","SunscarReach","TwinRivers","CopperGorge","FourBanners","MasonryReach","SaltwindCoast","Wheatmere","AshenDivide","Frostgate","OakheartBasin","AbbeyFields"},
 ["3v3"]={"ThreeCrowns","WhitewaterLeague","OakheartLeague","CopperCrown","BannerHeath","AbbeyMarch","SaltwindBanners","HarvestLeague","EmberFront","ReedwaterFront","KingsFerry","BrokenMarch"},
}do
 for i,name in names do
  local p=table.clone(profiles[basis[i]]);p[3]=name:gsub("(%l)(%u)","%1 %2");p[6]=i;profiles[name]=p
 end
end
local function profile(map)
 local key=map.Name:gsub("^Solo_","")
 if profiles[key]then return profiles[key]end
 local hash=0;for i=1,#key do hash=(hash*31+key:byte(i))%65521 end
 local keys={"Thornwood","KingsRoad","HighlandPass","HarvestVale","Cinderwatch","BriarHollow","AmberCrossing","Frostford","StonewakeFord","Mistfen","RedstoneCanyon","Silverlake"}
 return profiles[keys[hash%#keys+1]]
end
local function tag(p,kind)p:SetAttribute("RTS_MapBuilderObject",true);p:SetAttribute("RTS_MapObjectType",kind)end
local function part(parent,name,size,cf,color,material,solid)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Anchored=true
 p.Color=color;p.Material=material;p.CanCollide=solid==true;p.CanQuery=solid==true;p.CanTouch=false
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;Materials.apply(p,"Map");p.Parent=parent;return p
end
local function folder(parent,name)local x=Instance.new("Folder");x.Name=name;x.Parent=parent;return x end
local function cliff(parent,name,frame,w,d,h,palette,seed)
 local m=Instance.new("Model");m.Name=name;tag(m,"Mountain");m:SetAttribute("RTS_Cliff50",true)
 local y=0;local widths={1,.87,.66};local heights={.51,.31,.18}
 for tier,scale in widths do
  local th=h*heights[tier];local tint=palette.Rock:Lerp(Color3.fromRGB(144,148,137),tier*.045)
  -- Interlocking slabs make broken shoulders instead of three rectangular boxes.
  local shapes={{1,.54,0,0},{.79,.83,-.025,.025},{.51,1,.025,-.01}}
  for j,s in shapes do
   local p=part(m,"StratifiedRock",V(w*scale*s[1],th,d*scale*s[2]),frame*CF(w*scale*s[3],y+th/2,d*scale*s[4]),tint,Enum.Material.Slate,true)
   p.MaterialVariant="";p:SetAttribute("RTS_ArtMaterial",nil)
   tag(p,"Mountain");p:SetAttribute("RTS_NoBuild",true);p:SetAttribute("RTS_BlocksGroundUnits",true)
   if tier==1 and j==1 then m.PrimaryPart=p end
  end
  y+=th
 end
 m:SetAttribute("RTS_CliffWidth",w);m:SetAttribute("RTS_CliffDepth",d);m:SetAttribute("RTS_CliffHeight",h)
 m.Parent=parent;return m
end
local function distanceLine(at,a,b)
 local d=b-a;local l=d:Dot(d);if l<.001 then return(at-a).Magnitude end
 return(at-(a+d*math.clamp((at-a):Dot(d)/l,0,1))).Magnitude
end
local function movePlot(p,at)
 local offset=at-p.Position;p.CFrame+=offset
 for _,c in p:GetDescendants()do if c:IsA("BasePart")then c.CFrame+=offset end end
end
local function bridges(map)
 local decks={};for _,p in map:GetDescendants()do if p:IsA("BasePart")and p:GetAttribute("RTS_BridgeWalkable")then decks[#decks+1]=p end end
 local changed,removed=0,0
 for _,deck in decks do
  -- The narrow middle path stays a route, not a full-width Farm barricade.
  for _,p in map.FarmSpots:GetChildren()do if p:IsA("BasePart")and p:GetAttribute("RTS_CentralContested")and math.abs(p.Position.X-deck.Position.X)<2 and math.abs(p.Position.Z-deck.Position.Z)<2 then
   if math.abs(deck.Position.Z)<2 and #decks>=3 then p:Destroy();removed+=1
   else
    local old=deck.Size.Z
    if old<22 then
     deck.Size=V(deck.Size.X,deck.Size.Y,24)
     for _,c in deck.Parent:GetChildren()do
      if c:IsA("BasePart")and c.Name=="CrossingPost"then local off=c.Position.Z-deck.Position.Z;c.Position+=V(0,0,math.sign(off)*(24-old)/2)end
     end
    end
    local sign=math.sign(deck.Position.Z);if sign==0 then sign=1 end
    movePlot(p,V(deck.Position.X,deck.Position.Y+deck.Size.Y/2+.08,deck.Position.Z+sign*(deck.Size.Z/2-6.5)));changed+=1
   end
  end end
 end
 return changed,removed
end
-- Conservative geometry grid, including future Farm footprints. This is an authoring
-- check, not a replacement for Roblox PathfindingService or ordinary match testing.
local function navigation(world,map)
 local g=map.Ground;local step=3;local nx=math.floor((g.Size.X-8)/step)+1;local nz=math.floor((g.Size.Z-8)/step)+1
 local x0,z0=-(nx-1)*step/2,-(nz-1)*step/2;local cells={};local surfaces={g};local water={};local plots=map.FarmSpots:GetChildren()
 for _,p in map:GetDescendants()do if p:IsA("BasePart")then
  if p:GetAttribute("RTS_WalkSurface")or p:GetAttribute("RTS_BridgeWalkable")then surfaces[#surfaces+1]=p end
  if p:GetAttribute("RTS_MapObjectType")=="Water"then water[#water+1]=p end
 end end
 local floors={};for _,p in surfaces do floors[p]=true end
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include;rp.FilterDescendantsInstances=surfaces
 local op=OverlapParams.new();op.FilterType=Enum.RaycastFilterType.Include;op.FilterDescendantsInstances={map};op.RespectCanCollide=true
 for iz=1,nz do for ix=1,nx do
  local x,z=x0+(ix-1)*step,z0+(iz-1)*step;local hit=world:Raycast(V(x,70,z),V(0,-85,0),rp)
  if hit and hit.Normal.Y>=.68 then
   local y=hit.Position.Y;local valid=true
   for _,p in water do local q=p.CFrame:PointToObjectSpace(V(x,y,z));if math.abs(q.X)<p.Size.X/2+1 and math.abs(q.Z)<p.Size.Z/2 and y<p.Position.Y+p.Size.Y/2+.35 then valid=false;break end end
   if valid then for _,p in plots do if p:IsA("BasePart")then local q=p.CFrame:PointToObjectSpace(V(x,y,z));if math.abs(q.X)<p.Size.X/2+2.2 and math.abs(q.Z)<p.Size.Z/2+2.2 then valid=false;break end end end end
   if valid then
    for _,p in world:GetPartBoundsInBox(CF(x,y+3.65,z),V(4.4,6.8,4.4),op)do
     if p.CanCollide and not floors[p]and p~=g and p.Position.Y+p.Size.Y/2>y+.35 then valid=false;break end
    end
   end
   if valid then cells[(iz-1)*nx+ix]={at=V(x,y+.11,z),ix=ix,iz=iz}end
  end
 end;if iz%12==0 then task.wait()end end
 local function neighbors(id)
  local out={};local c=cells[id]
  for _,delta in {{1,0},{-1,0},{0,1},{0,-1},{1,1},{1,-1},{-1,1},{-1,-1}}do
   local ix,iz=c.ix+delta[1],c.iz+delta[2];local ni=(iz-1)*nx+ix;local n=cells[ni]
   if ix>=1 and ix<=nx and iz>=1 and iz<=nz and n and math.abs(n.at.Y-c.at.Y)<=2.5 then
    if delta[1]==0 or delta[2]==0 or(cells[(c.iz-1)*nx+ix]and cells[(iz-1)*nx+c.ix])then out[#out+1]=ni end
   end
  end
  return out
 end
 local component=0
 for id,c in cells do if not c.component then
  component+=1;c.component=component;local queue={id};local at=1
  while at<=#queue do
   local nextId=queue[at];at+=1
   for _,ni in neighbors(nextId)do if not cells[ni].component then cells[ni].component=component;queue[#queue+1]=ni end end
  end
 end end
 local function nearest(at,minDistance,maxDistance,requiredComponent)
  local best,bestD
  for id,c in cells do local d=(V(c.at.X,0,c.at.Z)-V(at.X,0,at.Z)).Magnitude
   if(not requiredComponent or c.component==requiredComponent)and d>=(minDistance or 0)and d<=(maxDistance or math.huge)and(not bestD or d<bestD)then best,bestD=id,d end
  end
  return best
 end
 local function search(start,target)
  if not start or not target then return nil end
  local open={start};local inOpen={[start]=true};local cost={[start]=0};local from={};local closed={};local goal=cells[target].at;local loops=0
  while #open>0 do
   local best=1;local score=math.huge
   for i,id in open do local s=cost[id]+(cells[id].at-goal).Magnitude;if s<score then best,score=i,s end end
   local id=table.remove(open,best);inOpen[id]=nil
   if id==target then local path={};repeat table.insert(path,1,cells[id].at);id=from[id]until not id;return path end
   closed[id]=true;local c=cells[id]
   for _,delta in {{1,0},{-1,0},{0,1},{0,-1},{1,1},{1,-1},{-1,1},{-1,-1}}do
    local ix,iz=c.ix+delta[1],c.iz+delta[2];local ni=(iz-1)*nx+ix;local n=cells[ni]
    if ix>=1 and ix<=nx and iz>=1 and iz<=nz and n and not closed[ni]and math.abs(n.at.Y-c.at.Y)<=2.5 then
     local diagonal=delta[1]~=0 and delta[2]~=0
     if not diagonal or(cells[(c.iz-1)*nx+ix]and cells[(iz-1)*nx+c.ix])then
      local nextCost=cost[id]+(n.at-c.at).Magnitude
      if not cost[ni]or nextCost<cost[ni]then cost[ni]=nextCost;from[ni]=id;if not inOpen[ni]then open[#open+1]=ni;inOpen[ni]=true end end
     end
    end
   end
   loops+=1;if loops%1000==0 then task.wait()end
  end
 end
 return {cells=cells,nearest=nearest,search=search,step=step}
end
local function simplified(path)
 if not path or #path<3 then return path end
 local out={path[1]};local lastDir
 for i=2,#path do local d=(path[i]-path[i-1]).Unit
  if lastDir and(d-lastDir).Magnitude>.15 then out[#out+1]=path[i-1]end;lastDir=d
 end
 out[#out+1]=path[#path];return out
end
local function road(paths,points,color,width,role)
 if not points then return end
 for i=2,#points do
  local a,b=points[i-1],points[i];local d=b-a
  if d.Magnitude>.1 then
   local p=part(paths,role,V(math.min(4.5,width),.025,d.Magnitude+.25),CFrame.lookAt((a+b)/2,b),color,Enum.Material.Ground,false)
   p.MaterialVariant="";p:SetAttribute("RTS_ArtMaterial",nil);tag(p,"Road")
  end
 end
end
local function tree(parent,x,z,palette,index,pine)
 local m=Instance.new("Model");m.Name="ClearingWoodland";tag(m,"Tree")
 local h=6+(index%4)*.45
 part(m,"TreeTrunk",V(1,h,1),CF(x,h/2,z),Color3.fromRGB(102,78,52),Enum.Material.Wood,true)
 for j=1,3 do
  local w=pine and 7-j*.9 or(j==2 and 6.4 or 5.3)
  local p=part(m,"Canopy",V(w,pine and 3 or 3.7,w),CF(x+(j==2 and .4 or -.2),h-.5+j*1.5,z+(j==3 and .4 or 0)),palette.Leaves:Lerp(Color3.fromRGB(114,136,74),(index%5)*.03),Enum.Material.LeafyGrass,false)
  p.MaterialVariant="";p:SetAttribute("RTS_ArtMaterial",nil)
  if not pine then p.Shape=Enum.PartType.Ball end
 end
 m.Parent=parent
end
function B.author(map,world)
 assert(not(map:GetAttribute("RTS_TerrainLayout50")and map.Static.LivingLandscape34:FindFirstChild("NaturalPockets50")),"Already authored50; restore backup to reauthor")
 local def=profile(map);local palette=table.clone(Themes.Styles[def[2]]or Themes.Styles.Meadow)
 local colors=terrainColors[def[2]]or terrainColors.Meadow
 palette.Grass,palette.Rock,palette.Leaves,palette.Bank=colors[1],colors[2],colors[3],colors[4]
 local g=map.Ground;local landscape=map.Static.LivingLandscape34;local perTeam=map:GetAttribute("RTS_GameMode")=="3v3"and 3 or map:GetAttribute("RTS_GameMode")=="2v2"and 2 or 1
 g.MaterialVariant="";g:SetAttribute("RTS_ArtMaterial",nil);g.Color=palette.Grass
 for _,p in landscape:GetDescendants()do if p:IsA("BasePart")then
  if p:GetAttribute("RTS_ArtMaterial")=="Cliff"or p.Name=="TunnelRoof"then p.MaterialVariant="";p:SetAttribute("RTS_ArtMaterial",nil);p.Material=Enum.Material.Slate;p.Color=palette.Rock
  elseif p.Name=="BuildableTerrace"then p.MaterialVariant="";p:SetAttribute("RTS_ArtMaterial",nil);p.Color=palette.Grass end
 end end
 local oldTrees={};for _,x in landscape:GetDescendants()do if x:IsA("Model")and x:GetAttribute("RTS_MapObjectType")=="Tree"then oldTrees[#oldTrees+1]=x end end
 for _,x in oldTrees do x:Destroy()end
 if map.Static:FindFirstChild("TacticalRoads47")then map.Static.TacticalRoads47:Destroy()end
 for _,p in map:GetChildren()do if p:IsA("BasePart")and p.Name:match("^Border_")then p.Transparency=1 end end
 local rocks={};for _,m in landscape:GetDescendants()do if m:IsA("Model")and m:FindFirstChild("RockFootprint")then rocks[#rocks+1]=m end end
 local remeshed=0
 for i,m in rocks do
  local foot=m.RockFootprint;local cf=foot.CFrame;local h=0
  for _,p in m:GetChildren()do if p:IsA("BasePart")then h+=p.Size.Y end end
  local origin=CF(cf.Position.X,cf.Position.Y-foot.Size.Y/2,cf.Position.Z)*cf.Rotation
  cliff(m.Parent,m.Name,origin,foot.Size.X,foot.Size.Z,h,palette,i);m:Destroy();remeshed+=1
 end
 local shifted,removed=bridges(map)
 local routes=folder(map.Static,"ClearingRoutes50");local terrain=folder(landscape,"NaturalPockets50");local woods=folder(landscape,"ClearingForests50")
 local farms=map.FarmSpots:GetChildren();local central={};local slots={};local castles={}
 for _,p in farms do if p:GetAttribute("RTS_CentralContested")then central[#central+1]=p end end
 table.sort(central,function(a,b)return a.Position.Z<b.Position.Z end)
 for _,p in map:GetDescendants()do
  if p:IsA("BasePart")and p:GetAttribute("RTS_MapObjectType")=="PlayerSpawn"then slots[#slots+1]=p end
  if p:IsA("Model")and p:GetAttribute("RTS_MapObjectType")=="Castle"then castles[#castles+1]=p end
 end
 table.sort(slots,function(a,b)return a:GetAttribute("RTS_PlayerSlot")<b:GetAttribute("RTS_PlayerSlot")end)
 local nav=navigation(world,map);local lines={};local checks={};local access=0
 local function remember(points,width,draw,role)
  if not points then return end
  points=simplified(points)
  for i=2,#points do lines[#lines+1]={V(points[i-1].X,0,points[i-1].Z),V(points[i].X,0,points[i].Z),width}end
  if draw then road(routes,points,palette.Bank:Lerp(palette.Grass,.62),width,role or "ClearingTrack")end
 end
 -- Each starting clearing has a route to every home field and to both forward fronts.
 for _,spawn in slots do
  local start=nav.nearest(spawn.Position,0,14);local slot=spawn:GetAttribute("RTS_PlayerSlot");local reachable=0;local required=0
  for _,f in farms do if f:GetAttribute("RTS_RecommendedPlayerSlot")==slot and not f:GetAttribute("RTS_CentralContested")then
   required+=1;local target=nav.nearest(f.Position,9,20,start and nav.cells[start].component);local path=nav.search(start,target)
   if path then reachable+=1;remember(path,5,false)end
  end end
  local targets={central[1],central[#central]};local forward=0
  for _,f in targets do if f then local target=nav.nearest(f.Position,9,20,start and nav.cells[start].component);local path=nav.search(start,target)
   if path then forward+=1;remember(path,7,true,"WindingApproach")end end
  end
  checks[#checks+1]={slot=slot,home=reachable,required=required,fronts=forward};access+=reachable
 end
 -- Link the actual low entrances to both climbable lookouts and protect naval landings.
 for _,p in map:GetDescendants()do if p:IsA("BasePart")and(p:GetAttribute("RTS_Landing")or p:GetAttribute("RTS_WalkSurface"))then
  local r=math.max(p.Size.X,p.Size.Z)/2+5;lines[#lines+1]={V(p.Position.X,0,p.Position.Z),V(p.Position.X,0,p.Position.Z),r*2}
 end end
 local solids={};for _,p in map:GetDescendants()do if p:IsA("BasePart")and p.CanCollide and p~=g and p.Name:sub(1,7)~="Border_"then solids[#solids+1]=p end end
 local function clear(x,z,w,d,margin)
  margin=margin or 0;local rx,rz=w/2+margin,d/2+margin
  if math.abs(x)+rx>g.Size.X/2-1 or math.abs(z)+rz>g.Size.Z/2-1 then return false end
  local at=V(x,0,z)
  for _,f in farms do if f.Parent and math.abs(x-f.Position.X)<rx+7.8 and math.abs(z-f.Position.Z)<rz+7.8 then return false end end
  for _,castle in castles do local cf,size=castle:GetBoundingBox();if math.abs(x-cf.X)<rx+size.X/2+5 and math.abs(z-cf.Z)<rz+size.Z/2+5 then return false end end
  for _,spawn in slots do if(at-V(spawn.Position.X,0,spawn.Position.Z)).Magnitude<math.max(rx,rz)+8 then return false end end
  for _,l in lines do if distanceLine(at,l[1],l[2])<math.sqrt(rx*rx+rz*rz)+l[3]/2+2 then return false end end
  for _,p in solids do local q=p.CFrame:PointToObjectSpace(V(x,p.Position.Y,z));if math.abs(q.X)<p.Size.X/2+rx+1 and math.abs(q.Z)<p.Size.Z/2+rz+1 then return false end end
  for _,p in map.Static:GetChildren()do if p:IsA("BasePart")and p:GetAttribute("RTS_MapObjectType")=="Water"and math.abs(x-p.Position.X)<p.Size.X/2+rx+2 then return false end end
  return true
 end
 local seed=0;for i=1,#map.Name do seed=(seed*33+map.Name:byte(i))%65521 end
 -- Paired ridges frame existing clearings. Main routes and each Farm approach are reserved.
 local candidate={}
 for x=-g.Size.X/2+11,-7,7 do for z=-g.Size.Z/2+10,g.Size.Z/2-10,7 do
  local score=math.sin(x*.31+z*.13+(def[6]or 0))*2+math.cos(z*.19)
  candidate[#candidate+1]={x,z,score}
 end end
 table.sort(candidate,function(a,b)return a[3]>b[3]end)
 local added=0;local targetCount=perTeam==1 and 8 or perTeam==2 and 16 or 24
 for i,c in candidate do
  if added>=targetCount then break end
  local w=10+(i%3)*2;local d=7+((i+1)%3)*2
  if clear(c[1],c[2],w,d,1)and clear(-c[1],-c[2],w,d,1)then
   for _,sign in {-1,1}do
    local h=def[1]=="commons"and 4+(i%3)or 7+(i%4)*1.5
    local m=cliff(terrain,"ClearingShoulder",CF(sign*c[1],0,sign*c[2]),w,d,h,palette,i)
    for _,p in m:GetChildren()do if p:IsA("BasePart")then solids[#solids+1]=p end end
   end
   added+=2
  end
 end
 -- Boundary cliffs sit beyond the playable collision boundary: they frame the valley
 -- without consuming the home fields or changing water/boat navigability.
 local rim=folder(landscape,"ValleyRim50");local rimCount=0
 for _,sign in {-1,1}do
  for i=1,math.max(3,perTeam*3)do
   local count=math.max(3,perTeam*3);local z=-g.Size.Z/2+(i-.5)*g.Size.Z/count
   cliff(rim,"OuterValleyCliff",CF(sign*(g.Size.X/2+7.2),0,z),14,g.Size.Z/count+4,12+((i+perTeam)%3)*3,palette,i);rimCount+=1
  end
  local n=perTeam==1 and 3 or perTeam*3
  for i=1,n do
   local x=-g.Size.X/2+(i-.5)*g.Size.X/n;local water=false
   for _,p in map.Static:GetChildren()do if p:IsA("BasePart")and p:GetAttribute("RTS_MapObjectType")=="Water"and math.abs(x-p.Position.X)<p.Size.X/2+g.Size.X/n/2+4 then water=true end end
   if not water then cliff(rim,"OuterValleyCliff",CF(x,0,sign*(g.Size.Z/2+7.2)),g.Size.X/n+4,14,10+(i%3)*3,palette,i);rimCount+=1 end
  end
 end
 -- Forests are grouped around pockets rather than a repeating tree grid.
 local trees=0;local treeTarget=math.floor((perTeam==1 and 80 or perTeam==2 and 120 or 190)*def[5])
 for i=1,500 do
  if trees>=treeTarget then break end
  local x=-g.Size.X/2+5+(i*17+seed%19)%math.floor(g.Size.X/2-11)
  local z=-g.Size.Z/2+6+(i*31+seed%23)%math.floor(g.Size.Z-12)
  -- Build an irregular copse around each seed instead of planting a diagonal row.
  for j,offset in {{0,0},{-3,5},{5,2},{2,-4},{-5,-2}}do
   if trees>=treeTarget then break end
   local tx,tz=x+offset[1],z+offset[2]
   if clear(tx,tz,2,2,1.2)and clear(-tx,-tz,2,2,1.2)then
    for _,sign in {-1,1}do tree(woods,sign*tx,sign*tz,palette,i+j,def[2]=="Snow");local trunk=woods:GetChildren()[#woods:GetChildren()]:FindFirstChild("TreeTrunk");solids[#solids+1]=trunk end
    trees+=2
   end
  end
 end
 -- Mark real routes and authored terrain without adding another full-map runtime system.
 local centralCount=0;for _,f in map.FarmSpots:GetChildren()do if f:GetAttribute("RTS_CentralContested")then centralCount+=1 end end
 map:SetAttribute("RTS_TerrainLayout50",true);map:SetAttribute("RTS_MapFormatVersion","10.2.50-clearings")
 map:SetAttribute("RTS_MapContentVersion",(map:GetAttribute("RTS_MapContentVersion")or 0)+1)
 map:SetAttribute("RTS_LivingLandscape",50);map:SetAttribute("RTS_NaturalDefences",50)
 map:SetAttribute("RTS_LayoutLandmark",def[3]);map:SetAttribute("RTS_TacticalIdentity",def[4]);map:SetAttribute("RTS_Description",def[4])
 map:SetAttribute("RTS_CentralFarmCount",centralCount);map:SetAttribute("RTS_FarmPlotCount",#map.FarmSpots:GetChildren())
 map:SetAttribute("RTS_ForestTrees",trees);map:SetAttribute("RTS_TerrainShoulders50",added+remeshed);map:SetAttribute("RTS_ValleyRimCliffs50",rimCount);map:SetAttribute("RTS_RouteChecks50",game.HttpService:JSONEncode(checks))
 map:SetAttribute("RTS_RouteEvidence50","Editor geometry grid; ordinary match acceptance pending")
 return {name=map.Name,homeAccess=access,checks=checks,remeshed=remeshed,added=added,trees=trees,shiftedBridgePlots=shifted,removedMiddlePlots=removed,parts=#map:GetDescendants(),routes=#routes:GetChildren(),central=centralCount}
end
function B.apply(map)
 if map:GetAttribute("RTS_TerrainLayout50")and map.Static:FindFirstChild("ClearingRoutes50")and map.Static.LivingLandscape34:FindFirstChild("NaturalPockets50")then return true end
 return false,"Map "..map.Name.." has not been authored with RTSTerrainMapBuilder50; existing authoring tools are preserved."
end
-- Optional editor regeneration entry point. Calls existing builders and clears stale
-- copied bake flags before each extension. Never called during match preparation.
function B.rebuild(original,mode,solo,C)
 assert(game:GetService("RunService"):IsStudio()and not game:GetService("RunService"):IsRunning(),"Editor authoring only")
 local SS=game.ServerStorage;local map=require(SS.RTSTacticalMapBuilder47).rebuild(original,mode,solo)
 map:SetAttribute("RTS_ExpansionMap48",nil);map:SetAttribute("RTS_LandingLayout48",nil)
 map:SetAttribute("RTS_FarmLayout49",nil);map:SetAttribute("RTS_TerrainLayout50",nil)
 require(SS.RTSExpansionMapBuilder48).apply(map,C)
 local ok,reason=require(SS.RTSFarmLayout49).apply(map);assert(ok,reason)
 local world=Instance.new("WorldModel");world.Name="Terrain50_Regenerate";world.Parent=SS;map.Parent=world
 local success,result=pcall(B.author,map,world);map.Parent=nil;world:Destroy()
 if not success then map:Destroy();error(result)end
 if mode~="1v1"then require(SS.RTSMapFortificationAuthor53).apply(map)end
 return map,result
end
function B.validate(map,world)
 local nav=navigation(world,map);local checks={};local plots=map.FarmSpots:GetChildren()
 for _,spawn in map.Markers:GetChildren()do if spawn:IsA("BasePart")and spawn:GetAttribute("RTS_MapObjectType")=="PlayerSpawn"then
  local start=nav.nearest(spawn.Position,0,14);local component=start and nav.cells[start].component
  local home,central=0,0;local slot=spawn:GetAttribute("RTS_PlayerSlot")
  for _,f in plots do if f:IsA("BasePart")and(f:GetAttribute("RTS_CentralContested")or f:GetAttribute("RTS_RecommendedPlayerSlot")==slot)then
   if component and nav.nearest(f.Position,9,20,component)then if f:GetAttribute("RTS_CentralContested")then central+=1 else home+=1 end end
  end end
  checks[#checks+1]={slot=slot,home=home,central=central,component=component}
 end end
 return checks
end
return B

