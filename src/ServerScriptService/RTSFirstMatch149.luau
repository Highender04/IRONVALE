local Players = game:GetService("Players")
local Analytics = game:GetService("AnalyticsService")
local RunService = game:GetService("RunService")
local isStudio = RunService:IsStudio()

local FirstMatch = {}
local sessions = {}
local steps = {Lobby=1, Queue=2, Battlefield=3, Results=4, Rematch=5}
local custom = {
	FirstOrder=true, FirstFarm=true, FirstRecruit=true, FirstFight=true,
	HelpSkipped=true, Blocked=true, LoadingFailed=true, QueueCancelled=true,
	Disconnected=true, ServerHandoff=true, LoadSeconds=true,
	MatchFinished=true, RematchBattlefield=true, RematchFinished=true,
	BattleServerArrived=true, QueueToBattleSeconds=true,
}
local timed = {FirstOrder=true, FirstFarm=true, FirstRecruit=true, FirstFight=true}

local function profileEligible(player)
	if typeof(player) ~= "Instance" or not player:IsA("Player") or player.Parent ~= Players then return false end
	local status = player:GetAttribute("RTS_ProfileStatus")
	return (status == "Ready" or (isStudio and status == "Guest")) and player:GetAttribute("RTS_Matches") == 0
end

local function record(player, session, name, detail, amount)
	if not steps[name] and not custom[name] then return end
	local key = name .. "/" .. (detail or "")
	if session.Events[key] then return end
	local elapsed = os.clock() - (session.BattlefieldAt or session.JoinedAt)
	session.Events[key] = elapsed
	if isStudio then return end
	local fields = {
		[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = session.Route or "Unselected",
		[Enum.AnalyticsCustomFieldKeys.CustomField02.Name] = detail or "None",
		[Enum.AnalyticsCustomFieldKeys.CustomField03.Name] = player:GetAttribute("RTS_TutorialVariant216") or "Classic", -- pass 216 A/B split
	}
	if steps[name] then
		pcall(Analytics.LogOnboardingFunnelStepEvent, Analytics, player, steps[name], name, fields)
	else
		pcall(Analytics.LogCustomEvent, Analytics, player, "FirstMatch_" .. name, amount or (timed[name] and elapsed or 1), fields)
	end
end

function FirstMatch.open(player, battleServer)
	if sessions[player] or not profileEligible(player) then return end
	local session = {JoinedAt=os.clock(), Events={}}
	sessions[player] = session
	if not battleServer then record(player, session, "Lobby") end
end

function FirstMatch.queue(player, guided, mode)
	FirstMatch.open(player)
	local session = sessions[player]
	if not session then return end
	session.Route = guided and "Guided" or mode
	session.Phase = "Queue"
	session.QueuedAt=os.time()
	record(player, session, "Queue")
end

function FirstMatch.arrive(player, guided, mode, queuedAt)
 FirstMatch.open(player, true)
 local session=sessions[player]
 if not session then return end
 session.Route=guided and "Guided" or mode
 session.Phase="Arrived"
 if type(queuedAt)=="number" then
  local elapsed=os.time()-queuedAt
  if elapsed>=0 and elapsed<=600 then session.QueuedAt=queuedAt end
 end
 record(player,session,"BattleServerArrived")
end

function FirstMatch.battlefield(player, guided, mode, loadSeconds, round)
	FirstMatch.open(player, true)
	local session = sessions[player]
	if not session then return end
 if session.BattlefieldAt then
  if session.RematchAcceptedRound==session.FirstRound and round~=session.FirstRound and not session.RematchRound then
   session.RematchRound=round
   session.Phase="RematchPlaying"
   record(player,session,"RematchBattlefield")
  end
  return
 end
 session.FirstRound=round
	session.Route = guided and "Guided" or mode
	session.Phase = "Playing"
	session.BattlefieldAt = os.clock()
	record(player, session, "Battlefield")
	record(player, session, "LoadSeconds", nil, math.max(0, loadSeconds))
 if session.QueuedAt then record(player,session,"QueueToBattleSeconds",nil,math.max(0,os.time()-session.QueuedAt)) end
end

function FirstMatch.finishRound(player, round)
 local session=sessions[player]
 if not session then return end
 if session.Phase=="Playing" and session.FirstRound==round then
  session.Phase="Results"
  record(player,session,"MatchFinished")
 elseif session.Phase=="RematchPlaying" and session.RematchRound==round then
  session.Phase="RematchResults"
  record(player,session,"RematchFinished")
 end
end

function FirstMatch.resultsSeen(player, round)
 local session=sessions[player]
 if session and session.Phase=="Results" and session.FirstRound==round then
  record(player,session,"Results")
 end
end

function FirstMatch.acceptRematch(player, round)
 local session=sessions[player]
 if not session or session.Phase~="Results" or session.FirstRound~=round then return end
 session.RematchAcceptedRound=round
 record(player,session,"Rematch")
end

function FirstMatch.mark(player, name, detail)
	local session = sessions[player]
	if not session then return end
 if steps[name] or timed[name] and session.Phase~="Playing" then return end
	record(player, session, name, detail)
end

-- Lifetime funnel past the first match. Profile-backed so each fires once per player: FirstWin (value = matches it took)
-- and SecondSession (value = whole days since the first session). A teleport between our own servers is not a session.
local function logOnce(player,name,amount)
	if isStudio then return end
	pcall(Analytics.LogCustomEvent,Analytics,player,"Funnel_"..name,amount)
end
function FirstMatch.sessionStarted(player,funnel,now)
	if typeof(funnel)~="table" then return end
	local ok,join=pcall(function()return player:GetJoinData()end)
	local teleported=ok and typeof(join)=="table" and join.SourcePlaceId~=nil
	if (funnel.FirstSeen or 0)<=0 then funnel.FirstSeen=now;return end
	if teleported or funnel.Second or now-funnel.FirstSeen<600 then return end
	funnel.Second=true
	logOnce(player,"SecondSession",math.floor((now-funnel.FirstSeen)/86400))
end
function FirstMatch.firstWin(player,funnel,matchesBefore)
	if typeof(funnel)~="table" or funnel.FirstWin then return end
	funnel.FirstWin=true
	logOnce(player,"FirstWin",matchesBefore+1)
end

function FirstMatch.handoff(player)
	local session = sessions[player]
	if session then session.Travelling = true end
end

function FirstMatch.resume(player)
	local session = sessions[player]
	if session then session.Travelling = false end
end

function FirstMatch.finishSession(player)
	local session = sessions[player]
	if not session then return end
	record(player, session, session.Travelling and "ServerHandoff" or "Disconnected", session.Phase or "Lobby")
	sessions[player] = nil
end

function FirstMatch.studioEvents(player)
	if isStudio and sessions[player] then return table.clone(sessions[player].Events) end
	return {}
end

return FirstMatch
