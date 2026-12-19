-- Server lobby scene adapter. Authored scenes are inert scenery plus validated markers.
local SS=game.ServerStorage
local Rules=require(SS.RTSLobbySceneRules74)
local World={Spawn=CFrame.new(0,5,-1200)}
local V=Vector3.new
local current,emergency
local function event(RTS,name)
 local f=RTS:WaitForChild("Events");local r=f:FindFirstChild(name)or Instance.new("RemoteEvent");r.Name=name;r.Parent=f;return r
end
local function offer(interaction,player,part,action)
 if player:GetAttribute("RTS_MatchPhase")~="Lobby"then return end
 local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
 if not root or(root.Position-part.Position).Magnitude>18 then return end
 interaction:FireClient(player,action)
end
local function fallbackPad()
 if emergency and emergency.Parent then return emergency.CFrame*CFrame.new(0,4,0)end
 local g=current and current:FindFirstChild("Ground")
 local p=Instance.new("Part");p.Name="Safe arrival fallback";p.Size=V(20,2,20);p.CFrame=CFrame.new(g and(g.Position.X+g.Size.X/2+24)or 100,0,-1200);p.Anchored=true;p.Material=Enum.Material.Cobblestone;p.Color=Color3.fromRGB(112,118,107);p.Parent=current or workspace;emergency=p
 return p.CFrame*CFrame.new(0,4,0)
end
function World.spawnFor(player)
 if current and current.Parent then
  local list=Rules.validSpawns(current)
  if #list>0 then return list[(player and player.UserId or 0)%#list+1]end
  if current:GetAttribute("RTS_DefaultLobby74")then return World.Spawn end
 end
 return fallbackPad()
end
-- A reserved match server only holds its players until the ballot (the match screen covers the world) and sends
-- them to a public lobby afterwards, so it gets a bare pad instead of the ~4k-part courtyard: arriving players
-- then load only what the battle needs.
function World.isMatchServer()
 return not game:GetService("RunService"):IsStudio()and game.PrivateServerId~=""and game.PrivateServerOwnerId==0
end
local function holdingArea(RTS)
 local root=Instance.new("Model");root.Name="RTSLobby"
 local ground=Instance.new("Part");ground.Name="Ground";ground.Size=V(40,2,40);ground.CFrame=CFrame.new(0,0,-1200);ground.Anchored=true
 ground.Material=Enum.Material.Cobblestone;ground.Color=Color3.fromRGB(120,114,104);ground.Parent=root
 local s=Instance.new("SpawnLocation");s.Name="LobbyArrival_1";s.Size=V(4,.2,4);s.CFrame=CFrame.new(0,1.1,-1200);s.Anchored=true;s.Transparency=1
 s.CanCollide=false;s.CanTouch=false;s.Neutral=true;s.Duration=0;s.Parent=root
 World.Spawn=CFrame.new(0,4,-1200)
 root:SetAttribute("RTS_DefaultLobby74",true);root:SetAttribute("RTS_RuntimeLobby74",true);root:SetAttribute("RTS_MatchHolding",true)
 root:SetAttribute("RTS_ActiveLobbyName74","Match server");root:SetAttribute("RTS_LobbyParts",2)
 pcall(function()root.ModelStreamingMode=Enum.ModelStreamingMode.Persistent end);root.Parent=workspace
 event(RTS,"LobbyInteraction74") -- lobby clients wait for this remote on every server
 current=root;return root
end
function World.ensure(RTS)
 local old=workspace:FindFirstChild("RTSLobby")
 if old and old:GetAttribute("RTS_RuntimeLobby74")then current=old;return old end
 if old then old.Parent=nil end
 if World.isMatchServer()then return holdingArea(RTS)end
 local settings=SS:FindFirstChild("RTSLobbySettings");local snapshot=settings and settings:FindFirstChild("ActiveScene")
 local authored=false;local root
 if snapshot then
  root=Rules.cleanRuntime(snapshot:Clone());root.Name="RTSLobby";root:SetAttribute("RTS_RuntimeLobby74",true)
  root:PivotTo(root:GetPivot()+V(0,0,-1200));pcall(function()root.ModelStreamingMode=Enum.ModelStreamingMode.Persistent end);root.Parent=workspace
  local audit=Rules.check(root,false)
  if audit.Ready then authored=true else warn("[IRONVALE LOBBY] Invalid authored scene; using safe courtyard: "..table.concat(audit.Errors," / "));root:Destroy();root=nil end
 end
 if not root then root=require(SS.RTSLobbyDefault74).build();root:SetAttribute("RTS_DefaultLobby74",true);root:SetAttribute("RTS_RuntimeLobby74",true);root.Parent=workspace;World.Spawn=CFrame.new(0,5,-1200)end
 current=root;pcall(function()root.ModelStreamingMode=Enum.ModelStreamingMode.Persistent end)
 local interaction=event(RTS,"LobbyInteraction74")
 if authored then
  local spawns=Rules.validSpawns(root);World.Spawn=spawns[1]or fallbackPad()
  for i,cf in spawns do
   local s=Instance.new("SpawnLocation");s.Name="LobbyArrival_"..i;s.Size=V(4,.2,4);s.CFrame=cf*CFrame.new(0,-3.3,0);s.Anchored=true;s.Transparency=1;s.CanCollide=false;s.CanTouch=false;s.Neutral=true;s.Duration=0;s.Parent=root
  end
  for _,m in Rules.markers(root)do local id=m:GetAttribute("RTS_LobbyMarker74");local d=Rules.Definitions[id];local anchor=m:FindFirstChild("Anchor")
   if d.Action and anchor then
    local prompt=Instance.new("ProximityPrompt");prompt.Name="Lobby_"..id;prompt.ActionText="Open";prompt.ObjectText=d.Name;prompt.HoldDuration=0;prompt.MaxActivationDistance=14;prompt.RequiresLineOfSight=false;prompt.Parent=anchor
    if root:GetAttribute("RTS_LobbyRevision112")or root:GetAttribute("RTS_LobbyHub213")then
     local labels={LobbyParty="Party",LobbyPerks="Playstyles",LobbyInfo="Guide",LobbyRanks="Leaderboards",LobbyPlay="PLAY",LobbyShop="Shop",LobbyPets="Pets",LobbyDaily="Daily reward"}
     local sign=Instance.new("BillboardGui");sign.Name="CitadelWayfinding112";sign.Size=UDim2.fromOffset(104,26);sign.StudsOffset=V(0,5.4,0);sign.MaxDistance=48;sign.AlwaysOnTop=true;sign.Parent=anchor
     local text=Instance.new("TextLabel");text.Size=UDim2.fromScale(1,1);text.Text=labels[id]or d.Name;text.TextSize=12;text.Font=Enum.Font.BuilderSansBold;text.TextColor3=Color3.fromRGB(225,207,163);text.BackgroundColor3=Color3.fromRGB(18,28,31);text.BackgroundTransparency=.24;text.BorderSizePixel=0;text.Parent=sign
     local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,7);corner.Parent=text
    end
    local last={};prompt.Triggered:Connect(function(p)local now=os.clock();if now-(last[p]or 0)<.5 then return end;last[p]=now;offer(interaction,p,anchor,d.Action)end)
   end
  end
 end
 root:SetAttribute("RTS_ActiveLobbyName74",authored and settings.ActiveLobby.Value or"Original courtyard")
 -- the loading screen stays up until this many parts have streamed in (RTSLoadClient)
 local parts=0;for _,p in root:GetDescendants()do if p:IsA("BasePart")then parts+=1 end end;root:SetAttribute("RTS_LobbyParts",parts)
 return root
end
return World