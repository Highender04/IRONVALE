-- Edit-time tool (pass 189): converts a saved battlefield to the stud-voxel style.
-- Geometry, collision, physics, navigation tags, farm plots, castles and markers are untouched:
--  * blocks (ridges, rocks, tiles, ground, bridges) -> bright moulded plastic + square studs on top,
--    original friction/density kept through CustomPhysicalProperties
--  * tree / shrub visuals -> LihFolk stud-voxel models (trunk colliders stay)
--  * water -> clear bright plastic water; lava and custom liquids untouched
-- Each restyled block is tagged RTS_SurfaceOverride70 (author-painted) so the runtime terrain repaint leaves it alone
-- while still hiding spawn pads and dressing farm plots.
local M={}
local V3=Vector3.new
local SS=game.ServerStorage
local PROPS=SS.StudLobby189
local STUD="rbxassetid://127926056423174"
local TILE=16
local function rgb(r,g,b)return Color3.fromRGB(r,g,b)end
local STONE,BASALT,WOOD=rgb(170,167,160),rgb(82,80,88),rgb(146,94,52)
local GROUND={Grass=rgb(86,168,64),LeafyGrass=rgb(86,168,64),Ground=rgb(128,88,54),Mud=rgb(112,78,50),Sand=rgb(226,206,150),
 Sandstone=rgb(214,186,128),Snow=rgb(236,241,246),Ice=rgb(180,220,240),Cobblestone=rgb(154,151,145),Pavement=rgb(196,186,160)}
local STONY={Rock=true,Slate=true,Granite=true,Limestone=true,Concrete=true,Marble=true,Brick=true,Pebble=true,CrackedLava=true}
local SPECIES={Pine="Pine",Palm="Palm",PalmCluster75="Palm",DeadTree="DeadTree",Cherry="Cherry",Birch="Birch"}
local LEGACY={Pine="Pine",Palm="Palm",Cherry="Cherry",DeadTree="DeadTree",["Distant Pine"]="Pine",["Distant Palm"]="Palm",["Distant DeadTree"]="DeadTree"}

local function treeKind(o)
 if not o:IsA("Model")then return end
 local sp=o:GetAttribute("RTS_TreeSpecies73")or o:GetAttribute("RTS_EditorAsset57")
 if o:GetAttribute("RTS_TreeArt73")==true or SPECIES[sp]or sp=="Tree"or sp=="AncientOak"or sp=="Willow"or sp=="Cypress"or sp=="GnarledOak"or sp=="OrchardTree"then
  if sp=="Forest"then return end
  return SPECIES[sp]or"Oak"
 end
 if LEGACY[o.Name]then return LEGACY[o.Name]end
end
local function bounds(parts)
 local mn,mx=V3(math.huge,math.huge,math.huge),V3(-math.huge,-math.huge,-math.huge)
 for _,p in parts do
  local h=p.Size/2;local cf=p.CFrame
  for _,s in {V3(1,1,1),V3(-1,1,1),V3(1,-1,1),V3(1,1,-1),V3(-1,-1,1),V3(-1,1,-1),V3(1,-1,-1),V3(-1,-1,-1)}do local w=cf:PointToWorldSpace(h*s);mn=mn:Min(w);mx=mx:Max(w)end
 end
 return (mn+mx)/2,mx-mn
end
-- The props stand on a mossy plate that looks like a growth: bury it (share of the height, as in RTSLobbyKeep214).
local SINK={Oak=.085,Pine=.063,Bush=.2,Rocks=.28,Birch=.053,Cherry=.084,DeadTree=.095,Palm=.076}
local function place(kind,parent,c,s,mode,yaw)
 local src=PROPS:FindFirstChild(kind);assert(src,"no prop "..kind)
 local m=src:Clone();m.Name="StudArt189_"..kind
 for _,d in m:GetDescendants()do if d:IsA("BasePart")then d.Anchored=true;d.CanCollide=false;d.CanTouch=false;d.CanQuery=false end end
 local _,sz=m:GetBoundingBox()
 local k=mode=="foot"and math.min(s.X/sz.X,s.Z/sz.Z)or s.Y/sz.Y
 if k~=k or k<=0 then m:Destroy();return end
 m:ScaleTo(m:GetScale()*k)
 local cf;cf,sz=m:GetBoundingBox()
 local bottom=m:GetPivot():PointToObjectSpace(cf.Position-V3(0,sz.Y/2,0))
 local dy=(SINK[kind]or 0)*sz.Y;m:SetAttribute("Sunk32",dy)
 m:PivotTo(CFrame.new(c.X,c.Y-s.Y/2-dy,c.Z)*CFrame.Angles(0,yaw or 0,0)*CFrame.new(-bottom))
 m:SetAttribute("RTS_StudArt189",kind)
 m.Parent=parent
 return m
end
local function keepPhysics(p)
 if p.CanCollide and not p:GetAttribute("RTS_StudPhysics189")then
  p.CustomPhysicalProperties=p.CurrentPhysicalProperties;p:SetAttribute("RTS_StudPhysics189",true)
 end
end
local function studTop(p,stats)
 if not p:IsA("Part")or p.Shape~=Enum.PartType.Block then return end
 if p.CFrame.UpVector.Y<.98 or p.Size.X*p.Size.Z<6 or p:FindFirstChild("Studs189")then return end
 local t=Instance.new("Texture");t.Name="Studs189";t.Face=Enum.NormalId.Top;t.Texture=STUD
 t.StudsPerTileU=TILE;t.StudsPerTileV=TILE
 t.OffsetStudsU=-((p.Position.X-p.Size.X/2)%TILE);t.OffsetStudsV=-((p.Position.Z-p.Size.Z/2)%TILE)
 t.Parent=p;stats.Studs+=1
end
local function isWater(p)
 return p:GetAttribute("RTS_MapObjectType")=="Water"or(p.Material==Enum.Material.Glass and p.Parent and p.Parent.Name:find("Liquid"))
end
function M.restyle(p,stats)
 if p:IsA("MeshPart")or p.Transparency>=.95 then return end
 if p:GetAttribute("RTS_Lava63")or p.Material==Enum.Material.Neon then return end
 local mat=p.Material.Name
 if isWater(p)then
  local liquid=tostring(p:GetAttribute("RTS_LiquidType63")or""):lower()
  if liquid:find("lava")or liquid:find("acid")or liquid:find("poison")then return end
  p.Material=Enum.Material.SmoothPlastic;p.Reflectance=0
  p.Color=p.Color:Lerp(rgb(62,158,228),.6);p.Transparency=math.max(p.Transparency,.12)
  p:SetAttribute("RTS_SurfaceOverride70",true);stats.Water+=1;return
 end
 keepPhysics(p)
 local c
 if p:IsA("UnionOperation")then p.UsePartColor=true end
 if GROUND[mat]then c=GROUND[mat]
  if p:GetAttribute("RTS_MapObjectType")=="Road"and(mat=="Ground"or mat=="Mud")then c=rgb(200,174,124)end
 elseif STONY[mat]or p:GetAttribute("RTS_LowPolyStone189")then
  local h=math.abs(math.sin(p.Position.X*12.9898+p.Position.Y*78.233+p.Position.Z*37.719))
  local f=.9+.16*h
  local base=p.Color:Lerp(STONE,.45)
  c=Color3.new(math.min(1,base.R*f),math.min(1,base.G*f),math.min(1,base.B*f))
 elseif mat=="Basalt"then c=p.Color:Lerp(BASALT,.5)
 elseif mat=="Wood"or mat=="WoodPlanks"then c=p.Color:Lerp(WOOD,.45)
 end
 if mat~="Glass"and mat~="ForceField"then p.Material=Enum.Material.SmoothPlastic;p.MaterialVariant="";p.Reflectance=0 end
 if c then p.Color=c end
 p:SetAttribute("RTS_SurfaceOverride70",true)
 stats.Styled+=1
 if not p:IsA("UnionOperation")then studTop(p,stats)end
end
local function skipTree(o)
 return o:GetAttribute("RTS_MapObjectType")=="Castle"or o:GetAttribute("RTS_BuildingType")~=nil or o:GetAttribute("RTS_ObjectType")=="FarmSpot"
end
function M.convert(map)
 local stats={Trees=0,Shrubs=0,Styled=0,Studs=0,Water=0}
 if map:GetAttribute("RTS_StudMap189")then return stats,"already"end
 local skipFolders={FarmSpots=true,Markers=true,NavalSites=true}
 local work={}
 local function walk(x)
  for _,c in x:GetChildren()do
   if skipFolders[c.Name]and c.Parent==map then continue end
   if skipTree(c)then continue end
   local kind=treeKind(c)
   if kind then work[#work+1]={"tree",c,kind}
   elseif c:IsA("Model")and(c:GetAttribute("RTS_EditorAsset57")=="Bush"or c.Name:match("^Shrub patch"))then work[#work+1]={"shrub",c}
   else
    if c:IsA("BasePart")then work[#work+1]={"part",c}end
    walk(c)
   end
  end
 end
 walk(map)
 for i,w in work do
  local kind,o=w[1],w[2]
  if kind=="tree"or kind=="shrub"then
   local vis={}
   for _,d in o:GetDescendants()do if d:IsA("BasePart")and d.Transparency<1 and(d:IsA("MeshPart")or not d.CanCollide)then vis[#vis+1]=d end end
   if #vis>0 then
    local c,s=bounds(vis)
    for _,d in vis do d:Destroy()end
    local yaw=(c.X*.73+c.Z*.41)%6.283
    if kind=="tree"then place(w[3],o,c,s,"height",yaw);stats.Trees+=1
    else place("Bush",o,c,V3(math.max(s.X,3),math.max(s.Y,2),math.max(s.Z,3)),"foot",yaw);stats.Shrubs+=1 end
   end
  else
   M.restyle(o,stats)
  end
  if i%300==0 then task.wait()end
 end
 map:SetAttribute("RTS_StudMap189",true)
 return stats
end
return M
