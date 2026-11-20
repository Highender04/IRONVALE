-- Build a smaller playable copy of the dense Ocean flood layer.
-- The saved Workshop model is never mutated.
local Flood = {}
local V = Vector3.new
local Http = game:GetService("HttpService")
local tolerance = .001

local function attributesMatch(a,b)
 local left,right=a:GetAttributes(),b:GetAttributes()
 for k,v in left do if right[k]~=v then return false end end
 for k in right do if left[k]==nil then return false end end
 return true
end

local function pirateFloorBounds(map)
 local bounds={}
 for _,part in map:GetDescendants()do
  if not part:IsA("BasePart") or part:GetAttribute("RTS_WalkSurface")~=true then continue end
  local owner=part
  while owner and owner~=map and not owner:GetAttribute("RTS_PirateAsset75")do owner=owner.Parent end
  if not owner or owner==map then continue end
  local cf,half=part.CFrame,part.Size*.5
  local dx=math.abs(cf.RightVector.X)*half.X+math.abs(cf.UpVector.X)*half.Y+math.abs(cf.LookVector.X)*half.Z+1
  local dz=math.abs(cf.RightVector.Z)*half.X+math.abs(cf.UpVector.Z)*half.Y+math.abs(cf.LookVector.Z)*half.Z+1
  bounds[#bounds+1]={part.Position.X-dx,part.Position.X+dx,part.Position.Z-dz,part.Position.Z+dz}
 end
 return bounds
end

local function signature(part,floors)
 if not part:IsA("Part") or part.Shape~=Enum.PartType.Block or not part.Archivable or not part.Anchored
  or part.CanCollide or part:GetAttribute("RTS_MapObjectType")~="Water"
  or part:GetAttribute("RTS_Lava63") or part.CFrame.Rotation~=CFrame.identity
  or #part:GetTags()>0 then return end
 local pos,half=part.Position,part.Size*.5
 for _,rect in floors do
  if pos.X+half.X>rect[1] and pos.X-half.X<rect[2] and pos.Z+half.Z>rect[3] and pos.Z-half.Z<rect[4] then return end
 end
 local nav=part:FindFirstChild("LiquidNavigation")
 local modifier=nav and nav:FindFirstChildOfClass("PathfindingModifier")
 if not nav or not nav:IsA("Part") or #part:GetChildren()~=1 or not modifier
  or #nav:GetChildren()~=1 or #modifier:GetChildren()>0 or not nav.Archivable or not modifier.Archivable
  or #nav:GetTags()>0 or #modifier:GetTags()>0 or next(nav:GetAttributes()) or next(modifier:GetAttributes())
  or modifier.Label~="Water" or nav.CFrame.Rotation~=CFrame.identity
  or (nav.Position-pos-Vector3.new(0,6,0)).Magnitude>tolerance or nav.Size~=V(part.Size.X,8,part.Size.Z) then return end
 return Http:JSONEncode({
  pos.Y,part.Size.Y,part.Material.Name,part.MaterialVariant,tostring(part.Color),part.Transparency,
  part.Reflectance,part.CastShadow,part.CanQuery,part.CanTouch,part.CollisionGroup,part.TopSurface.Name,
  part.BottomSurface.Name,part.LeftSurface.Name,part.RightSurface.Name,part.FrontSurface.Name,part.BackSurface.Name,
  nav.Material.Name,nav.MaterialVariant,tostring(nav.Color),nav.Transparency,nav.Reflectance,nav.CastShadow,
  nav.CanCollide,nav.CanQuery,nav.CanTouch,nav.Anchored,nav.CollisionGroup,modifier.PassThrough
 })
end

local function plan(layer,map)
 local groups,keep,rectangles={},{},{}
 local floors=pirateFloorBounds(map)
 for _,group in layer:GetChildren()do
  -- Only the generated, unadorned flood chunk containers are flattened.
  if not group:IsA("Folder") or not group.Name:match("^FloodTiles_%d+$")
   or next(group:GetAttributes()) or #group:GetTags()>0 or not group.Archivable then return end
  keep[group]={}
  for _,part in group:GetChildren()do
   local key=signature(part,floors)
   if not key then table.insert(keep[group],part);continue end
   local styles=groups[key]
   if not styles then styles={};groups[key]=styles end
   local style
   for _,candidate in styles do
    if attributesMatch(part,candidate.source) then style=candidate;break end
   end
   if not style then
    style={source=part,rows={}}
    table.insert(styles,style)
   end
   local pos,half=part.Position,part.Size*.5
   local z1,z2=pos.Z-half.Z,pos.Z+half.Z
   local keyZ=z1..":"..z2
   local row=style.rows[keyZ]
   if not row then row={z1=z1,z2=z2,cells={}};style.rows[keyZ]=row end
   row.cells[#row.cells+1]={pos.X-half.X,pos.X+half.X}
  end
 end
 for _,styles in groups do
  for _,style in styles do
   local columns={}
   local function emit(x1,x2,row)
    local key=x1..":"..x2
    local band=columns[key]
    if not band then band={};columns[key]=band end
    band[#band+1]={source=style.source,x1=x1,x2=x2,z1=row.z1,z2=row.z2}
   end
   for _,row in style.rows do
    local cells=row.cells
    table.sort(cells,function(a,b)return a[1]<b[1] end)
    local first,last=table.unpack(cells[1])
    for i=2,#cells do
     local left,right=table.unpack(cells[i])
     if math.abs(left-last)<=tolerance then last=right
     else emit(first,last,row);first,last=left,right end
    end
    emit(first,last,row)
   end
   for _,band in columns do
    table.sort(band,function(a,b)return a.z1<b.z1 end)
    local run=band[1]
    for i=2,#band do
     local nextRect=band[i]
     if math.abs(nextRect.z1-run.z2)<=tolerance then run.z2=nextRect.z2
     else rectangles[#rectangles+1]=run;run=nextRect end
    end
    rectangles[#rectangles+1]=run
   end
  end
 end
 return keep,rectangles
end

local function copyMetadata(source,target)
 for k,v in source:GetAttributes()do target:SetAttribute(k,v)end
 for _,tag in source:GetTags()do target:AddTag(tag)end
end

function Flood.isDense(map)
 if not map:IsA("Model") or not map.Archivable or map:GetAttribute("RTS_MapRecoveryId160")~="78519905614067-history-2" then return false end
 local liquid=map:FindFirstChild("LiquidLayers64")
 local layer=liquid and liquid:FindFirstChild("OceanWater_Level_200")
 return liquid and liquid:IsA("Folder") and liquid.Archivable and #liquid:GetChildren()==1 and layer and layer:IsA("Model") and layer.Archivable
  and not layer.PrimaryPart and layer:GetAttribute("RTS_FloodBiome73")=="Ocean"
end

function Flood.clone(map)
 if not Flood.isDense(map) then return map:Clone() end
 local liquid=map.LiquidLayers64
 local layer=liquid.OceanWater_Level_200
 local keep,rectangles=plan(layer,map)
 if not keep then return map:Clone() end
 local copy=Instance.new("Model")
 copy.Name=map.Name
 copy.ModelStreamingMode=map.ModelStreamingMode
 copy.WorldPivot=map.WorldPivot
 copyMetadata(map,copy)
 for _,child in map:GetChildren()do
  if child==liquid or not child.Archivable then continue end
  local clone=child:Clone()
  clone.Parent=copy
  if child==map.PrimaryPart then copy.PrimaryPart=clone end
 end
 local root=Instance.new("Folder")
 root.Name=liquid.Name
 copyMetadata(liquid,root)
 root.Parent=copy
 local ocean=Instance.new("Model")
 ocean.Name=layer.Name
 ocean.WorldPivot=layer.WorldPivot
 copyMetadata(layer,ocean)
 ocean.Parent=root
 for group,parts in keep do
  if #parts==0 then continue end
  local chunk=Instance.new("Folder")
  chunk.Name=group.Name
  for _,part in parts do
   if part.Archivable then part:Clone().Parent=chunk end
  end
  chunk.Parent=ocean
 end
 local compact=Instance.new("Folder")
 compact.Name="RuntimeOceanTiles"
 for i,rect in rectangles do
  local source=rect.source
  local tile=source:Clone()
  tile.Name="Ocean_"..i
  local x,z=(rect.x1+rect.x2)/2,(rect.z1+rect.z2)/2
  local w,d=rect.x2-rect.x1,rect.z2-rect.z1
  tile.Size=V(w,source.Size.Y,d)
  tile.Position=V(x,source.Position.Y,z)
  local nav=tile.LiquidNavigation
  nav.Size=V(w,nav.Size.Y,d)
  nav.Position=tile.Position+V(0,6,0)
  tile.Parent=compact
 end
 compact.Parent=ocean
 return copy
end
return Flood