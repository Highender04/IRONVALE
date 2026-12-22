-- Single owner for the lobby, queue, party, profile and settings.
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local RTS=game.ReplicatedStorage:WaitForChild("RTS")
local C=require(RTS:WaitForChild("Constants"))
local MatchModes=require(RTS:WaitForChild("RTSMatchModes86"))
local UI=require(RTS:WaitForChild("IronvaleUI"));local P=UI.C
local homePresentation
local events=RTS:WaitForChild("Events")
local Orders=require(RTS:WaitForChild("RTSChallengeView"))
local old=pg:FindFirstChild("MainMenuGui");if old then old:Destroy()end
local gui=UI.make("ScreenGui",pg,{Name="MainMenuGui",ResetOnSpawn=false,DisplayOrder=40,IgnoreGuiInset=false})
local bg=UI.make("Frame",gui,{Name="CinematicVeil",Size=UDim2.fromScale(1,1),BackgroundColor3=P.Ink,BorderSizePixel=0})
UI.make("UIGradient",bg,{Rotation=0,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.03),NumberSequenceKeypoint.new(.35,.08),NumberSequenceKeypoint.new(.65,.66),NumberSequenceKeypoint.new(1,1)})})
local rail=UI.make("Frame",bg,{Name="Navigation",BackgroundTransparency=1})
local crest=UI.icon(rail,"Crown",36)
local over=UI.text(rail,"Eyebrow","THE CROWN • THE CROSSING • THE CONQUEST",10,{TextColor3=P.Gold})
local title=UI.text(rail,"Title","IRONVALE",54,{Font=UI.Heading,TextColor3=P.Text})
local tagline=UI.text(rail,"Tagline","A kingdom is earned.",17,{Font=UI.Heading,TextColor3=P.Bright})
local nav=UI.make("Frame",rail,{Name="Pages",BackgroundTransparency=1})
local selected="Home";local buttons={};local battleSettings=false;local ordersOverlay=false;local ordersRefreshAt=0;local ordersClock=0
local card=UI.make("Frame",bg,{Name="WarTable",Visible=false,BackgroundTransparency=.03});UI.panel(card);bg:SetAttribute("NonExclusive",true);UI.modal(bg,card)
local eyebrow=UI.text(card,"Section","WAR COUNCIL",10,{TextColor3=P.Gold})
local heading=UI.text(card,"Heading","Choose your battlefield",30,{Font=UI.Heading})
local redraw
local close=UI.action(card,"Back","×",function()selected="Home";battleSettings=false;ordersOverlay=false;gui.DisplayOrder=40;gui.Enabled=(player:GetAttribute("RTS_MatchPhase")or"Lobby")=="Lobby";bg.Visible=gui.Enabled;if redraw then redraw()end end);close.Size=UDim2.fromOffset(44,44);close.TextSize=22
local content=UI.make("ScrollingFrame",card,{Name="Content",BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,ScrollBarImageColor3=P.Gold,ScrollingDirection=Enum.ScrollingDirection.Y})
UI.make("UIListLayout",content,{Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder})
UI.make("UIPadding",content,{PaddingBottom=UDim.new(0,12),PaddingRight=UDim.new(0,6),PaddingLeft=UDim.new(0,1)})
local foot=UI.make("Frame",bg,{Name="Footer",BackgroundTransparency=1})
local identity=UI.text(foot,"Identity",player.DisplayName.."  /  COMMANDER",11,{TextColor3=P.Muted})
local build=UI.text(foot,"Build","PRIVATE PLAYTEST • "..C.Version,10,{TextColor3=P.Muted,TextXAlignment=Enum.TextXAlignment.Right})
local status=UI.text(bg,"Status","Entering the war council…",12,{TextColor3=P.Bright})
local covenant=UI.action(rail,"Covenant","",function()
 local e=player.PlayerScripts:FindFirstChild("RTSOpenCovenant");if e then e:Fire()end
end)
local covenantHint=UI.text(rail,"CovenantHint","One choice. Locked for the coming battle.",10,{TextColor3=P.Muted})
local caption=UI.text(bg,"SceneCaption","THE GATES OF IRONVALE\nGather your allies. Write your history.",13,{TextColor3=P.Text,TextXAlignment=Enum.TextXAlignment.Right})
local walking=UI.action(bg,"Explore","Explore courtyard",function()player:SetAttribute("RTS_LobbyWalking",true)end)
local profile,lobby,match,battleFormats
local layoutPending=false
local queue={Status="Idle"};local difficulty="Normal";local busy=false
local function message(t)status.Text=tostring(t or"");if homePresentation then homePresentation:message(t)end end
local function request(name,...)
 local remote=events:FindFirstChild(name)
 if not remote then message("Still connecting. Please wait.");return end
 local r,err=UI.request(remote,15,...)
 if err then message(err);return end
 if r and r.Message then message(r.Message)end
 return r
end
local function row(name,titleText,detail,callback,height,primary)
 local f=UI.make(callback and"TextButton"or"Frame",content,{Name=name,Size=UDim2.new(1,-5,0,height or 78),BackgroundColor3=P.Raised,BorderSizePixel=0})
 if callback then f.Text="";UI.button(f,primary);f.Activated:Connect(callback)else UI.panel(f,true)end
 local t=UI.text(f,"Name",titleText,16,{Font=UI.Strong,TextColor3=primary and P.Ink or P.Text,Position=UDim2.fromOffset(14,10),Size=UDim2.new(1,-28,0,24)})
 UI.text(f,"Description",detail or"",12,{TextColor3=primary and P.Ink or P.Muted,Position=UDim2.fromOffset(14,36),Size=UDim2.new(1,-28,1,-43),TextYAlignment=Enum.TextYAlignment.Top})
 return f
end
local function settings(k,v)
 task.spawn(function()
  local r=request("ProfileAction","Settings",{[k]=v});if r and r.Profile then profile=r.Profile;redraw()end
 end)
end
local function join(mode,tutorial,campaign)
 if busy then return end
 busy=true
 if tutorial then
  selected="Practice"
  layoutPending=true
  message("Finding an Easy 1v1 match…")
 else message("Requesting "..mode.."…") end
 if homePresentation then redraw() end
 task.spawn(function()
  local r=request("QueueAction","Join",{Mode=mode,Difficulty=tutorial and "Easy" or difficulty,Guided=tutorial==true,Campaign=campaign})
  if r and r.Ok and not tutorial and selected=="Home" and not(campaign and require(RTS.RTSSieges).ById[campaign])then -- pass 211: a siege or the sandbox comes back to Home
   selected=MatchModes.isSolo(mode)and"Practice"or"Play"
  end
  busy=false;redraw()
 end)
end
local function party(a,v)
 if busy then return end;busy=true;message("Updating your party…");redraw()
 task.spawn(function()local r=request("LobbyPartyAction",a,v);if r and r.State then lobby=r.State end;busy=false;redraw()end)
end
homePresentation=require(RTS:WaitForChild("RTSHomeScreen83")).new({
 Gui=gui,Player=player,C=C,
 Navigate=function(page)selected=page;layoutPending=true;redraw()end,
 Refresh=function()redraw()end,
 Explore=function()player:SetAttribute("RTS_LobbyWalking",true)end,
 Join=function(mode,tutorial,level)if not tutorial then difficulty=level or difficulty end;join(mode,tutorial)end,
 StartChapter=function(id)local c=require(RTS.RTSCampaign).ById[id];if c then join(c.Mode,false,id)end end,
 StartSiege=function(id)local s=require(RTS.RTSSieges).ById[id];if s then join(s.Mode,false,id)end end, -- pass 210: Beat This Siege
 Party=party,Setting=settings,
 InviteFriends=function()
  if busy then return end;busy=true;redraw()
  task.spawn(function()
   local social=game:GetService("SocialService")
   local ok,allowed=pcall(function()return social:CanSendGameInviteAsync(player)end)
   if ok and allowed then
    local shown=pcall(function()social:PromptGameInvite(player)end)
    message(shown and"Choose friends in Roblox's invitation window. Private play permissions still apply."or"Roblox could not open its invitation window.")
   else message("Roblox friend invitations are unavailable here. Your friends can join using the private game link if they have play access.")end
   busy=false;redraw()
  end)
 end,
 RefreshProfile=function()task.spawn(function()local result=request("GetProfile");if result then profile=result;redraw()end end)end,
 CancelQueue=function()if busy then return end;busy=true;redraw();task.spawn(function()request("QueueAction","Cancel");busy=false;redraw()end)end,
 SwitchToAI=function()if busy then return end;busy=true;redraw();task.spawn(function()request("QueueAction","SwitchToAI");busy=false;redraw()end)end,
 ChoosePerk=function(id)events.DevelopmentAction:FireServer("ChoosePerk",nil,id)end,
 ViewProfile=function(id)
  if busy then return end
  if id==player.UserId then homePresentation.PublicProfile=nil;selected="Profile";redraw();return end
  local origin=selected;busy=true;redraw()
  task.spawn(function()local result=request("GetPublicProfile87",id);busy=false;if result and result.Ok and selected==origin then homePresentation.PublicProfile=result.Profile;selected="Profile"end;redraw()end)
 end,
 ProfileAction=function(action,value)
  if busy then return end;busy=true;redraw()
  task.spawn(function()local result=request("ProfileAction",action,value);if result and result.Profile then profile=result.Profile end;if result and result.Ok and action=="Appearance"then homePresentation.AppearanceDraft=nil;homePresentation.PublicProfile=nil;selected="Profile";message("Profile appearance updated.")elseif action=="Title" then message(result and (result.Message or (result.Ok and "Title updated.")) or "Your title could not be updated. Try again.")end;busy=false;redraw()end)
 end,
})
redraw=function()
 if not battleSettings and not ordersOverlay then
  homePresentation:render(selected,{Profile=profile,Lobby=lobby,Queue=queue,Difficulty=difficulty,Busy=busy,BattleFormats=battleFormats})
  return
 end
 for _,x in content:GetChildren()do if x:IsA("GuiObject")then x:Destroy()end end
 card.Visible=selected~="Home"
 for name,b in pairs(buttons)do b.TextColor3=name=="Play"and P.Ink or(selected==name and P.Bright or P.Text);UI.stroke(b,selected==name and P.Gold or P.Edge,selected==name and .1 or .8)end
 if buttons.Contracts then local orders=profile and profile.Challenges;buttons.Contracts.Text="Daily orders"..(orders and("  "..orders.PaidCount.."/3")or"")end
 identity.Text=player.DisplayName.."  /  "..(profile and profile.Title or"Commander")
 heading.Text=({Contracts="Orders of the crown",Play="Choose your battle",Party="Gather your allies",Profile="Your legacy",Settings="Preferences",Guide="The field manual"})[selected]or"War council"
 eyebrow.Text=selected=="Play"and"MUSTER YOUR FORCES"or"WAR COUNCIL"
 if selected=="Play"then
  local profileStatus=profile and profile.Status or"Loading"
  if profileStatus~="Ready"then
   local title=profileStatus=="Guest"and"Temporary progress"or profileStatus=="SaveRetry"and"Saving needs a retry"or profileStatus=="Locked"and"Profile in use"or"Loading your profile"
   local detail=profileStatus=="Guest"and"You can practice, but settings and rewards may not save this session."or profileStatus=="SaveRetry"and"Keep this session open. Saving retries automatically; queuing resumes after recovery."or profileStatus=="Locked"and"Another server owns your profile. Rejoin after that session has closed."or"Choose a covenant or read the manual while your profile loads."
   row("ProfileStatus",title,detail,nil,88)
  end
  if queue.Status~="Idle"then
   row("Searching",queue.Mode or"Finding a battle",queue.Message or"Searching across servers…",nil,82)
   row("CancelQueue","Leave queue","Cancels the queue for your whole party.",function()task.spawn(function()request("QueueAction","Cancel")end)end,74)
  else
   local modes=UI.make("Frame",content,{Name="Modes",Size=UDim2.new(1,-5,0,178),BackgroundTransparency=1})
   UI.make("UIGridLayout",modes,{CellSize=UDim2.new(.5,-5,0,84),CellPadding=UDim2.fromOffset(10,10),SortOrder=Enum.SortOrder.LayoutOrder})
   for i,m in ipairs({"1v1","2v2","3v3","Singleplayer"})do
    local titles={["1v1"]="01   Duel",["2v2"]="02   Alliance",["3v3"]="03   Grand battle",Singleplayer="04   Practice"}
    local details={["1v1"]="Two commanders. Every crossing matters.",["2v2"]="Four commanders. Plan with an ally.",["3v3"]="Six commanders. Hold a united front.",Singleplayer="Learn the opening or challenge an AI kingdom."}
    local choice=row("Join_"..m,titles[m],details[m],function()join(m)end,84,false);choice.LayoutOrder=i;choice.Parent=modes
   end
   local difficultyRow=UI.make("Frame",content,{Name="Difficulty",Size=UDim2.new(1,-5,0,104),BackgroundTransparency=1})
   UI.text(difficultyRow,"Caption","Practice difficulty",13,{TextColor3=P.Gold,Size=UDim2.new(1,0,0,22)})
   for i,value in ipairs({"Easy","Normal","Hard"})do
    local b=UI.action(difficultyRow,value,value,function()difficulty=value;redraw()end,value==difficulty)
    b.Position=UDim2.new((i-1)/3,0,0,28);b.Size=UDim2.new(1/3,-6,0,44)
    UI.enabled(b,value~=difficulty)
   end
   UI.text(difficultyRow,"Rules","Same prices and combat rules. Difficulty changes AI decisions.",10,{TextColor3=P.Muted,Position=UDim2.fromOffset(0,78),Size=UDim2.new(1,0,0,22)})
   row("Tutorial","Learn to play","A guided opening against Easy AI.",function()join("Singleplayer",true)end,72)
  end
 elseif selected=="Party"then
  row("PartyHelp","Stand together","Up to three allies. Duos: 2v2 or 3v3. Trios: 3v3. The leader queues; everyone readies.",nil,104)
  if lobby and lobby.MyParty then
   local p=lobby.MyParty;local names={};for _,m in ipairs(p.Members)do names[#names+1]=m.DisplayName end
   row("MyParty",table.concat(names," + "),"Party leader: "..p.LeaderDisplayName,nil,80)
   row("LeaveParty","Leave party","Return to independent matchmaking.",function()party("Leave")end,70)
  else row("CreateParty","Create a party","Other commanders in this server can join your banner.",function()party("Create")end,74,true)end
  for i,p in ipairs(lobby and lobby.Parties or{})do
   if not lobby.MyPartyId or p.Id~=lobby.MyPartyId then row("Party_"..i,p.LeaderDisplayName.."'s banner",p.MemberCount.."/"..(p.MaxMembers or 3).." allies · Join",function()party("Join",p.Id)end,72)end
  end
  row("ServerPlayers",tostring(lobby and lobby.PlayerCount or 0).." commander(s) here","Parties form here; matchmaking searches across servers.",nil,72)
 elseif selected=="Contracts"then
  Orders.render(content,profile,function(id)
   if busy then return end;busy=true
   task.spawn(function()local result=request("ProfileAction","Title",id);if result and result.Profile then profile=result.Profile end;busy=false;redraw()end)
  end)
 elseif selected=="Profile"then
  local p=profile or{}
  row("Stats","Level "..(p.Level or 1).."  ·  "..(p.XP or 0).." XP",string.format("%d victories   /   %d defeats   /   %d matches",p.Wins or 0,p.Losses or 0,p.Matches or 0),nil,82)
  row("FairProgression","Your banner, your story","Progress unlocks banners. Armies and economy remain fair for everyone.\nProfile: "..tostring(p.Status or"Loading"),nil,98)
  for i,b in ipairs(p.Banners or{})do
   row("Banner_"..i,(p.Banner==b.Name and"Equipped  ·  "or"")..b.Name,b.Unlocked and"Equip this banner"or(b.RequiredXP.." XP required"),function()
    if not b.Unlocked then message("Complete matches to earn banner XP.");return end
    task.spawn(function()local r=request("ProfileAction","Banner",b.Name);if r and r.Profile then profile=r.Profile;redraw()end end)
   end,70)
  end
 elseif selected=="Settings"then
  local s=profile and profile.Settings or{}
  row("CharacterSpeedHelp","Character movement","This changes your commander avatar only. Troop speeds and combat rules stay unchanged.",nil,76)
  local speed=s.AvatarSpeed or 18;local lastSpeedAt=0
  local minimum,maximum=C.Avatar.MinWalkSpeed,C.Avatar.MaxWalkSpeed
  local span=math.max(1,maximum-minimum);local step=math.max(1,C.Avatar.Step or 1)
  local function speedFor(value)return math.clamp(math.floor((minimum+span*value)/step+.5)*step,minimum,maximum)end
  UI.slider(content,"AvatarSpeed","Character speed",math.clamp((speed-minimum)/span,0,1),function(v)settings("AvatarSpeed",speedFor(v))end,{
   Format=function(v)return tostring(speedFor(v)).." studs/s"end,
   Preview=function(v)if os.clock()-lastSpeedAt>.15 then lastSpeedAt=os.clock();events.AvatarSpeedRequested:FireServer(speedFor(v))end end})
  local q=s.Quality or"Balanced"
  local quality=UI.make("Frame",content,{Name="Quality",Size=UDim2.new(1,-5,0,110),BackgroundColor3=P.Raised,BorderSizePixel=0});UI.panel(quality,true)
  UI.text(quality,"Caption","Visual quality",14,{Position=UDim2.fromOffset(14,8),Size=UDim2.new(1,-28,0,22)})
  UI.text(quality,"Help","Low reduces troop animation work in large battles.",11,{TextColor3=P.Muted,Position=UDim2.fromOffset(14,31),Size=UDim2.new(1,-28,0,22)})
  for i,v in ipairs({"Low","Balanced","High"})do
   local b=UI.action(quality,v,v,function()settings("Quality",v)end,v==q)
   b.Position=UDim2.new((i-1)/3,8,1,-50);b.Size=UDim2.new(1/3,-16,0,44);b.Active=v~=q
  end
  for _,d in ipairs({{"MusicVolume","Music"},{"SfxVolume","Sound effects"}})do local v=s[d[1]]or 0
   UI.slider(content,d[1],d[2],v,function(amount)settings(d[1],amount)end)
  end
  row("ShowTutorial","Opening guide  ·  "..(s.ShowTutorial~=false and"On"or"Off"),"Contextual steps for establishing your first economy. You can reopen it from the battle menu.",function()settings("ShowTutorial",s.ShowTutorial==false)end,76)
  row("ReplayTutorial","Replay tutorial","Beat the raiders, build an army and burn down their Castle, with help at every step. Skip it at any point.",function()require(RTS.RTSFirstJoinGuide132).open({Replay=true})end,76)
 elseif selected=="Guide"then
  local chapters={
   {"Your first settlement","Train a Builder at your Castle. Move beside a marked field and build a Farm. Add a House, a second Farm and a Barracks."},
   {"Gold and growth","Level I Farms earn 15 gold/min before bonuses. Castles and Keeps each earn 20 gold/min. Markets invest gold for 3.5 minutes and return principal plus profit; they earn no passive income. Fight for central fields."},
   {"Your covenant","Choose one covenant in the lobby before queuing. It stays locked for the match. King aura benefits require your living, deployed King. Exclusive unlocks remain available; a Chapel extends the aura."},
   {"Army counters","Spears stop horses. Shieldmen absorb direct attacks but suffer against Wizard and siege splash. Spread formations, screen ranged troops and raid unsupported siege. Wizards are fragile."},
   {"Desktop commands","WASD walks; right-drag looks; wheel zooms. Drag-select your troops; right-click to move, attack, repair or garrison. Q: attack-move. Shift: queue orders. Z: choose formation. Backspace: stop. Home: Castle. End: army. Period: idle Builder. Ctrl+number saves a group."},
   {"Touch commands","Joystick walks; drag looks; pinch zooms. Tap to select, then Move or Attack and tap the battlefield. Building, recruitment and orders share the bottom command deck."},
   {"Construction and production","Place freely on supported ground. Idle nearby Builders assist automatically; manual orders take priority. Damaged structures need 10 seconds without hits before repair. Queues reserve housing; clear blocked exits. Select a building for management."},
   {"Fortify and prevail","Shift-select two owned towers and connect them within range. Gatehouses fit allied walls and offer Auto, Hold Open and Locked. Garrisons provide shelter and described support. Protect your Castle: destroying every enemy Castle wins. Results offer a fresh rematch."},
  }
  for i,c in ipairs(chapters)do row("Chapter_"..i,c[1],c[2],nil,i==5 and 166 or 124)end
 end
end
for i,d in ipairs({{"Play","Find a battle"},{"Contracts","Daily orders"},{"Party","Party"},{"Profile","Your legacy"},{"Guide","Field manual"},{"Settings","Settings"}})do
 local b=UI.action(nav,d[1],d[2]..(i==1 and""or""),function()selected=d[1];redraw()end,i==1);b.LayoutOrder=i;b.TextXAlignment=Enum.TextXAlignment.Left
 UI.make("UIPadding",b,{PaddingLeft=UDim.new(0,16)});buttons[d[1]]=b
end
-- Close uses one ordered callback so layout cannot race content visibility.
local function applyProfile(p)
 profile=p;local s=p.Settings or{}
 for k,v in pairs({RTS_Quality=s.Quality or"Balanced",RTS_ShowTutorial=player:GetAttribute("RTS_GuidedOpening149")==true or s.ShowTutorial~=false,RTS_MusicVolume=s.MusicVolume or .35,RTS_SfxVolume=s.SfxVolume or .65,RTS_ReducedMotion=s.ReducedMotion==true})do player:SetAttribute(k,v)end
 if gui.Enabled then redraw()end
end
local function state()
 local phase=player:GetAttribute("RTS_MatchPhase")or"Lobby"
 local available=(phase=="Lobby"or not(match and match.Participant))and phase~="Playing"
 gui.Enabled=(available and player:GetAttribute("RTS_LobbyWalking")~=true)or(phase=="Playing"and battleSettings)or(phase=="Results"and ordersOverlay)
 gui.DisplayOrder=ordersOverlay and 70 or 40
 bg:SetAttribute("NonExclusive",not battleSettings and not ordersOverlay)
 bg.Visible=gui.Enabled and(battleSettings or ordersOverlay)
 homePresentation:setVisible(gui.Enabled and not battleSettings and not ordersOverlay)
 player:SetAttribute("RTS_LobbyCinematic",gui.Enabled and phase=="Lobby")
 player:SetAttribute("RTS_UIState",available and"Courtyard"or(phase=="Playing"and"InGame"or"MatchLobby"))
end
local openSettings=Instance.new("BindableEvent");openSettings.Name="RTSOpenSettings";openSettings.Parent=player.PlayerScripts
openSettings.Event:Connect(function()battleSettings=true;selected="Settings";redraw();state();layoutPending=true end)
player:GetAttributeChangedSignal("RTS_MatchPhase"):Connect(function()battleSettings=false;ordersOverlay=false;state()end)
player:GetAttributeChangedSignal("RTS_LobbyWalking"):Connect(state)
player:GetAttributeChangedSignal("RTS_LobbyPerk"):Connect(function()
 homePresentation.PendingPerk=nil;if gui.Enabled and not battleSettings and not ordersOverlay then redraw()end
end)
local homeNavigate=Instance.new("BindableEvent");homeNavigate.Name="RTSHomeNavigate83";homeNavigate.Parent=player.PlayerScripts
homeNavigate.Event:Connect(function(page)
 if(player:GetAttribute("RTS_MatchPhase")or"Lobby")~="Lobby"then return end
 player:SetAttribute("RTS_LobbyWalking",false);selected=page or"Home";redraw();state();layoutPending=true
end)
player:GetAttributeChangedSignal("RTS_MenuOpen"):Connect(function()
 if player:GetAttribute("RTS_MenuOpen")then
  player:SetAttribute("RTS_LobbyWalking",false);selected=player:GetAttribute("RTS_MenuTab")or"Settings";if selected=="How to Play"then selected="Guide"end;redraw()
 end
 state()
end)
local openOrders=Instance.new("BindableEvent");openOrders.Name="RTSOpenOrders";openOrders.Parent=player.PlayerScripts
openOrders.Event:Connect(function()
 local phase=player:GetAttribute("RTS_MatchPhase")or"Lobby"
 if phase~="Lobby"and phase~="Playing"and phase~="Results"then return end
 ordersOverlay=phase=="Results";battleSettings=phase=="Playing";selected="Contracts";redraw();state();layoutPending=true
end)
local revisions={Profile=0,Lobby=0,Queue=0,Match=0,Formats=0}
events:WaitForChild("QueueState").OnClientEvent:Connect(function(s)
 revisions.Queue+=1
 local changed=s.Status~=queue.Status or s.Mode~=queue.Mode or s.Since~=queue.Since
  or s.Message~=queue.Message or s.CanCancel~=queue.CanCancel or s.Waiting~=queue.Waiting or s.CanSwitchToAI~=queue.CanSwitchToAI
 queue=s
 if not changed then return end
 message(s.Message)
 if selected=="Play" or selected=="Practice" or selected=="Party" or selected=="PerkDetail" then redraw()
 else homePresentation.Data.Queue=queue;homePresentation:update(true)end
end)

events:WaitForChild("LobbyInteraction74").OnClientEvent:Connect(function(action)
 if(player:GetAttribute("RTS_MatchPhase")or"Lobby")~="Lobby"then return end
 player:SetAttribute("RTS_LobbyWalking",false)
 if action=="Perks"then selected="Home";redraw();local e=player.PlayerScripts:FindFirstChild("RTSOpenCovenant");if e then e:Fire()end
 elseif action=="Party"then selected="Party";redraw()
 elseif action=="Info"then selected="Guide";redraw()
 elseif action=="Ranks"then selected="Ranks";redraw() -- pass 192: the Hall of Champions in the lobby
 elseif action=="Play"then selected="Play";redraw() -- pass 213: lobby stations
 elseif action=="Shop"or action=="Daily"then local e=player.PlayerScripts:FindFirstChild("RTSOpenShop213");if e then e:Fire(action)end
 elseif action=="Pets"then local e=player.PlayerScripts:FindFirstChild("RTSOpenPets213");if e then e:Fire()end end
end)
events:WaitForChild("MatchState").OnClientEvent:Connect(function(s)
 if match and match.Guided and not s.Guided and profile and profile.Settings then
  player:SetAttribute("RTS_ShowTutorial",profile.Settings.ShowTutorial~=false)
 end
 match=s
 state()
end)
-- Subscribe before snapshots: a late initial request must not overwrite a newer event.
local function applyLobby(v)
 local old=lobby
 local previous={}
 for _,inv in old and old.Invites or{}do previous[inv.Id]=true end
 local before,after=old and old.MyParty,v.MyParty
 local partyChanged=not old or old.MyPartyId~=v.MyPartyId or old.MyPartyLeader~=v.MyPartyLeader
  or (before and before.MemberCount or 1)~=(after and after.MemberCount or 1)
 lobby=v
 for _,inv in v.Invites or{}do
  if not previous[inv.Id]then message(inv.Name.." invited you to a party. Open Party to respond.");break end
 end
 if battleSettings or ordersOverlay then return end
 if selected=="Party" or selected=="People" or partyChanged and (selected=="Play" or selected=="Practice") then
  redraw()
 else
  homePresentation.Data.Lobby=lobby
  homePresentation:update(true)
 end
end
events:WaitForChild("LobbyStateChanged").OnClientEvent:Connect(function(v)
 revisions.Lobby+=1
 applyLobby(v)
end)
events:WaitForChild("ProfileChanged").OnClientEvent:Connect(function(v)revisions.Profile+=1;applyProfile(v)end)
local function bootstrap(key,name,apply)
 local revision=revisions[key]
 task.spawn(function()local v=request(name);if v and revisions[key]==revision then apply(v)end end)
end
bootstrap("Match","GetMatchState",function(v)if not match or(v.Revision or 0)>=(match.Revision or 0)then match=v;state()end end)
bootstrap("Lobby","LobbyGetState",applyLobby)
bootstrap("Profile","GetProfile",applyProfile)
bootstrap("Queue","GetQueueState",function(v)queue=v;redraw()end)
bootstrap("Formats","GetBattleFormats86",function(v)battleFormats=v;redraw()end)
message("Choose a covenant, then find a battle.")
-- Size changes, not frame updates, drive layout.
local function layout()
 if not battleSettings and not ordersOverlay then homePresentation:layout();return end
 local size=gui.AbsoluteSize;local w,h=size.X,size.Y;local compact=h<570;local portrait=w<620
 local left=portrait and 20 or math.clamp(w*.055,24,90)
 local tiny=h<400
 rail.Position=UDim2.fromOffset(left,tiny and 12 or(compact and 46 or 82))
 rail.Size=UDim2.fromOffset(portrait and w-40 or math.min(330,w*.34),h-100)
 crest.Position=UDim2.fromOffset(0,0);crest.Visible=not compact
 over.Position=UDim2.fromOffset(0,compact and 0 or 48);over.Size=UDim2.new(1,0,0,18);over.TextSize=portrait and 8 or 10
 title.Position=UDim2.fromOffset(-3,tiny and 14 or(compact and 18 or 69));title.Size=UDim2.new(1,24,0,compact and 60 or 78);title.TextSize=tiny and 42 or(portrait and 48 or(compact and 54 or 66))
 tagline.Position=UDim2.fromOffset(0,tiny and 58 or(compact and 72 or 138));tagline.Size=UDim2.new(1,0,0,24)
 local navY=tiny and 86 or(compact and 110 or 188)
 local navHeight=188
 nav.Position=UDim2.fromOffset(0,navY);nav.Size=UDim2.new(1,0,0,compact and 212 or 252)
 for i,name in ipairs({"Play","Contracts","Party","Profile","Guide","Settings"})do
  local b=buttons[name]
  if i==1 then b.Position=UDim2.fromOffset(0,0);b.Size=UDim2.new(1,0,0,44)
  else local n=i-2;b.Position=UDim2.new((n%2)*.5,n%2==1 and 4 or 0,0,56+math.floor(n/2)*44);b.Size=UDim2.new(.5,-4,0,44);b.BackgroundTransparency=1 end
 end
 covenant.Position=UDim2.fromOffset(0,navY+navHeight+(tiny and 4 or 10));covenant.Size=UDim2.new(1,0,0,44)
 covenantHint.Position=UDim2.fromOffset(0,navY+navHeight+58);covenantHint.Size=UDim2.new(1,0,0,22);covenantHint.Visible=not compact
 local cw=(portrait or tiny)and w-24 or math.clamp(w*.46,320,580)
 card.AnchorPoint=Vector2.new(battleSettings and .5 or 1,.5);card.Position=battleSettings and UDim2.fromScale(.5,.5)or UDim2.new(1,-((portrait or tiny)and 12 or left),.5,6);card.Size=UDim2.fromOffset(cw,math.min(660,h-38));card.ZIndex=1
 rail.Visible=not battleSettings and not((portrait or tiny)and selected~="Home")
 foot.Visible=not battleSettings and not tiny;status.Visible=not battleSettings and not tiny
 eyebrow.Position=UDim2.fromOffset(22,17);eyebrow.Size=UDim2.new(1,-80,0,16)
 heading.Position=UDim2.fromOffset(20,35);heading.Size=UDim2.new(1,-78,0,36);heading.TextSize=28
 close.Position=UDim2.new(1,-56,0,16)
 content.Position=UDim2.fromOffset(20,86);content.Size=UDim2.new(1,-40,1,-104)
 foot.Position=UDim2.new(0,left,1,-30);foot.Size=UDim2.new(1,-2*left,0,20)
 identity.Size=UDim2.fromScale(.65,1);build.Position=UDim2.fromScale(.65,0);build.Size=UDim2.fromScale(.35,1)
 status.Position=UDim2.new(0,left,1,-58);status.Size=UDim2.new(1,-2*left,0,22)
 caption.AnchorPoint=Vector2.new(1,1);caption.Position=UDim2.new(1,-left,1,-90);caption.Size=UDim2.fromOffset(math.min(350,w*.4),50);caption.Visible=selected=="Home"and not portrait and not battleSettings and not tiny
 walking.AnchorPoint=Vector2.new(1,0);walking.Position=UDim2.new(1,-left,0,20);walking.Size=UDim2.fromOffset(172,44);walking.Visible=selected=="Home"and not battleSettings
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
local lastSelected
Run.Heartbeat:Connect(function(dt)
 if selected~=lastSelected or layoutPending then layoutPending=false;lastSelected=selected;layout()end
 if battleSettings and not bg.Visible then battleSettings=false;state()end
 if not gui.Enabled then return end
 if not battleSettings and not ordersOverlay then
  homePresentation:update();return
 end
 if selected=="Contracts"and profile and profile.Challenges then
  ordersClock+=dt
  if ordersClock>=1 then
   ordersClock=0;local now=workspace:GetServerTimeNow();Orders.updateTimers(content,profile.Challenges,now)
   if(now>=profile.Challenges.DailyResetAt or now>=profile.Challenges.WeeklyResetAt)and os.clock()>ordersRefreshAt then
    ordersRefreshAt=os.clock()+8
    task.spawn(function()local value=request("GetProfile");if value then applyProfile(value)end end)
   end
  end
 end
 local id=player:GetAttribute("RTS_LobbyPerk")or"WarDrums";local d=C.King.Perks[id]
 covenant.Text="Covenant   /   "..(d and d.Name or"War Drums").."   ›"
 UI.enabled(covenant,queue.Status=="Idle")
 if queue.Status=="Waiting"or queue.Status=="Claimed"then local n=math.max(0,os.time()-(queue.Since or os.time()));status.Text=string.format("%s  •  Searching %02d:%02d  •  %s",queue.Mode or"Battle",math.floor(n/60),n%60,queue.Message or"")end
end)
state();redraw();layout()



