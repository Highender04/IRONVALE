-- Small first-join status and one acknowledgement per server-selected battlefield.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local player=Players.LocalPlayer;local began=os.clock()
local gui=Instance.new("ScreenGui");gui.Name="RTSLoadStatus";gui.ResetOnSpawn=false;gui.DisplayOrder=90;gui.Parent=player:WaitForChild("PlayerGui")
local label=Instance.new("TextLabel");label.AnchorPoint=Vector2.new(.5,1);label.Position=UDim2.new(.5,0,1,-24);label.Size=UDim2.new(.85,0,0,38);label.BackgroundColor3=Color3.fromRGB(30,40,47);label.BackgroundTransparency=.12;label.TextColor3=Color3.fromRGB(231,213,166);label.Font=Enum.Font.BuilderSansBold;label.TextSize=14;label.TextWrapped=true;label.Text="Entering the courtyard…";label.Parent=gui
Instance.new("UICorner",label).CornerRadius=UDim.new(0,6)
local RTS=game.ReplicatedStorage:WaitForChild("RTS");local events=RTS:WaitForChild("Events")
local UI=require(RTS:WaitForChild("IronvaleUI"));UI.panel(label);label.TextColor3=UI.C.Bright;label.Font=UI.Strong;label.TextSize=12
label.Size=UDim2.new(.65,0,0,38)
local cap=Instance.new("UISizeConstraint");cap.MaxSize=Vector2.new(580,50);cap.Parent=label
local matchLoading=require(RTS:WaitForChild("RTSMatchLoading110")).new({Player=player,Events=events}):start()
local latest;local generation=0;local checking;local acknowledged={}
task.spawn(function()
 local limit=os.clock()+60
 repeat task.wait(.05)
  local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
  local court=workspace:FindFirstChild("RTSLobby")
  local controls=player.PlayerGui:FindFirstChild("RTSCourtyardGui")
  if root and court and court:FindFirstChild("Courtyard")and controls and RTS:GetAttribute("RTS_GameReady")==true then
   player:SetAttribute("RTS36_LobbyReady",os.clock()-began)
   game:GetService("ReplicatedFirst"):RemoveDefaultLoadingScreen();label.Visible=false;return
  end
 until os.clock()>limit
 label.Text="The courtyard is taking longer to load. Check your connection or rejoin."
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
