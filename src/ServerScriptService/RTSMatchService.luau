-- One server-owned match per battlefield. Clients request actions; the server owns phases.
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local Rules=require(script.Parent.RTSMatchRules)
local Modes=require(game.ReplicatedStorage.RTS.RTSMatchModes86)
local FirstMatch = require(script.Parent.RTSFirstMatch149)
local Funnel=require(script.Parent.RTSQueueFunnel)
local Campaign=require(game.ReplicatedStorage.RTS.RTSCampaign)
local LiveConfig=require(script.Parent.RTSLiveConfig216) -- pass 216: tutorial A/B hook
local MatchService = {}
MatchService.__index = MatchService

local function ensureRemote(folder, name, class)
	local remote = folder:FindFirstChild(name)
	if remote and not remote:IsA(class) then error("Unexpected remote class: " .. name) end
	if not remote then remote = Instance.new(class); remote.Name = name; remote.Parent = folder end
	return remote
end

function MatchService.new(options)
	local self = setmetatable({
		Options = options, Phase = "Lobby", Mode = "1v1", Round = 0, Deadline = 0,
		Participants = {}, Ready = {}, Votes = {}, Maps = {}, Winner = nil, Message = "", Random=Random.new(),
		RateTimes = {}, QueueGroup = {}, Difficulty = "Normal", Revision = 0, Busy = false, StartedAt=0,FinishedAt=0,ResultReason="", PreparationSerial=0,
	}, MatchService)
	local events = options.RTS:WaitForChild("Events")
	self.Action = ensureRemote(events, "MatchAction", "RemoteEvent")
	self.State = ensureRemote(events, "MatchState", "RemoteEvent")
	self.GetState = ensureRemote(events, "GetMatchState", "RemoteFunction")
	self.Action.OnServerEvent:Connect(function(player, action, value) self:request(player, action, value) end)
	self.GetState.OnServerInvoke = function(player) return self:snapshot(player) end
 self.LoadAck=ensureRemote(events,"BattlefieldReady","RemoteEvent")
 self.LoadAck.OnServerEvent:Connect(function(player,round,mapName,epoch)
  if self.Phase~="Countdown"or not self.Prepared or not self:isParticipant(player)or round~=self.Round or mapName~=self.SelectedMap or epoch~=self.Options.RTS:GetAttribute("RTS_RoundEpoch")then
   -- a solo match once hung here after the client said it was loaded; this shows which check refused it
   warn(string.format("[RTS MATCH] load ack from %s ignored: phase=%s prepared=%s round %s/%s map %s/%s epoch %s/%s",player.Name,tostring(self.Phase),tostring(self.Prepared),tostring(round),tostring(self.Round),tostring(mapName),tostring(self.SelectedMap),tostring(epoch),tostring(self.Options.RTS:GetAttribute("RTS_RoundEpoch"))))
   return
  end
  if not self.ClientReady[player.UserId]then self.ClientReady[player.UserId]=true;self:publish()end
 end)
	Players.PlayerRemoving:Connect(function(player) self:remove(player, true) end)
	task.spawn(function()
		while true do task.wait(0.25); self:tick() end
	end)
	self:publish()
	MatchService.Current = self
	return self
end

-- Only trusted matchmaking admission bypasses the public queue.
function MatchService:admit(roster,mode,groups,difficulty,guided,arrivalTimes,campaign)
 if self.Busy or self.Phase~="Lobby"or #self.Participants>0 then return false end
 local def=self.Options.Constants.Match.Modes[Modes.battlefield(mode)]
 local required=Modes.requiredHumans(self.Options.Constants,mode)
 if not required or #roster~=required then return false end
 local seen={}
 for _,p in roster do
  if p.Parent~=Players or seen[p.UserId]then return false end
  seen[p.UserId]=true
 end
 self.Mode,self.Difficulty,self.QueueGroup=mode,difficulty or"Normal",table.clone(groups)
 self.Participants=table.clone(roster);self.Ready={};self.Votes={};self.Maps={};self.Winner=nil
 if not self:seatTeams()then self.Participants={};return false end
 self.Guided=guided==true and mode=="Singleplayer" and difficulty=="Easy"
 -- story mode: a known chapter, solo only; it skips the ballot like a guided match
 local chapter=Modes.isSolo(mode)and(require(game.ReplicatedStorage.RTS.RTSCampaign).ById[campaign]or require(game.ReplicatedStorage.RTS.RTSSieges).ById[campaign])or nil -- pass 210: or a siege
 self.Campaign=chapter and chapter.Id or nil
 self.QueuedAt=arrivalTimes or{};self.EverPlayed=false
 if arrivalTimes then
  for _, player in roster do FirstMatch.arrive(player,self.Guided,self.Mode,arrivalTimes[tostring(player.UserId)]) end
 end
 self.Prepared,self.Counting,self.ClientReady,self.Failed=false,false,{},false
 self.Phase,self.Deadline="Ready",0
 for _,p in roster do p:SetAttribute("RTS_SelectedMode",mode)end
 self:publish(chapter and(chapter.Siege and(chapter.Sandbox and chapter.Title.."\n"..chapter.Pitch or string.format("Beat This Siege · %s\n%s",chapter.Title,chapter.Pitch))or string.format("%s · %s\n%s\nGoal: %s",Campaign.label(chapter),chapter.Title,chapter.Story,chapter.Goal))
  or self.Guided and"Starting your guided battle against Easy AI."or"Match found. Choose the battlefield.")
 self:openBallot()
 return true
end

function MatchService:isParticipant(player)
	return table.find(self.Participants, player) ~= nil
end

function MatchService:canPlay(player)
	return self.Phase == "Playing" and self:isParticipant(player)
end

-- story: include story-only battlefields (RTS_StoryOnly), which normal ballots never offer
function MatchService:mapOptions(mode,story)
	local layouts = {}
	for _, layout in Modes.mapModes(mode) do layouts[layout] = true end
	local definition = self.Options.Constants.Match.Modes[Modes.battlefield(mode) or ""]
	local folder = ServerStorage:FindFirstChild("RTSMaps")
	local result = {}
	if not definition or not folder then return result end
	for _, map in ipairs(folder:GetChildren()) do
		local authoredMode = map:GetAttribute("RTS_GameMode")
		if (map:IsA("Model") or map:IsA("Folder")) and layouts[authoredMode] and self.Options.Constants.Match.Modes[authoredMode]
			-- story maps are saved not launch-ready, so code without story mode never offers them
			and (map:GetAttribute("RTS_StoryOnly") == true and story or map:GetAttribute("RTS_LaunchReady") == true and map:GetAttribute("RTS_StoryOnly") ~= true)
			and (map:GetAttribute("RTS_AuditErrorCount") or 0) == 0 then
			local castles, spawns, farms, bridges, water = {}, {}, 0, 0, 0
			for _, object in ipairs(map:GetDescendants()) do
				local kind = object:GetAttribute("RTS_MapObjectType")
				local slot = object:GetAttribute("RTS_PlayerSlot")
				if kind == "Castle" and object:IsA("Model") and typeof(slot) == "number" then castles[slot] = (castles[slot] or 0) + 1 end
				if kind == "PlayerSpawn" and object:IsA("BasePart") and typeof(slot) == "number" then spawns[slot] = (spawns[slot] or 0) + 1 end
				if kind == "FarmPlot" and object:IsA("BasePart") then farms += 1 end
				if object:IsA("BasePart") and object:GetAttribute("RTS_BridgeWalkable") == true then bridges += 1 end
				if kind == "Water" and object:IsA("BasePart") then water += 1 end
			end
			local checklistOptional = map:GetAttribute("RTS_HandAuthored55")==true and map:GetAttribute("RTS_WorkshopChecklistRequired")==false
			local valid = (checklistOptional or farms >= definition.RequiredPlayers * 4) and (map:GetAttribute("RTS_HandAuthored55")==true or water == 0 or bridges > 0)
			for slot = 1, definition.RequiredPlayers do if castles[slot] ~= 1 or spawns[slot] ~= 1 then valid = false end end
			for slot in pairs(castles) do if slot > definition.RequiredPlayers then valid = false end end
			local validated=require(script.Parent.RTSMapValidation).check(map,authoredMode,self.Options.Constants)
			if valid and validated then table.insert(result, { Name = map.Name, Mode = authoredMode, Ready = true, FarmPlots = farms, BridgeCount = bridges, Description=map:GetAttribute("RTS_Description") or "", Preview=map.Name }) end
		end
	end
	table.sort(result, function(a, b) return a.Name < b.Name end)
	return result
end

function MatchService:seatTeams()
 if Modes.isSolo(self.Mode)then return #self.Participants==1 end
 local seats=Rules.seat(self.Participants,self.QueueGroup,Rules.teamSize(self.Options.Constants,self.Mode),self:freeForAllSeats(self.Mode))
 if not seats then return false end
 self.Participants=seats;return true
end

-- Seat count for free-for-all seating, nil for team modes.
function MatchService:freeForAllSeats(mode)
 return Modes.isFreeForAll(mode)and Modes.requiredHumans(self.Options.Constants,mode)or nil
end

-- A player leaving a live match: last on their team ends it for the other team; in free-for-all
-- (or with teammates left) they are eliminated and the castle check decides the winner.
function MatchService:concede(player,reason,departedPlayer)
 local team=player:GetAttribute("RTS_TeamId")
 if not Modes.isFreeForAll(self.Mode)and self:teamParticipants(player)==1 then
  self:finish(team==1 and 2 or 1,reason,departedPlayer)
  return true
 end
 if self.Options.Eliminate then self.Options.Eliminate(player)end
 return false
end

function MatchService:teamParticipants(player)
 local count, team = 0, player:GetAttribute("RTS_TeamId")
 for _, member in ipairs(self.Participants) do if member:GetAttribute("RTS_TeamId") == team then count += 1 end end
 return count
end

function MatchService:requiredPlayers()
	return Modes.requiredHumans(self.Options.Constants,self.Mode)or 0
end

function MatchService:snapshot(player)
	local roster, counts = {}, {}
 local teams=self.Options.Constants.Match.Modes[Modes.battlefield(self.Mode)].Teams
 local rematches=0
 local _,queuedTeams=Rules.seat(self.Participants,self.QueueGroup,Rules.teamSize(self.Options.Constants,self.Mode),self:freeForAllSeats(self.Mode))
 if typeof(queuedTeams)~="table"then queuedTeams={}end
 local live=self.Phase=="Playing"or self.Phase=="Results"
	for index, p in ipairs(self.Participants) do
  if self.Ready[p.UserId]then rematches+=1 end
		table.insert(roster, { UserId = p.UserId, Name = p.DisplayName, Ready = self.Ready[p.UserId] == true, Loaded=self.ClientReady and self.ClientReady[p.UserId]==true or false, Perk=p:GetAttribute("RTS_LobbyPerk")or"WarDrums", Slot = live and(p:GetAttribute("RTS_PlayerSlot")or index)or index, Team=live and(p:GetAttribute("RTS_TeamId")or 0)or queuedTeams[p.UserId]or teams[index]or 0 })
	end
	for uid, vote in pairs(self.Votes) do local pl=game.Players:GetPlayerByUserId(uid);counts[vote] = (counts[vote] or 0) + ((pl and pl:GetAttribute("RTS_DoubleVote190")==true) and 2 or 1) end -- pass 190 Double Vote
	return {
		Phase = self.Phase, Mode = self.Mode, DisplayMode=Modes.label(self.Mode), BattlefieldMode=Modes.battlefield(self.Mode), BotCount=Modes.hasBots(self.Mode)and(Modes.teamSize(self.Mode)*2-self:requiredPlayers())or 0,Coop=Modes.isCoop(self.Mode), Difficulty = self.Difficulty, Round = self.Round, Revision = self.Revision,
		Deadline = self.Deadline, Remaining = math.max(0, math.ceil(self.Deadline - workspace:GetServerTimeNow())),
		Participants = roster, Participant = self:isParticipant(player), Guided = self.Guided==true and self:isParticipant(player), Campaign=self.Campaign, RequiredPlayers = self:requiredPlayers(),
		Ready = self.Ready[player.UserId] == true, CanChoosePerk=self.Phase=="Results", Vote = self.Votes[player.UserId], VoteCounts = counts,
		Maps = self.Maps, SelectedMap = self.SelectedMap, Winner = self.Winner,
  BattlePrepared=self.Prepared==true,WorldEpoch=self.Options.RTS:GetAttribute("RTS_RoundEpoch"),
  LoadingStage=self.Phase=="Countdown"and(self.Prepared and(self.Counting and"Countdown"or"Waiting for players")or"Preparing battlefield")or nil,
  Results=self.Phase=="Results"and self.Results or nil,
		Won = self.Winner ~= nil and player:GetAttribute("RTS_TeamId") == self.Winner,
		Message = self.Message, ResultReason=self.ResultReason,RematchReadyCount=rematches,
  RematchAvailable=#self.Participants>=self:requiredPlayers(),
  NextCampaign=self.Phase=="Results"and self.Winner~=nil and player:GetAttribute("RTS_TeamId")==self.Winner and self:nextChapter()or nil,
  RosterIncomplete=self.Phase=="Ready" and #self.Participants<self:requiredPlayers(),
  Retry=self.Phase=="Ready"and self.Failed==true and not self.Busy,
  StartedAt=self.StartedAt,Duration=self.StartedAt>0 and math.max(0,math.floor((self.FinishedAt>0 and self.FinishedAt or workspace:GetServerTimeNow())-self.StartedAt))or 0,
	}
end

function MatchService:publish(message)
	if message then self.Message = message end
	self.Revision += 1
	self.Options.RTS:SetAttribute("RTS_MatchPhase", self.Phase)
	self.Options.RTS:SetAttribute("RTS_MatchRound", self.Round)
	self.Options.RTS:SetAttribute("RTS_MatchMode", self.Mode)
	self.Options.RTS:SetAttribute("RTS_MatchDeadline", self.Deadline)
 self.Options.RTS:SetAttribute("RTS_MatchStartedAt",self.StartedAt)
 local sw=self.Phase=="Playing"and Modes.clock(self.Options.Constants,self.Mode,self.Campaign)
 self.Options.RTS:SetAttribute("RTS_MatchEndsAt",sw and sw.TimeLimitMinutes and self.StartedAt+sw.TimeLimitMinutes*60 or 0)
 if self.Phase~="Playing"then self.Options.RTS:SetAttribute("RTS_SuddenDeath",false)end
	for _, player in ipairs(Players:GetPlayers()) do
		player:SetAttribute("RTS_MatchPhase", self:isParticipant(player) and self.Phase or "Lobby")
  player:SetAttribute("RTS_LobbyReady",self.Ready[player.UserId]==true)
  player:SetAttribute("RTS_GuidedOpening149",self.Guided==true and self:isParticipant(player))
  if self.Guided==true and self:isParticipant(player)then LiveConfig.tutorialVariant(player)end
		self.State:FireClient(player, self:snapshot(player))
	end
end

-- A rejected request is feedback for its sender, not a shared match transition.
function MatchService:notice(player,message)
 local state=self:snapshot(player);state.Message=message
 self.State:FireClient(player,state)
end

-- Queueing (or accepting a rematch) is the only ready step: a full roster goes straight to the map ballot.
function MatchService:rosterComplete()
 return #self.Participants==self:requiredPlayers()
end
function MatchService:openBallot()
 local round=self.Round
 task.defer(function()if self.Phase=="Ready"and self.Round==round then self:startVoting()end end)
end
-- Everyone accepted the rematch.
function MatchService:allReady()
	if not self:rosterComplete() then return false end
	for _, p in ipairs(self.Participants) do if not self.Ready[p.UserId] then return false end end
	return true
end

function MatchService:preview(map)
 local folder=ServerStorage:FindFirstChild("RTSMaps");local template=folder and folder:FindFirstChild(map.Name)
 map.Preview=template and require(script.Parent.RTSMapPreviewService).ensure(template)or map.Name
end
function MatchService:startVoting()
 if self.Busy or self.Phase~="Ready"or not self:rosterComplete()then return end
 self.Busy=true;self.Failed=false
 local chapter=self.Campaign and(require(game.ReplicatedStorage.RTS.RTSCampaign).ById[self.Campaign]or require(game.ReplicatedStorage.RTS.RTSSieges).ById[self.Campaign])
 local catalog=self:mapOptions(self.Mode,self.Campaign~=nil)
 if chapter and #catalog>0 then
  -- the chapter's own battlefield when it is playable, else any map of this mode
  local selected=catalog[self.Random:NextInteger(1,#catalog)]
  -- the chapter's map, else its first available fallback (AltMaps)
  local wanted={chapter.Map,table.unpack(chapter.AltMaps or{})}
  for i=#wanted,1,-1 do for _,entry in catalog do if entry.Name==wanted[i]then selected=entry end end end
  self:preview(selected) -- campaign maps skip the ballot but the loading card still shows the map
  self.Busy=false
  self.Maps,self.Phase,self.Votes={selected},"Voting",{}
  self:beginPreparation(selected.Name)
  return
 end
 if self.Guided then
  local mapsFolder = ServerStorage:FindFirstChild("RTSMaps")
  local opening = require(game.ReplicatedStorage.RTS.RTSOpeningGround160)
  local selected = opening.choose(catalog, mapsFolder)
  if selected then
   self:preview(selected)
   self.Busy = false
   self.Maps, self.Phase, self.Votes = {selected}, "Voting", {}
   self:beginPreparation(selected.Name)
   return
  end
  self.Guided = false
 end
 local ballot=Rules.sampleMaps(catalog,self.Options.Constants.Match.VoteOptions or 4,self.Random)
 if #ballot==0 then self.Busy=false;self:publish("No playable map is available for this mode.");return end
 for _,map in ipairs(ballot)do self:preview(map)end
 self.Busy=false
 if self.Phase~="Ready"or not self:rosterComplete()then self.Maps={};self:publish("A player left before the vote.");return end
 -- send the previews now rather than when each client asks for them
 local Delivery=require(script.Parent.RTSAssetDelivery213)
 for _,p in self.Participants do for _,map in ballot do pcall(Delivery.give,p,"MapPreviews",map.Preview)end end
 self.Maps,self.Phase,self.Votes=ballot,"Voting",{}
 self.Deadline=workspace:GetServerTimeNow()+(self.Options.Constants.Match.VoteSeconds or 20)
 self:publish(string.format("%d map%s available. Pick one; the battle loads as soon as everyone has chosen.",#ballot,#ballot==1 and ""or"s"))
end

function MatchService:request(player, action, value)
	if player.Parent ~= Players or typeof(action) ~= "string" or #action > 24 then return end
	if not({Join=true,Ready=true,Vote=true,Leave=true,Surrender=true,Rematch=true,ReturnLobby=true,SkipOpeningHelp=true,ResultsSeen=true,NextChapter=true,FindAnother=true,StartNow=true})[action]then return end
 local times = self.RateTimes[player.UserId] or {}; self.RateTimes[player.UserId] = times
	local now = os.clock()
	if now - (times[action] or -math.huge) < 0.2 then return end
	times[action] = now
 -- Solo only: the player is the whole roster, so once the battlefield is built they may start without waiting.
 if action=="StartNow" then
  if self.Phase=="Countdown"and self.Prepared and not self.Busy and Modes.isSolo(self.Mode)and self:isParticipant(player)and not self.ClientReady[player.UserId]then
   self.ClientReady[player.UserId]=true;self:publish()
  end
  return
 end
 if action=="ResultsSeen" then
  if self.Phase=="Results" and self:isParticipant(player) and value==self.Round then
   FirstMatch.resultsSeen(player,self.Round)
  end
  return
 end
 if action == "SkipOpeningHelp" then
  if value == "Pictures" and self.Phase == "Lobby" or value == "Battle" and self:canPlay(player) then
   FirstMatch.open(player, value == "Battle")
   FirstMatch.mark(player,"HelpSkipped",value)
  end
  return
 end
	if action == "Join" then
  if self.Options.ManagedLobby then self:notice(player,"Join a shared queue from the courtyard.");return end
		if self.Phase ~= "Lobby" and self.Phase ~= "Ready" then self:notice(player,"A match is already in progress."); return end
		local mode = typeof(value) == "table" and value.Mode or value
		local difficulty = typeof(value) == "table" and value.Difficulty or "Normal"
		if not Modes.battlefield(mode)then return end
		if difficulty ~= "Easy" and difficulty ~= "Normal" and difficulty ~= "Hard" then return end
		if self:isParticipant(player) then return end
		if #self.Participants > 0 and mode ~= self.Mode then self:notice(player,"The current queue is " .. self.Mode .. "."); return end
		local group, party = require(script.Parent.RTSPartyRegistry):group(player)
		local teamSize=Rules.teamSize(self.Options.Constants,mode)
  if #group>(Modes.isSolo(mode)and 1 or teamSize)then self:notice(player,"Your party is too large for this mode. Choose a larger team mode.");return end
		if party and party.LeaderUserId ~= player.UserId then self:notice(player,"Your party leader chooses the match."); return end
		local required = Modes.requiredHumans(self.Options.Constants,mode)
		if #self.Participants + #group > required then self:notice(player,"There is not enough room for your party."); return end
		for _, member in ipairs(group) do
			if self:isParticipant(member) or member.Parent ~= Players then return end
			local status = member:GetAttribute("RTS_ProfileStatus")
			if status == nil or status == "Loading" or status == "Locked" then self:notice(player,"A player profile is still loading. Please try again."); return end
		end
  local candidates=table.clone(self.Participants);local groups=table.clone(self.QueueGroup)
  for _,member in ipairs(group)do table.insert(candidates,member);groups[member.UserId]=party and party.Id or tostring(member.UserId)end
  local seats,seating=Rules.seat(candidates,groups,teamSize,self:freeForAllSeats(mode))
  if not seats then self:notice(player,seating);return end
		local maps = self:mapOptions(mode)
		if #maps == 0 then self:notice(player,"This mode needs a finished map."); return end
		if #self.Participants == 0 then self.Mode, self.Difficulty, self.Maps, self.Winner = mode, difficulty, {}, nil end
		for _, member in ipairs(group) do
			table.insert(self.Participants, member)
			self.QueueGroup[member.UserId] = party and party.Id or tostring(member.UserId)
			member:SetAttribute("RTS_SelectedMode", self.Mode)
		end
		self.Phase, self.Deadline = "Ready", 0
		if #self.Participants == required then self:seatTeams();self:publish("Match found. Choose the battlefield.");self:openBallot()
		else self:publish(string.format("%d / %d commanders joined.",#self.Participants,required))end
	elseif action == "Ready" then
		-- Retry: with a full roster the match only rests in Ready after loading or starting failed.
		if self.Phase == "Ready" and self:isParticipant(player) then self:startVoting() end
	elseif action == "Vote" then
		if self.Phase ~= "Voting" or not self:isParticipant(player) or typeof(value) ~= "string" or #value > 80 then return end
		for _, map in ipairs(self.Maps) do if map.Name == value then self.Votes[player.UserId] = value; self:publish(); self:closeBallot(false); return end end
	elseif action == "Leave" then
		if self.Phase == "Playing" and self:isParticipant(player) then
			if self:concede(player, player.DisplayName .. " surrendered.") then self:remove(player, false); return end
			self:remove(player, false, true)
			return
		end
		self:remove(player, false)
	elseif action == "Surrender" then
		if self:canPlay(player) then
			if not self:concede(player, player.DisplayName .. " surrendered.") then self:remove(player, false, true) end
		end
	elseif action == "Rematch" then
		if self.Phase ~= "Results" or not self:isParticipant(player) then return end
  if #self.Participants<self:requiredPlayers() then
   self:notice(player,"A player left. Return to the courtyard to find another match.")
   return
  end
  if self.Ready[player.UserId] then return end
  -- story: a quick retry of the same chapter, straight to its battlefield
  if self.Campaign and #self.Participants==1 then FirstMatch.acceptRematch(player,self.Round);self:restartChapter(self.Campaign);return end
  FirstMatch.acceptRematch(player,self.Round)
  self.Ready[player.UserId]=true
  if self:allReady() then
   -- Accepting is the ready step: straight to a new ballot (a siege straight back to its own map).
   -- The covenant for the next battle is chosen on the results screen.
   self.Guided = self.Guided==true and player:GetAttribute("RTS_TeamId")~=self.Winner -- a lost tutorial is retried with its help
			self.Options.Reset()
			self.Winner, self.SelectedMap, self.Deadline = nil, nil, 0
			self.Phase = "Ready";self.Ready={}
   self.Prepared,self.Counting,self.ClientReady=false,false,{}
   self.StartedAt,self.FinishedAt=0,0
   local siege=self.Campaign and require(game.ReplicatedStorage.RTS.RTSSieges).ById[self.Campaign]
   self:publish(siege and"Retrying "..siege.Title.."…"or"Rematch accepted. Choose the battlefield.")
   self:openBallot()
		else self:publish("Waiting for the other players to accept the rematch.") end
	elseif action == "ReturnLobby" then
		if self.Phase == "Results" then self:remove(player, false) end
	elseif action=="NextChapter"then
	 local id=self.Phase=="Results"and self:isParticipant(player)and self.Winner~=nil and player:GetAttribute("RTS_TeamId")==self.Winner and self:nextChapter()
	 if not id then return end
	 if self.Options.ChapterUnlocked and not self.Options.ChapterUnlocked(player,id)then self:notice(player,"Win this chapter first.");return end
	 self:restartChapter(id)
	elseif action=="FindAnother"then
	 -- the other player left or declined: back to a lobby and into the same queue
	 if(self.Phase=="Results"or self.Phase=="Ready")and self:isParticipant(player)and not Modes.hasBots(self.Mode)and #self.Participants<self:requiredPlayers()then
	  if self.Options.Requeue then self.Options.Requeue(player,self.Mode)end
	  self:remove(player,false)
	 end
	end
end

-- Story: retry or move on inside the same server. The chapter sets mode and difficulty and skips the ballot.
function MatchService:nextChapter()
 if self.Guided then return Campaign.Chapters[1].Id end -- the tutorial is the prologue
 local c=self.Campaign and Campaign.ById[self.Campaign]
 local n=c and Campaign.Chapters[c.Number+1]
 return n and n.Id or nil
end
function MatchService:restartChapter(id)
 local chapter=Campaign.ById[id];local player=self.Participants[1]
 if not chapter or not player or #self.Participants~=1 or self.Busy then return false end
 self.Options.Reset()
 self.Campaign,self.Mode,self.Difficulty,self.Guided=chapter.Id,chapter.Mode,chapter.Difficulty,false
 self.Winner,self.SelectedMap,self.Deadline,self.Votes,self.Maps=nil,nil,0,{},{}
 self.Prepared,self.Counting,self.ClientReady=false,false,{}
 self.StartedAt,self.FinishedAt=0,0
 self.Phase="Ready";self.Ready={}
 player:SetAttribute("RTS_SelectedMode",self.Mode)
 self:publish(string.format("%s · %s\n%s\nGoal: %s",Campaign.label(chapter),chapter.Title,chapter.Story,chapter.Goal))
 self:openBallot()
 return true
end

function MatchService:remove(player, disconnected, conceded)
 if not self:isParticipant(player)then self.RateTimes[player.UserId]=nil;return end
 local interrupted=self.Phase=="Voting"or self.Phase=="Countdown"
 if interrupted then
  self.PreparationSerial+=1;self.Prepared,self.Counting,self.ClientReady=false,false,{}
  self.Options.RTS:SetAttribute("RTS_BattlePrepared",false)
 end
	if self.Phase == "Playing" and self:isParticipant(player) and not conceded then
		self:concede(player, player.DisplayName .. (disconnected and " disconnected." or " surrendered."), disconnected and player or nil)
	end
	local index = table.find(self.Participants, player)
	if index and not self.EverPlayed and(self.Phase=="Ready"or self.Phase=="Voting"or self.Phase=="Countdown")then Funnel.event(player,"LeftBeforeControl",self.Mode,self.Phase)end
	if index then table.remove(self.Participants, index) end
	self.Ready[player.UserId], self.Votes[player.UserId], self.RateTimes[player.UserId], self.QueueGroup[player.UserId] = nil, nil, nil, nil
	if not disconnected and player.Parent == Players then
  self.Options.EnterLobby(player)
  if index and self.Options.Left then self.Options.Left(player)end
 end
	if #self.Participants == 0 then
  if not self.Busy then self.Options.Reset()end
  self.Guided=false;self.Campaign=nil
		self.Phase, self.Deadline, self.Winner, self.SelectedMap, self.Votes = "Lobby", 0, nil, nil, {}
  self.StartedAt,self.FinishedAt,self.ResultReason=0,0,""
	elseif index and (self.Phase == "Voting" or self.Phase == "Countdown") then
		if not self.Busy then self.Options.Reset()end
  self.Phase, self.Deadline, self.Votes,self.Ready = "Ready", 0, {},{}
	end
	self:publish(index and "Player left the match." or nil)
end

function MatchService:finish(winner, reason, departedPlayer)
	if self.Phase ~= "Playing" then return false end
	self.Phase, self.Winner, self.Deadline = "Results", winner, 0
 self.FinishedAt=workspace:GetServerTimeNow();self.ResultReason=reason or"Enemy castle destroyed."
	self.Ready = {}
 for _, player in self.Participants do
  if player~=departedPlayer then FirstMatch.finishRound(player,self.Round) end
 end
	self.Options.Finish(winner, self.Participants)
 self.Results=self.Options.Results and self.Options.Results(self.Participants)or{}
	self:publish(reason or "Enemy castle destroyed.")
	return true
end

-- The ballot closes once every commander has voted (one click in solo), or at the deadline with the votes so far.
function MatchService:closeBallot(timeUp)
 if self.Phase~="Voting"or self.Busy then return end
 local counts,voters,best,ties={},0,-1,{}
 for uid,map in self.Votes do local pl=Players:GetPlayerByUserId(uid);voters+=1;counts[map]=(counts[map]or 0)+((pl and pl:GetAttribute("RTS_DoubleVote190")==true)and 2 or 1)end -- pass 190 Double Vote
 if not timeUp and voters<#self.Participants then return end
 for _,map in self.Maps do local votes=counts[map.Name]or 0;if votes>best then best=votes;ties={map.Name}elseif votes==best then ties[#ties+1]=map.Name end end
 if #ties>0 then self:beginPreparation(ties[self.Random:NextInteger(1,#ties)])end
end
function MatchService:beginPreparation(selected)
 if self.Busy or self.Phase~="Voting"or not self:rosterComplete()then return end
 self.PreparationSerial+=1;local serial=self.PreparationSerial
 local roster=table.clone(self.Participants)
 self.SelectedMap,self.Phase,self.Prepared,self.Counting=selected,"Countdown",false,false
 self.ClientReady={};self.Deadline=0;self.Busy=true;self.Round+=1
 self.LoadStartedAt=workspace:GetServerTimeNow()
 self.Options.RTS:SetAttribute("RTS_BattlePrepared",false)
 self:publish("Loading "..tostring(selected)..".")
 task.spawn(function()
  local ok,err=pcall(self.Options.Prepare,roster,self.Mode,selected,self.Round,self.Difficulty)
  -- No new preparation may begin while this yielding worker still owns the battlefield.
  if serial~=self.PreparationSerial then
   self.Options.Reset();self.Busy=false;self.Ready={}
   self.Prepared,self.Counting,self.ClientReady=false,false,{}
   self:publish("The roster changed.");return
  end
  self.Busy=false
  if self.Phase~="Countdown"or not self:rosterComplete()then
   self.Options.Reset();self.Phase,self.Deadline,self.Ready="Ready",0,{};self:publish("The roster changed.");return
  end
  if not ok then
   for _, player in roster do FirstMatch.mark(player,"LoadingFailed","Preparation") end
   warn("[RTS MATCH] Preparation failed:",err);self.Options.Reset();self.Phase,self.Deadline,self.Ready="Ready",0,{};self.Failed=true;self:publish("The battlefield could not load. Press Retry to choose again.");return
  end
  self.Prepared=true;self.Options.RTS:SetAttribute("RTS_BattlePrepared",true)
  self.ClientDeadline=workspace:GetServerTimeNow()+self.Options.Constants.Loading.ClientTimeout
  self:publish("Waiting for every player's battlefield to finish loading.")
 end)
end
function MatchService:tick()
 local now=workspace:GetServerTimeNow()
 -- Every match with a clock ends: sudden death, then the strongest side wins at the time limit.
 local sw=self.Phase=="Playing"and self.StartedAt>0 and Modes.clock(self.Options.Constants,self.Mode,self.Campaign)
 if sw then
  local t=now-self.StartedAt;local rts=self.Options.RTS
  if sw.SuddenDeathMinutes and t>=sw.SuddenDeathMinutes*60 and rts:GetAttribute("RTS_SuddenDeath")~=true then
   rts:SetAttribute("RTS_SuddenDeath",true)
   self:publish(string.format("Sudden death: castles take %dx damage. At %d:00 the strongest castle wins.",sw.SuddenDeathCastleDamage or 2,sw.TimeLimitMinutes or 15))
  end
  if sw.TimeLimitMinutes and t>=sw.TimeLimitMinutes*60 and self.Options.CastleLeader then
   local team=self.Options.CastleLeader()
   if team then self:finish(team,"Time! The strongest castle wins.")end -- a dead-even tie plays on under sudden death
  end
  return
 end
 if self.Phase=="Voting"and now>=self.Deadline then
  self:closeBallot(true)
 elseif self.Phase=="Countdown"and self.Prepared and not self.Busy then
  local ready=true;for _,p in self.Participants do if not self.ClientReady[p.UserId]then ready=false end end
  if not self.Counting then
   if ready then
    self.Counting=true;self.Deadline=now+(Modes.isSolo(self.Mode)and 0 or self.Options.Constants.Loading.CountdownSeconds)
    self:publish("Everyone is ready. Battle begins shortly.")
   elseif now>self.ClientDeadline then
    for _, player in self.Participants do
     if not self.ClientReady[player.UserId] then FirstMatch.mark(player,"LoadingFailed","ClientTimeout") end
    end
    self.Options.Reset();self.Phase,self.Deadline,self.Ready,self.Prepared="Ready",0,{},false
    self.Counting=false;self.ClientReady={};self.Options.RTS:SetAttribute("RTS_BattlePrepared",false)
    self.Failed=true;self:publish("A player could not finish loading. Press Retry to choose again.")
   end
  elseif now>=self.Deadline then
   if not self:rosterComplete()then self.Options.Reset();self.Phase,self.Deadline="Ready",0;self:publish("The roster changed.");return end
   self.Phase,self.Deadline="Playing",0;self.StartedAt,self.FinishedAt,self.ResultReason=now,0,""
   local ok,err=pcall(self.Options.Start,self.Participants,self.Mode)
   if ok then
    self.Options.RTS:SetAttribute("RTS36_BattleLoadSeconds",now-self.LoadStartedAt)
    for _, player in self.Participants do
     FirstMatch.battlefield(player,self.Guided,self.Mode,now-self.LoadStartedAt,self.Round)
     local queued=not self.EverPlayed and self.QueuedAt and self.QueuedAt[tostring(player.UserId)]
     if queued then Funnel.event(player,"ToControlSeconds",self.Mode,nil,math.max(0,os.time()-queued))end
    end
    self.EverPlayed=true
    self:publish("Match started. Train a Builder at your castle, then build a Farm.")
   else
    for _, player in self.Participants do FirstMatch.mark(player,"LoadingFailed","Start") end
    warn("[RTS MATCH] Start failed:",err);self.Options.Reset();self.Phase,self.Deadline,self.Ready="Ready",0,{};self.Failed=true;self:publish("The match could not start. Press Retry to choose again.")
   end
  end
 end
end

return MatchService

