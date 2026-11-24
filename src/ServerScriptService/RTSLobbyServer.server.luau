-- ServerScriptService > RTSLobbyServer
-- RTS Kingdoms v9.0 - Current-server Lobby / Party / Filtered Chat Server
--
-- Responsibilities:
-- - current-server parties (up to 3 players)
-- - party leader transfer / cleanup
-- - server-filtered lobby chat
-- - lobby/profile/session state used by UIManager v9
-- - selected mode/map presence information
--
-- Map catalog remains owned by RTSMapVoteServer.
-- Gameplay remains owned by RTSServer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local HttpService = game:GetService("HttpService")

local RTS = ReplicatedStorage:FindFirstChild("RTS")
if not RTS then
	RTS = Instance.new("Folder")
	RTS.Name = "RTS"
	RTS.Parent = ReplicatedStorage
end

local Events = RTS:FindFirstChild("Events")
if not Events then
	Events = Instance.new("Folder")
	Events.Name = "Events"
	Events.Parent = RTS
end

local function remoteEvent(name)
	local remote = Events:FindFirstChild(name)

	if remote and not remote:IsA("RemoteEvent") then
		remote:Destroy()
		remote = nil
	end

	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = Events
	end

	return remote
end

local function remoteFunction(name)
	local remote = Events:FindFirstChild(name)

	if remote and not remote:IsA("RemoteFunction") then
		remote:Destroy()
		remote = nil
	end

	if not remote then
		remote = Instance.new("RemoteFunction")
		remote.Name = name
		remote.Parent = Events
	end

	return remote
end

local LobbyGetState = remoteFunction("LobbyGetState")
local LobbyPartyAction = remoteFunction("LobbyPartyAction")
local LobbyStateChanged = remoteEvent("LobbyStateChanged")
local LobbyChat = remoteEvent("LobbyChat")

local MAX_PARTY_SIZE = require(ReplicatedStorage.RTS.Constants).Launch.MaxParty
local MAX_VISIBLE_PARTIES = 3
local CHAT_MAX_LENGTH = 120
local CHAT_RATE_SECONDS = 0.75
local PARTY_ACTION_RATE_SECONDS = 0.25

local SERVER_VERSION = "10.0"

local Registry = require(script.Parent.RTSPartyRegistry)
local parties = Registry.Parties
local playerParty = Registry.PlayerParty
local chatRate = {}
local partyActionRate = {}
local attributeConnections = {}
local invitations,inviteRate = {},{}
local function available(player)
 return player and player.Parent==Players and(player:GetAttribute("RTS_MatchPhase")or"Lobby")=="Lobby"and player:GetAttribute("RTS_Queued")~=true
end
local function partyAvailable(party)
 if not party or #party.MemberUserIds>=MAX_PARTY_SIZE then return false end
 for _,id in party.MemberUserIds do if not available(Players:GetPlayerByUserId(id))then return false end end
 return true
end
local function pruneInvites()
 local changed=false
 for recipientId,list in invitations do
  local recipient=Players:GetPlayerByUserId(recipientId)
  for id,invite in list do
   local party=parties[invite.PartyId]
   if invite.Expires<=workspace:GetServerTimeNow()or not available(recipient)or playerParty[recipientId]or not partyAvailable(party)or party.LeaderUserId~=invite.From then list[id]=nil;changed=true end
  end
  if next(list)==nil then invitations[recipientId]=nil end
 end
 return changed
end
local function inviteSnapshot(player)
 local incoming,outgoing={},{}
 for recipientId,list in invitations do for _,invite in list do
  if invite.Expires>workspace:GetServerTimeNow()then
   if recipientId==player.UserId then
    local leader=Players:GetPlayerByUserId(invite.From)
    if leader then incoming[#incoming+1]={Id=invite.Id,From=invite.From,Name=leader.DisplayName,Expires=invite.Expires}end
   elseif invite.From==player.UserId then outgoing[#outgoing+1]={Id=invite.Id,To=recipientId,Expires=invite.Expires}end
  end
 end end
 table.sort(incoming,function(a,b)return a.Expires<b.Expires end)
 return incoming,outgoing
end

local function cleanText(value, maxLength)
	return tostring(value or "")
		:gsub("[%c\r\n]", " ")
		:sub(1, maxLength or 120)
end

local function ensureProfileAttributes(player)
	local defaults = {
		RTS_Wins = 0,
		RTS_Losses = 0,
		RTS_Matches = 0,
		RTS_BannerTheme = "Royal Blue",
		RTS_LobbyReady = false,
	}

	for name, defaultValue in pairs(defaults) do
		if player:GetAttribute(name) == nil then
			player:SetAttribute(name, defaultValue)
		end
	end
end

local function playerPresence(player)
	return {
		UserId = player.UserId,
		Name = player.Name,
		DisplayName = player.DisplayName,

		UIState = tostring(player:GetAttribute("RTS_UIState") or "MainMenu"),
		SelectedMode = player:GetAttribute("RTS_SelectedMode"),
		SelectedMap = player:GetAttribute("RTS_SelectedMap"),
		Ready = player:GetAttribute("RTS_LobbyReady") == true,

		BannerTheme = tostring(player:GetAttribute("RTS_BannerTheme") or "Royal Blue"),

		Wins = tonumber(player:GetAttribute("RTS_Wins")) or 0,
		Losses = tonumber(player:GetAttribute("RTS_Losses")) or 0,
		Matches = tonumber(player:GetAttribute("RTS_Matches")) or 0,
	}
end

local function findPlayer(userId)
	userId = tonumber(userId)
	if not userId then return nil end
	return Players:GetPlayerByUserId(userId)
end

local function findMemberIndex(party, userId)
	for index, memberUserId in ipairs(party.MemberUserIds) do
		if memberUserId == userId then
			return index
		end
	end

	return nil
end

local function currentMemberData(party)
	local result = {}

	for _, userId in ipairs(party.MemberUserIds) do
		local player = findPlayer(userId)

		if player then
			table.insert(result, playerPresence(player))
		end
	end

	return result
end

local function partyLeaderDisplayName(party)
	local leader = findPlayer(party.LeaderUserId)
	return leader and leader.DisplayName or "Unknown"
end

local function removeFromParty(player)
	local partyId = playerParty[player.UserId]
	if not partyId then
		player:SetAttribute("RTS_LobbyReady", false)
		return
	end

	local party = parties[partyId]
	playerParty[player.UserId] = nil
	player:SetAttribute("RTS_LobbyReady", false)

	if not party then
		return
	end

	local memberIndex = findMemberIndex(party, player.UserId)
	if memberIndex then
		table.remove(party.MemberUserIds, memberIndex)
	end

	if #party.MemberUserIds == 0 then
		parties[partyId] = nil
		return
	end

	if party.LeaderUserId == player.UserId then
		party.LeaderUserId = party.MemberUserIds[1]

		local newLeader = findPlayer(party.LeaderUserId)
		if newLeader then
			LobbyChat:FireClient(
				newLeader,
				"System",
				"You are now the party leader.",
				true
			)
		end
	end

	party.UpdatedAt = os.clock()
end

local function orderedParties()
	local result = {}

	for _, party in pairs(parties) do
		table.insert(result, party)
	end

	table.sort(result, function(a, b)
		if a.CreatedAt == b.CreatedAt then
			return a.Id < b.Id
		end

		return a.CreatedAt < b.CreatedAt
	end)

	return result
end

local function partyInfo(party)
	local members = currentMemberData(party)
	local readyCount = 0

	for _, member in ipairs(members) do
		if member.Ready then
			readyCount += 1
		end
	end

	local leader = findPlayer(party.LeaderUserId)

	return {
		Id = party.Id,
		LeaderUserId = party.LeaderUserId,
		LeaderDisplayName = partyLeaderDisplayName(party),
		Members = members,

		MemberCount = #members,
		MaxMembers = MAX_PARTY_SIZE,
		ReadyCount = readyCount,

		SelectedMode = leader and leader:GetAttribute("RTS_SelectedMode") or nil,
		SelectedMap = leader and leader:GetAttribute("RTS_SelectedMap") or nil,

		CreatedAt = party.CreatedAt,
	}
end

local function stateFor(player)
	ensureProfileAttributes(player)
 pruneInvites()
 local incoming,outgoing=inviteSnapshot(player)

	local visible = {}

	for _, party in ipairs(orderedParties()) do
		if #visible >= MAX_VISIBLE_PARTIES then
			break
		end

		table.insert(visible, partyInfo(party))
	end

	local myPartyId = playerParty[player.UserId]
	local myParty = myPartyId and parties[myPartyId]

	local serverPlayers = {}
	for _, currentPlayer in ipairs(Players:GetPlayers()) do
		table.insert(serverPlayers, playerPresence(currentPlayer))
	end

	table.sort(serverPlayers, function(a, b)
		return string.lower(a.DisplayName) < string.lower(b.DisplayName)
	end)

	return {
		Version = SERVER_VERSION,
  Invites = incoming, SentInvites = outgoing,

		Parties = visible,
		MyPartyId = myPartyId,
		MyPartyLeader =
			myParty ~= nil
			and myParty.LeaderUserId == player.UserId
			or false,

		MyParty = myParty and partyInfo(myParty) or nil,

		PlayerCount = #Players:GetPlayers(),
		MaxPartySize = MAX_PARTY_SIZE,

		Players = serverPlayers,
		Me = playerPresence(player),
	}
end

local function broadcastState()
	for _, player in ipairs(Players:GetPlayers()) do
		LobbyStateChanged:FireClient(player, stateFor(player))
	end
end

local presenceBroadcastPending=false
local function schedulePresenceBroadcast()
 if presenceBroadcastPending then return end
 presenceBroadcastPending=true
 task.defer(function()
  presenceBroadcastPending=false
  broadcastState()
 end)
end

local function partyActionAllowed(player)
	local now = os.clock()
	local last = partyActionRate[player.UserId] or 0

	if now - last < PARTY_ACTION_RATE_SECONDS then
		return false
	end

	partyActionRate[player.UserId] = now
	return true
end

local function createParty(player)
	if playerParty[player.UserId] then
		return {
			Message = "You are already in a party",
			State = stateFor(player),
		}
	end

	local id = "party_" .. HttpService:GenerateGUID(false)

	parties[id] = {
		Id = id,
		LeaderUserId = player.UserId,
		MemberUserIds = {player.UserId},
		CreatedAt = os.clock(),
		UpdatedAt = os.clock(),
	}

	playerParty[player.UserId] = id
	player:SetAttribute("RTS_LobbyReady", false)

	broadcastState()

	return {
		Message = "Party created",
		State = stateFor(player),
	}
end

local function joinParty(player, partyId)
	local party = parties[partyId]

	if not party then
		return {
			Message = "That party no longer exists",
			State = stateFor(player),
		}
	end

	if playerParty[player.UserId] == partyId then
		return {
			Message = "You are already in that party",
			State = stateFor(player),
		}
	end

	if #party.MemberUserIds >= MAX_PARTY_SIZE then
		return {
			Message = "That party is full",
			State = stateFor(player),
		}
	end

	if playerParty[player.UserId] then
		removeFromParty(player)
	end

	table.insert(party.MemberUserIds, player.UserId)
	party.UpdatedAt = os.clock()

	playerParty[player.UserId] = partyId
	player:SetAttribute("RTS_LobbyReady", false)

	broadcastState()

	return {
		Message = "Joined party",
		State = stateFor(player),
	}
end

local function leaveParty(player)
	if not playerParty[player.UserId] then
		return {
			Message = "You are not in a party",
			State = stateFor(player),
		}
	end

	removeFromParty(player)
	broadcastState()

	return {
		Message = "Left party",
		State = stateFor(player),
	}
end

local function setReady(player, requestedValue)
	if not playerParty[player.UserId] then
		return {
			Message = "Join or create a party first",
			State = stateFor(player),
		}
	end

	local ready = requestedValue == true
	player:SetAttribute("RTS_LobbyReady", ready)
	broadcastState()

	return {
		Message = ready and "Ready" or "Not ready",
		State = stateFor(player),
	}
end

local function setPartyMode(player, mode)
	local partyId = playerParty[player.UserId]
	local party = partyId and parties[partyId]

	if not party then
		return {
			Message = "You are not in a party",
			State = stateFor(player),
		}
	end

	if party.LeaderUserId ~= player.UserId then
		return {
			Message = "Only the party leader can choose the party mode",
			State = stateFor(player),
		}
	end

	mode = cleanText(mode, 24)

	local allowed = {
		["1v1"] = true,
		["2v2"] = true,
		["3v3"] = true,
		["Singleplayer"] = true,
	}

	if not allowed[mode] then
		return {
			Message = "Invalid mode",
			State = stateFor(player),
		}
	end

	player:SetAttribute("RTS_SelectedMode", mode)
	party.UpdatedAt = os.clock()

	broadcastState()

	return {
		Message = "Party mode set to " .. mode,
		State = stateFor(player),
	}
end


local function inviteAction(player,action,value)
 pruneInvites()
 local function result(message)return {Message=message,State=stateFor(player)}end
 if action=="Invite"then
  if typeof(value)~="number"or value~=value or value%1~=0 then return result("Choose a commander in this server.")end
  local target=findPlayer(value)
  if target==player or not available(target)or playerParty[value]then return result("That commander is not available for an invitation.")end
  local partyId=playerParty[player.UserId]
  if not partyId then createParty(player);partyId=playerParty[player.UserId]end
  local party=partyId and parties[partyId]
  if not party or party.LeaderUserId~=player.UserId then return result("Only your party leader can invite.")end
  if not partyAvailable(party)then return result("Your party is full or already queued.")end
  local now=os.clock();local rates=inviteRate[player.UserId]or{};inviteRate[player.UserId]=rates
  if now-(rates[value]or -math.huge)<8 then return result("Wait before inviting that commander again.")end
  local outgoing=0;for _,list in invitations do for _,v in list do if v.From==player.UserId then outgoing+=1 end end end
  if outgoing>=MAX_PARTY_SIZE-#party.MemberUserIds then return result("Wait for your pending invitations or revoke one.")end
  local list=invitations[value]or{};local count=0
  for _,v in list do count+=1;if v.PartyId==party.Id then return result("An invitation is already waiting.")end end
  if count>=4 then return result("That commander already has several invitations.")end
  rates[value]=now
  local id=HttpService:GenerateGUID(false)
  list[id]={Id=id,PartyId=party.Id,From=player.UserId,Expires=workspace:GetServerTimeNow()+60}
  invitations[value]=list;broadcastState()
  return result("Invitation sent to "..target.DisplayName..".")
 elseif action=="AcceptInvite"or action=="DeclineInvite"then
  if typeof(value)~="string"or #value>64 then return result("That invitation is unavailable.")end
  local list=invitations[player.UserId];local invite=list and list[value]
  if not invite then return result("That invitation expired or was withdrawn.")end
  if action=="DeclineInvite"then list[value]=nil;broadcastState();return result("Invitation declined.")end
  local party=parties[invite.PartyId]
  if playerParty[player.UserId]or not available(player)or not partyAvailable(party)or party.LeaderUserId~=invite.From then return result("That invitation is no longer available.")end
  invitations[player.UserId]=nil
  return joinParty(player,party.Id)
 elseif action=="RevokeInvite"then
  if typeof(value)~="string"or #value>64 then return result("Unknown invitation.")end
  for _,list in invitations do local invite=list[value];if invite and invite.From==player.UserId then list[value]=nil;broadcastState();return result("Invitation withdrawn.")end end
  return result("That invitation already ended.")
 end
 return result("Unknown invitation action.")
end
task.spawn(function()while task.wait(5)do if pruneInvites()then broadcastState()end end end)

LobbyGetState.OnServerInvoke = function(player)
	return stateFor(player)
end

LobbyPartyAction.OnServerInvoke = function(player, action, value)
	if not partyActionAllowed(player) then
		return {
			Message = "Please wait a moment",
			State = stateFor(player),
		}
	end

	if typeof(action) ~= "string" or #action > 24 then return { Message = "Invalid request", State = stateFor(player) } end
	if player:GetAttribute("RTS_Queued")==true then return {Message="Cancel the shared queue before changing your party.",State=stateFor(player)}end
 local phase = player:GetAttribute("RTS_MatchPhase")
	if phase and phase ~= "Lobby" then return { Message = "Leave the match queue before changing your party.", State = stateFor(player) } end
	if action == "Join" then
		local party = parties[typeof(value) == "string" and value or ""]
		if party then
			for _, id in ipairs(party.MemberUserIds) do
				local member = findPlayer(id)
				if member and(member:GetAttribute("RTS_MatchPhase") ~= "Lobby"or member:GetAttribute("RTS_Queued")==true)then return { Message = "That party is queued or playing.", State = stateFor(player) } end
			end
		end
	end
	if action=="Invite"or action=="AcceptInvite"or action=="DeclineInvite"or action=="RevokeInvite"then
  return inviteAction(player,action,value)
 elseif action == "Create" then
  return createParty(player)

	elseif action == "Join" then
		return joinParty(player, tostring(value or ""))

	elseif action == "Leave" then
		return leaveParty(player)

	elseif action == "Ready" then
		return setReady(player, value)

	elseif action == "SetMode" then
		return setPartyMode(player, value)
	end

	return {
		Message = "Unknown party action",
		State = stateFor(player),
	}
end

local function filterForBroadcast(player, rawText)
	rawText = cleanText(rawText, CHAT_MAX_LENGTH)

	if rawText == "" then
		return nil
	end

	local ok, result = pcall(function()
		local filtered = TextService:FilterStringAsync(
			rawText,
			player.UserId,
			Enum.TextFilterContext.PublicChat
		)

		return filtered:GetNonChatStringForBroadcastAsync()
	end)

	if ok and result and result ~= "" then
		return result
	end

	warn("[RTS LOBBY] Text filtering failed:", result)
	return nil
end

LobbyChat.OnServerEvent:Connect(function(player, message)
	local now = os.clock()
	local last = chatRate[player.UserId] or 0

	if now - last < CHAT_RATE_SECONDS then
		return
	end

	chatRate[player.UserId] = now

	local filtered = filterForBroadcast(player, message)

	if filtered then
		LobbyChat:FireAllClients(
			player.DisplayName,
			filtered,
			false
		)
	else
		LobbyChat:FireClient(
			player,
			"System",
			"Your message could not be sent because Roblox text filtering was unavailable.",
			true
		)
	end
end)

local function connectPresenceSignals(player)
	if attributeConnections[player] then
		for _, connection in ipairs(attributeConnections[player]) do
			connection:Disconnect()
		end
	end

	local connections = {}

	local watchedAttributes = {
		"RTS_UIState",
  "RTS_Queued", "RTS_MatchPhase",
		"RTS_SelectedMode",
		"RTS_SelectedMap",
		"RTS_LobbyReady",
		"RTS_BannerTheme",
		"RTS_Wins",
		"RTS_Losses",
		"RTS_Matches",
	}

	for _, attributeName in ipairs(watchedAttributes) do
		table.insert(
			connections,
			player:GetAttributeChangedSignal(attributeName):Connect(function()
				schedulePresenceBroadcast()
			end)
		)
	end

	attributeConnections[player] = connections
end

local function disconnectPresenceSignals(player)
	local connections = attributeConnections[player]

	if connections then
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
	end

	attributeConnections[player] = nil
end

-- A party that left a battle together (RTSMatchmakingService.travelGroup) arrives with its roster in
-- TeleportData.Party. The first member to arrive recreates it; listed members join on arrival.
local function rejoinReturningParty(player)
	local ok, join = pcall(function() return player:GetJoinData() end)
	local info = ok and join and join.SourcePlaceId == game.PlaceId and typeof(join.TeleportData) == "table" and join.TeleportData.Party
	if typeof(info) ~= "table" or typeof(info.Id) ~= "string" or #info.Id > 80 or info.Id:sub(1, 6) ~= "party_"
		or typeof(info.Members) ~= "table" or #info.Members > MAX_PARTY_SIZE or not table.find(info.Members, player.UserId)
		or playerParty[player.UserId] then return false end
	local party = parties[info.Id]
	if not party then
		party = {Id = info.Id, LeaderUserId = player.UserId, MemberUserIds = {player.UserId}, Expected = table.clone(info.Members), CreatedAt = os.clock(), UpdatedAt = os.clock()}
		parties[info.Id] = party
	elseif table.find(party.Expected or {}, player.UserId) and #party.MemberUserIds < MAX_PARTY_SIZE then
		table.insert(party.MemberUserIds, player.UserId)
		party.UpdatedAt = os.clock()
	else
		return false
	end
	if info.Leader == player.UserId then party.LeaderUserId = player.UserId end
	playerParty[player.UserId] = info.Id
	player:SetAttribute("RTS_LobbyReady", false)
	return true
end

local function setupPlayer(player)
	ensureProfileAttributes(player)
	connectPresenceSignals(player)
	rejoinReturningParty(player)

	task.defer(function()
		LobbyChat:FireClient(
			player,
			"System",
			"Kingdoms v9 lobby services connected.",
			true
		)

		broadcastState()
	end)
end

Players.PlayerAdded:Connect(setupPlayer)

for _, player in ipairs(Players:GetPlayers()) do
	task.defer(setupPlayer, player)
end

Players.PlayerRemoving:Connect(function(player)
	removeFromParty(player)

	chatRate[player.UserId] = nil
	partyActionRate[player.UserId] = nil
 invitations[player.UserId]=nil;inviteRate[player.UserId]=nil
 for _,list in invitations do for id,v in list do if v.From==player.UserId then list[id]=nil end end end

	disconnectPresenceSignals(player)

	task.defer(broadcastState)
end)

print("[RTS LOBBY SERVER] v9.0 READY • parties + filtered chat + lobby presence state enabled.")
