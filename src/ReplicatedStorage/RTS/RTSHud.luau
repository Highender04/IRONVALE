-- One context-sensitive selection dock; secondary information is revealed on demand.
local Hud={}
Hud.__index=Hud
local UI=require(script.Parent.IronvaleUI)
local P=UI.C
local SelectionSummary=require(script.Parent.RTSSelectionSummary)
local BuildingActions=require(script.Parent.RTSBuildingActions108)
local GameplayRules=require(script.Parent.RTSGameplayRules)
local WallRules=require(script.Parent.RTSWallRules108)
local CompactDock=require(script.Parent.RTSCompactDock110)
local Modes=require(script.Parent.RTSMatchModes86)
local Workers=require(script.Parent.RTSWorkerRules)
local groups={Navy={Dock=true,OceanDock=true,NavalResearch=true,SeaMine=true,CoastalBattery=true,FishingHarbor=true,HarborChainPost=true,ChainBuoy=true,MarineBarracks=true},Economy={Farm=true,House=true,BuildHut=true,Market=true,Well=true,Bank=true},Army={Aviary=true,Barracks=true,ArcheryRange=true,Stable=true,SiegeWorkshop=true,TrebuchetWorkshop=true,Blacksmith=true,Armory=true,TrainingYard=true,StableYard=true,Chapel=true}}
local function make(class,parent,props)local o=Instance.new(class);for k,v in props do o[k]=v end;o.Parent=parent;return o end
local function style(o)
 if o:IsA("TextButton")then UI.button(o)end
end
local function button(parent,name,text,callback)
 local b=make("TextButton",parent,{Name=name,Text=text,Size=UDim2.fromOffset(64,34),BackgroundColor3=P.Raised,BorderSizePixel=0,TextColor3=P.Text,TextSize=12,Font=Enum.Font.BuilderSansBold,ZIndex=20})
 UI.button(b);b.Activated:Connect(callback);return b
end
function Hud.new(options)
 local self=setmetatable({Options=options,Refs=options.Refs,Category="Economy",MapOpen=false,More=false,Dirty=true},Hud)
 local r=self.Refs
 UI.skin(options.Gui)
 options.Gui.DisplayOrder=12
 for _,o in {r.Top,r.Selection,r.Build,r.Production,r.Context}do
  UI.panel(o)
 end
 r.Dock.Name="SelectionDock";r.Top.Name="Resources"
 UI.panel(r.Selection);UI.panel(r.Action);UI.panel(r.Top)
 UI.panel(r.Placement,true);UI.panel(r.Message);UI.panel(r.QueueLabel,true)
 self.Portrait=make("TextButton",r.Selection,{Name="SelectionPortrait",Text="",Active=false,AutoButtonColor=false,Position=UDim2.fromOffset(10,12),Size=UDim2.fromOffset(76,76),BackgroundColor3=P.Ink,BorderSizePixel=0})
 UI.surface(self.Portrait,false,.12,12);self.Portrait.BackgroundColor3=P.Ink
 self.Name=UI.text(r.Selection,"SelectionName","",19,{Font=UI.Heading,Position=UDim2.fromOffset(100,12),Size=UDim2.new(1,-112,0,26)})
 self.Role=UI.text(r.Selection,"SelectionRole","",10,{TextColor3=P.Gold,Position=UDim2.fromOffset(100,39),Size=UDim2.new(1,-112,0,28),TextYAlignment=Enum.TextYAlignment.Top})
 if options.Tooltip then options.Tooltip(self.Role,function()return(self.ResearchTooltip147 and self.ResearchTooltip147~=""and self.ResearchTooltip147)or self.Role.Text end)end
 self.Vitals=UI.text(r.Selection,"Vitals","",10,{TextColor3=P.Muted,Position=UDim2.fromOffset(12,99),Size=UDim2.new(1,-24,0,22)})
 self.Health=make("Frame",r.Selection,{Name="HealthTrack",Position=UDim2.fromOffset(12,91),Size=UDim2.new(1,-24,0,3),BackgroundColor3=P.Ink,BorderSizePixel=0})
 self.HealthFill=make("Frame",self.Health,{Name="Fill",Size=UDim2.fromScale(1,1),BackgroundColor3=P.Green,BorderSizePixel=0})
 self.Manage=button(r.Selection,"Upgrade","Upgrade",function()
  local s=options.State();local q=self.UpgradeQuote
  if s.Building and q and q.Enabled and q.Group and options.UpgradeGroup then options.UpgradeGroup(q.Group)
  elseif s.Building and q and q.Enabled then options.Upgrade(s.Building,q)
  elseif s.Building and not q then options.Manage(s.Building)end
 end)
 if options.Tooltip then options.Tooltip(self.Manage,function()local q=self.UpgradeQuote;return q and(q.Reason or require(script.Parent.RTSResearchRules78).timeLabel(q.Time).." · "..(q.Summary or""))or"Building details"end)end
 self.Manage.Position=UDim2.new(.5,2,1,-48);self.Manage.Size=UDim2.new(.5,-14,0,44);self.Manage.TextWrapped=true;self.Manage.TextSize=12
 self.Progress=make("Frame",r.Action,{Name="ProductionProgress",Position=UDim2.new(0,8,1,-4),Size=UDim2.new(1,-16,0,3),BackgroundColor3=P.Ink,BorderSizePixel=0,ZIndex=110})
 self.ProgressFill=make("Frame",self.Progress,{Name="Fill",Size=UDim2.fromScale(0,1),BackgroundColor3=P.Gold,BorderSizePixel=0,ZIndex=111})
 self.MatchInfo=UI.text(options.Gui,"BattleClock","",11,{TextColor3=P.Muted,AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,12),Size=UDim2.fromOffset(280,24),TextXAlignment=Enum.TextXAlignment.Center})
 UI.surface(self.MatchInfo,false,.32,10);self.MatchInfo.BackgroundColor3=P.Ink
 self.Icons=require(script.Parent.RTSModelIcons).new(game.ReplicatedStorage.RTS)
 for i,kind in {"Gold","Army","House"}do
  local icon=UI.icon(r.Top,kind,30);icon.Name="Resource_"..kind;icon.Position=UDim2.new(({0,.47,.73})[i],i==1 and 10 or 0,0,7)
 end
 
 make("Frame",r.Dock,{Name="IronvaleAccent",Size=UDim2.new(1,0,0,1),BackgroundColor3=P.Accent,BackgroundTransparency=.72,BorderSizePixel=0,ZIndex=25})
 r.Action.BackgroundTransparency=.14
 r.Production.Parent=r.Action;r.Production.AnchorPoint=Vector2.zero;r.Production.Position=UDim2.fromOffset(0,0);r.Production.Size=UDim2.fromScale(1,1);r.Production.BackgroundTransparency=1
 r.ProductionTitle.Visible=false;r.ProductionClose.Visible=false;r.ProductionInfo.Visible=false;r.RallyHint.Visible=false
 r.Context.Parent=r.Action;r.Context.BackgroundTransparency=1;r.Context.Position=UDim2.fromOffset(0,0);r.Context.Size=UDim2.fromScale(1,1)
 r.Commands.Parent=r.Action;r.Commands.Position=UDim2.fromOffset(0,0);r.Commands.BackgroundTransparency=1;r.Commands.ScrollBarThickness=2
 r.SelectionText.Visible=false
 r.Details.Parent=r.Selection;r.Details.Position=UDim2.new(0,12,1,-48);r.Details.Size=UDim2.new(.5,-14,0,44);style(r.Details)
 self.QuickMove=button(r.Selection,"MoveSelection","Move",options.Move);self.QuickMove.Size=UDim2.new(.5,-14,0,44);self.QuickMove.Position=UDim2.new(.5,2,1,-48)
 self.KingCouncil=button(r.Selection,"OpenKingCouncil","Covenant",function()self.PerkView:open()end);self.KingCouncil.Size=UDim2.new(.5,-14,0,44);self.KingCouncil.Position=UDim2.new(.5,2,1,-48)
 self.Rotate=button(r.Selection,"RotatePlacement","Rotate",options.RotateBuild);self.Rotate.Size=UDim2.new(.5,-14,0,44);self.Rotate.Position=UDim2.new(0,12,1,-48)
 self.Cancel=button(r.Selection,"CancelPlacement","Cancel",options.CancelBuild);self.Cancel.Size=UDim2.new(.5,-14,0,44);self.Cancel.Position=UDim2.new(.5,2,1,-48)
 r.Stances.Visible=false;r.OldIdle.Visible=false;r.OldBack.Visible=false;r.Help.Visible=false
 r.Speed.Visible=false;r.SpeedMenu.Visible=false
 local nav=make("Frame",options.Gui,{Name="BattleNavigation",Size=UDim2.fromOffset(224,34),AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-12,0,56),BackgroundTransparency=1,ZIndex=20});self.Nav=nav
 self.KingButton=button(nav,"King","King",function()end);self.KingButton.Size=UDim2.fromOffset(96,34)
 self.MapButton=button(nav,"Map","Map",function()self.MapOpen=not self.MapOpen;self.Dirty=true end);self.MapButton.Position=UDim2.fromOffset(102,0);self.MapButton.Size=UDim2.fromOffset(52,34);self.MapButton.Visible=false
 self.MenuButton=button(nav,"Menu","Menu",function()self.Menu.Visible=not self.Menu.Visible;self.Dirty=true end);self.MenuButton.Position=UDim2.fromOffset(160,0);self.MenuButton.Size=UDim2.fromOffset(64,34)
 local menu=make("ScrollingFrame",nav,{Name="RTSHudMenu",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,0,0,40),Size=UDim2.fromOffset(220,222),BackgroundColor3=P.Panel,BorderSizePixel=0,Visible=false,ZIndex=140,Active=true,ClipsDescendants=true,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=4});self.Menu=menu
 UI.panel(menu)
 make("UIPadding",menu,{PaddingTop=UDim.new(0,8),PaddingBottom=UDim.new(0,8),PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,8)})
 make("UIListLayout",menu,{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder})
 local settings=button(menu,"Settings","Settings",function()menu.Visible=false;options.Settings()end);settings.LayoutOrder=22;settings.Size=UDim2.new(1,0,0,44);settings.ZIndex=141
 local header=make("TextLabel",menu,{Name="MatchHeading",Text="Match controls",Size=UDim2.new(1,0,0,22),BackgroundTransparency=1,TextColor3=P.Muted,Font=Enum.Font.BuilderSansBold,TextSize=11,LayoutOrder=0,ZIndex=141})
 for index,def in {{"SelectArmy","Select army","Army"},{"SelectBuilder","Find idle Builder","Builder"},{"SelectCastle","Select castle","Castle"},{"Guide","Opening guide","Guide"}}do
  local b=button(menu,def[1],def[2],function()
   menu.Visible=false
   if def[3]=="Guide"then options.ToggleGuide()else options.Select(def[3])end
  end)
  b.Size=UDim2.new(1,0,0,44);b.LayoutOrder=index;b.ZIndex=141
 end
 self.Tabs=make("Frame",r.Action,{Name="ConstructionCategories",Size=UDim2.new(1,0,0,30),BackgroundTransparency=1})
 self.TabButtons={}
 for index,name in {"Economy","Army","Defenses","Navy"}do
  local b=button(self.Tabs,name,name,function()self.Category=name;self:filterBuild();self.Dirty=true end)
  b.Position=UDim2.new((index-1)/4,0,0,0);b.Size=UDim2.new(1/4,-4,0,28);b.ZIndex=6;self.TabButtons[name]=b
 end
 self.MoreButton=button(r.Commands,"More","More",function()self.More=not self.More;self.Dirty=true end)
 self.MoreButton.LayoutOrder=5
 self.ActionHint=make("TextLabel",r.Action,{Name="ActionHint",Size=UDim2.fromScale(1,1),Text="",TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,BackgroundTransparency=1,TextColor3=P.Muted,TextSize=13,Font=Enum.Font.BuilderSansMedium})
 self.QuickActions=make("ScrollingFrame",r.Action,{Name="BuildingActions",Position=UDim2.fromOffset(8,8),Size=UDim2.new(1,-16,1,-16),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,Visible=false})
 self.QuickGrid=make("UIGridLayout",self.QuickActions,{CellPadding=UDim2.fromOffset(6,6),CellSize=UDim2.new(.5,-3,0,44),SortOrder=Enum.SortOrder.LayoutOrder})
 self.QuickButtons={}
 for i,id in {"Research","Spells","Invest","Garrison","Connect","Disconnect","Chain","Sell"}do
  local b=button(self.QuickActions,id,id,function()
   local state=options.State();local building=state.Building;if not building then return end
   if id=="Research"then options.Manage(building,"Research")
   elseif id=="Spells"then options.Manage(building,"Spells")
   elseif id=="Invest"then options.Manage(building,"Economy")
   elseif id=="Garrison"then options.Unload(building)
   elseif id=="Connect"or id=="Disconnect"then options.WallAction(id,building)
   elseif id=="Chain"then -- Harbor Chain Post / Chain Buoy: lower, raise or repair the chain line (RTSHarborChain.toggle)
    local events=script.Parent:FindFirstChild("Events");local remote=events and events:FindFirstChild("ExpansionAction")
    if remote then remote:FireServer("ChainToggle",building:GetAttribute("RTS_NetworkId"))end
   elseif id=="Sell"then
    self:confirmDemolition(building)
   end
  end);b.LayoutOrder=i+2;self.QuickButtons[id]=b
  if id=="Sell"then b.TextWrapped=true end
 end
 r.Gold:GetPropertyChangedSignal("Text"):Connect(function()
  r.Gold.TextColor3=UI.reducedMotion()and P.Gold or P.Text;game:GetService("TweenService"):Create(r.Gold,TweenInfo.new(UI.reducedMotion()and 0 or .25),{TextColor3=P.Gold}):Play()
 end)
 r.Message:GetPropertyChangedSignal("Visible"):Connect(function()
  if r.Message.Visible then r.Message.BackgroundTransparency=UI.reducedMotion()and .14 or .42;game:GetService("TweenService"):Create(r.Message,TweenInfo.new(UI.reducedMotion()and 0 or .18),{BackgroundTransparency=.14}):Play()end
 end)
 self.PerkView=require(script.Parent.RTSKingPerkView).new({
  Gui=options.Gui,Button=self.KingButton,Constants=options.Constants,Remote=options.PerkRemote,
  Status=options.PerkStatus,SetStatus=options.SetPerkStatus,Playing=options.Playing,FindKing=function()options.Select("King")end,
 })
 r.Build.ChildAdded:Connect(function(child)if child:IsA("TextButton")then style(child);self.Dirty=true end end)
 r.ProductionButtons.ChildAdded:Connect(function(child)if child:IsA("TextButton")then style(child)end end)
 r.Build.ChildRemoved:Connect(function()self.Dirty=true end)
 for _,child in r.Build:GetChildren()do if child:IsA("TextButton")then style(child)end end
 for _,child in r.ProductionButtons:GetChildren()do if child:IsA("TextButton")then style(child)end end
 pcall(function()game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)end)
 return self
end
function Hud:filterBuild()
 -- A selected worker only sees what it can build; a Work Boat opens the Navy tab.
 local worker=self.Options.State and self.Options.State().WorkerKind
 if worker=="WorkBoat"and self.Category~="Navy"then self.Category="Navy"end
 for _,b in self.Refs.Build:GetChildren()do if b:IsA("TextButton")then
  local id=b:GetAttribute("BuildingType")
  local category=groups.Navy[id]and"Navy"or(groups.Economy[id]and"Economy"or(groups.Army[id]and"Army"or"Defenses"))
  local query=string.lower(self.Search or"")
  local definition=self.Options.Constants.Buildings[id]
  local matches=query~="" and string.find(string.lower((definition and definition.DisplayName or id or "").." "..(definition and definition.Description or "")),query,1,true)~=nil
  if id=="NavalResearch" then
   -- Keep the facility in Navy when a search from another tab matches it.
   b.Visible=self.Category=="Navy" and (query=="" or matches)
  else
   b.Visible=(query=="" and category==self.Category) or matches
  end
  if worker and not Workers.canBuild(self.Options.Constants,worker,id)then b.Visible=false end
  -- Keep naval construction discoverable. Availability supplies the map restriction.
 end end
 if self.LastCategory~=self.Category then self.LastCategory=self.Category;self.Refs.Build.CanvasPosition=Vector2.zero end
 for name,b in self.TabButtons do UI.selected(b,name==self.Category)end
end
function Hud:update()
 local state=self.Options.State();local r=self.Refs
 local activeMap=workspace:FindFirstChild("RTSMap");if activeMap~=self.FilterMap then self.FilterMap=activeMap;self:filterBuild()end
 self.PerkView:update()
 if self.PhoneNav then self.KingButton.Text=""end -- PerkView rewrites "King" every frame
 local overlay=self.PerkView.Shade.Visible
 overlay=self.Options.Player:GetAttribute("RTS_OverlayOpen")==true
 if overlay then self.Menu.Visible=false end
 local playing=self.Options.Playing();self.Nav.Visible=playing
 self:phoneJump(playing)
 if self.Menu.Visible then
  local root=game.ReplicatedStorage.RTS
  local at=root:GetAttribute("RTS_MatchStartedAt")or 0
  local elapsed=at>0 and math.max(0,math.floor(workspace:GetServerTimeNow()-at))or 0
  self.Menu.MatchHeading.Text=string.format("%s · %02d:%02d",Modes.label(root:GetAttribute("RTS_MatchMode")),math.floor(elapsed/60),elapsed%60)
 end

 if not playing then self.Menu.Visible=false end
 local size=self.Options.Gui.AbsoluteSize;local width,height=size.X,size.Y
 local hasSelection=state.UnitCount>0 or state.Building~=nil
 local selectedKey=state.Building or state.FirstUnit
 if self.LastSelection~=selectedKey then
  self.LastSelection=selectedKey;self.More=false;self.LastVitals=-math.huge
  local autoResearch=state.Building and state.Building:GetAttribute("RTS_UnderConstruction")==true
  self.Options.SetDetails(autoResearch);state.Details=autoResearch;self.Dirty=true
 end
 
 if os.clock()-(self.LastVitals or 0)>.12 then
  self.LastVitals=os.clock()
  local selected=state.Building or state.FirstUnit
  if selected and selected.Parent then
   local summary=SelectionSummary.describe(state,self.Options.Constants,self.Options.Selected and self.Options.Selected()or{})
   self.Name.Text=summary.Name;self.Role.Text=(self.Options.OrderFeedback and self.Options.OrderFeedback())or summary.Role;self.Vitals.Text=summary.Vitals;self.ResearchTooltip147=summary.ResearchText
   if state.BuildingType=="WallTower"then self.Role.Text=tostring(self.Options.WallCount(state.Building)).." / 2 walls"end
   self.Role.TextColor3=summary.Blocked and P.Red or P.Gold
   self.HealthFill.Size=UDim2.fromScale(summary.Health,1)
   local kind=state.BuildingType or selected:GetAttribute("RTS_UnitType")
   local key=(state.Building and"Building"or"Unit")..tostring(kind)..tostring(selected:GetAttribute("RTS_TeamId")or 1)
   if self.IconKey~=key then
    self.IconKey=key;for _,x in self.Portrait:GetChildren()do if x:IsA("GuiObject")or x:IsA("Camera")or x:IsA("WorldModel")then x:Destroy()end end
    self.Icons:attach(self.Portrait,state.Building and"Building"or"Unit",kind,selected:GetAttribute("RTS_TeamId")or 1)
    local view=self.Portrait:FindFirstChild("ModelIcon");if view then view.Position=UDim2.fromOffset(2,2);view.Size=UDim2.new(1,-4,1,-4)end
    local caption=self.Portrait:FindFirstChild("PortraitCaption");if caption then caption.Visible=false end
   end
   local progress=selected:GetAttribute("RTS_TrainingProgress")or selected:GetAttribute("RTS_ConstructionProgress")or selected:GetAttribute("RTS_ResearchProgress")
   self.Progress.Visible=progress~=nil;self.ProgressFill.Size=UDim2.fromScale(math.clamp(progress or 0,0,1),1)
  end
  if state.Building then self:updateBuildingActions(state)end
  local root=game.ReplicatedStorage.RTS;local at=root:GetAttribute("RTS_MatchStartedAt")or 0;local secs=at>0 and math.max(0,math.floor(workspace:GetServerTimeNow()-at))or 0
  local ends=root:GetAttribute("RTS_MatchEndsAt")or 0
  local left=math.max(0,math.floor(ends-workspace:GetServerTimeNow()))
  if ends>0 and(left<=600 or Modes.isSwift(root:GetAttribute("RTS_MatchMode")))then -- count down to the time limit
   self.MatchInfo.Text=string.format("%s   /   %s%02d:%02d left",Modes.label(root:GetAttribute("RTS_MatchMode")),root:GetAttribute("RTS_SuddenDeath")==true and"SUDDEN DEATH  "or"",math.floor(left/60),left%60)
  else
   self.MatchInfo.Text=string.format("%s   /   %02d:%02d",Modes.label(root:GetAttribute("RTS_MatchMode")),math.floor(secs/60),secs%60)
  end
 end
 local details=state.Details
 local underConstruction=state.Building and state.Building:GetAttribute("RTS_UnderConstruction")==true
 local tray=self.Options.Player:GetAttribute("RTS_BuildTrayExpanded")==true
 local demolish=not state.BuildMode and GameplayRules.canDemolish(self.Options.Constants,state.Building,self.Options.Player.UserId)
 local compact=state.Building~=nil and not state.Production and not details and not underConstruction and not state.BuildMode
 local squad=false;for _,u in self.Options.Selected and self.Options.Selected()or{}do if u:GetAttribute("RTS_UnitType")=="Commander"then squad=true;break end end
 local signature=tostring(squad)..tostring(demolish)..tostring(self.ActionCount110)..tostring(compact)..tostring(tray)..tostring(size)..tostring(hasSelection)..tostring(state.Builder)..tostring(state.UnitCount)..tostring(state.BuildingType)..tostring(details)..tostring(state.Production)..tostring(underConstruction)..tostring(state.BuildMode)..tostring(self.More)..tostring(self.MapOpen)..tostring(overlay)..tostring(self.Menu.Visible)
 if signature==self.Signature and not self.Dirty then return end
 self.Signature=signature;self.Dirty=false
 local mobile=self.Options.Mobile or width<860;local short=height<440
 local narrow=mobile and width<520
 local dockBottom=narrow and height>600 and 190 or 12
 local available=math.max(220,width-(tray and 330 or(narrow and 24 or 184)))
 local dockWidth=math.min(760,available)
 local ordinary=state.UnitCount>0 and not state.Builder and not(state.FirstUnit and state.FirstUnit:GetAttribute("RTS_UnitType")=="King")
 local dockHeight=state.Builder and(short and 132 or 152)or(state.Building and(short and 154 or 180)or(ordinary and 114 or(short and 132 or 180)))
 if ordinary and not details then dockWidth=math.min(620,dockWidth);if self.More or squad then dockHeight=math.min(216,height-160)end end -- squad buttons are pinned for a Commander
 if state.Building and not state.Production and not details then dockHeight=short and 154 or 160 end
 if details then dockHeight=short and 174 or 236 end
 local selectionWidth=mobile and(narrow and 152 or 180)or math.min(256,math.max(220,dockWidth*.34))
 local compactLayout=compact and CompactDock.forActions(self.ActionCount110,width)
 if compactLayout then selectionWidth=compactLayout.Width;dockWidth=selectionWidth;dockHeight=compactLayout.Height
 elseif demolish then dockHeight+=46 end
 -- Reparent existing buttons; their callbacks/quotes remain the same.
 self.QuickActions.Parent=compact and r.Selection or r.Action
 self.Manage.Parent=compact and self.QuickActions or r.Selection
 r.Details.Parent=compact and self.QuickActions or r.Selection
 self.QuickButtons.Sell.Parent=compact and self.QuickActions or r.Selection
 self.Manage.LayoutOrder=1;r.Details.LayoutOrder=2
 if compactLayout then
  self.QuickActions.Position=UDim2.fromOffset(12,compactLayout.ActionY);self.QuickActions.Size=UDim2.new(1,-24,0,compactLayout.ActionHeight)
  self.QuickGrid.CellSize=UDim2.new(1/compactLayout.Columns,-6*(compactLayout.Columns-1)/compactLayout.Columns,0,44)
 else
  self.QuickActions.Position=UDim2.fromOffset(8,8);self.QuickActions.Size=UDim2.new(1,-16,1,-16);self.QuickGrid.CellSize=UDim2.new(.5,-3,0,44)
  local buttonBottom=demolish and -94 or -48
  self.Manage.Position=UDim2.new(.5,2,1,buttonBottom);self.Manage.Size=UDim2.new(.5,-14,0,44)
  r.Details.Position=UDim2.new(0,12,1,buttonBottom)
  self.QuickButtons.Sell.Size=UDim2.new(1,-24,0,40)
  self.QuickButtons.Sell.Position=UDim2.new(0,12,1,-48)
 end
 if state.BuildMode then dockWidth=selectionWidth;dockHeight=172 end
 r.Dock.Size=UDim2.fromOffset(dockWidth,dockHeight)
 r.Dock.AnchorPoint=Vector2.new(0,1)
 r.Dock.Position=UDim2.new(0,narrow and 12 or math.max(172,math.floor((width-dockWidth)/2)),1,-dockBottom)
 if tray or state.Building then r.Dock.AnchorPoint=Vector2.new(1,1);r.Dock.Position=UDim2.new(1,-12,1,-12)end
 -- pass 190: on short phone screens the dock covered half the battlefield; shrink it toward its bottom anchor
 local phoneScale=r.Dock:FindFirstChild("PhoneScale190")or Instance.new("UIScale")
 phoneScale.Name="PhoneScale190";phoneScale.Scale=(mobile and short)and math.clamp(height/510,.72,1)or 1;phoneScale.Parent=r.Dock
 self.MatchInfo.Visible=playing and not short
 r.Dock.Visible=playing and hasSelection and not overlay and not self.Menu.Visible and not(mobile and tray)
 
 self.Manage.Visible=state.Building~=nil and self.UpgradeVisible110==true and not state.BuildMode
 r.Details.Size=UDim2.new(state.Building and not self.UpgradeQuote and 1 or .5,state.Building and not self.UpgradeQuote and -24 or -14,0,44)
 local portraitSize=short and 44 or(selectionWidth<220 and 50 or 64)
 self.Portrait.Position=UDim2.fromOffset(10,12);self.Portrait.Size=UDim2.fromOffset(portraitSize,portraitSize)
 local textX=portraitSize+20
 self.Name.Position=UDim2.fromOffset(textX,short and 7 or 9);self.Name.Size=UDim2.new(1,-textX-8,0,short and 32 or 40);self.Name.TextSize=selectionWidth<220 and 16 or 19
 self.Role.Position=UDim2.fromOffset(textX,short and 41 or 51);self.Role.Size=UDim2.new(1,-textX-8,0,short and 18 or 28);self.Role.TextSize=11
 self.Health.Position=UDim2.fromOffset(12,short and 61 or 84)
 self.Vitals.Position=UDim2.fromOffset(12,short and 65 or 90);self.Vitals.Size=UDim2.new(1,-24,0,short and 16 or 22)
 self.Name.TextWrapped=true;self.Name.TextTruncate=Enum.TextTruncate.AtEnd
 r.Selection.Size=UDim2.fromOffset(selectionWidth,dockHeight);r.Selection.Position=UDim2.fromOffset(0,0);r.Selection.Visible=hasSelection
 self.Options.Player:SetAttribute("RTS_SelectedDockHeight110",r.Dock.Visible and dockHeight+dockBottom or 0)
 r.Action.Position=UDim2.fromOffset(selectionWidth+8,0);r.Action.Size=compact and UDim2.fromOffset(0,0)or UDim2.new(1,-selectionWidth-8,1,0);r.Action.Visible=not state.BuildMode and not compact
 r.Details.Visible=(state.Building~=nil or state.UnitCount==1 and not ordinary or details)and not state.BuildMode;r.Details.Text=state.Details and"Back"or"Details"
 self.QuickMove.Visible=state.Builder and not state.BuildMode
 self.KingCouncil.Visible=state.UnitCount==1 and state.FirstUnit~=nil and state.FirstUnit:GetAttribute("RTS_UnitType")=="King" and not state.BuildMode
 self.Rotate.Visible=state.BuildMode;self.Cancel.Visible=state.BuildMode
 r.Context.Visible=details and hasSelection and not state.BuildMode
 self.Tabs.Visible=false

 self:filterBuild()
 r.Stances.Visible=false;r.OldIdle.Visible=false;r.OldBack.Visible=false;r.Help.Visible=false;r.Speed.Visible=false;r.SpeedMenu.Visible=false
 r.Commands.Visible=state.UnitCount>0 and not details
 r.Commands.Size=UDim2.fromScale(1,1);r.Commands.ScrollingDirection=Enum.ScrollingDirection.Y;r.Commands.AutomaticCanvasSize=Enum.AutomaticSize.Y
 -- Direct formation choice stays next to the core orders; extras scroll on demand.
 if not self.CommandGrid then
  r.CommandLayout:Destroy()
  self.CommandGrid=make("UIGridLayout",r.Commands,{CellSize=UDim2.new(.25,-5,0,44),CellPadding=UDim2.fromOffset(5,6),SortOrder=Enum.SortOrder.LayoutOrder})
 end
 local columns=mobile and(r.Action.AbsoluteSize.X<260 and 2 or 3)or(ordinary and not self.More and 3 or 5)
 self.CommandGrid.CellSize=UDim2.new(1/columns,-5,0,44)
 for _,b in r.Commands:GetChildren()do if b:IsA("TextButton")then
  local order=({Move=1,Attack=2,Stop=3,Formation=4,More=5,Patrol=6,Follow=7,Stance=8,Cancel=9,Details=10,AddNearby=6,AssignSquad=11,SelectSquad=12,RegroupSquad=13,DetachSquad=14,SoundHorn=15,OperateHorn=16,Sell=17,SelectionTools=18,CombatOnly=19,SupportOnly=20,RemoveWorkers=21,RemoveKing=22,RemoveSupport=23,ClearQueued=24,OrderTools115=25,Behavior115=26,UnloadWagon=6})[b.Name]
  b.Visible=order~=nil and(order<=5 or self.More or b:GetAttribute("RTS_Pinned")==true)and(b.Name~="Details"or state.UnitCount==1);if order then b.LayoutOrder=order end
  style(b);b.Text=({Move="Move",Attack=mobile and"Attack"or"Attack [Q]",Stop="Stop",More=self.More and"Less"or"More",Formation="Formation",Patrol="Patrol",Follow="Follow",Stance="Stance",Cancel="Cancel",Details="Details"})[b.Name]or b.Text
  if b.Name=="Attack"then b.TextColor3=P.Bright end
 end end
 self.ActionHint.Visible=false
 self.QuickActions.Visible=compact
 self.QuickButtons.Sell.Visible=demolish
 local resourceWidth=math.min(mobile and 340 or 460,width-24)
 r.Top.Size=UDim2.fromOffset(resourceWidth,44);r.Top.Position=UDim2.fromOffset(12,short and 8 or 56)
 r.Gold.Size=UDim2.new(.47,-46,1,0);r.Gold.Position=UDim2.fromOffset(46,0);r.Gold.TextSize=14;r.Gold.Font=UI.Strong;r.Gold.TextColor3=P.Gold
 r.Housing.Size=UDim2.new(.26,-34,1,0);r.Housing.Position=UDim2.new(.47,34,0,0);r.Housing.TextSize=13;r.Housing.Font=UI.Body;r.Housing.TextColor3=P.Text
 r.Capacity.Visible=true;r.Capacity.Position=UDim2.new(.73,34,0,0);r.Capacity.Size=UDim2.new(.27,-42,1,0);r.Capacity.TextSize=12;r.Capacity.Font=UI.Body;r.Capacity.TextColor3=P.Muted;r.PlayerInfo.Visible=false
 self.Nav.Position=UDim2.new(1,-12,0,short and 8 or(width<600 and 104 or 56))
 local navHeight=44
 self.Nav.Size=UDim2.fromOffset(166,navHeight)
 self.MenuButton.Position=UDim2.fromOffset(102,0)
 for _,b in {self.KingButton,self.MapButton,self.MenuButton}do b.Size=UDim2.fromOffset(b.Size.X.Offset,navHeight)end
 self.Menu.Position=UDim2.new(1,0,0,navHeight+6)
 self.Menu.Size=UDim2.fromOffset(220,math.max(86,math.min(222,height-self.Nav.Position.Y.Offset-navHeight-18)))
 r.Minimap.AnchorPoint=mobile and Vector2.zero or Vector2.new(0,1)
 r.Minimap.Size=UDim2.fromOffset(mobile and 112 or 136,mobile and 112 or 136)
 r.Minimap.Position=mobile and UDim2.new(1,-124,0,width<620 and 136 or 104)or UDim2.new(1,-148,1,-12)
 r.Minimap.Visible=false;self.MapButton.Visible=false
 r.Placement.AnchorPoint=Vector2.new(.5,1);r.Placement.Position=UDim2.new(.5,0,1,-dockHeight-dockBottom-12);r.Placement.Size=UDim2.fromOffset(math.min(440,width-24),40);r.Placement.TextSize=12;r.Placement.TextWrapped=true
 r.Message.AnchorPoint=Vector2.new(.5,0);r.Message.Position=UDim2.new(.5,0,0,short and 64 or(width<600 and 156 or 112));r.Message.Size=UDim2.fromOffset(math.min(480,width-24),42);r.Message.ZIndex=950;r.Message.TextSize=14;r.Message.Font=UI.Body;r.Message.TextStrokeTransparency=1;r.Message.BackgroundColor3=P.Panel;r.Message.BackgroundTransparency=.14;UI.panel(r.Message)
 r.ProductionTitle.Visible=false;r.ProductionClose.Visible=false;r.ProductionInfo.Visible=false;r.RallyHint.Visible=false
 self:phoneLayout(mobile and short,state,phoneScale,width)
end
-- Phones (touch, landscape under 440px tall): icons instead of words and nothing large over the battlefield.
local function glyphIcon(parent,draw)
 local f=make("Frame",parent,{Name="PhoneGlyph",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(24,24),BackgroundTransparency=1,ZIndex=(parent.ZIndex or 1)+1})
 draw(f,function(x,y,w,h,rot)return make("Frame",f,{Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(w,h),Rotation=rot or 0,BackgroundColor3=P.Text,BorderSizePixel=0,ZIndex=f.ZIndex})end)
 return f
end
function Hud:phoneLayout(phone,state,phoneScale,width)
 local r=self.Refs
 if not self.PhoneIcons then
  self.PhoneIcons={
   King=UI.icon(self.KingButton,"Crown",26),
   Menu=glyphIcon(self.MenuButton,function(_,bar)for i=0,2 do bar(.12,.18+i*.28,.76,.12)end end),
   Rotate=glyphIcon(self.Rotate,function(f,bar)
    local ring=make("Frame",f,{Position=UDim2.fromScale(.12,.12),Size=UDim2.fromScale(.76,.76),BackgroundTransparency=1,ZIndex=f.ZIndex})
    make("UICorner",ring,{CornerRadius=UDim.new(1,0)});make("UIStroke",ring,{Color=P.Text,Thickness=2.5})
    bar(.56,.02,.3,.3,45).BackgroundColor3=P.Raised -- gap in the ring
    bar(.62,.06,.26,.1,30);bar(.74,.1,.1,.26,30)       -- arrow head
   end),
  }
  for _,i in self.PhoneIcons do i.AnchorPoint=Vector2.new(.5,.5);i.Position=UDim2.fromScale(.5,.5)end
 end
 self.PhoneNav=phone
 for _,i in self.PhoneIcons do i.Visible=phone end
 self.KingButton.Text=phone and""or"King";self.MenuButton.Text=phone and""or"Menu"
 self.KingButton.Size=UDim2.fromOffset(phone and 44 or 96,44);self.MenuButton.Size=UDim2.fromOffset(phone and 44 or 64,44)
 if phone then
  self.MenuButton.Position=UDim2.fromOffset(50,0);self.Nav.Size=UDim2.fromOffset(94,44)
  r.Top.Size=UDim2.fromOffset(math.min(240,width-24),40)
  phoneScale.Scale=math.clamp(self.Options.Gui.AbsoluteSize.Y/560,.6,1)
 end
 -- order buttons: icons for the five core orders (the rest stay words under "+")
 self.CommandIcons=self.CommandIcons or{}
 for name,kind in {Move="Flag",Attack="Sword",Formation="Army"}do local btn=r.Commands:FindFirstChild(name)
  if btn then local icon=self.CommandIcons[name]or UI.icon(btn,kind,24);icon.AnchorPoint=Vector2.new(.5,.5);icon.Position=UDim2.fromScale(.5,.5);icon.Visible=phone;self.CommandIcons[name]=icon;if phone then btn.Text=""end end
 end
 local stop=r.Commands:FindFirstChild("Stop")
 if stop then
  self.CommandIcons.Stop=self.CommandIcons.Stop or glyphIcon(stop,function(_,bar)bar(.22,.22,.56,.56)end)
  self.CommandIcons.Stop.Visible=phone;if phone then stop.Text=""end
 end
 if phone and self.MoreButton then self.MoreButton.Text=self.More and"−"or"+";self.MoreButton.TextSize=22 end
 -- messages sit under the tutorial strip on phones instead of on top of it
 if phone then r.Message.Position=UDim2.new(.5,0,0,126);r.Message.Size=UDim2.fromOffset(math.min(360,width-24),36);r.Message.TextSize=13 end
 -- selection card: name, health bar and buttons only; role and vitals text stay on bigger screens
 self.Role.Visible=not phone;self.Vitals.Visible=not phone
 if phone and r.Details.Visible then r.Details.Text=state.Details and"‹"or"i";r.Details.Font=Enum.Font.BuilderSansBold;r.Details.TextSize=20 end
 -- placing a building: only two small icon buttons, bottom centre, so the plot you tap stays visible
 local placing=phone and state.BuildMode
 self.Portrait.Visible=not placing;self.Name.Visible=not placing;self.Health.Visible=not placing
 self.Cancel.Text=placing and"×"or"Cancel";self.Rotate.Text=placing and""or"Rotate";self.PhoneIcons.Rotate.Visible=placing
 if placing then
  phoneScale.Scale=1
  r.Dock.Size=UDim2.fromOffset(112,56);r.Dock.AnchorPoint=Vector2.new(.5,1);r.Dock.Position=UDim2.new(.5,0,1,-8)
  r.Selection.Size=UDim2.fromScale(1,1)
  self.Rotate.Size=UDim2.new(.5,-9,0,44);self.Rotate.Position=UDim2.fromOffset(6,6)
  self.Cancel.Size=UDim2.new(.5,-9,0,44);self.Cancel.Position=UDim2.new(.5,3,0,6);self.Cancel.TextSize=24;self.Cancel.Font=Enum.Font.BuilderSansBold
  r.Placement.AnchorPoint=Vector2.new(.5,0);r.Placement.Position=UDim2.new(.5,0,0,54);r.Placement.Size=UDim2.fromOffset(math.min(300,width-24),30)
 else
  self.Rotate.Size=UDim2.new(.5,-14,0,44);self.Rotate.Position=UDim2.new(0,12,1,-48)
  self.Cancel.Size=UDim2.new(.5,-14,0,44);self.Cancel.Position=UDim2.new(.5,2,1,-48);self.Cancel.TextSize=12;self.Cancel.Font=UI.Strong
 end
end
-- Phones: the RTS has no use for Roblox's jump button during a match; restore jumping outside matches.
function Hud:phoneJump(playing)
 local touch=require(game:GetService("ReplicatedStorage").RTS.RTSInput216).touch()
 local character=self.Options.Player.Character;local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 local off=touch and playing and humanoid~=nil
 if humanoid==self.JumpHumanoid and off==self.JumpOff then return end
 if self.JumpHumanoid and self.JumpHumanoid.Parent and self.JumpSaved then
  self.JumpHumanoid.JumpPower=self.JumpSaved[1];self.JumpHumanoid.JumpHeight=self.JumpSaved[2]
 end
 self.JumpHumanoid,self.JumpOff,self.JumpSaved=humanoid,off,nil
 if off then self.JumpSaved={humanoid.JumpPower,humanoid.JumpHeight};humanoid.JumpPower=0;humanoid.JumpHeight=0 end
end
function Hud:demolitionLabel(building)
 if self.SellBuilding==building and os.clock()<(self.SellUntil or 0)then
  return building:GetAttribute("RTS_BuildingType")=="Castle" and "Confirm · lose castle" or "Confirm demolition"
 end
 return "Demolish"
end
function Hud:confirmDemolition(building)
 if not GameplayRules.canDemolish(self.Options.Constants,building,self.Options.Player.UserId)then return false end
 if self.SellBuilding==building and os.clock()<(self.SellUntil or 0)then
  self.SellBuilding=nil
  self.Options.SellBuilding(building)
  return true
 end
 self.SellBuilding=building;self.SellUntil=os.clock()+4
 return false
end
function Hud:updateBuildingActions(state)
 local b=state.Building;local kind=state.BuildingType;local C=self.Options.Constants
 local q=BuildingActions.upgrade(C,b,self.Options.Gold(),self.Options.Perk(),self.Options.HasResearch)
 if b:GetAttribute("RTS_OwnerUserId")~=self.Options.Player.UserId then q=nil end
 -- double-clicked group: one button upgrades every building in it that can upgrade, for the summed price
 local group=q and self.Options.Group and self.Options.Group()or{}
 if #group>1 then
  local list,total,first={},0,nil
  for _,g in group do
   if g.Parent and g:GetAttribute("RTS_BuildingType")==kind and g:GetAttribute("RTS_OwnerUserId")==self.Options.Player.UserId then
    local gq=BuildingActions.upgrade(C,g,math.huge,self.Options.Perk(),self.Options.HasResearch) -- gold is checked on the sum below
    if gq and gq.Enabled and gq.Cost and not gq.ResearchId then list[#list+1]=g;total+=gq.Cost;first=first or gq end
   end
  end
  if #list>1 then
   local gold=self.Options.Gold()or 0
   local reason=gold<total and("Need "..math.ceil(total-gold).." more gold")or nil
   q={Label=string.format("Upgrade %d · %dG",#list,total),Enabled=not reason,Reason=reason,Cost=total,Time=first.Time,Summary=first.Summary,Group=list}
  end
 end
 self.UpgradeQuote=q;self.UpgradeVisible110=q~=nil and q.Reason~="Fully upgraded"
 self.Manage.Visible=self.UpgradeVisible110 and not state.BuildMode;self.Manage.Text=q and q.Label or""
 self.Refs.Details.Size=UDim2.new(q and .5 or 1,q and -14 or -24,0,44)
 self.Manage.Active=q==nil or q.Enabled;self.Manage.AutoButtonColor=self.Manage.Active
 self.Manage.TextColor3=self.Manage.Active and P.Gold or P.Muted
 local ready=b:GetAttribute("RTS_UnderConstruction")~=true and b:GetAttribute("RTS_OwnerUserId")==self.Options.Player.UserId
 local research=false
 for _,id in C.UpgradeOrder do if require(script.Parent.RTSResearchRules78).supports(C.Upgrades[id],kind)then research=true;break end end
 local node=WallRules.isNode(kind);local pair=self.Options.WallPair();local linked=pair and self.Options.WallLinked(b,pair)
 local count=node and self.Options.WallCount(b)or 0
 local occupancy=b:GetAttribute("RTS_GarrisonCount")or 0
 local visible={Research=research,Spells=kind=="SpellFactory",Invest=kind=="Market"or kind=="Bank",Garrison=C.Garrison.Buildings[kind]~=nil,Connect=node and not linked,Disconnect=node and((pair~=nil and linked)or(pair==nil and count>0)),Chain=kind=="HarborChainPost"or kind=="ChainBuoy",Sell=not state.BuildMode and GameplayRules.canDemolish(C,b,self.Options.Player.UserId)}
 for id,button in self.QuickButtons do
  button.Visible=ready and visible[id]==true
  local enabled=id~="Garrison"or occupancy>0
  button.Active=enabled;button.AutoButtonColor=enabled;button.TextColor3=enabled and P.Text or P.Muted
 end
 local actionCount=1+(self.UpgradeVisible110 and 1 or 0)
 for _,button in self.QuickButtons do if button.Visible then actionCount+=1 end end
 if self.ActionCount110~=actionCount then self.ActionCount110=actionCount;self.Dirty=true end
 self.QuickButtons.Invest.Text=kind=="Bank"and"Loans"or"Investments"
 self.QuickButtons.Garrison.Text="Unload · "..occupancy
 self.QuickButtons.Connect.Text=pair and"Connect pair"or"Connect…"
 self.QuickButtons.Disconnect.Text=pair and"Disconnect pair"or(kind=="LinkedWall"and"Disconnect wall"or"Disconnect walls")
 self.QuickButtons.Chain.Text=b:GetAttribute("RTS_ChainCut")==true and"Repair chain"or b:GetAttribute("RTS_ChainLowered")==true and"Raise chain"or"Lower chain"
 self.QuickButtons.Sell.Text=self:demolitionLabel(b)
end
return Hud

