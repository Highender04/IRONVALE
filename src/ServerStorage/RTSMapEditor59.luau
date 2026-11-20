-- Edit-mode workshop refinement. Runtime map format and established save/asset core are retained.
local Base=require(script.Parent.RTSMapEditor57)
local SourceCatalog=Base.Catalog
local E=setmetatable({Version="10.2.63"},{__index=Base})
local Brush=require(script.Parent.RTSWorkshopBrush74)
local SS=game:GetService("ServerStorage");local Run=game:GetService("RunService");local V=Vector3.new
local function edit(m)assert(not Run:IsRunning(),"Stop Play before editing maps.");if m then Base.assertWorkspace(m)end end
local function folder(parent,name)local f=parent:FindFirstChild(name)or Instance.new("Folder");f.Name=name;f.Parent=parent;return f end
local function flat(a,b)return Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude end
local function top(p)return p.Position.Y+p.Size.Y/2 end
local function position(o)return o:IsA("Model")and o:GetPivot().Position or o.Position end
local function pose(o)return o:IsA("Model")and o:GetPivot()or o.CFrame end
local function setPose(o,cf)if o:IsA("Model")then o:PivotTo(cf)else o.CFrame=cf end end
E.Catalog=table.clone(SourceCatalog);E.Catalog.Version=E.Version;E.Catalog.Tools=table.clone(SourceCatalog.Tools);E.Catalog.Order=table.clone(SourceCatalog.Order)
for _,item in {
 {"Raise","Raise ground","Lift ground gradually. Strength controls studs per stroke.","Land",true},
 {"Lower","Lower ground","Lower ground without creating water. Strength controls the step.","Land",true},
 {"Smooth","Smooth heights","Blend adjacent ground heights. Add ramps for steep transitions.","Land",true},
 {"ConnectBridge","Bridge · click two banks","Click a dry bank, then the opposite bank. Sets length and angle for you.","Bridge",false},
 {"ConnectRamp","Ramp · click two heights","Click the low ground, then high ground. Needs a gradual slope.","Ramp",false},
}do
 E.Catalog.Tools[item[1]]={Id=item[1],Name=item[2],Category="Terrain",Description=item[3],Width=24,Depth=24,Height=0,Paint=item[5],Preview=item[4]}
 table.insert(E.Catalog.Order,item[1])
end
E.Catalog.Tools.Landing=table.clone(SourceCatalog.Tools.Landing)
E.Catalog.Tools.Landing.Description="Optional AI route hint on a usable bank. Human ferries can use any safe shore."
local terrainOrder={"Land","Raise","Lower","Smooth","Water","Road","ConnectBridge","ConnectRamp","Mountain","Plateau","Ridge","Ramp","Cave","Bridge","Beach","Snow","Mud"}
local rest={};local present={};for _,id in terrainOrder do present[id]=true end
for _,id in E.Catalog.Order do if E.Catalog.Tools[id].Category~="Terrain"then rest[#rest+1]=id elseif not present[id]then terrainOrder[#terrainOrder+1]=id;present[id]=true end end
E.Catalog.Order=terrainOrder;for _,id in rest do table.insert(E.Catalog.Order,id)end
-- Home labels are editor-only hints. Runtime construction is neutral for every player.
E.Catalog.Tools.FarmPlot=table.clone(SourceCatalog.Tools.FarmPlot)
E.Catalog.Tools.FarmPlot.Name="Farm plot"
E.Catalog.Tools.FarmPlot.Description="Neutral plot: any player may build here. Place 4–6 near each starting area."
E.Catalog.Tools.CentralFarm=table.clone(SourceCatalog.Tools.CentralFarm)
E.Catalog.Tools.CentralFarm.Description="Neutral central plot for any player to claim."
local painting={Land=true,Water=true,Road=true,Beach=true,Snow=true,Mud=true,Raise=true,Lower=true,Smooth=true}
for id in E.Catalog.SurfaceStyles do painting[id]=true end
function E.preview(id,biome,o)
 return Base.preview((E.Catalog.Tools[id]or{}).Preview or id,biome,o)
end
function E.touch(m)
 m:SetAttribute("RTS_LaunchReady",false);m:SetAttribute("RTS_MapFormatVersion",E.Version.."-authored")
 m:SetAttribute("RTS_EditorRevision59",(m:GetAttribute("RTS_EditorRevision59")or 0)+1)
 m:SetAttribute("RTS_EditedAt59",DateTime.now().UnixTimestampMillis)
 if Base.invalidate then Base.invalidate(m)end
 local support=require(game.ReplicatedStorage.RTS.RTSBuildSurface);if support.invalidate then support.invalidate(m)end
 local water=false;for _,p in m:GetDescendants()do if p:IsA("BasePart")and p:GetAttribute("RTS_MapObjectType")=="Water"then water=true;break end end
 m:SetAttribute("RTS_NavalEnabled",water and m:GetAttribute("RTS_NavalMode59")~="Off")
end
function E.protected(m)
 local out={}
 for _,o in m:GetDescendants()do
  local kind=o:GetAttribute("RTS_MapObjectType");local size
  if kind=="Castle"and o:IsA("Model")then size=V(34,1,32)
  elseif kind=="PlayerSpawn"and o:IsA("BasePart")then size=V(8,1,8)
  elseif kind=="FarmPlot"and o:IsA("BasePart")then size=V(o.Size.X+1,1,o.Size.Z+1)
  elseif o:GetAttribute("RTS_EditorLocked59")==true then
   size=o:IsA("Model")and select(2,o:GetBoundingBox())or o:IsA("BasePart")and o.Size
  end
  if size then out[#out+1]={Object=o,Pose=pose(o),Size=size}end
 end
 return out
end
local function protectedCell(at,areas,padding)
 for _,r in areas do local p=r.Pose:PointToObjectSpace(at)
  if math.abs(p.X)<r.Size.X/2+padding and math.abs(p.Z)<r.Size.Z/2+padding then return true,r.Object end
 end
 return false
end
local function cells(m,point,o)
 local width=math.clamp(tonumber(o.Brush)or 24,4,64);local step=width<8 and 4 or 8;local count=math.max(1,math.floor(width/step))
 local localPoint=m.Ground.CFrame:PointToObjectSpace(point);local cx,cz=math.floor(localPoint.X/step+.5),math.floor(localPoint.Z/step+.5);local out={}
 for x=cx-math.floor(count/2),cx+math.ceil(count/2)-1 do for z=cz-math.floor(count/2),cz+math.ceil(count/2)-1 do
  local p=V(m.Ground.Position.X+x*step,top(m.Ground),m.Ground.Position.Z+z*step)
  if E.inside(m,p,step/2+.01)and(o.Shape~="Circle"or flat(p,point)<=width/2)then out[#out+1]={X=x*step/8,Z=z*step/8,Position=p,Size=step}end
 end end
 return out
end
local function heightAt(m,x,z)
 local tiles=m:FindFirstChild("TerrainTiles");local cell=Brush.at(tiles,V(m.Ground.Position.X+x*8,0,m.Ground.Position.Z+z*8),"Ground")
 if cell and cell:GetAttribute("RTS_MapObjectType")~="Water"then return math.max(.12,top(cell)-top(m.Ground))end
 local y=Base.surface(m,V(m.Ground.Position.X+x*8,0,m.Ground.Position.Z+z*8))
 local road=Brush.at(tiles,V(m.Ground.Position.X+x*8,0,m.Ground.Position.Z+z*8),"Road")
 if road and math.abs(y-top(road))<.01 then y-=.18 end
 return math.max(.12,y-top(m.Ground))
end
function E.paint(m,id,point,o)
 edit(m);o=o or{};assert(painting[id],"Choose a terrain brush.")
 local areas=E.protected(m);local work={};local skipped=0
 for _,c in cells(m,point,o)do
  if protectedCell(c.Position,areas,c.Size/2+1.7)then skipped+=1;continue end
  if o.Visited and o.Visited[c.X..":"..c.Z]then continue end
  local existing=heightAt(m,c.X,c.Z);local h=existing;local style=E.Catalog.SurfaceStyles[id];local liquid=id=="Water"or(style and style.Liquid)
  if id=="Land"then h=math.max(.12,tonumber(o.Height)or 0)
  elseif id=="Raise"then h=math.min(64,existing+math.clamp(o.Strength or 2,1,8))
  elseif id=="Lower"then h=math.max(.12,existing-math.clamp(o.Strength or 2,1,8))
  elseif id=="Smooth"then
   local total=existing*2;for _,d in {{1,0},{-1,0},{0,1},{0,-1}}do total+=heightAt(m,c.X+d[1]*c.Size/8,c.Z+d[2]*c.Size/8)end
   h=math.clamp(math.round(total/6*4)/4,.12,64)
  elseif liquid then h=.2 end
  c.Height=h;work[#work+1]=c
 end
 if #work==0 and o.Visited and next(o.Visited)then return nil,{Painted=0,Protected=0}end
 assert(#work>0,skipped>0 and"Starts, Farm plots and locked objects are protected. Move them first to reshape this ground."or"Keep the brush inside the map.")
 local tiles=folder(m,"TerrainTiles");local b=E.Catalog.Biomes[o.Biome or E.biome(m)]or E.Catalog.Biomes.Greenlands
 local last
 for _,c in work do
  local road=id=="Road";local name=(road and"Road_"or"Cell_")..c.X.."_"..c.Z
  Brush.trim(tiles,c.Position,c.Size,road and"Road"or nil)
  local p=Instance.new("Part");p.Name=name;p.Size=V(c.Size,road and .16 or c.Height,c.Size)
  local base=top(m.Ground);local y=road and base+c.Height+.10 or base+c.Height/2
  p.CFrame=CFrame.new(c.Position.X,y,c.Position.Z);p.Anchored=true;p.CanTouch=false;p.CanCollide=not(id=="Water"or(E.Catalog.SurfaceStyles[id]and E.Catalog.SurfaceStyles[id].Liquid))
  p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
  local style=E.Catalog.SurfaceStyles[id];local liquid=id=="Water"or(style and style.Liquid)
  local role=liquid and"Water"or road and"Road"or"Ground"
  p.Color=b[role];p.Material=liquid and Enum.Material.Glass or road and Enum.Material.Cobblestone or b.Material
  p:SetAttribute("RTS_MapBuilderObject",true);p:SetAttribute("RTS_EditorCell",true);p:SetAttribute("RTS_EditorTint",role)
  p:SetAttribute("RTS_MapObjectType",liquid and"Water"or road and"Road"or"Ground")
  if style then p.Color=style.Color;p.Material=style.Material;p:SetAttribute("RTS_EditorTint",nil);p:SetAttribute("RTS_SurfaceStyle63",id)end
  if liquid then p:SetAttribute("RTS_WaterClass73",style and style.Ocean and"Ocean"or style and style.Lava and"Lava"or"River");p:SetAttribute("RTS_LiquidType63",style and style.Lava and"Lava"or id);p:SetAttribute("RTS_Lava63",style and style.Lava or nil)end
  if id=="Beach"then p.Color=b.Sand;p.Material=Enum.Material.Sand;p:SetAttribute("RTS_EditorTint","Sand")
  elseif id=="Snow"then p.Color=Color3.fromRGB(220,230,229);p.Material=Enum.Material.Snow;p:SetAttribute("RTS_EditorTint",nil)
  elseif id=="Mud"then p.Color=Color3.fromRGB(101,94,70);p.Material=Enum.Material.Mud;p:SetAttribute("RTS_EditorTint",nil)end
  if liquid then
   p.Transparency=style and style.Lava and 0 or .22;
   if style and style.Lava then
    p:SetAttribute("RTS_LavaDamagePerSecond",30)
    local crust=Instance.new("Part");crust.Name="CoolingCrust";crust.Size=V(c.Size-.5,.025,c.Size-.5);crust.CFrame=p.CFrame*CFrame.new(0,p.Size.Y/2+.02,0);crust.Anchored=true;crust.CanCollide=false;crust.CanTouch=false;crust.CanQuery=false;crust.Material=Enum.Material.CrackedLava;crust.Transparency=.52;crust.Color=Color3.fromRGB(73,43,33);crust.Parent=p
   end
   p:SetAttribute("RTS_BlocksGroundUnits",true)
   local nav=Instance.new("Part");nav.Name="WaterNavigation";nav.Size=V(c.Size,8,c.Size);nav.CFrame=p.CFrame*CFrame.new(0,4,0);nav.Anchored=true;nav.CanCollide=false;nav.CanTouch=false;nav.CanQuery=false;nav.Transparency=1
   local mod=Instance.new("PathfindingModifier");mod.Label="Water";mod.Parent=nav;nav.Parent=p
  else p:SetAttribute("RTS_WalkSurface",true);p:SetAttribute("RTS_BuildableSurface",true)end
  p.Parent=tiles;last=p;if o.Visited then o.Visited[c.X..":"..c.Z]=true end
 end
 E.touch(m);return last,{Painted=#work,Protected=skipped}
end
function E.canPlace(m,id,point,o)
 o=o or{}
 if painting[id]then
  local possible=0;local areas=E.protected(m)
  for _,c in cells(m,point,o)do if not protectedCell(c.Position,areas,c.Size/2+1.7)then possible+=1 end end
  local p=E.snap(point,o.Grid);local cf=CFrame.new(p.X,Base.surface(m,p),p.Z)
  return possible>0,possible>0 and E.Catalog.Tools[id].Description or"Brush is outside the map or over protected starts, fields or locked objects.",cf
 end
 return Base.canPlace(m,id,point,o)
end
function E.place(m,id,point,o)
 edit(m);assert(m==E.working(),"Open a working map first.")
 if painting[id]then return E.paint(m,id,point,o)end
 local result=Base.place(m,id,point,o);E.touch(m);return result
end
function E.strokePoints(a,b,spacing)
 spacing=math.max(4,spacing or 8);local distance=flat(a,b);local n=math.max(1,math.ceil(distance/spacing));local points={}
 assert(n<=256,"Stroke too long; draw a shorter section.")
 for i=1,n do points[#points+1]=a:Lerp(b,i/n)end;return points
end
function E.root(m,target)
 local root;local at=target
 while at and at~=m do
  if at:GetAttribute("RTS_MapBuilderObject")==true and at~=m.Ground and at:GetAttribute("RTS_MapObjectType")~="Border"then root=at end
  at=at.Parent
 end
 return at==m and root or nil
end
function E.selection(m,objects)
 local out,seen={},{}
 for _,o in objects do local root=E.root(m,o);if root and not seen[root]then seen[root]=true;out[#out+1]=root end end
 return out
end
function E.erase(m,target)
 edit(m);local root=E.root(m,target)
 if not root then return false end
 assert(root:GetAttribute("RTS_EditorLocked59")~=true,"This object is locked. Unlock it in Edit before erasing.")
 root.Parent=nil ;E.touch(m);return true
end
local function bounds(o)
 if o:IsA("Model")then return o:GetBoundingBox()end
 return o.CFrame,o.Size
end
function E.checkBounds(m,o,cf,factor,ignore)
 local current=pose(o);local box,size=bounds(o);local relative=current:ToObjectSpace(box)
 factor=factor or 1;local centre=cf*CFrame.new(relative.Position*factor)*relative.Rotation
 size*=factor
 for _,x in {-1,1}do for _,z in {-1,1}do
  if not E.inside(m,(centre*CFrame.new(x*size.X/2,0,z*size.Z/2)).Position,.1)then return false,"The complete object must stay inside the map."end
 end end
 for _,r in E.protected(m)do
  if r.Object~=o and not(ignore and ignore[r.Object])then
   local q=centre:PointToObjectSpace(r.Pose.Position)
   if math.abs(q.X)<size.X/2+r.Size.X/2 and math.abs(q.Z)<size.Z/2+r.Size.Z/2 then return false,"Leave room around starts, Farm plots and locked objects."end
  end
 end
 return true
end
function E.transform(m,objects,action,value)
 edit(m);local roots=E.selection(m,objects);assert(#roots>0,"Select stamped objects in the viewport or Explorer first.")
 local plans={};local ignored={};for _,o in roots do ignored[o]=true end
 for _,o in roots do
  assert(o:GetAttribute("RTS_EditorLocked59")~=true,"Unlock selected objects first.")
  local cf=pose(o);local factor=1
  if action=="Move"then cf+=value
  elseif action=="Rotate"then cf=cf*CFrame.Angles(0,math.rad(value),0)
  elseif action=="Scale"then
   assert(o:IsA("Model")and o:GetAttribute("RTS_EditorAsset57")and o:GetAttribute("RTS_MapObjectType")~="Castle","Only scenery and terrain models can be scaled.")
   local target=math.clamp(o:GetScale()*value,.65,2);factor=target/o:GetScale()
  elseif action=="Ground"then
   local parts={m.Ground}
   for _,p in m:GetDescendants()do if p:IsA("BasePart")and not p:IsDescendantOf(o)and(p:GetAttribute("RTS_WalkSurface")or p:GetAttribute("RTS_BuildableSurface")or p:GetAttribute("RTS_BridgeWalkable"))then parts[#parts+1]=p end end
   local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Include;ray.FilterDescendantsInstances=parts
   local hit=workspace:Raycast(V(cf.X,180,cf.Z),V(0,-320,0),ray);assert(hit,"No standing ground below the object.")
   assert(o:GetAttribute("RTS_MapObjectType")~="Bridge","Bridge height is intentional. Adjust its endpoints instead.")
   local bottom=o:IsA("Model")and require(script.Parent.RTSMapPlacement63).bottom(o)or(o.Position.Y-o.Size.Y/2)
   cf+=V(0,hit.Position.Y-bottom,0)
  else error("Unknown edit action.")end
  local ok,why=E.checkBounds(m,o,cf,factor,ignored);assert(ok,why);plans[#plans+1]={Object=o,Pose=cf,Scale=factor}
 end
 for _,p in plans do
  local bottom=p.Object:IsA("Model")and require(script.Parent.RTSMapPlacement63).bottom(p.Object)
  if p.Scale~=1 then
   p.Object:ScaleTo(p.Object:GetScale()*p.Scale)
   if bottom and p.Object:GetAttribute("RTS_MapObjectType")~="Bridge"then
    p.Pose+=V(0,bottom-require(script.Parent.RTSMapPlacement63).bottom(p.Object),0)
   end
  end
  setPose(p.Object,p.Pose)
 end
 E.touch(m);return #plans
end
function E.duplicate(m,objects,offset)
 edit(m);local roots=E.selection(m,objects);assert(#roots>0,"Select scenery to duplicate.")
 local plans={};local ignored={};for _,o in roots do ignored[o]=true end
 for _,o in roots do
  local kind=o:GetAttribute("RTS_MapObjectType")
  assert(o:GetAttribute("RTS_EditorLocked59")~=true,"Unlock selected objects first.")
  assert(kind~="Castle"and kind~="PlayerSpawn"and kind~="FarmPlot"and not o:GetAttribute("RTS_FishingSpot")and not o:GetAttribute("RTS_Landing"),"Use Gameplay tools to add starts or resource markers; each needs a valid slot or footprint.")
  local cf=pose(o)+(offset or V(16,0,16));local ok,why=E.checkBounds(m,o,cf,1,ignored);assert(ok,why)
  plans[#plans+1]={Object=o,Pose=cf}
 end
 local copies={};for _,p in plans do local c=p.Object:Clone();c.Name=p.Object.Name.." copy";setPose(c,p.Pose);c.Parent=p.Object.Parent;copies[#copies+1]=c end
 E.touch(m);return copies
end
function E.lock(m,objects,locked)
 edit(m);local roots=E.selection(m,objects);assert(#roots>0,"Select objects first.")
 for _,o in roots do
  o:SetAttribute("RTS_EditorLocked59",locked or nil)
  if o:IsA("BasePart")then o.Locked=locked end
  for _,p in o:GetDescendants()do if p:IsA("BasePart")then p.Locked=locked end end
 end
 E.touch(m);return #roots
end
function E.assignFarm(m,objects,slot,central)
 edit(m);local count=0
 for _,o in E.selection(m,objects)do if o:GetAttribute("RTS_MapObjectType")=="FarmPlot"then
  assert(not o:GetAttribute("RTS_EditorLocked59"),"Unlock the Farm marker first.")
  if not central then assert(slot>=1 and slot<=(m:GetAttribute("RTS_GameMode")=="3v3"and 6 or m:GetAttribute("RTS_GameMode")=="2v2"and 4 or 2),"Choose a player used by this mode.")end
  o:SetAttribute("RTS_CentralContested",nil);o:SetAttribute("RTS_HomePlayerSlot",not central and slot or nil);count+=1
 end end
 assert(count>0,"Select Farm plot markers first.");E.touch(m);return count
end
local Recovery=require(script.Parent.RTSMapDraftRetention160)
function E.preserve(m,reason)
 edit(m)
 return Base.preserve(m,reason)
end
function E.snapshot(m,automatic)
 return E.preserve(m,automatic and "autosave" or "checkpoint")
end
function E.drafts()
 local out={}
 local working=E.working()
 local id=working and working:GetAttribute(Recovery.Identity)
 local owner=E.workspaceInfo().UserId
 for _,m in folder(SS,"RTSMapDrafts"):GetChildren()do if m:IsA("Model")and m:FindFirstChild("Ground")then
  local at=Recovery.time(m)
  local reason=m:GetAttribute("RTS_DraftReason59")
  local label=reason=="checkpoint" and "Checkpoint" or "Recovery"
  out[#out+1]={
   Current=id~=nil and m:GetAttribute(Recovery.Identity)==id,
   Own=owner~=nil and m:GetAttribute("RTS_EditorOwnerId62")==owner,Name=m.Name,At=at,Reason=reason,
   Label=(m:GetAttribute("RTS_MapName")or m.Name).." · "..label..(at>0 and(" · "..DateTime.fromUnixTimestampMillis(at):FormatLocalTime("MMM D, HH:mm","en-us"))or"")
  }
 end end
 table.sort(out,function(a,b)
  if a.Current~=b.Current then return a.Current end
  if a.Own~=b.Own then return a.Own end
  if a.At~=b.At then return a.At>b.At end
  return a.Name<b.Name
 end)
 return out
end
-- Count neutral starting plots by distance, including plots with no home label.
function E.addHomeFarms(m,count)
 edit(m);count=math.clamp(math.floor(tonumber(count)or 5),4,6)
 local n=m:GetAttribute("RTS_GameMode")=="3v3"and 6 or m:GetAttribute("RTS_GameMode")=="2v2"and 4 or 2
 local castles={}
 for _,o in m:GetDescendants()do if o:IsA("Model")and o:GetAttribute("RTS_MapObjectType")=="Castle"then local slot=o:GetAttribute("RTS_PlayerSlot");if slot and slot>=1 and slot<=n then castles[slot]=o end end end
 local totals={};for slot=1,n do totals[slot]=0 end
 for _,f in m.FarmSpots:GetChildren()do if f:IsA("BasePart")and not f:GetAttribute("RTS_CentralContested")then
  local nearest,distance
  for slot=1,n do if castles[slot]then local d=(f.Position-castles[slot]:GetPivot().Position).Magnitude;if d<=110 and(not distance or d<distance)then nearest=slot;distance=d end end end
  if nearest then totals[nearest]+=1 end
 end end
 local added=0
 for slot=1,n do if castles[slot]then
  local side=slot<=n/2 and 1 or-1;local cp=castles[slot]:GetPivot().Position
  for _,off in {{-20,-30},{12,-36},{-20,30},{12,36},{34,-21},{34,21},{-32,-47},{-32,47},{50,-40},{50,40}}do
   if totals[slot]>=count then break end
   local at=cp+Vector3.new(off[1]*side,0,off[2])
   local ok=pcall(function()
    local allowed,why=E.canPlace(m,"FarmPlot",at,{Slot=slot});assert(allowed,why)
    local farm=E.place(m,"FarmPlot",at,{Slot=slot});farm:SetAttribute("RTS_HomePlayerSlot",slot)
   end)
   if ok then totals[slot]+=1;added+=1 end
  end
 end end
 E.touch(m);return added
end

function E.validate(m)return require(script.Parent.RTSMapAudit59).check(m,Base.validate(m))end
function E.save(m,name,ready)
 edit(m);name=Base.assertSaveName(name)
 E.touch(m)
 return Base.save(m,name,ready)
end

local function dry(m,p)
 for _,w in m:GetDescendants()do if w:IsA("BasePart")and w:GetAttribute("RTS_MapObjectType")=="Water"then
  local q=w.CFrame:PointToObjectSpace(p)
  if math.abs(q.X)<=w.Size.X/2 and math.abs(q.Z)<=w.Size.Z/2 and p.Y<=top(w)+.1 then return false end
 end end
 return true
end
function E.connectionPlan(m,kind,a,b,o)
 o=o or{};local ay,by=Base.surface(m,a),Base.surface(m,b);a=V(a.X,ay,a.Z);b=V(b.X,by,b.Z)
 assert(dry(m,a)and dry(m,b),"Click two dry, supported endpoints.")
 local run=flat(a,b);assert(run>=12 and run<=240,"Choose endpoints between 12 and 240 studs apart.")
 local delta=V(b.X-a.X,0,b.Z-a.Z);local mid=(a+b)/2
 local plan={A=a,B=b,Length=run,Width=kind=="ConnectRamp"and math.clamp(o.Brush or 24,12,40)or 20,Base=top(m.Ground)}
 if kind=="ConnectBridge"then
  assert(math.abs(ay-by)<=2,"Bridge banks need similar heights. Use a ramp to connect different elevations.")
  local waterY=plan.Base
  for _,w in m:GetDescendants()do if w:IsA("BasePart")and w:GetAttribute("RTS_MapObjectType")=="Water"then
   local p=w.CFrame:PointToObjectSpace(mid)
   if math.abs(p.X)<=w.Size.X/2+run/2 and math.abs(p.Z)<=w.Size.Z/2+run/2 then waterY=math.max(waterY,top(w))end
  end end
  local clearance=math.clamp(o.BoatClearance or 5,0,8)
  plan.Top=math.max(ay,by)+1.25;if clearance>0 then plan.Top=math.max(plan.Top,waterY+clearance+1)end
  plan.LeftRise=plan.Top-ay;plan.RightRise=plan.Top-by
  plan.LeftRun=math.max(8,plan.LeftRise*2.8);plan.RightRun=math.max(8,plan.RightRise*2.8)
  plan.Pose=CFrame.new(mid.X,plan.Base,mid.Z)*CFrame.Angles(0,-math.atan2(delta.Z,delta.X),0)
  for _,pair in {{-1,plan.LeftRun},{1,plan.RightRun}}do
   local endPoint=(plan.Pose*CFrame.new(pair[1]*(run/2+pair[2]),0,0)).Position
   assert(E.inside(m,endPoint,12),"The bridge approaches would leave the map.")
   local floor=V(endPoint.X,Base.surface(m,endPoint),endPoint.Z)
   assert(dry(m,floor)and math.abs(floor.Y-(pair[1]==-1 and ay or by))<=2,"Leave dry, level room behind both banks for the bridge approaches.")
  end
  plan.Size=V(run+plan.LeftRun+plan.RightRun,1,20)
 else
  local low,high=a,b;if ay>by then low,high=b,a end
  local rise=high.Y-low.Y;assert(rise>=1,"Choose endpoints at different heights.")
  -- End at the near edge of the plateau, not inside its solid volume.
  local steps=math.max(1,math.ceil(run/2));local previous=0
  for i=1,steps do
   local t=i/steps;local q=low:Lerp(high,t)
   if Base.surface(m,q)>=high.Y-.12 then
    local left,right=previous,t
    for _=1,6 do local centre=(left+right)/2;local sample=low:Lerp(high,centre);if Base.surface(m,sample)>=high.Y-.12 then right=centre else left=centre end end
    high=low:Lerp(high,right);high=V(high.X,plan.Top or math.max(ay,by),high.Z);break
   end
   previous=t
  end
  run=flat(low,high);assert(run>=4 and rise/run<=.6,"That ramp is too steep. Click farther away from the high ground.")
  mid=(low+high)/2;plan.Length=run
  plan.Low=low;plan.High=high;plan.Rise=rise;plan.Top=high.Y
  plan.Pose=CFrame.lookAt(V(mid.X,low.Y+rise/2,mid.Z),V(mid.X,low.Y+rise/2,mid.Z)-(high-low)*V(1,0,1))
  plan.Size=V(plan.Width,rise,run)
 end
 return plan
end
function E.connect(m,kind,a,b,o)
 edit(m);assert(kind=="ConnectBridge"or kind=="ConnectRamp","Choose a bridge or ramp.")
 local plan=E.connectionPlan(m,kind,a,b,o);local model=Instance.new("Model")
 model.Name=kind=="ConnectBridge"and"Bank-to-bank bridge"or"Connected slope";model:SetAttribute("RTS_MapBuilderObject",true)
 model:SetAttribute("RTS_MapObjectType",kind=="ConnectBridge"and"Bridge"or"Ground");model:SetAttribute("RTS_EditorAsset57",kind=="ConnectBridge"and"Bridge"or"Ramp")
 local biome=E.Catalog.Biomes[(o or{}).Biome or E.biome(m)]or E.Catalog.Biomes.Greenlands
 local function part(class,name,size,cf,material,color,walkable)
  local p=Instance.new(class);p.Name=name;p.Size=size;p.CFrame=cf;p.Anchored=true;p.CanTouch=false;p.Material=material;p.Color=color;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
  if walkable then p:SetAttribute("RTS_WalkSurface",true);p:SetAttribute("RTS_BuildableSurface",true)end
  p:SetAttribute("RTS_MapBuilderObject",true);p.Parent=model;return p
 end
 if kind=="ConnectRamp"then
  local p=part("WedgePart","Connected ramp",plan.Size,plan.Pose,biome.Material,biome.Ground,true);p:SetAttribute("RTS_NoBuild",true);p:SetAttribute("RTS_EditorTint","Ground")
  model.WorldPivot=plan.Pose
 else
  local stone=(o or{}).Style=="Stone";local material=stone and Enum.Material.Cobblestone or Enum.Material.WoodPlanks;local color=stone and biome.Stone or biome.Wood
  local cf=plan.Pose
  local deck=part("Part","BridgeDeck",V(plan.Length,1,20),cf*CFrame.new(0,plan.Top-plan.Base-.5,0),material,color,true)
  deck:SetAttribute("RTS_BridgeWalkable",true);deck:SetAttribute("RTS_MapObjectType","Bridge")
  local modifier=Instance.new("PathfindingModifier");modifier.Label="Bridge";modifier.Parent=deck
  for _,data in {{-1,plan.LeftRun,plan.LeftRise,plan.A.Y},{1,plan.RightRun,plan.RightRise,plan.B.Y}}do
   local side,length,rise,bank=data[1],data[2],data[3],data[4]
   local ramp=part("WedgePart","Dry approach",V(20,rise,length),cf*CFrame.new(side*(plan.Length/2+length/2),bank-plan.Base+rise/2,0)*CFrame.Angles(0,side==1 and-math.pi/2 or math.pi/2,0),material,color,true)
   ramp:SetAttribute("RTS_NoBuild",true)
  end
  for _,side in {-1,1}do
   part("Part","Rail",V(plan.Length,1,.7),cf*CFrame.new(0,plan.Top-plan.Base+2,side*9.8),material,color,false)
   for x=-plan.Length/2+2,plan.Length/2-2,10 do part("Part","Post",V(.9,3.3,.9),cf*CFrame.new(x,plan.Top-plan.Base+1.2,side*9.8),material,color,false)end
  end
  model.WorldPivot=cf;model:SetAttribute("RTS_EditorBoatClearance59",plan.Top-1-plan.Base)
 end
 local ok,why=E.checkBounds(m,model,model:GetPivot());if not ok then model:Destroy();error(why)end
 model.Parent=m.Static;E.touch(m);return model
end

-- Detect native Studio gizmo edits too, without thousands of per-Part listeners.
function E.fingerprint(m)
 if not m then return ""end
 local lines={}
 local objects=m:GetDescendants();objects[#objects+1]=m
 for _,o in objects do
  local values={o.ClassName,o:GetFullName()}
  if o:IsA("BasePart")then values[#values+1]=tostring(o.CFrame);values[#values+1]=tostring(o.Size);values[#values+1]=tostring(o.Color);values[#values+1]=tostring(o.Material);values[#values+1]=tostring(o.CanCollide);values[#values+1]=tostring(o.MaterialVariant);values[#values+1]=tostring(o.Transparency);values[#values+1]=tostring(o.Reflectance)
  elseif o:IsA("Texture")then for _,v in {o.Texture,o.Face,o.StudsPerTileU,o.StudsPerTileV,o.OffsetStudsU,o.OffsetStudsV,o.Color3,o.Transparency}do values[#values+1]=tostring(v)end end
  local attrs=o:GetAttributes();local keys={};for k in attrs do keys[#keys+1]=k end;table.sort(keys)
  for _,k in keys do values[#values+1]=k.."="..tostring(attrs[k])end
  lines[#lines+1]=game:GetService("EncodingService"):ComputeStringHash(table.concat(values,"|"),Enum.HashAlgorithm.Blake3)
 end
 table.sort(lines);local E95=game:GetService("EncodingService");return "95:"..buffer.tostring(E95:Base64Encode(buffer.fromstring(E95:ComputeStringHash(table.concat(lines,"\n"),Enum.HashAlgorithm.Blake3))))
end
return E
