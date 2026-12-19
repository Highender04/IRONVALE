-- First-join loading screen (pass 194), a small match status line, and one acknowledgement per server-selected battlefield.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local player=Players.LocalPlayer;local began=os.clock()

-- pass 194: IRONVALE loading screen. Shown at once from ReplicatedFirst (self-contained: shared UI modules are not
-- loaded yet), replaces Roblox's default screen, and fades when the courtyard, the menu and the server are ready.
local splash
do
 local Tween=game:GetService("TweenService")
 local GOLD,INK,TEXT=Color3.fromRGB(240,196,84),Color3.fromRGB(16,20,24),Color3.fromRGB(244,238,224)
 local gui=Instance.new("ScreenGui");gui.Name="RTSLoadingScreen";gui.IgnoreGuiInset=true;gui.ResetOnSpawn=false;gui.DisplayOrder=10000;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
 local function new(class,parent,props)local o=Instance.new(class);for k,v in props do o[k]=v end;o.Parent=parent;return o end
 local bg=new("Frame",gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=INK,BorderSizePixel=0,ClipsDescendants=true})
 -- scenery from the approved loading artwork (RTSMatchLoading110): only its right half (castle, village, bridge);
 -- the left half carries that screen's own text. 1026x1153 in four tiles, scaled to cover the screen.
 local art=new("Frame",bg,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(1026,1153),BackgroundTransparency=1})
 local tiles={}
 local h1=0.4995602462620932
 for i,id in {71957086765531,106716549391021,96353720615136,102686962467888}do
  local col,row=(i-1)%2,(i-1)//2
  tiles[i]=new("ImageLabel",art,{Position=UDim2.fromScale(col*.5,row==0 and 0 or h1),Size=UDim2.fromScale(.5,row==0 and h1 or 1-h1),BackgroundTransparency=1,Image="rbxassetid://"..id,ImageTransparency=1})
 end
 local function cover()local v=gui.AbsoluteSize;local k=math.max(v.X/1026,v.Y/1153);art.Size=UDim2.fromOffset(1026*k,1153*k)end
 gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(cover)
 task.spawn(function()pcall(function()game:GetService("ContentProvider"):PreloadAsync(tiles)end)
  for _,t in tiles do Tween:Create(t,TweenInfo.new(.8),{ImageTransparency=0}):Play()end end)
 local shade=new("Frame",bg,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BorderSizePixel=0})
 new("UIGradient",shade,{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.55),NumberSequenceKeypoint.new(.45,.35),NumberSequenceKeypoint.new(1,.15)})})
 local column=new("Frame",bg,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.46),Size=UDim2.new(.9,0,0,360),BackgroundTransparency=1})
 new("UISizeConstraint",column,{MaxSize=Vector2.new(640,360)})
 local word=new("TextLabel",column,{Position=UDim2.fromOffset(0,30),Size=UDim2.new(1,0,0,120),BackgroundTransparency=1,Font=Enum.Font.LuckiestGuy,TextScaled=true,TextColor3=GOLD,TextStrokeColor3=Color3.fromRGB(40,24,8),TextStrokeTransparency=0,Text="IRONVALE"})
 new("UIGradient",word,{Rotation=90,Color=ColorSequence.new(Color3.fromRGB(255,232,150),Color3.fromRGB(226,160,48))})
 new("TextLabel",column,{Position=UDim2.fromOffset(0,158),Size=UDim2.new(1,0,0,30),BackgroundTransparency=1,Font=Enum.Font.LuckiestGuy,TextSize=26,TextColor3=TEXT,TextStrokeTransparency=.4,Text="MEDIEVAL  RTS"})
 local bar=new("Frame",column,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,228),Size=UDim2.new(.8,0,0,18),BackgroundColor3=Color3.fromRGB(24,28,32),BackgroundTransparency=.15,BorderSizePixel=0})
 new("UICorner",bar,{CornerRadius=UDim.new(1,0)});new("UIStroke",bar,{Color=GOLD,Transparency=.55,Thickness=1.5})
 local fill=new("Frame",bar,{Size=UDim2.fromScale(0,1),BackgroundColor3=GOLD,BorderSizePixel=0});new("UICorner",fill,{CornerRadius=UDim.new(1,0)})
 local status=new("TextLabel",column,{Position=UDim2.fromOffset(0,256),Size=UDim2.new(1,0,0,26),BackgroundTransparency=1,Font=Enum.Font.GothamBold,TextSize=20,TextColor3=GOLD,TextStrokeTransparency=.5,Text="Raising the banners..."})
 local tip=new("TextLabel",column,{Position=UDim2.fromOffset(0,300),Size=UDim2.new(1,0,0,52),BackgroundTransparency=1,Font=Enum.Font.GothamMedium,TextSize=18,TextWrapped=true,TextColor3=TEXT,TextStrokeTransparency=.6,Text=""})
 gui.Parent=player:WaitForChild("PlayerGui");cover()
 -- after a teleport Roblox shows the frozen copy of the lobby's loading screen in CoreGui, above everything, until a
 -- script removes it; left there it hid this live screen for the whole load (stuck at 80%), so drop it at once
 pcall(function()local old=game:GetService("TeleportService"):GetArrivingTeleportGui();if old then old.Parent=gui.Parent;old:Destroy()end end)
 pcall(function()game:GetService("ReplicatedFirst"):RemoveDefaultLoadingScreen()end)
 local tips={"Spears beat horses. Crossbows shred armour.","Wizard fire hits everyone in the blast.","Farms make gold. Houses raise your army limit.","A new Beat This Siege challenge opens every Monday.","Ranked climbs from Bronze to Champion in 1v1, 2v2 and 3v3.","Walk to the Hall of Champions in the courtyard to see the leaderboards.","Archers bring down flyers. Swords cannot reach them.","Protect your Castle. Destroy theirs."}
 task.spawn(function()
  local i=math.random(#tips)
  while gui.Parent do tip.Text=tips[i];i=i%#tips+1;task.wait(4)end
 end)
 splash={Progress=0}
 function splash.set(p,text)
  if p>splash.Progress then splash.Progress=p;Tween:Create(fill,TweenInfo.new(.35,Enum.EasingStyle.Quad),{Size=UDim2.fromScale(p,1)}):Play()end
  if text then status.Text=text end
 end
 function splash.close()
  if not gui.Parent or splash.Closing then return end
  splash.Closing=true;splash.set(1,"Welcome to Ironvale")
  task.wait(math.max(.4,1.6-(os.clock()-began))) -- never just a flash
  local info=TweenInfo.new(.6)
  for _,o in gui:GetDescendants()do
   if o:IsA("Frame")then Tween:Create(o,info,{BackgroundTransparency=1}):Play()
   elseif o:IsA("TextLabel")then Tween:Create(o,info,{TextTransparency=1,TextStrokeTransparency=1}):Play()
   elseif o:IsA("ImageLabel")then Tween:Create(o,info,{ImageTransparency=1}):Play()
   elseif o:IsA("UIStroke")then Tween:Create(o,info,{Transparency=1}):Play()end
  end
  task.wait(.65);gui:Destroy()
 end
end
local gui=Instance.new("ScreenGui");gui.Name="RTSLoadStatus";gui.ResetOnSpawn=false;gui.DisplayOrder=90;gui.Parent=player:WaitForChild("PlayerGui")
local label=Instance.new("TextLabel");label.AnchorPoint=Vector2.new(.5,1);label.Position=UDim2.new(.5,0,1,-24);label.Size=UDim2.new(.85,0,0,38);label.BackgroundColor3=Color3.fromRGB(30,40,47);label.BackgroundTransparency=.12;label.TextColor3=Color3.fromRGB(231,213,166);label.Font=Enum.Font.BuilderSansBold;label.TextSize=14;label.TextWrapped=true;label.Text="Entering the courtyard…";label.Visible=false;label.Parent=gui -- pass 194: the loading screen shows first-join progress
Instance.new("UICorner",label).CornerRadius=UDim.new(0,6)
splash.set(.15,"Loading the kingdom...")
if not game:IsLoaded()then game.Loaded:Wait()end
splash.set(.4,"Gathering your army...")
local RTS=game.ReplicatedStorage:WaitForChild("RTS");local events=RTS:WaitForChild("Events")
local UI=require(RTS:WaitForChild("IronvaleUI"));UI.panel(label);label.TextColor3=UI.C.Bright;label.Font=UI.Strong;label.TextSize=12
label.Size=UDim2.new(.65,0,0,38)
local cap=Instance.new("UISizeConstraint");cap.MaxSize=Vector2.new(580,50);cap.Parent=label
local matchLoading=require(RTS:WaitForChild("RTSMatchLoading110")).new({Player=player,Events=events}):start()
local latest;local generation=0;local checking;local acknowledged={}
task.spawn(function()
 -- pass 194: ready = character in the courtyard (authored or default lobby), the menu built, the server ready.
 -- The old check wanted a "Courtyard" part that authored lobbies do not have, so it only ever timed out.
 -- The lobby model arrives empty and its ~4k parts stream in after it, so also wait for the part count the server
 -- published (RTS_LobbyParts), the lobby's meshes and textures, and the client-built horizon.
 local limit=os.clock()+45;local arrived,preloaded,preloading=false,false,false
 local CP=game:GetService("ContentProvider");local quiet -- quiet = when the asset download queue last emptied
 repeat task.wait(.1)
  local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
  local court=workspace:FindFirstChild("RTSLobby")
  local menu=player.PlayerGui:FindFirstChild("MainMenuGui")
  -- a match server has no courtyard to wait for (RTSLobbyWorld holding pad): the match screen takes over at once
  if court and court:GetAttribute("RTS_MatchHolding")then arrived,preloaded,preloading=true,true,true end
  if court and not arrived then
   local want=court:GetAttribute("RTS_LobbyParts");local n=0
   if want then for _,p in court:GetDescendants()do if p:IsA("BasePart")then n+=1 end end end
   arrived=not want or n>=want*.98 -- shortcut: 2% slack in case the server trims a few runtime parts after counting
   splash.set(.45+.25*(want and math.min(n/want,1)or 1),"Building the valley...")
  end
  if arrived and not preloading then
   preloading=true
   task.spawn(function()pcall(function()CP:PreloadAsync({court,player.PlayerGui})end);preloaded=true end)
   task.delay(10,function()preloaded=true end) -- a stuck asset never holds the screen
  end
  local world=workspace:FindFirstChild("IronvaleWorld201")
  local horizon=world and world:FindFirstChild("Horizon201")or os.clock()-began>25 or court and court:GetAttribute("RTS_MatchHolding")
  -- also hold until every queued texture, mesh and sound has arrived, so nothing pops in behind the menu
  local queue=CP.RequestQueueSize
  if queue>0 then quiet=nil elseif not quiet then quiet=os.clock()end
  if preloaded and root then splash.set(.85,queue>0 and("Loading the last "..queue.." pieces...")or"Opening the gates...")end
  if root and arrived and preloaded and horizon and menu and quiet and os.clock()-quiet>.75 and RTS:GetAttribute("RTS_GameReady")==true then
   player:SetAttribute("RTS36_LobbyReady",os.clock()-began)
   splash.close();return
  end
 until os.clock()>limit
 splash.close() -- never trap a player behind the loading screen
end)
local ack=events:WaitForChild("BattlefieldReady",60)
local function apply(state)
 if typeof(state)~="table"then return end
 matchLoading:setMatch(state)
 latest=state
 if not state.Participant or state.Phase~="Countdown"then generation+=1;checking=nil;label.Visible=false;return end
 label.Visible=true;label.Text=state.Message or"Preparing battlefield…"
 if not state.BattlePrepared or acknowledged[state.Round]then return end
 local key=tostring(state.Round)..":"..tostring(state.WorldEpoch)
 if checking==key then return end
 generation+=1;local gen=generation;checking=key
 task.spawn(function()
  local limit=os.clock()+42;local expectedName=state.SelectedMap
  local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
  if root then task.spawn(function()pcall(function()player:RequestStreamAroundAsync(root.Position,5)end)end)end
  repeat
   task.wait(.1);if gen~=generation then return end
   local map=workspace:FindFirstChild("RTSMap")
   local expected=map and map:GetAttribute("RTS_ExpectedParts")
   local epoch=map and map:GetAttribute("RTS_MapEpoch")
   local castle=false
   -- Castles are rendered inside the map's Static folder; other structures use RTSBuildings.
   for _,folder in {map and map:FindFirstChild("Static"),workspace:FindFirstChild("RTSBuildings")}do
    if folder then for _,b in folder:GetChildren()do
     if b:GetAttribute("RTS_BuildingType")=="Castle"and b:GetAttribute("RTS_OwnerUserId")==player.UserId then castle=true;break end
    end end
   end
   if map and epoch==state.WorldEpoch and map:GetAttribute("RTS_MapName")==expectedName and expected and castle then
    local count=0;for _,p in map:GetDescendants()do if p:IsA("BasePart")then count+=1 end end
    if count>=expected then
     local rendered=false
     local frameConnection=RunService.RenderStepped:Connect(function()rendered=true end)
     local frameDeadline=os.clock()+1
     repeat task.wait(.03)until rendered or os.clock()>frameDeadline or gen~=generation
     frameConnection:Disconnect();player:SetAttribute("RTS36_RenderObserved",rendered)
     if gen~=generation then return end
     acknowledged[state.Round]=true;checking=nil;player:SetAttribute("RTS36_LastBattleVisualReadyAt",workspace:GetServerTimeNow())
     ack:FireServer(state.Round,expectedName,epoch);label.Text="Battlefield ready. Waiting for the other players…";return
    end
   end
  until os.clock()>limit
  if gen==generation then label.Text="Battlefield loading timed out. The server will return everyone to readiness."end
 end)
end
events:WaitForChild("MatchState").OnClientEvent:Connect(apply)
task.spawn(function()local ok,s=pcall(function()return events:WaitForChild("GetMatchState"):InvokeServer()end);if ok then apply(s)end end)
