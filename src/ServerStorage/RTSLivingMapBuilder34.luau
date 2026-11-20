-- Offline landscape authoring. Original maps/builders remain in the revision backup.
local Pack={}
local SS=game.ServerStorage
local Materials=require(game.ReplicatedStorage.RTS.RTSMaterials)
local C=Color3.fromRGB
-- Every saved map has a deliberate combination of silhouette, route and woodland.
Pack.Designs={
 AmberCrossing={Biome="Meadow",Height=16,Forest=100,Cave=false,Landmark="watch",Route=1,Story="Orchard bluffs overlook two crossings. Winding woodland trails connect the raised watch ruins and sheltered river paths."},
 Frostford={Biome="Snow",Height=20,Forest=112,Cave=true,Landmark="frozen",Route=2,Story="Snowy pine terraces rise above the fords. A blue-lit ice passage runs beneath the northern ridge; broad ramps reach its crest."},
 HighlandPass={Biome="Highland",Height=24,Forest=88,Cave=true,Landmark="beacon",Route=3,Story="A real highland ridge offers a tunnel below and a walkable lookout above. Heather gullies link the flanking passes."},
 Thornwood={Biome="Forest",Height=18,Forest=144,Cave=true,Landmark="elder",Route=4,Story="Thick oak groves surround a hollow hill. Follow the winding clearings, pass beneath the roots, or climb onto the wooded crest."},
 StonewakeFord={Biome="Meadow",Height=14,Forest=88,Cave=false,Landmark="standing",Route=5,Story="Weathered grassy terraces and standing stones overlook the broad ford. Open glades leave room to form up beside the narrow flank routes."},
 Cinderwatch={Biome="Ash",Height=22,Forest=80,Cave=true,Landmark="beacon",Route=6,Story="A burnt watch stands above basalt terraces. An old charcoal passage cuts below the ridge while pine trails curl around its outer flank."},
 HarvestVale={Biome="Harvest",Height=12,Forest=84,Cave=false,Landmark="mill",Route=7,Story="Low rolling commons surround a working mill and orchards. Sunken farm tracks wind between the raised grazing land and exposed grain fields."},
 KingsRoad={Biome="Meadow",Height=18,Forest=88,Cave=true,Landmark="toll",Route=8,Story="The old toll road bends around grassy embankments. A masonry underpass links the lower tracks, with a ruined watch on the upper road."},
 Mistfen={Biome="Marsh",Height=10,Forest=108,Cave=false,Landmark="fen",Route=9,Story="Willow groves, raised peat islands and reed beds divide the marsh. Dry winding causeways lead to sheltered crossings and low lookouts."},
 RedstoneCanyon={Biome="Redstone",Height=24,Forest=76,Cave=true,Landmark="mine",Route=10,Story="Layered red cliffs enclose an old mine passage. Ramps climb the quarry rims while broad lower gullies carry the main army."},
 Silverlake={Biome="Lake",Height=18,Forest=104,Cave=true,Landmark="harbor",Route=11,Story="Pine-covered headlands rise above the silver water. A lakeside cave and a raised ruined signal post offer two very different routes."},
 BriarHollow={Biome="Forest",Height=22,Forest=136,Cave=true,Landmark="elder",Route=12,Story="A tree-covered hollow hill dominates the commons. The lower passage, climbing trails and outer orchard loops allow distinct approaches."},
 RavenMarsh={Biome="Marsh",Height=11,Forest=116,Cave=false,Landmark="fen",Route=13,Story="Dark willow thickets surround raised dikes and a sunken abbey. Winding dry trails connect both allied bases without crossing the open marsh."},
 SunscarReach={Biome="Redstone",Height=22,Forest=76,Cave=true,Landmark="oasis",Route=14,Story="Warm sandstone shelves shelter a shaded passage and palm-like groves. Teams can climb the rim or follow the lower caravan trail."},
 TwinRivers={Biome="Lake",Height=17,Forest=116,Cave=true,Landmark="harbor",Route=15,Story="Wooded river terraces separate the allied fronts. A sheltered bank-side tunnel connects the low tracks beneath a raised signal ridge."},
 CopperGorge={Biome="Redstone",Height=25,Forest=80,Cave=true,Landmark="mine",Route=16,Story="Copper seams and terraced quarry faces divide the gorge. The mine tunnel links allied lanes, while broad ramps open a second route above it."},
 FourBanners={Biome="Meadow",Height=16,Forest=104,Cave=false,Landmark="watch",Route=17,Story="Four ruined standards mark rolling wooded commons. Curving lanes and raised watch knolls break up the old straight-line battlefield."},
 MasonryReach={Biome="Highland",Height=20,Forest=92,Cave=true,Landmark="toll",Route=18,Story="An abandoned stone cutting passage runs under a grassy escarpment. Quarry ramps and broken retaining walls overlook the outer causeways."},
 SaltwindCoast={Biome="Coast",Height=18,Forest=88,Cave=true,Landmark="wreck",Route=19,Story="Sea caves lie below pine-covered coastal bluffs. Curved shingle tracks pass a grounded wreck and climb to exposed lookout terraces."},
 OakheartBasin={Biome="Forest",Height=20,Forest=148,Cave=true,Landmark="elder",Route=20,Story="Deep oak woods ring a hollow-backed rise. Wide forest clearings, a root-lined tunnel and a climbable crest support flanks on several levels."},
 Wheatmere={Biome="Harvest",Height=13,Forest=96,Cave=false,Landmark="mill",Route=21,Story="Orchard terraces and old field walls overlook the grain crossings. Worn lanes curve around a timber mill and raised grazing commons."},
 AshenDivide={Biome="Ash",Height=24,Forest=96,Cave=true,Landmark="beacon",Route=22,Story="Charcoal ridges and sparse burnt pines divide the fronts. A low basalt passage links the reserve trails below a commanding beacon ledge."},
 Frostgate={Biome="Snow",Height=22,Forest=128,Cave=true,Landmark="frozen",Route=23,Story="Snowbound pine ridges enclose the winter gates. A sheltered ice passage runs below the raised rally ground, with broad ramps for cavalry and siege."},
 AbbeyFields={Biome="Meadow",Height=15,Forest=104,Cave=false,Landmark="abbey",Route=24,Story="A broken abbey stands among wooded field terraces. Curving approach lanes, orchard clearings and grassy lookouts leave room to bypass its open courtyard."},
 ThreeCrowns={Biome="Highland",Height=18,Forest=120,Cave=false,Landmark="standing",Route=25,Story="Three ford fronts are framed by climbable grassy ridges and pine glades. Broken crown stones mark the reserve paths between allied kingdoms."},
 BrokenMarch={Biome="Forest",Height=24,Forest=156,Cave=true,Landmark="watch",Route=26,Story="A wooded escarpment splits the march into upper and lower routes. Broad cave passages connect the winding reserve trails between the three fronts."},
 EmberFront={Biome="Ash",Height=24,Forest=112,Cave=true,Landmark="beacon",Route=27,Story="Burnt pine gullies and basalt shelves frame the staggered crossings. Tunnel routes connect reserves beneath the raised beacon ledges."},
 WhitewaterLeague={Biome="Snow",Height=23,Forest=144,Cave=true,Landmark="frozen",Route=28,Story="Five river gates meet pine-covered winter terraces. Ice passages connect the lower tracks and broad climbing routes reach the snowy staging ridges."},
 ReedwaterFront={Biome="Marsh",Height=12,Forest=132,Cave=false,Landmark="fen",Route=29,Story="Raised reed-covered dikes and willow groves divide the marsh into winding dry routes. Low ruined watchposts mark shared reinforcement trails."},
 KingsFerry={Biome="Meadow",Height=18,Forest=116,Cave=true,Landmark="toll",Route=30,Story="Grassy ferry bluffs and stone underpasses overlook the outer causeways. Winding orchard lanes link the three allied bases behind the front."},
 CopperCrown={Biome="Redstone",Height=26,Forest=100,Cave=true,Landmark="mine",Route=31,Story="Layered copper escarpments contain broad mine passages below the ridge roads. Quarry ramps and sheltered gullies give each front a different approach."},
 AbbeyMarch={Biome="Forest",Height=16,Forest=132,Cave=false,Landmark="abbey",Route=32,Story="Three parish woods surround a ruined cloister and rolling field terraces. Curved reinforcement tracks lead through orchards and open abbey gates."},
 BannerHeath={Biome="Meadow",Height=17,Forest=116,Cave=false,Landmark="watch",Route=33,Story="Heather knolls and broken banner towers shape three winding fronts. Woodland loops connect the raised rally fields to the open raiding commons."},
 SaltwindBanners={Biome="Coast",Height=20,Forest=112,Cave=true,Landmark="wreck",Route=34,Story="Sea-cave bluffs, wind-bent pines and grounded wrecks frame the inlet. Upper coastal tracks and sheltered lower passages connect the allied lanes."},
 HarvestLeague={Biome="Harvest",Height=14,Forest=112,Cave=false,Landmark="mill",Route=35,Story="Rolling orchard country surrounds three timber granaries. Winding cart tracks and raised grazing fields replace the open straight-line approaches."},
 SilverConfluence={Biome="Lake",Height=21,Forest=136,Cave=true,Landmark="harbor",Route=36,Story="Wooded headlands and lakeside cave passages overlook the broad outlet. Climbing ridge tracks and lower shoreline trails connect the three fronts."},
}
local palettes={
 Meadow={Grass=C(174,195,153),Rock=C(147,151,143),Leaf=C(65,115,61),Path=C(155,140,108)},
 Forest={Grass=C(152,179,141),Rock=C(132,145,135),Leaf=C(48,96,53),Path=C(136,119,90)},
 Highland={Grass=C(177,194,165),Rock=C(133,143,148),Leaf=C(65,105,77),Path=C(153,144,121)},
 Snow={Grass=C(230,237,235),Rock=C(145,166,177),Leaf=C(47,90,84),Path=C(185,187,176)},
 Ash={Grass=C(163,176,153),Rock=C(100,111,116),Leaf=C(68,94,64),Path=C(130,124,109)},
 Marsh={Grass=C(154,180,148),Rock=C(127,146,137),Leaf=C(57,101,72),Path=C(137,137,103)},
 Redstone={Grass=C(205,193,149),Rock=C(178,125,92),Leaf=C(102,120,65),Path=C(182,151,109)},
 Lake={Grass=C(175,197,165),Rock=C(146,162,163),Leaf=C(57,112,85),Path=C(162,153,122)},
 Coast={Grass=C(197,197,160),Rock=C(166,158,135),Leaf=C(76,112,75),Path=C(183,167,128)},
 Harvest={Grass=C(197,197,147),Rock=C(160,153,129),Leaf=C(116,126,59),Path=C(163,141,99)},
}
local function dist(x,z,p)return Vector2.new(x-p.X,z-p.Z).Magnitude end
local function segDistance(x,z,a,b)
 local v=Vector2.new(b.X-a.X,b.Z-a.Z);local q=Vector2.new(x-a.X,z-a.Z)
 return(q-v*math.clamp(q:Dot(v)/math.max(.001,v:Dot(v)),0,1)).Magnitude
end
function Pack.apply(name)
 local m=SS.RTSMaps:FindFirstChild(name);assert(m and m:IsA("Model"),"Saved map missing")
 local d=assert(Pack.Designs[name],"No authored design")
 assert(SS.RTSBackups.Before_LivingMaps_10_2_34.Maps:FindFirstChild(name),"Map must be backed up first")
 if m:GetAttribute("RTS_LivingLandscape")==34 then return {Name=name,Already=true}end
 m:SetAttribute("RTS_LaunchReady",false);m:SetAttribute("RTS_AuditErrorCount",1);m:SetAttribute("RTS_CaveCount",0);m:SetAttribute("RTS_ClimbableRidges",0)
 local g=m.Ground;local origin=g.CFrame*CFrame.new(0,g.Size.Y/2,0)
 local half=g.Size.X/2;local large=half>300
 local palette=palettes[d.Biome];local random=Random.new(34000+d.Route)
 local roots,plots,bridges,water={},{},{},{}
 for _,o in m:GetDescendants()do
  local kind=o:GetAttribute("RTS_MapObjectType")
  if kind=="Castle"and o:IsA("Model")then roots[#roots+1]={Position=origin:PointToObjectSpace(o:GetPivot().Position),Model=o}
  elseif kind=="FarmPlot"and o:IsA("BasePart")then plots[#plots+1]=origin:PointToObjectSpace(o.Position)
  elseif kind=="Water"and o:IsA("BasePart")then water[#water+1]=o
  end
  if o:IsA("BasePart")and o:GetAttribute("RTS_BridgeWalkable")then bridges[#bridges+1]={Position=origin:PointToObjectSpace(o.Position),Width=math.min(o.Size.X,o.Size.Z),Part=o}end
 end
 local static=m.Static
 for _,o in static:GetChildren()do
  local keep=o:GetAttribute("RTS_MapObjectType")=="Castle"or o:GetAttribute("RTS_MapObjectType")=="Water"or o:GetAttribute("RTS_MapObjectType")=="Bridge"
  if not keep then for _,p in o:GetDescendants()do if p:IsA("BasePart")and p:GetAttribute("RTS_BridgeWalkable")then keep=true;break end end end
  if not keep then o:Destroy()end
 end
 g.Color=palette.Grass;g.Material=d.Biome=="Snow"and Enum.Material.Snow or Enum.Material.Grass;Materials.apply(g,"Map")
 local landscape=Instance.new("Folder");landscape.Name="LivingLandscape34";landscape.Parent=static
 local features,routes,clearings={},{},{}
 local created=0
 local function folder(name)local f=Instance.new("Folder");f.Name=name;f.Parent=landscape;return f end
 local function part(parent,name,size,cf,mat,color,collide,class)
  local p=Instance.new(class or"Part");p.Name=name;p.Size=size;p.CFrame=origin*cf;p.Material=mat;p.Color=color;p.Anchored=true;p.CanCollide=collide==true;p.CanTouch=false;p.CanQuery=collide==true;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
  Materials.apply(p,"Map");p.Parent=parent;created+=1;return p
 end
 local function surface(p) p:SetAttribute("RTS_WalkSurface",true);p:SetAttribute("RTS_NoBuild",true);return p end
 local function safe(x,z,r)
  if math.abs(x)+r>half-12 or math.abs(z)+r>half-12 then return false end
  for _,root in roots do if dist(x,z,root.Position)<42+r then return false end end
  for _,p in plots do if dist(x,z,p)<12+r then return false end end
  for _,p in bridges do if math.abs(x)<math.abs(p.Part.Size.X/2)+22 and math.abs(z-p.Position.Z)<p.Width/2+10+r then return false end end
  for _,river in water do local v=river.CFrame:PointToObjectSpace(origin:PointToWorldSpace(Vector3.new(x,0,z)));if math.abs(v.X)<river.Size.X/2+r and math.abs(v.Z)<river.Size.Z/2+r then return false end end
  return true
 end
 local function safeBox(x,z,hx,hz)
  if math.abs(x)+hx>half-12 or math.abs(z)+hz>half-12 then return false end
  local function close(p,r)local dx=math.max(0,math.abs(x-p.X)-hx);local dz=math.max(0,math.abs(z-p.Z)-hz);return dx*dx+dz*dz<r*r end
  for _,root in roots do if close(root.Position,35)then return false end end
  for _,p in plots do if close(p,12)then return false end end
  for _,river in water do local v=origin:PointToObjectSpace(river.Position);if math.abs(x-v.X)<hx+river.Size.X/2+6 and math.abs(z-v.Z)<hz+river.Size.Z/2 then return false end end
  return true
 end
 local groundY=g.Position.Y+g.Size.Y/2
 local paths=folder("WindingTracks")
 local function path(points,width)
  for i=1,#points-1 do
   local a,b=points[i],points[i+1];local delta=b-a
   if delta.Magnitude>.1 then
    local p=part(paths,"WornTrack",Vector3.new(width,.09,delta.Magnitude+.5),CFrame.lookAt((a+b)/2,b),Enum.Material.Ground,palette.Path,false)
    p.Color=palette.Path:Lerp(C(232,224,199),.55)
    p:SetAttribute("RTS_MapObjectType","Road");routes[#routes+1]={a,b,width/2+5}
   end
  end
 end
 local function curved(a,b,bend,width)
  local delta=b-a;local side=Vector3.new(-delta.Z,0,delta.X).Unit
  local control=(a+b)/2+side*bend;local points={}
  for i=0,12 do local t=i/12;points[#points+1]=a*(1-t)^2+control*2*(1-t)*t+b*t*t end
  path(points,width)
 end
 local function point(x,z,y)return Vector3.new(x,y or .08,z)end
 for _,root in roots do
  local p=root.Position;local side=p.X<0 and-1 or 1;local a=point(p.X-side*32,p.Z)
  if #bridges>0 then
   local sorted=table.clone(bridges);table.sort(sorted,function(u,v)return math.abs(u.Position.Z-p.Z)<math.abs(v.Position.Z-p.Z)end)
   for i=1,math.min(2,#sorted)do local b=sorted[i];local shore=point(side*(b.Part.Size.X/2+9),b.Position.Z)
    curved(a,shore,side*(i==1 and 20 or-26)*(1+(d.Route%4)*.15),i==1 and 10 or 8)
   end
  else
   curved(a,point(side*38,p.Z+(d.Route%2==0 and 35 or-35)),side*(20+d.Route%5*5),10)
  end
 end
 if #water==0 then
  curved(point(-half*.58,-half*.59),point(half*.58,-half*.59),18+d.Route%4*7,13)
  curved(point(-half*.58,half*.59),point(half*.58,half*.59),-18-d.Route%3*9,13)
 end
 for _,side in {-1,1}do
  local zs={};local x=0
  for _,root in roots do if root.Position.X*side>0 then zs[#zs+1]=root.Position.Z;x=math.max(x,math.abs(root.Position.X))end end
  table.sort(zs)
  if #zs>1 then
   local pts={};for i,z in zs do pts[#pts+1]=point(side*(x+35),z);if i<#zs then pts[#pts+1]=point(side*(x+42), (z+zs[i+1])/2)end end;path(pts,12)
  end
 end
 local function rock(parent,name,size,cf,collide)
  local p=part(parent,name,size,cf,Enum.Material.Slate,palette.Rock,collide);if collide then p:SetAttribute("RTS_BlocksGroundUnits",true)end;return p
 end
 local hills=folder("ClimbableRidges")
 local function crag(parent,name,width,height,length,cf,material,color)
  local a=part(nil,name,Vector3.new(width*.72,height,length),cf,material,color,true)
  local b=part(nil,name,Vector3.new(width,height,length*.68),cf*CFrame.new(0,0,length*.025)*CFrame.Angles(0,.06,0),material,color,true)
  local c=part(nil,name,Vector3.new(width*.87,height,length*.86),cf*CFrame.new(width*.025,0,0)*CFrame.Angles(0,-.08,0),material,color,true)
  local ok,result=pcall(function()return game:GetService("GeometryService"):UnionAsync(a,{b,c},{SplitApart=false,CollisionFidelity=Enum.CollisionFidelity.PreciseConvexDecomposition})end)
  if not ok or not result or not result[1]then a:Destroy();b:Destroy();c:Destroy();error("Landscape solid modelling failed: "..tostring(result))end
  local p=result[1];p.Name=name;p.Anchored=true;p.CanCollide=true;p.CanQuery=true;p.CanTouch=false;p.Material=material;p.Color=color;p.MaterialVariant=a.MaterialVariant;p.Parent=parent
  a:Destroy();b:Destroy();c:Destroy();return p
 end
 local function ridge(x,z,height,cave,yaw,index)
  local bodyWidth=cave and 66 or 58;local length=large and 84 or 64
  local cf=CFrame.new(x,0,z)*CFrame.Angles(0,yaw,0)
  local model=Instance.new("Model");model.Name=cave and"HollowRidge"or"GrasslandBluff";model:SetAttribute("RTS_MapObjectType",cave and"Cave"or"Ridge");model:SetAttribute("RTS_LandmarkName",d.Landmark);model.Parent=hills
  if cave then
   for _,side in {-1,1}do rock(model,"TunnelWall",Vector3.new(12,height,length),cf*CFrame.new(side*27,height/2,0),true)end
   local roof=surface(crag(model,"CaveRoof",bodyWidth,4,length,cf*CFrame.new(0,height-2,0),Enum.Material.Slate,palette.Rock));roof:SetAttribute("RTS_CaveRoof",true)
   for _,endSign in {-1,1}do
    for _,s in {-1,1}do local collision=rock(model,"BrokenPortal",Vector3.new(7,height-3,8),cf*CFrame.new(s*24,(height-3)/2,endSign*(length/2+2))*CFrame.Angles(0,s*.1,s*.08),true);collision.Transparency=1 end
    for i=0,6 do
     local angle=.08+i/6*(math.pi-.16)
     local face=rock(model,"FracturedCaveMouth",Vector3.new(10+(i%2)*3,8+(i%3),12),cf*CFrame.new(math.cos(angle)*26,4+math.sin(angle)*(height-9),endSign*(length/2+3))*CFrame.Angles(0,endSign*(i%2)*.11,(angle-math.pi/2)*.25),false)
     if i>=2 and i<=4 then face:SetAttribute("RTS_CaveRoof",true)end
    end
    local entry=part(model,"TunnelEntrance",Vector3.new(34,.13,10),cf*CFrame.new(0,.08,endSign*(length/2+9)),Enum.Material.Ground,palette.Path,false)
    entry:SetAttribute("RTS_TunnelEntrance",true)
    local lamp=part(model,"PassageLantern",Vector3.new(.6,1,.6),cf*CFrame.new(18,7,endSign*(length/2-5)),Enum.Material.Neon,C(235,182,95),false)
    local light=Instance.new("PointLight");light.Color=C(255,211,139);light.Range=22;light.Brightness=.55;light.Parent=lamp
   end
   part(model,"CaveTrail",Vector3.new(27,.1,length+20),cf*CFrame.new(0,.07,0),Enum.Material.Ground,palette.Path:Lerp(C(85,82,69),.2),false)
   local zone=part(model,"CaveCutawayZone",Vector3.new(42,height-5,length+20),cf*CFrame.new(0,(height-5)/2,0),Enum.Material.SmoothPlastic,palette.Rock,false);zone.Transparency=1;zone:SetAttribute("RTS_CaveZone",true)
   m:SetAttribute("RTS_CaveCount",(m:GetAttribute("RTS_CaveCount")or 0)+1)
  else
   local core=crag(model,"BluffCore",bodyWidth,height,length,cf*CFrame.new(0,height/2,0),Enum.Material.Slate,palette.Rock)
  end
  local top=surface(crag(model,"GrassyCrest",bodyWidth+.5,.7,length+.5,cf*CFrame.new(0,height+.35,0),d.Biome=="Snow"and Enum.Material.Snow or Enum.Material.Grass,palette.Grass))
  if cave then top:SetAttribute("RTS_CaveRoof",true)end
  local run=height*2.5;local rampWidth=large and 30 or 26
  local rampSides=yaw~=0 and{-1,1}or{math.sign(x)}
  for _,side in rampSides do
   -- Wedge local positive Z is its tall end. Look towards the low end.
   local high=cf:PointToWorldSpace(Vector3.new(side*(bodyWidth/2-.2),height,0))
   local low=cf:PointToWorldSpace(Vector3.new(side*(bodyWidth/2+run-.2),0,0))
   local mid=Vector3.new((high.X+low.X)/2,height/2,(high.Z+low.Z)/2)
   local ramp=surface(part(model,"BroadRamp",Vector3.new(rampWidth,height,run),CFrame.lookAt(mid,Vector3.new(low.X,mid.Y,low.Z)),d.Biome=="Snow"and Enum.Material.Snow or Enum.Material.Grass,palette.Grass,true,"WedgePart"))
   ramp:SetAttribute("RTS_Ramp",true)
   local highMark=part(model,"CrestArrival",Vector3.new(2,.2,2),CFrame.new(high+cf.RightVector*(-side*7)+Vector3.new(0,.8,0)),Enum.Material.SmoothPlastic,palette.Grass,false);highMark.Transparency=1;highMark:SetAttribute("RTS_NavigationProbe",true)
   local lowMark=part(model,"RampApproach",Vector3.new(2,.2,2),CFrame.new(low+cf.RightVector*side*7+Vector3.new(0,.1,0)),Enum.Material.SmoothPlastic,palette.Grass,false);lowMark.Transparency=1
  end
  for _,s in {-1,1}do
   for i=1,3 do
    local ledge=rock(model,"WeatheredFace",Vector3.new(7,height*.4,18),cf*CFrame.new(s*(bodyWidth/2+1),height*.35,-length/2+i*length/4)*CFrame.Angles(0,s*.08,0),false)
    if cave then ledge:SetAttribute("RTS_CaveRoof",true)end
   end
  end
  features[#features+1]={CF=cf,Width=bodyWidth,Length=length,Height=height,Run=run,Yaw=yaw}
  m:SetAttribute("RTS_ClimbableRidges",(m:GetAttribute("RTS_ClimbableRidges")or 0)+1)
 end
 -- Reserve original starting economies. Hills fit between bases or beyond the home fields.
 local mode=m:GetAttribute("RTS_GameMode");local riverHalf=0
 for _,w in water do riverHalf=math.max(riverHalf,w.Size.X/2)end
 local xs=math.max(riverHalf+48,large and 112 or 92)
 local function fitsRidge(x,z,height,yaw)
  local cf=CFrame.new(x,0,z)*CFrame.Angles(0,yaw,0)
  local len=large and 84 or 64;local width=d.Cave and 66 or 58
  local hx,hz=yaw~=0 and len/2+3 or width/2+3,yaw~=0 and width/2+3 or len/2+3
  if not safeBox(x,z,hx,hz)then return false end
  local run=height*2.5
  for _,side in yaw~=0 and{-1,1}or{math.sign(x)}do
   local p=cf:PointToWorldSpace(Vector3.new(side*(width/2+run/2),0,0))
   local rx,rz=yaw~=0 and(large and 17 or 15)or run/2+2,yaw~=0 and run/2+2 or(large and 17 or 15)
   if not safeBox(p.X,p.Z,rx,rz)then return false end
  end
  return true
 end
 local requested=mode=="1v1"and{half*.61,-half*.61}or mode=="2v2"and{0}or{-114,114}
 local made=0
 for _,z0 in requested do
  local height=d.Height;local yaw=mode=="1v1"and math.pi/2 or 0
  local found,foundX
  for _,extraX in {0,18,36,54,72,90,108,126}do
   for _,dz in {0,12,-12,24,-24,36,-36,48,-48}do
    local z=z0+dz;local candidateX=xs+extraX
    if fitsRidge(candidateX,z,height,yaw)and fitsRidge(-candidateX,z,height,yaw)then found=z;foundX=candidateX;break end
   end
   if found then break end
  end
  if found then
   for _,side in {-1,1}do ridge(side*foundX,found,height,d.Cave and made==0,yaw,made)end
   made+=1
  end
  task.wait()
 end
 -- If a crowded field layout prevents a large ridge, fit a lower terrace in the outer commons.
 if made==0 then
  for _,z in {half*.65,-half*.65,0}do
   if safeBox(xs,z,32,50)and safeBox(-xs,z,32,50)then for _,side in {-1,1}do ridge(side*xs,z,8,false,math.pi/2,1)end;made=1;break end
  end
 end
 if #water==0 and(name=="BriarHollow"or name=="OakheartBasin"or name=="BrokenMarch")and safeBox(0,0,36,34+d.Height*2.5)then
  ridge(0,0,d.Height+4,true,math.pi/2,99);made+=1
 end
 assert(made>0,"No fair terrain site fits "..name)
 assert(not d.Cave or(m:GetAttribute("RTS_CaveCount")or 0)>0,"Cave design needs a usable passage: "..name)
 local forest=folder("Woodlands");local planted={}
 local function featureClear(x,z,r)
  for _,f in features do
   local p=f.CF:PointToObjectSpace(point(x,z))
   local hx=f.Width/2+f.Run+8;local hz=f.Length/2+12
   if math.abs(p.X)<hx+r and math.abs(p.Z)<hz+r then return false end
  end
  return true
 end
 local function tree(x,z,scale,seed)
  if not safe(x,z,5)or not featureClear(x,z,6)then return false end
  for _,route in routes do if segDistance(x,z,route[1],route[2])<route[3]+4 then return false end end
  for _,p in planted do if dist(x,z,p)<7 then return false end end
  planted[#planted+1]=Vector3.new(x,0,z)
  local model=Instance.new("Model");model.Name=(d.Biome=="Snow"or d.Biome=="Highland"or d.Biome=="Lake")and"Pine"or"Oak";model:SetAttribute("RTS_MapObjectType","Tree")
  local trunk=part(model,"Trunk",Vector3.new(1.8*scale,10*scale,1.8*scale),CFrame.new(x,5*scale,z)*CFrame.Angles(0,seed*.6,.04*math.sin(seed)),Enum.Material.Wood,C(111,86,60),true)
  local pine=d.Biome=="Snow"or d.Biome=="Highland"or d.Biome=="Lake"or d.Biome=="Ash"
  if pine then
   for tier=1,3 do local w=(15-tier*2.3)*scale
    local crown=part(model,"Canopy",Vector3.new(w,6*scale,w),CFrame.new(x,(7+tier*3.3)*scale,z)*CFrame.Angles(0,tier*.8+seed,0),Enum.Material.SmoothPlastic,palette.Leaf:Lerp(C(245,249,224),.60+tier*.015),false)
    crown:SetAttribute("RTS_Foliage",true)
   end
   if d.Biome=="Snow"then local snow=part(model,"SnowCap",Vector3.new(6,1.4,6)*scale,CFrame.new(x,17.3*scale,z),Enum.Material.Snow,C(232,241,242),false);snow:SetAttribute("RTS_Foliage",true)end
  else
   for i=1,3 do
    local angle=seed+i*2.1;local crown=part(model,"Canopy",Vector3.new(11+i%2*2,8,10)*scale,CFrame.new(x+math.cos(angle)*3*scale,(12+i%2*2)*scale,z+math.sin(angle)*3*scale)*CFrame.Angles(0,angle,0),Enum.Material.SmoothPlastic,palette.Leaf:Lerp(C(245,249,224),.60+.025*(i%3)),false)
    crown.Shape=Enum.PartType.Ball;crown:SetAttribute("RTS_Foliage",true)
   end
   part(model,"Branch",Vector3.new(.9,6,.9)*scale,CFrame.new(x+2*scale,9*scale,z)*CFrame.Angles(0,seed,-.7),Enum.Material.Wood,C(111,86,60),false)
  end
  model.Parent=forest;return true
 end
 local trees=0;local target=d.Forest+(large and 14 or 0)
 -- Paired irregular groves have matching collision and access on both sides.
 for cluster=1,12 do
  if trees>=target then break end
  local z=(-half*.78)+(cluster-1)/11*half*1.56
  local cx=random:NextNumber(riverHalf+38,half-38)
  z+=random:NextNumber(-15,15)
  if cluster%4==0 then cx=half-48 end
  for n=1,16 do
   local angle=random:NextNumber(0,math.pi*2);local radius=math.sqrt(random:NextNumber())*(cluster%2==0 and 35 or 27)
   local x=cx+math.cos(angle)*radius;local zz=z+math.sin(angle)*radius
   local scale=random:NextNumber(.85,1.3)
   if tree(x,zz,scale,n+cluster)then tree(-x,zz,scale,n+cluster);trees+=2 end
   if trees>=target then break end
  end
  if cluster%2==0 then task.wait()end
 end
 local landmarks=folder("Landmarks")
 local function landmark(side)
  local cx=side*(riverHalf+26);local z=(d.Route%2==0 and-1 or 1)*half*.84
  if not safe(cx,z,14)then return end
  if d.Landmark=="standing"then
   for i=1,5 do local a=i/5*math.pi*2;rock(landmarks,"CrownStone",Vector3.new(3,5+i%3,3),CFrame.new(cx+math.cos(a)*10,2.5+i%3*.5,z+math.sin(a)*10)*CFrame.Angles(0,a,.08*math.sin(i)),false)end
  elseif d.Landmark=="elder"then
   part(landmarks,"ElderTrunk",Vector3.new(4,16,4),CFrame.new(cx,8,z),Enum.Material.Wood,C(109,86,59),false)
   for i=1,5 do local a=i/5*math.pi*2;local leaf=part(landmarks,"ElderCrown",Vector3.new(15,10,15),CFrame.new(cx+math.cos(a)*5,17+i%2*2,z+math.sin(a)*5),Enum.Material.SmoothPlastic,palette.Leaf:Lerp(C(245,249,224),.60),false);leaf.Shape=Enum.PartType.Ball;leaf:SetAttribute("RTS_Foliage",true)end
   for _,s in {-1,1}do part(landmarks,"ElderRoot",Vector3.new(8,1,2),CFrame.new(cx+s*4,.5,z+s*2)*CFrame.Angles(0,s*.5,0),Enum.Material.Wood,C(109,86,59),false)end
  elseif d.Landmark=="fen"or d.Landmark=="oasis"then
   local puddle=part(landmarks,"ShallowPool",Vector3.new(25,.12,19),CFrame.new(cx,.07,z),Enum.Material.Glass,C(78,114,107),false);puddle.Transparency=.3;puddle.Shape=Enum.PartType.Cylinder;puddle.CFrame=origin*CFrame.new(cx,.06,z)*CFrame.Angles(0,0,math.pi/2);puddle.Size=Vector3.new(.1,25,19)
   for i=1,8 do local a=i/8*math.pi*2;part(landmarks,"MarshReed",Vector3.new(.4,3+i%3,.4),CFrame.new(cx+math.cos(a)*13,1.5+i%3*.5,z+math.sin(a)*10)*CFrame.Angles(0,0,.12),Enum.Material.Grass,palette.Leaf,false)end
  elseif d.Landmark=="frozen"then
   for i=1,4 do rock(landmarks,"IceNeedle",Vector3.new(3,6+i*2,3),CFrame.new(cx-10+i*4,3+i,z)*CFrame.Angles(0,0,(i-2)*.08),false).Material=Enum.Material.Ice end
  elseif d.Landmark=="mill"then
   part(landmarks,"MillFoundation",Vector3.new(18,.4,16),CFrame.new(cx,.2,z),Enum.Material.Cobblestone,palette.Rock,false)
   for _,dx in {-6,6}do part(landmarks,"MillTimber",Vector3.new(1.2,10,1.2),CFrame.new(cx+dx,5,z),Enum.Material.WoodPlanks,C(121,91,59),false)end
   part(landmarks,"MillLoft",Vector3.new(16,2,14),CFrame.new(cx,9,z),Enum.Material.WoodPlanks,C(134,103,67),false)
   for _,angle in {math.pi/4,-math.pi/4}do part(landmarks,"WindSail",Vector3.new(23,.8,1.3),CFrame.new(cx,14,z-8)*CFrame.Angles(0,0,angle),Enum.Material.WoodPlanks,C(197,176,130),false)end
  elseif d.Landmark=="wreck"or d.Landmark=="harbor"then
   local cf=CFrame.new(cx,0,z)*CFrame.Angles(0,side*.3,0)
   part(landmarks,"GroundedHull",Vector3.new(11,3,24),cf*CFrame.new(0,1.5,0),Enum.Material.WoodPlanks,C(117,91,65),false)
   for _,s in {-1,1}do part(landmarks,"BrokenHullRib",Vector3.new(.7,4,25),cf*CFrame.new(s*5,3,0)*CFrame.Angles(0,0,s*.15),Enum.Material.WoodPlanks,C(140,114,82),false)end
   part(landmarks,"BrokenMast",Vector3.new(1,13,1),cf*CFrame.new(0,8,0)*CFrame.Angles(.1,0,.2),Enum.Material.Wood,C(143,116,80),false)
  else
   for _,dx in {-9,9}do
    rock(landmarks,"BrokenWatchPier",Vector3.new(4,12,5),CFrame.new(cx+dx,6,z),false)
    rock(landmarks,"WeatheredCapital",Vector3.new(6,1.3,7),CFrame.new(cx+dx,12,z),false)
   end
   rock(landmarks,"RuinedArch",Vector3.new(23,2.6,5),CFrame.new(cx,13,z),false)
   if d.Landmark=="mine"then for _,dy in {2,5,8}do part(landmarks,"CopperSeam",Vector3.new(.2,.6,5),CFrame.new(cx-11.1,dy,z),Enum.Material.Metal,C(173,111,58),false)end end
   if d.Landmark=="beacon"then local fire=part(landmarks,"BeaconBowl",Vector3.new(4,1,4),CFrame.new(cx,14.7,z),Enum.Material.Metal,C(86,81,69),false);local flame=Instance.new("Fire");flame.Size=2;flame.Heat=0;flame.Color=C(235,163,77);flame.Parent=fire end
  end
 end
 landmark(-1);landmark(1)
 if d.Landmark=="abbey"and #water==0 then
  for _,z in {-31,31}do for _,x in {-24,24}do rock(landmarks,"CloisterWall",Vector3.new(24,9,4),CFrame.new(x,4.5,z),false)end end
  for _,x in {-38,38}do for _,z in {-18,18}do rock(landmarks,"CloisterPillar",Vector3.new(4,12,4),CFrame.new(x,6,z),false)end;rock(landmarks,"OpenCloisterArch",Vector3.new(4,2,42),CFrame.new(x,12,0),false)end
  part(landmarks,"AbbeyMosaic",Vector3.new(58,.12,46),CFrame.new(0,.08,0),Enum.Material.Cobblestone,palette.Rock,false)
 end
 local edge=folder("DistantHeadlands")
 local sea=part(edge,"DistantSea",Vector3.new(2400,.3,2400),CFrame.new(0,-8,0),Enum.Material.Glass,C(83,139,161),false);sea.Transparency=.15;sea:SetAttribute("RTS_ArtMaterial","Water")
 require(game.ReplicatedStorage.RTS.RTSArtStyle).water(sea);sea.Color=C(106,143,165);sea.Transparency=.12
 for side=1,4 do for i=1,18 do
  local along=-half+(i-.5)*half*2/18;local x,z
  if side==1 then x,z=along,-half-5 elseif side==2 then x,z=along,half+5 elseif side==3 then x,z=-half-5,along else x,z=half+5,along end
  local h=10+(i%4)*2.5
  rock(edge,"SeaCliff",side<=2 and Vector3.new(half*2/18+6,h,18)or Vector3.new(18,h,half*2/18+6),CFrame.new(x,-h/2+.5,z)*CFrame.Angles(0,.07*math.sin(i),0),false)
 end end
 for i=1,28 do
  local angle=i/28*math.pi*2;local radius=half+15+random:NextNumber(0,18)
  local x,z=math.cos(angle)*radius,math.sin(angle)*radius
  if math.abs(x)>half+6 or math.abs(z)>half+6 then
   local h=random:NextNumber(8,21);rock(edge,"BrokenHeadland",Vector3.new(random:NextNumber(28,52),h,random:NextNumber(22,42)),CFrame.new(x,h/2-3,z)*CFrame.Angles(0,angle*.4,0),false)
  end
 end
 local detail=folder("Understory")
 for i=1,70 do
  local x,z=random:NextNumber(40,half-20),random:NextNumber(-half+20,half-20)
  if safe(x,z,4)and featureClear(x,z,4)then
   local onRoute=false;for _,r in routes do if segDistance(x,z,r[1],r[2])<r[3]+2 then onRoute=true;break end end
   if not onRoute then for _,side in {-1,1}do
    local p=part(detail,"Heather",Vector3.new(3,.8,3),CFrame.new(side*x,.4,z)*CFrame.Angles(0,i*.5,0),Enum.Material.Grass,palette.Leaf:Lerp(palette.Grass,.55),false)
    if i%7==0 then p.Color=C(150,141,163);p.Name="Wildflowers"end
   end end
  end
 end
 for _,root in roots do
  local cf=root.Model:GetPivot()
  for _,o in root.Model:GetDescendants()do if o:IsA("BasePart")and(o.Name:lower():find("banner")or o.Name:lower():find("flag"))then o:SetAttribute("RTS_WindCloth",true)end end
 end
 m:SetAttribute("RTS_LivingLandscape",34);m:SetAttribute("RTS_MapFormatVersion","10.2.34");m:SetAttribute("RTS_Description",d.Story);m:SetAttribute("RTS_TacticalIdentity",d.Story);m:SetAttribute("RTS_Biome",d.Biome)
 m:SetAttribute("RTS_ForestTrees",trees);local tallest=0;for _,f in features do tallest=math.max(tallest,f.Height)end;m:SetAttribute("RTS_TerrainHeight",tallest);m:SetAttribute("RTS_LaunchReady",true);m:SetAttribute("RTS_AuditErrorCount",0)
 task.wait()
 return {Name=name,Trees=trees,Ridges=m:GetAttribute("RTS_ClimbableRidges"),Caves=m:GetAttribute("RTS_CaveCount")or 0,AddedParts=created,Descendants=#m:GetDescendants(),Description=d.Story}
end
return Pack