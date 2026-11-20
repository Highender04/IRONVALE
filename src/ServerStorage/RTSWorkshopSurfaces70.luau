-- Cosmetic surface transactions. No collision, footprint, economy or navigation writes.
local Module={}
function Module.new(E)
 local S={Version="10.2.70",Limit=6000,PreviewLimit=128}
 local L=require(script.Parent.RTSWorkshopSurfaceCatalog70)
 local MS=game:GetService("MaterialService");local H=game:GetService("HttpService")
 local V=Vector3.new
 local managedPrefix="IronvaleSurface70_"
 local function edit(m)
  assert(not game.RunService:IsRunning(),"Stop Play before painting.")
  E.assertWorkspace(m);assert(m and m==E.working(),"Surface edits are restricted to your current canvas.")
 end
 function S.locked(m,p)
  local at=p
  while at and at~=m do if at:GetAttribute("RTS_EditorLocked59")then return true end;at=at.Parent end
  return m:GetAttribute("RTS_EditorLocked59")==true
 end
 function S.eligible(m,p)
  return p and p:IsA("BasePart")and p:IsDescendantOf(m)and p:GetAttribute("RTS_MapObjectType")~="Border"
   and not p:GetAttribute("RTS_SurfacePreview70")and(p.Transparency<1 or p:GetAttribute("RTS_SurfaceOverride70"))
   and not p:GetAttribute("RTS_EditorHidden64")and p.Name~="LiquidNavigation"
 end
 function S.category(p)
  if p:GetAttribute("RTS_MapObjectType")=="Water"then return "Liquids"end
  local n=p.Name:lower();local mat=p.Material.Name
  if p.Name=="Ground"or p:GetAttribute("RTS_EditorCell")or p:GetAttribute("RTS_SurfacePatch70")then return "Ground"end
  if p:GetAttribute("RTS_BuildableSurface")or p:GetAttribute("RTS_WalkSurface")or p:GetAttribute("RTS_BridgeWalkable")then
   local at=p;while at do if at:GetAttribute("RTS_MapObjectType")=="Bridge"or at:GetAttribute("RTS_EditorAsset57")=="Bridge"then return "Structures"end;at=at.Parent end
   return "Ground"
  end
  if n:find("leaf")or n:find("foliage")or n:find("canopy")or n:find("crop")or n:find("petal")or n:find("grass")then return "Vegetation"end
  if table.find({"Rock","Slate","Granite","Basalt","Sandstone"},mat)then return "Rocks"end
  return "Structures"
 end
 function S.matches(p,filter)return not filter or filter=="All"or S.category(p)==filter end
 function S.layer(m,p)
  local at=p;local result=p
  while at and at~=m do
   if at:GetAttribute("RTS_LiquidLayer64")then return at end
   if at.Parent==m then return at end
   result=at;at=at.Parent
  end
  return result
 end
 function S.parts(m,objects,o)
  edit(m);o=o or{};local out,seen={},{}
  local function add(p)
   if S.eligible(m,p)and S.matches(p,o.Filter)and not seen[p]and not S.locked(m,p)then
    seen[p]=true;out[#out+1]=p;assert(#out<=S.Limit,"Scope exceeds 6000 surfaces. Choose a smaller selection or layer.")
   end
  end
  local function expand(root)
   if root:IsA("BasePart")then add(root)end
   for _,p in root:GetDescendants()do if p:IsA("BasePart")then add(p)end end
  end
  if o.Scope=="Canvas"then expand(m)
  else
   for _,p in objects or{}do
    assert(p==m or p:IsDescendantOf(m),"Choose objects in your own canvas.")
    if p==m then continue end
    if o.Scope=="Layer"then expand(S.layer(m,p))
    elseif o.Scope=="Object"or(o.Scope=="Selected"and not p:IsA("BasePart"))then expand(E.root(m,p)or p)
    else add(p)end
   end
  end
  return out
 end
 function S.candidates(m,filter,layer)
  local out={}
  local root=layer and layer:IsDescendantOf(m)and layer or m
  if root:IsA("BasePart")and S.eligible(m,root)and S.matches(root,filter)then out[#out+1]=root end
  for _,p in root:GetDescendants()do if S.eligible(m,p)and S.matches(p,filter)then out[#out+1]=p end end
  return out
 end
 local function boxRay(p,ray,maxDistance)
  local origin=p.CFrame:PointToObjectSpace(ray.Origin);local dir=p.CFrame:VectorToObjectSpace(ray.Direction)
  local near,far=0,maxDistance;local normal
  for _,axis in {"X","Y","Z"}do
   local half=p.Size[axis]/2
   if math.abs(dir[axis])<.00001 then if math.abs(origin[axis])>half then return end
   else
    local a=(-half-origin[axis])/dir[axis];local b=(half-origin[axis])/dir[axis]
    local sign=-1;if a>b then a,b=b,a;sign=1 end
    if a>near then near=a;normal=axis=="X"and V(sign,0,0)or axis=="Y"and V(0,sign,0)or V(0,0,sign)end
    far=math.min(far,b);if near>far then return end
   end
  end
  if near>=0 and near<=maxDistance then return near,p.CFrame:VectorToWorldSpace(normal or V(0,1,0))end
 end
 function S.pick(m,ray,filter,layer,candidates)
  local parts=candidates or S.candidates(m,filter,layer)
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances=parts
  local hit=workspace:Raycast(ray.Origin,ray.Direction*3500,params)
  local distance=hit and hit.Distance or 3500;local target=hit and hit.Instance;local point=hit and hit.Position;local normal=hit and hit.Normal
  -- Cosmetic detail often has CanQuery=false. Its simple part bounds remain selectable in the editor.
  for _,p in parts do if not p.CanQuery and p:IsA("Part")and p.Shape==Enum.PartType.Block then
   local d,n=boxRay(p,ray,distance)
   if d then target=p;distance=d;point=ray.Origin+ray.Direction*d;normal=n end
  end end
  if target then return {Part=target,Position=point,Normal=normal,Layer=S.layer(m,target)}end
 end
 local function num(v,default,min,max)
  if v==nil then return default end
  v=tonumber(v);assert(v and v==v and math.abs(v)<1e8,"Use a finite number.")
  return math.clamp(v,min,max)
 end
 function S.normalize(d)
  assert(type(d)=="table","Choose an appearance.")
  local out=table.clone(d)
  out.Color=L.hex(L.color(d.Color or"C5C1A8"))
  out.Material=tostring(d.Material or"SmoothPlastic");assert(Enum.Material[out.Material]and out.Material~="Water"and out.Material~="Air","Choose a Part material from the library.")
  out.Variant=tostring(d.Variant or""):sub(1,180)
  if out.Variant~=""then local v=MS:FindFirstChild(out.Variant);assert(v and v:IsA("MaterialVariant")and v.BaseMaterial.Name==out.Material,"The material variant is unavailable or uses another base material.")end
  out.Texture=tostring(d.Texture or"")
  assert(#out.Texture<=160 and(out.Texture==""or out.Texture:match("^rbxassetid://%d+$")or out.Texture:match("^rbxasset://[%w%p]+$")),"Use a valid Roblox texture reference.")
  out.Tile=num(d.Tile,8,.5,128);out.TileU=num(d.TileU,out.Tile,.5,128);out.TileV=num(d.TileV,out.Tile,.5,128)
  out.OffsetU=num(d.OffsetU,0,-128,128);out.OffsetV=num(d.OffsetV,0,-128,128)
  out.Transparency=num(d.Transparency,0,0,.95);out.Reflectance=num(d.Reflectance,0,0,.3)
  out.Strength=num(d.Strength,1,.05,1);out.Variation=num(d.Variation,0,0,.12)
  out.Face=d.Face or"Whole";assert(table.find({"Whole","Top","Sides","All faces"},out.Face),"Choose a supported face target.")
  out.Channel=d.Channel or"Both";assert(table.find({"Both","Color","Material"},out.Channel),"Choose colour, material or both.")
  if d.CopyTextures then
   assert(type(d.Textures)=="table"and #d.Textures<=32,"A finish supports up to 32 face textures.")
   for _,t in d.Textures do
    assert(type(t)=="table"and Enum.NormalId[t.Face]and type(t.Texture)=="string"and #t.Texture<=160 and(t.Texture:match("^rbxassetid://%d+$")or t.Texture:match("^rbxasset://[%w%p]+$")),"Invalid face texture in preset.")
    assert(t.TU and t.TV and t.TU>=.5 and t.TV>=.5 and t.TU<=128 and t.TV<=128,"Invalid texture scale.")
    assert(type(t.Name)=="string"and #t.Name<=100,"Invalid texture name.");L.color(t.Color)
    t.OU=num(t.OU,0,-128,128);t.OV=num(t.OV,0,-128,128);t.Transparency=num(t.Transparency,0,0,1)
   end
  end
  out.Policy=d.Policy or"Custom";assert(out.Policy=="Custom"or out.Policy=="Follow","Choose Custom or Follow biome.")
  return out
 end
 local function distanceColor(a,b)return Vector3.new(a.R-b.R,a.G-b.G,a.B-b.B).Magnitude end
 local function textureData(t)
  return {Name=t.Name,Texture=t.Texture,Face=t.Face.Name,TU=t.StudsPerTileU,TV=t.StudsPerTileV,OU=t.OffsetStudsU,OV=t.OffsetStudsV,Color=L.hex(t.Color3),RGB={t.Color3.R,t.Color3.G,t.Color3.B},Transparency=t.Transparency,Managed=t:GetAttribute("RTS_SurfaceFace70")==true}
 end
 local function data(p)
  local textures={};for _,c in p:GetChildren()do if c:IsA("Texture")then textures[#textures+1]=textureData(c)end end
  return {Color=L.hex(p.Color),RGB={p.Color.R,p.Color.G,p.Color.B},Material=p.Material.Name,Variant=p.MaterialVariant,Transparency=p.Transparency,Reflectance=p.Reflectance,Textures=textures}
 end
 local function restoreTextures(p,items)
  for _,c in p:GetChildren()do if c:IsA("Texture")then c.Parent=nil end end
  for _,d in items do local t=Instance.new("Texture");t.Name=d.Name;t.Texture=d.Texture;t.Face=Enum.NormalId[d.Face];t.StudsPerTileU=d.TU;t.StudsPerTileV=d.TV;t.OffsetStudsU=d.OU;t.OffsetStudsV=d.OV;t.Color3=d.RGB and Color3.new(table.unpack(d.RGB))or L.color(d.Color);t.Transparency=d.Transparency
   if d.Managed then t:SetAttribute("RTS_SurfaceFace70",true)end;t.Parent=p
  end
 end
 local function restoreData(p,d)
  p.Color=d.RGB and Color3.new(table.unpack(d.RGB))or L.color(d.Color);p.Material=Enum.Material[d.Material];p.MaterialVariant=d.Variant;p.Transparency=d.Transparency;p.Reflectance=d.Reflectance
  restoreTextures(p,d.Textures or{})
 end
 function S.previewPart(p,settings)
  local c=p and p:Clone()or Instance.new("Part");c.Name="Finish preview";c.Anchored=true;c.CanCollide=false;c.CanTouch=false;c.CanQuery=false
  for _,child in c:GetChildren()do if not child:IsA("Texture")and not child:IsA("SurfaceAppearance")then child:Destroy()end end
  return c
 end
 function S.read(p)
  local d=data(p);local variant=MS:FindFirstChild(d.Variant);d.Tile=variant and variant.StudsPerTile or 8
  if variant then d.Texture=variant.ColorMap;local original=variant:GetAttribute("RTS_SurfaceBase70");if original then d.Variant=original end end
  d.CopyTextures=#d.Textures>0;d.Face="Whole";d.Channel="Both";d.Policy=p:GetAttribute("RTS_SurfaceOverride70")and"Custom"or"Follow";d.Strength=1;d.Variation=0;d.TileU=d.Tile;d.TileV=d.Tile;d.OffsetU=0;d.OffsetV=0
  return d
 end
 function S.inspect(parts)
  if #parts==0 then return nil end
  local first=S.read(parts[1]);local mixed={}
  for i=2,#parts do local d=S.read(parts[i]);for _,k in {"Color","Material","Variant","Transparency","Reflectance","Policy"}do if d[k]~=first[k]then mixed[k]=true end end end
  return {First=first,Mixed=mixed,Count=#parts}
 end
 local function scaledVariant(d)
  if d.Variant==""then return ""end
  local original=MS:FindFirstChild(d.Variant);assert(original,"Missing project material.")
  if math.abs(original.StudsPerTile-d.Tile)<.01 then return original.Name end
  local key=string.format("%s%s_%d",managedPrefix,d.Variant,math.round(d.Tile*100)):sub(1,195)
  local existing=MS:FindFirstChild(key);if existing then return existing.Name end
  local count=0;for _,v in MS:GetChildren()do if v:GetAttribute("RTS_SurfaceVariant70")then count+=1 end end
  assert(count<256,"256 custom texture scales are already cached. Reuse an existing scale.")
  local c=original:Clone();c.Name=key;c.StudsPerTile=math.round(d.Tile*100)/100
  c:SetAttribute("RTS_SurfaceVariant70",true);c:SetAttribute("RTS_SurfaceBase70",original.Name);c.Parent=MS
  return c.Name
 end
 local function varied(p,c,amount)
  if amount==0 then return c end
  local q=p.Position;local seed=p:GetAttribute("RTS_SurfaceSeed70")
  if not seed then seed=math.round(q.X*31+q.Z*47+q.Y*13);p:SetAttribute("RTS_SurfaceSeed70",seed)end
  local delta=math.sin(seed*12.9898)*amount
  return Color3.new(math.clamp(c.R+delta,0,1),math.clamp(c.G+delta,0,1),math.clamp(c.B+delta,0,1))
 end
 local function validatePart(p,d)
  assert(not p:FindFirstChildOfClass("SurfaceAppearance")or d.Channel=="Color","This mesh uses its own SurfaceAppearance. Choose a regular workshop Part for material painting.")
  if d.Face~="Whole"then
   assert(p:IsA("Part")and p.Shape==Enum.PartType.Block,"Separate face finishes support block Parts. Use Whole for wedges and meshes.")
   assert(d.Texture~="","Separate face finishes need a texture-backed library material.")
  end
 end
 local function applyOne(p,d,strength)
  validatePart(p,d)
  if not p:GetAttribute("RTS_SurfaceOriginal70")then p:SetAttribute("RTS_SurfaceOriginal70",H:JSONEncode(data(p)))end
  local c=varied(p,L.color(d.Color),d.Variation)
  strength=strength or d.Strength
  if d.Face=="Whole"then
   if d.Channel~="Material"then p.Color=p.Color:Lerp(c,strength)end
   if d.Channel~="Color"then p.Material=Enum.Material[d.Material];p.MaterialVariant=scaledVariant(d)
    for _,t in p:GetChildren()do if t:IsA("Texture")then
     if t:GetAttribute("RTS_SurfaceFace70")then t.Parent=nilelse t.Transparency=1 end
    end end
   end
   if d.ApplyTransparency then p.Transparency=d.Transparency end
   if d.ApplyReflectance then p.Reflectance=d.Reflectance end
  else
   local faces=d.Face=="Top"and{"Top"}or d.Face=="Sides"and{"Front","Back","Left","Right"}or{"Top","Bottom","Front","Back","Left","Right"}
   for _,face in faces do
    local name="Surface70_"..face;local t=p:FindFirstChild(name)
    if not t then t=Instance.new("Texture");t.Name=name;t.Face=Enum.NormalId[face];t:SetAttribute("RTS_SurfaceFace70",true);t.Color3=p.Color;t.Transparency=0;t.Parent=p end
    if d.Channel~="Material"then t.Color3=t.Color3:Lerp(c,strength)end
    if d.Channel~="Color"then t.Texture=d.Texture;t.StudsPerTileU=d.TileU;t.StudsPerTileV=d.TileV;t.OffsetStudsU=d.OffsetU;t.OffsetStudsV=d.OffsetV end
    if d.ApplyTransparency then t.Transparency=d.Transparency end
   end
  end
  if d.CopyTextures and d.Face=="Whole"and d.Channel~="Color"then restoreTextures(p,d.Textures)end
  p:SetAttribute("RTS_SurfaceOverride70",d.Policy~="Follow");p:SetAttribute("RTS_SurfacePolicy70",d.Policy)
  p:SetAttribute("RTS_SurfaceRevision70",70)
 end
 function S.stylePreview(p,settings)
  local c=S.previewPart(p);local ok,err=pcall(function()applyOne(c,S.normalize(settings))end)
  if not ok then c:Destroy();error(err)end
  return c
 end
 local attrKeys={"RTS_SurfaceOriginal70","RTS_SurfaceOverride70","RTS_SurfacePolicy70","RTS_SurfaceRevision70","RTS_SurfaceSeed70"}
 local function snapshot(p)
  local attrs={};for _,k in attrKeys do attrs[k]=p:GetAttribute(k)end
  return {Part=p,Data=data(p),Attrs=attrs}
 end
 local function restore(snap)
  local p=snap.Part;if not p.Parent then return end;restoreData(p,snap.Data)
  for _,k in attrKeys do p:SetAttribute(k,snap.Attrs[k])end
 end
 function S.operation(m,parts)
  edit(m);assert(#parts>0,"Select editable surfaces; locked objects are skipped.")
  assert(#parts<=S.Limit,"Choose a smaller scope.")
  local op={Map=m,Parts=parts,Snapshots={},Created={},Closed=false}
  for _,p in parts do assert(S.eligible(m,p)and not S.locked(m,p),"Unlock selected surfaces first.");op.Snapshots[#op.Snapshots+1]=snapshot(p)end
  function op:render(settings,progress,cancelled)
   assert(not self.Closed,"This surface operation has finished.");edit(m)
   local d=S.normalize(settings)
   for _,p in self.Parts do assert(p.Parent and not S.locked(m,p),"The target changed or became locked.");validatePart(p,d)end
   for _,s in self.Snapshots do restore(s)end
   local ok,err=pcall(function()
    for i,p in self.Parts do
     assert(not self.Closed,"Surface preview cancelled.")
     assert(not(cancelled and cancelled()),"Surface operation cancelled.")
     applyOne(p,d)
     if i%64==0 then if progress then progress(i,#self.Parts)end;task.wait()end
    end
    if progress then progress(#self.Parts,#self.Parts)end
   end)
   if not ok then for _,s in self.Snapshots do restore(s)end;error(err)end
   return #self.Parts
  end
  function op:cancel()
   if self.Closed then return end
   for _,s in self.Snapshots do restore(s)end
   for _,p in self.Created do if p.Parent then p.Parent=nil end end
   self.Closed=true
  end
  function op:commit()
   assert(not self.Closed,"This surface operation has finished.")
   edit(m);for _,p in self.Parts do assert(S.eligible(m,p)and not S.locked(m,p),"The target changed or became locked.")end;self.Closed=true;E.touch(m);return #self.Parts
  end
  return op
 end
 function S.apply(m,parts,settings,progress,cancelled)
  local op=S.operation(m,parts)
  local ok,result=pcall(function()op:render(settings,progress,cancelled);return op:commit()end)
  if not ok then op:cancel();error(result)end
  return result
 end
 local function near(p,point,radius,shape,normal)
  local q=p.CFrame:PointToObjectSpace(point)
  local clamp=V(math.clamp(q.X,-p.Size.X/2,p.Size.X/2),math.clamp(q.Y,-p.Size.Y/2,p.Size.Y/2),math.clamp(q.Z,-p.Size.Z/2,p.Size.Z/2))
  local delta=p.CFrame:PointToWorldSpace(clamp)-point
  local plane=math.abs(delta:Dot(normal))
  if plane>1.5 then return false end
  if shape=="Square"then return math.abs(delta.X)<=radius and math.abs(delta.Y)<=radius and math.abs(delta.Z)<=radius,math.max(math.abs(delta.X),math.abs(delta.Z))end
  local planar=(delta-normal*delta:Dot(normal)).Magnitude
  return planar<=radius,planar
 end
 function S.connected(m,seed,o)
  edit(m);assert(seed and S.eligible(m,seed),"Click a starting surface.")
  o=o or{};local candidates=S.candidates(m,o.Filter,o.Layer);local base=S.read(seed);local matched={}
  for _,p in candidates do
   if not S.locked(m,p)and p.Material.Name==base.Material and p.MaterialVariant==seed.MaterialVariant and distanceColor(p.Color,seed.Color)<.01 then matched[#matched+1]=p end
  end
  assert(#matched<=2048,"Connected fill supports 2048 matching parts. Use a layer or smaller selection.")
  local out={seed};local seen={[seed]=true};local index=1
  while index<=#out do
   local a=out[index];index+=1
   for _,p in matched do if not seen[p]then
    local gap=(a.Position-p.Position).Magnitude-(a.Size.Magnitude+p.Size.Magnitude)/2
    local q=a.CFrame:PointToObjectSpace(p.Position)
    local adjoining=math.abs(q.X)<=a.Size.X/2+p.Size.X/2+.15 and math.abs(q.Y)<=a.Size.Y/2+p.Size.Y/2+.15 and math.abs(q.Z)<=a.Size.Z/2+p.Size.Z/2+.15
    if gap<=.2 and adjoining then seen[p]=true;out[#out+1]=p end
   end end
   if index%32==0 then task.wait()end
  end
  return out
 end
 function S.replaceTargets(m,parts,sample,mode)
  edit(m);assert(sample,"Sample an appearance first.");local out={}
  for _,p in parts do
   local color=distanceColor(p.Color,L.color(sample.Color))<.025
   local material=p.Material.Name==sample.Material and p.MaterialVariant==(sample.Variant or"")
   if(mode=="Color"and color)or(mode=="Material"and material)or(mode=="Both"and color and material)then out[#out+1]=p end
  end;return out
 end
 local function patch(m,x,z,created)
  local folder=m:FindFirstChild("SurfacePaint70")
  if not folder then folder=Instance.new("Folder");folder.Name="SurfacePaint70";folder.Parent=m;created[#created+1]=folder end
  local key="Finish_"..x.."_"..z;local p=folder:FindFirstChild(key)
  if p then return p end
  local g=m.Ground;local localPoint=V(x*8,0,z*8)
  assert(math.abs(localPoint.X)<=g.Size.X/2-4 and math.abs(localPoint.Z)<=g.Size.Z/2-4,"Brush crosses the map edge.")
  p=Instance.new("Part");p.Name=key;p.Size=V(8,.012,8);p.CFrame=g.CFrame*CFrame.new(x*8,g.Size.Y/2+.006,z*8)
  p.Color=g.Color;p.Material=g.Material;p.MaterialVariant=g.MaterialVariant;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
  p:SetAttribute("RTS_MapBuilderObject",true);p:SetAttribute("RTS_SurfacePatch70",true);p:SetAttribute("RTS_MapObjectType","CosmeticSurface");p:SetAttribute("RTS_SurfaceOverride70",true)
  p.Parent=folder;created[#created+1]=p;return p
 end
 function S.stroke(m,settings,o)
  edit(m);local d=S.normalize(settings);o=o or{}
  local stroke={Snapshots={},Created={},Count=0,Closed=false}
  local candidates=S.candidates(m,o.Filter,o.Layer)
  if o.Target=="Selected"then candidates=o.Parts or{}end
  function stroke:dab(hit)
   assert(not self.Closed,"Stroke has ended.");edit(m)
   local radius=math.clamp(o.Size or 24,4,96)/2;local point=hit.Position
   if o.Grid and o.Grid>0 then point=E.snap(point,o.Grid)end
   local targets={}
   if hit.Part==m.Ground and(o.Target~="Selected"or table.find(candidates,m.Ground))then
    local g=m.Ground;local q=g.CFrame:PointToObjectSpace(point);local cells=math.ceil(radius/8)
    local x,z=math.round(q.X/8),math.round(q.Z/8)
    for dx=-cells,cells do for dz=-cells,cells do
     local dist=Vector2.new(dx*8,dz*8).Magnitude
     if(o.Shape=="Square"or dist<=radius)and math.abs((x+dx)*8)<=g.Size.X/2-4 and math.abs((z+dz)*8)<=g.Size.Z/2-4 then
      local p=patch(m,x+dx,z+dz,self.Created);targets[#targets+1]={p,dist}
     end
    end end
   else
    for _,p in candidates do if p.Parent and p~=m.Ground and not S.locked(m,p)then
     local yes,dist=near(p,point,radius,o.Shape,hit.Normal)
     if yes then targets[#targets+1]={p,dist}end
    end end
   end
   for _,row in targets do local p,dist=row[1],row[2]
    if self.Snapshots[p]then continue end
    assert(self.Count<4096,"A stroke supports 4096 parts. Release and start another stroke.")
    if S.locked(m,p)then continue end
    validatePart(p,d);local snap=snapshot(p);self.Snapshots[p]=snap;self.Count+=1
    local weight=o.Edge=="Soft"and math.max(.05,1-dist/radius)or 1
    applyOne(p,d,d.Strength*weight)
   end
   return self.Count
  end
  function stroke:cancel()
   if self.Closed then return end
   for _,snap in self.Snapshots do restore(snap)end
   for i=#self.Created,1,-1 do local p=self.Created[i];if p.Parent then p.Parent=nil end end
   self.Closed=true
  end
  function stroke:commit()assert(not self.Closed,"Stroke ended.");edit(m);self.Closed=true;if self.Count>0 then E.touch(m)end;return self.Count end
  return stroke
 end
 function S.restore(m,parts,id,custom)
  edit(m);local b=E.Catalog.Biomes[id or E.biome(m)];assert(b,"Choose a biome.")
  for _,p in parts do assert(S.eligible(m,p)and not S.locked(m,p),"Unlock selected surfaces first.")end
  for i,p in parts do
   assert(not S.locked(m,p),"Unlock selected surfaces first.")
   local encoded=p:GetAttribute("RTS_SurfaceOriginal70")
   if encoded then local ok,d=pcall(H.JSONDecode,H,encoded);if ok then restoreData(p,d)end end
   local role=p:GetAttribute("RTS_EditorTint")
   local c=role and b[role]or(S.category(p)=="Ground"and b.Ground)or(S.category(p)=="Liquids"and not p:GetAttribute("RTS_SurfaceStyle63")and b.Water)
   if c then
    local lift,neutral=p:GetAttribute("RTS_EditorTintLift69"),p:GetAttribute("RTS_EditorTintNeutral69")
    p.Color=lift and neutral and c:Lerp(neutral,lift)or c
    if role=="Ground"or role=="Grass"or p==m.Ground then p.Material=b.Material;p.MaterialVariant=""end
   end
   p:SetAttribute("RTS_SurfaceOverride70",custom==true);p:SetAttribute("RTS_SurfacePolicy70",custom and"Custom"or"Follow")
   if not custom then p:SetAttribute("RTS_SurfaceOriginal70",nil)end
   if i%64==0 then task.wait()end
  end
  E.touch(m);return #parts
 end
 function S.keep(m,parts)
  edit(m);for _,p in parts do assert(S.eligible(m,p)and not S.locked(m,p),"Unlock targets first.")end;for _,p in parts do if not p:GetAttribute("RTS_SurfaceOriginal70")then p:SetAttribute("RTS_SurfaceOriginal70",H:JSONEncode(data(p)))end;p:SetAttribute("RTS_SurfaceOverride70",true);p:SetAttribute("RTS_SurfacePolicy70","Custom")end;E.touch(m);return #parts
 end
 function S.convert(m,parts,id)
  edit(m);assert(E.liquid(id),"Choose Water or Lava.")
  local liquids={};for _,p in parts do assert(p:GetAttribute("RTS_MapObjectType")=="Water"and not S.locked(m,p),"Select unlocked liquid tiles only.");liquids[#liquids+1]=p end
  assert(#liquids>0,"Select a liquid layer.")
  for _,p in liquids do
   if not p:GetAttribute("RTS_SurfaceOriginal70")then p:SetAttribute("RTS_SurfaceOriginal70",H:JSONEncode(data(p)))end
   E.setLiquidStyle70(p,id);p.MaterialVariant="";p:SetAttribute("RTS_SurfaceOverride70",true);p:SetAttribute("RTS_SurfacePolicy70","Custom")
  end
  E.touch(m);return #liquids
 end
 function S.liquidGeometry(m,objects,level,depth)
  edit(m);local roots=E.selection(m,objects);assert(#roots>0,"Select a liquid layer.")
  local parts=S.parts(m,roots,{Scope="Layer",Filter="Liquids"});assert(#parts>0,"Select a liquid layer.")
  for _,root in roots do assert(root:GetAttribute("RTS_LiquidLayer64"),"Select the complete liquid layer for level/depth changes.")end
  if level then
   local top=m.Ground.Position.Y+m.Ground.Size.Y/2+math.clamp(level,-32,128);local first=parts[1]
   E.transform(m,roots,"Move",V(0,top-(first.Position.Y+first.Size.Y/2),0))
   for _,p in parts do p:SetAttribute("RTS_LiquidTop64",p.Position.Y+p.Size.Y/2)end
  end
  if depth then E.liquidDepth(m,roots,depth)end
  E.touch(m);return #parts
 end
 local function library()
  local root=game.ServerStorage:FindFirstChild("RTSWorkshopSurfaceLibrary70")
  if not root then root=Instance.new("Folder");root.Name="RTSWorkshopSurfaceLibrary70";root.Parent=game.ServerStorage end
  return root
 end
 function S.presets(userId,kind)
  local result=kind=="Palette"and{}or L.starters()
  for _,o in library():GetChildren()do if o:IsA("StringValue")and o:GetAttribute("Kind")== (kind or"Surface")and(o:GetAttribute("Shared")or o:GetAttribute("OwnerId")==userId)then
   local ok,d=pcall(H.JSONDecode,H,o.Value);if ok then d.Id=o.Name;d.Shared=o:GetAttribute("Shared");d.Owner=o:GetAttribute("OwnerId");result[#result+1]=d end
  end end
  return result
 end
 function S.savePreset(userId,name,group,settings,shared,id,kind)
  assert(not game.RunService:IsRunning(),"Stop Play before editing presets.")
  assert(type(userId)=="number"and userId>0,"Sign into Studio.")
  name=tostring(name):gsub("[%c]",""):sub(1,48);assert(#name>0,"Name your preset.")
  local content={Name=name,Group=tostring(group or"Custom"):sub(1,32)}
  if kind=="Palette"then
   assert(type(settings)=="table"and #settings>=1 and #settings<=24,"Palettes contain 1–24 colours.")
   content.Colors={};for _,hex in settings do content.Colors[#content.Colors+1]=L.hex(L.color(hex))end
  else content.Settings=S.normalize(settings)end
  local root=library();local existing=id and root:FindFirstChild(id)
  if existing then assert(existing:GetAttribute("OwnerId")==userId,"Duplicate another author's preset to edit your own copy.")end
  local value=existing or Instance.new("StringValue");value.Name=existing and existing.Name or"Preset_"..H:GenerateGUID(false)
  value.Value=H:JSONEncode(content);value:SetAttribute("OwnerId",userId);value:SetAttribute("Shared",shared==true);value:SetAttribute("Kind",kind or"Surface");value.Parent=root
  return value.Name
 end
 function S.export(settings,name)
  return H:JSONEncode({Format="IronvaleSurface70",Name=name or"Transferred finish",Settings=S.normalize(settings)})
 end
 function S.import(value)
  assert(type(value)=="string"and #value<12000,"Paste an IRONVALE surface preset under 12 KB.")
  local d=H:JSONDecode(value);assert(d.Format=="IronvaleSurface70"and type(d.Settings)=="table","This is not an IRONVALE surface preset.")
  return S.normalize(d.Settings),tostring(d.Name or"Imported finish"):sub(1,48)
 end
 S.Library=L
 return S
end
return Module
