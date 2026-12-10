-- Reversible client-only terrain finish. Never changes geometry or gameplay tags.
local MS=game:GetService("MaterialService")
local T={}
local rgb=Color3.fromRGB
local looks={
 Default={Earth=rgb(122,113,91),Road=rgb(153,151,137),Grass=rgb(119,135,95)},
 Pine={Earth=rgb(112,108,86),Road=rgb(140,148,133),Grass=rgb(107,128,88)},
 Coast={Earth=rgb(162,150,117),Road=rgb(171,166,143),Grass=rgb(139,151,104)},
 Snow={Earth=rgb(139,146,142),Road=rgb(158,169,174),Grass=rgb(182,198,187)},
 Ash={Earth=rgb(107,103,96),Road=rgb(131,130,122),Grass=rgb(120,120,93)},
 Desert={Earth=rgb(179,155,112),Road=rgb(185,172,141),Grass=rgb(161,153,102)},
}
function T.protected(p,root)
 local a=p
 while a do
  if a:GetAttribute("RTS_SurfaceOverride70")==true or a:GetAttribute("RTS_ArtPreserveMaterials135")==true then return true end
  if a==root then break end
  a=a.Parent
 end
 return false
end
local function role(p,root)
 if p:IsA("MeshPart") or p:IsA("UnionOperation") or p.Transparency>=.95 then return end
 if p:GetAttribute("RTS_MountainMaterial71") or p:GetAttribute("RTS_MountainMaterial72") then return end
 local kind=p:GetAttribute("RTS_MapObjectType")
 if kind=="Water" then
  local liquid=tostring(p:GetAttribute("RTS_LiquidType63")or""):lower()
  if not p:GetAttribute("RTS_Lava63") and not(liquid:find("lava")or liquid:find("acid")or liquid:find("poison"))then return "Water" end
  return
 end
 if kind=="FarmPlot"or p:GetAttribute("RTS_ObjectType")=="FarmSpot"then return end
 local mountain=false;local a=p
 while a and a~=root do
  local k=a:GetAttribute("RTS_MapObjectType")
  if k=="Castle"or k=="Tree"or a:GetAttribute("RTS_ImportedTree73")or a:GetAttribute("RTS_ArtistAsset95")then return end
  if k=="Mountain"or k=="Cave"then mountain=true end
  a=a.Parent
 end
 -- pass189: Map Workshop bakes matte low-poly stone and tags it; it keeps the stone role (ridge dressing, palette).
 local baked=p:GetAttribute("RTS_LowPolyStone189")==true
 if mountain and(baked or p.Material==Enum.Material.Rock or p.Material==Enum.Material.Granite or p.Material==Enum.Material.Slate)then return "Rock"end
 -- pass189: loose boulders, rock clusters and ruin rubble get the same matte low-poly stone (walk surfaces excluded)
 if root:GetAttribute("RTS_RuntimeBattlefield")==true and kind~="Ground"and kind~="Road"and p:GetAttribute("RTS_WalkSurface")~=true and p~=root:FindFirstChild("Ground")
  and(baked or p.Material==Enum.Material.Rock or p.Material==Enum.Material.Granite or p.Material==Enum.Material.Slate or p.Material==Enum.Material.Basalt or p.Material==Enum.Material.Cobblestone)then return "Rock"end
 if p==root:FindFirstChild("Ground")or kind=="Ground"or kind=="Road"or p:GetAttribute("RTS_WalkSurface")==true then
  if p.Material==Enum.Material.Cobblestone or kind=="Road"and p.Material==Enum.Material.Ground then return "Road"end
  if p.Material==Enum.Material.Grass or p.Material==Enum.Material.LeafyGrass then return "Grass"end
  if p.Material==Enum.Material.Ground or p.Material==Enum.Material.Mud then return "Earth"end
  if p.Material==Enum.Material.Sand or p.Material==Enum.Material.Sandstone then return "Sand"end
  if p.Material==Enum.Material.Snow then return "Snow"end
 end
end
-- Voxel ground (visual audit fix 1): the pass-190 painted Slate/Grass reads photo-real under flat-colour
-- stud art. On battlefields it becomes SmoothPlastic in a few close hues with per-block value jitter.
local VOXEL={
 Default={Grass={rgb(82,114,64),rgb(88,121,68),rgb(76,106,60)},Earth={rgb(122,104,88),rgb(112,95,78)},
  Rock={rgb(122,104,88),rgb(110,94,80),rgb(134,116,96),rgb(104,98,92)},Sand={rgb(184,164,124),rgb(176,156,116)},
  Road={rgb(150,136,112),rgb(140,128,106)},Snow={rgb(226,232,236),rgb(214,224,230)}},
}
VOXEL.Pine={Grass={rgb(68,108,58),rgb(74,116,62),rgb(64,101,55)}}
VOXEL.Coast={Sand={rgb(196,180,140),rgb(188,170,130)}}
VOXEL.Snow={Rock={rgb(118,126,138),rgb(112,120,132),rgb(124,131,142)},Earth={rgb(168,176,186),rgb(160,169,180)},Road={rgb(172,178,188)},Grass={rgb(150,170,150),rgb(140,160,142)}}
VOXEL.Desert={Rock={rgb(170,138,102),rgb(156,124,92),rgb(182,150,110)},Grass={rgb(132,136,82),rgb(122,128,76)}}
VOXEL.Ash={Road={rgb(98,92,88),rgb(90,86,82)},Rock={rgb(104,96,90),rgb(92,86,82),rgb(116,106,98)},Earth={rgb(62,57,55),rgb(68,62,59),rgb(57,53,52)},Grass={rgb(104,108,80),rgb(96,100,74)}}
local VOXEL_CLASS={Slate="Rock",Rock="Rock",Basalt="Rock",Granite="Rock",Grass="Grass",LeafyGrass="Grass",
 Ground="Earth",Mud="Earth",Sand="Sand",Sandstone="Sand",Cobblestone="Road",Pavement="Road",Snow="Snow",Ice="Snow",Glacier="Snow"}
function T.voxelColor(key,class,position,authored)
 local set=(VOXEL[key]and VOXEL[key][class])or VOXEL.Default[class]
 -- Deterministic per block, so every client sees the same map.
 local h=math.abs(math.floor(position.X*7.13+position.Y*3.71+position.Z*11.37))
 -- Grass keeps only the palette: authored map grass is often lime (86,168,64) and read neon under the afternoon sun.
 local c=set[h%#set+1]:Lerp(authored,class=="Grass"and 0 or .2)
 -- Grass strips are long, so strong per-block jitter reads as stripes: keep grass to one hue, +-2%.
 -- roads are one even tone, or the 8-stud road cells read as a checkerboard
 if class=="Grass"or class=="Road"then c=set[1]end
 -- thin stacked rock plates striped at +-6%, so rock stays within +-3%
 local j=class=="Road"and 1 or class=="Grass"and .98+(h%5)/100 or class=="Rock"and .97+(h%7)/100 or .94+(h%13)/100
 return Color3.new(math.min(c.R*j,1),math.min(c.G*j,1),math.min(c.B*j,1))
end
local function voxelEligible(p,root)
 if root:GetAttribute("RTS_RuntimeBattlefield")~=true or p:GetAttribute("RTS_WarTable190")~=true then return end
 if p:IsA("MeshPart")or p.Transparency>=.95 or p:GetAttribute("RTS_Lava63")then return end
 local kind=p:GetAttribute("RTS_MapObjectType")
 if kind=="Water"or kind=="FarmPlot"or p:GetAttribute("RTS_ObjectType")=="FarmSpot"then return end
 local a=p.Parent
 while a and a~=root do
  local k=a:GetAttribute("RTS_MapObjectType")
  if k=="Castle"or k=="Tree"or k=="Water"or a:GetAttribute("RTS_BuildingType")or a:GetAttribute("RTS_StudArt189")or a:GetAttribute("RTS_ImportedTree73")or a:GetAttribute("RTS_ArtistAsset95")then return end
  a=a.Parent
 end
 local class=VOXEL_CLASS[p.Material.Name]
 -- Stone you walk on is floor, not cliff: keep it a different value from the rock around it.
 if class=="Rock"and(kind=="Ground"or kind=="Road"or p:GetAttribute("RTS_WalkSurface")==true or p==root:FindFirstChild("Ground"))then return "Earth"end
 return class
end
local function remember(state,p)
 if state.Parts[p]then return end
 state.Parts[p]={Color=p.Color,Material=p.Material,MaterialVariant=p.MaterialVariant,Reflectance=p.Reflectance,Transparency=p.Transparency}
 -- Material is cosmetic here: preserve the original friction/density even
 -- for a collidable terrain piece or a locally simulated player character.
 state.Physics[p]=p.CustomPhysicalProperties or false
 p.CustomPhysicalProperties=p.CurrentPhysicalProperties
end
local function variant(p,name)
 local v=MS:FindFirstChild(name)
 if v and v:IsA("MaterialVariant")then p.Material=v.BaseMaterial;p.MaterialVariant=name end
end
local function cosmetic(state,name,size,cf,color,alpha,metric)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Transparency=alpha
 p.Material=Enum.Material.Ground;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
 p:SetAttribute("RTS_DecorativeOnly140",true);p.Parent=state.Folder
 metric=metric or"TrimParts";state.Metrics[metric]=(state.Metrics[metric]or 0)+1
 return p
end
-- Scatter (visual audit fix 3, v2): small clumps of thin grass blades in the ground's own hues, a few
-- flower patches (thin stems, tiny heads, one soft colour per patch) and low flat stones.
-- Cosmetic only (no collision/query/shadow). shortcut: placed at match start, so a building raised
-- later can sit over a clump; upgrade to hiding props under building footprints if it shows.
-- Voxel water: opaque deep body, a lighter shallow band and a foam line on every shore edge, a few glints.
local WATER={Default={rgb(46,98,128),rgb(74,132,140)},Snow={rgb(64,110,142),rgb(132,176,192)},Ash={rgb(46,70,84),rgb(78,100,108)}}
local function voxelWater(state,pools,key)
 local deep,shallow=table.unpack(WATER[key]or WATER.Default)
 local function wet(at,self)
  for _,o in pools do
   if o~=self then local l=o.CFrame:PointToObjectSpace(at)
    if math.abs(l.X)<=o.Size.X/2 and math.abs(l.Z)<=o.Size.Z/2 then return true end end
  end
 end
 for _,p in pools do
  remember(state,p)
  p.Material=Enum.Material.SmoothPlastic;p.MaterialVariant="";p.Reflectance=0;p.Transparency=0;p.Color=deep
  local top=p.Size.Y/2
  for _,d in {Vector3.xAxis,-Vector3.xAxis,Vector3.zAxis,-Vector3.zAxis}do
   local half=math.abs(d.X)>0 and p.Size.X/2 or p.Size.Z/2
   local len=math.abs(d.X)>0 and p.Size.Z or p.Size.X
   if wet(p.CFrame*(d*(half+1)),p)then continue end
   local band=math.min(2.4,half*.6)
   local cf=p.CFrame*CFrame.lookAt(d*(half-band/2)+Vector3.new(0,top+.02,0),d*half+Vector3.new(0,top+.02,0))
   cosmetic(state,"Shallows",Vector3.new(len,.04,band),cf,shallow,0,"Water").Material=Enum.Material.SmoothPlastic
   cosmetic(state,"Muddy bank",Vector3.new(len+2,.05,1.3),cf*CFrame.new(0,-.01,-band/2-.62),rgb(88,84,56),0,"Water").Material=Enum.Material.SmoothPlastic
   cosmetic(state,"Foam line",Vector3.new(len,.06,.25),cf*CFrame.new(0,.01,-band/2+.17),rgb(176,206,204),.1,"Water").Material=Enum.Material.SmoothPlastic
  end
  local rng=Random.new(math.abs(math.floor(p.Position.X*3.1+p.Position.Z*7.3)))
  for _=1,math.floor(p.Size.X*p.Size.Z/48)do
   local at=Vector3.new(rng:NextNumber(-.3,.3)*p.Size.X,top+.05,rng:NextNumber(-.3,.3)*p.Size.Z)
   cosmetic(state,"Glint",Vector3.new(rng:NextNumber(.8,1.6),.04,.22),p.CFrame*CFrame.new(at),deep:Lerp(rgb(255,255,255),.55),.15,"Water").Material=Enum.Material.SmoothPlastic
  end
 end
end
-- Ground surface: walkable tops and caps get a natural surface over the voxel colour, so fields and cliff tops stop
-- reading as one flat colour. Green maps: the game's meadow grass texture, tinted down and half see-through,
-- world-aligned so neighbouring parts tile on. Snow, ash and desert: Roblox's own Snow, Basalt and Sand materials.
local MEADOW,MEADOW_TILE="rbxassetid://74273935343108",28 -- RTSArtStyle Meadow
local GROUND_MATERIAL={Snow=Enum.Material.Snow,Ash=Enum.Material.Basalt,Desert=Enum.Material.Sand}
-- Surface detail (assets/textures/make_terrain_textures.py), hidden on Low by T.step:
-- grass gets large soft sun-dried and lush patches, so a field is not one flat green;
-- cliff sides get blocky stone with strata seams, darker toward the base of each block.
local PATCHES,PATCH_TILE="rbxassetid://73044947345486",260
local CLIFF,CLIFF_TILE="rbxassetid://114369301166611",24
local function surface(state,p,face,image,u,v,offset,alpha)
 local t=Instance.new("Texture");t.Name="Surface140";t.Face=face;t.Texture=image;t.StudsPerTileU=u;t.StudsPerTileV=v
 t.OffsetStudsU=offset%u;t.Transparency=alpha;t.ZIndex=1;t:SetAttribute("RTS_DecorativeOnly140",true);t.Parent=p
 state.Surface[#state.Surface+1]={Object=t,Alpha=alpha}
 return t
end
local function patches(state,p)
 surface(state,p,Enum.NormalId.Top,PATCHES,PATCH_TILE,PATCH_TILE,-(p.Position.X-p.Size.X/2),.45).OffsetStudsV=-(p.Position.Z-p.Size.Z/2)%PATCH_TILE
end
local function cliffFaces(state,p)
 if p.Size.Y<3 or p.CFrame.UpVector.Y<.98 then return end
 for _,face in{Enum.NormalId.Front,Enum.NormalId.Back}do surface(state,p,face,CLIFF,CLIFF_TILE,p.Size.Y,-(p.Position.X-p.Size.X/2),.15)end
 for _,face in{Enum.NormalId.Left,Enum.NormalId.Right}do surface(state,p,face,CLIFF,CLIFF_TILE,p.Size.Y,-(p.Position.Z-p.Size.Z/2),.15)end
end
local function meadow(state,p,style)
 if GROUND_MATERIAL[style]then p.Material=GROUND_MATERIAL[style];return end
 patches(state,p)
 local t=Instance.new("Texture");t.Name="GroundTexture140";t.Face=Enum.NormalId.Top;t.Texture=MEADOW
 t.StudsPerTileU=MEADOW_TILE;t.StudsPerTileV=MEADOW_TILE;t.Transparency=.45;t.Color3=rgb(150,170,130)
 t.OffsetStudsU=-(p.Position.X-p.Size.X/2)%MEADOW_TILE;t.OffsetStudsV=-(p.Position.Z-p.Size.Z/2)%MEADOW_TILE
 t:SetAttribute("RTS_DecorativeOnly140",true);t.Parent=p
 state.Meadow[#state.Meadow+1]=t
end
-- Cloud shadows: one tiling soft-cloud texture (assets/textures/cloud_shadow.png) on every open ground top,
-- world-aligned like the meadow, and T.step drifts them all with the wind. Units and buildings stay unshaded.
local CLOUD,CLOUD_TILE,CLOUD_ALPHA="rbxassetid://90745079535490",320,.5
local function cloud(state,p)
 local t=Instance.new("Texture");t.Name="CloudShadow140";t.Face=Enum.NormalId.Top;t.Texture=CLOUD
 local alpha=state.Key=="Snow"and .72 or CLOUD_ALPHA -- white snow shows the same shade far darker
 t.StudsPerTileU=CLOUD_TILE;t.StudsPerTileV=CLOUD_TILE;t.Transparency=alpha;t.ZIndex=2
 t:SetAttribute("RTS_DecorativeOnly140",true);t.Parent=p
 state.Clouds[#state.Clouds+1]={Object=t,Alpha=alpha,U=-(p.Position.X-p.Size.X/2),V=-(p.Position.Z-p.Size.Z/2)}
end
-- Border dressing: the land past the playable rectangle (RTSConnectedLandscape154, built by RTSHorizon132)
-- gets the battlefield's own ground textures and drifting cloud shadows, plus a ring of pine clusters
-- (boulders on ash and desert maps) that thins out with distance, so the world reads as continuing.
-- Client-only and decorative; parented into the landscape folder so it goes when the landscape is rebuilt.
local function wet(part)local n=part.Name:lower();return n:find("water")or n:find("sea")or n:find("strait")end
local function dressBorder(state,land,quality)
 local g=state.Root:FindFirstChild("Ground");local art=script.Parent:FindFirstChild("RTSEnvironmentArt135")
 if not g or not g:IsA("BasePart")or not land.Parent then return end
 local green=not GROUND_MATERIAL[state.Key]and state.Key~="Snow"
 for i,p in land:GetDescendants()do
  if i%300==0 then task.wait()end
  if p:IsA("Part")and p.CFrame.UpVector.Y>.99 and not wet(p)and p.Transparency<.5 then
   if green then meadow(state,p,state.Key)end
   cloud(state,p)
  end
 end
 local folder=Instance.new("Folder");folder.Name="BorderDressing140";folder:SetAttribute("RTS_DecorativeOnly140",true)
 state.BorderFolder=folder
 local rocky=state.Key=="Ash"or state.Key=="Desert"
 local sources={}
 local pool=art and(rocky and art:FindFirstChild("RockVariants189")or art:FindFirstChild("WoodedHeadland"))
 if pool then for _,c in pool:GetChildren()do if rocky and c:IsA("BasePart")or not rocky and c:IsA("Model")and c.Name=="Pine tree"then sources[#sources+1]=c end end end
 if #sources==0 then folder.Parent=land;return end
 -- Landscape parts are CanQuery=false (raycasts skip them), so find the surface from their world bounds:
 -- the highest part over a spot decides; trees go only on open land at field height, never on water or ridges.
 local boxes,field,biggest={},nil,0
 for _,p in land:GetDescendants()do if p:IsA("BasePart")then
  local c,h=p.CFrame,p.Size/2
  local ex=math.abs(c.RightVector.X)*h.X+math.abs(c.UpVector.X)*h.Y+math.abs(c.LookVector.X)*h.Z
  local ez=math.abs(c.RightVector.Z)*h.X+math.abs(c.UpVector.Z)*h.Y+math.abs(c.LookVector.Z)*h.Z
  local ey=math.abs(c.RightVector.Y)*h.X+math.abs(c.UpVector.Y)*h.Y+math.abs(c.LookVector.Y)*h.Z
  -- exact footprint: the part's own two most horizontal axes (ridges are meshes lying on their side)
  local ys={math.abs(c.RightVector.Y),math.abs(c.UpVector.Y),math.abs(c.LookVector.Y)}
  local up=ys[1]>=ys[2]and ys[1]>=ys[3]and 1 or ys[2]>=ys[3]and 2 or 3
  boxes[#boxes+1]={c.X-ex,c.X+ex,c.Z-ez,c.Z+ez,c.Y+ey,wet(p),c,h,up}
  -- field height: the largest open land slab (the layout's Ground part sits below the playable tiles)
  if p:IsA("Part")and not wet(p)and not p.Name:lower():find("underlay")and ex*ez>biggest then biggest,field=ex*ez,c.Y+ey end
 end end
 if not field then folder.Parent=land;return end
 local function ground(x,z)
  local top,water=-math.huge,false
  for _,b in boxes do if x>=b[1]and x<=b[2]and z>=b[3]and z<=b[4]and b[5]>top then
   local l=b[7]:PointToObjectSpace(Vector3.new(x,b[7].Y,z));local h=b[8]
   local inside=(b[9]==1 or math.abs(l.X)<=h.X)and(b[9]==2 or math.abs(l.Y)<=h.Y)and(b[9]==3 or math.abs(l.Z)<=h.Z)
   if inside then top,water=b[5],b[6]end
  end end
  if water or top==-math.huge or math.abs(top-field)>2.5 then return end
  return top
 end
 local frame=g.CFrame;local hx,hz=g.Size.X/2,g.Size.Z/2
 local rng=Random.new(#tostring(state.Root:GetAttribute("RTS_MapName"))*7919+math.floor(hx*3+hz))
 local clusters=quality=="High"and 80 or 40;local placed,tried=0,0
 for c=1,clusters do
  if c%8==0 then task.wait()end
  -- a point on the perimeter, pushed out; most clusters hug the edge, a few stand far out
  local side=rng:NextInteger(1,4);local along=rng:NextNumber(-1,1);local out=10+rng:NextNumber()^2*190
  local cx=side<=2 and(side==1 and -hx-out or hx+out)or along*(hx+out)
  local cz=side>2 and(side==3 and -hz-out or hz+out)or along*(hz+out)
  local grow=1+out/110 -- trees further out stand taller, so the ring reads at the zoomed-out camera
  for _=1,rng:NextInteger(rocky and 1 or 4,rocky and 3 or 9)do
   local lx,lz=cx+rng:NextNumber(-18,18)*grow,cz+rng:NextNumber(-18,18)*grow
   if math.abs(lx)<hx+6 and math.abs(lz)<hz+6 then continue end -- never on the playable ground
   local at=frame*CFrame.new(lx,0,lz)
   tried+=1;local y=ground(at.X,at.Z);if not y then continue end
   local hit={Position=Vector3.new(at.X,y,at.Z)}
   local src=sources[rng:NextInteger(1,#sources)];local o=src:Clone()
   local yaw=CFrame.Angles(0,rng:NextNumber(0,6.28),0)
   if o:IsA("Model")then
    o:ScaleTo(o:GetScale()*rng:NextNumber(.8,1.3)*grow)
    o:PivotTo(CFrame.new(hit.Position)*yaw)
    local cf,size=o:GetBoundingBox();o:PivotTo(o:GetPivot()+Vector3.new(0,hit.Position.Y-(cf.Y-size.Y/2)-.2,0))
   else
    local k=rng:NextNumber(5,11)*grow;o.Size=Vector3.new(k*rng:NextNumber(.8,1.4),k*rng:NextNumber(.5,.9),k*rng:NextNumber(.8,1.3))
    o.CFrame=CFrame.new(hit.Position+Vector3.new(0,o.Size.Y*.3,0))*yaw
   end
   for _,d in(o:IsA("BasePart")and{o}or o:GetDescendants())do if d:IsA("BasePart")then
    d.Anchored=true;d.CanCollide=false;d.CanQuery=false;d.CanTouch=false;d.CastShadow=quality=="High"
   end end
   o.Parent=folder;placed+=1
  end
 end
 state.Metrics.Border=placed;folder:SetAttribute("Placed",placed);folder:SetAttribute("Tried",tried)
 if land.Parent then folder.Parent=land;state.BorderDone=true else folder:Destroy()end
end
local function scatter(state,grass,key)
 local g=state.Root:FindFirstChild("Ground")
 if not g or not g:IsA("BasePart")or #grass==0 then return end
 local isGrass={}for _,p in grass do isGrass[p]=true end
 local blocked=RaycastParams.new();blocked.FilterType=Enum.RaycastFilterType.Exclude;blocked.FilterDescendantsInstances={state.Folder}
 local flowers=key~="Snow"and key~="Ash"
 local petals={rgb(226,212,150),rgb(234,230,218),rgb(198,160,196),rgb(160,178,214)}
 local stem=rgb(70,104,52)
 local parts,tries=0,0
 local function piece(name,size,cf,color)
  local d=cosmetic(state,name,size,cf,color,0,"Scatter");d.Material=Enum.Material.SmoothPlastic;parts+=1;return d
 end
 local function blade(rng,at,center,color,h)
  -- blades lean out from the clump centre, so a clump reads as a tuft
  local off=(at-center)*Vector3.new(1,0,1)
  local up=off.Magnitude>.05 and(Vector3.yAxis+off.Unit*rng:NextNumber(.12,.4)).Unit or Vector3.yAxis
  local cf=CFrame.fromMatrix(at,up:Cross(Vector3.zAxis).Unit,up)*CFrame.Angles(0,rng:NextNumber(0,6.28),0)
  piece("Grass blade",Vector3.new(.34,h,.34),cf*CFrame.new(0,h/2,0),color)
 end
 -- A world grid over the map: grass comes in long thin strips, so a per-part grid misses it.
 for x=-g.Size.X/2+5,g.Size.X/2-5,10 do for z=-g.Size.Z/2+5,g.Size.Z/2-5,10 do
  if parts>=2600 then return end
  local at=g.CFrame:PointToWorldSpace(Vector3.new(x,0,z))
  local rng=Random.new(math.abs(math.floor(at.X*3.31+at.Z*5.77)))
  if rng:NextNumber()<.4 then continue end
  at=Vector3.new(at.X+rng:NextNumber(-4,4),g.Position.Y+80,at.Z+rng:NextNumber(-4,4))
  tries+=1;if tries%200==0 then task.wait()end
  local hit=workspace:Raycast(at,Vector3.new(0,-160,0),blocked)
  while hit and not isGrass[hit.Instance]and hit.Instance.Transparency>=.95 do -- invisible boundary volumes
   blocked:AddToFilter(hit.Instance);hit=workspace:Raycast(at,Vector3.new(0,-160,0),blocked)
  end
  if not hit or not isGrass[hit.Instance]or hit.Normal.Y<.99 then continue end -- something else stands here
  local base=hit.Instance.Color
  local kind=rng:NextNumber()
  local function spot(r)local a=rng:NextNumber(0,6.28);local d=rng:NextNumber(0,r);return hit.Position+Vector3.new(math.cos(a)*d,0,math.sin(a)*d)end
  if kind<.72 or(kind<.9 and not flowers)then -- grass clump
   for _=1,rng:NextInteger(8,11)do
    local shade=rng:NextNumber()<.4 and base:Lerp(rgb(40,72,30),rng:NextNumber(.12,.24))or base:Lerp(rgb(168,198,104),rng:NextNumber(.15,.3))
    blade(rng,spot(.75),hit.Position,shade,rng:NextNumber(1.1,2.2))
   end
  elseif kind<.9 then -- flower patch: a few blades, then thin stems with tiny heads in one soft colour
   local petal=petals[rng:NextInteger(1,#petals)]
   for _=1,4 do blade(rng,spot(.9),hit.Position,base:Lerp(rgb(36,64,28),.2),rng:NextNumber(.8,1.3))end
   for _=1,rng:NextInteger(5,7)do
    local h=rng:NextNumber(.9,1.4);local p=spot(1.1)
    piece("Flower stem",Vector3.new(.14,h,.14),CFrame.new(p+Vector3.new(0,h/2,0)),stem)
    piece("Flower",Vector3.new(.55,.3,.55),CFrame.new(p+Vector3.new(0,h+.1,0))*CFrame.Angles(0,rng:NextNumber(0,1.57),0),petal)
   end
  else -- low flat stones
   for _=1,rng:NextInteger(2,3)do
    local sz=Vector3.new(rng:NextNumber(.8,1.5),rng:NextNumber(.25,.45),rng:NextNumber(.6,1.1))
    piece("Stone",sz,CFrame.new(spot(1.2)+Vector3.new(0,sz.Y/2-.05,0))*CFrame.Angles(0,rng:NextNumber(0,6.28),0),rgb(124,122,116):Lerp(base,.25))
   end
  end
 end end
end
-- Grass caps (ground fix): every rock block with an open top gets a thin grass (snow/sand) slab
-- that overhangs 0.2 studs, so ridges read as green plateaus over cliff faces, not brown clutter.
-- Mountains read by height: stone darkens toward the field (shade at the foot) and lightens toward the peaks,
-- so a stack of rock steps reads as one massif with form instead of flat grey stairs.
local PEAK={Default=rgb(186,170,148),Snow=rgb(206,214,226),Desert=rgb(214,186,146),Ash=rgb(150,140,130)}
local function shadeMountains(state,rocks,grass,key)
 local tops={}
 for i,p in grass do if i%7==0 then tops[#tops+1]=p.Position.Y+p.Size.Y/2 end end
 table.sort(tops)
 local g=state.Root:FindFirstChild("Ground")
 local field=tops[math.max(1,math.floor(#tops/2))]or(g and g.Position.Y+g.Size.Y/2)or 0
 local peak=PEAK[key]or PEAK.Default
 for _,p in rocks do
  if not p.Parent then continue end
  local top=p.Position.Y+p.Size.Y/2
  local lift=math.clamp((top-field)/36,0,1)
  p.Color=p.Color:Lerp(rgb(58,54,52),(1-lift)*.16):Lerp(peak,lift*lift*.42)
 end
end
local function capRocks(state,rocks,key)
 -- volcanic rock stays bare: green or grey crusts read as moss on a lava map
 if key=="Ash"then return end
 local capClass=key=="Snow"and"Snow"or key=="Desert"and"Sand"or"Grass"
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={state.Folder}
 for i,p in rocks do
  if i%150==0 then task.wait()end
  if not p.Parent or p.CFrame.UpVector.Y<.98 or p.Size.X<3.5 or p.Size.Z<3.5 then continue end -- boulders stay bare
  local top=p.CFrame:PointToWorldSpace(Vector3.new(0,p.Size.Y/2,0))
  local hit=workspace:Raycast(top+Vector3.new(0,8,0),Vector3.new(0,-8.5,0),params)
  while hit and hit.Instance~=p and hit.Instance.Transparency>=.95 do -- invisible boundary volumes
   params:AddToFilter(hit.Instance);hit=workspace:Raycast(top+Vector3.new(0,8,0),Vector3.new(0,-8.5,0),params)
  end
  if not hit or hit.Instance~=p then continue end -- something covers this top
  local t=math.min(.9,p.Size.Y*.3)
  local cap=cosmetic(state,"Grass cap",Vector3.new(p.Size.X+.4,t,p.Size.Z+.4),p.CFrame*CFrame.new(0,p.Size.Y/2-t/2+.06,0),T.voxelColor(key,capClass,top,p.Color):Lerp(rgb(52,74,44),.22),0,"Caps") -- a shade under the field, so the field stays brightest
  cap.Material=Enum.Material.SmoothPlastic
  local v=math.noise(top.X/70,top.Z/70,.37)+.5*math.noise(top.X/26,top.Z/26,1.91) -- slow noise, so cap tones drift gradually across the map
  meadow(state,cap,capClass=="Snow"and"Snow"or capClass=="Sand"and"Desert"or key);cloud(state,cap)
  if capClass=="Grass"then cap.Color=cap.Color:Lerp(v>0 and rgb(146,178,92)or rgb(38,62,32),math.min(.2,math.abs(v)*.35))end
  -- a dark soil band under the lip, like the side of a grass block
  if capClass=="Grass"and p.Size.Y>2.5 then
   local soil=cosmetic(state,"Soil lip",Vector3.new(p.Size.X+.2,.5,p.Size.Z+.2),p.CFrame*CFrame.new(0,p.Size.Y/2-t-.2,0),rgb(92,70,50),0,"Caps")
   soil.Material=Enum.Material.SmoothPlastic
  end
 end
end
local function finishEdges(state,roads,waters,support)
 local g=state.Root:FindFirstChild("Ground")
 if not g or not g:IsA("BasePart")then return end
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances=support
 local roadSet={}for _,p in roads do roadSet[p]=true end
 local waterSet={}for _,p in waters do waterSet[p]=true end
 local directions={Vector3.new(1,0,0),Vector3.new(-1,0,0),Vector3.new(0,0,1),Vector3.new(0,0,-1)}
 -- Only exposed, supported edges get a narrow worn margin. No random patches,
 -- no strips across a neighbouring road, water, elevated drop or custom surface.
 local function edges(parts,water,budget)
  local used=0
  table.sort(parts,function(a,b)if a.Position.X==b.Position.X then return a.Position.Z<b.Position.Z end return a.Position.X<b.Position.X end)
  for _,p in parts do
   if used>=budget then break end
   if math.abs(p.CFrame.UpVector.Y)<.999 then continue end
   local top=p.Position.Y+p.Size.Y/2
   for _,d in directions do
    if used>=budget then break end
    local half=(d.X~=0 and p.Size.X or p.Size.Z)/2
    local point=p.CFrame:PointToWorldSpace(d*(half+.28)+Vector3.new(0,p.Size.Y/2,0))
    local hit=workspace:Raycast(point+Vector3.new(0,2,0),Vector3.new(0,-4,0),params)
    if not hit or T.protected(hit.Instance,state.Root)or roadSet[hit.Instance]or waterSet[hit.Instance]or math.abs(hit.Position.Y-top)>(water and .68 or .32) then continue end
    -- Keep all cosmetic trim inside the authored map; never bridge a water exit.
    local q=g.CFrame:PointToObjectSpace(hit.Position)
    if math.abs(q.X)>g.Size.X/2-.8 or math.abs(q.Z)>g.Size.Z/2-.8 then continue end
    local length=math.min(d.X~=0 and p.Size.Z or p.Size.X,24)
    if length<2 then continue end
    local centre=hit.Position+Vector3.new(0,.022,0)
    local worldDirection=p.CFrame:VectorToWorldSpace(d)
    local cf=CFrame.lookAt(centre,centre+Vector3.new(worldDirection.X,0,worldDirection.Z))
    local tone=hit.Instance.Color:Lerp(state.Look.Earth,water and .56 or .35)
    cosmetic(state,water and "Damp bank"or"Worn path edge",Vector3.new(length*(water and .92 or 1),.024,water and 1.05 or .42),cf,tone,water and .14 or .38)
    if water and length<=14 and used%2==0 then
     local inset=cosmetic(state,"Waterline silt",Vector3.new(length*.62,.026,.75),cf*CFrame.new(0,top-hit.Position.Y+.004,.24),tone:Lerp(p.Color,.40),.12)
     inset.Material=Enum.Material.SmoothPlastic
    end
    used+=1
   end
  end
 end
 edges(roads,false,64);edges(waters,true,32)
end
local function dressRockSteps(state,bases,palette)
 local art=game.ReplicatedStorage.RTS:FindFirstChild("RTSEnvironmentArt135")
 local template=art and art:FindFirstChild("DistantCliff")
 if not template then return end
 local candidates={}
 for model,base in bases do
  if model:GetAttribute("RTS_MapObjectType")~="Mountain" or base.Name~="Rock shelf" then continue end
  local shelves={}
  local safe=true
  for _,p in model:GetDescendants()do
   if p:IsA("BasePart") and p.Transparency<.95 then
    if p.Name~="Rock shelf" or p:GetAttribute("RTS_WalkSurface")==true or p.CFrame.UpVector.Y<.999 then safe=false;break end
    shelves[#shelves+1]=p
   end
  end
  if safe and #shelves>=3 then candidates[#candidates+1]={Base=base,Shelves=shelves} end
 end
 table.sort(candidates,function(a,b)return a.Base.Size.X*a.Base.Size.Z>b.Base.Size.X*b.Base.Size.Z end)
 for i=1,math.min(18,#candidates)do
  local entry=candidates[i]
  local base=entry.Base
  local toe=base.Position.Y-base.Size.Y*.5
  local summit=toe
  for _,p in entry.Shelves do summit=math.max(summit,p.Position.Y+p.Size.Y*.5) end
  local height=summit-toe
  local anchor=CFrame.new(base.Position.X,toe,base.Position.Z)*base.CFrame.Rotation
  local rock=base.Color:Lerp(palette.Stone,.45)
  for index,face in ipairs({{.82,.83,.93,.02,0,12},{.53,.78,.65,-.24,-.10,-29},{.63,.50,.52,.15,.24,23}})do
   local x,z,h,dx,dz,angle=table.unpack(face)
   local variants=art:FindFirstChild("RockVariants189");variants=variants and variants:GetChildren()
   local p=(variants and #variants>0 and variants[(i+index)%#variants+1]or template):Clone();p.Name="Ridge face" -- pass189 low-poly rock variants
   p.Size=Vector3.new(base.Size.X*x,base.Size.Z*z,height*h)
   p.CFrame=anchor*CFrame.new(dx*base.Size.X,height*h*.48,dz*base.Size.Z)*CFrame.Angles(0,math.rad(angle),0)*CFrame.Angles(-math.pi/2,0,0)
   p.Material=Enum.Material.SmoothPlastic;p.MaterialVariant="";p.Color=rock:Lerp(state.Look.Earth,index==1 and .14 or .25)
   p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
   p:SetAttribute("RTS_DecorativeOnly140",true);p.Parent=state.Folder
   state.Metrics.RockAccents+=1
  end
  -- These uninterrupted blocking stacks use client art in the same footprint.
  -- Authored instances still provide placement and navigation geometry.
  for _,p in entry.Shelves do
   state.RockVisibility[p]=p.LocalTransparencyModifier
   p.LocalTransparencyModifier=1
  end
 end
end
local function finishFields(state,plots)
 for _,plot in plots do
  if #state.Fields>=36 or math.abs(plot.CFrame.UpVector.Y)<.99 or math.min(plot.Size.X,plot.Size.Z)<3 then continue end
  local record={Plot=plot,Rows={},Alpha=-1}
  local tone=plot.Color:Lerp(rgb(173,140,86),.48)
  for row=1,4 do
   local x=(row-2.5)*plot.Size.X*.20
   local ridge=cosmetic(state,"Field furrow",Vector3.new(math.clamp(plot.Size.X*.047,.16,.57),.027,plot.Size.Z*(row%2==0 and .82 or .87)),plot.CFrame*CFrame.new(x,plot.Size.Y/2+.017,0),tone,.14,"FieldRows")
   record.Rows[#record.Rows+1]=ridge
  end
  for _,side in {-1,1}do
   local border=cosmetic(state,"Grassy field margin",Vector3.new(plot.Size.X*.056,.033,plot.Size.Z*.89),plot.CFrame*CFrame.new(side*plot.Size.X*.464,plot.Size.Y/2+.018,0),state.Look.Grass:Lerp(tone,.32),.14,"FieldRows")
   record.Rows[#record.Rows+1]=border
  end
  state.Fields[#state.Fields+1]=record;state.Metrics.Fields+=1
 end
end
local function softenTarns(state,waters)
 if state.Root:GetAttribute("RTS_DesignPass133")~=true then return end
 local tarns={}
 local function key(p)return ("%.2f %.2f %.2f"):format(p.X,p.Y,p.Z) end
 for _,tile in waters do
  if tile.Name:match("^Tarn_") and tile.Size.X==8 and tile.Size.Z==8 then tarns[key(tile.Position)]=tile end
 end
 for _,tile in tarns do
  for _,dir in {Vector3.xAxis,-Vector3.xAxis,Vector3.zAxis,-Vector3.zAxis}do
   if tarns[key(tile.Position+dir*8)] then continue end
   local edge=tile.Position+dir*3.87+Vector3.new(0,tile.Size.Y*.5+.03,0)
   local cf=CFrame.lookAt(edge,edge+dir)
   local tone=state.Look.Earth:Lerp(tile.Color,.40)
   local bank=cosmetic(state,"Shallow tarn shelf",Vector3.new(7.94,.042,1.46),cf,tone,.09)
   bank.Material=Enum.Material.SmoothPlastic
   local inner=cosmetic(state,"Tarn shallows",Vector3.new(7.75,.028,.92),cf*CFrame.new(0,-.006,.94),tone:Lerp(tile.Color,.52),.17)
   inner.Material=Enum.Material.SmoothPlastic
  end
 end
end
local function dressCitadel(state)
 local map=state.Root
 if map:GetAttribute("RTS_UpperCitadel171")~=true then return end
 local scenery=map:FindFirstChild("Static")
 if not scenery then return end
 for _,prop in scenery:GetChildren()do
  if prop.Name=="Iron lantern" then
   for _,flame in prop:GetDescendants()do
    if flame:IsA("BasePart") and flame.Name:find("Flame",1,true) then
     local glow=cosmetic(state,"Citadel lantern light",Vector3.one*.16,flame.CFrame,rgb(255,186,103),1)
     local light=Instance.new("PointLight");light.Color=rgb(255,176,101)
     light.Range=15;light.Brightness=.95;light.Shadows=false;light.Parent=glow
     break
    end
   end
  end
 end
 local furnishings=scenery:FindFirstChild("East market furnishings")
 local ground=map:FindFirstChild("Ground")
 if not furnishings or not ground then return end
 local filter=RaycastParams.new();filter.FilterType=Enum.RaycastFilterType.Include
 filter.FilterDescendantsInstances={ground,scenery,map:FindFirstChild("TerrainTiles")}
 local anchor=furnishings:GetPivot()
 local supplies={
  {"Barrel_Colored",-9,12,19},{"GrainSacks_Stack_Colored",-7.1,12.5,-15},
  {"Barrel_Colored",18,13,7},
 }
 for _,entry in supplies do
  local source=furnishings:FindFirstChild(entry[1],true)
  if not source or not source:IsA("BasePart") then continue end
  local point=anchor.Position+ground.CFrame:VectorToWorldSpace(Vector3.new(entry[2],0,entry[3]))
  local hit=workspace:Raycast(point+Vector3.new(0,5,0),Vector3.new(0,-13,0),filter)
  if hit and hit.Normal.Y>.95 and not hit.Instance:IsDescendantOf(furnishings)then
   local prop=source:Clone();prop.Name="Market provisions";prop.Anchored=true
   prop.CanCollide=false;prop.CanQuery=false;prop.CanTouch=false;prop.CastShadow=false
   prop.CFrame=CFrame.new(hit.Position+Vector3.new(0,prop.Size.Y*.5,0))*CFrame.Angles(0,math.rad(entry[4]),0)*source.CFrame.Rotation
   prop:SetAttribute("RTS_DecorativeOnly140",true);prop.Parent=state.Folder
  end
 end
end
local function nearColor(a,b)
 return math.abs(a.R-b.R)<.007 and math.abs(a.G-b.G)<.007 and math.abs(a.B-b.B)<.007
end
local function finishPine(state,part)
 -- Harmonize only the imported Pine's original flat colors. Authored tint
 -- overrides and the other tree species retain their own palette.
 if not part:IsA("MeshPart") or part:FindFirstChildOfClass("SurfaceAppearance") then return end
 local color
 if part.MeshId=="rbxassetid://12545269850"
  and nearColor(part.Color,rgb(40,127,71)) then
  color=rgb(65,109,76)
 elseif part.MeshId=="rbxassetid://12545267056"
  and nearColor(part.Color,rgb(160,95,53)) then
  color=rgb(112,83,57)
 end
 if color then
  remember(state,part)
  part.Color=color
  part.Material=Enum.Material.SmoothPlastic
  part.MaterialVariant=""
  part.Reflectance=0
  state.Metrics.PineParts=(state.Metrics.PineParts or 0)+1
 end
end
function T.style(root,key,palette)
 local state={Root=root,Parts={},Physics={},Textures={},Meadow={},Clouds={},Surface={},Banners={},Fields={},RockVisibility={},Metrics={Styled=0,Voxel=0,Protected=0,Water=0,TrimParts=0,RockAccents=0,Fields=0,FieldRows=0},Look=looks[key]or looks.Default,Key=key}
 local folder=Instance.new("Folder");folder.Name="TerrainFinish140";folder:SetAttribute("RTS_DecorativeOnly140",true);folder.Parent=root;state.Folder=folder
 if root:GetAttribute("RTS_ArtPreserveMaterials135")==true then return state end
 local roads,waters,support,bases,plots,grass,rocks={},{},{},{},{},{},{}
 local pools={}
 local all=root:GetDescendants()
 for i,p in all do
  if i%400==0 then task.wait()end
  if not root.Parent then break end
  if not p:IsA("BasePart")then continue end
  if root:GetAttribute("RTS_RuntimeBattlefield")==true and p:GetAttribute("RTS_MapObjectType")=="PlayerSpawn" then
   state.RockVisibility[p]=p.LocalTransparencyModifier
   p.LocalTransparencyModifier=1
  end
  if p.CanQuery and(p==root:FindFirstChild("Ground")or p:GetAttribute("RTS_WalkSurface")==true or p:GetAttribute("RTS_MapObjectType")=="Ground"or p:GetAttribute("RTS_MapObjectType")=="Water")then support[#support+1]=p end
  local class=voxelEligible(p,root)
  if class then
   remember(state,p);state.Metrics.Voxel+=1
   -- Flat tops are Plastic: SmoothPlastic catches the low sun as a white glare patch over the battlefield.
   p.Material=p.CFrame.UpVector.Y>.999 and Enum.Material.Plastic or Enum.Material.SmoothPlastic;p.MaterialVariant="";p.Reflectance=0
   p.Color=T.voxelColor(key,class,p.Position,p.Color)
   if class=="Grass"and p.CFrame.UpVector.Y>.999 then grass[#grass+1]=p end
   if class=="Rock"then rocks[#rocks+1]=p;cliffFaces(state,p)end
   -- walkable tops get the ground texture in their own style (ash floors are Earth, snow floors are Snow)
   -- roads read as worn tracks in the map's style: packed dirt, trampled snow, or sand
   if class=="Road"then p.Material=key=="Snow"and Enum.Material.Snow or key=="Desert"and Enum.Material.Sand or Enum.Material.Ground end
   if p.CFrame.UpVector.Y>.999 and(class=="Grass"or class=="Snow"or class=="Sand"or key=="Ash"and class=="Earth")then meadow(state,p,class=="Snow"and"Snow"or class=="Sand"and"Desert"or key)end
   if p.CFrame.UpVector.Y>.999 and class~="Rock"then cloud(state,p)end
   continue
  end
  if root:GetAttribute("RTS_RuntimeBattlefield")==true and p:GetAttribute("RTS_WarTable190")==true and p.CFrame.UpVector.Y>.999 and role(p,root)=="Water"then pools[#pools+1]=p;continue end
  if T.protected(p,root)then state.Metrics.Protected+=1;continue end
  finishPine(state,p)
  if p:GetAttribute("RTS_MapObjectType")=="FarmPlot"or p:GetAttribute("RTS_ObjectType")=="FarmSpot"then plots[#plots+1]=p end
  local r=role(p,root)
  if r then
   remember(state,p);state.Metrics.Styled+=1
   if r~="Rock"and r~="Water"and p.CFrame.UpVector.Y>.999 then cloud(state,p)end
   if r=="Rock"then
    -- Keep foreground facets quiet. The natural imported texture belongs on
    -- mesh accents and distant formations, not every broad block face.
    p.Material=Enum.Material.SmoothPlastic;p.MaterialVariant="";p.Color=p.Color:Lerp(palette.Stone,.58);p.Reflectance=0 -- pass189 matte low-poly stone
    cliffFaces(state,p);rocks[#rocks+1]=p
    local a=p.Parent
    while a and a~=root and a:GetAttribute("RTS_MapObjectType")~="Mountain"do a=a.Parent end
    if a and a~=root and(not bases[a]or p.Size.X*p.Size.Z>bases[a].Size.X*bases[a].Size.Z)then bases[a]=p end
   elseif r=="Road"then
    p.MaterialVariant="";p.Color=p.Color:Lerp(state.Look.Road,.34);p.Reflectance=0
    roads[#roads+1]=p
   elseif r=="Grass"then
    p.Color=p.Color:Lerp(state.Look.Grass,.24);p.Reflectance=0
    if p.CFrame.UpVector.Y>.999 then patches(state,p)end
   elseif r=="Earth"or r=="Sand"then
    p.Color=p.Color:Lerp(state.Look.Earth,r=="Sand"and .14 or .22);p.Reflectance=0
   elseif r=="Snow"then
    p.Color=p.Color:Lerp(rgb(219,229,229),.18);p.Reflectance=0
   elseif r=="Water"then
    -- Eliminate per-cell glass refraction and glare; leave lava and custom
    -- Workshop liquids exactly as authored. This changes no liquid metadata.
    p.Material=Enum.Material.Neon;p.MaterialVariant="";p.Reflectance=0;p.Transparency=0
    local environment=require(script.Parent.RTSEnvironment134)
    p.Color=environment.waterColor(p.Color:Lerp(environment.Profiles[key].Sea,.18))
    waters[#waters+1]=p;state.Metrics.Water+=1
    if #state.Textures<128 and not p:FindFirstChildOfClass("Texture")then
     local t=Instance.new("Texture");t.Name="QuietWater140";t.Face=Enum.NormalId.Top;t.Texture="rbxassetid://5722422984";t.StudsPerTileU=32;t.StudsPerTileV=32;t.Transparency=.982;t.Parent=p
    state.Textures[#state.Textures+1]={Object=t,Part=p,U=(p.Position.X-p.Size.X/2)%32,V=(p.Position.Z-p.Size.Z/2)%32}
    end
   end
  elseif p.Anchored and not p.CanCollide and p.Material==Enum.Material.Fabric and p.Name:lower():find("banner")and p.Transparency<.9 and #state.Banners<8 then
   state.Banners[#state.Banners+1]={Part=p,CF=p.CFrame,Pivot=p.CFrame*CFrame.new(-p.Size.X/2,0,0),Half=p.Size.X/2}
  end
 end
 if not root.Parent or not folder.Parent then return state end
 shadeMountains(state,rocks,grass,key)
 capRocks(state,rocks,key)
 scatter(state,grass,key)
 voxelWater(state,pools,key)
 finishEdges(state,roads,waters,support)
 softenTarns(state,waters)
 dressRockSteps(state,bases,palette)
 finishFields(state,plots)
 dressCitadel(state)
 return state
end
function T.step(state,camera,quality,reduced,time)
 if not state or not camera then return end
 -- Follow the source plot's render visibility, never its occupancy/ownership.
 -- This adds no fog-of-war or hidden-enemy information.
 for _,field in state.Fields do if field.Plot.Parent then
  local alpha=math.max(field.Plot.Transparency,field.Plot.LocalTransparencyModifier)
  if alpha~=field.Alpha then field.Alpha=alpha;for _,p in field.Rows do p.Transparency=.14+(1-.14)*alpha end end
 end end
 local animated=quality~="Low"and not reduced
 if state.Animated~=animated then
  state.Animated=animated
  for _,r in state.Textures do if r.Object.Parent then r.Object.Transparency=animated and .982 or 1 end end
 end
 local land=quality~="Low"and workspace:FindFirstChild("IronvaleHorizon132")
 land=land and land:FindFirstChild("ConnectedLandscape154")
 if land and state.BorderFor~=land and state.Root.Parent then state.BorderFor=land;task.spawn(dressBorder,state,land,quality)end
 if state.BorderFolder and state.BorderFor and state.BorderDone then -- Low hides the border trees
  local want=quality~="Low"and state.BorderFor.Parent and state.BorderFor or nil
  if state.BorderFolder.Parent~=want then state.BorderFolder.Parent=want end
 end
 -- Cloud shadows and surface detail: hidden on Low; clouds drift with the wind at 5 Hz (still under reduced motion).
 local clouds=quality~="Low"
 if state.CloudsOn~=clouds then
  state.CloudsOn=clouds;state.CloudAt=nil
  for _,c in state.Clouds do c.Object.Transparency=clouds and c.Alpha or 1 end
  for _,c in state.Surface do c.Object.Transparency=clouds and c.Alpha or 1 end
 end
 if clouds and #state.Clouds>0 and(not state.CloudAt or time-state.CloudAt>=.2 and not reduced)then
  state.CloudAt=time
  local du,dv=time*2.6,time*1.1 -- studs: a slow breeze from the west
  for _,c in state.Clouds do c.Object.OffsetStudsU=(c.U+du)%CLOUD_TILE;c.Object.OffsetStudsV=(c.V+dv)%CLOUD_TILE end
 end
 local budget=0;local count=#state.Textures
 -- Rotate the small update budget; a distant or later pond must not remain
 -- permanently static merely because it came later in descendant order.
 for _=1,count do
  local cursor=(state.WaterCursor or 0)%count+1;state.WaterCursor=cursor
  local r=state.Textures[cursor]
  local t,p=r.Object,r.Part
  if t.Parent and p.Parent then
   if animated and budget<16 and(p.Position-camera.CFrame.Position).Magnitude<320 then
    t.OffsetStudsU=(r.U+time*.18)%32;t.OffsetStudsV=(r.V+time*.07)%32;budget+=1
   end
  end
  if budget>=16 then break end
 end
 for i,r in state.Banners do
  if r.Part.Parent then r.Part.CFrame=animated and r.Pivot*CFrame.Angles(0,math.sin(time*1.25+i)*.025,0)*CFrame.new(r.Half,0,0)or r.CF end
 end
end
function T.restore(state)
 if not state then return end
 for p,v in state.Parts do if p.Parent then for k,x in v do p[k]=x end end end
 for p,v in state.Physics do if p.Parent then p.CustomPhysicalProperties=v or nil end end
 for p,alpha in state.RockVisibility do if p.Parent then p.LocalTransparencyModifier=alpha end end
 table.clear(state.RockVisibility)
 for _,r in state.Textures do r.Object:Destroy()end
 for _,t in state.Meadow or{}do t:Destroy()end
 for _,c in state.Clouds or{}do c.Object:Destroy()end
 for _,c in state.Surface or{}do c.Object:Destroy()end
 for _,r in state.Banners do if r.Part.Parent then r.Part.CFrame=r.CF end end
 if state.Folder then state.Folder:Destroy()end
 if state.BorderFolder then state.BorderFolder:Destroy()end
 table.clear(state.Parts);table.clear(state.Physics);table.clear(state.Textures);table.clear(state.Banners);table.clear(state.Fields)
end
return T
