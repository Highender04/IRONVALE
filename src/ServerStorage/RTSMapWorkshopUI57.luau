-- Studio-only authoring UI. Pass the real plugin reference from the local loader.
local UI={}
function UI.new(plugin)
 local handles={}
 local function construct()
 local Run=game:GetService("RunService");local History=game:GetService("ChangeHistoryService");local Selection=game:GetService("Selection");local Input=game:GetService("UserInputService")
 local E=require(script.Parent.RTSMapEditor74)
 local Recovery=require(script.Parent.RTSMapDraftRetention160)
 local retentionConnection=Recovery.watch()
 local FarmSizes=require(game.ReplicatedStorage.RTS.RTSFarmPlots68)
 local userId=game:GetService("StudioService"):GetUserId()
 local userName=tostring(userId);local named,value=pcall(function()return game.Players:GetNameFromUserIdAsync(userId)end);if named then userName=value end
 E.bindWorkspace(userId,userName);local C=E.Catalog
 local P={Ink=Color3.fromRGB(25,31,30),Panel=Color3.fromRGB(34,42,39),Raised=Color3.fromRGB(44,53,47),Edge=Color3.fromRGB(68,78,66),Gold=Color3.fromRGB(199,167,99),Text=Color3.fromRGB(235,231,214),Muted=Color3.fromRGB(162,177,163),Green=Color3.fromRGB(127,182,139),Red=Color3.fromRGB(220,135,116)}
 local connections={};handles.Connections=connections;local function bind(signal,fn)if #connections>240 then local alive={}for _,old in connections do if old.Connected then alive[#alive+1]=old end end;connections=alive;handles.Connections=connections end;local c=signal:Connect(fn);connections[#connections+1]=c;return c end
 handles.Landscape157=require(script.Parent.RTSWorkshopLandscape157).new()
 local toolbar=plugin:CreateToolbar("IRONVALE");handles.Toolbar=toolbar;local toggle=toolbar:CreateButton("MapMaker_"..E.Version.."_"..game.HttpService:GenerateGUID(false),"Easy map making · biomes,terrain,scenery and starts","rbxasset://studio_svg_textures/Shared/WidgetIcons/Dark/Large/TerrainEditor.png","Map Maker");toggle.ClickableWhenViewportHidden=true
 local widget=plugin:CreateDockWidgetPluginGuiAsync("IronvaleMapWorkshop57",DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Float,true,true,438,750,360,420));handles.Widget=widget;widget.Title="IRONVALE · Map Workshop"
 local function make(class,parent,t)local x=Instance.new(class);for k,v in t do x[k]=v end;x.Parent=parent;return x end
 local function round(x,r)make("UICorner",x,{CornerRadius=UDim.new(0,r or 5)})end
 local function text(parent,name,copy,size,height,colour)
  return make("TextLabel",parent,{Name=name,Text=copy,Font=Enum.Font.BuilderSansMedium,TextSize=size or 12,TextColor3=colour or P.Text,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,BackgroundTransparency=1,Size=UDim2.new(1,0,0,height or 28)})
 end
 local function button(parent,name,copy,callback,height,primary)
  local b=make("TextButton",parent,{Name=name,Text=copy,Font=Enum.Font.BuilderSansBold,TextSize=13,TextColor3=primary and P.Ink or P.Text,BackgroundColor3=primary and P.Gold or P.Raised,BorderSizePixel=0,Size=UDim2.new(1,0,0,height or 38),AutoButtonColor=true,TextWrapped=true});round(b)
  if callback then bind(b.Activated,callback)end;return b
 end
 local function list(parent,padding)make("UIListLayout",parent,{Padding=UDim.new(0,padding or 8),SortOrder=Enum.SortOrder.LayoutOrder})end
 local order=0;local function ordered(x)order+=1;x.LayoutOrder=order;return x end
 local function caption(parent,copy,h)return ordered(text(parent,"Caption",copy,12,h or 36,P.Muted))end
 local root=make("Frame",widget,{Name="Workshop57",Size=UDim2.fromScale(1,1),BackgroundColor3=P.Ink,BorderSizePixel=0})
 local title=text(root,"Title","MAP WORKSHOP",18,24,P.Gold);title.Position=UDim2.fromOffset(14,10);title.Size=UDim2.new(1,-28,0,24)
 local current=text(root,"CurrentMap","Your canvas · changes stay private",11,22,P.Muted);current.Position=UDim2.fromOffset(14,36);current.Size=UDim2.new(1,-28,0,22)
 local tabs=make("Frame",root,{Position=UDim2.fromOffset(14,106),Size=UDim2.new(1,-28,0,36),BackgroundTransparency=1})
 local content=make("Frame",root,{Position=UDim2.fromOffset(14,154),Size=UDim2.new(1,-28,1,-268),BackgroundTransparency=1})
 local foot=make("Frame",root,{Position=UDim2.new(0,0,1,-102),Size=UDim2.new(1,0,0,102),BackgroundColor3=P.Panel,BorderSizePixel=0})
 local activeLabel=text(foot,"ActiveTool","Select a brush or object",12,23,P.Gold);activeLabel.Position=UDim2.fromOffset(14,6);activeLabel.Size=UDim2.new(1,-90,0,23)
 local status=text(foot,"Status","Start with a biome and size, or edit your current canvas.",12,45,P.Muted);status.Position=UDim2.fromOffset(14,29);status.Size=UDim2.new(1,-28,0,45)
 local hints=text(foot,"Hints","Place / paint · R / Shift+R rotate · X stop · Ctrl+Z",11,20,P.Muted);hints.Position=UDim2.fromOffset(14,78);hints.Size=UDim2.new(1,-28,0,20)
 local pages,tabButtons={},{}
 for i,name in {"Setup","Terrain","Objects","Surfaces","Edit","Save"}do
  local page=make("ScrollingFrame",content,{Name=name,Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,ScrollBarImageColor3=P.Gold,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,Visible=i==1});list(page);make("UIPadding",page,{PaddingRight=UDim.new(0,7),PaddingBottom=UDim.new(0,14)});pages[name]=page
  local b=button(tabs,name,name,nil,36);b.Position=UDim2.new((i-1)/6,0,0,0);b.Size=UDim2.new(1/6,-4,1,0);b.TextSize=11;tabButtons[name]=b
 end
 local map=E.working();local biome=map and E.biome(map)or"Greenlands";local mode=map and map:GetAttribute("RTS_GameMode")or"1v1"
 local chosenSize=map and"Custom"or"Standard";local brush=24;local height=0;local rotation=0;local scale=1;local slot=1;local density=5;local mirror="Off";local grid=4;local bridgeStyle="Wood";local bridgeLength=52
 local strength=2;local shape="Circle";local boatClearance=5;local pendingLink;local strokeCells={};local dirtySerial=0;local savedSerial=0;local lastAutosave=os.clock();local lastEditedAt=os.clock();local refreshSelection;local loaded;local sceneControls;local show
 local function markEdited()dirtySerial+=1;lastEditedAt=os.clock()end
 local fingerprint=E.fingerprint(E.working())
 local extra;local surfaces;local tool;local held=false;local recording;local strokePoints={};local lastPoint;local ghost;local disposed=false;local activePage="Setup";local objectCategory="Nature"
 local terrainCards,objectCards={},{};local terrainGroup="Sculpt";local mountainBrowse="Original";local terrainBrowse="All";local objectBrowse="All";local variant=1;local themeFilter="All themes"
 local favourites={};local recent={};local palettePages=setmetatable({},{__mode="k"})
 local okFav,savedFav=pcall(function()return plugin:GetSetting("IronvaleFavourites63")end);if okFav and type(savedFav)=="table"then favourites=savedFav end
 local okRec,savedRec=pcall(function()return plugin:GetSetting("IronvaleRecent63")end);if okRec and type(savedRec)=="table"then recent=savedRec end;local refreshPalette;local refreshInfo;local refreshLibrary;local refreshSizes;local sync
 local function say(copy,bad)status.Text=tostring(copy);status.TextColor3=bad and P.Red or P.Muted end
 local function working()assert(not Run:IsRunning(),"Stop Play before editing maps.");local m=E.working();assert(m,"Create a map in Setup first.");return m end
 local placementSettings={FarmPlotSize="Normal",FarmStyle69="Wheat",GridVisible=false,SnapGrid=true,SurfaceSnap=true,AllowOverlap=true,RotationSnap=true,RotationStep=15,VerticalOffset=0,PlacementHeight=0,LiquidHeight=0,LiquidDepth=2,LiquidMode="Surface",GridPlane="Surface",HeightSnap=false,HeightStep=1,SurfaceAlign=false,NaturalVariation=false,EdgeSnap=false,EdgeDistance=3,ScaleVariation=false,ScaleJitter=.15,FullPreview=true,GridSpacing=4,LiquidLayerName="Pool",LiquidRepaintStyle="Water"}
 local settingsOK,storedSettings=pcall(function()return plugin:GetSetting("IronvalePlacement64")end)
 if settingsOK and type(storedSettings)=="table"then for k,v in storedSettings do if placementSettings[k]~=nil and typeof(v)==typeof(placementSettings[k])then placementSettings[k]=v end end end
 placementSettings.FarmPlotSize=FarmSizes.choice(placementSettings.FarmPlotSize)
 placementSettings.FarmStyle69=FarmSizes.style(placementSettings.FarmStyle69)
 grid=math.clamp(placementSettings.GridSpacing,1,16)
 local localGrid=require(script.Parent.RTSWorkshopGrid64).new();local fullPreview=require(script.Parent.RTSWorkshopGhost65).new(E);handles.Grid=localGrid;handles.Preview=fullPreview;local hitNormal=Vector3.yAxis;local hitPart;local cursorPoint;local strokeLiquidY
 local function savePlacementSettings()pcall(function()plugin:SetSetting("IronvalePlacement64",placementSettings)end)end
 local function options()local o={Biome=biome,Brush=brush,Height=height,Rotation=rotation,Scale=scale,Slot=slot,Density=density,Grid=grid,Style=bridgeStyle,Length=bridgeLength,Strength=strength,Shape=shape,BoatClearance=boatClearance,Visited=strokeCells,Variant=variant};for k,v in placementSettings do o[k]=v end;o.HitNormal=hitNormal;o.HitPart=hitPart;o.CursorPoint=cursorPoint;o.StrokeLiquidY=strokeLiquidY;return o end
 local function finishStroke()
  held=false;strokePoints={};strokeCells={};lastPoint=nil;strokeLiquidY=nil
  if recording then local id=recording;recording=nil;History:FinishRecording(id,Enum.FinishRecordingOperation.Commit)end
  if refreshInfo then refreshInfo()end
 end
 local function stop()
  finishStroke();fullPreview:clear();if surfaces then surfaces:Stop()end;if extra then extra:Stop()end;pendingLink=nil;tool=nil;if ghost then ghost:Destroy();ghost=nil end;plugin:Deactivate();activeLabel.Text="Studio selection · Move / Rotate / Scale";if refreshPalette then refreshPalette(false)end
 end
 local function run(name,fn)
  stop();local id=History:TryBeginRecording("Ironvale57_"..name,name);if not id then say("Finish the current Studio operation first.",true);return end
  local ok,result=pcall(fn);if ok then markEdited() end;History:FinishRecording(id,ok and Enum.FinishRecordingOperation.Commit or Enum.FinishRecordingOperation.Cancel)
  say(ok and(result or(name.." complete."))or tostring(result):gsub("^.-:%d+: ",""),not ok);if refreshInfo then refreshInfo()end
 end
 local stopButton=button(foot,"Stop","Stop",stop,32);stopButton.Position=UDim2.new(1,-72,0,5);stopButton.Size=UDim2.fromOffset(58,28)
 local function entry(parent,label,value)
  caption(parent,label,20);local x=ordered(make("TextBox",parent,{Name=label:gsub("%W",""),Text=value,PlaceholderText=label,ClearTextOnFocus=false,Font=Enum.Font.BuilderSansMedium,TextSize=13,TextColor3=P.Text,BackgroundColor3=P.Panel,BorderSizePixel=0,Size=UDim2.new(1,0,0,38)}));round(x);return x
 end
 local choiceGroups={}
 local function choice(parent,names,selected,callback,sharedKey)
  local f=ordered(make("Frame",parent,{Size=UDim2.new(1,0,0,34),BackgroundTransparency=1}));local all={}
  local labels={};for _,v in names do labels[#labels+1]=tostring(v)end;local group=sharedKey or table.concat(labels,"|");choiceGroups[group]=choiceGroups[group]or{};table.insert(choiceGroups[group],all)
  for i,value in names do
   local b=button(f,tostring(value),tostring(value),nil,34);b.Position=UDim2.new((i-1)/#names,0,0,0);b.Size=UDim2.new(1/#names,-4,1,0);all[value]=b
   bind(b.Activated,function()callback(value);for _,buttons in choiceGroups[group]do for key,x in buttons do x.BackgroundColor3=key==value and P.Gold or P.Raised;x.TextColor3=key==value and P.Ink or P.Text end end end)
   b.BackgroundColor3=value==selected and P.Gold or P.Raised;b.TextColor3=value==selected and P.Ink or P.Text
  end;return all
 end
 local function camera(top,selection)
  local m=working();local g=m.Ground;local centre=g.Position+Vector3.new(0,g.Size.Y/2,0);local d=math.max(g.Size.X,g.Size.Z)
  if selection then local selected=Selection:Get()[1];if selected and selected:IsDescendantOf(m)then centre=selected:IsA("Model")and selected:GetPivot().Position or selected:IsA("BasePart")and selected.Position or centre;d=80 end end
  workspace.CurrentCamera.CFrame=CFrame.lookAt(centre+(top and Vector3.new(0,d*.85,.01)or Vector3.new(d*.55,d*.55,d*.55)),centre);workspace.CurrentCamera.Focus=CFrame.new(centre)
 end
 local function cameraRow(parent)
  return choice(parent,{"Top view","3D view","Focus selection"},nil,function(v)local ok,err=pcall(function()camera(v=="Top view",v=="Focus selection")end);if not ok then say(err,true)end end)
 end
 -- Guided setup: presets rather than a pair of unexplained dimensions.
 caption(pages.Setup,"YOUR WORKSPACE · "..userName,22)
 caption(pages.Setup,"Each builder has a separate editing area. Create and Open only replace your own canvas. Saved maps and recovery copies are shared.",66)
 ordered(button(pages.Setup,"FindMyMap","Go to my map",function()local ok,why=pcall(function()camera(false)end);if not ok then say(why,true)end end,34))
 caption(pages.Setup,"1 / CREATE OR CONTINUE YOUR CANVAS",22)
 local importShared=ordered(button(pages.Setup,"CopySharedCanvas","Copy the old shared canvas into my workspace",function()run("Copy shared canvas",function()
  local m=E.copySharedCanvas();loaded(m);camera(false);return "Independent copy made. The original shared canvas was kept."
 end)end,44));importShared.Visible=workspace:FindFirstChild("RTSMapBuilder_Working")~=nil
 local nameBox=entry(pages.Setup,"Map name",map and map:GetAttribute("RTS_MapName")or("Map by "..userName))
 local modeButtons=choice(pages.Setup,{"1v1","2v2","3v3"},mode,function(v)mode=v;slot=1;if refreshSizes then refreshSizes()end end)
 local sizeGrid=ordered(make("Frame",pages.Setup,{Size=UDim2.new(1,0,0,132),BackgroundTransparency=1}))
 local sizeButtons={};for i,id in C.SizeOrder do local d=C.Sizes[id]
  local b=button(sizeGrid,id,"",nil,62);b.Position=UDim2.new((i-1)%2*.5,0,0,math.floor((i-1)/2)*68);b.Size=UDim2.new(.5,-4,0,62);sizeButtons[id]=b
  bind(b.Activated,function()chosenSize=id;refreshSizes()end)
 end
 local sizeHint=caption(pages.Setup,"",36)
 local custom=ordered(make("Frame",pages.Setup,{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,Visible=false}));list(custom)
 local widthBox=entry(custom,"Width · 160–768 studs",tostring(map and map.Ground.Size.X or 320));local depthBox=entry(custom,"Depth · 160–768 studs",tostring(map and map.Ground.Size.Z or 256))
 ordered(button(pages.Setup,"CustomSize","Custom dimensions…",function()custom.Visible=not custom.Visible;if custom.Visible then chosenSize="Custom";refreshSizes()end end,30))
 refreshSizes=function()
  for id,b in sizeButtons do local d=C.Sizes[id];local dims=d[mode];b.Text=d.Name.."\n"..dims[1].." × "..dims[2].." studs";b.BackgroundColor3=id==chosenSize and P.Gold or P.Raised;b.TextColor3=id==chosenSize and P.Ink or P.Text end
  if C.Sizes[chosenSize]then local d=C.Sizes[chosenSize];widthBox.Text=tostring(d[mode][1]);depthBox.Text=tostring(d[mode][2]);sizeHint.Text=d.Description.." Applies when you create or resize."else sizeHint.Text="Custom dimensions. Existing maps are never resized just by choosing a preset."end
 end;refreshSizes()
 caption(pages.Setup,"2 / CHOOSE A BIOME",22)
 local biomeGrid=ordered(make("Frame",pages.Setup,{Size=UDim2.new(1,0,0,270),BackgroundTransparency=1}));local biomeButtons={}
 local biomeHint=caption(pages.Setup,C.Biomes[biome].Description,40)
 for i,id in C.BiomeOrder do local d=C.Biomes[id]
  local b=button(biomeGrid,id,"    "..d.Name,nil,48);b.TextSize=12;b.Position=UDim2.new((i-1)%2*.5,0,0,math.floor((i-1)/2)*54);b.Size=UDim2.new(.5,-4,0,48);biomeButtons[id]=b
  local swatch=make("Frame",b,{Position=UDim2.fromOffset(8,10),Size=UDim2.fromOffset(10,28),BackgroundColor3=d.Ground,BorderSizePixel=0});round(swatch,2)
  bind(b.Activated,function()biome=id;biomeHint.Text=d.Description;for key,x in biomeButtons do x.BackgroundColor3=key==biome and P.Edge or P.Raised end;refreshPalette(true);say(d.Name.." selected for new stamps. Apply below to recolour the existing map.")end)
  b.BackgroundColor3=id==biome and P.Edge or P.Raised
 end
 local starters=true;local farmCount=5
 local battlefieldSetup=ordered(make("Frame",pages.Setup,{Name="BattlefieldSetup74",Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1}));list(battlefieldSetup)
 local starterButton;starterButton=ordered(button(battlefieldSetup,"StarterMarkers","✓ Include Castles, spawns and starter fields",function()starters=not starters;starterButton.Text=(starters and"✓ "or"○ ").."Include Castles, spawns and starter fields"end))
 caption(battlefieldSetup,"Starting plots near each player",20);choice(battlefieldSetup,{4,5,6},5,function(v)farmCount=v end)
 ordered(button(pages.Setup,"CreateMap","Create my map  →",function()run("Create map",function()
  local m=E.create(nameBox.Text,mode,widthBox.Text,depthBox.Text,{Biome=biome,Starts=starters,Farms=starters and farmCount or nil});Selection:Set({m});camera(false)
  loaded(m);return "Canvas ready. Your previous canvas is in Recovery drafts. Lobby interactions are under Objects → Lobby."
 end)end,44,true))
 caption(pages.Setup,"YOUR CURRENT CANVAS",22)
 ordered(button(pages.Setup,"ApplyBiome","Apply selected biome to current map",function()run("Change biome",function()local m=working();E.preserve(m,"before_biome");E.applyBiome(m,biome);return "Biome applied. Object positions and gameplay markers are preserved."end)end))
 ordered(button(pages.Setup,"ResizeCanvas","Resize current canvas to selected size",function()run("Resize canvas",function()E.resize(working(),widthBox.Text,depthBox.Text);return "Canvas resized. Existing object positions are preserved; the previous version is in Recovery drafts."end)end))
 ordered(button(pages.Setup,"MissingStarts","Add missing Castles and spawns",function()run("Add missing starts",function()E.addMissingStarts(working());return "Missing starts added. Existing starts were not moved."end)end))
 ordered(button(pages.Setup,"StarterFarms","Add nearby and central Farm plots",function()run("Add Farm markers",function()local m=working();local n=E.addHomeFarms(m,farmCount);E.addCentralFarm(m);return n.." neutral plots added. Any player may claim them."end)end))
 cameraRow(pages.Setup)
 caption(pages.Setup,"The workshop never publishes. New canvases and overwritten maps keep recoverable copies. Studio Move / Rotate / Scale still work.",64)
 -- Shared placement controls.
 local function controls(parent,terrain)
  caption(parent,terrain and"PAINT & TERRAIN SETTINGS"or"OBJECT SETTINGS",22)
  if terrain then caption(parent,"Brush width",18);choice(parent,{4,8,16,24,40,64},brush,function(v)brush=v;if grid>v then grid=v;placementSettings.GridSpacing=v;savePlacementSettings()end;sync()end)end
  local f=ordered(make("Frame",parent,{Size=UDim2.new(1,0,0,34),BackgroundTransparency=1}))
  local minus=button(f,"Lower","−",function()height=math.max(0,height-4);sync()end);minus.Size=UDim2.new(.18,-3,1,0)
  local label=text(f,"Height","",12,34);label.Position=UDim2.new(.18,0,0,0);label.Size=UDim2.new(.64,-3,1,0)
  local plus=button(f,"Raise","+",function()height=math.min(64,height+4);sync()end);plus.Position=UDim2.new(.82,0,0,0);plus.Size=UDim2.new(.18,-3,1,0)
  f:SetAttribute("HeightControl",true)
  caption(parent,"Object scale",18);choice(parent,{"Small","Normal","Large"},"Normal",function(v)scale=v=="Small"and .75 or v=="Large"and 1.5 or 1;sync()end)
  local rotate=ordered(button(parent,"Rotate","Rotation 0° · R / click to turn",function()rotation=(rotation+(placementSettings.RotationSnap and placementSettings.RotationStep or 5))%360;sync()end,32));rotate:SetAttribute("RotationControl",true)
  caption(parent,"Mirror placement",18);choice(parent,{"Off","Across sides","Rotate 180°"},mirror,function(v)mirror=v;sync()end)
  return label
 end
 local advanced={};local optionButtons={}
 for _,name in {"Terrain","Objects"}do
  local frame=ordered(make("Frame",pages[name],{Name="ToolOptions",Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,Visible=false}));list(frame)
  local b=ordered(button(pages[name],"EditOptions","Brush options…",function()frame.Visible=not frame.Visible end,36))
  -- Place the collapsed opener before its contents, keeping the palette in view.
  b.LayoutOrder=frame.LayoutOrder;frame.LayoutOrder=b.LayoutOrder+1;order+=2
  advanced[name]=frame;optionButtons[name]=b
 end
 local lengthOptions
 local heightLabels={controls(advanced.Terrain,true),controls(advanced.Objects,false)}
 sync=function()
  if lengthOptions then lengthOptions.Visible=tool and C.Tools[tool]and C.Tools[tool].LengthBased75 or false end
  for _,label in heightLabels do label.Text="Elevation / rise: "..height.." studs"end
  for _,p in {advanced.Terrain,advanced.Objects}do for _,x in p:GetChildren()do if x:GetAttribute("RotationControl")then x.Text="Rotation "..rotation.."° · R / click to turn"end end end
  optionButtons.Terrain.Text="Brush "..brush.." · height "..height.." · "..rotation.."° · Edit options"
  optionButtons.Objects.Text="Scale "..scale.."× · "..rotation.."° · Edit options"
  activeLabel.Text=tool=="Path67"and"Path anchors · preview or paint when ready"or tool=="Erase"and"Eraser · click an object"or tool=="SampleHeight"and"Click ground to sample its height"or tool and(C.Tools[tool].Name.."  ·  "..rotation.."°")or"Select a brush or object"
  if tool and C.Tools[tool]and mirror~="Off"then activeLabel.Text..=" · MIRROR"end
 end;sync()
 caption(advanced.Terrain,"Brush shape",18);choice(advanced.Terrain,{"Circle","Square"},shape,function(v)shape=v;sync()end)
 caption(advanced.Terrain,"Raise / lower strength · studs per stroke",22);choice(advanced.Terrain,{1,2,4,8},strength,function(v)strength=v end)
 caption(advanced.Terrain,"Snap grid",18);choice(advanced.Terrain,{1,4,8,16},grid,function(v)grid=v;placementSettings.GridSpacing=v;savePlacementSettings()end)
 caption(advanced.Terrain,"Clearance under two-point bridges · studs",22);choice(advanced.Terrain,{0,5,8},boatClearance,function(v)boatClearance=v end)
 caption(advanced.Terrain,"Bridge options",20);choice(advanced.Terrain,{"Wood","Stone"},bridgeStyle,function(v)bridgeStyle=v end);choice(advanced.Terrain,{32,52,84},bridgeLength,function(v)bridgeLength=v end)
 ordered(button(advanced.Terrain,"SampleHeight","Pick height from the map",function()stop();tool="SampleHeight";plugin:Activate(true);sync();say("Click ground or a plateau to copy its elevation to the Land brush.")end,34))
 caption(advanced.Terrain,"Boats on this map",20);choice(advanced.Terrain,{"Auto","Off"},map and map:GetAttribute("RTS_NavalMode59")or"Auto",function(v)run("Set naval access",function()local m=working();m:SetAttribute("RTS_NavalMode59",v);E.touch(m);return v=="Auto"and"Water enables boats. Landing markers are optional."or"Boat recruitment disabled for this map."end)end)
 caption(advanced.Objects,"Asset variant",18);choice(advanced.Objects,{1,2,3},variant,function(v)variant=v;sync()end)
 lengthOptions=ordered(make("Frame",advanced.Objects,{Name="CoastalLength75",Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,Visible=false}));list(lengthOptions)
 caption(lengthOptions,"Pier / wooden bridge length · studs",22)
 choice(lengthOptions,{16,24,36,52,72,84},bridgeLength,function(v)bridgeLength=v;sync();refreshPalette(true)end)
 caption(pages.Terrain,"TERRAIN LIBRARY",22)
 choice(pages.Terrain,{"Sculpt","Ground","Liquids","Mountains","Relief","Coastal"},terrainGroup,function(v)terrainGroup=v;table.clear(palettePages);refreshPalette(true)end)
 choice(pages.Terrain,{"All","Favourites","Recent"},terrainBrowse,function(v)terrainBrowse=v;table.clear(palettePages);refreshPalette(true)end,"TerrainBrowse75")
 caption(pages.Terrain,"Drag to paint. Two-point Bridges and Ramps set their own length and angle. Green fits; red explains blocked placement.",48)
 local terrainSearch=ordered(make("TextBox",pages.Terrain,{Name="TerrainSearch",PlaceholderText="Search this terrain group…",Text="",ClearTextOnFocus=false,Font=Enum.Font.BuilderSansMedium,TextSize=12,TextColor3=P.Text,PlaceholderColor3=P.Muted,BackgroundColor3=P.Panel,BorderSizePixel=0,Size=UDim2.new(1,0,0,36)}));round(terrainSearch)
 local reliefVariants=ordered(make("Frame",pages.Terrain,{Name="MountainVariants72",AutomaticSize=Enum.AutomaticSize.Y,Size=UDim2.new(1,0,0,0),BackgroundTransparency=1}));list(reliefVariants)
 caption(reliefVariants,"Mountain collection",20)
 choice(reliefVariants,{"Original","New styles","All"},mountainBrowse,function(v)mountainBrowse=v;table.clear(palettePages);refreshPalette(true)end)
 caption(reliefVariants,"Shape variant",20)
 choice(reliefVariants,{1,2,3},variant,function(v)variant=v;sync()end)
 local terrainGrid=ordered(make("Frame",pages.Terrain,{Size=UDim2.new(1,0,0,0),BackgroundTransparency=1}));terrainGrid:SetAttribute("Palette",true)
 caption(pages.Objects,"FIND SOMETHING TO PLACE",22)
 local search=ordered(make("TextBox",pages.Objects,{Name="Search",PlaceholderText="Search ruins, trees, fields…",Text="",ClearTextOnFocus=false,Font=Enum.Font.BuilderSansMedium,TextSize=12,TextColor3=P.Text,PlaceholderColor3=P.Muted,BackgroundColor3=P.Panel,BorderSizePixel=0,Size=UDim2.new(1,0,0,38)}));round(search)
 local categoryButtons=choice(pages.Objects,C.Categories,"Nature",function(v)objectCategory=v;search.Text="";table.clear(palettePages);refreshPalette(true)end)
 choice(pages.Objects,{"All","Favourites","Recent"},objectBrowse,function(v)objectBrowse=v;table.clear(palettePages);refreshPalette(true)end,"ObjectBrowse75")
 caption(pages.Objects,"Theme · within the selected category",20)
 choice(pages.Objects,{"All themes","Pirate","Coastal","Tropical","Ruins"},themeFilter,function(v)themeFilter=v;table.clear(palettePages);refreshPalette(true)end)
 local slotCaption=caption(pages.Objects,"Player slot for Castles, spawns and home plots",20)
 local slotButtons=choice(pages.Objects,{1,2,3,4,5,6},1,function(v)slot=v end)
 local slotRow=slotButtons[1].Parent
 local farmExpanded=false
 local farmToggle
 farmToggle=ordered(button(pages.Objects,"FarmOptions69","Farm options · size & appearance  +",function()farmExpanded=not farmExpanded;refreshPalette(false)end,34))
 local farmControls=ordered(make("Frame",pages.Objects,{Name="FarmPlotSizes68",Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,Visible=false}));list(farmControls,5)
 caption(farmControls,"FARM PLOT SIZE",20)
 choice(farmControls,FarmSizes.Order,placementSettings.FarmPlotSize,function(v)
  placementSettings.FarmPlotSize=v;savePlacementSettings();sync();refreshPalette(true)
  say(v.." Farm plot · "..FarmSizes.Widths[v].."×"..FarmSizes.Widths[v].." studs. Same Farm cost, income and upgrades; only the footprint and model are smaller.")
 end,"FarmPlotSize68")
 caption(farmControls,"Small 8×8 · Medium 11×11 · Normal 14×14. Every size builds a normal Farm with the same income and upgrades.",42)
 caption(farmControls,"FARM APPEARANCE · cosmetic",20)
 choice(farmControls,FarmSizes.Styles,placementSettings.FarmStyle69,function(v)
  placementSettings.FarmStyle69=v;savePlacementSettings();refreshPalette(true)
  say(v.." Farm appearance. Same cost, income and upgrades for every style.")
 end,"FarmStyle69")
 ordered(button(farmControls,"ResizeFarmPlots68","Apply size & look to selected Farm plots",function()
  run("Set Farm plot options",function()
   local m=working();local n=E.resizeFarmPlots(m,Selection:Get(),placementSettings.FarmPlotSize);E.styleFarmPlots(m,Selection:Get(),placementSettings.FarmStyle69)
   return n.." Farm plot(s): "..placementSettings.FarmPlotSize.." · "..placementSettings.FarmStyle69..". Income and upgrades are unchanged."
  end)
 end,34))
 caption(advanced.Objects,"Snap grid",18);choice(advanced.Objects,{1,4,8,16},grid,function(v)grid=v;placementSettings.GridSpacing=v;savePlacementSettings()end)
 caption(advanced.Objects,"Forest density",18);choice(advanced.Objects,{"Sparse","Normal","Dense"},"Normal",function(v)density=v=="Sparse"and 3 or v=="Dense"and 8 or 5 end)
 local objectGrid=ordered(make("Frame",pages.Objects,{Size=UDim2.new(1,0,0,0),BackgroundTransparency=1}));objectGrid:SetAttribute("Palette",true)
 local function activate(id)
  local ok,err=pcall(working);if not ok then say(err,true);return end
  stop();tool=id;local def=C.Tools[id];if id=="FarmPlot"or id=="CentralFarm"then farmExpanded=true end
  local at=table.find(recent,id);if at then table.remove(recent,at)end;table.insert(recent,1,id);while #recent>12 do table.remove(recent)end;pcall(function()plugin:SetSetting("IronvaleRecent63",recent)end);if (def.Height or 0)>0 then height=def.Height end;plugin:Activate(true)
  ghost=make("BoxHandleAdornment",game:GetService("CoreGui"),{Name="Ironvale57Brush",Adornee=working().Ground,Size=Vector3.new(brush,.25,brush),AlwaysOnTop=true,ZIndex=5,Transparency=.65,Color3=P.Green})
  sync();refreshPalette(false);say(def.Description)
 end
 ordered(button(advanced.Objects,"Eyedropper","Eyedropper · copy an object or material",function()stop();tool="Eyedropper";plugin:Activate(true);say("Click a stamped object or painted surface to reuse it. X cancels.")end,38))
 local function thumbnail(parent,id)
  local vp=make("ViewportFrame",parent,{Name="Preview",Position=UDim2.fromOffset(4,4),Size=UDim2.new(1,-8,0,parent.Size.Y.Offset-46),BackgroundColor3=P.Ink,BackgroundTransparency=.2,BorderSizePixel=0,Ambient=Color3.fromRGB(190,197,188),LightColor=Color3.fromRGB(255,241,213),LightDirection=Vector3.new(-.7,-1,-.8),Active=false})
  round(vp,4)
  local model=E.preview(id,biome,{Height=C.Tools[id].Height,Style=bridgeStyle,Length=C.Tools[id].LengthBased75 and bridgeLength or nil,FarmPlotSize=placementSettings.FarmPlotSize,FarmStyle69=placementSettings.FarmStyle69,Variant=variant});model.Parent=vp
  local box,sz=model:GetBoundingBox();local cam=Instance.new("Camera");cam.FieldOfView=32;cam.Parent=vp;vp.CurrentCamera=cam
  local orientation=CFrame.lookAt(Vector3.new(1,.82,-1),Vector3.zero)
  local function fit()
   if not vp.Parent then return end
   local aspect=math.max(.7,vp.AbsoluteSize.X/math.max(1,vp.AbsoluteSize.Y));local tangent=math.tan(math.rad(cam.FieldOfView/2));local distance=1
   for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do
    local q=orientation:VectorToObjectSpace(box:VectorToWorldSpace(Vector3.new(x*sz.X,y*sz.Y,z*sz.Z)/2))
    distance=math.max(distance,math.abs(q.X)/(tangent*aspect)+q.Z,math.abs(q.Y)/tangent+q.Z)
   end end end
   local direction=Vector3.new(1,.82,-1).Unit
   cam.CFrame=CFrame.lookAt(box.Position+direction*(distance*1.13+.1),box.Position)
  end
  bind(vp:GetPropertyChangedSignal("AbsoluteSize"),fit);fit()
  local solid=false;for _,p in model:GetDescendants()do if p:IsA("BasePart")and p.CanCollide then solid=true;break end end
  local def=C.Tools[id]
  local role=def.Category=="Gameplay"and"GAMEPLAY"or def.Paint and"BRUSH"or solid and"SOLID"or"DETAIL"
  return string.format("%.0f × %.0f · %s",sz.X,sz.Z,role)
 end
 local function resetLibraryFilters75()
  terrainBrowse="All";objectBrowse="All";themeFilter="All themes";mountainBrowse="All"
  terrainSearch.Text="";search.Text="";table.clear(palettePages)
  for _,groups in choiceGroups do for _,buttons in groups do
   local selected=buttons["All themes"]and"All themes"or buttons.All and"All"
   if selected then for key,b in buttons do b.BackgroundColor3=key==selected and P.Gold or P.Raised;b.TextColor3=key==selected and P.Ink or P.Text end end
  end end
  refreshPalette(true);say("All library filters cleared. Objects are preserved.")
 end
 ordered(button(pages.Terrain,"ResetLibraryFilters75","Show all · clear library filters",resetLibraryFilters75,32))
 ordered(button(pages.Objects,"ResetLibraryFilters75","Show all · clear library filters",resetLibraryFilters75,32))
 local function fillPalette(parent,cards,ids,rebuild)
  if rebuild then
   for _,x in parent:GetChildren()do x:Destroy()end;table.clear(cards)
   if #ids==0 then
    local empty=text(parent,"EmptyFilter","No items match these filters. Your objects have not been removed.",12,48,P.Muted);empty.Position=UDim2.fromOffset(0,0)
    local reset=button(parent,"ClearEmptyFilter","Show all · clear filters",resetLibraryFilters75,36);reset.Position=UDim2.fromOffset(0,52)
    parent.Size=UDim2.new(1,0,0,94);return
   end
   local pageSize=parent==objectGrid and objectCategory=="Creations"and 8 or 16
   local page=math.clamp(palettePages[parent]or 1,1,math.max(1,math.ceil(#ids/pageSize)));palettePages[parent]=page
   local visible={};for i=(page-1)*pageSize+1,math.min(#ids,page*pageSize)do visible[#visible+1]=ids[i]end
   local creationCards=parent==objectGrid and objectCategory=="Creations";local cardHeight=creationCards and 142 or 120;local rowHeight=cardHeight+7
   for i,id in visible do
    local def=C.Tools[id];local b=button(parent,id,"",function()activate(id)end,cardHeight);b.Size=UDim2.new(.5,-4,0,cardHeight);b.Position=UDim2.new((i-1)%2*.5,0,0,math.floor((i-1)/2)*rowHeight)
    local previewOK,metadata=pcall(thumbnail,b,id)
    if not previewOK then
     metadata="Preview unavailable · still in library"
     local placeholder=text(b,"PreviewUnavailable","Preview unavailable",11,50,P.Muted);placeholder.Position=UDim2.fromOffset(5,8);placeholder.Size=UDim2.new(1,-10,0,50)
    end
    local star=button(b,"Favourite",favourites[id]and"★"or"☆",nil,24);star.Size=UDim2.fromOffset(26,26);star.Position=UDim2.new(1,-29,0,3);star.TextSize=17;star.ZIndex=b.ZIndex+3
    bind(star.Activated,function()favourites[id]=not favourites[id]or nil;pcall(function()plugin:SetSetting("IronvaleFavourites63",favourites)end);star.Text=favourites[id]and"★"or"☆"end)
    local label=text(b,"Name",def.Name,12,23);label.Position=UDim2.new(0,5,1,-41);label.Size=UDim2.new(1,-10,0,23);label.TextXAlignment=Enum.TextXAlignment.Center
    local detail=text(b,"Footprint",metadata,10,16,P.Muted);detail.Position=UDim2.new(0,5,1,-18);detail.Size=UDim2.new(1,-10,0,16);detail.TextXAlignment=Enum.TextXAlignment.Center;cards[id]=b
   end
   local rows=math.ceil(#visible/2)*rowHeight
   if #ids>pageSize then
    local prev=button(parent,"PreviousPage","‹ Previous",function()palettePages[parent]=math.max(1,page-1);refreshPalette(true)end,32);prev.Position=UDim2.fromOffset(0,rows);prev.Size=UDim2.new(.5,-4,0,32)
    local more=button(parent,"NextPage","Next › "..page.."/"..math.ceil(#ids/pageSize),function()palettePages[parent]=math.min(math.ceil(#ids/pageSize),page+1);refreshPalette(true)end,32);more.Position=UDim2.new(.5,0,0,rows);more.Size=UDim2.new(.5,-4,0,32)
    rows+=38
   end
   parent.Size=UDim2.new(1,0,0,rows)
  end
  for id,b in cards do b.BackgroundColor3=id==tool and P.Edge or P.Panel end
 end
 refreshPalette=function(rebuild)
  reliefVariants.Visible=terrainGroup=="Mountains"
  local terrain,objects={},{};local query=search.Text:lower()
  slotCaption.Visible=E.sceneMode()=="Battlefield"and(objectCategory=="Gameplay"or query~="");slotRow.Visible=slotCaption.Visible
   farmToggle.Visible=E.sceneMode()=="Battlefield"and(objectCategory=="Gameplay"or tool=="FarmPlot"or tool=="CentralFarm")
   farmControls.Visible=farmToggle.Visible and farmExpanded
   farmToggle.Text="Farm options · "..placementSettings.FarmPlotSize.." · "..placementSettings.FarmStyle69..(farmExpanded and"  −"or"  +")
  for _,id in C.Order do local d=C.Tools[id]
   if not d then continue end
   if not E.available(id)then continue end
   local text=(d.Name.." "..d.Description):lower()
   local themed=themeFilter=="All themes"or table.find(d.ThemeTags75 or{},themeFilter)or(themeFilter=="Ruins"and d.Category=="Ruins")or text:find(themeFilter:lower(),1,true)
   local found=themed and(query==""or text:find(query,1,true))
   if d.Category=="Terrain"then
    local liquid=id=="Water"or(C.SurfaceStyles[id]and C.SurfaceStyles[id].Liquid)
    local ground=id=="Road"or id=="Beach"or id=="Snow"or id=="Mud"or(C.SurfaceStyles[id]and not liquid)
    local sculpt=id=="Land"or id=="Raise"or id=="Lower"or id=="Smooth"
    local mountain=C.MountainStyles72[id]or table.find({"Mountain","Ridge","Plateau","AlpinePeak","BasaltSpire","SandstoneMesa","CragRidge","TerracedHill","CoastalCliff","Volcano","Dune","GraniteTor","SplitRidge"},id)
    local group=d.TerrainGroup75 or mountain and"Mountains"or liquid and"Liquids"or ground and"Ground"or(sculpt or id=="BlendGround")and"Sculpt"or"Relief"
    local inBrowse=terrainBrowse=="All"or(terrainBrowse=="Favourites"and favourites[id])or(terrainBrowse=="Recent"and table.find(recent,id))
    local mountainVisible=group~="Mountains"or mountainBrowse=="All"or(mountainBrowse=="New styles"and C.MountainStyles72[id])or(mountainBrowse=="Original"and not C.MountainStyles72[id])
    if inBrowse and mountainVisible and group==terrainGroup and(terrainSearch.Text==""or(d.Name.." "..d.Description):lower():find(terrainSearch.Text:lower(),1,true))then terrain[#terrain+1]=id end
   elseif found and((objectBrowse=="Favourites"and favourites[id])or(objectBrowse=="Recent"and table.find(recent,id))or(objectBrowse=="All"and(query~=""or d.Category==objectCategory)))then objects[#objects+1]=id end
  end
  if objectBrowse=="Recent"then table.sort(objects,function(a,b)return(table.find(recent,a)or 99)<(table.find(recent,b)or 99)end)end
  fillPalette(terrainGrid,terrainCards,terrain,rebuild);fillPalette(objectGrid,objectCards,objects,rebuild)
 end
 bind(terrainSearch:GetPropertyChangedSignal("Text"),function()table.clear(palettePages);refreshPalette(true)end)
 local searchSerial=0;bind(search:GetPropertyChangedSignal("Text"),function()searchSerial+=1;local serial=searchSerial;table.clear(palettePages);task.delay(.12,function()if not disposed and serial==searchSerial then refreshPalette(true)end end)end)
 local utility=ordered(make("Frame",pages.Objects,{Size=UDim2.new(1,0,0,38),BackgroundTransparency=1}));local erase=button(utility,"Erase","Erase object",nil,38);erase.Size=UDim2.new(.5,-4,1,0)
 local selectButton=button(utility,"StudioSelect","Move / select",stop,38);selectButton.Position=UDim2.new(.5,0,0,0);selectButton.Size=UDim2.new(.5,-4,1,0)
 bind(erase.Activated,function()stop();tool="Erase";plugin:Activate(true);activeLabel.Text="Eraser · click an object";say("Erases the complete stamped object. Ctrl+Z restores it. The base ground and map boundaries are protected.")end)
 caption(pages.Objects,"Scenery is neutral decoration. A ruined tower, cottage or lookout grants no combat, vision or income. Real Castles and resource sites are under Gameplay.",70)
 -- Direct editing supplements the normal Studio gizmos.

 local settingsPanel=ordered(make("Frame",pages.Edit,{Name="CreativeSettings",Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1}));list(settingsPanel);settingsPanel.Visible=false
 local settingsToggle=ordered(button(pages.Edit,"OpenPlacementSettings","Placement & grid settings…",function()settingsPanel.Visible=not settingsPanel.Visible end,38));settingsToggle.LayoutOrder=settingsPanel.LayoutOrder;settingsPanel.LayoutOrder+=1
 caption(settingsPanel,"PLACEMENT SETTINGS",22)
 local function settingToggle(key,label)
  local b
  b=ordered(button(settingsPanel,key,label..": "..(placementSettings[key]and"ON"or"OFF"),function()
   placementSettings[key]=not placementSettings[key];savePlacementSettings();b.Text=label..": "..(placementSettings[key]and"ON"or"OFF")
  end,32));return b
 end
 settingToggle("GridVisible","Visible grid");settingToggle("SnapGrid","Snap to grid");settingToggle("SurfaceSnap","Snap to surfaces");settingToggle("AllowOverlap","Allow scenery overlap")
 settingToggle("NaturalVariation","Natural rotation variation");settingToggle("RotationSnap","Rotation snapping");settingToggle("HeightSnap","Snap height");settingToggle("SurfaceAlign","Align to surface slope")
 settingToggle("EdgeSnap","Snap scenery edges");settingToggle("ScaleVariation","Natural scale variation");settingToggle("FullPreview","Full object preview")
 caption(settingsPanel,"Grid plane",18);choice(settingsPanel,{"Ground","Surface","Height"},placementSettings.GridPlane,function(v)placementSettings.GridPlane=v;savePlacementSettings()end)
 caption(settingsPanel,"Grid spacing",18);choice(settingsPanel,{1,4,8,16},grid,function(v)grid=v;placementSettings.GridSpacing=v;savePlacementSettings()end)
 caption(settingsPanel,"Rotation increment",18);choice(settingsPanel,{5,15,45,90},placementSettings.RotationStep,function(v)placementSettings.RotationStep=v;savePlacementSettings()end)
 local function numberSetting(key,label,min,max)
  local box=entry(settingsPanel,label,tostring(placementSettings[key]))
  bind(box.FocusLost,function()local v=tonumber(box.Text);if v and v==v then placementSettings[key]=math.clamp(v,min,max);savePlacementSettings()end;box.Text=tostring(placementSettings[key])end)
 end
 local numericRotation=entry(settingsPanel,"Exact rotation · degrees",tostring(rotation))
 bind(numericRotation.FocusLost,function()local n=tonumber(numericRotation.Text);if n and n==n then rotation=n%360;sync()end;numericRotation.Text=tostring(rotation)end)
 numberSetting("EdgeDistance","Edge snap distance",.25,8)
 numberSetting("ScaleJitter","Scale variation · 0–0.35",0,.35)
 numberSetting("VerticalOffset","Vertical offset · studs",-64,128)
 numberSetting("PlacementHeight","Free placement height · above map ground",-32,128)
 numberSetting("HeightStep","Height snap increment",.1,16)
 caption(settingsPanel,"Liquid layer controls",20)
 local layerName=entry(settingsPanel,"Layer name",placementSettings.LiquidLayerName)
 bind(layerName.FocusLost,function()placementSettings.LiquidLayerName=layerName.Text:sub(1,32);savePlacementSettings()end)
 caption(settingsPanel,"Repaint selected liquid as",18)
 for _,row in {{"Water","RiverWater","LakeWater"},{"ShallowWater","CoastalWater","MuddyWater"},{"SwampWater","IcyWater","Lava"}}do
  choice(settingsPanel,row,placementSettings.LiquidRepaintStyle,function(v)placementSettings.LiquidRepaintStyle=v;savePlacementSettings()end,"LiquidRepaint67")
 end
 caption(settingsPanel,"Liquid surface mode",18);choice(settingsPanel,{"Surface","Absolute"},placementSettings.LiquidMode,function(v)placementSettings.LiquidMode=v;savePlacementSettings()end)
 numberSetting("LiquidHeight","Absolute liquid height · above map ground",-16,128)
 numberSetting("LiquidDepth","Liquid layer depth",.1,16)
 caption(settingsPanel,"Surface: liquid sits on the pointed-at surface. Absolute: use the height above. Liquids keep the terrain underneath. Boats need at least1.5 studs of liquid depth and clear hull space. Disable surface snap and grid snap for free scenery placement.",92)
 ordered(button(settingsPanel,"DepthSelected","Apply depth to selected liquid layer",function()run("Liquid depth",function()return E.liquidDepth(working(),Selection:Get(),placementSettings.LiquidDepth).." liquid tiles changed."end)end))
 ordered(button(settingsPanel,"RepaintLiquid","Repaint selected liquid layer",function()local chosen=placementSettings.LiquidRepaintStyle;run("Liquid material",function()return E.recolourLiquid(working(),Selection:Get(),chosen).." liquid tiles repainted."end)end))


 local clipboard,clipboardMap;local hiddenParts={}
 local function showHidden()for p,value in hiddenParts do if p.Parent then p.LocalTransparencyModifier=value end end;table.clear(hiddenParts)end
 local function localHide(roots)
  for _,root in roots do for _,p in root:IsA("BasePart")and{root}or root:GetDescendants()do
   if p:IsA("BasePart")then if hiddenParts[p]==nil then hiddenParts[p]=p.LocalTransparencyModifier end;p.LocalTransparencyModifier=1 end
  end end
 end
 local refreshBrowser
 do
  local function pair(parent,a,b)
   local frame=ordered(make("Frame",parent,{Size=UDim2.new(1,0,0,34),BackgroundTransparency=1}))
   local x=button(frame,a[1],a[2],a[3],34);x.Size=UDim2.new(.5,-4,1,0)
   local y=button(frame,b[1],b[2],b[3],34);y.Position=UDim2.new(.5,0,0,0);y.Size=UDim2.new(.5,-4,1,0)
  end
  local function fold(id,label,open)
   local body;local toggle=ordered(button(pages.Edit,id,label..(open and"  −"or"  +"),function()body.Visible=not body.Visible end,34))
   body=ordered(make("Frame",pages.Edit,{Name=id.."Body",Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,Visible=open==true}));list(body)
   bind(body:GetPropertyChangedSignal("Visible"),function()toggle.Text=label..(body.Visible and"  −"or"  +")end)
   return body
  end
  caption(pages.Edit,"SELECT & ADJUST",22)
  local selectedInfo=caption(pages.Edit,"Select objects in the viewport, Explorer or object list.",52)
  local editStep=4;local pivotMode="Group";local alignAxis="X"
  caption(pages.Edit,"Move step · studs",18);choice(pages.Edit,{1,4,8,16},editStep,function(v)editStep=v end,"ArrangeMoveStep66")
  caption(pages.Edit,"Rotate / scale around",18);choice(pages.Edit,{"Group","Individual"},pivotMode,function(v)pivotMode=v end)
  local function change(name,action,value)
   run(name,function()return E.transform(working(),Selection:Get(),action,value,{Pivot=pivotMode}).." object(s) adjusted."end)
  end
  local nudges=ordered(make("Frame",pages.Edit,{Size=UDim2.new(1,0,0,78),BackgroundTransparency=1}))
  for i,d in {{"West",Vector3.new(-1,0,0)},{"North",Vector3.new(0,0,-1)},{"East",Vector3.new(1,0,0)},{"South",Vector3.new(0,0,1)},{"Up",Vector3.new(0,1,0)},{"Down",Vector3.new(0,-1,0)}}do
   local b=button(nudges,d[1],d[1],function()change("Nudge selection","Move",d[2]*editStep)end,34);b.Size=UDim2.new(1/3,-4,0,34);b.Position=UDim2.new((i-1)%3/3,0,0,math.floor((i-1)/3)*40)
  end
  pair(pages.Edit,{"RotateLeft","Rotate − step",function()change("Rotate selection","Rotate",-placementSettings.RotationStep)end},{"RotateRight","Rotate + step",function()change("Rotate selection","Rotate",placementSettings.RotationStep)end})
  pair(pages.Edit,{"Smaller","Smaller −10%",function()change("Scale selection","Scale",.9)end},{"Larger","Larger +10%",function()change("Scale selection","Scale",1.1)end})
  pair(pages.Edit,{"GroundSelection","Ground selection",function()change("Ground selection","Ground")end},{"DuplicateSelection","Duplicate",function()
   run("Duplicate selection",function()local copies=E.duplicate(working(),Selection:Get(),Vector3.new(editStep*2,0,editStep*2));Selection:Set(copies);return #copies.." copies selected."end)
  end})
  local precise=fold("PreciseTransform","Precise position & label",false)
  caption(precise,"Coordinates use the selection centre, relative to your map centre and ground surface. Apply moves the selection together.",58)
  local xyz=ordered(make("Frame",precise,{Size=UDim2.new(1,0,0,34),BackgroundTransparency=1}));local coords={}
  for i,key in {"X","Y","Z"}do
   local box=make("TextBox",xyz,{Name="Selection"..key,Text="0",PlaceholderText=key,ClearTextOnFocus=false,Font=Enum.Font.BuilderSansMedium,TextSize=12,TextColor3=P.Text,BackgroundColor3=P.Panel,BorderSizePixel=0,Size=UDim2.new(1/3,-5,1,0),Position=UDim2.new((i-1)/3,0,0,0)});round(box);coords[key]=box
  end
  ordered(button(precise,"ApplyPosition","Apply X / Y / Z",function()
   local x,y,z=tonumber(coords.X.Text),tonumber(coords.Y.Text),tonumber(coords.Z.Text)
   if not x or not y or not z or x~=x or y~=y or z~=z or math.max(math.abs(x),math.abs(y),math.abs(z))>10000 then say("Enter finite X, Y and Z coordinates.",true);return end
   run("Precise position",function()local m=working();local info=E.selectionInfo(m,Selection:Get());assert(info.Count>0,"Select objects first.");local g=m.Ground
    return E.transform(m,Selection:Get(),"Move",g.Position+Vector3.new(x,g.Size.Y/2+y,z)-info.Center,{Pivot=pivotMode}).." objects positioned."
   end)
  end,32))
  local label=entry(precise,"Object label · single selection","")
  ordered(button(precise,"ApplyLabel","Apply label",function()run("Label object",function()return "Label: "..E.label(working(),Selection:Get(),label.Text)end)end,32))
  local arrange=fold("ArrangeSelection","Align & space scenery",false)
  caption(arrange,"X = west/east · Z = north/south · Y = height. Alignment uses outer edges; spacing keeps the end objects in place. Gameplay markers keep their own placement rules.",78)
  choice(arrange,{"X","Z","Y"},alignAxis,function(v)alignAxis=v end)
  local alignment=ordered(make("Frame",arrange,{Size=UDim2.new(1,0,0,34),BackgroundTransparency=1}))
  for i,pairing in {{"Min","Low edge"},{"Center","Centres"},{"Max","High edge"}}do
   local b=button(alignment,pairing[1],pairing[2],function()run("Align selection",function()return E.align(working(),Selection:Get(),alignAxis,pairing[1]).." objects aligned."end)end,34)
   b.Size=UDim2.new(1/3,-4,1,0);b.Position=UDim2.new((i-1)/3,0,0,0)
  end
  ordered(button(arrange,"EqualSpacing","Equal gaps · three or more objects",function()
   run("Space selection",function()local n,gap=E.distribute(working(),Selection:Get(),alignAxis);return string.format("%d objects spaced · %.2f-stud gaps.",n,gap)end)
  end,34))
  local sets=fold("SelectionSets","Named selection sets",false)
  caption(sets,"Save a selection for a forest, ruin or decoration cluster. Objects keep their hierarchy and can still be edited separately. Copies get independent sets.",62)
  local setName=entry(sets,"Set name","Scenery cluster")
  ordered(button(sets,"CreateSelectionSet","Make set from selection",function()run("Create selection set",function()return E.selectionSet(working(),Selection:Get(),setName.Text).." objects in this set."end)end,34))
  pair(sets,{"SelectWholeSet","Select whole set",function()local ok,result=pcall(function()return E.selectSet(working(),Selection:Get())end);if ok then stop();Selection:Set(result);say(#result.." set members selected.")else say(result,true)end end},
   {"RemoveFromSet","Remove from set",function()run("Remove from selection set",function()return E.clearSet(working(),Selection:Get()).." objects removed from their set."end)end})
  local clipboardBody=fold("ClipboardTools","Copy, visibility & protection",false)
  pair(clipboardBody,{"CopySelection","Copy",function()
   local ok,result=pcall(function()return E.copy(working(),Selection:Get())end)
   if ok then if clipboard then for _,x in clipboard do x:Destroy()end end;clipboard=result;clipboardMap=working();say(#result.." objects copied.")else say(result,true)end
  end},{"PasteSelection","Paste",function()run("Paste objects",function()
   assert(working()==clipboardMap,"Copy from your current map first.");local added=E.paste(working(),clipboard,Vector3.new(editStep*2,0,editStep*2));Selection:Set(added);return #added.." objects pasted."
  end)end})
  pair(clipboardBody,{"HideSelection","Hide · local only",function()local ok,err=pcall(function()localHide(E.selection(working(),Selection:Get()))end);say(ok and"Hidden only in your editor. Show all restores visibility."or err,not ok)end},
   {"IsolateSelection","Isolate selection",function()
    local ok,err=pcall(function()showHidden();local m=working();local keep={};for _,x in E.selection(m,Selection:Get())do keep[x]=true end
     local others={};for _,x in E.objects(m)do if x.Category~="Markers"and not keep[x.Object]then others[#others+1]=x.Object end end;localHide(others)
    end);if not ok then say(err,true)end
   end})
  ordered(button(clipboardBody,"ShowHidden","Show all locally hidden objects",showHidden,32))
  pair(clipboardBody,{"LockSelection","Lock",function()run("Lock selection",function()return E.lock(working(),Selection:Get(),true).." objects locked."end)end},
   {"UnlockSelection","Unlock",function()run("Unlock selection",function()return E.lock(working(),Selection:Get(),false).." objects unlocked."end)end})
  ordered(button(clipboardBody,"RemoveSelection","Remove selected objects · Undo available",function()run("Remove selection",function()
   local m=working();local roots=E.selection(m,Selection:Get());assert(#roots>0,"Select objects first.")
   for _,o in roots do assert(not o:GetAttribute("RTS_EditorLocked59"),"Unlock the selection first.")end
   for _,o in roots do E.erase(m,o)end;Selection:Set({});return #roots.." objects removed."
  end)end,34))
  local browser=fold("ObjectBrowser","Find objects in this map",false)
  caption(browser,"Click to select. Ctrl-click adds or removes an object. The list only shows your current canvas. Locked objects can be found here.",58)
  local query=entry(browser,"Find by name, tool or set","");local filter="All";local pageIndex=1
  choice(browser,{"All","Scenery","Liquids","Markers"},filter,function(v)filter=v;pageIndex=1;refreshBrowser()end)
  local listFrame=ordered(make("Frame",browser,{Name="ObjectList",Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1}));list(listFrame,5)
  local countText=caption(browser,"",22)
  local items={};local pageCount=1
  refreshBrowser=function()
   if not browser.Visible then return end
   for _,x in listFrame:GetChildren()do if x:IsA("GuiObject")then x:Destroy()end end
   local m=E.working();items=m and E.objects(m,query.Text,filter)or{};pageCount=math.max(1,math.ceil(#items/10));pageIndex=math.clamp(pageIndex,1,pageCount)
   countText.Text=string.format("%d found · page %d / %d",#items,pageIndex,pageCount)
   local selected={};for _,o in m and E.selection(m,Selection:Get())or{}do selected[o]=true end
   for i=(pageIndex-1)*10+1,math.min(#items,pageIndex*10)do local item=items[i]
    local at=(item.Object:IsA("Model")and item.Object:GetPivot().Position or item.Object.Position)-m.Ground.Position
    local copy=(selected[item.Object]and"✓ "or"")..item.Label..(item.Locked and" [locked]"or"").."\n"..item.Category..string.format(" · X %.0f, Z %.0f",at.X,at.Z)..(item.Set and" · "..item.Set or"")
    local b=button(listFrame,"Object_"..i,copy,function()
     if not item.Object:IsDescendantOf(working())then refreshBrowser();return end
     stop();local add=Input:IsKeyDown(Enum.KeyCode.LeftControl)or Input:IsKeyDown(Enum.KeyCode.RightControl);local selection=add and E.selection(working(),Selection:Get())or{}
     local found=table.find(selection,item.Object);if found then table.remove(selection,found)else selection[#selection+1]=item.Object end;Selection:Set(selection)
    end,46);b.TextSize=11;b.TextXAlignment=Enum.TextXAlignment.Left;b.BackgroundColor3=selected[item.Object]and P.Edge or P.Raised;make("UIPadding",b,{PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,8)})
   end
   if #items==0 then text(listFrame,"NoObjects","No matching objects. Painted ground stays in the terrain tools.",11,40,P.Muted)end
  end
  pair(browser,{"PreviousObjects","← Previous",function()pageIndex=math.max(1,pageIndex-1);refreshBrowser()end},{"NextObjects","Next →",function()pageIndex=math.min(pageCount,pageIndex+1);refreshBrowser()end})
  ordered(button(browser,"RefreshObjects","Refresh object list",refreshBrowser,30))
  bind(query:GetPropertyChangedSignal("Text"),function()pageIndex=1;refreshBrowser()end);bind(browser:GetPropertyChangedSignal("Visible"),refreshBrowser)
  local farms=fold("FarmLabels","Farm layout labels",false)
  caption(farms,"All empty plots are open to all players. Home labels are optional layout hints and never reserve a plot.",58)
  local homeSlot=1;choice(farms,{1,2,3,4,5,6},homeSlot,function(v)homeSlot=v end)
  ordered(button(farms,"AssignHome","Label plots near this player",function()run("Assign home Farms",function()return E.assignFarm(working(),Selection:Get(),homeSlot,false).." shared Farm labels set."end)end,34))
  ordered(button(farms,"AssignCentral","Clear optional home labels",function()run("Clear Farm labels",function()return E.assignFarm(working(),Selection:Get(),homeSlot,true).." Farm plots keep ordinary neutral access."end)end,34))
  cameraRow(pages.Edit)
  refreshSelection=function(geometryOnly)
   local m=E.working();if not m then selectedInfo.Text="Create or open your map first.";return end
   local info=E.selectionInfo(m,Selection:Get());local names={}
   for i=1,math.min(2,info.Count)do local o=info.Roots[i];names[#names+1]=(o:GetAttribute("RTS_EditorLabel66")or o.Name)..(o:GetAttribute("RTS_EditorLocked59")and" [locked]"or"")end
   selectedInfo.Size=UDim2.new(1,0,0,info.Count==0 and 52 or 76)
   selectedInfo.Text=info.Count==0 and"Select objects in the viewport, Explorer or object list. Base ground and borders are protected."or
    string.format("%d selected · %d parts\n%s\nSize %.1f × %.1f × %.1f studs",info.Count,info.Parts,table.concat(names,", "),info.Size.X,info.Size.Y,info.Size.Z)
   if info.Count>0 then
    local p=info.Center-m.Ground.Position-Vector3.new(0,m.Ground.Size.Y/2,0)
    for key,box in coords do if not box:IsFocused()then box.Text=string.format("%.2f",p[key])end end
    if not label:IsFocused()then label.Text=info.Count==1 and(info.Roots[1]:GetAttribute("RTS_EditorLabel66")or info.Roots[1].Name)or""end
   end
   if not geometryOnly and refreshBrowser then refreshBrowser()end
  end
  bind(Selection.SelectionChanged,refreshSelection)
 end

 extra=require(script.Parent.RTSWorkshopToolsUI67).new({
  E=E,Pages=pages,Working=working,Options=options,Run=run,Stop=stop,Say=say,Plugin=plugin,UserId=userId,
  Make=make,Button=button,Caption=caption,Choice=choice,Entry=entry,Ordered=ordered,List=list,Bind=bind,
  CreationsChanged=function()
   if tool and tool:sub(1,11)=="Creation67_"and not C.Tools[tool]then stop()end
   table.clear(palettePages);if refreshPalette then refreshPalette(true)end
  end,
  ActivateCreation=function(id)
   E.refreshCreations();assert(C.Tools[id],"This creation is unavailable.")
   objectCategory="Creations";objectBrowse="All";search.Text="";table.clear(palettePages)
   for key,b in categoryButtons do b.BackgroundColor3=key==objectCategory and P.Gold or P.Raised;b.TextColor3=key==objectCategory and P.Ink or P.Text end
   activate(id)
  end,
  BeginPath=function()stop();tool="Path67";plugin:Activate(true);activeLabel.Text="Path anchors · click 2–16 points";say("Click anchors on your canvas; Preview curve and Paint path are in Terrain.")end
 })
 handles.Extra=extra

 caption(pages.Terrain,"MOUNTAIN CHOICES",22)
 caption(pages.Terrain,"Original terrain remains available. Mountains includes Original and New styles collections; choose Variant, Height and Scale before placing. Existing maps are never automatically restyled.",58)
 surfaces=require(script.Parent.RTSWorkshopSurfacesUI70).new({
  E=E,Pages=pages,Working=working,Run=run,Stop=stop,Say=say,Plugin=plugin,UserId=userId,Theme=P,
  Make=make,Button=button,Caption=caption,Choice=choice,Entry=entry,Ordered=ordered,List=list,Bind=bind,
  Dirty=function()markEdited() end,
  SetGrid=function(enabled,spacing)placementSettings.GridVisible=enabled;placementSettings.GridSpacing=spacing;grid=spacing;savePlacementSettings()end
 });handles.Surfaces=surfaces
 -- Save / recovery. Saving never requires a layout checklist.
 local summary=caption(pages.Save,"",48)
 caption(pages.Save,"Save your work at any stage. No layout checklist is required. Use File → Save to Roblox to save the Studio project privately.",64)
 ordered(button(pages.Save,"SaveDraft","Save draft · keep out of voting",function()run("Save draft",function()
  E.save(working(),nameBox.Text,false);refreshLibrary();savedSerial=dirtySerial+1
  return "Draft saved. File → Save to Roblox saves the project privately."
 end)end))
 ordered(button(pages.Save,"SavePlayable","Save map · enable for matches",function()run("Save map",function()
  E.save(working(),nameBox.Text,true);refreshLibrary();savedSerial=dirtySerial+1
  return "Map saved without a checklist. Match startup still checks required map data. Save the Studio project with File → Save to Roblox."
 end)end,42))
 ordered(button(pages.Save,"Checkpoint","Make recovery checkpoint now",function()run("Recovery checkpoint",function()E.snapshot(working(),false);refreshLibrary();savedSerial=dirtySerial+1;return "Checkpoint kept in Recovery drafts. Ctrl+S makes it durable in Roblox."end)end))
 caption(pages.Save,"Recovery snapshots run about every 3 minutes when idle. Battlefields keep up to five recent copies per map. Use Save to Roblox to save the place.",64)
 cameraRow(pages.Save)
 local undoRow=ordered(make("Frame",pages.Save,{Size=UDim2.new(1,0,0,34),BackgroundTransparency=1}));local undo=button(undoRow,"Undo","Undo",function()stop();local ok,err=pcall(function()History:Undo()end);if not ok then say(err,true)end;refreshInfo()end);undo.Size=UDim2.new(.5,-4,1,0)
 local redo=button(undoRow,"Redo","Redo",function()stop();local ok,err=pcall(function()History:Redo()end);if not ok then say(err,true)end;refreshInfo()end);redo.Position=UDim2.new(.5,0,0,0);redo.Size=UDim2.new(.5,-4,1,0)
 local libraryTitle=caption(pages.Save,"SAVED MAPS",22)
 local library=ordered(make("Frame",pages.Save,{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1}));list(library,6)
 caption(pages.Save,"RECOVERY DRAFTS · open a copy",28)
 local archiveInfo=caption(pages.Save,"",76)
 local exporting=false
 local exportButton=ordered(button(pages.Save,"ExportOlderDrafts","Export older battlefield drafts",function()
  if exporting then return end
  exporting=true
  local ok,result=pcall(Recovery.exportPending,plugin)
  exporting=false
  say(ok and result or tostring(result):gsub("^.-:%d+: ",""),not ok)
  refreshLibrary()
 end,42))
 local recoveryPage=1
 local recovery=ordered(make("Frame",pages.Save,{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1}));list(recovery,6)
 loaded=function(m)
  nameBox.Text=m:GetAttribute("RTS_MapName")or m.Name;biome=E.biome(m);mode=m:GetAttribute("RTS_GameMode")or"1v1";chosenSize="Custom";widthBox.Text=tostring(m.Ground.Size.X);depthBox.Text=tostring(m.Ground.Size.Z)
  for id,b in modeButtons do b.BackgroundColor3=id==mode and P.Gold or P.Raised;b.TextColor3=id==mode and P.Ink or P.Text end
  for id,b in biomeButtons do b.BackgroundColor3=id==biome and P.Edge or P.Raised end;biomeHint.Text=C.Biomes[biome].Description
  Selection:Set({m});refreshPalette(true);refreshSizes();refreshInfo()
 end
 refreshLibrary=function()
  for _,parent in {library,recovery}do for _,x in parent:GetChildren()do if x:IsA("GuiObject")then x:Destroy()end end end
  local lobby=E.sceneMode()=="Lobby";libraryTitle.Text=lobby and"SAVED LOBBIES"or"SAVED MAPS"
  local entries=E.list();if #entries==0 then text(library,"Empty",lobby and"No saved lobbies yet. Your canvas is still safe."or"No saved maps yet. Your current canvas is still safe.",11,42,P.Muted)end
  for _,v in entries do sceneControls:libraryRow(library,v,function()run("Open scene",function()loaded(E.load(v.Name));camera(false);return "Scene opened. Your previous canvas is in Recovery drafts."end)end)end
  sceneControls:refreshRemoved()
  local pending=Recovery.pendingCount()
  archiveInfo.Visible=not lobby
  archiveInfo.Text=(pending>0 and (pending.." older drafts are waiting to export. ") or "").."To recover a disk copy, import its RBXM into a scratch place and follow Developer Notes → WorkshopAndContent."
  exportButton.Visible=not lobby and pending>0
  local drafts=E.drafts()
  local pages=math.max(1,math.ceil(#drafts/12))
  recoveryPage=math.clamp(recoveryPage,1,pages)
  for i=(recoveryPage-1)*12+1,math.min(recoveryPage*12,#drafts)do
   local v=drafts[i]
   local b=button(recovery,v.Name,v.Label or v.Name,function()run("Recover draft",function()loaded(E.loadDraft(v.Name));camera(false);return "Recovered a copy. The original recovery draft was kept."end)end,42)
   b.LayoutOrder=i
  end
  if recoveryPage>1 then
   local b=button(recovery,"PreviousDrafts","Previous drafts",function()recoveryPage-=1;refreshLibrary()end,34);b.LayoutOrder=#drafts+1
  end
  if recoveryPage<pages then
   local b=button(recovery,"MoreDrafts","More drafts",function()recoveryPage+=1;refreshLibrary()end,34);b.LayoutOrder=#drafts+2
  end
  if #drafts==0 then text(recovery,"Empty","Previous canvases will appear here.",11,32,P.Muted)end
 end
 refreshInfo=function()
  importShared.Visible=workspace:FindFirstChild("RTSMapBuilder_Working")~=nil
  if sceneControls then sceneControls:sync()end
  battlefieldSetup.Visible=E.sceneMode()=="Battlefield";modeButtons["1v1"].Parent.Visible=E.sceneMode()=="Battlefield"
  for key,b in categoryButtons do local allowed=key~="Lobby"and key~="Gameplay"or key=="Lobby"and E.sceneMode()=="Lobby"or key=="Gameplay"and E.sceneMode()=="Battlefield";b.Visible=allowed;b.BackgroundColor3=key==objectCategory and P.Gold or P.Raised;b.TextColor3=key==objectCategory and P.Ink or P.Text end
  local m=E.working();if not m then current.Text=E.sceneMode().." workspace · create or open a scene in Setup";return end
  local statsOK,s=pcall(E.stats,m)
  if not statsOK then
   current.Text=(m:GetAttribute("RTS_MapName")or"Untitled").." · "..E.sceneMode()
   summary.Text="Canvas summary unavailable. Switch scenes or open a recovery copy."
   return
  end
  local n=s.Mode=="3v3"and 6 or s.Mode=="2v2"and 4 or 2
  current.Text=(m:GetAttribute("RTS_MapName")or"Untitled").." · "..s.Mode.." · "..s.Width.." × "..s.Depth
  summary.Text=string.format("%s · %s · %d × %d studs\n%d objects · %d parts",m:GetAttribute("RTS_MapName")or"Untitled",s.Mode,s.Width,s.Depth,s.Objects,s.Parts)
   if refreshSelection then refreshSelection()end
  for v,b in slotButtons do b.Visible=v<=n;b.Position=UDim2.new((v-1)/n,0,0,0);b.Size=UDim2.new(1/n,-4,1,0)end
 end
 sceneControls=require(script.Parent.RTSLobbyWorkshopUI74).new({
  E=E,Root=root,Pages=pages,Theme=P,Make=make,Button=button,Caption=caption,Ordered=ordered,List=list,Entry=entry,Text=text,
  Working=working,OpenLibrary=function()show("Save")end,Name=function()return nameBox.Text end,Run=run,Stop=stop,Say=say,Camera=function()camera(false)end,Loaded=function(m)loaded(m)end,RefreshLibrary=function()refreshLibrary()end,
  Switch=function(value)
   if E.sceneMode()==value then
    if value=="Lobby"then show("Setup");local currentLobby=E.working();if currentLobby then loaded(currentLobby);camera(false)end end
    return
   end
   stop();local previous=E.working();if previous and dirtySerial~=savedSerial then E.snapshot(previous,false)end
   recoveryPage=1
   E.closePreview();E.setSceneMode(value);Selection:Set({});tool=nil;objectCategory=value=="Lobby"and"Lobby"or"Nature";search.Text="";table.clear(palettePages)
   fingerprint=E.fingerprint(E.working());dirtySerial=0;savedSerial=0
   for _,p in pages do p.CanvasPosition=Vector2.zero end
   local m=E.working();if m then loaded(m);camera(false)else nameBox.Text=value=="Lobby"and("Lobby by "..userName)or("Map by "..userName);refreshInfo()end
   refreshPalette(true);refreshLibrary();if value=="Lobby"then show("Setup")end
   say(value.." mode. Your other canvas is preserved.")
  end
 })
 show=function(name)
  stop();activePage=name;for id,p in pages do p.Visible=id==name;tabButtons[id].BackgroundColor3=id==name and P.Gold or P.Raised;tabButtons[id].TextColor3=id==name and P.Ink or P.Text end
  refreshInfo();if name=="Save"then refreshLibrary()end;if name=="Surfaces"and surfaces then surfaces:Open()end
 end
 for name,b in tabButtons do bind(b.Activated,function()show(name)end)end
 local mouse=plugin:GetMouse()
 local function pointer(m)
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={m}
  local ray=mouse.UnitRay;local hit=workspace:Raycast(ray.Origin,ray.Direction*3500,params);assert(hit,"Point at your visible canvas.");hitNormal=hit.Normal;hitPart=hit.Instance;cursorPoint=hit.Position;return hit.Position,hit.Instance
 end
 local function mirroredPoint(p)
  local g=working().Ground;local localPoint=g.CFrame:PointToObjectSpace(p)
  if mirror=="Across sides"then localPoint=Vector3.new(-localPoint.X,localPoint.Y,localPoint.Z)else localPoint=Vector3.new(-localPoint.X,localPoint.Y,-localPoint.Z)end
  return g.CFrame:PointToWorldSpace(localPoint)
 end
 local function apply()
  if not held or not tool or tool=="Path67"then return end
  local ok,err=pcall(function()
   local m=working();local p,target=pointer(m);p=E.snap(p,placementSettings.SnapGrid and grid or 0)
   if tool=="Eyedropper"then
    local root=E.root(m,target);local id=target:GetAttribute("RTS_SurfaceStyle63")or(root and root:GetAttribute("RTS_EditorAsset57"))
    if target:GetAttribute("RTS_MapObjectType")=="Water"then id=id or"Water"end
    assert(id and C.Tools[id],"Choose a stamped object or painted liquid/material.")
    if root and root:IsA("Model")then scale=root:GetScale();local _,yaw=root:GetPivot():ToOrientation();rotation=math.deg(yaw);variant=root:GetAttribute("RTS_EditorVariant63")or 1 end
    activate(id);return
   end
   if tool=="SampleHeight"then height=math.clamp(math.round(E.surface(m,p)-(m.Ground.Position.Y+m.Ground.Size.Y/2)),0,64);stop();sync();say("Picked elevation "..height.." studs. Choose Land to flatten to it.");return end
   if tool=="ConnectBridge"or tool=="ConnectRamp"then
    held=false
    if not pendingLink then pendingLink=p;say("First endpoint set. Click the other dry bank or height. X cancels.");return end
    local result=E.connect(m,tool,pendingLink,p,options());pendingLink=nil;markEdited();Selection:Set({result});say("Connection placed. Click another first endpoint, or X to stop.");return
   end
   if tool=="Erase"then if E.erase(m,target)then markEdited() end;return end
   local def=C.Tools[tool]
   if lastPoint and not def.Paint then return end
   local points=def.Paint and lastPoint and E.strokePoints(lastPoint,p,math.min(8,brush))or{p}
   local skipped=0
   for _,at in points do
    at=E.snap(at,placementSettings.SnapGrid and grid or 0);local key=math.round(at.X/grid)..":"..math.round(at.Z/grid)
    if strokePoints[key]then continue end
    local o=options();local allowed,why,pose=E.canPlace(m,tool,at,o)
    if allowed and E.liquid(tool)and not strokeLiquidY then strokeLiquidY=pose.Y;o.StrokeLiquidY=strokeLiquidY end
    if not allowed then if def.Paint then skipped+=1;continue end;error(why)end
    E.place(m,tool,at,o);strokePoints[key]=true;markEdited()
    if mirror~="Off"then local other=mirroredPoint(at);if(other-at).Magnitude>4 then
     local second=table.clone(o);second.Rotation=mirror=="Across sides"and-rotation or(rotation+180)%360
     if tool=="Castle"or tool=="PirateStronghold76"or tool=="Spawn"or tool=="FarmPlot"then local n=m:GetAttribute("RTS_GameMode")=="3v3"and 6 or m:GetAttribute("RTS_GameMode")=="2v2"and 4 or 2;second.Slot=(slot-1+n/2)%n+1 end
     local yes,message=E.canPlace(m,tool,other,second);if yes then E.place(m,tool,other,second)else say("First side placed; mirrored side needs room: "..message,true)end
    end end
   end
   lastPoint=p;if skipped>0 then say("Protected starts, fields, locked objects or map edges were skipped.",true)end
  end)
  if not ok then held=false;say(tostring(err):gsub("^.-:%d+: ",""),true)end
 end
 local lastPathClick=0
 local function pathClick()
  if tool~="Path67"or Run:IsRunning()or Input:GetFocusedTextBox()then return end
  local viewport=workspace.CurrentCamera.ViewportSize
  if mouse.X<0 or mouse.Y<0 or mouse.X>=viewport.X or mouse.Y>=viewport.Y then return end
  local now=os.clock();if now-lastPathClick<.08 then return end;lastPathClick=now
  local ok,err=pcall(function()local p,target=pointer(working());extra:click(E.snap(p,placementSettings.SnapGrid and grid or 0),target)end)
  if not ok then say(err,true)end
 end
 local lastPointerDown=0
 local function beginPointerStroke()
  if not tool or Run:IsRunning()then return end
  local now=os.clock();if now-lastPointerDown<.08 then return end;lastPointerDown=now
  if tool=="Path67"then pathClick();return end
  recording=History:TryBeginRecording("Ironvale57Stroke","Place / paint IRONVALE map");if not recording then say("Finish the current Studio operation first.",true);return end
  held=true;strokePoints={};strokeCells={};lastPoint=nil;apply()
 end
 bind(mouse.Button1Down,beginPointerStroke)
 bind(mouse.Button1Up,finishStroke)
 local function historyChanged()
  if disposed or Run:IsRunning()then return end
  local m=E.working();if m then
   require(script.Parent.RTSMapEditor57).invalidate(m)
   local surface=require(game.ReplicatedStorage.RTS.RTSBuildSurface);if surface.invalidate then surface.invalidate(m)end
   local retained=activePage=="Surfaces"and surfaces and surfaces:SavedSelection()or nil
   markEdited();loaded(m)
   if retained then local valid={};for _,p in retained do if p.Parent and p:IsDescendantOf(m)then valid[#valid+1]=p end end;if #valid>0 then Selection:Set(valid)end end
  end
 end
 bind(History.OnUndo,historyChanged);bind(History.OnRedo,historyChanged)
 local lastPreview=0
 local function updatePreview()
  if os.clock()-lastPreview<.035 then return end;lastPreview=os.clock()
  if ghost and tool and C.Tools[tool]then
   local ok,previewError=pcall(function()
    local m=working();local p=E.snap(pointer(m),placementSettings.SnapGrid and grid or 0);local o=options()
     if tool=="ConnectBridge"or tool=="ConnectRamp"then
      local cf=CFrame.new(p);local sz=Vector3.new(12,.3,12);local allowed=true
      if pendingLink then local success,plan=pcall(E.connectionPlan,m,tool,pendingLink,p,o);allowed=success
       if success then cf=plan.Pose*CFrame.new(0,(plan.Top or plan.Base)-plan.Pose.Y,0);sz=Vector3.new(plan.Size.X,.35,plan.Size.Z);say("Click to place. X cancels.")else say(plan,true)end
      end
      ghost.Size=sz;ghost.CFrame=m.Ground.CFrame:ToObjectSpace(cf);ghost.Color3=allowed and P.Green or P.Red;return
     end
     local allowed,why,cf=E.canPlace(m,tool,p,o)
    fullPreview:update(m,tool,p,o,cf,allowed)
    local def=C.Tools[tool];local metric=not def.Paint and E.measure(tool,biome,o)
    ghost.Adornee=m.Ground
    ghost.Size=metric and Vector3.new(metric.Size.X,.3,metric.Size.Z)or Vector3.new(brush,.3,brush)
    ghost.CFrame=m.Ground.CFrame:ToObjectSpace(cf*CFrame.new(metric and Vector3.new(metric.Centre.X,.3,metric.Centre.Z)or Vector3.new(0,.3,0)))
    ghost.Color3=allowed and P.Green or P.Red;ghost.Transparency=.6;say(allowed and def.Description or why,not allowed)
   end);if not ok then if ghost then ghost.Transparency=1 end;fullPreview:clear();local message=tostring(previewError):gsub("^.-:%d+: ","");say(message:find("Point at your visible canvas",1,true)and"Point at your map to preview placement."or("Preview: "..message),not message:find("Point at your visible canvas",1,true))end
  end;apply()
 end
 bind(mouse.Move,updatePreview)
 bind(Input.InputBegan,function(input,processed)
  if input.UserInputType==Enum.UserInputType.MouseButton1 and tool and plugin:IsActivated()and not Input:GetFocusedTextBox()then
   local viewport=workspace.CurrentCamera.ViewportSize
   local sameViewport=(Vector2.new(input.Position.X,input.Position.Y)-Vector2.new(mouse.X,mouse.Y)).Magnitude<=4
   if sameViewport and mouse.X>=0 and mouse.Y>=0 and mouse.X<viewport.X and mouse.Y<viewport.Y then beginPointerStroke()end
   return
  end
  if Input:GetFocusedTextBox()or not plugin:IsActivated()then return end
  if input.KeyCode==Enum.KeyCode.R then local direction=(Input:IsKeyDown(Enum.KeyCode.LeftShift)or Input:IsKeyDown(Enum.KeyCode.RightShift))and-1 or 1;rotation=(rotation+direction*placementSettings.RotationStep)%360;sync()elseif input.KeyCode==Enum.KeyCode.X then stop()end
 end)
 bind(Input.InputEnded,function(input)if input.UserInputType==Enum.UserInputType.MouseButton1 and held then finishStroke()end end)
 bind(toggle.Click,function()widget.Enabled=not widget.Enabled;if widget.Enabled then refreshInfo()else stop()end end)
 bind(widget:GetPropertyChangedSignal("Enabled"),function()if not widget.Enabled then stop()end end)
 bind(plugin.Deactivation,function()finishStroke();fullPreview:clear();if surfaces then surfaces:Stop()end;if extra then extra:Stop()end;tool=nil;if ghost then ghost:Destroy();ghost=nil end;sync()end)
 local lastAreaCheck=0;local lastGridUpdate=0;local lastInspectorUpdate=0;handles.LastLandscape157=0
 bind(Run.Heartbeat,function()
  if os.clock()-handles.LastLandscape157>.28 then
   handles.LastLandscape157=os.clock()
   handles.Landscape157:update(not Run:IsRunning()and widget.Enabled and E.sceneMode()=="Battlefield"and E.working()or nil,workspace.CurrentCamera)
  end
  if ghost and tool and widget.Enabled and not Run:IsRunning()and not Input:GetFocusedTextBox()then updatePreview()end
  if widget.Enabled and activePage=="Edit"and not Run:IsRunning()and not Input:GetFocusedTextBox()and os.clock()-lastInspectorUpdate>.75 then
   lastInspectorUpdate=os.clock();if refreshSelection then refreshSelection(true)end
  end
  if os.clock()-lastGridUpdate>.1 then
   lastGridUpdate=os.clock()
   local ok,p=pcall(function()local m=working();return pointer(m)end)
   localGrid:update(not Run:IsRunning()and widget.Enabled and E.working()or nil,ok and p or nil,options())
   if extra then extra:tick(E.working(),ok and p or nil,not Run:IsRunning()and widget.Enabled)end
   if surfaces then surfaces:tick()end
  end
  if Run:IsRunning()and widget.Enabled then stop();widget.Enabled=false end
  if not Run:IsRunning()and not held and not recording and not(surfaces and surfaces:Pending()) and os.clock()-lastAreaCheck>1 then
   lastAreaCheck=os.clock();local ok,moved=pcall(E.reconcileWorkspace)
   if ok and moved then camera(false);say("Your canvas moved to a free editing area. Your friend's map was preserved.")end
  end
 end)
 local function destroy()
  if disposed then return end;disposed=true;retentionConnection:Disconnect();if handles.Balance77 then handles.Balance77.Destroy()end;if handles.ModelGallery94 then handles.ModelGallery94.Destroy()end;stop();for _,c in connections do c:Disconnect()end;showHidden();handles.Landscape157:Destroy();if clipboard then for _,x in clipboard do x:Destroy()end end;if surfaces then surfaces:Destroy()end;if extra then extra:Destroy()end;fullPreview:Destroy();localGrid:Destroy();widget:Destroy();toolbar:Destroy()
 end
 task.spawn(function()
  while not disposed and not handles.Dead do
   task.wait(15);if disposed or handles.Dead then break end
   if not Run:IsRunning()and not held and not recording and not(surfaces and surfaces:Pending()) then
    local currentFingerprint=E.fingerprint(E.working())
    if currentFingerprint~=fingerprint then markEdited();fingerprint=currentFingerprint end
   end
   if not Run:IsRunning()and not held and not recording and not(surfaces and surfaces:Pending()) and dirtySerial~=savedSerial and os.clock()-lastAutosave>=180 and os.clock()-lastEditedAt>=8 then
    local m=E.working()
    if m then
     local id=History:TryBeginRecording("IronvaleRecovery71","Automatic recovery checkpoint")
     if id then
      local ok=pcall(E.snapshot,m,true);History:FinishRecording(id,ok and Enum.FinishRecordingOperation.Commit or Enum.FinishRecordingOperation.Cancel)
      if ok then savedSerial=dirtySerial;lastAutosave=os.clock();say("Recovery checkpoint made. File → Save to Roblox saves the place.");if activePage=="Save"then refreshLibrary()end end
     end
    end
   end
  end
 end)
 bind(plugin.Unloading,destroy)
 refreshPalette(true);refreshLibrary();show("Setup");if E.working()then camera(false)end
 local balanceOK77,balance77=pcall(function()return require(script.Parent.RTSBalanceWorkshop77).new(plugin)end)
 if balanceOK77 then handles.Balance77=balance77 else warn("[IRONVALE BALANCE] "..tostring(balance77))end
 local galleryOK94,gallery94=pcall(function()return require(script.Parent.RTSModelGallery94).new(plugin)end)
 if galleryOK94 then handles.ModelGallery94=gallery94 else warn("[IRONVALE GALLERY] "..tostring(gallery94))end
 print("[IRONVALE WORKSHOP]10.2.74 ·original terrain + eight optional mountain styles ·surface studio ·10 biomes ·"..#C.Order.." tools ·seven Creator Store trees ·three Farm looks")
 return {Widget=widget,Stop=stop,Destroy=destroy,Show=show,Refresh=refreshInfo}
 end
 local ok,result=xpcall(construct,debug.traceback)
 if not ok then
  handles.Dead=true
  for _,connection in handles.Connections or{}do connection:Disconnect()end
  for _,object in {handles.Surfaces,handles.Extra,handles.Preview,handles.Grid,handles.Landscape157,handles.Widget,handles.Toolbar}do if object then pcall(function()object:Destroy()end)end end
  error(result)
 end
 return result
end
return UI
