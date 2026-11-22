-- IRONVALE Model Gallery. Editor-only previews; never edits authored maps or gameplay.
local G={Version="10.2.94"}
local S=game:GetService("ServerStorage")
local R=game:GetService("ReplicatedStorage"):WaitForChild("RTS")
local Run=game:GetService("RunService")
local Selection=game:GetService("Selection")
local V,C=Vector3.new,CFrame
local session
local origin=V(0,300,-24000)
local function make(class,parent,props)
 local x=Instance.new(class)
 for k,v in props or{}do x[k]=v end
 if x:IsA("BasePart")then x.TopSurface=Enum.SurfaceType.Smooth;x.BottomSurface=Enum.SurfaceType.Smooth end
 x.Parent=parent;return x
end
local function clean(m)
 for _,p in m:GetDescendants()do
  if p:IsA("BaseScript")or p:IsA("ModuleScript")or p:IsA("RemoteEvent")or p:IsA("RemoteFunction")or p:IsA("ProximityPrompt")or p:IsA("ClickDetector")or p:IsA("Sound")or p:IsA("ParticleEmitter")or p:IsA("Trail")or p:IsA("Humanoid")or p:IsA("AnimationController")or p:IsA("BillboardGui")or p:IsA("SurfaceGui")then
   p:Destroy()
  elseif p:IsA("BasePart")then p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=p.Transparency<1
  end
 end
end
local function stripHiddenBuildingParts(model)
 local primary=model.PrimaryPart
 if primary and primary.Transparency>=.98 then
  local pivot=model:GetPivot()
  model.PrimaryPart=nil
  model.WorldPivot=pivot
 end
 for _,part in model:GetDescendants()do
  if part:IsA("BasePart")and part.Transparency>=.98 then part:Destroy()end
 end
end
local function bounds(m)
 local lo,hi=V(math.huge,math.huge,math.huge),V(-math.huge,-math.huge,-math.huge)
 for _,p in m:GetDescendants()do if p:IsA("BasePart")and p.Transparency<.98 then
  local cf,h=p.CFrame,p.Size/2
  for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do
   local v=cf*V(x*h.X,y*h.Y,z*h.Z)
   lo=V(math.min(lo.X,v.X),math.min(lo.Y,v.Y),math.min(lo.Z,v.Z));hi=V(math.max(hi.X,v.X),math.max(hi.Y,v.Y),math.max(hi.Z,v.Z))
  end end end
 end end
 if lo.X==math.huge then error("Preview contains no visible geometry")end
 return (lo+hi)/2,hi-lo,lo,hi
end
local function sectionText(parent,text,pos,width,large)
 local p=make("Part",parent,{Name="Label",Size=V(large and 6 or 3.5,.08,width),CFrame=C.new(pos)*CFrame.Angles(0,math.pi/2,0),Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,Locked=true,Color=Color3.fromRGB(29,37,39)})
 local gui=make("SurfaceGui",p,{Face=Enum.NormalId.Top,SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud,PixelsPerStud=24,LightInfluence=0})
 make("TextLabel",gui,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Text=text,TextColor3=large and Color3.fromRGB(225,195,127)or Color3.fromRGB(232,236,230),Font=Enum.Font.BuilderSansBold,TextSize=large and 48 or 30,TextWrapped=true})
 return p
end
local function slice(source,a,b)
 local p=assert(source:find(a,1,true),"Gallery could not locate source marker: "..a)
 local q=assert(source:find(b,p+#a,true),"Gallery could not locate end marker: "..b)
 return source:sub(p,q-1)
end
local function freshModules(parent)
 -- Private copies avoid Studio's require cache without replacing any live module.
 local names={"RTSArtStyle","RTSArtistRoster93","RTSArtistMotion93","Constants","RTSModelDefinitions99","RTSModelFit99","RTSUnitArt","RTSArchitecture98","RTSVehicleMotion98","RTSFieldPresentation81","RTSArtistRoster97","RTSArtistMotion97","RTSArtistModels92","RTSUnitMotion"}
 local folder=make("Folder",parent,{Name="GalleryRenderModules",Archivable=false})
 for _,name in names do
  local source=assert(R:FindFirstChild(name),"Missing render module "..name)
  local x=source:Clone()
  x.Source=x.Source:gsub("script%.Parent%.([%w_]+)",function(id)
   return '(script.Parent:FindFirstChild("'..id..'")or game.ReplicatedStorage.RTS:FindFirstChild("'..id..'"))'
  end)
  x.Parent=folder
 end
 return folder
end
local factoryHeader=[=[
local RTS=game.ReplicatedStorage.RTS
local Constants=require(script.Parent:FindFirstChild("Constants")or RTS.Constants)
local V9={}
-- Path modifiers are gameplay metadata, unnecessary in an isolated cosmetic preview.
local function ensurePathModifier()end
local function ensurePlayerState(p)return {TeamId=p.TeamId,PlayerSlot=1}end
local function setBuildingCoreAttributes(m,owner,slot,team,kind,hp)
 m:SetAttribute("RTS_BuildingType",kind);m:SetAttribute("RTS_TeamId",team);m:SetAttribute("RTS_Level",1)
end
]=]
local factoryTail=[=[
return {create=function(kind,team)
 local p={UserId=0,TeamId=team}
 if kind=="Farm"then
  local spot=Instance.new("Part");spot.Name="GalleryFarm";spot.Size=Vector3.new(12,.2,12);spot.CFrame=CFrame.new()
  local m=createFarmModel(p,spot);spot:Destroy();return m
 elseif kind=="LinkedWall"then return createWallModel(p,CFrame.new())end
 local f=assert(FACTORIES[kind],"No gameplay constructor for "..kind)
 return f(p,CFrame.new())
end}
]=]
local function factory(parent)
 -- Reuse only the existing pure model constructors, never boot the game server.
 local source=game.ServerScriptService.RTSServer.Source
 local basic=slice(source,"local STONE =","-- Authored castles come directly")
 local special=slice(source,"function V9.createSpecialBuilding","-- CONSTRUCTION / BUILD VALIDATION")
 local x=make("ModuleScript",parent,{Name="CurrentBuildingConstructors",Archivable=false})
 x.Source=factoryHeader..basic..special..factoryTail
 return require(x)
end
local function entries()
 local result={}
 local constants=require(R.Constants)
 local editor=require(S.RTSMapEditor74)
 local function add(x)result[#result+1]=x end
 for id,d in constants.Units do
  add({Key="Unit:"..id,Kind="Unit",Id=id,Name=d.DisplayName or d.Name or id,Section="Units",Group=(d.Naval and"Naval"or d.Flying and"Air"or"Army"),Level=1})
 end
 add({Key="Building:Castle",Kind="Castle",Id="Castle",Name="Castle",Section="Buildings",Group="Buildings",Level=1})
 for id,d in constants.Buildings do
  local levels=1
  for n in constants.BuildingLevels and constants.BuildingLevels[id]or{}do if type(n)=="number"then levels=math.max(levels,n+1)end end
  if id=="Keep"or S.RTSArtistLibrary92:FindFirstChild(id.."_Level2")then levels=math.max(levels,2)end
  levels=math.min(d.MaxLevel or levels,levels)
  for level=1,levels do add({Key="Building:"..id..":"..level,Kind="Building",Id=id,Name=d.DisplayName or d.Name or id,Section="Buildings",Group="Buildings",Level=level})end
 end
 local seen={}
 for _,id in editor.Catalog.Order do
  local d=editor.Catalog.Tools[id]
  if d and not d.Paint and not seen[id]then
   seen[id]=true;add({Key="Workshop:"..id,Kind="Workshop",Id=id,Name=d.Name or id,Section="Workshop · "..(d.Category or"Other"),Group=d.Category or"Other",Level=1})
  end
 end
 table.sort(result,function(a,b)
  local function rank(x)return x=="Units"and 1 or x=="Buildings"and 2 or 3 end
  local ar,br=rank(a.Section),rank(b.Section)
  if ar~=br then return ar<br end
  if a.Section~=b.Section then return a.Section<b.Section end
  if a.Name~=b.Name then return a.Name<b.Name end
  return a.Level<b.Level
 end)
 return result
end
function G.SetAnimation(action)
 if session then session.PreviewAction=action;session.PreviewClock=0 end
end
function G.AnimatePreview(dt)
 local s=session;if not s or s.Building or s.PreviewAction=="Pause"then return end
 local entry
 for _,e in s.Entries do if e.Key==s.AnimatedKey and e.Kind=="Unit"and e.Model then entry=e;break end end
 if not entry then return end
 s.Rigs=s.Rigs or{}
 local r=s.Rigs[entry.Key]
 local motion=require(s.Root.GalleryRenderModules.RTSUnitMotion)
 if not r then
  r=motion.pose(entry.Model,entry.Id,0,0);s.Rigs[entry.Key]=r
 end
 s.PreviewClock=(s.PreviewClock or 0)+dt
 local action=s.PreviewAction or"Idle"
 local def=require(R.Constants).Units[entry.Id]or{}
 local speed=action=="Walk"and(def.WalkSpeed or def.Speed or 10)or 0
 local active=action=="Attack";local now=workspace:GetServerTimeNow()
 local duration=math.max(.6,def.AttackCooldown or 1.5);local age=s.PreviewClock%duration
 entry.Model:SetAttribute("RTS_Attacking",active)
 entry.Model:SetAttribute("RTS_Constructing",active and(entry.Id=="Builder"or entry.Id=="Repairman"or entry.Id=="Surgeon"or entry.Id=="Hornbearer"))
 if active then
  entry.Model:SetAttribute("RTS_ActionStartedAt",now-age)
  entry.Model:SetAttribute("RTS_ActionImpactAt",now-age+math.min(.4,duration*.35))
  entry.Model:SetAttribute("RTS_ActionDuration",duration)
 end
 motion.render(r,dt,s.PreviewClock,"High",nil,speed)
end
function G.Entries()return entries()end
function G.Close()
 if not session then return end
 local s=session;session=nil;s.Cancelled=true
 if s.Root then s.Root:Destroy()end
 local camera=workspace.CurrentCamera
 if camera and s.Camera and not Run:IsRunning()then
  camera.CFrame=s.Camera.CFrame;camera.Focus=s.Camera.Focus;camera.FieldOfView=s.Camera.FOV
 end
 if s.Selection then local valid={};for _,x in s.Selection do if x.Parent then valid[#valid+1]=x end end;Selection:Set(valid)end
end
local function focus(entry,wide)
 local s=session;if not s or not entry or not entry.Model or not entry.Model.Parent then return false end
 s.AnimatedKey=entry.Key;s.PreviewClock=0
 local center,size=bounds(entry.Model)
 local radius=math.max(size.X,size.Y,size.Z,6)*.5
 local camera=workspace.CurrentCamera
 local aspect=camera.ViewportSize.X/math.max(1,camera.ViewportSize.Y)
 local fov=math.rad(camera.FieldOfView/2)
 local distance=radius/math.sin(math.min(fov,math.atan(math.tan(fov)*aspect)))*1.35
 distance=math.max(distance,wide and 65 or 16)
 local dir=(entry.Kind=="Unit"and V(-.65,.40,-1)or V(.8,.64,1)).Unit
 camera.CFrame=C.lookAt(center+dir*distance,center);camera.Focus=C.new(center)
 Selection:Set({entry.Model})
 return true
end
function G.Focus(key)
 if not session then return false end
 for _,e in session.Entries do if e.Key==key then return focus(e)end end
 return false
end
function G.Overview(filter)
 local s=session;if not s then return false end
 local lo,hi=V(math.huge,math.huge,math.huge),V(-math.huge,-math.huge,-math.huge)
 local any=false
 for _,e in s.Entries do
  if e.Model and(filter==nil or filter=="All"or filter=="Units"and e.Kind=="Unit"or filter=="Buildings"and(e.Kind=="Building"or e.Kind=="Castle")or filter=="Scenery"and e.Kind=="Workshop")then
   -- The stage and its art are separate pick targets, but both belong in the overview.
   local _,_,a,b=bounds(e.Model)
   local _,_,tileLo,tileHi=bounds(e.Tile or e.Model)
   lo=V(math.min(lo.X,a.X,tileLo.X),math.min(lo.Y,a.Y,tileLo.Y),math.min(lo.Z,a.Z,tileLo.Z))
   hi=V(math.max(hi.X,b.X,tileHi.X),math.max(hi.Y,b.Y,tileHi.Y),math.max(hi.Z,b.Z,tileHi.Z));any=true
  end
 end
 if not any then return false end
 local center=(lo+hi)/2;local size=hi-lo
 local cam=workspace.CurrentCamera
 local aspect=cam.ViewportSize.X/math.max(1,cam.ViewportSize.Y)
 local fov=math.rad(cam.FieldOfView/2)
 local distance=math.max(size.Magnitude*.5/math.sin(math.min(fov,math.atan(math.tan(fov)*aspect)))*1.08,45)
 cam.CFrame=C.lookAt(center+V(.3,1,.7).Unit*distance,center);cam.Focus=C.new(center)
 Selection:Set({});return true
end
function G.State()
 if not session then return {Open=false}end
 return {Open=true,Building=session.Building,Count=session.Count,Total=#session.Entries,Failures=session.Failures,Root=session.Root:GetFullName(),Entries=session.Entries}
end
function G.Build(onProgress,onDone,team,only)
 if Run:IsRunning()then return false,"Stop Play before opening the gallery."end
 G.Close()
 local camera=workspace.CurrentCamera;if not camera then return false,"Studio camera is not ready."end
 local root=make("Folder",camera,{Name="IRONVALE_ModelGallery94",Archivable=false})
 local s={Root=root,Camera={CFrame=camera.CFrame,Focus=camera.Focus,FOV=camera.FieldOfView},Selection=Selection:Get(),Entries=entries(),Count=0,Failures={},Building=true,Team=team or 1}
 session=s
 only=only or"Units"
 local function wanted(e)
  if only=="Units"or only=="All"then return e.Kind=="Unit"end
  if only=="Buildings"then return e.Kind=="Building"or e.Kind=="Castle"end
  if only=="Scenery"then return false end
  return e.Key==only
 end
 local goal=0;for _,e in s.Entries do if wanted(e)then goal+=1 end end
 s.Goal=goal
 task.spawn(function()
  local ok,why=xpcall(function()
   local helpers=freshModules(root)
   local art=require(helpers.RTSArtStyle);local motion=require(helpers.RTSUnitMotion)
   local models=require(helpers.RTSArtistModels92)
   local constants=require(R.Constants)
   local buildingFactory=factory(helpers)
   local editor=require(S.RTSMapEditor74)
   local x,z,rowDepth,col,section=0,0,0,0,nil
   for i,e in s.Entries do
    if not wanted(e)then continue end
    if s.Cancelled or session~=s or Run:IsRunning()then return end
    if e.Section~=section then
     z=z+rowDepth+(section and 32 or 0);x=0;col=0;rowDepth=0;section=e.Section
     local title=make("Model",root,{Name=section})
     sectionText(title,section:upper(),origin+V(90,.18,z),180,true)
     z=z+18
    end
    local m
    local built,err=xpcall(function()
     if e.Kind=="Unit"then
      m=Instance.new("Model");m.Name=e.Id
      local p=make("Part",m,{Name="RootPart",Size=V(1.9,4.6,1.5),Anchored=true,Transparency=1});m.PrimaryPart=p
      m:SetAttribute("RTS_UnitType",e.Id);m:SetAttribute("RTS_TeamId",s.Team)
      art.apply(m,"Unit");clean(m);motion.pose(m,e.Id,.32,0)
     elseif e.Kind=="Building"then
      m=buildingFactory.create(e.Id,s.Team);m:SetAttribute("RTS_Level",e.Level);m:SetAttribute("RTS_UnderConstruction",false)
      art.apply(m,"Building")
      if not m:FindFirstChild("ArtistArchitecture92")then require(R.RTSDevelopmentArt).level(m,e.Level,constants)end
      if e.Id=="Keep"and not m:FindFirstChild("ArtistArchitecture92")then require(R.RTSArmyArt).keepLevel(m,e.Level)end
      models.level(m,e.Level)
      require(helpers.RTSFieldPresentation81).building(m,e.Id,e.Level)
     else
      m=e.Id=="Castle"and S.RTSArtistLibrary95.CastlePreview:Clone()or editor.preview(e.Id,"Greenlands",{Scale=1,Rotation=0,Team=s.Team,Slot=1})
      if e.Id=="Castle"then m:SetAttribute("RTS_TeamId",s.Team);art.apply(m,"Castle")end
     end
     assert(typeof(m)=="Instance","No preview returned")
     if m:IsA("BasePart")then local p=m;m=Instance.new("Model");p.Parent=m;m.PrimaryPart=p end
     assert(m:IsA("Model"),"Unsupported preview class "..m.ClassName)
     clean(m)
     if e.Section=="Buildings" then stripHiddenBuildingParts(m)end
     local center,size,lo=bounds(m)
     if e.Kind=="Unit"and m.PrimaryPart then lo=V(lo.X,m.PrimaryPart.Position.Y-m.PrimaryPart.Size.Y/2,lo.Z)end
     local minCell=e.Section=="Units"and 18 or e.Section=="Buildings"and 32 or 40
     local w,d=math.max(minCell,size.X+10),math.max(minCell,size.Z+12)
     if col>=6 then z=z+rowDepth+7;x=0;col=0;rowDepth=0 end
     local tileCenter=origin+V(x+w/2,0,z+d/2)
     m:PivotTo(C.new(tileCenter.X-center.X,-lo.Y+origin.Y+.18,tileCenter.Z-center.Z)*m:GetPivot())
     m.Name=e.Name..(e.Kind=="Building"and(" · Level "..e.Level)or"")
     m:SetAttribute("Gallery94_Key",e.Key)
     m:SetAttribute("Gallery94_Section",e.Section)
     local tile=make("Model",root,{Name=m.Name.." · Display",Archivable=false})
     make("Part",tile,{Name="DisplayTile",Size=V(w,.18,d),CFrame=C.new(tileCenter),Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,Locked=true,Color=(col%2==0 and Color3.fromRGB(77,87,84)or Color3.fromRGB(90,99,94)),Material=Enum.Material.SmoothPlastic})
     m.Parent=root;e.Model=m;e.Tile=tile;e.Size=size
     sectionText(tile,m.Name,tileCenter+V(0,.17,d/2-2.3),w-1,false)
     s.Count+=1;x=x+w+4;col+=1;rowDepth=math.max(rowDepth,d)
     if s.Count==1 then focus(e,true)end
    end,debug.traceback)
    if not built then
     if m then m:Destroy()end
     e.Error=tostring(err);s.Failures[#s.Failures+1]={Key=e.Key,Error=tostring(err)}
    end
    if onProgress then pcall(onProgress,s.Count,goal,e,s.Failures)end
    task.wait()
   end
  end,debug.traceback)
  if session~=s or s.Cancelled then return end
  if not ok then s.Failures[#s.Failures+1]={Key="Gallery setup",Error=tostring(why)}end
  s.Building=false
  if onDone then pcall(onDone,s.Count,goal,s.Failures)end
 end)
 return true
end
function G.new(plugin)
 local toolbar=plugin:CreateToolbar("IRONVALE Models")
 local toggle=toolbar:CreateButton("IronvaleModelGallery94_"..game.HttpService:GenerateGUID(false),"Browse every current unit, building and Workshop model","rbxasset://studio_svg_textures/Shared/WidgetIcons/Dark/Large/Toolbox.png","Model Gallery")
 toggle.ClickableWhenViewportHidden=true
 local widget=plugin:CreateDockWidgetPluginGuiAsync("IronvaleModelGallery94",DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Right,false,true,330,660,290,440))
 widget.Title="IRONVALE · Model Gallery"
 local bg=Color3.fromRGB(25,32,33);local panel=Color3.fromRGB(42,52,52);local ink=Color3.fromRGB(233,236,229);local gold=Color3.fromRGB(214,185,123)
 local root=make("Frame",widget,{Size=UDim2.fromScale(1,1),BackgroundColor3=bg,BorderSizePixel=0})
 local pad=10
 local function label(text,y,h)
  return make("TextLabel",root,{Position=UDim2.new(0,pad,0,y),Size=UDim2.new(1,-pad*2,0,h),BackgroundTransparency=1,Text=text,TextColor3=ink,Font=Enum.Font.BuilderSansMedium,TextSize=13,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left})
 end
 local heading=label("MODEL GALLERY",12,22);heading.TextColor3=gold
 local hint=label("Only the current category is loaded.\nClick any name to inspect that model. F frames it.",39,44)
 local function button(parent,text,pos,size,fn)
  local b=make("TextButton",parent,{Position=pos,Size=size,BackgroundColor3=panel,BorderSizePixel=0,Text=text,TextColor3=ink,Font=Enum.Font.BuilderSansBold,TextSize=13,AutoButtonColor=true})
  make("UICorner",b,{CornerRadius=UDim.new(0,5)})
  return b
 end
 local rebuild=button(root,"Open / Refresh",UDim2.new(0,pad,0,91),UDim2.new(.65,-pad*1.5,0,34))
 local overview=button(root,"Overview",UDim2.new(.65,0,0,91),UDim2.new(.35,-pad,0,34))
 local back=button(root,"Return to map",UDim2.new(0,pad,0,132),UDim2.new(.65,-pad*1.5,0,30))
 local teamButton=button(root,"Blue team",UDim2.new(.65,0,0,132),UDim2.new(.35,-pad,0,30))
 local search=make("TextBox",root,{Name="Search",Position=UDim2.new(0,pad,0,172),Size=UDim2.new(1,-pad*2,0,34),BackgroundColor3=panel,TextColor3=ink,PlaceholderColor3=Color3.fromRGB(160,174,169),PlaceholderText="Search models…",Text="",ClearTextOnFocus=false,Font=Enum.Font.BuilderSansMedium,TextSize=14,BorderSizePixel=0})
 make("UICorner",search,{CornerRadius=UDim.new(0,5)})
 local categories=make("Frame",root,{Position=UDim2.new(0,pad,0,215),Size=UDim2.new(1,-pad*2,0,30),BackgroundTransparency=1})
 local status=label("Open the gallery to build the displays.",254,36)
 local animationBar=make("Frame",root,{Position=UDim2.new(0,pad,0,292),Size=UDim2.new(1,-pad*2,0,27),BackgroundTransparency=1})
 for i,pose in {"Idle","Walk","Attack","Pause"}do
  local b=button(animationBar,pose,UDim2.new((i-1)/4,0,0,0),UDim2.new(.25,-4,1,0))
  b.MouseButton1Click:Connect(function()G.SetAnimation(pose)end)
 end
 local list=make("ScrollingFrame",root,{Name="Models",Position=UDim2.new(0,pad,0,299),Size=UDim2.new(1,-pad*2,1,-339),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=5,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new()})
 make("UIListLayout",list,{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder})
 local footer=label("Editor only · Return closes previews · Not a playable map",-38,30);footer.Position=UDim2.new(0,pad,1,-38)
 local filter="All";local team=1;local disposed=false;local connections={};local queued=false
 local function bind(event,fn)local c=event:Connect(fn);connections[#connections+1]=c;return c end
 local build
 local function updateList()
  if disposed then return end
  for _,child in list:GetChildren()do if child:IsA("TextButton")or child:IsA("TextLabel")then child:Destroy()end end
  local query=search.Text:lower();local state=G.State();local rows=state.Entries or entries()
  local section
  local found=0
  for _,e in rows do
   local wanted=filter=="All"or filter=="Scenery"and e.Kind=="Workshop"or filter=="Units"and e.Kind=="Unit"or filter=="Buildings"and(e.Kind=="Building"or e.Kind=="Castle")
   if wanted and(e.Name.." "..e.Id.." "..e.Section):lower():find(query,1,true)then
    found+=1
    if section~=e.Section then
     section=e.Section
     make("TextLabel",list,{LayoutOrder=found*2,Size=UDim2.new(1,-7,0,25),BackgroundTransparency=1,Text=section,TextColor3=gold,TextXAlignment=Enum.TextXAlignment.Left,TextSize=12,Font=Enum.Font.BuilderSansBold})
    end
    local text=e.Name..(e.Kind=="Building"and(" · L"..e.Level)or"")
    if e.Error then text="! "..text end
    local b=button(list,text,UDim2.new(),UDim2.new(1,-7,0,31));b.LayoutOrder=found*2+1;b.TextXAlignment=Enum.TextXAlignment.Left
    make("UIPadding",b,{PaddingLeft=UDim.new(0,8)})
    b.MouseButton1Click:Connect(function()
     if not G.Focus(e.Key)then build(e.Key)end
    end)
   end
  end
  if found==0 then make("TextLabel",list,{Size=UDim2.new(1,-6,0,50),Text="No matching models.",TextColor3=ink,TextSize=14,BackgroundTransparency=1})end
 end
 local function requestList()
  if queued then return end;queued=true
  task.delay(.12,function()queued=false;if not disposed then updateList()end end)
 end
 build=function(focusKey)
  if disposed then return end
  status.Text="Preparing current render modules…"
  local ok,why=G.Build(function(count,total,e,failures)
   if disposed then return end
   status.Text=string.format("Loading %d/%d · %s",count,total,e.Name)
   if count%12==0 then requestList()end
  end,function(count,total,failures)
   if disposed then return end
   status.Text=total==0 and"Choose a scenery model below to load its preview."or string.format("%d models loaded · %d unavailable",count,#failures)
   if #failures>0 then for _,failure in failures do warn("[MODEL GALLERY] "..failure.Key.." · "..failure.Error)end end
   updateList();if focusKey then G.Focus(focusKey)else G.Overview(filter=="All"and"Units"or filter)end
  end,team,focusKey or filter)
  if not ok then status.Text=tostring(why)end
  requestList()
 end
 for i,name in {"All","Units","Buildings","Scenery"}do
  local b=button(categories,name,UDim2.new((i-1)/4,0,0,0),UDim2.new(.25,-4,1,0))
  if name=="All"then b.BackgroundColor3=Color3.fromRGB(73,85,76)end
  bind(b.MouseButton1Click,function()
   filter=name
   for _,child in categories:GetChildren()do if child:IsA("TextButton")then child.BackgroundColor3=child==b and Color3.fromRGB(73,85,76)or panel end end
   updateList()
   build()
  end)
 end
 bind(rebuild.MouseButton1Click,build)
 bind(overview.MouseButton1Click,function()G.Overview(filter)end)
 bind(back.MouseButton1Click,function()G.Close();status.Text="Returned to your map. Gallery closed.";updateList()end)
 bind(teamButton.MouseButton1Click,function()team=team==1 and 2 or 1;teamButton.Text=team==1 and"Blue team"or"Red team";if session then build()end end)
 bind(search:GetPropertyChangedSignal("Text"),requestList)
 bind(toggle.Click,function()widget.Enabled=not widget.Enabled;if widget.Enabled and not session then build()end end)
 bind(widget:GetPropertyChangedSignal("Enabled"),function()if not widget.Enabled then G.Close()end end)
 bind(Run.Heartbeat,function(dt)if session and Run:IsRunning()then G.Close();status.Text="Gallery paused during Play."elseif session then G.AnimatePreview(dt)end end)
 local function destroy()
  if disposed then return end;disposed=true;G.Close()
  for _,c in connections do c:Disconnect()end
  widget:Destroy();toolbar:Destroy()
 end
 bind(plugin.Unloading,destroy)
 local function layout()
  local compact=widget.AbsoluteSize.Y<440
  heading.Visible=not compact;hint.Visible=not compact;footer.Visible=not compact
  if compact then
   rebuild.Position=UDim2.new(0,pad,0,10);rebuild.Size=UDim2.new(.4,-pad*1.5,0,29);rebuild.Text="Refresh"
   overview.Position=UDim2.new(.4,0,0,10);overview.Size=UDim2.new(.25,-5,0,29)
   back.Position=UDim2.new(.65,0,0,10);back.Size=UDim2.new(.35,-pad,0,29);back.Text="Return"
   search.Position=UDim2.new(0,pad,0,47);search.Size=UDim2.new(.7,-pad*1.5,0,30)
   teamButton.Position=UDim2.new(.7,0,0,47);teamButton.Size=UDim2.new(.3,-pad,0,30)
   categories.Position=UDim2.new(0,pad,0,85);categories.Size=UDim2.new(1,-pad*2,0,27)
   status.Position=UDim2.new(0,pad,0,118);status.Size=UDim2.new(1,-pad*2,0,23)
   animationBar.Position=UDim2.new(0,pad,0,146)
   list.Position=UDim2.new(0,pad,0,180);list.Size=UDim2.new(1,-pad*2,1,-188)
  else
   rebuild.Position=UDim2.new(0,pad,0,91);rebuild.Size=UDim2.new(.65,-pad*1.5,0,34);rebuild.Text="Open / Refresh"
   overview.Position=UDim2.new(.65,0,0,91);overview.Size=UDim2.new(.35,-pad,0,34)
   back.Position=UDim2.new(0,pad,0,132);back.Size=UDim2.new(.65,-pad*1.5,0,30);back.Text="Return to map"
   teamButton.Position=UDim2.new(.65,0,0,132);teamButton.Size=UDim2.new(.35,-pad,0,30)
   search.Position=UDim2.new(0,pad,0,172);search.Size=UDim2.new(1,-pad*2,0,34)
   categories.Position=UDim2.new(0,pad,0,215);categories.Size=UDim2.new(1,-pad*2,0,30)
   status.Position=UDim2.new(0,pad,0,254);status.Size=UDim2.new(1,-pad*2,0,36)
   animationBar.Position=UDim2.new(0,pad,0,294)
   list.Position=UDim2.new(0,pad,0,329);list.Size=UDim2.new(1,-pad*2,1,-369)
  end
 end
 bind(widget:GetPropertyChangedSignal("AbsoluteSize"),layout);layout()
 updateList()
 local controller={Widget=widget,Destroy=destroy,Open=function()widget.Enabled=true;build()end,Build=build}
 G.Controller=controller
 return controller
end
require(S.RTSNavalGalleryProposals108).attach(G)
return G
