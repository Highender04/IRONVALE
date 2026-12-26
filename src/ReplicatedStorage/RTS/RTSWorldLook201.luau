-- RTSWorldLook201 (client): the one owner of the world look.
-- Battlefield, lobby and horizon share one stud-voxel grid (4-stud steps, studs on top faces) and one palette,
-- a touch less saturated than the units. Replaces the stacked restyle passes RTSHorizon132, RTSScenicWorld135,
-- RTSTerrainPresentation140, RTSConnectedLandscape154 (runtime use) and RTSStudHorizon189.
-- Visual only: authored parts change only Color, Material, MaterialVariant, Reflectance, TopSurface and texture
-- visibility (original friction kept through CustomPhysicalProperties). Every part made here is anchored with
-- CanCollide, CanQuery and CanTouch off, so collision, navigation tags and gameplay queries never change.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local RTS=script.Parent
local Environment=require(RTS:WaitForChild("RTSEnvironment134"))
local Profiles=require(RTS:WaitForChild("RTSLandscapeProfiles158"))
local facet=require(RTS:WaitForChild("RTSFacet30"))
local Rock=require(RTS:WaitForChild("RTSStudRock33"))
local W={}
local rgb=Color3.fromRGB
local V3=Vector3.new
local STEP=4 -- vertical grid step of all generated land

-- Palette ---------------------------------------------------------------------------------------------------
local function desat(c)local h,s,v=c:ToHSV();return Color3.fromHSV(h,s*.86,v)end
local BASE={
 Grass={rgb(98,134,70),rgb(90,125,66)},Earth=rgb(126,99,74),Road=rgb(146,121,90),
 -- Stone: warm rock, darker than the grass caps so terraces read as cliffs
 Stone={rgb(92,86,80),rgb(110,102,94),rgb(128,120,110)},Sand=rgb(198,179,136),Snow=rgb(228,233,238),
 Water=rgb(62,116,142),Shore=rgb(178,160,118),Edge=rgb(96,88,80),
}
local OVERRIDE={
 Default={},
 Pine={Grass={rgb(80,116,66),rgb(74,108,62)}},
 Coast={Grass={rgb(128,140,86),rgb(120,132,80)},Sand=rgb(206,190,146),Water=rgb(62,124,146)},
 Snow={Grass={rgb(222,228,234),rgb(212,220,228)},Earth=rgb(150,156,164),Road=rgb(166,170,178),
  Stone={rgb(106,114,126),rgb(126,134,146),rgb(150,158,170)},Water=rgb(70,116,146),Shore=rgb(160,168,176),Edge=rgb(98,104,114)},
 Ash={Grass={rgb(104,102,82),rgb(96,94,76)},Earth=rgb(72,66,62),Road=rgb(96,90,86),
  Stone={rgb(78,74,72),rgb(96,90,86),rgb(116,108,100)},Sand=rgb(120,112,100),Water=rgb(52,78,92),Shore=rgb(92,86,80),Edge=rgb(60,56,54)},
 Desert={Grass={rgb(150,146,92),rgb(140,136,86)},Earth=rgb(170,138,100),Road=rgb(186,160,120),
  Stone={rgb(150,120,90),rgb(172,140,104),rgb(190,160,120)},Sand=rgb(206,182,134)},
}
-- the Hilltop Keep lobby: a dry steppe under snowy mountains
OVERRIDE.Keep={Grass={rgb(124,119,76),rgb(114,111,72)},Earth=rgb(112,92,70),Stone={rgb(92,88,82),rgb(92,94,102),rgb(106,110,122)},Snow=rgb(222,229,238)}
W.Palettes={}
for key,over in OVERRIDE do
 local p={}
 for k,v in BASE do
  local x=over[k]or v
  if typeof(x)=="table"then local t={};for i,c in x do t[i]=desat(c)end;p[k]=t else p[k]=desat(x)end
 end
 W.Palettes[key]=p
end
for key in Environment.Profiles do assert(W.Palettes[key],"RTSWorldLook201: no palette for biome "..key)end
function W.palette(key)return W.Palettes[key]or W.Palettes.Default end
local function jitter(c,pos,amount)
 local h=math.abs(math.floor(pos.X*7.13+pos.Y*3.71+pos.Z*11.37))
 local j=1+((h%7)/6-.5)*amount
 return Color3.new(math.min(c.R*j,1),math.min(c.G*j,1),math.min(c.B*j,1))
end

-- Classification of authored parts --------------------------------------------------------------------------
local CLASS={Slate="Rock",Rock="Rock",Basalt="Rock",Granite="Rock",Limestone="Rock",Concrete="Rock",Marble="Rock",
 Brick="Rock",Pebble="Rock",CrackedLava="Rock",Grass="Grass",LeafyGrass="Grass",Ground="Earth",Mud="Earth",
 Sand="Sand",Sandstone="Sand",Cobblestone="Road",Pavement="Road",Snow="Snow",Ice="Snow",Glacier="Snow"}
local function liquid(p)
 local l=tostring(p:GetAttribute("RTS_LiquidType63")or""):lower()
 return p:GetAttribute("RTS_Lava63")or l:find("lava")or l:find("acid")or l:find("poison")
end
local function excluded(p,root)
 local a=p.Parent
 while a and a~=root do
  local k=a:GetAttribute("RTS_MapObjectType")
  if k=="Castle"or k=="Tree"or a:GetAttribute("RTS_BuildingType")or a:GetAttribute("RTS_StudArt189")or a:GetAttribute("RTS_ImportedTree73")
   or a:GetAttribute("RTS_ArtistAsset95")or a:GetAttribute("RTS_TreeArt73")or a.Name=="Markers"or a.Name=="FarmSpots"then return true end
  a=a.Parent
 end
end
local function protected(p,root,battle)
 local a=p
 while a do
  if a:GetAttribute("RTS_ArtPreserveMaterials135")==true then return true end
  -- Workshop author-painted surfaces keep their paint; the stud-map passes tagged theirs RTS_WarTable190.
  if a:GetAttribute("RTS_SurfaceOverride70")==true and not(battle and a:GetAttribute("RTS_WarTable190"))then return true end
  if a==root then break end
  a=a.Parent
 end
end
local function walk(p,root)
 local k=p:GetAttribute("RTS_MapObjectType")
 return p==root:FindFirstChild("Ground")or k=="Ground"or k=="Road"or p:GetAttribute("RTS_WalkSurface")==true
end
-- Returns "Water", a ground class (Grass/Earth/Rock/Sand/Road/Snow) or nil for parts the look leaves alone.
function W.classify(p,root,battle)
 if not p:IsA("BasePart")or p:IsA("MeshPart")or p:IsA("PartOperation")or p.Transparency>=.95 then return end
 local kind=p:GetAttribute("RTS_MapObjectType")
 if kind=="FarmPlot"or p:GetAttribute("RTS_ObjectType")=="FarmSpot"or kind=="PlayerSpawn"then return end
 if kind=="Water"then if not liquid(p)then return "Water"end;return end
 if liquid(p)or excluded(p,root)or protected(p,root,battle)then return end
 if p:GetAttribute("RTS_MountainMaterial71")or p:GetAttribute("RTS_MountainMaterial72")then return "Rock"end
 local class=CLASS[p.Material.Name]
 if not class and(p.Material==Enum.Material.Plastic or p.Material==Enum.Material.SmoothPlastic)and(battle and p:GetAttribute("RTS_WarTable190")or walk(p,root))then
  local h,s,v=p.Color:ToHSV()
  if s<.12 and v>.8 then class="Snow"
  elseif p.Color.G>p.Color.R*1.1 and p.Color.G>p.Color.B*1.1 then class="Grass"
  elseif s<.22 then class="Rock"
  elseif p.Color.R>p.Color.B*1.2 then class=v>.68 and"Sand"or"Earth"end
 end
 if not class then return end
 if kind=="Road"then return "Road"end
 -- stone you walk on is floor, not cliff
 if class=="Rock"and walk(p,root)then return "Earth"end
 return class
end

-- Shared helpers --------------------------------------------------------------------------------------------
local function cosmetic(parent,name,size,cf,color,studs)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color
 p.Material=Enum.Material.Plastic;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
 p.TopSurface=studs and Enum.SurfaceType.Studs or Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p:SetAttribute("RTS_DecorativeOnly140",true);p.Parent=parent
 return p
end
W.cosmetic=cosmetic
local function localBounds(frame,part)
 local cf=frame:ToObjectSpace(part.CFrame);local s=part.Size*.5
 local x=math.abs(cf.RightVector.X)*s.X+math.abs(cf.UpVector.X)*s.Y+math.abs(cf.LookVector.X)*s.Z
 local z=math.abs(cf.RightVector.Z)*s.X+math.abs(cf.UpVector.Z)*s.Y+math.abs(cf.LookVector.Z)*s.Z
 local y=math.abs(cf.RightVector.Y)*s.X+math.abs(cf.UpVector.Y)*s.Y+math.abs(cf.LookVector.Y)*s.Z
 return{cf.X-x,cf.X+x,cf.Z-z,cf.Z+z},cf.Y+y
end
local function smooth(a,b,x)local t=math.clamp((x-a)/(b-a),0,1);return t*t*(3-2*t)end

-- Battlefield and lobby surfaces ----------------------------------------------------------------------------
local function remember(st,p)
 if st.Saved[p]then return end
 st.Saved[p]={Color=p.Color,Material=p.Material,MaterialVariant=p.MaterialVariant,Reflectance=p.Reflectance,Transparency=p.Transparency,TopSurface=p.TopSurface}
 -- material is cosmetic here: keep the original friction/density for locally simulated characters
 st.Physics[p]=p.CustomPhysicalProperties or false
 p.CustomPhysicalProperties=p.CurrentPhysicalProperties
 -- photo textures (meadow, cloud shadow, cliff, quiet water) never show on a styled part
 for _,t in p:GetChildren()do if(t:IsA("Texture")or t:IsA("Decal"))and not st.Hidden[t]then st.Hidden[t]=t.Transparency;t.Transparency=1 end end
end
local function band(pal,rel)return pal.Stone[rel<10 and 1 or rel<22 and 2 or 3]end
function W.paint(st,p)
 local class=W.classify(p,st.Root,st.Battle)
 if not class then return end
 local pal=st.Pal
 remember(st,p)
 p.MaterialVariant="";p.Reflectance=0
 local up=p.CFrame.UpVector.Y>.99
 if class=="Water"then
  p.Material=Enum.Material.SmoothPlastic;p.Transparency=0;p.Color=pal.Water;p.TopSurface=Enum.SurfaceType.Smooth
  if up then st.Pools[#st.Pools+1]=p end
  return class
 end
 p.Material=Enum.Material.Plastic
 if up and p.Size.X>=2 and p.Size.Z>=2 then p.TopSurface=Enum.SurfaceType.Studs end
 local top=p.Position.Y+p.Size.Y/2
 if class=="Rock"then
  p.Color=jitter(band(pal,top-st.FieldY),p.Position,.05);st.Rocks[#st.Rocks+1]=p
 elseif class=="Grass"then
  local n=math.noise(p.Position.X/60,p.Position.Z/60,.37)
  p.Color=jitter(pal.Grass[n>.08 and 2 or 1],p.Position,.03);if up then st.Grass[#st.Grass+1]=p end
 elseif class=="Earth"then p.Color=jitter(pal.Earth,p.Position,.05)
 elseif class=="Road"and p.Size.Y>2.5 and not walk(p,st.Root)then p.Color=jitter(pal.Stone[3],p.Position,.14) -- ruins and standing masonry, not paving
 elseif class=="Road"then p.Color=pal.Road;st.Roads[#st.Roads+1]=p
 elseif class=="Sand"then p.Color=jitter(pal.Sand,p.Position,.04)
 elseif class=="Snow"then p.Color=jitter(pal.Snow,p.Position,.02)end
 st.Class[p]=class
 -- pass 229: walkable wedges (ramps, bridge approaches) get studded steps instead of one smooth slope
 if p:IsA("WedgePart")and walk(p,st.Root)and class~="Rock"then st.Ramps[#st.Ramps+1]=p end
 return class
end
-- Rocks: map rock is authored as stacked boxes. Ledges and ridges are redrawn as one studded cliff with uneven ledges, boulders
-- as a few offset studded blocks (RTSStudRock33). The boxes keep their collision and are only hidden locally, and the drawn
-- rock stays on their footprint, so nothing walkable looks blocked.
local BOULDER={["Weathered rock"]=true,GraniteRock=true,["Weathered stone"]=true}
local LEDGE={["Rock shelf"]=true,["Natural ridge"]=true,["Perimeter rock wall"]=true,["Rock outcrop"]=true,["Slate quarry face"]=true,["River bluff"]=true,["Cliff face"]=true,["Broken edge"]=true}
local function crags(st)
 local player=Players.LocalPlayer
 local light=player and(player:GetAttribute("RTS_Quality")=="Low"or require(RTS.RTSInput216).touch())
 st.Light=light
 local folder=Instance.new("Folder");folder.Name="Crags";folder.Parent=st.Folder
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={st.Folder}
 local isRock={}for _,p in st.Rocks do isRock[p]=true end
 local function open(p) -- nothing but rock stands on it
  local from=p.CFrame:PointToWorldSpace(V3(0,p.Size.Y/2,0))+V3(0,8,0)
  local hit=workspace:Raycast(from,V3(0,-8.5,0),params)
  while hit and not isRock[hit.Instance]and hit.Instance.Transparency>=.95 do params:AddToFilter(hit.Instance);hit=workspace:Raycast(from,V3(0,-8.5,0),params)end
  return not hit or isRock[hit.Instance]
 end
 local big,done,area={},{},0
 for i,p in st.Rocks do
  if i%150==0 then task.wait()end
  if not p.Parent then continue end
  if BOULDER[p.Name]then Rock.stone(folder,p.CFrame,p.Size,p.Color,not light);done[p]=true
  elseif LEDGE[p.Name]and p:IsA("Part")and p.CFrame.UpVector.Y>.98 and open(p)then big[#big+1]=p;done[p]=true;area+=p.Size.X*p.Size.Z end
 end
 -- grid over the ledges: a cell is rock when two thirds of it is; it gets coarser until the cliffs fit the part budget
 local key,most=Rock.key,light and 1100 or 2400
 local C,cells,near=math.clamp(math.sqrt(area/most),4,8),nil,nil
 local function inside(p,x,z)local l=p.CFrame:PointToObjectSpace(V3(x,p.Position.Y,z));return math.abs(l.X)<=p.Size.X/2 and math.abs(l.Z)<=p.Size.Z/2 end
 while true do
  cells,near={}, {};local list,count={},0
  for _,p in big do
   local r,l=p.CFrame.RightVector,p.CFrame.LookVector
   local ex=math.abs(r.X)*p.Size.X/2+math.abs(l.X)*p.Size.Z/2;local ez=math.abs(r.Z)*p.Size.X/2+math.abs(l.Z)*p.Size.Z/2
   for i=math.floor((p.Position.X-ex)/C),math.floor((p.Position.X+ex)/C)do for k=math.floor((p.Position.Z-ez)/C),math.floor((p.Position.Z+ez)/C)do
    local q=near[key(i,k)];if not q then q={};near[key(i,k)]=q;list[#list+1]={i,k}end;q[#q+1]=p
   end end
  end
  for n,c in list do
   if n%250==0 then task.wait()end
   local hits,sum,low=0,0,math.huge
   for a=-1,1 do for b=-1,1 do
    local x,z,best=(c[1]+.5+a*.36)*C,(c[2]+.5+b*.36)*C,nil
    for _,p in near[key(c[1],c[2])]do if inside(p,x,z)then low=math.min(low,p.Position.Y-p.Size.Y/2);best=math.max(best or-math.huge,p.Position.Y+p.Size.Y/2)end end
    if best then hits+=1;sum+=best end
   end end
   if hits>=6 then cells[key(c[1],c[2])]={c[1],c[2],sum/hits,low};count+=1 end
  end
  if count<=most or C>13 then break end;C*=1.15
 end
 for _,p in big do -- too thin for the grid: a row of boulders along the box
  local seen=0
  for _,o in{{0,0},{.3,.3},{-.3,.3},{.3,-.3},{-.3,-.3}}do local w=p.CFrame*V3(o[1]*p.Size.X,0,o[2]*p.Size.Z);if cells[key(math.floor(w.X/C),math.floor(w.Z/C))]then seen+=1 end end
  if seen<3 then
   local s=p.Size;local alongX=s.X>=s.Z;local long,short=math.max(s.X,s.Z),math.min(s.X,s.Z)
   local n=math.clamp(math.ceil(long/(math.max(short,6)*1.6)),1,12)
   for i=1,n do
    local at=(i-.5)/n*long-long/2;local h=s.Y*(.86+.14*math.noise(p.Position.X+at,p.Position.Z,.5)*2)
    Rock.stone(folder,p.CFrame*CFrame.new(alongX and at or 0,(h-s.Y)/2,alongX and 0 or at),alongX and V3(long/n,h,short)or V3(short,h,long/n),p.Color,not light)
   end
  end
 end
 local pal=st.Pal;local green=st.Key=="Snow"and pal.Snow or st.Key=="Desert"and pal.Sand or pal.Grass[1]
 Rock.cliff(folder,cells,C,{Shadow=not light,
  Side=function(y,tone)return pal.Stone[1]:Lerp(pal.Stone[3],math.clamp(.3+(y-st.FieldY)/45+tone*.25,0,1))end,
  Cap=st.Key~="Ash"and function(y)if y-st.FieldY>(st.Key=="Snow"and math.huge or 30)then return nil end;local t=math.clamp((y-st.FieldY)/32,0,1);return green:Lerp(Color3.new(0,0,0),.16*(1-t)):Lerp(Color3.new(1,1,.82),.14*t)end or nil})
 local rest={}
 for _,p in st.Rocks do
  if done[p]then st.Spawns[p]=p.LocalTransparencyModifier;p.LocalTransparencyModifier=1 else rest[#rest+1]=p end -- restored with the spawn pads in W.restore
 end
 st.Rocks=rest
end
-- Grass caps: every rock block with an open top gets a one-plate grass (snow, sand) cap with studs.
local function capRocks(st)
 if st.Key=="Ash"then return end -- volcanic rock stays bare
 local color=st.Key=="Snow"and st.Pal.Snow or st.Key=="Desert"and st.Pal.Sand or st.Pal.Grass[1]
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={st.Folder}
 for i,p in st.Rocks do
  if i%150==0 then task.wait()end
  if not p.Parent or p.CFrame.UpVector.Y<.98 or p.Size.X<3.5 or p.Size.Z<3.5 then continue end
  local top=p.CFrame:PointToWorldSpace(V3(0,p.Size.Y/2,0))
  local hit=workspace:Raycast(top+V3(0,8,0),V3(0,-8.5,0),params)
  while hit and hit.Instance~=p and hit.Instance.Transparency>=.95 do
   params:AddToFilter(hit.Instance);hit=workspace:Raycast(top+V3(0,8,0),V3(0,-8.5,0),params)
  end
  if not hit or hit.Instance~=p then continue end
  -- height shading: low caps darker, high caps lighter, so elevation reads from the RTS camera
  local rel=math.clamp((top.Y-st.FieldY)/32,0,1)
  local c=color:Lerp(Color3.new(0,0,0),.16*(1-rel)):Lerp(Color3.new(1,1,.82),.14*rel)
  cosmetic(st.Folder,"Grass cap",V3(p.Size.X+.1,1,p.Size.Z+.1),p.CFrame*CFrame.new(0,p.Size.Y/2-.4,0),jitter(c,top,.08),true)
 end
end
-- Ramps: the smooth wedge is drawn as a flight of studded steps (grass or snow tread, earth riser), so it
-- matches the 4-stud terraces. The wedge keeps its collision and stays the walk surface; it is only hidden
-- locally. Step tops sit at mid-rise, so feet are never more than half a step off the drawn tread.
local function ramps(st)
 local earth=st.Pal.Earth
 for _,p in st.Ramps do
  if not p.Parent then continue end
  local w,h,l=p.Size.X,p.Size.Y,p.Size.Z -- WedgePart: low edge at -Z, high edge at +Z
  if h<1 or l<2 then continue end
  local n=math.clamp(math.ceil(h/1.25),2,24);local run=l/n
  local h0,s0,v0=earth:ToHSV()
  for i=1,n do
   local top=-h/2+h*(i-.5)/n;local z=-l/2+run*(i-.5)
   local riser=top+h/2
   if riser>.6 then cosmetic(st.Folder,"Ramp riser",V3(w,riser-.5,run+.02),p.CFrame*CFrame.new(0,-h/2+(riser-.5)/2,z),Color3.fromHSV(h0,s0,v0*(.82+.1*(i%2))),false)end
   cosmetic(st.Folder,"Ramp step",V3(w+.04,.5,run+.06),p.CFrame*CFrame.new(0,top-.25,z),jitter(p.Color,p.CFrame:PointToWorldSpace(V3(0,top,z)),.04),true)
  end
  st.Spawns[p]=p.LocalTransparencyModifier;p.LocalTransparencyModifier=1 -- restored with the spawn pads in W.restore
 end
end
-- Strata: a thin ledge ring around each rock block every STEP studs (world-aligned, so neighbours' lines meet),
-- in a darker tone of the block, plus a dark foot where the block meets the ground. Turns grey-box slabs into
-- layered cliff faces. One part per ring, so cost scales with block height, not face count.
local function strata(st)
 local made=0
 for i,p in st.Rocks do
  if i%150==0 then task.wait()end
  if made>=2600 then return end -- shortcut: cap on cosmetic parts (Greenlands needs ~2350); lower it if mobile fps suffers
  if not p.Parent or p.CFrame.UpVector.Y<.98 or p.Size.Y<STEP*1.5 then continue end
  local bottom,top=p.Position.Y-p.Size.Y/2,p.Position.Y+p.Size.Y/2
  local h,s,v=p.Color:ToHSV()
  local dark=Color3.fromHSV(h,s,v*.72)
  local foot=math.max(bottom,st.FieldY-1)
  cosmetic(st.Folder,"Cliff foot",V3(p.Size.X+.6,1.2,p.Size.Z+.6),p.CFrame*CFrame.new(0,foot+.6-p.Position.Y,0),Color3.fromHSV(h,s,v*.6),false);made+=1
  for y=math.ceil((foot+2)/STEP)*STEP,top-2,STEP do
   local wide=(y/STEP)%2==0
   cosmetic(st.Folder,"Cliff ledge",V3(p.Size.X+(wide and .8 or .4),.5,p.Size.Z+(wide and .8 or .4)),p.CFrame*CFrame.new(0,y-p.Position.Y,0),wide and dark or Color3.fromHSV(h,s,v*.85),false)
   made+=1
  end
 end
end
-- Water is flat plastic; each dry edge gets a two-stud shoreline of sand with a few raised pebble blocks.
local function shorelines(st)
 local pools=st.Pools
 local function wet(at,self)
  for _,o in pools do if o~=self then
   local l=o.CFrame:PointToObjectSpace(at)
   if math.abs(l.X)<=o.Size.X/2+.05 and math.abs(l.Z)<=o.Size.Z/2+.05 and math.abs(l.Y)<=o.Size.Y/2+2 then return true end
  end end
 end
 for i,p in pools do
  if i%60==0 then task.wait()end
  local top=p.Size.Y/2
  for _,d in{Vector3.xAxis,-Vector3.xAxis,Vector3.zAxis,-Vector3.zAxis}do
   local half=math.abs(d.X)>0 and p.Size.X/2 or p.Size.Z/2
   local len=math.abs(d.X)>0 and p.Size.Z or p.Size.X
   if wet(p.CFrame*(d*(half+1)),p)then continue end
   local w=math.min(2,half)
   local cf=p.CFrame*CFrame.lookAt(d*(half-w/2)+V3(0,top+.15,0),d*half+V3(0,top+.15,0))
   cosmetic(st.Folder,"Shoreline",V3(len,.3,w),cf,jitter(st.Pal.Shore,cf.Position,.04),true)
   for k=0,math.floor(len/6)-1 do
    local at=cf*CFrame.new(-len/2+3+k*6,.3,0)
    if math.abs(math.floor(at.X*1.7+at.Z*2.3))%3==0 then cosmetic(st.Folder,"Shore pebble",V3(2,.6,w),at,st.Pal.Shore:Lerp(st.Pal.Stone[2],.5),true)end
   end
  end
 end
end
-- Dirt apron around each castle: two-stud dirt cells on the ground it stands on.
local function castleDirt(st)
 local root=st.Root
 local castles={}
 for _,m in root:GetDescendants()do if m:IsA("Model")and m:GetAttribute("RTS_MapObjectType")=="Castle"then castles[#castles+1]=m end end
 for _,m in castles do
  local cf,size=m:GetBoundingBox()
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={m,st.Folder}
  local rx,rz=size.X/2+8,size.Z/2+8
  for x=-rx,rx-2,2 do
   local runStart,runY
   local function flush(xEnd)
    if runStart then cosmetic(st.Folder,"Castle dirt",V3(2,.2,xEnd-runStart),CFrame.new(cf.X+x+1,runY+.1,cf.Z+(runStart+xEnd)/2),jitter(st.Pal.Earth,V3(x,0,runStart),.04),true)end
    runStart=nil
   end
   for z=-rz,rz-2,2 do
    local edge=math.max(math.abs(x+1)/rx,math.abs(z+1)/rz)
    local ok=edge<.85 or math.noise((cf.X+x)/6,(cf.Z+z)/6,.5)>(edge-.85)*3-.1
    local hit=ok and workspace:Raycast(V3(cf.X+x+1,cf.Y+size.Y,cf.Z+z+1),V3(0,-size.Y-30,0),params)
    local good=hit and st.Class[hit.Instance]and st.Class[hit.Instance]~="Rock"and hit.Normal.Y>.99
    if good and runStart and math.abs(hit.Position.Y-runY)<.05 then -- extend
    else
     flush(z)
     if good then runStart,runY=z,hit.Position.Y end
    end
   end
   flush(rz)
  end
 end
end
-- Grass tufts of thin leaning blades, small flowers and low stones, in the ground's own hues (cosmetic only).
local function scatter(st)
 local g=st.Root:FindFirstChild("Ground")
 if not g or not g:IsA("BasePart")or #st.Grass==0 then return end
 local isGrass={}for _,p in st.Grass do isGrass[p]=true end
 local blocked=RaycastParams.new();blocked.FilterType=Enum.RaycastFilterType.Exclude;blocked.FilterDescendantsInstances={st.Folder}
 local flowers=st.Key~="Snow"and st.Key~="Ash"
 local petals={rgb(236,206,92),rgb(238,234,222),rgb(190,120,190),rgb(110,140,214),rgb(214,84,78)}
 local parts,tries=0,0
 local function piece(name,size,cf,color)parts+=1;return cosmetic(st.Folder,name,size,cf,color,false)end
 for x=-g.Size.X/2+5,g.Size.X/2-5,10 do for z=-g.Size.Z/2+5,g.Size.Z/2-5,10 do
  if parts>=2400 then return end
  local at=g.CFrame:PointToWorldSpace(V3(x,0,z))
  local rng=Random.new(math.abs(math.floor(at.X*3.31+at.Z*5.77)))
  if rng:NextNumber()<.45 then continue end
  at=V3(at.X+rng:NextNumber(-4,4),g.Position.Y+80,at.Z+rng:NextNumber(-4,4))
  tries+=1;if tries%200==0 then task.wait()end
  local hit=workspace:Raycast(at,V3(0,-160,0),blocked)
  while hit and not isGrass[hit.Instance]and hit.Instance.Transparency>=.95 do blocked:AddToFilter(hit.Instance);hit=workspace:Raycast(at,V3(0,-160,0),blocked)end
  if not hit or not isGrass[hit.Instance]or hit.Normal.Y<.99 then continue end
  local base=hit.Instance.Color
  local function stalk(name,w,h,reach,lean,color) -- one thin stalk rooted near the spot, leaning outwards; returns its tip
   local a,d=rng:NextNumber(0,6.28),rng:NextNumber(0,reach)
   local cf=CFrame.new(hit.Position+V3(math.cos(a)*d,-.1,math.sin(a)*d))*CFrame.Angles(0,-a,0)*CFrame.Angles(0,0,-lean*rng:NextNumber(.3,1))
   piece(name,V3(w,h,w),cf*CFrame.new(0,h/2,0),color);return cf*CFrame.new(0,h,0)
  end
  local kind=rng:NextNumber()
  if kind<.72 or(kind<.9 and not flowers)then
   for _=1,rng:NextInteger(5,7)do stalk("Grass tuft",.28,rng:NextNumber(1,2.1),.45,.55,base:Lerp(rng:NextNumber()<.5 and rgb(44,78,32)or rgb(158,186,96),.3))end
  elseif kind<.9 then
   local petal=petals[rng:NextInteger(1,#petals)]
   for _=1,rng:NextInteger(3,5)do
    local tip=stalk("Flower stem",.16,rng:NextNumber(.8,1.4),1.5,.25,base:Lerp(rgb(36,64,28),.4))
    piece("Flower",V3(.62,.2,.62),tip,petal);piece("Flower heart",V3(.26,.3,.26),tip,petals[1]:Lerp(rgb(150,96,30),.45))
   end
  else local s=rng:NextNumber(1.6,2.9);Rock.stone(st.Folder,CFrame.new(hit.Position+V3(0,s*.22,0))*CFrame.Angles(0,rng:NextNumber(0,6),0),V3(s,s*.5,s*.8),st.Pal.Stone[2],false);parts+=2 end
 end end
end
-- Imported props: the library meshes were tinted grey, which turned the pines almost black; cherry trees were striped
-- beehives, so each is redrawn as a forked trunk with separate studded blossom clumps. Houses lose their photo textures.
local PHOTO={RoofShingles=true,ClayRoofTiles=true,WoodPlanks=true,Wood=true,Brick=true,Cobblestone=true,Plaster=true,Sandstone=true,CeramicTiles=true,Fabric=true}
local PINKS={rgb(236,160,186),rgb(226,136,168),rgb(244,186,204),rgb(212,116,152)}
local function cherry(st,p)
 local s=p.Size;local base=p.CFrame*CFrame.new(0,-s.Y/2,0);local rng=Random.new(math.floor(math.abs(p.Position.X*3.7+p.Position.Z*7.1)))
 local function put(name,w,h,d,cf,color,studs)local q=cosmetic(st.Folder,name,V3(s.X*w,s.Y*h,s.X*d),base*cf,color,studs);q.CastShadow=p.CastShadow end
 local bark=rgb(92,66,56);local turn=CFrame.Angles(0,rng:NextInteger(0,3)*math.pi/2,0)
 put("Cherry trunk",.13,.5,.13,CFrame.new(0,s.Y*.25,0),bark,false)
 for _,a in{-1,1}do put("Cherry trunk",.09,.34,.09,turn*CFrame.new(a*s.X*.12,s.Y*.55,0)*CFrame.Angles(0,0,-a*.6),bark,false)end
 for i,c in{{0,.84,0,.5},{-.27,.66,.08,.46},{.28,.69,-.06,.44},{.04,.63,.29,.42},{-.03,.67,-.29,.42}}do -- x, y, z, width of a clump
  local w=c[4]*rng:NextNumber(.9,1.1);local at=turn*CFrame.new(c[1]*s.X,c[2]*s.Y,c[3]*s.X);local tone=PINKS[(i-1)%2+1]
  put("Blossom",w,.13,w*.84,at,tone,true);put("Blossom",w*.74,.21,w*.74,at*CFrame.new(s.X*.02,s.Y*.02,-s.X*.02)*CFrame.Angles(0,math.pi/4,0),PINKS[3],true)
  put("Blossom",w*.72,.07,w*.7,at*CFrame.new(0,-s.Y*.08,0),PINKS[4],false)
 end
 st.Spawns[p]=p.LocalTransparencyModifier;p.LocalTransparencyModifier=1 -- restored in W.restore
end
local function pine(st,p) -- the library pine is almost black: tiers of two crossed studded slabs instead
 local s=p.Size;local base=p.CFrame*CFrame.new(0,-s.Y/2,0);local dark,pale=rgb(48,88,52),rgb(72,116,62);local w0=math.max(s.X,s.Z)
 local function put(name,w,h,y,yaw,color,studs)local q=cosmetic(st.Folder,name,V3(w0*w,s.Y*h,w0*w),base*CFrame.new(0,s.Y*y,0)*CFrame.Angles(0,yaw,0),color,studs);q.CastShadow=p.CastShadow end
 put("Pine trunk",.14,.3,.15,0,rgb(84,62,48),false)
 for i=0,5 do
  local w=.92-i*.14;local tone=dark:Lerp(pale,i/6)
  put("Pine tier",w,.09,.24+i*.125,(i%2)*.4,tone,true)
  if not st.Light then put("Pine tier",w*.8,.1,.28+i*.125,(i%2)*.4+math.pi/4,st.Key=="Snow"and st.Pal.Snow or tone:Lerp(pale,.45),true)end
 end
 put("Pine tier",.09,.1,.96,0,st.Key=="Snow"and st.Pal.Snow or pale,false)
 st.Spawns[p]=p.LocalTransparencyModifier;p.LocalTransparencyModifier=1 -- restored in W.restore
end
local function props(st)
 for i,d in st.Root:GetDescendants()do
  if i%800==0 then task.wait()end
  if not d:IsA("BasePart")or st.Saved[d]or d:IsDescendantOf(st.Folder)then continue end
  local kind=d:IsA("MeshPart")and d.Parent and d.Parent.Name:match("^StudArt189_(%a+)$")
  if kind=="Cherry"then cherry(st,d)
  elseif kind=="Pine"then pine(st,d)
  elseif kind then remember(st,d);d.Color=Color3.new(1,1,1)
  elseif st.Battle and PHOTO[d.Material.Name]and not d:IsA("MeshPart")and d.Anchored and st.Root:FindFirstChild("Static")and d:IsDescendantOf(st.Root.Static)then
   remember(st,d);d.Material=Enum.Material.Plastic;d.MaterialVariant=""
   if d.Name=="ShingledRoof"then d.Color=rgb(150,66,50)end -- its red came from the texture
  end
 end
end
-- Cliff tops fill most of the RTS view: bushes, stones and grass on the larger caps. Cosmetic only; capped for phones.
local function capScatter(st)
 if st.Real or st.Key=="Ash"then return end
 local crags=st.Folder:FindFirstChild("Crags");if not crags then return end
 local snow=st.Key=="Snow";local leafA,leafB=snow and rgb(196,212,224)or rgb(62,106,50),snow and rgb(222,232,240)or rgb(94,140,64)
 local parts,most,area=0,st.Light and 400 or 1300,0
 for _,cap in crags:GetChildren()do if cap.Name=="Crag cap"and cap.Size.X>=7 and cap.Size.Z>=7 then area+=cap.Size.X*cap.Size.Z end end
 local share=math.min(1,most/(area/64*2.4)) -- thin out evenly instead of stopping halfway across the map
 for i,cap in crags:GetChildren()do
  if parts>=most then return end
  if i%400==0 then task.wait()end
  if cap.Name~="Crag cap"or cap.Size.X<7 or cap.Size.Z<7 then continue end
  for x=-cap.Size.X/2+4,cap.Size.X/2-3,8 do for z=-cap.Size.Z/2+4,cap.Size.Z/2-3,8 do
   local at=cap.CFrame*CFrame.new(x,.45,z);local rng=Random.new(math.abs(math.floor(at.X*7.13+at.Z*3.97+at.Y)));local roll=rng:NextNumber()/share
   local cf=at*CFrame.new(rng:NextNumber(-1,1),0,rng:NextNumber(-1,1))*CFrame.Angles(0,rng:NextNumber(0,3),0)
   if roll<.2 then
    local w=rng:NextNumber(2.4,3.8)
    cosmetic(st.Folder,"Bush",V3(w,w*.5,w*.86),cf*CFrame.new(0,w*.25,0),leafA,true)
    cosmetic(st.Folder,"Bush",V3(w*.72,w*.76,w*.72),cf*CFrame.new(0,w*.38,0)*CFrame.Angles(0,math.pi/4,0),leafB,true);parts+=2
   elseif roll<.27 then local w=rng:NextNumber(2.6,4.4);Rock.stone(st.Folder,cf*CFrame.new(0,w*.3,0),V3(w,w*.65,w*.8),st.Pal.Stone[2],false);parts+=4
   elseif roll<.6 and not snow then
    for _=1,5 do
     local a,h=rng:NextNumber(0,6.28),rng:NextNumber(1,2)
     cosmetic(st.Folder,"Grass tuft",V3(.28,h,.28),cf*CFrame.Angles(0,a,0)*CFrame.Angles(0,0,-rng:NextNumber(.15,.55))*CFrame.new(0,h/2,0),cap.Color:Lerp(rng:NextNumber()<.5 and rgb(44,78,32)or rgb(158,186,96),.3),false);parts+=1
    end
   end
  end end
 end
end
-- Farm plots: studded soil with four sown ridges, following the plot's own visibility in W.step.
local function fields(st,plots)
 for _,plot in plots do
  if not st.Saved[plot]then -- not remember(): the server owns a plot's transparency
   st.Saved[plot]={Color=plot.Color,Material=plot.Material,MaterialVariant=plot.MaterialVariant,TopSurface=plot.TopSurface}
   plot.Material=Enum.Material.Plastic;plot.MaterialVariant="";plot.Color=rgb(104,76,54);plot.TopSurface=Enum.SurfaceType.Studs
  end
  if #st.Fields>=36 or math.abs(plot.CFrame.UpVector.Y)<.99 or math.min(plot.Size.X,plot.Size.Z)<3 then continue end
  local record={Plot=plot,Rows={},Alpha=-1}
  for row=1,4 do
   local x=(row-2.5)*plot.Size.X*.20
   local w=math.clamp(plot.Size.X*.1,.4,1.4);local rows=record.Rows
   rows[#rows+1]=cosmetic(st.Folder,"Field furrow",V3(w,.3,plot.Size.Z*.86),plot.CFrame*CFrame.new(x,plot.Size.Y/2+.15,0),rgb(132,98,68),false)
   for k=0,4 do -- young crop
    local h=.55+.25*((row+k)%3);rows[#rows+1]=cosmetic(st.Folder,"Field sprout",V3(w*.5,h,w*.5),plot.CFrame*CFrame.new(x,plot.Size.Y/2+.3+h/2,(k-2)*plot.Size.Z*.18+(row%2-.5)*.8),(row+k)%2==0 and rgb(122,150,62)or rgb(148,166,74),false)
   end
  end
  st.Fields[#st.Fields+1]=record
 end
end
local function nearColor(a,b)return math.abs(a.R-b.R)<.007 and math.abs(a.G-b.G)<.007 and math.abs(a.B-b.B)<.007 end
local function finishPine(st,part)
 -- only the imported Pine's original flat colours; other species keep their palette
 if not part:IsA("MeshPart")or part:FindFirstChildOfClass("SurfaceAppearance")then return end
 local color
 if part.MeshId=="rbxassetid://12545269850"and nearColor(part.Color,rgb(40,127,71))then color=rgb(65,109,76)
 elseif part.MeshId=="rbxassetid://12545267056"and nearColor(part.Color,rgb(160,95,53))then color=rgb(112,83,57)end
 if color then remember(st,part);part.Color=color;part.Material=Enum.Material.SmoothPlastic;part.MaterialVariant="";part.Reflectance=0 end
end
local function dressCitadel(st)
 local map=st.Root
 if map:GetAttribute("RTS_UpperCitadel171")~=true then return end
 local scenery=map:FindFirstChild("Static");if not scenery then return end
 for _,prop in scenery:GetChildren()do
  if prop.Name=="Iron lantern"then
   for _,flame in prop:GetDescendants()do
    if flame:IsA("BasePart")and flame.Name:find("Flame",1,true)then
     local glow=cosmetic(st.Folder,"Citadel lantern light",Vector3.one*.16,flame.CFrame,rgb(255,186,103),false);glow.Transparency=1
     local light=Instance.new("PointLight");light.Color=rgb(255,176,101);light.Range=15;light.Brightness=.95;light.Shadows=false;light.Parent=glow
     break
    end
   end
  end
 end
end
local function fieldHeight(root,frame)
 local floors={}
 for _,p in root:GetDescendants()do
  if p:IsA("BasePart")and p.CFrame.UpVector.Y>.99 and p~=root:FindFirstChild("Ground")
   and(p:GetAttribute("RTS_WalkSurface")==true or p:GetAttribute("RTS_MapObjectType")=="Ground")then
   local _,top=localBounds(frame,p);local k=math.floor(top+.5)
   floors[k]=(floors[k]or 0)+p.Size.X*p.Size.Z
  end
 end
 local best,weight=0,0
 for k,a in floors do if a>weight then best,weight=k,a end end
 return best
end
W.fieldHeight=fieldHeight
-- Styles a scene (RTSMap or RTSLobby). Returns a state for W.step, W.paintLate and W.restore.
function W.style(root,key)
 local g=root:FindFirstChild("Ground")
 local frame=g and g.CFrame*CFrame.new(0,g.Size.Y/2,0)or CFrame.new()
 local st={Root=root,Key=key,Pal=W.palette(root:GetAttribute("RTS_LobbyKeep214")and"Keep"or key),Battle=root:GetAttribute("RTS_RuntimeBattlefield")==true,Saved={},Physics={},Hidden={},
  Class={},Pools={},Rocks={},Grass={},Roads={},Fields={},Banners={},Spawns={},Ramps={}}
 st.FieldY=frame:PointToWorldSpace(V3(0,g and fieldHeight(root,frame)or 0,0)).Y
 local folder=Instance.new("Folder");folder.Name="WorldLook201";folder:SetAttribute("RTS_DecorativeOnly140",true);folder.Parent=root;st.Folder=folder
 if root:GetAttribute("RTS_ArtPreserveMaterials135")==true then return st end
 local plots={}
 for i,p in root:GetDescendants()do
  if i%400==0 then task.wait()end
  if not root.Parent then return st end
  if not p:IsA("BasePart")then continue end
  local kind=p:GetAttribute("RTS_MapObjectType")
  if st.Battle and kind=="PlayerSpawn"then st.Spawns[p]=p.LocalTransparencyModifier;p.LocalTransparencyModifier=1 end
  if kind=="FarmPlot"or p:GetAttribute("RTS_ObjectType")=="FarmSpot"then plots[#plots+1]=p end
  if not W.paint(st,p)then
   finishPine(st,p)
   if p.Anchored and not p.CanCollide and p.Material==Enum.Material.Fabric and p.Name:lower():find("banner")and p.Transparency<.9 and #st.Banners<8 then
    st.Banners[#st.Banners+1]={Part=p,CF=p.CFrame,Pivot=p.CFrame*CFrame.new(-p.Size.X/2,0,0),Half=p.Size.X/2}
   end
  end
 end
 if not root.Parent then return st end
 crags(st);capRocks(st);ramps(st);strata(st);shorelines(st);castleDirt(st);scatter(st);props(st);capScatter(st);fields(st,plots);dressCitadel(st)
 return st
end
-- Parts that stream in after the first pass get the same paint (no caps or shorelines).
function W.paintLate(st,p)if st and p:IsA("BasePart")then W.paint(st,p)end end
function W.step(st,quality,reduced,time)
 if not st then return end
 for _,f in st.Fields do if f.Plot.Parent then
  local alpha=math.max(f.Plot.Transparency,f.Plot.LocalTransparencyModifier)
  if alpha~=f.Alpha then f.Alpha=alpha;for _,p in f.Rows do p.Transparency=alpha end end
 end end
 local animated=quality~="Low"and not reduced
 for i,r in st.Banners do if r.Part.Parent then r.Part.CFrame=animated and r.Pivot*CFrame.Angles(0,math.sin(time*1.25+i)*.025,0)*CFrame.new(r.Half,0,0)or r.CF end end
end
function W.restore(st)
 if not st then return end
 for p,v in st.Saved do if p.Parent then for k,x in v do p[k]=x end end end
 for p,v in st.Physics do if p.Parent then p.CustomPhysicalProperties=v or nil end end
 for t,a in st.Hidden do if t.Parent then t.Transparency=a end end
 for p,a in st.Spawns do if p.Parent then p.LocalTransparencyModifier=a end end
 for _,r in st.Banners do if r.Part.Parent then r.Part.CFrame=r.CF end end
 if st.Folder then st.Folder:Destroy()end
 table.clear(st.Saved);table.clear(st.Physics);table.clear(st.Hidden);table.clear(st.Spawns)
end

-- Horizon: stud land, rivers, brick mountains and the far sea -----------------------------------------------
-- Greedy merge of equal cells into rectangles. cells[i][k] is a string key or nil; returns {i0,i1,k0,k1,key}.
function W.merge(cells,nx,nz)
 local used,out={}, {}
 for i=1,nx do used[i]={}end
 for i=1,nx do for k=1,nz do
  local v=cells[i][k]
  if v and not used[i][k]then
   local k2=k;while k2<nz and cells[i][k2+1]==v and not used[i][k2+1]do k2+=1 end
   local i2=i
   while i2<nx do
    local ok=true;for kk=k,k2 do if cells[i2+1][kk]~=v or used[i2+1][kk]then ok=false;break end end
    if not ok then break end;i2+=1
   end
   for a=i,i2 do for b=k,k2 do used[a][b]=true end end
   out[#out+1]={i,i2,k,k2,v}
  end
 end end
 return out
end
do -- self-check: an L of "a" plus one "b" merges to three rectangles covering all five cells
 local r=W.merge({{"a","a"},{"a","b"},{"a",nil}},3,2)
 local n=0;for _,x in r do n+=(x[2]-x[1]+1)*(x[4]-x[3]+1)end
 assert(#r==3 and n==5,"RTSWorldLook201: merge self-check failed")
end
local function horizonSpec(root)
 local g=root:FindFirstChild("Ground");if not g or not g:IsA("BasePart")then return end
 local frame=g.CFrame*CFrame.new(0,g.Size.Y/2,0)
 local data=Profiles.configure(root,frame,localBounds)
 local key=Environment.profileKey(root)
 return{Root=root,Frame=frame,HX=g.Size.X/2,HZ=g.Size.Z/2,Field=fieldHeight(root,frame),Exits=data.Exits,Ocean=data.Ocean,
  Sea=math.min(data.WaterTop or -.3,-.3),Key=key,Tall=root:GetAttribute("RTS_LobbyKeep214")==true,Pal=W.palette(root:GetAttribute("RTS_LobbyKeep214")and"Keep"or key),
  Seed=(#tostring(root:GetAttribute("RTS_MapName")or root.Name)*7.31)%97}
end
W.horizonSpec=horizonSpec
-- Water top of a river continuing an authored water exit at (x,z), plus the distance to the nearest bank.
local function river(spec,x,z)
 local best=math.huge
 for side=1,4 do
  local out,along
  if side==1 then out,along=-x-spec.HX,z elseif side==2 then out,along=x-spec.HX,z
  elseif side==3 then out,along=-z-spec.HZ,x else out,along=z-spec.HZ,x end
  if out>-1 then
   for _,s in spec.Exits[side]do
    local o=math.max(out,0)
    local mid=(s[1]+s[2])/2+math.sin(o/70+s[1])*math.min(o*.2,28)
    local dist=math.abs(along-mid)-((s[2]-s[1])/2+o*.1)
    if dist<0 then return s[3],dist end
    best=math.min(best,dist)
   end
  end
 end
 return nil,best
end
-- Tall skies (the Hilltop Keep lobby): separate stepped peaks, one or none per 230-stud square, instead of the ridge
-- noise, which reads as a city skyline when it is high.
local function peaks(x,z,d,s)
 if d<150 then return 0 end
 local G=230;local gx,gz=math.floor(x/G),math.floor(z/G);local best=0
 for i=gx-1,gx+1 do for k=gz-1,gz+1 do
  local a,b,c=math.noise(i*.73+.31,k*.61+.17,s),math.noise(i*.57+9.1,k*.79+4.3,s),math.noise(i*.67+2.7,k*.53+7.9,s)
  local px,pz=(i+.5+a*.7)*G,(k+.5+b*.7)*G;local r=math.sqrt((x-px)^2+(z-pz)^2)
  local H,R=165+c*150,205+a*70
  if r<R then best=math.max(best,H*(1-r/R)^1.3)end
 end end
 return best*smooth(150,330,d)*(1+.35*math.noise(x/47,z/47,s+5.9))
end
-- Land height above the field (multiple of STEP) at (x,z), d studs outside the playable rectangle.
local function height(spec,x,z,d,bank)
 local s=spec.Seed
 local hill=math.max(0,math.noise(x/110,z/110,s)+.12)*16*smooth(18,90,d)
 local ridge=1-math.abs(math.noise(x/170,z/170,s+3.1)*2)
 local mountain=smooth(150,320,d)*(22+ridge*ridge*62)*(.65+.7*(math.noise(x/340,z/340,s+7.7)+.5))
 local h=(hill+mountain)*smooth(6,70,bank)
 return math.floor(h/STEP+.5)*STEP
end
local function cellAt(spec,x,z)
 local dx,dz=math.max(0,math.abs(x)-spec.HX),math.max(0,math.abs(z)-spec.HZ)
 local d=math.sqrt(dx*dx+dz*dz)
 if spec.Ocean then
  -- open sea with a few far stepped islands
  local isle=d>300 and math.noise(x/260,z/260,spec.Seed+1.3)>.22
  if not isle then return "W",spec.Sea end
  return "L",height(spec,x,z,d+120,999)
 end
 local water,bank=river(spec,x,z)
 if water then return "W",water end
 return "L",height(spec,x,z,d,bank),bank
end
-- One rectangular strip of the grid: [x0,x1] x [z0,z1] in frame space at about `cell` studs.
local function strip(spec,parent,x0,x1,z0,z1,cell,shadows)
 local nx,nz=math.max(1,math.ceil((x1-x0)/cell)),math.max(1,math.ceil((z1-z0)/cell))
 local cx,cz=(x1-x0)/nx,(z1-z0)/nz
 local types,heights,cells={}, {}, {}
 for i=1,nx do types[i]={};heights[i]={}
  for k=1,nz do
   local t,h,bank=cellAt(spec,x0+(i-.5)*cx,z0+(k-.5)*cz)
   types[i][k]=t;heights[i][k]=h;if t=="L"and bank and bank<cell then types[i][k]="S"end
  end
 end
 local pal=spec.Pal
 for i=1,nx do cells[i]={}
  for k=1,nz do
   local t,h=types[i][k],heights[i][k]
   if t=="W"then cells[i][k]="W|"..h
   else
    local peak=true
    for _,o in{{1,0},{-1,0},{0,1},{0,-1}}do local a=heights[i+o[1]];if a and a[k+o[2]]and types[i+o[1]][k+o[2]]~="W"and a[k+o[2]]>h then peak=false end end
    local patch=math.noise((x0+i*cx)/90,(z0+k*cz)/90,spec.Seed+4.2)>.1 and 2 or 1
    cells[i][k]=t.."|"..h.."|"..((t=="S"and"S")or (h<36 or peak)and("G"..patch)or"R")
   end
  end
 end
 local base=math.min(spec.Sea,spec.Field)-12
 local made=0
 for _,r in W.merge(cells,nx,nz)do
  local i0,i1,k0,k1,v=table.unpack(r)
  local parts=string.split(v,"|")
  local w,dd=(i1-i0+1)*cx,(k1-k0+1)*cz
  local mx,mz=x0+(i0-1)*cx+w/2,z0+(k0-1)*cz+dd/2
  local probe=spec.Frame:PointToWorldSpace(V3(mx,0,mz))
  if parts[1]=="W"then
   local top=tonumber(parts[2])
   local p=cosmetic(parent,"Horizon water",V3(w,1,dd),spec.Frame*CFrame.new(mx,top-.5-.04,mz),pal.Water,false);p.Material=Enum.Material.SmoothPlastic
  else
   local h=tonumber(parts[2]);local top=spec.Field+h;local capKind=parts[3]
   local body=h<=8 and pal.Earth or pal.Stone[h<28 and 1 or h<52 and 2 or 3]
   local capped=capKind~="R"
   local bodyTop=capped and top-1 or top
   if bodyTop-base>.1 then
    local b=cosmetic(parent,"Horizon land",V3(w,bodyTop-base,dd),spec.Frame*CFrame.new(mx,(bodyTop+base)/2,mz),jitter(body,probe,.04),not capped);b.CastShadow=shadows
   end
   if capped then
    local color=capKind=="S"and pal.Shore or spec.Key=="Ash"and pal.Earth or pal.Grass[capKind=="G2"and 2 or 1]
    local c=cosmetic(parent,"Horizon cap",V3(w,1,dd),spec.Frame*CFrame.new(mx,top-.5,mz),jitter(color,probe,.025),true);c.CastShadow=shadows
   end
  end
  made+=1;if made%120==0 then task.wait();if not parent.Parent then return end end
 end
end
-- Four strips around an inner rectangle [hx,hz] out to [ex,ez].
local function ring(spec,parent,hx,hz,ex,ez,cell,shadows)
 strip(spec,parent,-ex,-hx,-ez,ez,cell,shadows)
 strip(spec,parent,hx,ex,-ez,ez,cell,shadows)
 strip(spec,parent,-hx,hx,-ez,-hz,cell,shadows)
 strip(spec,parent,-hx,hx,hz,ez,cell,shadows)
end
-- The Tall horizon: rings of sloped triangles from the edge of the ground out to snowy peaks, a third of the parts of the
-- stepped one and no box shapes.
local function facetRing(spec,parent,light)
 local dist=light and{0,34,80,150,240,350,480}or{0,18,42,74,112,156,205,260,322,392,474,570}
 local n=light and 52 or 112;local s=spec.Seed;local pts={}
 for k,d0 in dist do pts[k]={}
  for i=1,n do
   local a=(i+(k%2)*.5)/n*2*math.pi;local dir=V3(math.cos(a),0,math.sin(a))
   local edge=dir*math.min(spec.HX/math.max(math.abs(dir.X),1e-4),spec.HZ/math.max(math.abs(dir.Z),1e-4))
   local p=edge+dir*(d0==0 and-3 or d0*(1+.16*math.noise(i*.63,k*.71,s)))
   local dx,dz=math.max(0,math.abs(p.X)-spec.HX),math.max(0,math.abs(p.Z)-spec.HZ);local d=math.sqrt(dx*dx+dz*dz)
   local h=d0==0 and-.4 or math.max(0,math.noise(p.X/95,p.Z/95,s)+.2)*30*smooth(10,90,d)+peaks(p.X,p.Z,d,s)
   pts[k][i]=V3(p.X,spec.Field+h,p.Z)
  end
 end
 local pal=spec.Pal;local made=0
 for k=1,#dist-1 do for i=1,n do
  local j=i%n+1;local a,b,c,d=pts[k][i],pts[k][j],pts[k+1][j],pts[k+1][i]
  for _,t in(k%2==1 and{{a,b,d},{b,c,d}}or{{a,b,c},{a,c,d}})do
   local m=(t[1]+t[2]+t[3])/3;local up=math.abs((t[2]-t[1]):Cross(t[3]-t[1]).Unit.Y);local h=m.Y-spec.Field
   local rough=math.noise(m.X/31,m.Z/31,s+2.2)
   local color
   if h>84+rough*50 and spec.Key~="Ash"and spec.Key~="Desert"then color=pal.Snow:Lerp(pal.Stone[3],math.clamp(.62-up,0,.35))
   elseif h<26+rough*24 and up>.72 then color=pal.Grass[rough>0 and 2 or 1]
   else color=pal.Stone[1]:Lerp(pal.Stone[3],math.clamp(h/110+rough*.8,0,1))end
   facet(parent,"Horizon land",spec.Frame:PointToWorldSpace(t[1]),spec.Frame:PointToWorldSpace(t[2]),spec.Frame:PointToWorldSpace(t[3]),jitter(color,m,.03),2)
  end
  made+=1;if made%90==0 then task.wait();if not parent.Parent then return end end
 end end
end
-- A low stone curb marks the playable edge; it breaks wherever an authored river leaves the map.
local function curb(spec,parent)
 local hx,hz,y=spec.HX,spec.HZ,spec.Field
 for side=1,4 do
  local along=side<=2 and hz or hx
  local cursor=-along
  local spans=table.clone(spec.Exits[side]);table.insert(spans,{along+2,along+2})
  for _,s in spans do
   local a,b=cursor,math.min(s[1]-2,along)
   if b-a>1 then
    local mid,len=(a+b)/2,b-a
    local cf=side==1 and CFrame.new(-hx-1,y+.25,mid)or side==2 and CFrame.new(hx+1,y+.25,mid)or side==3 and CFrame.new(mid,y+.25,-hz-1)or CFrame.new(mid,y+.25,hz+1)
    local size=side<=2 and V3(2,1.5,len)or V3(len,1.5,2)
    cosmetic(parent,"Field edge",size,spec.Frame*cf,spec.Pal.Edge,true)
   end
   cursor=math.max(cursor,s[2]+2)
  end
 end
end
function W.buildHorizon(parent,root)
 local spec=horizonSpec(root);if not spec then return end
 local folder=Instance.new("Folder");folder.Name="Horizon201";folder:SetAttribute("RTS_DecorativeOnly140",true)
 folder:SetAttribute("Key",spec.Key)
 -- far underlay: sea on ocean maps, otherwise distant land, reaching past the fog
 local under=cosmetic(folder,"Far underlay",V3(2048,1,2048),spec.Frame*CFrame.new(0,math.min(spec.Ocean and spec.Sea or spec.Field,0)-1.5,0), -- never above the Ground top: Field can be ~6 and the plane then covered the whole map
  spec.Ocean and spec.Pal.Water or spec.Pal.Grass[1]:Lerp(spec.Pal.Stone[3],.15),false)
 under.Material=Enum.Material.SmoothPlastic
 local mesh=Instance.new("BlockMesh");mesh.Scale=V3(4,1,4);mesh.Parent=under
 folder.Parent=parent
 local hx,hz=spec.HX,spec.HZ
 if not spec.Tall then curb(spec,folder)end
 -- Phones and Low quality: coarser near hills and no far mountain ring (the horizon was ~12k parts on every map).
 local light=Players.LocalPlayer and Players.LocalPlayer:GetAttribute("RTS_Quality")=="Low"or require(game:GetService("ReplicatedStorage").RTS.RTSInput216).touch()
 -- shortcut: maps with sea or a river running off the edge keep the stepped horizon; facetRing does not cut river beds
 if spec.Tall or not spec.Ocean and #spec.Exits[1]+#spec.Exits[2]+#spec.Exits[3]+#spec.Exits[4]==0 then facetRing(spec,folder,light);return folder end
 ring(spec,folder,hx,hz,hx+264,hz+264,light and 16 or 8,not light)
 if light or not folder.Parent then return folder end
 ring(spec,folder,hx+264,hz+264,hx+1160,hz+1160,32,false)
 return folder
end

-- Driver ----------------------------------------------------------------------------------------------------
function W.start()
 local player=Players.LocalPlayer
 local self={Folder=Instance.new("Folder"),Serial=0,Next=0}
 self.Folder.Name="IronvaleWorld201";self.Folder.Parent=workspace
 local function clear()
  self.Serial+=1
  for _,c in self.Conns or{}do c:Disconnect()end;self.Conns={}
  W.restore(self.State);self.State=nil
  if self.Horizon then self.Horizon:Destroy();self.Horizon=nil end
 end
 local function build(root)
  clear();self.Root=root
  if not root then return end
  local serial=self.Serial
  local function rebuildHorizon()
   self.HorizonAt=os.clock()+1
  end
  self.Conns[#self.Conns+1]=root:GetAttributeChangedSignal("RTS_Biome"):Connect(function()self.Root=nil end)
  self.Conns[#self.Conns+1]=root.DescendantAdded:Connect(function(p)
   if not p:IsA("BasePart")then return end
   if p:GetAttribute("RTS_MapObjectType")=="Water"then rebuildHorizon()end
   if self.State then W.paintLate(self.State,p)end
  end)
  task.spawn(function()
   local ok,st=pcall(W.style,root,Environment.profileKey(root))
   if serial~=self.Serial then if ok then W.restore(st)end;return end
   if ok then self.State=st else warn("RTSWorldLook201 style: "..tostring(st))end
   local ok2,h=pcall(W.buildHorizon,self.Folder,root)
   if serial~=self.Serial then if ok2 and h then h:Destroy()end;return end
   if ok2 then self.Horizon=h else warn("RTSWorldLook201 horizon: "..tostring(h))end
  end)
 end
 self.Conn=Run.Heartbeat:Connect(function()
  local now=os.clock()
  if self.State then W.step(self.State,player:GetAttribute("RTS_Quality")or"High",player:GetAttribute("RTS_ReducedMotion")==true,now)end
  if now<self.Next then return end;self.Next=now+.25
  local phase=player:GetAttribute("RTS_MatchPhase")or"Lobby"
  local root=workspace:FindFirstChild((phase=="Playing"or phase=="Results")and"RTSMap"or"RTSLobby")
  local g=root and root:FindFirstChild("Ground")
  if not(g and g:IsA("BasePart"))then root=nil end
  if root~=self.Root then build(root)
  elseif self.HorizonAt and now>=self.HorizonAt and self.State then
   self.HorizonAt=nil
   if self.Horizon then self.Horizon:Destroy()end
   local serial=self.Serial
   task.spawn(function()
    local ok,h=pcall(W.buildHorizon,self.Folder,root)
    if serial~=self.Serial or not ok then if ok and h then h:Destroy()end;return end
    self.Horizon=h
   end)
  end
 end)
 function self.destroy()self.Conn:Disconnect();clear();self.Folder:Destroy()end
 return self
end
return W
