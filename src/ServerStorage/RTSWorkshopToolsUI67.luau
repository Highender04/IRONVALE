-- Optional workshop tools, in compact folded sections. Uses the host UI's history and lifecycle.
local T={};T.__index=T
function T.new(c)
 local self=setmetatable({C=c,Points={},SurfaceMode="Off",Pattern={Kind="Line",Count=4,Spacing=28,DepthSpacing=28,Columns=3,Radius=42,Angle=0,FaceOut=false},Path={PathStyle="Road",PathWidth=16,Curved=true,Closed=false,PathName="Curved path"}},T)
 local E=c.E;local V=Vector3.new;local Selection=game.Selection;local views=0
 local Overlay=require(script.Parent.RTSWorkshopOverlay67);self.Plan=Overlay.new();self.Surfaces=Overlay.new();self.Dead=false
 local function fold(page,id,label)
  local body;local b=c.Ordered(c.Button(page,id,label.."  +",function()body.Visible=not body.Visible end,34))
  body=c.Ordered(c.Make("Frame",page,{Name=id.."Body",Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,Visible=false}));c.List(body)
  c.Bind(body:GetPropertyChangedSignal("Visible"),function()b.Text=label..(body.Visible and"  −"or"  +")end)
  return body,b
 end
 local function pair(parent,a,b)
  local f=c.Ordered(c.Make("Frame",parent,{Size=UDim2.new(1,0,0,34),BackgroundTransparency=1}))
  local x=c.Button(f,a[1],a[2],a[3],34);x.Size=UDim2.new(.5,-4,1,0)
  local y=c.Button(f,b[1],b[2],b[3],34);y.Size=UDim2.new(.5,-4,1,0);y.Position=UDim2.new(.5,0,0,0)
 end
 local function number(parent,owner,key,label,min,max)
  local box=c.Entry(parent,label,tostring(owner[key]));c.Bind(box.FocusLost,function()
   local n=tonumber(box.Text);if n and n==n then owner[key]=math.clamp(n,min,max)end;box.Text=tostring(owner[key]);self.Plan:clear()
  end);return box
 end
 -- Shared creations are stored in the place and do not depend on local files.
 do
  local page,top=fold(c.Pages.Objects,"CreationsLibrary67","Reusable creations & scene kits");top.LayoutOrder=-4;page.LayoutOrder=-3
  c.Caption(page,"Select scenery, name it and save a reusable creation. Your friends can use it too. Save the Studio project to keep the shared library. Use the Creations category above for illustrated cards.",88)
  local title=c.Entry(page,"Creation name","My scenery");local description=c.Entry(page,"Description · optional","Reusable scenery cluster")
  local chosen;local showArchived=false;local query=c.Entry(page,"Search saved creations","");local pageIndex=1;local entries={};local pageCount=1
  local list=c.Ordered(c.Make("Frame",page,{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1}));c.List(list,5)
  local info=c.Caption(page,"Choose a creation to place, replace or archive.",42)
  local function refresh()
   if self.Dead then return end
   for _,x in list:GetChildren()do if x:IsA("GuiObject")then x:Destroy()end end
   entries={}
   for _,entry in E.creations(true)do
    if entry.Archived==showArchived and(entry.Name.." "..(entry.Description or"")):lower():find(query.Text:lower(),1,true)then entries[#entries+1]=entry end
   end
   -- Built-in entries have no Archived field.
   if not showArchived then
    for _,entry in E.creations(false)do if entry.Builtin and(entry.Name.." "..entry.Description):lower():find(query.Text:lower(),1,true)then entries[#entries+1]=entry end end
   end
   pageCount=math.max(1,math.ceil(#entries/6));pageIndex=math.clamp(pageIndex,1,pageCount)
   for i=(pageIndex-1)*6+1,math.min(pageIndex*6,#entries)do local entry=entries[i]
    local button=c.Button(list,"Creation"..i,(chosen==entry.Id and"✓ "or"")..entry.Name.."\n"..(entry.Builtin and"Scene kit"or(entry.Author or"Builder").." · "..entry.Parts.." parts"),function()
     chosen=entry.Id;title.Text=entry.Name;description.Text=entry.Description or"";info.Text=entry.Description or"Saved scenery";refresh()
    end,48);button.TextSize=12
   end
   if #entries==0 then c.Caption(list,showArchived and"No archived creations."or"No matching creations. Select scenery to save your first one.",44)end
  end
  self.RefreshCreations=refresh
  c.Bind(page:GetPropertyChangedSignal("Visible"),refresh);c.Bind(query:GetPropertyChangedSignal("Text"),function()pageIndex=1;refresh()end)
  pair(page,{"PreviousCreations67","← Previous",function()pageIndex=math.max(1,pageIndex-1);refresh()end},{"NextCreations67","Next →",function()pageIndex=math.min(pageCount,pageIndex+1);refresh()end})
  c.Ordered(c.Button(page,"PlaceCreation67","Place selected creation",function()
   if not chosen or showArchived then c.Say("Choose an available creation first.",true);return end
   c.ActivateCreation(chosen)
  end,36))
  c.Ordered(c.Button(page,"SaveCreation67","Save selection as a new creation",function()
   local roots=Selection:Get();local name,desc=title.Text,description.Text
   c.Run("Save creation",function()chosen=E.saveCreation(c.Working(),roots,name,desc);E.refreshCreations();c.CreationsChanged();refresh();return "Creation saved in the shared library. Save the Studio project privately."end)
  end,38,true))
  pair(page,{"ReplaceCreation67","Replace my creation",function()
   local roots=Selection:Get();local id,name,desc=chosen,title.Text,description.Text
   c.Run("Replace creation",function()assert(id,"Select one of your saved creations.");E.saveCreation(c.Working(),roots,name,desc,id);E.refreshCreations();c.CreationsChanged();refresh();return "Creation replaced; previous version backed up."end)
  end},{"ArchiveCreation67","Archive / restore mine",function()
   local id,state=chosen,not showArchived
   c.Run("Archive creation",function()assert(id,"Select one of your saved creations.");local name=E.archiveCreation(id,state);E.refreshCreations();c.CreationsChanged();refresh();return name..(state and" archived; existing map copies remain."or" restored.")end)
  end})
  c.Ordered(c.Button(page,"ShowArchivedCreations67","Show / hide archived creations",function()showArchived=not showArchived;pageIndex=1;refresh();c.Say(showArchived and"Showing archived creations. Restore one to use it again."or"Showing available creations.")end,30))
  c.Ordered(c.Button(page,"UnpackCreation67","Unpack placed creation into separate objects",function()
   local objects=Selection:Get()
   c.Run("Unpack creation",function()local added=E.unpackCreation(c.Working(),objects);Selection:Set(added);return #added.." separate objects selected; grouped as a named selection set."end)
  end,40))
  local library=E.creationsFolder();local watched=setmetatable({},{__mode="k"});local queued=false
  local function changed()
   if queued or self.Dead then return end;queued=true
   task.defer(function()queued=false;if self.Dead then return end;E.refreshCreations();c.CreationsChanged();if page.Visible then refresh()end end)
  end
  local function watch(o)if watched[o]then return end;watched[o]=true;c.Bind(o.AttributeChanged,function(key)if key=="Archived"or key=="Title"or key=="Revision"then changed()end end)end
  for _,o in library:GetChildren()do watch(o)end
  c.Bind(library.ChildAdded,function(o)watch(o);changed()end);c.Bind(library.ChildRemoved,changed)
 end
 -- Pattern previews never create authored geometry.
 do
  local page=fold(c.Pages.Edit,"PatternTools67","Repeat selection · line, grid or ring")
  c.Caption(page,"Adds copies of scenery or liquid layers. The original remains in place. Spacing is measured between selection pivots; choose enough room for the objects. Green fits, red crosses your map edge.",82)
  c.Choice(page,{"Line","Grid","Ring"},self.Pattern.Kind,function(v)self.Pattern.Kind=v;self.Plan:clear()end)
  number(page,self.Pattern,"Count","New copies · 1–32",1,32);number(page,self.Pattern,"Spacing","Line / column spacing",1,256);number(page,self.Pattern,"DepthSpacing","Grid row spacing",1,256)
  number(page,self.Pattern,"Columns","Grid columns · 1–8",1,8);number(page,self.Pattern,"Radius","Ring radius",4,300);number(page,self.Pattern,"Angle","Pattern rotation · degrees",-360,360)
  c.Choice(page,{"Keep facing","Face out"},self.Pattern.FaceOut and"Face out"or"Keep facing",function(v)self.Pattern.FaceOut=v=="Face out";self.Plan:clear()end)
  pair(page,{"PreviewPattern67","Preview pattern",function()
   c.Stop();local ok,plan=pcall(E.planPattern,c.Working(),Selection:Get(),self.Pattern)
   if ok then self.Plan:boxes(c.Working(),plan.Boxes);c.Say(#plan.Items.." new copies · "..plan.TotalParts.." parts. Preview only.")else c.Say(plan,true)end
  end},{"CreatePattern67","Create pattern",function()
   local objects=Selection:Get();local settings=table.clone(self.Pattern)
   c.Run("Repeat scenery",function()local added=E.placePattern(c.Working(),objects,settings);Selection:Set(added);return #added.." copied objects placed."end)
  end})
  c.Ordered(c.Button(page,"ClearPlan67","Clear placement preview",function()self.Plan:clear()end,30))
 end
 -- Multi-anchor road / river tools.
 do
  local page,top=fold(c.Pages.Terrain,"CurvedPaths67","Draw roads, rivers & lava flows");top.LayoutOrder=-4;page.LayoutOrder=-3
  c.Caption(page,"Start, then click 2–16 anchors. Preview before painting. Roads follow the existing surface; add ramps for steep slopes. Liquid paths use one level from the first point, or the absolute liquid height in Edit settings. Underlying ground is preserved.",112)
  local name=c.Entry(page,"Path name","Curved path");c.Bind(name.FocusLost,function()self.Path.PathName=name.Text end)
  for _,row in {{"Road","Gravel","Cobble"},{"Water","RiverWater","LakeWater"},{"Lava","ShallowWater","SwampWater"}}do
   c.Choice(page,row,self.Path.PathStyle,function(v)self.Path.PathStyle=v;self.Plan:clear()end,"CurveMaterial67")
  end
  number(page,self.Path,"PathWidth","Width · 8–48 studs",8,48)
  c.Choice(page,{"Curved","Straight"},self.Path.Curved and"Curved"or"Straight",function(v)self.Path.Curved=v=="Curved";self.Plan:clear()end)
  c.Choice(page,{"Open","Closed loop"},self.Path.Closed and"Closed loop"or"Open",function(v)self.Path.Closed=v=="Closed loop";self.Plan:clear()end)
  self.PathInfo=c.Caption(page,"No anchors yet.",30)
  local function pathOptions()local o=c.Options();for k,v in self.Path do o[k]=v end;o.PathName=name.Text;o.PathStartWaterTop67=self.StartWater;return o end
  pair(page,{"StartPath67","Start / new path",function()c.BeginPath();self.PathMap=c.Working();self.PathInfo.Text="Click the first anchor on your canvas."end},
   {"RemovePathAnchor67","Remove last anchor",function()if #self.Points>0 then table.remove(self.Points)end;if #self.Points==0 then self.StartWater=nil end;self:anchors()end})
  pair(page,{"PreviewPath67","Preview curve",function()
   if self.PathMap~=c.Working()then c.Say("Start a path on your current map first.",true);return end
   local ok,plan=pcall(E.planPath,c.Working(),self.Points,pathOptions())
   if ok then local boxes={};for _,cell in plan.Cells do boxes[#boxes+1]={Pose=CFrame.new(cell.Position),Size=V(8,.2,8)}end;self.Plan:boxes(c.Working(),boxes)
    c.Say(#plan.Cells.." tiles · "..plan.Skipped.." protected tiles skipped. Preview only.")
   else c.Say(plan,true)end
  end},{"PaintPath67","Paint path",function()
   if self.PathMap~=c.Working()then c.Say("Start a path on your current map first.",true);return end
   local points=table.clone(self.Points);local o=pathOptions()
   c.Run("Paint curved path",function()local model,stats=E.paintPath(c.Working(),points,o);Selection:Set({model});return stats.Tiles.." tiles painted; "..stats.ProtectedSkipped.." protected tiles skipped."end)
  end})
  c.Ordered(c.Button(page,"CancelPath67","Cancel anchors / preview",function()c.Stop();c.Say("Path cancelled. The map was not changed.")end,32))
 end
 do
  local page=fold(c.Pages.Edit,"SurfaceOverlay67","Build surfaces & collision view")
  c.Caption(page,"Local inspection near your cursor. Green = buildable surface; gold = walkable only; blue = liquid; red = other solid collision. This shows surface tags and geometry, not a promise that every building footprint fits.",92)
  c.Choice(page,{"Off","Build surfaces","Collision"},"Off",function(v)self.SurfaceMode=v;self.Surfaces:clear()end)
 end
 do
  local page=fold(c.Pages.Setup,"CameraBookmarks67","Save camera views for this map")
  c.Caption(page,"Three personal views per map. Save a view, then return to it while building. Stored relative to your canvas so moving the workspace does not invalidate the view.",72)
  local all={};local ok,data=pcall(function()return c.Plugin:GetSetting("IronvaleViews67")end);if ok and type(data)=="table"then all=data end
  local function key(m)return tostring(c.UserId)..":"..tostring(m:GetAttribute("RTS_MapName")or m.Name)end
  local function pack(cf)return{cf:GetComponents()}end
  local function unpackCF(values)
   assert(type(values)=="table"and #values==12,"This saved view is invalid.")
   for _,n in values do assert(type(n)=="number"and n==n and math.abs(n)<1e7,"This saved view is invalid.")end
   return CFrame.new(table.unpack(values))
  end
  for i=1,3 do
   pair(page,{"SaveView67_"..i,"Save view "..i,function()
    local ok,err=pcall(function()local m=c.Working();local camera=workspace.CurrentCamera;local id=key(m);all[id]=all[id]or{};all[id][tostring(i)]={Pose=pack(m.Ground.CFrame:ToObjectSpace(camera.CFrame)),Focus=pack(m.Ground.CFrame:ToObjectSpace(camera.Focus))}
     c.Plugin:SetSetting("IronvaleViews67",all)
    end);c.Say(ok and("View "..i.." saved for this map.")or err,not ok)
   end},{"GoView67_"..i,"Go to view "..i,function()
    local ok,err=pcall(function()local m=c.Working();local entry=all[key(m)]and all[key(m)][tostring(i)];assert(entry,"Save this view first.")
     local camera=workspace.CurrentCamera;camera.CFrame=m.Ground.CFrame*unpackCF(entry.Pose);camera.Focus=m.Ground.CFrame*unpackCF(entry.Focus)
    end);if not ok then c.Say(err,true)end
   end})
  end
 end
 return self
end
function T:anchors()
 if self.PathInfo then self.PathInfo.Text=#self.Points.." / 16 anchors · preview or paint when ready."end
 local boxes={}
 for i,p in self.Points do
  boxes[#boxes+1]={Pose=CFrame.new(p+Vector3.new(0,.2,0)),Size=Vector3.new(3,.2,3)}
  if i>1 then local a=self.Points[i-1];local b=p;local delta=Vector3.new(b.X-a.X,0,b.Z-a.Z)
   if delta.Magnitude>.1 then local mid=(a+b)/2;boxes[#boxes+1]={Pose=CFrame.lookAt(mid,mid+delta),Size=Vector3.new(1,.2,delta.Magnitude)}end
  end
 end
 local m=self.PathMap;if m and m.Parent then self.Plan:boxes(m,boxes)end
end
function T:click(point,target)
 if self.PathMap~=self.C.Working()then self.PathMap=self.C.Working();self.Points={};self.StartWater=nil end
 if #self.Points>=16 then self.C.Say("16 anchors reached. Paint this section or remove an anchor.",true);return end
 if #self.Points>0 and(self.Points[#self.Points]-point).Magnitude<2 then return end
 if #self.Points==0 and target and target:GetAttribute("RTS_MapObjectType")=="Water"then self.StartWater=target.Position.Y+target.Size.Y/2 end
 self.Points[#self.Points+1]=point;self:anchors();self.C.Say(#self.Points.." anchors. Add another, preview the curve, or paint.")
end
function T:Stop()
 self.Plan:clear();self.Points={};self.PathMap=nil;self.StartWater=nil;if self.PathInfo then self.PathInfo.Text="No anchors yet."end
end
function T:tick(map,point,visible)
 if self.Dead then return end
 self.Surfaces:update(visible and map or nil,point,self.SurfaceMode)
end
function T:Destroy()if self.Dead then return end;self.Dead=true;self.Plan:Destroy();self.Surfaces:Destroy()end
return T
