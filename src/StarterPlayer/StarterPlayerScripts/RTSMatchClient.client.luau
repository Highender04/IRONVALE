-- Match presentation and opening guidance. Phase changes always come from the server.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local events = game:GetService("ReplicatedStorage"):WaitForChild("RTS"):WaitForChild("Events")
local action = events:WaitForChild("MatchAction",60)
local stateRemote = events:WaitForChild("MatchState")
local snapshotRemote = events:WaitForChild("GetMatchState")
local Constants=require(game.ReplicatedStorage.RTS:WaitForChild("Constants"))
local MapPreview=require(game.ReplicatedStorage.RTS:WaitForChild("RTSMapPreview"))
local MapNames=require(game.ReplicatedStorage.RTS:WaitForChild("RTSMapNames216"))
local MatchStage=require(game.ReplicatedStorage.RTS:WaitForChild("RTSMatchStage")) -- versus screen and victory stage
local previous = playerGui:FindFirstChild("RTSMatchGui")
if previous then previous:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "RTSMatchGui", false, 50
gui.Parent = playerGui
local staleMatte=playerGui:FindFirstChild("IronvaleMatchMatte")
if staleMatte then staleMatte:Destroy()end
local matte=Instance.new("ScreenGui")
matte.Name="IronvaleMatchMatte";matte.ResetOnSpawn=false;matte.DisplayOrder=49
matte.ScreenInsets=Enum.ScreenInsets.None;matte.ClipToDeviceSafeArea=false;matte.Enabled=false;matte.Parent=playerGui
gui.Destroying:Connect(function()matte:Destroy()end)
local UI=require(game.ReplicatedStorage.RTS:WaitForChild("IronvaleUI"))
local latest = nil
local colors={Panel=UI.C.Panel,Gold=UI.C.Gold,Text=UI.C.Text,Blue=UI.C.Raised}

local function rounded(object)
	local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0,14); corner.Parent = object
end
local function label(parent, name, position, size, textSize)
	local object = Instance.new("TextLabel")
	object.Name, object.Position, object.Size = name, position, size
	object.BackgroundTransparency, object.TextColor3 = 1, colors.Text
	object.Font, object.TextSize, object.TextWrapped = Enum.Font.BuilderSansMedium, textSize or 18, true
	object.Text = ""; object.Parent = parent
	return object
end
local function button(parent, name, text, position, size, color)
	local object = Instance.new("TextButton")
	object.Name, object.Text, object.Position, object.Size = name, text, position, size
	object.BackgroundColor3, object.TextColor3 = color or colors.Blue, colors.Text
	object.Font, object.TextSize, object.BorderSizePixel = Enum.Font.FredokaOne, 16, 0
	object.TextWrapped=true
 UI.button(object,name=="ReadyButton"); object.Parent = parent
	return object
end
local backdrop = Instance.new("Frame")
backdrop.Name, backdrop.Size = "Backdrop", UDim2.fromScale(1,1)
backdrop.BackgroundColor3, backdrop.BackgroundTransparency, backdrop.BorderSizePixel = Color3.new(0,0,0), 0.25, 0
backdrop.Visible = false; backdrop.Parent = gui
local panel = Instance.new("Frame")
panel.Name, panel.AnchorPoint, panel.Position, panel.Size = "MatchPanel", Vector2.new(0.5,0.5), UDim2.fromScale(0.5,0.5), UDim2.fromScale(0.86,0.85)
panel.BackgroundColor3, panel.BorderSizePixel = colors.Panel, 0
rounded(panel); panel.Parent = backdrop
local sizeConstraint = Instance.new("UISizeConstraint"); sizeConstraint.MaxSize = Vector2.new(900,650); sizeConstraint.Parent = panel
backdrop:SetAttribute("NonExclusive",true);UI.modal(backdrop,panel)
local fullShade=UI.make("Frame",matte,{Name="FullViewportShade",Size=UDim2.fromScale(1,1),BackgroundColor3=UI.C.Ink,BackgroundTransparency=backdrop.BackgroundTransparency,BorderSizePixel=0})
UI.make("UIGradient",fullShade,{Rotation=90,Color=ColorSequence.new(Color3.fromRGB(21,30,35),Color3.fromRGB(10,18,22))})
backdrop.BackgroundTransparency=1
backdrop:GetPropertyChangedSignal("Visible"):Connect(function()matte.Enabled=backdrop.Visible end)
local title = label(panel,"Title",UDim2.new(0.05,0,0.04,0),UDim2.fromScale(0.9,0.09),30)
title.Font, title.TextColor3 = UI.Heading, UI.C.Bright
local message = label(panel,"Message",UDim2.new(0.05,0,0.14,0),UDim2.fromScale(0.9,0.1),17)
local roster = label(panel,"Roster",UDim2.new(0.05,0,0.25,0),UDim2.fromScale(0.9,0.17),18)
local readyRoster=UI.make("ScrollingFrame",panel,{Name="ReadyCompanies",Position=UDim2.new(.05,0,0,110),Size=UDim2.new(.9,0,1,-240),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,Visible=false})
local readyGrid=UI.make("UIGridLayout",readyRoster,{CellPadding=UDim2.fromOffset(8,6),CellSize=UDim2.new(.5,-4,0,60),SortOrder=Enum.SortOrder.LayoutOrder})
local rosterCards={}
local timer = label(panel,"Timer",UDim2.new(0.05,0,0.43,0),UDim2.fromScale(0.9,0.07),22)
timer.TextColor3 = colors.Gold
local cards = Instance.new("ScrollingFrame"); cards.CanvasSize=UDim2.new();cards.AutomaticCanvasSize=Enum.AutomaticSize.Y;cards.ScrollBarThickness=3;cards.ScrollingDirection=Enum.ScrollingDirection.Y;cards.BorderSizePixel=0;cards.ClipsDescendants=true;cards.Active=true;cards.Name="Maps";cards.Position=UDim2.fromScale(0.05,0.53);cards.Size=UDim2.fromScale(0.9,0.22);cards.BackgroundTransparency=1;cards.Parent=panel
local layout=Instance.new("UIGridLayout");layout.CellPadding=UDim2.fromOffset(10,0);layout.CellSize=UDim2.new(0.5,-5,1,0);layout.Parent=cards
local readyButton=button(panel,"ReadyButton","READY",UDim2.fromScale(0.51,0.82),UDim2.fromScale(0.43,0.09),UI.C.Gold)
local leaveButton=button(panel,"LeaveButton","BACK TO LOBBY",UDim2.fromScale(0.06,0.82),UDim2.fromScale(0.43,0.09),UI.C.Raised)
readyButton.TextColor3=UI.C.Text
-- Singleplayer: start as soon as the battlefield is built instead of waiting for the load check.
local startNow=button(panel,"StartNowButton","START NOW",UDim2.fromScale(0.51,0.82),UDim2.fromScale(0.43,0.09),UI.C.Gold);startNow.Visible=false
startNow.Activated:Connect(function()if action then action:FireServer("StartNow")end;startNow.Text="Starting…"end)
local ordersButton=button(panel,"DailyOrders","Daily orders",UDim2.new(.05,0,1,-136),UDim2.new(.9,0,0,44));ordersButton.Visible=false
ordersButton.Activated:Connect(function()local event=player.PlayerScripts:FindFirstChild("RTSOpenOrders");if event then event:Fire()end end)
local ordersMenuButton=button(gui,"DailyOrdersMenu","Daily orders",UDim2.new(),UDim2.fromOffset(1,44));ordersMenuButton.Visible=false;ordersMenuButton.LayoutOrder=24
ordersMenuButton.Activated:Connect(function()
 local event=player.PlayerScripts:FindFirstChild("RTSOpenOrders");if event then event:Fire()end
 if ordersMenuButton.Parent:IsA("GuiObject")then ordersMenuButton.Parent.Visible=false end
end)
local orderReward
local matchReward -- pass 232: what this match paid, shown on the results screen
local resultsSeenRound
events:WaitForChild("ProfileChanged").OnClientEvent:Connect(function(profile)orderReward=profile.ChallengeReward;matchReward=profile.ProgressionReward end)
local covenant=button(panel,"ReadyCovenant","Review covenant  ›",UDim2.new(.25,0,1,-112),UDim2.new(.5,0,0,44))
covenant.Activated:Connect(function()local e=player.PlayerScripts:FindFirstChild("RTSOpenCovenant");if e then e:Fire()end end)
local stage=label(panel,"Stage",UDim2.new(.05,0,0,12),UDim2.new(.9,0,0,14),10);stage.TextColor3=UI.C.Muted;stage.Text="MUSTER  /  CHOOSE THE FIELD  /  MARCH"
local resultStats=Instance.new("Frame");resultStats.Name="BattleRecord";resultStats.Position=UDim2.new(.05,0,0,122);resultStats.Size=UDim2.new(.9,0,0,72);resultStats.BackgroundTransparency=1;resultStats.Visible=false;resultStats.Parent=panel
local statGrid=Instance.new("UIGridLayout");statGrid.CellSize=UDim2.new(.25,-6,1,0);statGrid.CellPadding=UDim2.fromOffset(8,0);statGrid.SortOrder=Enum.SortOrder.LayoutOrder;statGrid.Parent=resultStats
local statValues={}
for i,key in ipairs({"GoldEarned","UnitsLost","UnitsDefeated","BuildingsDestroyed"})do
 local f=UI.make("Frame",resultStats,{Name=key,LayoutOrder=i,BackgroundTransparency=1})
 if i>1 then UI.make("Frame",f,{Name="ColumnRule",Position=UDim2.new(0,-4,.15,0),Size=UDim2.new(0,1,.7,0),BackgroundColor3=UI.C.Edge,BackgroundTransparency=.45,BorderSizePixel=0})end
 statValues[key]=UI.text(f,"Value","0",26,{Font=UI.Heading,TextColor3=UI.C.Bright,Position=UDim2.fromOffset(10,7),Size=UDim2.new(1,-20,0,30),TextXAlignment=Enum.TextXAlignment.Center})
 UI.text(f,"Caption",({"Gold earned","Troops lost","Enemies defeated","Buildings razed"})[i],12,{TextColor3=UI.C.Muted,Position=UDim2.new(0,8,1,-28),Size=UDim2.new(1,-16,0,22),TextXAlignment=Enum.TextXAlignment.Center})
end
-- pass 216: army value over the match (server samples every 15 s), you vs the strongest enemy team
local GRAPH_EXTRA=90
local armyGraph=UI.make("Frame",panel,{Name="ArmyTimeline",BackgroundTransparency=1,Visible=false})
local armyCaption=UI.text(armyGraph,"Caption","",11,{TextColor3=UI.C.Muted,Size=UDim2.new(1,0,0,16),TextXAlignment=Enum.TextXAlignment.Left})
local armyBars=UI.make("Frame",armyGraph,{Name="Bars",Position=UDim2.fromOffset(0,18),Size=UDim2.new(1,0,1,-18),BackgroundTransparency=1})
local function drawArmy(row)
 armyBars:ClearAllChildren()
 local mine,theirs=row and row.Army or{},row and row.EnemyArmy or{}
 local n=math.max(#mine,#theirs)
 armyGraph:SetAttribute("HasData",n>=2)
 if n<2 then return end
 local cols=math.min(n,30);local top=1
 for i=1,n do top=math.max(top,mine[i]or 0,theirs[i]or 0)end
 for c=1,cols do
  local i=math.max(1,math.round(c*n/cols))
  for k,v in {mine[i]or 0,theirs[i]or 0}do
   UI.make("Frame",armyBars,{Name=(k==1 and"You"or"Enemy")..c,AnchorPoint=Vector2.new(0,1),Position=UDim2.new((c-1)/cols+(k-1)/(cols*2),0,1,0),
    Size=UDim2.new(1/(cols*2),-1,v/top,0),BorderSizePixel=0,BackgroundColor3=k==1 and Color3.fromRGB(70,145,231)or Color3.fromRGB(224,89,80)})
  end
 end
 armyCaption.Text=string.format("Army value over %d min · blue: you · red: strongest enemy · peak %d gold",math.ceil(n*(row.SampleSeconds or 15)/60),top)
end
-- One concrete lesson from the match, or nil (then the older highlight text is used).
local function battleTip(state,row)
 local lost=not state.Won
 if lost and(row.LostToCastle or 0)>=5 then return string.format("%d troops fell to Castle fire. Bring siege first.",row.LostToCastle)end
 local mineFarms,theirFarms=row.PeakFarms or 0,0
 for _,r in state.Results or{}do if r.Team~=row.Team then theirFarms=math.max(theirFarms,r.PeakFarms or 0)end end
 if theirFarms>=mineFarms+2 then return string.format("Your Farms peaked at %d; theirs at %d. Expand earlier.",mineFarms,theirFarms)end
 if lost and mineFarms<4 then return string.format("Only %d Farms at your peak. Build 4-6 early.",mineFarms)end
 local a,e=row.Army or{},row.EnemyArmy or{}
 local mineEnd,theirEnd=a[#a]or 0,e[#e]or 0
 if lost and theirEnd>100 and theirEnd>mineEnd*1.5 then return string.format("Their army ended worth %d gold, yours %d.",theirEnd,mineEnd)end
 return nil
end
local mapSignature=""
local mapButtons={}
local legend=label(panel,"MapLegend",UDim2.new(.04,0,0,84),UDim2.new(.92,0,0,18),11)
legend.RichText=true
legend.Text='<font color="#4691E7">Blue</font> / <font color="#E05950">red</font> castles · <font color="#EAC053">gold</font> farm fields · north is up'
legend.Visible=false
local inspectShade=Instance.new("Frame");inspectShade.Name="MapInspection";inspectShade.Size=UDim2.fromScale(1,1);inspectShade.BackgroundColor3=Color3.new();inspectShade.BackgroundTransparency=.15;inspectShade.BorderSizePixel=0;inspectShade.Active=true;inspectShade.ZIndex=120;inspectShade.Visible=false;inspectShade.Parent=gui
local inspectPanel=Instance.new("Frame");inspectPanel.Name="PreviewPanel";inspectPanel.AnchorPoint=Vector2.new(.5,.5);inspectPanel.Position=UDim2.fromScale(.5,.5);inspectPanel.Size=UDim2.fromScale(.92,.94);inspectPanel.BackgroundColor3=colors.Panel;inspectPanel.BorderSizePixel=0;inspectPanel.ZIndex=121;rounded(inspectPanel);inspectPanel.Parent=inspectShade;UI.modal(inspectShade,inspectPanel)
local inspectLimit=Instance.new("UISizeConstraint");inspectLimit.MaxSize=Vector2.new(760,720);inspectLimit.Parent=inspectPanel
local inspectTitle=label(inspectPanel,"MapTitle",UDim2.fromOffset(16,10),UDim2.new(1,-32,0,28),23);inspectTitle.Font=UI.Heading;inspectTitle.TextColor3=colors.Gold;inspectTitle.ZIndex=123
local inspectDescription=label(inspectPanel,"Description",UDim2.fromOffset(16,42),UDim2.new(1,-32,0,36),14);inspectDescription.ZIndex=123
local inspectLegend=label(inspectPanel,"Legend",UDim2.fromOffset(16,80),UDim2.new(1,-32,0,16),11);inspectLegend.RichText=true;inspectLegend.Text=legend.Text;inspectLegend.ZIndex=123
local inspectBack=button(inspectPanel,"ClosePreview","BACK",UDim2.new(0,16,1,-56),UDim2.fromOffset(100,44));inspectBack.ZIndex=123
local inspectVote=button(inspectPanel,"VotePreview","VOTE FOR THIS MAP",UDim2.new(1,-198,1,-56),UDim2.fromOffset(182,44),Color3.fromRGB(67,108,79));inspectVote.ZIndex=123;inspectVote.TextSize=13;UI.button(inspectVote,true)
local inspectTimer=label(inspectPanel,"TimeRemaining",UDim2.new(1,-148,0,10),UDim2.fromOffset(132,28),16);inspectTimer.TextColor3=colors.Gold;inspectTimer.ZIndex=123
local inspectView,inspectedMap
local layoutMaps
local function closeInspector()
 inspectShade.Visible=false;inspectedMap=nil
 if inspectView then inspectView:Destroy();inspectView=nil end
end
local function refreshInspector()
 if not inspectShade.Visible or not inspectedMap or not latest then return end
 if latest.Phase~="Voting"and latest.Phase~="Countdown"then closeInspector();return end
 inspectTimer.Text=tostring(math.max(0,math.ceil((latest.Deadline or 0)-workspace:GetServerTimeNow()))).." seconds"
 local voted=latest.Vote==inspectedMap.Name
 inspectVote.Text=latest.Phase=="Countdown"and"The banners are rising"or(voted and"YOUR VOTE"or"VOTE FOR THIS MAP")
 inspectVote.Active=latest.Phase=="Voting";inspectVote.AutoButtonColor=inspectVote.Active
end
local function showInspector(map)
 if not latest or(latest.Phase~="Voting"and latest.Phase~="Countdown")then return end
 closeInspector();inspectedMap=map;inspectShade.Visible=true
 inspectTitle.Text=MapNames.display(map.Name)
 local author=MapNames.author(map.Name)
 inspectDescription.Text=(author and("Map by "..author..". ")or"")..(map.Description or"")
 inspectView=MapPreview.mount(inspectPanel,map.Preview or map.Name);inspectView.ZIndex=122
 inspectView.Position=UDim2.fromOffset(16,100);inspectView.Size=UDim2.new(1,-32,1,-164)
 refreshInspector()
 if layoutMaps then layoutMaps()end
end
inspectBack.Activated:Connect(closeInspector)
inspectVote.Activated:Connect(function()
 if latest and latest.Phase=="Voting"and inspectedMap then action:FireServer("Vote",inspectedMap.Name)end
end)
layoutMaps=function()
 local short=gui.AbsoluteSize.Y<500
 stage.Visible=false
 local voting=latest and(latest.Phase=="Voting"or latest.Phase=="Countdown")
 local countdown=latest and latest.Phase=="Countdown"
 local columns=countdown and 1 or (gui.AbsoluteSize.X<400 and 1 or short and gui.AbsoluteSize.X>=850 and 4 or 2)
 local readyCount=latest and #(latest.Participants or {}) or 0
 local readyColumns=(readyCount<=1 or gui.AbsoluteSize.X<500) and 1 or 2
 readyGrid.FillDirectionMaxCells=readyColumns
 readyGrid.CellSize=UDim2.new(1/readyColumns,-6,0,57)
 readyRoster.Visible=latest~=nil and latest.Phase=="Ready"
 layout.FillDirectionMaxCells=columns;layout.SortOrder=Enum.SortOrder.LayoutOrder
 local usable=panel.AbsoluteSize.Y-(short and 138 or 172)
 local rows=countdown and 1 or math.max(1,math.ceil((latest and #(latest.Maps or {}) or 0)/columns))
 local cardHeight=math.floor((usable-(rows-1)*10)/rows)
 layout.CellPadding=UDim2.fromOffset(10,10);layout.CellSize=UDim2.new(1/columns,-10,0,math.clamp(cardHeight,112,countdown and 540 or 342))
 legend.Visible=voting==true;legend.Position=UDim2.new(.04,0,0,short and 58 or 84)
 if voting then
  panel.Size=UDim2.fromScale(.94,.92)
  sizeConstraint.MaxSize=Vector2.new(1100,780)
  title.Position=UDim2.new(.04,0,0,10);title.Size=UDim2.new(1,-192,0,short and 24 or 30);title.TextSize=short and 21 or 27;title.TextXAlignment=Enum.TextXAlignment.Left
  message.Position=UDim2.new(.04,0,0,short and 36 or 44);message.Size=UDim2.new(.92,0,0,short and 20 or 36);message.TextSize=short and 12 or 15
  roster.Visible=false
  timer.Position=UDim2.new(1,-150,0,12);timer.Size=UDim2.fromOffset(132,28);timer.TextSize=short and 18 or 21
  cards.Position=UDim2.new(.04,0,0,short and 78 or 108);cards.Size=UDim2.new(.92,0,1,short and -138 or -172)
  leaveButton.Position=UDim2.new(.04,0,1,-54);leaveButton.Size=UDim2.fromOffset(184,44);leaveButton.TextSize=13
 else
  panel.Size=UDim2.fromScale(.9,.92)
  title.Position=UDim2.new(.05,0,0,20);title.Size=UDim2.new(.9,0,0,36);title.TextXAlignment=Enum.TextXAlignment.Center
  message.Position=UDim2.new(.05,0,0,66);message.Size=UDim2.new(.9,0,0,40)
  if latest and latest.Phase=="Ready" then
   local readyRows=math.max(1,math.ceil(readyCount/readyColumns))
   local height=math.clamp(222+readyRows*63,286,600)
   sizeConstraint.MaxSize=Vector2.new(readyCount<=1 and 590 or 760,height)
   readyRoster.Size=UDim2.new(.9,0,0,math.max(51,math.min(readyRows*63,panel.AbsoluteSize.Y-217)))
  end
  roster.Visible=not(latest and latest.Phase=="Ready");roster.Position=UDim2.new(.05,0,0,110);roster.Size=UDim2.new(.9,0,1,latest and latest.Phase=="Ready"and -236 or -180)
  timer.Position=UDim2.new(.05,0,1,-86);timer.Size=UDim2.new(.9,0,0,24)
  if latest and latest.Phase=="Results"then
   title.Position=UDim2.new(.05,0,0,12);message.Position=UDim2.new(.05,0,0,47);message.Size=UDim2.new(.9,0,0,35)
   roster.Position=UDim2.new(.05,0,0,88);roster.Size=UDim2.new(.9,0,0,24)
   local tiny=panel.AbsoluteSize.Y<330
   if tiny then roster.Position=UDim2.new(.05,0,0,82);roster.Size=UDim2.new(.9,0,0,20)end
   local portrait=gui.AbsoluteSize.X<560 and not tiny
   statGrid.CellSize=portrait and UDim2.new(.5,-6,.5,-4)or UDim2.new(.25,-6,1,0);statGrid.FillDirectionMaxCells=portrait and 2 or 4
   resultStats.Position=UDim2.new(.05,0,0,tiny and 108 or 124);resultStats.Size=UDim2.new(.9,0,0,portrait and 132 or tiny and 44 or short and 62 or 72)
   for _,value in statValues do
    value.TextSize=tiny and 18 or 26;value.Position=UDim2.fromOffset(10,tiny and 2 or 7);value.Size=UDim2.new(1,-20,0,tiny and 22 or 30)
    local caption=value.Parent:FindFirstChild("Caption");if caption then caption.Position=UDim2.new(0,8,1,tiny and -20 or -28);caption.Size=UDim2.new(1,-16,0,tiny and 16 or 22)end
   end
   -- daily orders share the row with the covenant for the next battle (chosen here; no ready step before the ballot)
   local half=covenant.Visible
   ordersButton.Position=UDim2.new(.05,0,1,-136);ordersButton.Size=UDim2.new(half and .44 or .9,0,0,44)
   covenant.Position=UDim2.new(.51,0,1,-136);covenant.Size=UDim2.new(.44,0,0,44)
   local graphTop=resultStats.Position.Y.Offset+resultStats.Size.Y.Offset+10
   local graphHeight=panel.AbsoluteSize.Y-136-8-graphTop
   armyGraph.Position=UDim2.new(.05,0,0,graphTop);armyGraph.Size=UDim2.new(.9,0,0,math.max(0,graphHeight))
   armyGraph.Visible=armyGraph:GetAttribute("HasData")==true and graphHeight>=50
  end
 end
  message.TextWrapped=not(short and voting);message.TextTruncate=short and voting and Enum.TextTruncate.AtEnd or Enum.TextTruncate.None
 local sideBySide=short and gui.AbsoluteSize.X>=620
 if sideBySide then
  local square=math.max(100,inspectPanel.AbsoluteSize.Y-32);local x=square+32
  inspectTitle.Position=UDim2.fromOffset(x,12);inspectTitle.Size=UDim2.new(1,-x-16,0,28);inspectTitle.TextSize=20
  inspectDescription.Position=UDim2.fromOffset(x,46);inspectDescription.Size=UDim2.new(1,-x-16,0,64)
  inspectDescription.TextXAlignment=Enum.TextXAlignment.Left
  inspectLegend.Position=UDim2.fromOffset(x,116);inspectLegend.Size=UDim2.new(1,-x-16,0,32)
  inspectTimer.Position=UDim2.fromOffset(x,152);inspectTimer.Size=UDim2.new(1,-x-16,0,22)
  inspectVote.Position=UDim2.new(0,x,1,-56);inspectVote.Size=UDim2.fromOffset(164,44)
  inspectBack.Position=UDim2.new(1,-116,1,-56);inspectBack.Size=UDim2.fromOffset(100,44)
  if inspectView then inspectView.Position=UDim2.fromOffset(16,16);inspectView.Size=UDim2.fromOffset(square,square)end
 else
  inspectTitle.Position=UDim2.fromOffset(16,10);inspectTitle.Size=UDim2.new(1,-192,0,28);inspectTitle.TextSize=23
  inspectDescription.Position=UDim2.fromOffset(16,42);inspectDescription.Size=UDim2.new(1,-32,0,36);inspectDescription.TextXAlignment=Enum.TextXAlignment.Center
  inspectLegend.Position=UDim2.fromOffset(16,80);inspectLegend.Size=UDim2.new(1,-32,0,16)
  inspectTimer.Position=UDim2.new(1,-148,0,10);inspectTimer.Size=UDim2.fromOffset(132,28)
  inspectBack.Position=UDim2.new(0,16,1,-56);inspectBack.Size=UDim2.fromOffset(100,44)
  inspectVote.Position=UDim2.new(1,-198,1,-56);inspectVote.Size=UDim2.fromOffset(182,44)
  if inspectView then inspectView.Position=UDim2.fromOffset(16,100);inspectView.Size=UDim2.new(1,-32,1,-164)end
 end
 inspectDescription.TextSize=short and 12 or 14
 refreshInspector()
end

local OpeningGuide=require(game.ReplicatedStorage.RTS:WaitForChild("RTSOpeningGuide"))
local kingGuideStatus;local openingState101={};local openingCompleteAt101
local lastGuideStep149, guideStepAt149
local lastLesson212
local stalledOpeningHints149 = {
 ["Guide:Defend"]="Press Defend, or select your Swordsmen and right-click the pass.",
 ["Guide:Train:Builder"]="Select your Castle and choose Builder in recruitment.",
 ["Guide:Build:Farm"]="Select your Builder, choose Farm, then pick the marked plot.",
 ["Guide:Train:Swordsman"]="Select your Castle and press Swordsman a few times.",
 ["Guide:Build:Blacksmith"]="Select your Builder, open Construction, then Army, and choose Blacksmith.",
 ["Guide:Research"]="Select the Blacksmith, open Forge and choose a damage type for your Blades.",
}
-- Tutorial progress lives in the profile, so the home screen can offer Continue / Replay.
local function saveTutorial(values)
 local remote=events:FindFirstChild("ProfileAction")
 if remote then task.spawn(pcall,remote.InvokeServer,remote,"Settings",values)end
end
local savedTutorialStep=0
events:WaitForChild("StateUpdate").OnClientEvent:Connect(function(data)kingGuideStatus=data.KingPerks;openingState101=data end)
local tutorial=Instance.new("Frame")
tutorial.Name, tutorial.AnchorPoint, tutorial.Position, tutorial.Size="OpeningGuide",Vector2.zero,UDim2.fromOffset(12,98),UDim2.fromOffset(300,44)
tutorial.BackgroundColor3, tutorial.BackgroundTransparency, tutorial.BorderSizePixel=UI.C.Panel,0.14,0
rounded(tutorial); tutorial.Visible=false; tutorial.Parent=gui;UI.panel(tutorial)
-- Pass 236 objective card: a 3D model of the step, its title, the instruction, the gold it pays and one button.
local GuideBeacon=require(game.ReplicatedStorage.RTS:WaitForChild("RTSGuideBeacon"))
local ForgeModels=require(game.ReplicatedStorage.RTS:WaitForChild("RTSForgeModels36"))
local guideStage=UI.make("Frame",tutorial,{Name="Stage",Position=UDim2.fromOffset(10,10),BackgroundColor3=Color3.fromRGB(74,56,38),BackgroundTransparency=.35,BorderSizePixel=0});rounded(guideStage)
local guidePicture=ForgeModels.picture(guideStage,"helmet",{Position=UDim2.fromScale(0,.1),Size=UDim2.fromScale(1,.8)})
local guideHeader=label(tutorial,"StepHeader",UDim2.fromOffset(116,8),UDim2.new(0,150,0,18),13)
guideHeader.Font=UI.Strong;guideHeader.TextColor3=UI.C.Gold;guideHeader.TextXAlignment=Enum.TextXAlignment.Left
local guidePips={}
for i=1,OpeningGuide.Total do
 local pip=Instance.new("Frame");pip.Name="Pip"..i;pip.BorderSizePixel=0;pip.Size=UDim2.fromOffset(26,6);pip.Position=UDim2.fromOffset(116+(i-1)*30,29)
 pip.BackgroundColor3=UI.C.Line;Instance.new("UICorner",pip).CornerRadius=UDim.new(0,3);pip.Parent=tutorial;guidePips[i]=pip
end
local guideTitle=label(tutorial,"StepTitle",UDim2.fromOffset(116,38),UDim2.new(1,-126,0,26),20)
guideTitle.Font=UI.Heading;guideTitle.TextColor3=UI.C.Bright;guideTitle.TextXAlignment=Enum.TextXAlignment.Left
local guide=label(tutorial,"Guide",UDim2.fromOffset(116,64),UDim2.new(1,-126,0,38),14)
guide.Font=UI.Body;guide.TextXAlignment=Enum.TextXAlignment.Left;guide.TextYAlignment=Enum.TextYAlignment.Top
local guideReward=label(tutorial,"Reward",UDim2.new(0,116,1,-40),UDim2.fromOffset(120,28),14)
guideReward.Font=UI.Strong;guideReward.TextColor3=UI.C.Gold;guideReward.TextXAlignment=Enum.TextXAlignment.Left
local lastGuideReward
-- One full turn of the model when a step is finished.
local function spinGuide()
 if UI.reducedMotion()then return end
 task.spawn(function()
  local t=0
  while t<1 and tutorial.Parent do t=math.min(1,t+task.wait()/.7);guidePicture:SetAttribute("Turn",24+360*(1-(1-t)^3))end
 end)
end
local stepDing=Instance.new("Sound");stepDing.SoundId="rbxasset://sounds/electronicpingshort.wav";stepDing.Volume=.35;stepDing.Parent=tutorial
local lastGuideNumber,guideDoneUntil=0,0
local surrender=button(gui,"SurrenderButton","SURRENDER",UDim2.new(1,-150,0,56),UDim2.fromOffset(136,34),Color3.fromRGB(104,54,54))
surrender.Visible=false
surrender.LayoutOrder=100;surrender.ZIndex=141;surrender.TextSize=12
local surrenderArmed=0
-- Player research 2026-12: nobody should have to play out a lost game. When the player's castles are falling,
-- Surrender comes out of the menu as its own button; after 5 minutes it still pays the loss rewards.
local siegeSurrender=button(gui,"SiegeSurrender","Your castle is falling · Surrender",UDim2.new(.5,-150,0,96),UDim2.fromOffset(300,36),Color3.fromRGB(104,54,54))
siegeSurrender.Visible=false;siegeSurrender.ZIndex=141;siegeSurrender.TextSize=14
local siegeArmed=0
siegeSurrender.Activated:Connect(function()
 if os.clock()<siegeArmed then action:FireServer("Surrender");siegeArmed=0
 else siegeArmed=os.clock()+4;siegeSurrender.Text="Tap again to surrender";task.delay(4,function()siegeSurrender.Text="Your castle is falling · Surrender"end)end
end)
surrender.Activated:Connect(function()
	if os.clock()<surrenderArmed then action:FireServer("Surrender");surrenderArmed=0;surrender.Text="SURRENDER"
	else surrenderArmed=os.clock()+4;surrender.Text="CONFIRM?";task.delay(4,function() surrender.Text="SURRENDER" end) end
end)
readyButton.Activated:Connect(function()
	if not latest or not readyButton.Active then return end
 readyButton.Active=false;readyButton.Text="Awaiting confirmation…"
 local revision=latest.Revision
 task.delay(5,function()if latest and latest.Revision==revision then readyButton.Active=true;readyButton.Text=latest.Phase=="Ready"and"RETRY"or"REMATCH / RETRY"end end)
	local alone=latest.RematchAvailable==false and(latest.BotCount or 0)==0 and not latest.Campaign
	if latest.Phase=="Ready" then action:FireServer(latest.RosterIncomplete and alone and"FindAnother"or"Ready")
	elseif latest.Phase=="Results" then action:FireServer(latest.NextCampaign and"NextChapter"or alone and"FindAnother"or"Rematch") end
end)
-- Results footer: who accepted the rematch, or what happens next.
local function rematchStatus(s)
 if s.Campaign then return s.NextCampaign and"Chapter won. The next chapter opens right here."or s.Won and"Chapter won."or"Retry starts this chapter again straight away."end
 if s.RematchAvailable==false then return(s.BotCount or 0)>0 and"Return to the courtyard."or"Your opponent left. Find another match puts you back in the same queue."end
 local others={}
 for _,p in s.Participants or{}do if p.UserId~=player.UserId then others[#others+1]=p.Name..(p.Ready and" accepted"or" has not accepted yet")end end
 return #others>0 and("Rematch: "..table.concat(others,", "))or""
end
leaveButton.Activated:Connect(function()
	if latest and latest.Phase=="Results" then action:FireServer("ReturnLobby") else action:FireServer("Leave") end
end)

local function displayMap(value)return MapNames.display(value)end

-- Story mode: intro cutscene as a chapter's battle opens, outro after a chapter win (once per round).
local storyIntro,storyOutro,storyEnemy
local quickCastles -- pass 214: both Castle positions, remembered at the intro for the finale
local apply -- defined below; a cutscene re-applies the state because hiding the screen closed its modal panels
local function storyScenes(state)
 local chapter=state.Campaign and state.Participant and require(game.ReplicatedStorage.RTS.RTSCampaign).ById[state.Campaign]
 local Cutscene=require(game.ReplicatedStorage.RTS.RTSCutscene)
 local key=tostring(state.Round)
 -- pass 212: the guided first match is the Chronicle's prologue, taught by Captain Brenna
 if not chapter and state.Guided and state.Participant then
  local Cast=require(game.ReplicatedStorage.RTS.RTSStoryCast);local P=Cast.Prologue
  if state.Phase=="Playing"and storyIntro~=key then
   storyIntro=key
   task.delay(.8,function()Cutscene.play({Kicker=P.Kicker,Title=P.Title,Kind="Intro",Shots=P.Intro,Goal=P.Goal});if latest then apply(latest)end end)
  elseif state.Phase=="Results"and state.Won and storyOutro~=key then
   storyOutro=key;require(game.ReplicatedStorage.RTS.RTSStoryDialogue).say("Brenna",Cast.Lessons.Won)
   if player:GetAttribute("RTS_Tutorial")~="Done"then saveTutorial({Tutorial="Done",TutorialStep=OpeningGuide.Total,VisualGuideSeen132=true})end
  end
  return
 end
 if not chapter then
  -- pass 214: every other battle gets a short flyover as it opens and a finale on the fallen Castle
  local RTS=game.ReplicatedStorage.RTS
  if not state.Participant or RTS:GetAttribute("RTS_SiegeId")or RTS:GetAttribute("RTS_Sandbox")or player:GetAttribute("RTS_ReducedMotion")==true then return end
  if state.Phase=="Playing"and storyIntro~=key then
   storyIntro=key
   task.delay(.8,function()
    local home,enemy=Cutscene.castles();quickCastles={Home=home,Enemy=enemy}
    if not home or not enemy then return end
    Cutscene.play({Kind="Intro",Kicker=string.upper(state.DisplayMode or state.Mode or"Battle"),Title=displayMap(state.SelectedMap),TitleSeconds=2.2,ShotSeconds=3.2,
     Shots={{Shot="Overview",Text="Destroy the enemy Castle. Guard your own."}}})
    if latest then apply(latest)end
   end)
  elseif state.Phase=="Results"and storyOutro~=key then
   storyOutro=key
   local home,enemy=Cutscene.castles()
   local fallen=quickCastles and(state.Won and not enemy and quickCastles.Enemy or not state.Won and not home and quickCastles.Home) -- only when a Castle really fell
   task.spawn(function()
    while player:GetAttribute("RTS_CutscenePlaying")==true do task.wait(.2)end
    if fallen then Cutscene.play({Kind="Outro",Kicker=state.Won and"VICTORY"or"DEFEAT",Title=state.Won and"The enemy Castle falls!"or"Your Castle has fallen",TitleSeconds=2,ShotSeconds=3.4,
     Focus=fallen,Shots={{Shot="Ruins",Text=state.Won and"The field is yours."or"Regroup and take your revenge."}}})end
    MatchStage.victory(state) -- then the winners' stage: castle on fire, fireworks
    if latest then apply(latest)end
   end)
  end
  return
 end
 if state.Phase=="Playing"and storyIntro~=key then
  storyIntro=key
  -- after the camera's own Playing reset (0.4 s) so the flight is not overwritten
  task.delay(.8,function()storyEnemy=Cutscene.play({Number=chapter.Number,Kicker=string.upper(require(game.ReplicatedStorage.RTS.RTSCampaign).label(chapter)),Title=chapter.Title,Kind="Intro",Shots=chapter.Intro,Goal=chapter.Goal,Stakes=chapter.Stakes,Boss=chapter.Boss~=nil});if latest then apply(latest)end end)
 elseif state.Phase=="Results"and state.Won and storyOutro~=key then
  storyOutro=key
  task.spawn(function()
   while player:GetAttribute("RTS_CutscenePlaying")==true do task.wait(.2)end
   Cutscene.play({Number=chapter.Number,Title=chapter.Title,Kind="Outro",Shots=chapter.Outro,Final=chapter.Final,Pledge=chapter.Pledge},storyEnemy)
   -- pass 213: then a quiet scene with the cast (not every chapter has one)
   if chapter.Interlude then Cutscene.play({Kind="Interlude",Title=chapter.Interlude.Title,Lines=chapter.Interlude.Lines})end
   if latest then apply(latest)end
  end)
 end
end
function apply(state)
	if typeof(state)~="table" then return end
	if latest and state.Revision < latest.Revision then return end
 if state.Phase=="Results"and latest and latest.Phase=="Playing"then
  local won=nil;if state.Winner~=nil then won=state.Won==true end
  require(game.ReplicatedStorage.RTS.RTSAudio).new():result(won)
 end
 storyScenes(state)
 if state.Guided and (not latest or not latest.Guided or state.Round~=latest.Round) then
  player:SetAttribute("RTS_GuideHidden",false)
  player:SetAttribute("RTS_ShowTutorial",true)
  player:SetAttribute("RTS_OpeningHelpSkipped149",false)
 end
	latest=state
 MatchStage.versus(state)
 readyButton.Active=true
 local mine;for _,p in state.Participants or{}do if p.UserId==player.UserId then mine=p end end
 startNow.Visible=state.Participant==true and state.Phase=="Countdown"and state.BattlePrepared==true and state.RequiredPlayers==1 and state.LoadingStage~="Countdown"and not(mine and mine.Loaded)
 if not startNow.Visible then startNow.Text="START NOW"end
 covenant.Text=state.CanChoosePerk and"Choose covenant  ›"or"Review locked covenant  ›"
 covenant.Visible=state.Participant==true and(state.Phase=="Ready"or state.Phase=="Results")
 if state.Phase~="Results"then covenant.Position=UDim2.new(.25,0,1,-112);covenant.Size=UDim2.new(.5,0,0,44)end
 resultStats.Visible=state.Phase=="Results"
 if state.Phase=="Results"then local row;for _,r in state.Results or{}do if r.UserId==player.UserId then row=r end end;drawArmy(row)else armyGraph.Visible=false;armyGraph:SetAttribute("HasData",false)end
 ordersButton.Visible=state.Phase=="Results"
 local resultColor=state.Won and UI.C.Gold or Color3.fromRGB(225,151,139)
 title.TextColor3=state.Phase=="Results" and resultColor or UI.C.Bright
 local panelEdge=panel:FindFirstChild("IronEdge")
 if panelEdge then panelEdge.Color=state.Phase=="Results" and resultColor or UI.C.Highlight end
 sizeConstraint.MaxSize=Vector2.new(900,state.Phase=="Results"and(gui.AbsoluteSize.X<560 and 450 or 380)+(armyGraph:GetAttribute("HasData")and GRAPH_EXTRA or 0)or 650)
	local participating=state.Participant==true
	backdrop.Visible=participating and state.Phase~="Playing" and state.Phase~="Lobby"
	-- on a match server nothing but the ballot shows before the battle: the holding pad and your avatar stay hidden
	local court=workspace:FindFirstChild("RTSLobby")
	fullShade.BackgroundTransparency=(court and court:GetAttribute("RTS_MatchHolding")and(state.Phase=="Ready"or state.Phase=="Voting"or state.Phase=="Countdown"))and 0 or .25
	tutorial.Visible=participating and state.Phase=="Playing" and player:GetAttribute("RTS_ShowTutorial")~=false and player:GetAttribute("RTS_GuideHidden")~=true and game.ReplicatedStorage.RTS:GetAttribute("RTS_Sandbox")==nil and game.ReplicatedStorage.RTS:GetAttribute("RTS_SiegeId")==nil -- pass 211/214: no build steps in the sandbox or a siege
	surrender.Visible=participating and state.Phase=="Playing" and surrender.Parent.Name=="RTSHudMenu"
	local names={}
	for _,p in ipairs(state.Participants or {}) do table.insert(names,require(game.ReplicatedStorage.RTS.RTSTeamColors).name(p.Team).." · "..p.Name)end
	roster.Text=table.concat(names,"\n")
 for _,x in rosterCards do x:Destroy()end;rosterCards={}
 if state.Phase=="Ready"then
  for i,p in ipairs(state.Participants or{})do
   local f=UI.make("Frame",readyRoster,{Name="Commander_"..p.UserId,LayoutOrder=i,BackgroundColor3=UI.C.Raised,BorderSizePixel=0});UI.panel(f,true)
   local perk=Constants.King.Perks[p.Perk]
   UI.make("Frame",f,{Size=UDim2.new(0,3,1,0),BorderSizePixel=0,BackgroundColor3=require(game.ReplicatedStorage.RTS.RTSTeamColors).pick(p.Team,Color3.fromRGB(95,149,204),Color3.fromRGB(196,104,89))})
   UI.text(f,"Name",p.Name..(p.UserId==player.UserId and" · You"or""),13,{Font=UI.Strong,Position=UDim2.fromOffset(12,6),Size=UDim2.new(1,-100,0,22),TextTruncate=Enum.TextTruncate.AtEnd,TextWrapped=false})
   UI.text(f,"Covenant",perk and perk.Name or"Royal covenant",10,{Position=UDim2.fromOffset(12,31),Size=UDim2.new(1,-24,0,20),TextColor3=UI.C.Muted})
   rosterCards[#rosterCards+1]=f
  end
 end
	if state.Phase=="Results" then
		title.Text=state.Won and "Victory" or "Defeat"
  local outcome=state.ResultReason or state.Message or "Match finished."
  message.Text=outcome
  if participating and resultsSeenRound~=state.Round then
   resultsSeenRound=state.Round
   action:FireServer("ResultsSeen",state.Round)
  end
		local seconds=state.Duration or 0
  roster.Text=string.format("%s · %02d:%02d · Round %d\nProfile: %d wins · %d losses · %d matches",
   displayMap(state.SelectedMap),math.floor(seconds/60),seconds%60,state.Round or 0,
   player:GetAttribute("RTS_Wins")or 0,player:GetAttribute("RTS_Losses")or 0,player:GetAttribute("RTS_Matches")or 0)
  for _,row in state.Results or{}do if row.UserId==player.UserId then
   roster.Text=string.format("%s · %02d:%02d\nGold earned: %d · Troops lost: %d\nEnemies defeated: %d · Buildings destroyed: %d",displayMap(state.SelectedMap),math.floor(seconds/60),seconds%60,math.floor(row.GoldEarned or 0),row.UnitsLost or 0,row.UnitsDefeated or 0,row.BuildingsDestroyed or 0)
  end end
  for _,row in state.Results or{}do if row.UserId==player.UserId then for key,value in pairs(statValues)do value.Text=tostring(math.floor(row[key]or 0))end end end
  roster.Text=string.format("%s   /   %02d:%02d",displayMap(state.SelectedMap),math.floor(seconds/60),seconds%60)
  for _, row in state.Results or {} do
   if row.UserId~=player.UserId then continue end
   local castles=math.floor(row.EnemyCastlesDestroyed or 0)
   local castleDamage=math.floor(row.EnemyCastleDamage or 0)
   local farmsLost=math.floor(row.FarmsLost or 0)
   local farmsDestroyed=math.floor(row.EnemyFarmsDestroyed or 0)
   local defeated=math.floor(row.UnitsDefeated or 0)
   local highlight, nextStep
   if castles>0 then
    highlight, nextStep="Enemy Castles destroyed: "..castles,"Try a different approach to the next Castle."
   elseif farmsLost>0 and not state.Won then
    highlight, nextStep="Farms lost: "..farmsLost,"Keep a few troops near your exposed Farms."
   elseif castleDamage>0 and not state.Won then
    highlight, nextStep="Damage dealt to enemy Castles: "..castleDamage,"Protect siege with infantry on the next assault."
   elseif farmsDestroyed>0 then
    highlight, nextStep="Enemy Farms destroyed: "..farmsDestroyed,"Try holding the ground you raided."
   elseif defeated>0 then
    highlight, nextStep="Enemy troops defeated: "..defeated,"Try a different army or opening next match."
   else
    highlight, nextStep=displayMap(state.SelectedMap),"Try a different opening next match."
   end
   message.Text=outcome.."\n"..highlight
   roster.Text=battleTip(state,row)or nextStep
   break
  end
  local canRematch=state.RematchAvailable~=false
  local bots=(state.BotCount or 0)>0
  if state.Campaign or state.NextCampaign then
   readyButton.Text=state.NextCampaign and(state.Campaign and"NEXT CHAPTER  ›"or"START CHAPTER 1  ›")or state.Won and"PLAY AGAIN"or"RETRY CHAPTER"
   UI.enabled(readyButton,true)
  elseif not canRematch and not bots then
   readyButton.Text="FIND ANOTHER MATCH";UI.enabled(readyButton,true)
  else
   readyButton.Text=not canRematch and "REMATCH UNAVAILABLE" or state.Ready and "REMATCH ACCEPTED" or(bots and"PLAY AGAIN"or"REMATCH")
   UI.enabled(readyButton,canRematch and not state.Ready)
  end
		readyButton.Visible=true;leaveButton.Visible=true;cards.Visible=false
	elseif state.Phase=="Ready" then
		title.Text=(state.DisplayMode or state.Mode)..((state.BotCount or 0)>0 and(" / "..(state.Difficulty or"Normal"))or"")
  -- Ready is only a resting state now: a player left, or loading failed (Retry). Otherwise the ballot opens at once.
  local alone=state.RosterIncomplete and(state.BotCount or 0)==0
  if state.RosterIncomplete then
   message.Text=alone and"Your opponent left. Find another match puts you back in the same queue."or"A player left. Return to the courtyard to find another match."
   readyButton.Text=alone and"FIND ANOTHER MATCH"or"WAITING FOR PLAYERS"
  elseif state.Retry then
   message.Text=state.Message or"";readyButton.Text="RETRY"
  else
   message.Text="Opening the map vote…";readyButton.Text="OPENING VOTE…"
  end
  UI.enabled(readyButton,alone or state.Retry==true)
		readyButton.Visible=true;leaveButton.Visible=true;cards.Visible=false
	elseif state.Phase=="Voting" or state.Phase=="Countdown" then
		title.Text=state.Phase=="Voting" and ("Choose the battlefield  /  "..(state.DisplayMode or state.Mode)) or "MATCH STARTING"
		message.Text=state.Phase=="Countdown" and ("Battlefield: "..displayMap(state.SelectedMap)) or "Pick a map; the battle loads as soon as everyone has chosen. View opens its overview."
  if state.Phase=="Voting"and state.Vote then
   for _,map in ipairs(state.Maps or{})do if map.Name==state.Vote and map.Description and map.Description~=""then message.Text=displayMap(map.Name).." — "..map.Description;break end end
  end
		readyButton.Visible=false;leaveButton.Visible=state.Phase=="Voting";cards.Visible=true
	end
	local signature=""
	if participating and(state.Phase=="Voting"or state.Phase=="Countdown")then
  for _,map in ipairs(state.Maps or {})do signature..=map.Name.."|"end
 else closeInspector()end
	if signature~=mapSignature then
		for _,b in ipairs(mapButtons) do b:Destroy() end
		mapButtons={};mapSignature=signature
		local count=math.max(1,#(state.Maps or {}))
		layoutMaps();cards.CanvasPosition=Vector2.zero
		for i,map in ipairs(signature~=""and state.Maps or {}) do
			local b=button(cards,"Map_"..i,"",UDim2.new(),UDim2.new(),colors.Blue)
			b:SetAttribute("MapName",map.Name);b.LayoutOrder=i
   local outline=Instance.new("UIStroke");outline.Name="VoteOutline";outline.Color=colors.Gold;outline.Thickness=2;outline.Transparency=1;outline.Parent=b
   local nameLabel=label(b,"MapTitle",UDim2.fromOffset(8,4),UDim2.new(1,-64,0,20),13);nameLabel.Text=displayMap(map.Name);nameLabel.Font=UI.Strong;nameLabel.TextWrapped=false;nameLabel.TextTruncate=Enum.TextTruncate.AtEnd;nameLabel.TextXAlignment=Enum.TextXAlignment.Left
   local thumb=MapPreview.mount(b,map.Preview or map.Name);thumb.Position=UDim2.fromOffset(6,28);thumb.Size=UDim2.new(1,-12,1,-58)
   local caption=label(b,"VoteCount",UDim2.new(0,6,1,-26),UDim2.new(1,-12,0,22),12);caption.Font=Enum.Font.FredokaOne
   local inspect=button(b,"InspectMap","View",UDim2.new(1,-52,0,2),UDim2.fromOffset(46,44),UI.C.Raised);inspect.TextSize=11;inspect.ZIndex=5
   inspect.InputBegan:Connect(function(input)if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then b:SetAttribute("InspectUntil",os.clock()+.4)end end)
   inspect.Activated:Connect(function()showInspector(map)end)
			b.Activated:Connect(function()
				if latest and latest.Phase=="Voting"and os.clock()>=(b:GetAttribute("InspectUntil")or 0)then action:FireServer("Vote",map.Name)end
			end)
			table.insert(mapButtons,b)
		end
	end
	for _,b in ipairs(mapButtons) do
		local name=b:GetAttribute("MapName")
		b.Text=""
  b.Visible=state.Phase~="Countdown"or state.SelectedMap==name
  -- the map is chosen once the countdown starts (and campaign maps were never voted on)
  b.VoteCount.Text=state.Phase=="Countdown"and"BATTLEFIELD"or(state.Vote==name and "YOUR VOTE · "or"VOTE · ")..tostring((state.VoteCounts or {})[name]or 0)
  b.VoteOutline.Transparency=(state.Vote==name or state.Phase=="Countdown"and state.SelectedMap==name)and 0 or 1
  b:SetAttribute("Selected",state.Vote==name)
		UI.selected(b,state.Vote==name)
		b.Active=state.Phase=="Voting";b.AutoButtonColor=b.Active;b.TextSize=gui.AbsoluteSize.X<620 and 13 or 16
	end
 layoutMaps()
 if participating and state.Phase=="Ready"then
  RunService.RenderStepped:Once(function()
   if latest==state and backdrop.Visible then
    player:SetAttribute("RTS_ReadyScreenRound110",state.Round)
    player:SetAttribute("RTS_ReadyScreenVisible110",true)
   end
  end)
 else player:SetAttribute("RTS_ReadyScreenVisible110",false)end
end
stateRemote.OnClientEvent:Connect(apply)
task.spawn(function() local ok,state=pcall(function() return snapshotRemote:InvokeServer() end);if ok then apply(state) end end)
local guideTarget="Castle"
local showMe=button(tutorial,"ShowMe","Show me",UDim2.new(1,-124,1,-46),UDim2.fromOffset(112,36),colors.Blue)
showMe.TextSize=14;UI.button(showMe,true)
local closeGuide=button(tutorial,"CloseGuide","Skip",UDim2.new(1,-62,0,6),UDim2.fromOffset(56,32),colors.Blue)
closeGuide.TextSize=13
-- Skip asks once: the card turns into a confirm with Skip / Keep learning.
local skipConfirm=Instance.new("Frame");skipConfirm.Name="SkipConfirm";skipConfirm.Size=UDim2.fromScale(1,1);skipConfirm.BackgroundColor3=UI.C.Panel;skipConfirm.BorderSizePixel=0;skipConfirm.ZIndex=20;skipConfirm.Visible=false;skipConfirm.Parent=tutorial;rounded(skipConfirm)
local skipText=label(skipConfirm,"Question",UDim2.fromOffset(12,6),UDim2.new(1,-24,.5,-6),14);skipText.ZIndex=21;skipText.TextWrapped=true
skipText.Text="Skip the tutorial? You can replay it any time from Settings."
local skipYes=button(skipConfirm,"ConfirmSkip","Skip tutorial",UDim2.new(.5,4,1,-46),UDim2.new(.5,-16,0,40),Color3.fromRGB(104,54,54));skipYes.ZIndex=21;skipYes.TextSize=14
local skipNo=button(skipConfirm,"KeepLearning","Keep learning",UDim2.new(0,12,1,-46),UDim2.new(.5,-16,0,40),colors.Blue);skipNo.ZIndex=21;skipNo.TextSize=14
closeGuide.Activated:Connect(function()skipConfirm.Visible=true end)
skipNo.Activated:Connect(function()skipConfirm.Visible=false end)
skipYes.Activated:Connect(function()
 skipConfirm.Visible=false
 player:SetAttribute("RTS_GuideHidden",true)
 player:SetAttribute("RTS_OpeningHelpSkipped149",true)
 tutorial.Visible=false
 action:FireServer("SkipOpeningHelp","Battle")
 if latest and latest.Guided and player:GetAttribute("RTS_Tutorial")~="Done"then saveTutorial({Tutorial="Skipped",VisualGuideSeen132=true})end
end)
showMe.Activated:Connect(function()
 local event=player.PlayerScripts:FindFirstChild("RTSGuideAction");if event then event:Fire(guideTarget) end
end)
local elapsed=0
RunService.Heartbeat:Connect(function(dt)
	elapsed+=dt;if elapsed<0.4 then return end;elapsed=0
	if not latest then return end
 layoutMaps()
	local viewport=workspace.CurrentCamera.ViewportSize
	local phone=viewport.Y<500 or viewport.X<620
	if latest.Phase~="Voting"and latest.Phase~="Countdown"then
  readyButton.Size=UDim2.new(.43,0,0,44)
  leaveButton.Size=readyButton.Size
  readyButton.Position=UDim2.new(.51,0,1,-60)
  leaveButton.Position=UDim2.new(.06,0,1,-60)
  title.TextSize=phone and 22 or 30;roster.TextSize=phone and 14 or 18;if #(latest.Participants or{})>4 then roster.TextSize=phone and 12 or 16 end;message.TextSize=phone and 14 or 17
 end
 local hud=playerGui:FindFirstChild("RTSGuiV9")
 local menu=hud and hud:FindFirstChild("RTSHudMenu",true)
 if menu and ordersMenuButton.Parent~=menu then
  ordersMenuButton.Parent=menu;ordersMenuButton.Size=UDim2.new(1,0,0,44)
 end
 ordersMenuButton.Visible=menu~=nil and latest.Participant and latest.Phase=="Playing"
 if latest.Phase=="Results"then
  local fresh=orderReward and(orderReward.At or 0)>=(latest.StartedAt or math.huge)
  ordersButton.Text=fresh and string.format("Daily order earned · +%d Royal Gold / +%d XP",orderReward.Gold or 0,orderReward.XP or 0)or"View daily orders and campaign"
  if not fresh and matchReward and(matchReward.At or 0)>=(latest.StartedAt or math.huge)and(matchReward.Gold or 0)>0 then
   ordersButton.Text=(matchReward.FirstWin and"First victory! "or"").."+"..matchReward.Gold.." Royal Gold"..(matchReward.PetChest and" and a Pet Chest"or"")
  end
 end
 if menu and surrender.Parent~=menu then
  surrender.Parent=menu;surrender.Position=UDim2.new();surrender.Size=UDim2.new(1,0,0,44)
 end
 surrender.Visible=menu~=nil and latest.Participant and latest.Phase=="Playing"
 local share=player:GetAttribute("RTS_CastleShare")
 siegeSurrender.Visible=latest.Participant and latest.Phase=="Playing"and not latest.Campaign and share~=nil and share>0 and share<(Constants.Match.SurrenderPromptShare or .35)
 tutorial.Position=UDim2.fromOffset(12,viewport.Y<440 and 58 or 104)
 tutorial.Size=UDim2.fromOffset(math.min(phone and 340 or 420,viewport.X-24),152)
 tutorial.Visible=latest.Participant and latest.Phase=="Playing"and player:GetAttribute("RTS_ShowTutorial")~=false and player:GetAttribute("RTS_GuideHidden")~=true and player:GetAttribute("RTS_OverlayOpen")~=true and game.ReplicatedStorage.RTS:GetAttribute("RTS_Sandbox")==nil and game.ReplicatedStorage.RTS:GetAttribute("RTS_SiegeId")==nil
 local placement=hud and hud:FindFirstChild("BuildPlacementStatus",true)
 local details=hud and hud:FindFirstChild("BuildingContextPanel",true)
 local tray = hud and hud:FindFirstChild("ConstructionTray",true)
 local trayObscuresGuide = player:GetAttribute("RTS_BuildTrayExpanded")==true
 if trayObscuresGuide and latest.Guided and tray then
  trayObscuresGuide = tray.AbsolutePosition.X < tutorial.AbsolutePosition.X+tutorial.AbsoluteSize.X
   and tray.AbsolutePosition.Y < tutorial.AbsolutePosition.Y+tutorial.AbsoluteSize.Y
 end
 if placement and placement.Visible or details and details.Visible or trayObscuresGuide then tutorial.Visible=false end
	if latest.Phase=="Voting" or latest.Phase=="Countdown" then
		local loaded=0;for _,p in latest.Participants or{}do if p.Loaded then loaded+=1 end end
  timer.Text=(latest.Phase=="Countdown"and latest.LoadingStage~="Countdown")and(latest.BattlePrepared and(loaded.."/"..#latest.Participants.." loaded")or"Preparing map")or(tostring(math.max(0,math.ceil((latest.Deadline or 0)-workspace:GetServerTimeNow()))).." seconds")
	elseif latest.Phase=="Results"then
  timer.Text=rematchStatus(latest)
 else timer.Text="" end
 if tutorial.Visible then
  local snapshot=OpeningGuide.collect(player);snapshot.KingPerks=kingGuideStatus;snapshot.Capacity=openingState101.Capacity;snapshot.Gold=openingState101.Gold
  for id,owned in openingState101.Secrets or{}do if owned==true and id:sub(1,17)=="RTS_Upgrade_Forge"then snapshot.Forged=true;break end end
  local nextStep=OpeningGuide.evaluate(snapshot,Constants)
  local stepKey = tostring(latest.Round).."/"..tostring(nextStep.Step).."/"..tostring(nextStep.Action)
  if lastGuideStep149~=stepKey then lastGuideStep149, guideStepAt149 = stepKey, os.clock()
   -- pass 212: in the prologue Captain Brenna says why each step matters (once per step)
   local lessonKey=nextStep.Complete and"Complete"or nextStep.Action
   if latest.Guided and lessonKey and lastLesson212~=lessonKey then
    lastLesson212=lessonKey
    local Cast=require(game.ReplicatedStorage.RTS.RTSStoryCast)
    local text=lessonKey=="Complete"and Cast.Lessons.Complete or Cast.lesson(lessonKey)
    if text then require(game.ReplicatedStorage.RTS.RTSStoryDialogue).say("Brenna",text,true)end
   end
  end
  local hint = nextStep.Text
  if latest.Guided and os.clock()-guideStepAt149>22 then
   hint = stalledOpeningHints149[nextStep.Action] or hint
  end
  guideTarget=nextStep.Action;guide.Text=hint;showMe.Text=nextStep.Button
  showMe.Active=nextStep.Action~=nil;showMe.Visible=not nextStep.Complete
  -- progress: pips fill as steps pass; a finished step gets a check, a ding and a moment on screen
  local n=nextStep.Step or 0
  if n>lastGuideNumber and lastGuideNumber>0 then guideDoneUntil=os.clock()+2;stepDing:Play();spinGuide();guideReward:SetAttribute("Paid",lastGuideReward)end
  lastGuideReward=nextStep.Reward
  if latest.Guided then
   local reached=nextStep.Complete and OpeningGuide.Total or n-1
   if nextStep.Complete and player:GetAttribute("RTS_Tutorial")~="Done"then savedTutorialStep=OpeningGuide.Total;saveTutorial({Tutorial="Done",TutorialStep=OpeningGuide.Total,VisualGuideSeen132=true})
   elseif reached>savedTutorialStep and reached>(player:GetAttribute("RTS_TutorialStep")or 0)then savedTutorialStep=reached;saveTutorial({TutorialStep=reached})end
  end
  lastGuideNumber=n
  for i,pip in guidePips do pip.BackgroundColor3=(i<n or nextStep.Complete)and UI.C.Green or i==n and UI.C.Gold or UI.C.Line end
  local justDone=os.clock()<guideDoneUntil;local paid=guideReward:GetAttribute("Paid")
  guideHeader.Text=nextStep.Complete and"Opening complete"or justDone and(paid and"Step done! +"..paid.." gold"or"Step done!")or string.format("Step %d of %d",n,nextStep.Total)
  guideHeader.TextColor3=(nextStep.Complete or justDone)and UI.C.Green or UI.C.Gold
  guideTitle.Text=nextStep.Title
  if guidePicture:GetAttribute("Model")~=nextStep.Model then guidePicture:SetAttribute("Model",nextStep.Model)end
  -- phones: a slim strip (model, "2/6" and the instruction, a Go button) instead of the full card
  local slim=viewport.Y<440 and require(game:GetService("ReplicatedStorage").RTS.RTSInput216).touch()
  if slim then
   tutorial.Size=UDim2.fromOffset(math.min(300,viewport.X-24),60)
   guide.Text=string.format("%d/%d  ",n,nextStep.Total)..guide.Text
   showMe.Text="Go"
  end
  guideStage.Size=slim and UDim2.fromOffset(42,48)or UDim2.new(0,96,1,-20);guideStage.Position=UDim2.fromOffset(slim and 6 or 10,slim and 6 or 10)
  for _,pip in guidePips do pip.Visible=not slim end;guideHeader.Visible=not slim;guideTitle.Visible=not slim
  guideReward.Visible=not slim and nextStep.Reward~=nil;guideReward.Text="Reward: "..(nextStep.Reward or 0).." gold"
  guide.Position=UDim2.fromOffset(slim and 54 or 116,slim and 6 or 64);guide.Size=slim and UDim2.new(1,-152,1,-12)or UDim2.new(1,-126,0,38);guide.TextSize=slim and 12 or 14;guide.TextWrapped=true
  showMe.Size=UDim2.fromOffset(slim and 52 or 112,36);showMe.Position=slim and UDim2.new(1,-96,.5,-18)or UDim2.new(1,-122,1,-44)
  closeGuide.Position=slim and UDim2.new(1,-44,.5,-16)or UDim2.new(1,-62,0,6);closeGuide.Size=UDim2.fromOffset(slim and 40 or 56,32);closeGuide.TextSize=slim and 11 or 13;showMe.TextSize=slim and 16 or 14
  if nextStep.Complete then GuideBeacon.hide()else GuideBeacon.show(GuideBeacon.target(nextStep.Action,player))end
  if nextStep.Complete then
   openingCompleteAt101=openingCompleteAt101 or os.clock()
   if os.clock()-openingCompleteAt101>5 then player:SetAttribute("RTS_GuideHidden",true);tutorial.Visible=false end
  else openingCompleteAt101=nil end
  tutorial:SetAttribute("Step",nextStep.Step);tutorial:SetAttribute("NextAction",nextStep.Action)
 else GuideBeacon.hide()

	end
end)


