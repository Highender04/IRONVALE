-- Creative authoring facade. Marker validation remains in the established gameplay editor.
local B=require(script.Parent.RTSMapEditor59);local E=setmetatable({Version="10.2.74"},{__index=B})
local V=Vector3.new
local Creations=require(script.Parent.RTSWorkshopCreations67).new(B)
local Paths=require(script.Parent.RTSWorkshopPaths67).new(B)
local creationMetrics={}
local function edit(m)assert(not game.RunService:IsRunning(),"Stop Play before editing.");B.assertWorkspace(m)end
local function folder(m,n)local f=m:FindFirstChild(n)or Instance.new("Folder");f.Name=n;f.Parent=m;return f end
function E.snap(p,g)
 if not g or g<=0 then return p end
 return B.snap(p,g)
end
function E.liquid(id)return id=="Water"or(B.Catalog.SurfaceStyles[id]and B.Catalog.SurfaceStyles[id].Liquid)end

E.Catalog=table.clone(B.Catalog);E.Catalog.Tools=table.clone(B.Catalog.Tools);E.Catalog.Order=table.clone(B.Catalog.Order);E.Catalog.Categories=table.clone(B.Catalog.Categories);table.insert(E.Catalog.Categories,"Creations")
Creations.refresh(E.Catalog)
E.Catalog.Tools.BlendGround={Id="BlendGround",Name="Blend ground colours",Category="Terrain",Description="Soften painted ground colour boundaries without changing height, material or gameplay.",Width=16,Depth=16,Height=0,Paint=true,Preview="Land"}
table.insert(E.Catalog.Order,"BlendGround")
E.Catalog.Tools.Waterfall={Id="Waterfall",Name="Waterfall decoration",Category="Terrain",Description="Place the top at a cliff edge. Height controls the drop. Decorative only: boats need connected water and cannot climb waterfalls.",Width=16,Depth=8,Height=24,Paint=false}
table.insert(E.Catalog.Order,"Waterfall")
local function waterfall(biome,o)
 o=o or{};local h=math.clamp(o.Height or 24,4,64);local m=Instance.new("Model");m.Name="Waterfall"
 local b=E.Catalog.Biomes[biome]or E.Catalog.Biomes.Greenlands
 for i=1,4 do
  local p=Instance.new("Part");p.Name="Falling water";p.Size=V(3.8,h,1.2);p.CFrame=CFrame.new((i-2.5)*3.8,-h/2,math.sin(i)*.3)
  p.Color=b.Water:Lerp(Color3.fromRGB(191,225,227),i*.07);p.Material=Enum.Material.Glass;p.Transparency=.25+(i%2)*.1;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.Parent=m
 end
 local foam=Instance.new("Part");foam.Name="Foam at base";foam.Size=V(16,.2,7);foam.CFrame=CFrame.new(0,-h,1.5);foam.Material=Enum.Material.Glass;foam.Color=Color3.fromRGB(204,230,227);foam.Transparency=.35;foam.Anchored=true;foam.CanCollide=false;foam.CanTouch=false;foam.Parent=m
 m.WorldPivot=CFrame.identity;m:SetAttribute("RTS_MapBuilderObject",true);m:SetAttribute("RTS_MapObjectType","Scenery");m:SetAttribute("RTS_EditorAsset57","Waterfall");m:SetAttribute("RTS_DecorativeWaterfall65",true)
 if o.Scale and o.Scale~=1 then m:ScaleTo(o.Scale)end;return m
end
function E.prepareOptions(m,id,p,o)
 o=table.clone(o or{});if o.Prepared65 then return o end
 if o.ScaleVariation and not E.liquid(id)and E.Catalog.Tools[id].Category~="Gameplay"then
  local q=m.Ground.CFrame:PointToObjectSpace(p);local amount=math.clamp(o.ScaleJitter or .15,0,.35)
  o.Scale=math.round(math.clamp((o.Scale or 1)*(1+math.sin(q.X*.413+q.Z*.619+(o.Variant or 1)*3.2)*amount),.65,1.75)*20)/20
 end
 o.Prepared65=true;return o
end
local function edges(m,cf,size,o)
 if not o.EdgeSnap then return cf end
 local best,distance
 local limit=math.clamp(o.EdgeDistance or 3,.25,8)
 for _,root in m.Static:GetChildren()do
  if root:IsA("Model")and root:GetAttribute("RTS_MapObjectType")~="Castle"then
   local box,other=root:GetBoundingBox();local q=box:PointToObjectSpace(cf.Position)
   if math.abs(q.Y)<other.Y/2+size.Y/2+2 and Vector2.new(q.X,q.Z).Magnitude<100 then
    local r=cf.RightVector;local z=cf.LookVector
    local rx=math.abs(box.RightVector:Dot(r))*size.X/2+math.abs(box.RightVector:Dot(z))*size.Z/2
    local rz=math.abs(box.LookVector:Dot(r))*size.X/2+math.abs(box.LookVector:Dot(z))*size.Z/2
    for _,axis in {"X","Z"}do for _,side in {-1,1}do
     local delta=axis=="X"and(side*(other.X/2+rx)-q.X)or(side*(other.Z/2+rz)-q.Z)
     local inSpan=axis=="X"and math.abs(q.Z)<=other.Z/2+rz or axis=="Z"and math.abs(q.X)<=other.X/2+rx
     if inSpan and math.abs(delta)<=limit and(not distance or math.abs(delta)<distance)then
      best=axis=="X"and box.RightVector*delta or -box.LookVector*delta;distance=math.abs(delta)
     end
    end end
   end
  end
 end
 return best and cf+best or cf
end
function E.measure(id,biome,o)
 local actual=o
 if o and o.CursorPoint and E.working()then actual=E.prepareOptions(E.working(),id,o.CursorPoint,o)end
 if Creations.is(id)then
  actual=actual or{};local key=table.concat({id,biome or"",actual.Scale or 1,actual.Variant or 1},":")
  if not creationMetrics[key]then
   local model=Creations.preview(id,biome,actual);local cf,size=model:GetBoundingBox();model:Destroy()
   local count=0;for _ in creationMetrics do count+=1 end;if count>=128 then table.clear(creationMetrics)end
   creationMetrics[key]={Centre=cf.Position,Size=size}
  end;return creationMetrics[key]
 end
 if id=="Waterfall"then local m=waterfall(biome,actual);local cf,size=m:GetBoundingBox();m:Destroy();return{Centre=cf.Position,Size=size}end
 return B.measure(id=="BlendGround"and"Land"or id,biome,actual)
end
function E.preview(id,biome,o)if Creations.is(id)then return Creations.preview(id,biome or"Greenlands",o)end;if id=="Waterfall"then return waterfall(biome,o)end;return B.preview(id=="BlendGround"and"Land"or id,biome,o)end
function E.blend(m,point,o)
 edit(m);o=o or{};local tiles=m:FindFirstChild("TerrainTiles");assert(tiles,"Paint some ground first.")
 local plans={};local radius=(o.Brush or 24)/2;local strength=math.clamp((o.Strength or 2)/10,.1,.8);local grid={}
 for _,p in tiles:GetChildren()do if p:IsA("BasePart")and p:GetAttribute("RTS_MapObjectType")=="Ground"then grid[math.round(p.Position.X/8)..":"..math.round(p.Position.Z/8)]=p end end
 for _,p in grid do
  if Vector2.new(p.Position.X-point.X,p.Position.Z-point.Z).Magnitude<=radius then
   local sum=Vector3.zero;local count=0;local x,z=math.round(p.Position.X/8),math.round(p.Position.Z/8)
   for dx=-1,1 do for dz=-1,1 do local q=grid[(x+dx)..":"..(z+dz)]
    if q and q~=p then sum+=Vector3.new(q.Color.R,q.Color.G,q.Color.B);count+=1 end
   end end
   if count>0 then local c=sum/count;plans[#plans+1]={Part=p,Color=p.Color:Lerp(Color3.new(c.X,c.Y,c.Z),strength)}end
  end
 end
 assert(#plans>0,"Point at adjoining painted ground colours.")
 for _,plan in plans do plan.Part.Color=plan.Color;plan.Part:SetAttribute("RTS_EditorTint",nil);plan.Part:SetAttribute("RTS_ColourBlended65",true)end
 B.touch(m);return plans[1].Part
end
function E.frame(m,id,point,o)
 o=E.prepareOptions(m,id,point,o);local p=E.snap(point,o.SnapGrid==false and 0 or o.Grid or 4)
 local y=point.Y;local sampledPart74
 if o.SurfaceSnap~=false then
  local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Include;ray.FilterDescendantsInstances={m}
  local hit=workspace:Raycast(V(p.X,point.Y+1,p.Z),V(0,-8,0),ray)
  sampledPart74=hit and hit.Instance
  y=hit and hit.Position.Y or B.surface(m,p)
 else y=m.Ground.Position.Y+m.Ground.Size.Y/2+(o.PlacementHeight or 0)end
 local pirateDef=E.Catalog.Tools[id]or{}
 if pirateDef.Seabed75 and o.SurfaceSnap~=false then y=m.Ground.Position.Y+m.Ground.Size.Y/2
 elseif pirateDef.WaterEmbed75 and o.SurfaceSnap~=false and o.HitPart and o.HitPart:GetAttribute("RTS_MapObjectType")=="Water"then y-=pirateDef.WaterEmbed75*(o.Scale or 1)end
 if E.liquid(id)then
  local existing=o.HitPart or sampledPart74
  y=o.LiquidMode=="Absolute"and(m.Ground.Position.Y+m.Ground.Size.Y/2+(o.LiquidHeight or 0))or((o.StrokeLiquidY and(o.StrokeLiquidY-(o.VerticalOffset or 0)))or(existing and existing:GetAttribute("RTS_MapObjectType")=="Water"and(existing.Position.Y+existing.Size.Y/2))or(y-.12))
 end
 y+=o.VerticalOffset or 0
 if o.HeightSnap and(o.HeightStep or 1)>0 then y=math.round(y/(o.HeightStep or 1))*(o.HeightStep or 1)end
 local angle=o.Rotation or 0
 if o.RotationSnap~=false then local step=o.RotationStep or 15;angle=math.round(angle/step)*step end
 if o.NaturalVariation and not E.liquid(id)then angle+=math.sin(p.X*.137+p.Z*.193+(o.Variant or 1)*2.7)*16 end
 local rotation=CFrame.Angles(0,math.rad(angle),0)
 if o.SurfaceAlign and o.HitNormal and o.HitNormal.Y>.1 then
  local up=o.HitNormal.Unit;local right=up:Cross(Vector3.zAxis)
  if right.Magnitude>.05 then right=right.Unit;rotation=CFrame.fromMatrix(Vector3.zero,right,up,right:Cross(up))*rotation end
 end
 local cf=CFrame.new(p.X,y,p.Z)*rotation
 if not E.liquid(id)and not E.Catalog.Tools[id].Paint and E.Catalog.Tools[id].Category~="Gameplay"then cf=edges(m,cf,E.measure(id,o.Biome or B.biome(m),o).Size,o)end
 return cf
end
function E.canPlace(m,id,point,o)
 o=E.prepareOptions(m,id,point,o);local d=E.Catalog.Tools[id];if not d then return false,"Choose a tool."end
 if id=="BlendGround"then return B.inside(m,point,4),"Blend adjacent painted ground colours.",CFrame.new(point)end
 if d.Category=="Gameplay"or id=="ConnectBridge"or id=="ConnectRamp"then return B.canPlace(m,id,point,o)end
 if d.Paint and not E.liquid(id)then return B.canPlace(m,id,point,o)end
 local cf=E.frame(m,id,point,o)
 local metric=not E.liquid(id)and E.measure(id,o.Biome or B.biome(m),o)
 local size=E.liquid(id)and V(o.Brush or 24,1,o.Brush or 24)or metric.Size
 local box=metric and cf*CFrame.new(metric.Centre)or cf
 for _,x in {-1,1}do for _,z in {-1,1}do if not B.inside(m,(box*CFrame.new(x*size.X/2,0,z*size.Z/2)).Position,.05)then return false,"Keep this footprint inside your map.",cf end end end
 if E.liquid(id)then
  if require(script.Parent.RTSLiquidBasins74).protected(cf,o.Brush or 24,B.protected(m))then return false,"Move starts, Farms or locked objects before cutting a basin here.",cf end
  return true,"Recessed basin: surface sits just below the bank; depth cuts downward.",cf
 end
 if not o.AllowOverlap then
  local params=OverlapParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={m.Static};params.RespectCanCollide=true
  for _,p in workspace:GetPartBoundsInBox(box,V(math.max(.1,size.X-.2),math.max(.1,size.Y-.3),math.max(.1,size.Z-.2)),params)do
   if p.Transparency<.99 then return false,"Overlaps scenery. Enable Allow overlap for creative stacking.",cf end
  end
 end
 return true,o.AllowOverlap and"Creative overlap enabled."or"Clear placement.",cf
end
function E.paintLiquid(m,id,point,o)
 edit(m);o=o or{};local ok,why,cf=E.canPlace(m,id,point,o);assert(ok,why)
 local style=B.Catalog.SurfaceStyles[id];local depth=math.clamp(o.LiquidDepth or 2,.1,16)
 local brush=math.clamp(tonumber(o.Brush)or 24,4,64);local step=brush<8 and 4 or 8
 local g=m.Ground;local at=g.CFrame:PointToObjectSpace(cf.Position);local x,z=math.round(at.X/step),math.round(at.Z/step)
 local elevation=math.round(cf.Y*100);local root=folder(m,"LiquidLayers64")
 local label=tostring(o.LiquidLayerName or id):gsub("[^%w _%-]",""):sub(1,32);if label==""then label=id end
 local layerId=label.."_Level_"..elevation
 local layer=root:FindFirstChild(layerId)
 if not layer then layer=Instance.new("Model");layer.Name=layerId;layer.Parent=root end
 layer:SetAttribute("RTS_EditorAsset57","LiquidLayer64");layer:SetAttribute("RTS_LiquidLayer64",true);layer:SetAttribute("RTS_MapBuilderObject",true)
 local radius=brush/2;local count=math.max(1,math.floor(brush/step));local last
 local basinCells={}
 for dx=-math.floor(count/2),math.ceil(count/2)-1 do for dz=-math.floor(count/2),math.ceil(count/2)-1 do
  if o.Shape=="Circle"and Vector2.new(dx*step,dz*step).Magnitude>radius then continue end
  local p=V(g.Position.X+(x+dx)*step,cf.Y,g.Position.Z+(z+dz)*step)
  if B.inside(m,p,step/2+.05)then basinCells[#basinCells+1]={Position=p,Size=V(step,1,step)}end
 end end
 require(script.Parent.RTSLiquidBasins74).carve(m,basinCells,depth)
 for dx=-math.floor(count/2),math.ceil(count/2)-1 do for dz=-math.floor(count/2),math.ceil(count/2)-1 do
  if o.Shape=="Circle"and Vector2.new(dx*step,dz*step).Magnitude>radius then continue end
  local px,pz=g.Position.X+(x+dx)*step,g.Position.Z+(z+dz)*step
  if not B.inside(m,V(px,cf.Y,pz),step/2+.05)then continue end
    require(script.Parent.RTSLiquidBasins74).trimLiquid(m,V(px,cf.Y,pz),step,step,cf.Y)
  local name="Liquid"..step.."_"..(x+dx).."_"..(z+dz);local old=layer:FindFirstChild(name)
  if old then old.Parent=nil end
  local p=Instance.new("Part");p.Name=name;p.Size=V(step,depth,step);p.CFrame=CFrame.new(px,cf.Y-depth/2,pz)
  p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.Material=style and style.Material or Enum.Material.Glass;p.Color=style and style.Color or B.Catalog.Biomes[B.biome(m)].Water
  p.Transparency=style and style.Lava and 0 or .25;p:SetAttribute("RTS_MapBuilderObject",true);p:SetAttribute("RTS_MapObjectType","Water")
  p:SetAttribute("RTS_SurfaceStyle63",id);p:SetAttribute("RTS_WaterClass73",style and style.Ocean and"Ocean"or style and style.Lava and"Lava"or"River");p:SetAttribute("RTS_LiquidType63",style and style.Lava and"Lava"or id);p:SetAttribute("RTS_Lava63",style and style.Lava or nil)
  p:SetAttribute("RTS_LiquidTop64",cf.Y);p:SetAttribute("RTS_LiquidDepth64",depth)
  local nav=Instance.new("Part");nav.Name="LiquidNavigation";nav.Size=V(step,8,step);nav.CFrame=CFrame.new(px,cf.Y+4,pz);nav.Transparency=1;nav.Anchored=true;nav.CanCollide=false;nav.CanTouch=false;nav.CanQuery=false
  local mod=Instance.new("PathfindingModifier");mod.Label="Water";mod.Parent=nav;nav.Parent=p;p.Parent=layer;last=p
 end end
 B.touch(m);return last
end
function E.place(m,id,p,o)
 edit(m);o=E.prepareOptions(m,id,p,o);local d=E.Catalog.Tools[id];assert(d,"Select a tool.")
 if id=="BlendGround"then return E.blend(m,p,o)end
 if E.liquid(id)then 
return E.paintLiquid(m,id,p,o)end
 if d.Paint or d.Category=="Gameplay"or id=="ConnectBridge"or id=="ConnectRamp"then return B.place(m,id,p,o)end
 local ok,why,cf=E.canPlace(m,id,p,o);assert(ok,why)
 local model=E.preview(id,o.Biome or B.biome(m),o)
 model:PivotTo(cf);model:SetAttribute("RTS_ManualHeight64",o.SurfaceSnap==false or(o.VerticalOffset or 0)~=0)
 model.Parent=m.Static
 if model:GetAttribute("RTS_PirateAsset75")then require(script.Parent.RTSPiratePlacement75).placed(m)end
 B.touch(m);return model
end
function E.setLiquidStyle70(p,id)
 assert(p:IsA("BasePart")and p:GetAttribute("RTS_MapObjectType")=="Water","Choose a liquid tile.")
 assert(E.liquid(id),"Choose a liquid style.")
 local style=B.Catalog.SurfaceStyles[id]
 p.Color=style and style.Color or B.Catalog.Biomes[B.biome(E.working())].Water
 p.Material=style and style.Material or Enum.Material.Glass
 p.Transparency=style and style.Lava and 0 or .25
 p:SetAttribute("RTS_Lava63",style and style.Lava or nil)
 p:SetAttribute("RTS_SurfaceStyle63",id)
 p:SetAttribute("RTS_WaterClass73",style and style.Ocean and"Ocean"or style and style.Lava and"Lava"or"River");p:SetAttribute("RTS_LiquidType63",style and style.Lava and"Lava"or id)
end
function E.recolourLiquid(m,objects,id)
 edit(m);assert(E.liquid(id),"Choose a liquid style.")
 local style=B.Catalog.SurfaceStyles[id];local count=0
 for _,root in B.selection(m,objects)do
  local all=root:IsA("BasePart")and{root}or root:GetDescendants()
  for _,p in all do if p:IsA("BasePart")and p:GetAttribute("RTS_MapObjectType")=="Water"then
   E.setLiquidStyle70(p,id);count+=1
  end end
 end
 assert(count>0,"Select a liquid layer or tile.");B.touch(m);return count
end
function E.liquidDepth(m,objects,depth)
 edit(m);depth=math.clamp(depth,.1,16);local plans={};local cells={}
 for _,root in B.selection(m,objects)do for _,p in root:IsA("BasePart")and{root}or root:GetDescendants()do
  if p:IsA("BasePart")and p:GetAttribute("RTS_MapObjectType")=="Water"then
   local surface=p.Position.Y+p.Size.Y/2;plans[#plans+1]={Part=p,Top=surface};cells[#cells+1]={Position=V(p.Position.X,surface,p.Position.Z),Size=V(p.Size.X,1,p.Size.Z)}
  end
 end end
 assert(#plans>0,"Select liquid tiles or a layer.")
 require(script.Parent.RTSLiquidBasins74).carve(m,cells,depth)
 for _,plan in plans do local p=plan.Part;p.Size=V(p.Size.X,depth,p.Size.Z);p.CFrame=CFrame.new(p.Position.X,plan.Top-depth/2,p.Position.Z)*p.CFrame.Rotation;p:SetAttribute("RTS_LiquidDepth64",depth)end
 B.touch(m);return #plans
end

local Arrange=require(script.Parent.RTSWorkshopArrange66).new(B)
function E.transform(m,objects,action,value,options)
 edit(m)
 if action=="Ground"then return B.transform(m,objects,action,value)end
 for _,o in B.selection(m,objects)do
  local kind=o:GetAttribute("RTS_MapObjectType")
  if kind=="Castle"or kind=="PlayerSpawn"or kind=="FarmPlot"or o:GetAttribute("RTS_FishingSpot")or o:GetAttribute("RTS_Landing")then return B.transform(m,objects,action,value)end
 end
 return Arrange.transform(m,objects,action,value,options)
end
function E.selectionInfo(m,objects)return Arrange.info(m,objects)end
function E.objects(m,query,filter)return Arrange.list(m,query,filter)end
function E.align(m,objects,axis,anchor)edit(m);return Arrange.align(m,objects,axis,anchor)end
function E.distribute(m,objects,axis)edit(m);return Arrange.distribute(m,objects,axis)end
function E.label(m,objects,value)edit(m);return Arrange.label(m,objects,value)end
function E.selectionSet(m,objects,label)edit(m);return Arrange.set(m,objects,label)end
function E.selectSet(m,objects)return Arrange.members(m,objects)end
function E.clearSet(m,objects)edit(m);return Arrange.unset(m,objects)end
function E.copy(m,objects)
 edit(m);local roots=B.selection(m,objects);assert(#roots>0,"Select scenery or liquid layers to copy.");assert(#roots<=128,"Copy at most 128 objects at once.")
 for _,o in roots do assert(not o:GetAttribute("RTS_EditorLocked59"),"Unlock the selection before copying.");Arrange.copyable(o)end
 local copies={};for _,o in roots do copies[#copies+1]=o:Clone()end;return copies
end
function E.duplicate(m,objects,offset)
 local copies=E.copy(m,objects);local ok,result=pcall(E.paste,m,copies,offset)
 for _,c in copies do c:Destroy()end
 if not ok then error(result)end;return result
end
function E.paste(m,copies,offset)
 edit(m);assert(copies and #copies>0,"Copy a selection first.");assert(#copies<=128,"Paste at most128 objects at once.")
 local pending={};local ok,err=pcall(function()
  for _,o in copies do
   Arrange.copyable(o);assert(not o:GetAttribute("RTS_EditorLocked59"),"Unlock copied objects first.")
   local c=o:Clone();pending[#pending+1]=c
   local cf=c:IsA("Model")and c:GetPivot()or c.CFrame;local box,size
   if c:IsA("Model")then box,size=c:GetBoundingBox()else box,size=c.CFrame,c.Size end
   local target=cf+(offset or V(16,0,16));local bounds=target*cf:ToObjectSpace(box)
   for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do assert(B.inside(m,bounds:PointToWorldSpace(size*V(x,y,z)/2),.05),"Paste would cross the map edge. Nothing was pasted.")end end end
   if c:IsA("Model")then c:PivotTo(target)else c.CFrame=target end
  end
 end)
 if not ok then for _,c in pending do c:Destroy()end;error(err)end
 Arrange.remapSets(pending)
 for _,c in pending do c.Parent=c:GetAttribute("RTS_LiquidLayer64")and folder(m,"LiquidLayers64")or m.Static end
 B.touch(m);return pending
end
function E.creations(archived)return Creations.entries(archived)end
function E.creationsFolder()return Creations.library(true)end
function E.refreshCreations()table.clear(creationMetrics);Creations.refresh(E.Catalog)end
function E.saveCreation(m,objects,title,description,id)return Creations.save(m,objects,title,description,id)end
function E.archiveCreation(id,value)return Creations.archive(id,value)end
function E.unpackCreation(m,objects)return Creations.unpack(m,objects)end
function E.planPattern(m,objects,options)return Creations.patternPlan(E,m,objects,options)end
function E.placePattern(m,objects,options)return Creations.pattern(E,m,objects,options)end
function E.planPath(m,points,options)return Paths.plan(E,m,points,options)end
function E.paintPath(m,points,options)return Paths.paint(E,m,points,options)end
function E.pathSamples(points,curved,closed)return Paths.samples(points,curved,closed)end
function E.resizeFarmPlots(m,objects,key)
 edit(m)
 local F=require(game.ReplicatedStorage.RTS.RTSFarmPlots68)
 assert(F.Widths[key],"Choose Small, Medium or Normal.")
 local roots=B.selection(m,objects);local farms={};local ignored={}
 for _,o in roots do if o:IsA("BasePart")and o:GetAttribute("RTS_MapObjectType")=="FarmPlot"then
  assert(not o:GetAttribute("RTS_EditorLocked59"),"Unlock the Farm plot first.")
  farms[#farms+1]=o;ignored[o]=true
 end end
 assert(#farms>0,"Select Farm plot markers on your map first.")
 local size=F.markerSize(key)
 for i,o in farms do
  local _,yaw=o.CFrame:ToOrientation()
  local options={FarmPlotSize=key,Rotation=math.deg(yaw),Grid=1,ExactPosition=true,IgnoreFarmPlots=ignored}
  local ok,why=B.canPlace(m,"FarmPlot",o.Position,options);assert(ok,why)
  for j=1,i-1 do assert(not F.tooClose(o.CFrame,size,farms[j].CFrame,size,1),"The enlarged Farm plots overlap. Move them apart first.")end
 end
 for _,o in farms do F.setPlot(o,key)end
 B.touch(m);return #farms
end
function E.styleFarmPlots(m,objects,style)
 edit(m);local F=require(game.ReplicatedStorage.RTS.RTSFarmPlots68)
 assert(table.find(F.Styles,style),"Choose a Farm style.")
 local roots=B.selection(m,objects);local farms={}
 for _,o in roots do if o:IsA("BasePart")and o:GetAttribute("RTS_MapObjectType")=="FarmPlot"then
  assert(not o:GetAttribute("RTS_EditorLocked59"),"Unlock the Farm plot first.");farms[#farms+1]=o
 end end
 assert(#farms>0,"Select Farm plot markers first.")
 for _,o in farms do o:SetAttribute("RTS_FarmStyle69",style)end
 B.touch(m);return #farms
end
E.Surfaces=require(script.Parent.RTSWorkshopSurfaces70).new(E)
return E
