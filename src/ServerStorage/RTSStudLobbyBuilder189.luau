-- Edit-time tool (pass 189): turns a lobby scene into the stud-voxel "Stud Citadel".
-- Keeps every walking surface, collision box, stair, marker and spawn exactly where it is; only visuals change.
-- Structure parts become bright moulded plastic with square studs on top; building/tree/prop visuals are
-- replaced by LihFolk stud-voxel models fitted into the old visual bounds.
local B={}
local V3,CF=Vector3.new,CFrame.new
local SS=game.ServerStorage
local LIB=SS.RTSArtistLibrary98
local PROPS=SS.StudLobby189
local STUD="rbxassetid://127926056423174"
local STUDS_PER_TILE=16          -- tile holds 8 studs; one stud = 2 world studs
local CENTRE=V3(0,0,-1196)
local ROYAL=Color3.fromRGB(46,92,196)

local function rgb(r,g,b)return Color3.fromRGB(r,g,b)end
local PAL={
 Grass=rgb(86,168,64),LeafyGrass=rgb(86,168,64),Ground=rgb(112,76,46),Slate=rgb(44,44,50),
 WoodPlanks=rgb(146,94,52),Wood=rgb(146,94,52),Metal=rgb(60,63,72),
 Pavement=rgb(214,196,152),Cobblestone=rgb(170,166,158),
}
local STONE,STONEL,STONED=rgb(172,169,161),rgb(208,203,192),rgb(124,121,114)
local function stoneFor(p)
 local n=p.Name:lower()
 if n:find("merlon")or n:find("parapet")or n:find("coping")or n:find("cornice")or n:find("trim")or n:find("lintel")or n:find("seat")then return STONEL end
 if n:find("footing")or n:find("limit")or n:find("riser")or n:find("cheek")then return STONED end
 return STONE
end
local function studTop(p)
 if p:IsA("WedgePart")or p:IsA("CornerWedgePart")or p:IsA("MeshPart")then return end
 if p.Transparency>.5 or p.CFrame.UpVector.Y<.9 then return end
 if p.Size.X*p.Size.Z<3 then return end
 if p:FindFirstChild("Studs189")then return end
 local t=Instance.new("Texture");t.Name="Studs189";t.Face=Enum.NormalId.Top;t.Texture=STUD
 t.StudsPerTileU=STUDS_PER_TILE;t.StudsPerTileV=STUDS_PER_TILE
 local x0=p.Position.X-p.Size.X/2;local z0=p.Position.Z-p.Size.Z/2
 t.OffsetStudsU=-(x0%STUDS_PER_TILE);t.OffsetStudsV=-(z0%STUDS_PER_TILE)
 t.Parent=p
end
function B.restyle(p)
 if not p:IsA("BasePart")or p:IsA("MeshPart")or p:IsA("Terrain")then return end
 if p.Transparency>=1 then return end
 local mat=p.Material.Name
 local c
 if mat=="Limestone"or mat=="Granite"or mat=="Concrete"or mat=="Marble"or mat=="Sandstone"then c=stoneFor(p)
 elseif PAL[mat]then c=PAL[mat]
 elseif mat=="Neon"then c=nil
 else c=nil end
 if p.Name=="Plaza interior"then c=rgb(196,176,132)elseif p.Name=="Plaza trim"then c=rgb(176,82,56)elseif p.Name=="Lower court"then c=rgb(222,206,164)end
 if mat~="Neon"then p.Material=Enum.Material.SmoothPlastic;p.Reflectance=0 end
 if c then p.Color=c end
 studTop(p)
end
local function visualBounds(model)
 local parts={}
 for _,d in model:GetDescendants()do if d:IsA("BasePart")and d.Transparency<1 and(d:IsA("MeshPart")or not d.CanCollide)then parts[#parts+1]=d end end
 if #parts==0 then for _,d in model:GetDescendants()do if d:IsA("BasePart")then parts[#parts+1]=d end end end
 local mn,mx=V3(math.huge,math.huge,math.huge),V3(-math.huge,-math.huge,-math.huge)
 for _,p in parts do
  local h=p.Size/2;local cf=p.CFrame
  for _,s in {V3(1,1,1),V3(-1,1,1),V3(1,-1,1),V3(1,1,-1),V3(-1,-1,1),V3(-1,1,-1),V3(1,-1,-1),V3(-1,-1,-1)}do local w=cf:PointToWorldSpace(h*s);mn=mn:Min(w);mx=mx:Max(w)end
 end
 return (mn+mx)/2,mx-mn
end
function B.place(srcName,parent,centre,size,mode,yawTarget,yaw)
 local src=LIB:FindFirstChild("StudVoxel_"..srcName)or SS.RTSArtistLibrary95:FindFirstChild("StudVoxel_"..srcName)or PROPS:FindFirstChild(srcName)
 assert(src,"no art "..srcName)
 local m=src:Clone();m.Name="Stud_"..srcName
 for _,d in m:GetDescendants()do
  if d:IsA("BasePart")then d.Anchored=true;d.CanCollide=false;d.CanTouch=false;d.CanQuery=false
   if d.Name=="TeamCloth"or d.Name:find("TeamCloth")then d.Color=ROYAL end
  elseif d:IsA("LuaSourceContainer")then d:Destroy()end
 end
 local cf,sz=m:GetBoundingBox()
 local k
 if mode=="height"then k=size.Y/sz.Y
 elseif mode=="foot"then k=math.min(size.X/sz.X,size.Z/sz.Z)
 else k=math.min(size.X/sz.X,size.Y/sz.Y,size.Z/sz.Z)end
 m:ScaleTo(m:GetScale()*k)
 cf,sz=m:GetBoundingBox()
 local bottomLocal=m:GetPivot():PointToObjectSpace(cf.Position-V3(0,sz.Y/2,0))
 local base=V3(centre.X,centre.Y-size.Y/2,centre.Z)
 local rot
 if yaw then rot=CFrame.Angles(0,yaw,0)
 else local to=(yawTarget or CENTRE);local d=V3(to.X-base.X,0,to.Z-base.Z);rot=d.Magnitude>1 and CFrame.lookAt(V3(),d).Rotation or CFrame.identity end
 m:PivotTo(CF(base)*rot*CF(-bottomLocal))
 m:SetAttribute("StudLobby189",srcName)
 m.Parent=parent
 return m
end
local BUILDINGS={
 ["High keep"]={"Castle","fit",nil,1.08},["Castle wardens' house"]={"Cottage","fit"},["Castle armoury"]={"Armory","fit"},
 ["Market hall"]={"Market","fit"},["Merchant shop-house"]={"Blacksmith","fit"},["East storehouse"]={"BuildHut","fit"},
 ["Garden cloister"]={"Chapel","fit"},["Garden lodge"]={"Hospital","fit"},["South cottage"]={"Cottage","fit"},
 ["Lower court fountain"]={"Fountain","foot"},
}
local TREES={["Arrival shade tree"]="Oak",["Old garden oak"]="Oak",["Market shade tree"]="Oak",["Gate birch"]="Birch"}
local function clearVisuals(model,hideCollide)
 for _,d in model:GetDescendants()do
  if d:IsA("BasePart")then
   if d:IsA("MeshPart")or not d.CanCollide then d:Destroy()
   elseif hideCollide and hideCollide(d)then d.Transparency=1;for _,t in d:GetChildren()do if t:IsA("Texture")or t:IsA("Decal")then t:Destroy()end end end
  elseif d:IsA("Light")or d:IsA("ParticleEmitter")then d:Destroy()end
 end
end
function B.build(scene,offset)
 offset=offset or V3()
 CENTRE=V3(0,0,-1196)+offset
 local static=scene:FindFirstChild("Static")
 local art=Instance.new("Folder");art.Name="StudArt189";art.Parent=static
 local groveN=0
 local log={}
 for _,obj in static:GetChildren()do
  if obj==art then continue end
  local name=obj.Name
  local b=BUILDINGS[name]
  if b then
   local c,s=visualBounds(obj)
   clearVisuals(obj,function(p)return p.Name=="Recessed oak gate"or p.Name=="Scenery collision"end)
   if b[4]then s=s*b[4]end
   B.place(b[1],art,c,s,b[2])
   log[#log+1]=name.." -> "..b[1]
  elseif TREES[name]or name=="Slopeside grove"then
   local c,s=visualBounds(obj);clearVisuals(obj)
   local kind=TREES[name];if not kind then groveN+=1;kind=(groveN%3==0)and"Oak"or"Pine"end
   B.place(kind,art,c,s,"height",nil,(c.X*7+c.Z*3)%6.28)
  elseif name=="Exposed hillside rock"then
   local c,s=visualBounds(obj);clearVisuals(obj);B.place("Rocks",art,c,s*1.3,"foot",nil,(c.X+c.Z)%6.28)
  elseif name=="Iron lantern"then
   local c,s=visualBounds(obj);clearVisuals(obj);B.place("Lamp",art,c,V3(s.X,s.Y*1.25,s.Z),"height")
  elseif name=="Oak bench"then
   local c,s=visualBounds(obj);clearVisuals(obj);B.place("Bench",art,c,s,"foot")
  elseif name=="East market furnishings"then
   local c,s=visualBounds(obj);clearVisuals(obj,function(p)return p.Name=="Scenery collision"end)
   for _,sc in obj:GetChildren()do if sc:IsA("BasePart")and sc.Name=="Scenery collision"then
    local i=#art:GetChildren()
    local kind=({"Stall","Cart","Stall","Crates"})[i%4+1]
    B.place(kind,art,sc.Position,V3(sc.Size.X,math.max(sc.Size.Y,6),sc.Size.Z),"foot")
   end end
  elseif name=="Planted courts"then
   for _,d in obj:GetDescendants()do
    if d:IsA("MeshPart")then
     if d.Name=="Leaves"then local c,s=d.Position,d.Size;B.place("Bush",art,c,V3(math.max(s.X,3),math.max(s.Y,2),math.max(s.Z,3)),"foot",nil,(c.X*3+c.Z)%6.28)end
     d:Destroy()
    else B.restyle(d)end
   end
  else
   for _,d in obj:GetDescendants()do B.restyle(d)end
   if obj:IsA("BasePart")then B.restyle(obj)end
  end
  task.wait()
 end
 local markers=scene:FindFirstChild("Markers")
 if markers then for _,d in markers:GetDescendants()do if d:IsA("BasePart")and d.Transparency<1 and not d:GetAttribute("RTS_LobbyAnchor74")then B.restyle(d)end end end
 local ground=scene:FindFirstChild("Ground");if ground then B.restyle(ground)end
 for _,p in {V3(-22,0,-1218),V3(22,0,-1218),V3(-14,0,-1124),V3(14,0,-1124),V3(-46,0,-1196),V3(46,0,-1196)}do
  B.place("Banner",art,p+offset+V3(0,7,0),V3(5,14,2),"height")
 end
 for _,p in {V3(-8,0,-1150),V3(8,0,-1150)}do B.place("Planter",art,p+offset+V3(0,1.6,0),V3(6,3.2,2.4),"foot",nil,math.pi/2)end
 scene:SetAttribute("RTS_StudCitadel189",true)
 return log
end
return B
