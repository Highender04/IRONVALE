-- Focused authoring extension. Legacy markers, Castle construction and save format survive.
local E={Version="10.2.57",WorkingName="RTSMapBuilder_Working"}
local SS=game:GetService("ServerStorage");local Run=game:GetService("RunService")
local Legacy=require(script.Parent.RTSMapEditor55)
local Recovery=require(script.Parent.RTSMapDraftRetention160)
E.assertSaveName=Legacy.assertSaveName;E.copySharedCanvas=Legacy.copySharedCanvas;E.bindWorkspace=Legacy.bindWorkspace;E.workspaceInfo=Legacy.workspaceInfo;E.workspaceName=Legacy.workspaceName;E.assertWorkspace=Legacy.assertWorkspace;E.reconcileWorkspace=Legacy.reconcileWorkspace
local Catalog=require(script.Parent.RTSMapWorkshopCatalog57);local Assets=require(script.Parent.RTSMapWorkshopAssets57)
E.Catalog=Catalog;E.working=Legacy.working;E.inside=Legacy.inside;E.configure=Legacy.configure;E.erase=Legacy.erase
local surfaces=setmetatable({},{__mode="k"})
function E.surface(m,p)
 local record=surfaces[m]
 if not record then
  record={};surfaces[m]=record
  local function invalidate()record.Parts=nil end
  record.Add=m.DescendantAdded:Connect(invalidate);record.Remove=m.DescendantRemoving:Connect(invalidate)
  m.Destroying:Connect(function()record.Add:Disconnect();record.Remove:Disconnect();surfaces[m]=nil end)
 end
 if not record.Parts then
  local parts={m.Ground};for _,v in m:GetDescendants()do if v:IsA("BasePart")and(v:GetAttribute("RTS_BridgeWalkable")==true or v:GetAttribute("RTS_BuildableSurface")==true or v:GetAttribute("RTS_EditorCell")==true and v:GetAttribute("RTS_MapObjectType")~="Water")then parts[#parts+1]=v end end
  record.Parts=parts
 end
 local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Include;ray.FilterDescendantsInstances=record.Parts
 local hit=workspace:Raycast(Vector3.new(p.X,180,p.Z),Vector3.new(0,-320,0),ray)
 return hit and hit.Position.Y or m.Ground.Position.Y+m.Ground.Size.Y/2
end
function E.invalidate(m)local r=surfaces[m];if r then r.Parts=nil end end
local counts={["1v1"]=2,["2v2"]=4,["3v3"]=6}
local function edit()assert(not Run:IsRunning(),"Stop Play to use the map workshop.")end
local function folder(parent,name)local f=parent:FindFirstChild(name)or Instance.new("Folder");f.Name=name;f.Parent=parent;return f end
local function dirty(m)
 m:SetAttribute("RTS_LaunchReady",false);m:SetAttribute("RTS_MapFormatVersion",E.Version.."-authored")
 local record=surfaces[m];if record then record.Parts=nil end
end
function E.snap(p,grid)grid=math.clamp(tonumber(grid)or 4,1,16);return Vector3.new(math.floor(p.X/grid+.5)*grid,p.Y,math.floor(p.Z/grid+.5)*grid)end
function E.biome(m)return Catalog.Biomes[m:GetAttribute("RTS_Biome")]and m:GetAttribute("RTS_Biome")or"Greenlands"end
function E.preserve(m,reason)
 edit();Legacy.assertWorkspace(m);return Legacy.preserve(m,reason or "manual")
end
function E.applyBiome(m,id)
 edit();Legacy.assertWorkspace(m);assert(Catalog.Biomes[id],"Choose a biome.");local b=Catalog.Biomes[id];m:SetAttribute("RTS_Biome",id)
 if not m.Ground:GetAttribute("RTS_SurfaceOverride70")then m.Ground.Color=b.Ground;m.Ground.Material=b.Material end
 local n=0;for _,x in m:GetDescendants()do if x:IsA("BasePart")and not x:GetAttribute("RTS_SurfaceOverride70")then
  local role=x:GetAttribute("RTS_EditorTint");local kind=x:GetAttribute("RTS_MapObjectType")
  if role and b[role]then
   x.Color=b[role]
   local lift=x:GetAttribute("RTS_EditorTintLift69");local neutral=x:GetAttribute("RTS_EditorTintNeutral69")
   if lift and neutral then x.Color=x.Color:Lerp(neutral,lift)end
   if role=="Grass"or role=="Ground"then x.Material=b.Material end
  elseif kind=="Water"and not x:GetAttribute("RTS_SurfaceStyle63")then x.Color=b.Water
  elseif x:GetAttribute("RTS_EditorCell")==true and kind=="Ground"and not x:GetAttribute("RTS_SurfaceStyle63")then x.Color=b.Ground;x.Material=b.Material end
  n+=1;if n%400==0 then task.wait()end
 end end;dirty(m)
end
function E.create(name,mode,width,depth,options)
 edit();options=options or{};local m=Legacy.create(name,mode,width,depth);E.applyBiome(m,options.Biome or"Greenlands")
 if options.Starts then E.addMissingStarts(m)end
 if options.Farms then E.addHomeFarms(m,options.Farms);E.addCentralFarm(m)end
 return m
end
function E.resize(m,width,depth)
 edit();Legacy.assertWorkspace(m);width=math.clamp(math.floor((tonumber(width)or 320)/8+.5)*8,160,768);depth=math.clamp(math.floor((tonumber(depth)or 256)/8+.5)*8,160,768)
 local g=m.Ground
 for _,x in m:GetDescendants()do if x:IsA("BasePart")and x~=g and x:GetAttribute("RTS_MapObjectType")~="Border"then
  local at=g.CFrame:PointToObjectSpace(x.Position);local extent=x.Size.Magnitude*.5
  if math.abs(at.X)+math.min(extent,math.max(x.Size.X,x.Size.Z))>width/2 or math.abs(at.Z)+math.min(extent,math.max(x.Size.X,x.Size.Z))>depth/2 then error("That size would cut off objects. Move edge objects inward or choose a larger canvas.")end
 end end
 E.preserve(m,"before_resize");g.Size=Vector3.new(width,g.Size.Y,depth)
 for i,data in {{Vector3.new(width+8,90,4),Vector3.new(0,40,-depth/2-2)},{Vector3.new(width+8,90,4),Vector3.new(0,40,depth/2+2)},{Vector3.new(4,90,depth),Vector3.new(-width/2-2,40,0)},{Vector3.new(4,90,depth),Vector3.new(width/2+2,40,0)}}do
  local p=m:FindFirstChild("Border_"..i);if p then p.Size=data[1];p.CFrame=CFrame.new(g.Position.X,g.Position.Y+g.Size.Y/2,g.Position.Z)*CFrame.new(data[2])end
 end
 m:SetAttribute("RTS_Width",width);m:SetAttribute("RTS_Depth",depth);m:SetAttribute("RTS_PlayableSizeStuds",width);m:SetAttribute("RTS_MapSize","Custom");dirty(m)
end
function E.preview(id,biome,options)return Assets.make(id,biome or"Greenlands",options)end
local metrics={}
function E.measure(id,biome,options)
 options=options or{};local key=table.concat({id,biome or"",options.Height or"",options.Scale or 1,options.Length or 52,options.Style or"Wood",options.FarmPlotSize or"Normal",options.FarmStyle69 or"Wheat",options.Variant or 1},":")
 if metrics[key]then return metrics[key]end
 local m=E.preview(id,biome,options);local cf,size=m:GetBoundingBox();m:Destroy()
 local v={Centre=cf.Position,Size=size};metrics[key]=v;return v
end
local function placement(m,id,point,o)
 local p=o.ExactPosition and point or E.snap(point,o.Grid);local at=Vector3.new(p.X,E.surface(m,p),p.Z)
 if id=="LilyPatch"then local w=E.waterAt(m,p-Vector3.new(0,200,0));if w then at=Vector3.new(p.X,w.Position.Y+w.Size.Y/2+.03,p.Z)end end
 if id=="Bridge"then at=Vector3.new(p.X,m.Ground.Position.Y+m.Ground.Size.Y/2,p.Z)end
 return CFrame.new(at)*CFrame.Angles(0,math.rad(o.Rotation or 0),0)
end
-- Inclusive union checks close seams between adjacent water cells.
function E.waterAt(m,p)
 for _,w in m:GetDescendants()do if w:IsA("BasePart")and w:GetAttribute("RTS_MapObjectType")=="Water"then
  local q=w.CFrame:PointToObjectSpace(p)
  if math.abs(q.X)<=w.Size.X/2+.01 and math.abs(q.Z)<=w.Size.Z/2+.01 and p.Y<=w.Position.Y+w.Size.Y/2+.15 then return w end
 end end
end
function E.openWater(m,p,radius)
 for _,x in {-1,0,1}do for _,z in {-1,0,1}do if not E.waterAt(m,p+Vector3.new(x*radius,0,z*radius))then return false end end end;return true
end
function E.dryFootprint(m,cf,size)
 -- Separating-axis test: reject any water overlap, including a footprint straddling a bank.
 local ax,az=cf.RightVector,cf.LookVector
 for _,w in m:GetDescendants()do if w:IsA("BasePart")and w:GetAttribute("RTS_MapObjectType")=="Water"and cf.Y<=w.Position.Y+w.Size.Y/2+.15 then
  local bx,bz=w.CFrame.RightVector,w.CFrame.LookVector;local delta=w.Position-cf.Position;local overlaps=true
  for _,axis in {ax,az,bx,bz}do
   local a=math.abs(axis:Dot(ax))*size.X/2+math.abs(axis:Dot(az))*size.Z/2
   local b=math.abs(axis:Dot(bx))*w.Size.X/2+math.abs(axis:Dot(bz))*w.Size.Z/2
   if math.abs(delta:Dot(axis))>=a+b-.02 then overlaps=false;break end
  end
  if overlaps then return false end
 end end
 return true
end
function E.canPlace(m,id,point,o)
 o=o or{};local def=Catalog.Tools[id];if not def then return false,"Select a tool."end
 local cf=placement(m,id,point,o)
 if id=="LilyPatch"and not E.waterAt(m,cf.Position-Vector3.new(0,2,0))then return false,"Water lilies need a liquid surface.",cf end
 if def.Paint then return E.inside(m,cf.Position,4),"Keep the brush centre on the map.",cf end
 if def.Category=="Gameplay"then
  if id=="Fishing"and not E.openWater(m,cf.Position,4)then return false,"Place the whole fishing site on open water, clear of bridges and banks.",cf end
  local FarmSizes=require(game.ReplicatedStorage.RTS.RTSFarmPlots68)
  local isFarm=id=="FarmPlot"or id=="CentralFarm"
  local footprint=isFarm and FarmSizes.markerSize(o.FarmPlotSize)or Vector3.new(def.Width,1,def.Depth)
  local padding=id=="Castle"and 18 or isFarm and(footprint.X/2+.5)or 8
  if not E.inside(m,cf.Position,padding)then return false,"Keep the complete marker inside the map.",cf end
  if id=="Castle"or id=="Spawn"then local slot=math.floor(o.Slot or 1);if slot<1 or slot>(counts[m:GetAttribute("RTS_GameMode")]or 2)then return false,"Select a player slot used by this mode.",cf end end
  if id=="Castle"or id=="Spawn"or id=="FarmPlot"or id=="CentralFarm"then
   if not E.dryFootprint(m,cf,footprint)then return false,"Starts and Farm plots need a completely dry footprint or a supported bridge deck.",cf end
   if isFarm then for _,v in m.FarmSpots:GetChildren()do
    if v:IsA("BasePart")and not(o.IgnoreFarmPlots and o.IgnoreFarmPlots[v])and FarmSizes.tooClose(cf,footprint,v.CFrame,v.Size,1)then return false,"Leave a clear gap between Farm plots.",cf end
   end end
   local Surface=require(game.ReplicatedStorage.RTS.RTSBuildSurface)
   if Surface.invalidate then Surface.invalidate(m)end
   local supportCF,support=Surface.resolve(m,cf,footprint)
   if not supportCF then return false,"This marker needs a clear, level, supported footprint.",cf end
   if require(game.ReplicatedStorage.RTS.RTSTerrainRules).noBuildAt(m,supportCF.Position,footprint)then return false,"Leave this natural route clear.",cf end
   local overlap=OverlapParams.new();overlap.FilterType=Enum.RaycastFilterType.Include;overlap.FilterDescendantsInstances={m};overlap.RespectCanCollide=true
   for _,part in workspace:GetPartBoundsInBox(supportCF*CFrame.new(0,3,0),Vector3.new(footprint.X,5.8,footprint.Z),overlap)do
    local replaced=false;local ancestor=part
    while ancestor and ancestor~=m do
     if ancestor:GetAttribute("RTS_MapObjectType")=="Castle"and id=="Castle"and ancestor:GetAttribute("RTS_PlayerSlot")==(o.Slot or 1)then replaced=true;break end
     ancestor=ancestor.Parent
    end
    if not replaced and part~=support and not Surface.belowSupport(part,supportCF,support)then return false,"Clear the scenery or building from this footprint first.",cf end
   end
  end
 end
 local dims=E.measure(id,o.Biome or E.biome(m),o);local bc=cf*CFrame.new(dims.Centre)
 local half=dims.Size*.5
 for _,x in {-1,1}do for _,z in {-1,1}do if not E.inside(m,(bc*CFrame.new(x*half.X,0,z*half.Z)).Position,1)then return false,"The whole object must fit inside the map.",cf end end end
 if def.Category~="Gameplay"then
  local protected={};for _,v in m.FarmSpots:GetChildren()do protected[#protected+1]=v end
  for _,v in m.Markers:GetChildren()do protected[#protected+1]=v end
  for _,v in m.Static:GetChildren()do if v:GetAttribute("RTS_MapObjectType")=="Castle"then protected[#protected+1]=v end end
  for _,v in protected do
   local kind=v:GetAttribute("RTS_MapObjectType")
   if v:IsA("BasePart")and(kind=="FarmPlot"or kind=="PlayerSpawn")then
    local q=bc:PointToObjectSpace(v.Position)
    if math.abs(q.X)<half.X+8 and math.abs(q.Z)<half.Z+8 then return false,"Leave clear space around Farm plots and player spawns.",cf end
   elseif v:IsA("Model")and kind=="Castle"then
    local q=bc:PointToObjectSpace(v:GetPivot().Position)
    if math.abs(q.X)<half.X+20 and math.abs(q.Z)<half.Z+20 then return false,"Leave clear space around the starting Castle.",cf end
   end
  end
 end
 return true,def.Description,cf
end
local function cell(m,tool,point,o)
 local tiles=folder(m,"TerrainTiles");local g=m.Ground;local base=g.Position.Y+g.Size.Y/2
 local width=math.clamp(tonumber(o.Brush)or 24,8,64);local cells=math.max(1,math.floor(width/8));local cx=math.floor(point.X/8+.5);local cz=math.floor(point.Z/8+.5)
 local b=Catalog.Biomes[o.Biome or E.biome(m)]or Catalog.Biomes.Greenlands;local last
 for x=cx-math.floor(cells/2),cx+math.ceil(cells/2)-1 do for z=cz-math.floor(cells/2),cz+math.ceil(cells/2)-1 do
  local at=Vector3.new(x*8,base,z*8);if not E.inside(m,at,4.1)then continue end
  local prefix=tool=="Road"and"Road_"or"Cell_";local name=prefix..x.."_"..z;local old=tiles:FindFirstChild(name)
  local existingHeight=old and old.Position.Y+old.Size.Y/2-base or math.max(0,E.surface(m,at)-base)
  if old then old.Parent=nil end
  if tool~="Road"then local road=tiles:FindFirstChild("Road_"..x.."_"..z);if road then road.Parent=nil end end
  local h=tool=="Water"and .2 or tool=="Road"and .16 or tool=="Land"and math.max(.12,o.Height or 0)or math.max(.12,existingHeight)
  local y=tool=="Road"and E.surface(m,at)+h/2+.02 or base+h/2
  local p=Instance.new("Part");p.Name=name;p.Size=Vector3.new(8,h,8);p.CFrame=CFrame.new(at.X,y,at.Z);p.Anchored=true;p.CanTouch=false;p.CanCollide=tool~="Water";p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
  p:SetAttribute("RTS_MapBuilderObject",true);p:SetAttribute("RTS_EditorCell",true)
  local role=tool=="Water"and"Water"or tool=="Road"and"Road"or"Ground"
  p:SetAttribute("RTS_EditorTint",role);p.Color=b[role];p.Material=tool=="Water"and Enum.Material.Glass or tool=="Road"and Enum.Material.Cobblestone or b.Material
  if tool=="Beach"then p.Color=b.Sand;p.Material=Enum.Material.Sand;p:SetAttribute("RTS_EditorTint","Sand")
  elseif tool=="Snow"then p.Color=Color3.fromRGB(220,230,229);p.Material=Enum.Material.Snow;p:SetAttribute("RTS_EditorTint",nil)
  elseif tool=="Mud"then p.Color=Color3.fromRGB(101,94,70);p.Material=Enum.Material.Mud;p:SetAttribute("RTS_EditorTint",nil)end
  p:SetAttribute("RTS_MapObjectType",tool=="Water"and"Water"or tool=="Road"and"Road"or"Ground")
  if tool=="Water"then
   p.Transparency=.25;p:SetAttribute("RTS_BlocksGroundUnits",true)
   local nav=Instance.new("Part");nav.Name="WaterNavigation";nav.Size=Vector3.new(8,8,8);nav.CFrame=p.CFrame*CFrame.new(0,4,0);nav.Anchored=true;nav.CanCollide=false;nav.CanTouch=false;nav.CanQuery=false;nav.Transparency=1
   local mod=Instance.new("PathfindingModifier");mod.Label="Water";mod.Parent=nav;nav.Parent=p
  else p:SetAttribute("RTS_WalkSurface",true);p:SetAttribute("RTS_BuildableSurface",true)end
  p.Parent=tiles;last=p
 end end;dirty(m);return last
end
function E.place(m,id,point,options)
 if id=="CentralFarm"then id="FarmPlot"end
 edit();Legacy.assertWorkspace(m);assert(m==E.working(),"Open a working map first.");local o=table.clone(options or{});o.Biome=o.Biome or E.biome(m)
 local def=Catalog.Tools[id];assert(def,"Choose a tool.");local p=E.snap(point,o.Grid)
 if def.Paint and id~="Forest"then return cell(m,id,p,o)end
 if def.Category=="Gameplay"then
  local ok,why=E.canPlace(m,id,p,o);assert(ok,why)
  local result=Legacy.place(m,id,p,o);if id=="FarmPlot"then result:SetAttribute("RTS_HomePlayerSlot",o.Slot)end;return result
 end
 local allowed,why,cf=E.canPlace(m,id,p,o);assert(allowed,why)
 if id=="Forest"then
  local group=Instance.new("Model");group.Name="Forest brush";group:SetAttribute("RTS_MapBuilderObject",true);group:SetAttribute("RTS_MapObjectType","Forest");group:SetAttribute("RTS_EditorAsset57","Forest");group:SetAttribute("RTS_Biome",o.Biome)
  local rng=Random.new(o.Seed or math.random(1,1000000));local radius=math.clamp(o.Brush or 32,8,64)*.5;local density=math.clamp(o.Density or 5,2,10)
  for i=1,density do
   local a=i*2.39996;local r=radius*.8*math.sqrt(i/density);local at=p+Vector3.new(math.cos(a)*r,0,math.sin(a)*r)
   local t=table.clone(o);t.Variant=rng:NextInteger(1,3);t.Scale=math.clamp((o.Scale or 1)*rng:NextNumber(.8,1.12),.65,1.75)
   local ok,_,pose=E.canPlace(m,"Tree",at,t);if ok then local tree=Assets.make("Tree",o.Biome,t);tree:PivotTo(pose*CFrame.Angles(0,rng:NextNumber(0,math.pi*2),0));tree.Parent=group end
  end
  if #group:GetChildren()==0 then group:Destroy();error("No clear room for trees here.")end
  group.Parent=m.Static;dirty(m);return group
 end
 local model=Assets.make(id,o.Biome,o);model:PivotTo(cf);model.Parent=m.Static;dirty(m);return model
end
function E.addMissingStarts(m)
 edit();Legacy.assertWorkspace(m);local existing={};for _,v in m:GetDescendants()do local slot=v:GetAttribute("RTS_PlayerSlot");if slot then local r=existing[slot]or{};existing[slot]=r;r[v:GetAttribute("RTS_MapObjectType")or""]=true end end
 local mode=m:GetAttribute("RTS_GameMode");local n=counts[mode];local per=n/2;local g=m.Ground
 for slot=1,n do local side=slot<=per and -1 or 1;local index=(slot-1)%per;local x=side*(g.Size.X/2-52);local z=(index-(per-1)/2)*math.min(92,(g.Size.Z-72)/per)
  local r=existing[slot]or{}
  if not r.Castle then Legacy.place(m,"Castle",Vector3.new(g.Position.X+x,0,g.Position.Z+z),{Slot=slot,Rotation=side==-1 and 270 or 90})end
  if not r.PlayerSpawn then Legacy.place(m,"Spawn",Vector3.new(g.Position.X+x-side*24,0,g.Position.Z+z),{Slot=slot})end
 end;dirty(m)
end
function E.addHomeFarms(m,count)
 edit();Legacy.assertWorkspace(m);count=math.clamp(math.floor(tonumber(count)or 5),4,6);local mode=m:GetAttribute("RTS_GameMode");local n=counts[mode]
 local added=0;local offsets={{-20,-30},{12,-36},{-20,30},{12,36},{34,-21},{34,21},{-32,-47},{-32,47},{50,-40},{50,40}}
 for slot=1,n do
  local castle;for _,v in m:GetDescendants()do if v:IsA("Model")and v:GetAttribute("RTS_MapObjectType")=="Castle"and v:GetAttribute("RTS_PlayerSlot")==slot then castle=v;break end end
  if castle then
   local total=0;for _,f in m.FarmSpots:GetChildren()do if f:GetAttribute("RTS_HomePlayerSlot")==slot then total+=1 end end
   local side=slot<=n/2 and 1 or -1;local cp=castle:GetPivot().Position
   for _,off in offsets do if total>=count then break end
    local at=cp+Vector3.new(off[1]*side,0,off[2]);if E.inside(m,at,10)then
     local clear=true;for _,f in m.FarmSpots:GetChildren()do if(f.Position-at).Magnitude<17 then clear=false;break end end
     for _,v in m:GetDescendants()do if v:IsA("Model")and v:GetAttribute("RTS_MapObjectType")=="Castle"then local d=v:GetPivot().Position-at;if math.abs(d.X)<24 and math.abs(d.Z)<24 then clear=false end end end
     if clear then local ok=pcall(function()local f=E.place(m,"FarmPlot",at,{Slot=slot});f:SetAttribute("RTS_HomePlayerSlot",slot)end);if ok then total+=1;added+=1 end end
    end
   end
  end
 end;dirty(m);return added
end
function E.addCentralFarm(m)
 for _,f in m.FarmSpots:GetChildren()do if(f.Position-Vector3.new(m.Ground.Position.X,f.Position.Y,m.Ground.Position.Z)).Magnitude<16 then return f end end
 return E.place(m,"FarmPlot",Vector3.new(m.Ground.Position.X,0,m.Ground.Position.Z),{})
end
function E.stats(m)
 local r={Castles=0,Spawns=0,Farms=0,Central=0,Objects=0,Parts=0,Mode=m:GetAttribute("RTS_GameMode"),Biome=E.biome(m),Width=m.Ground.Size.X,Depth=m.Ground.Size.Z}
 for _,v in m:GetDescendants()do local kind=v:GetAttribute("RTS_MapObjectType");if v:IsA("BasePart")then r.Parts+=1 end
  if kind=="Castle"and v:IsA("Model")then r.Castles+=1 elseif kind=="PlayerSpawn"then r.Spawns+=1 elseif kind=="FarmPlot"then r.Farms+=1;if v:GetAttribute("RTS_CentralContested")==true then r.Central+=1 end end
 end;r.Objects=#m.Static:GetChildren();return r
end
function E.validate(m)
 local audit=Legacy.validate(m);local errors=audit.Errors
 if E.stats(m).Parts>16000 then audit.Warnings[#audit.Warnings+1]="Large map: over16,000parts. Review loading and battle performance."end
 local water=false;local fishing=false
 for _,v in m:GetDescendants()do if v:GetAttribute("RTS_MapObjectType")=="Water"then water=true elseif v:GetAttribute("RTS_FishingSpot")==true then fishing=true end end
 if fishing and not water then errors[#errors+1]="Fishing spots need a usable water area."end
 audit.Ready=#errors==0;return audit
end
function E.save(m,name,ready)
 edit();Legacy.assertWorkspace(m)
 return Legacy.save(m,name,ready)
end
E.load=Legacy.load;E.list=Legacy.list
function E.drafts()
 local r={};for _,m in folder(SS,"RTSMapDrafts"):GetChildren()do if m:IsA("Model")and m:FindFirstChild("Ground")then r[#r+1]={Name=m.Name,Mode=m:GetAttribute("RTS_GameMode")or"1v1"}end end
 table.sort(r,function(a,b)return a.Name>b.Name end);return r
end
function E.loadDraft(name)
 edit();local source=folder(SS,"RTSMapDrafts"):FindFirstChild(name);assert(source,"Choose a recovery draft.")
 local copy=Recovery.copyDraft(source)
 local current=E.working();if current then E.preserve(current,"before_recovery");current.Parent=nil end
 local m=require(script.Parent.RTSMapWorkspace62).prepare(copy);Recovery.identify(m);m:SetAttribute("RTS_LaunchReady",false);m.Parent=workspace;return m
end
return E
