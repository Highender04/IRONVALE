-- Public servers are walking lobbies; reserved servers host one admitted match.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Http=game:GetService("HttpService")
local TP=game:GetService("TeleportService")
local Planner=require(script.Parent.RTSMatchmakingPlanner)
local Registry=require(script.Parent.RTSPartyRegistry)
local Service={};Service.__index=Service
local Modes=require(game.ReplicatedStorage.RTS.RTSMatchModes86)
local function remote(parent,name,class)
 local r=parent:FindFirstChild(name)or Instance.new(class);r.Name=name;r.Parent=parent;return r
end
local FirstMatch = require(script.Parent.RTSFirstMatch149)
local Funnel=require(script.Parent.RTSQueueFunnel)
local function guestReady(p)local s=p:GetAttribute("RTS_ProfileStatus");return s=="Ready"or s=="Guest"end
local function studioStore()
 local store={Queues={},Rooms={}}
 function store:put(t)self.Queues[t.Mode]=self.Queues[t.Mode]or{};self.Queues[t.Mode][t.Id]=table.clone(t)end
 function store:get(mode,id)return self.Queues[mode]and self.Queues[mode][id]end
 function store:update(mode,id,fn)local t=self:get(mode,id);if not t then return nil end;local v=fn(table.clone(t));if v then self.Queues[mode][id]=v end;return v end
 function store:list(mode)local out={};for id,t in pairs(self.Queues[mode]or{})do out[#out+1]={key=id,value=t}end;table.sort(out,function(a,b)return a.value.Created<b.value.Created end);return out end
 function store:room(id)return self.Rooms[id]end
 function store:putRoom(r)self.Rooms[r.Id]=r end
 function store:updateRoom(id,fn)local v=fn(self.Rooms[id]);if v then self.Rooms[id]=v end;return v end
 return store
end
function Service.new(options)
 local self=setmetatable({Options=options,Match=options.Match,Profiles=options.Profiles,Tickets={},PlayerTicket={},Joining={},FormatEntries={},Rates={},Travel={},QueueCounts={},RequeueMode={},Grouping={},Owner=game.JobId~=""and game.JobId or Http:GenerateGUID(false),Studio=Run:IsStudio(),Busy=false},Service)
 self.RoomServer=not self.Studio and game.PrivateServerId~=""and game.PrivateServerOwnerId==0
 self.Store=self.Studio and studioStore()or require(script.Parent.RTSQueueStore).new("IRONVALE33_"..game.GameId)
 local events=options.RTS.Events
 self.Action=remote(events,"QueueAction","RemoteFunction")
 self.Changed=remote(events,"QueueState","RemoteEvent")
 self.Get=remote(events,"GetQueueState","RemoteFunction")
 self.Get.OnServerInvoke=function(p)return self:snapshot(p)end
 self.Formats=remote(events,"GetBattleFormats86","RemoteFunction")
 self.Formats.OnServerInvoke=function()return self:formats()end
 -- lihfolk-ignore: remote-unvalidated-args (value is type-checked in join(); other actions ignore it)
 self.Action.OnServerInvoke=function(p,action,value)
  if action~="Join" and action~="Cancel" and action~="ReturnLobby" and action~="SwitchToAI" then
   return {Ok=false,Message="Unknown queue action."}
  end
  local rates=self.Rates[p] or {}
  self.Rates[p]=rates
  local now=os.clock()
  if now-(rates[action] or -math.huge)<1 then
   return {Ok=false,Message="Please wait a moment."}
  end
  rates[action]=now
  if action=="ReturnLobby"and not self.Match:isParticipant(p)then task.spawn(function()self:returnLobby(p)end);return {Ok=true,Message="Returning to the courtyard…"}
  elseif action=="Join"then return self:join(p,value)
  elseif action=="Cancel"then return self:cancel(p,"Queue cancelled.")
  elseif action=="SwitchToAI"then return self:switchToAI(p)end
  return {Ok=false,Message="Leave the battle before returning to the courtyard."}
 end
 self.Match.Options.ManagedLobby=true
 self.Match.Options.Left=function(p)if self.RoomServer and not self.Grouping[p]then task.spawn(function()self:returnFromBattle(p)end)end end
 self.Match.Options.ChapterUnlocked=function(p,id)return self.Profiles:campaignUnlocked(p,id)end
 -- After a match whose opponent left: back to a lobby and straight into the same queue.
 self.Match.Options.Requeue=function(p,mode)
  Funnel.event(p,"Requeued",mode)
  if self.RoomServer then self.RequeueMode[p]=mode else task.defer(function()self:join(p,{Mode=mode})end)end
 end
 options.RTS:SetAttribute("RTS_ServerRole",self.RoomServer and"Battle"or"Lobby")
 options.RTS:SetAttribute("RTS_QueueEnvironment",self.Studio and"Studio local simulation"or"Cross-server")
 Players.PlayerRemoving:Connect(function(p)
  self.Rates[p]=nil
  FirstMatch.finishSession(p)
  local id=self.PlayerTicket[p.UserId];local t=id and self.Tickets[id]
  if t and not self.Travel[p]then Funnel.event(p,"LeftBeforeControl",t.Mode,"Queue");task.spawn(function()self:cancelTicket(t,"A party member left the lobby.")end)end
  self.RequeueMode[p]=nil
  self.PlayerTicket[p.UserId]=nil
  task.delay(30,function()self.Travel[p]=nil end)
 end)
 TP.TeleportInitFailed:Connect(function(p,_,message,_,opts)
  local travel=self.Travel[p];if travel and opts then
   local ok,data=pcall(function()return opts:GetTeleportData()end)
   if opts==travel.Options or(ok and typeof(data)=="table"and data.TravelToken==travel.Token)then FirstMatch.resume(p);self:retry(p,travel,tostring(message))end
  end
 end)
 if not self.RoomServer then
  Players.PlayerAdded:Connect(function(p)task.spawn(function()self:requeueArrival(p)end)end)
 end
 if self.RoomServer then
  self.ArrivalDeadline=os.clock()+100
  Players.PlayerAdded:Connect(function(p)task.spawn(function()self:admitArrival(p)end)end)
  for _,p in Players:GetPlayers()do task.spawn(function()self:admitArrival(p)end)end
 end
 task.spawn(function()
  while true do
   -- a 5 s heartbeat, or at once after a join, an assembled room or an arrival (each pass used to wait up to 5 s)
   local since=os.clock();repeat task.wait(.1)until self.WakeUp or os.clock()-since>=5
   self.WakeUp=false
   local ok,err=pcall(function()self:tick()end)
   if not ok then warn("[RTS QUEUE] service retry:",err);for _,t in pairs(self.Tickets)do self:notifyTicket(t,"Matchmaking is reconnecting. You can cancel safely.")end end
  end
 end)
 Service.Current=self
 return self
end
-- The lobby and Join share eligibility results. Voting still validates its live catalog.
function Service:formatEntry(mode)
 local format=Modes.battlefield(mode)
 if not format then return {Maps=0,Available=false}end
 local entry=self.FormatEntries[format]
 if entry and os.clock()<entry.Expires then return entry.Value end
 local count=#self.Match:mapOptions(format)
 local value={Maps=count,Available=count>0}
 self.FormatEntries[format]={Value=value,Expires=os.clock()+(self.Studio and 10 or 60)}
 return value
end
function Service:formats()
 local result={}
 for _,format in Modes.Formats do result[format]=self:formatEntry(format)end
 for _,mode in Modes.SwiftFormats do result[mode]=self:formatEntry(mode)end
 return result
end
function Service:snapshot(p)
 local t=self.Tickets[self.PlayerTicket[p.UserId]]
 local joining=self.Joining[p.UserId]
 local travel=self.Travel[p];local room=travel and travel.Room or self.Room
 local arriving=self.RoomServer and not self.Admitted and not travel
 local arrived,expected=0,room and #room.Users or 0
 if arriving and room then for _,uid in room.Users do if Players:GetPlayerByUserId(uid)then arrived+=1 end end end
 return {Status=travel and"Travelling"or(arriving and"Arriving"or(t and t.Status or joining and "Joining" or "Idle")),Mode=t and t.Mode or joining and joining.Mode or room and room.Mode,
  Since=t and t.Created or 0,Message=p:GetAttribute("RTS_QueueMessage")or"",
  Waiting=t and self.QueueCounts[t.Mode]or nil,CanSwitchToAI=self:canSwitchToAI(t)and not travel,Environment=self.Studio and"Studio local simulation"or"Cross-server",PartySize=t and #t.Users or 0,RoomServer=self.RoomServer,
  Destination=travel and(travel.Room and"Match"or"Lobby")or(arriving and"Match"or nil),Stage=travel and(travel.Preparing and"SavingProgress"or"Connecting")or(arriving and"WaitingForPlayers"or nil),
  Arrived=arriving and arrived or nil,Expected=arriving and expected or nil,CanCancel=not travel and t~=nil,CanReturn=self.RoomServer and not travel and not self.Match:isParticipant(p)}
end
function Service:notify(p,message)
 if p.Parent~=Players then return end
 p:SetAttribute("RTS_QueueMessage",message or"");self.Changed:FireClient(p,self:snapshot(p))
end
function Service:notifyTicket(t,message)
 for _,id in t.Users do local p=Players:GetPlayerByUserId(id);if p then self:notify(p,message)end end
end
function Service:join(p,value)
 if self.RoomServer then return {Ok=false,Message="Return to the courtyard to queue."}end
 local mode=typeof(value)=="table"and value.Mode or value
 local difficulty=typeof(value)=="table"and value.Difficulty or"Normal"
 -- story mode: the chapter decides mode and difficulty; the client only names the chapter
 -- pass 210: a siege challenge (RTSSieges) travels the same way; it needs no unlock
 local chapter=typeof(value)=="table"and typeof(value.Campaign)=="string"and(require(game.ReplicatedStorage.RTS.RTSCampaign).ById[value.Campaign]or require(game.ReplicatedStorage.RTS.RTSSieges).ById[value.Campaign])or nil
 if typeof(value)=="table"and value.Campaign~=nil then
  if not chapter then return {Ok=false,Message="Unknown story chapter."}end
  if not chapter.Siege and not self.Profiles:campaignUnlocked(p,chapter.Id)then return {Ok=false,Message="Win the previous chapter first."}end
  if chapter.Siege and not chapter.Sandbox and not chapter.Survival and not require(game.ReplicatedStorage.RTS.RTSSieges).isOpen(chapter.Id,os.time())then return {Ok=false,Message="That siege is not open this week."}end -- pass 193
  mode,difficulty=chapter.Mode,chapter.Difficulty
 end
 local size=Planner.teamSize(mode)
 -- pass 209: "Boss" only comes from a story chapter (every fifth one), never from the client
 if not size or(difficulty~="Easy"and difficulty~="Normal"and difficulty~="Hard"and not(chapter and difficulty=="Boss"))then return {Ok=false,Message="Invalid mode."}end
 local group,party=Registry:group(p)
 if party and party.LeaderUserId~=p.UserId then return {Ok=false,Message="Your party leader starts the queue."}end
 if Modes.isSolo(mode)and #group~=1 then return {Ok=false,Message="Singleplayer is one player with bots. Leave your party, or choose Multiplayer."}end
 if Modes.isCoop(mode)and #group~=Modes.requiredHumans(nil,mode)then return {Ok=false,Message="2v2 vs AI is for a party of exactly two. Invite one friend, or choose another mode."}end
 if Modes.isFreeForAll(mode)and #group~=1 then return {Ok=false,Message="Free-for-all is solo only. Leave your party, or choose 1v1 or 2v2."}end
 if #group>size then return {Ok=false,Message="This mode cannot fit your whole party."}end
 local current=self.Tickets[self.PlayerTicket[p.UserId]]
 if current and current.Mode==mode and not self.Travel[p] then
  return {Ok=true,Message=p:GetAttribute("RTS_QueueMessage")}
 end
 for _,member in group do
  if self.Joining[member.UserId]or self.PlayerTicket[member.UserId]or self.Travel[member]or self.Match:isParticipant(member)then return {Ok=false,Message="A party member is already queued or playing."}end
  if not guestReady(member)then return {Ok=false,Message="Wait for every party member's profile to load."}end
  if not self.Profiles:ownsPlaystyle(member,member:GetAttribute("RTS_LobbyPerk")or"WarDrums")then return {Ok=false,Message="Select an owned playstyle before queuing. Pending unlocks must finish saving first."}end
 end
 if not self:formatEntry(mode).Available then return {Ok=false,Message="No maps are available for this mode yet."}end
 local now=os.time();local t={Id=Http:GenerateGUID(false),Mode=mode,Difficulty=difficulty,Guided=not chapter and typeof(value)=="table" and value.Guided==true and mode=="Singleplayer" and difficulty=="Easy",Campaign=chapter and chapter.Id or nil,Status="Waiting",Owner=self.Owner,Leader=party and party.LeaderUserId or p.UserId,Created=now,Expires=now+90,Users={},Perks={}}
 for _,member in group do table.insert(t.Users,member.UserId);t.Perks[tostring(member.UserId)]=member:GetAttribute("RTS_LobbyPerk")or "WarDrums"end
 for _,member in group do self.Joining[member.UserId]=t;member:SetAttribute("RTS_Queued",true)end
 self:notifyTicket(t,"Joining the "..Modes.label(mode).." queue…")
 local ok,err=pcall(function()self.Store:put(t)end)
 local intact=true
 for _,member in group do self.Joining[member.UserId]=nil;if member.Parent~=Players then intact=false end end
 if not ok or not intact then
  local message=intact and "Global matchmaking is unavailable. Please try again shortly." or "A party member left. Please queue again."
  for _,member in group do if member.Parent==Players then member:SetAttribute("RTS_Queued",false)end end
  self:notifyTicket(t,message)
  if ok then pcall(function()self.Store:update(mode,t.Id,function(old)local v=table.clone(old);v.Status="Cancelled";return v end)end)
  else warn("[RTS QUEUE] join:",err)end
  return {Ok=false,Message=message}
 end
 self.Tickets[t.Id]=t
 for _,member in group do self.PlayerTicket[member.UserId]=t.Id;member:SetAttribute("RTS_Queued",true);FirstMatch.queue(member,t.Guided,t.Mode);Funnel.event(member,"Joined",mode)end
 self:notifyTicket(t,Modes.hasBots(mode)and("Preparing "..Modes.label(mode).." with bots.")or("Searching across lobbies for "..Modes.label(mode)..". Your party stays together."))
 self.WakeUp=true
 return {Ok=true,Message=Modes.hasBots(mode)and("Preparing "..Modes.label(mode))or("Queued for "..Modes.label(mode))}
end
function Service:clear(t,message)
 if self.Tickets[t.Id]~=t then return end
 self.Tickets[t.Id]=nil
 for _,id in t.Users do
  if self.PlayerTicket[id]==t.Id then self.PlayerTicket[id]=nil end
  local p=Players:GetPlayerByUserId(id);if p then p:SetAttribute("RTS_Queued",false);self:notify(p,message)end
 end
end
function Service:abortRoom(id,message)
 self.Store:updateRoom(id,function(old)
  if not old or old.Status=="Started"then return nil end
  local r=table.clone(old);r.Status="Cancelled";r.Reason=message;return r
 end)
end
function Service:cancelTicket(t,message)
 local cancelled=self.Store:update(t.Mode,t.Id,function(old)
  if old.Owner~=self.Owner then return nil end
  local v=table.clone(old);v.Status="Cancelled";return v
 end)
 if cancelled and cancelled.MatchId then self:abortRoom(cancelled.MatchId,message)end
 self:clear(t,message)
end
function Service:cancel(p,message)
 local t=self.Tickets[self.PlayerTicket[p.UserId]]
 if not t then return {Ok=false,Message="You are not queued."}end
 if self.Travel[p]then return {Ok=false,Message="Travel has started. Please wait."}end
 local ok=pcall(function()self:cancelTicket(t,message)end)
 if ok then
  for _, userId in t.Users do
   local member = Players:GetPlayerByUserId(userId)
   if member then FirstMatch.mark(member,"QueueCancelled");Funnel.event(member,"Cancelled",t.Mode,nil,os.time()-t.Created) end
  end
 end
 return {Ok=ok,Message=ok and message or"Matchmaking is reconnecting. Try cancelling again."}
end
-- Quiet hours: any waiting human queue may switch to bots (player research 2026-12: an empty queue reads as a dead
-- game). Solo: the same battle size vs bots (1v1 keeps the guided Easy duel). A party of two: 2v2 co-op vs AI.
function Service:canSwitchToAI(t)
 return t~=nil and t.Status=="Waiting"and not Modes.hasBots(t.Mode)and(#t.Users==1 or #t.Users==2 and Modes.battlefield(t.Mode)=="2v2")
end
function Service.aiTarget(t)
 if #t.Users==2 then return {Mode="Coop2v2",Difficulty="Normal"}end
 local format=Modes.battlefield(t.Mode)
 if format=="2v2"or format=="3v3"then return {Mode=Modes.soloMode(format),Difficulty="Normal"}end
 return {Mode="Singleplayer",Difficulty="Easy",Guided=true}
end
-- The atomic update cancels only a ticket that is still Waiting, so a human match that claimed the
-- ticket first always wins and the player stays for it.
function Service:switchToAI(p)
 local t=self.Tickets[self.PlayerTicket[p.UserId]]
 if not t then return {Ok=false,Message="You are not queued."}end
 if self.Travel[p]then return {Ok=false,Found=true,Message="Your match is already starting."}end
 if not self:canSwitchToAI(t)then
  return t.Status=="Waiting"and{Ok=false,Message="This search cannot switch to bots."}or{Ok=false,Found=true,Message="A human opponent was just found. Stay for the match."}
 end
 local ok,result=pcall(function()
  return self.Store:update(t.Mode,t.Id,function(old)
   if old.Owner~=self.Owner or old.Status~="Waiting"then return nil end
   local v=table.clone(old);v.Status="Cancelled";return v
  end)
 end)
 if not ok then return {Ok=false,Message="Matchmaking is reconnecting. Try again in a moment."}end
 if not result or result.Status~="Cancelled"then return {Ok=false,Found=true,Message="A human opponent was just found. Stay for the match."}end
 self:clear(t,"You left the human queue.")
 Funnel.event(p,"SwitchedToAI",t.Mode,nil,os.time()-t.Created)
 return self:join(p,Service.aiTarget(t))
end
-- A player who chose "find another match" in a battle server arrives here with that queue's mode.
function Service:requeueArrival(p)
 local join=p:GetJoinData();local data=join.TeleportData
 local mode=typeof(data)=="table"and data.Requeue
 if join.SourcePlaceId~=game.PlaceId or typeof(mode)~="string"or #mode>24 or not Modes.battlefield(mode)or Modes.hasBots(mode)then return end
 local deadline=os.clock()+30
 while p.Parent==Players and not guestReady(p)and os.clock()<deadline do task.wait(.5)end
 if p.Parent==Players and guestReady(p)then local r=self:join(p,{Mode=mode});self:notify(p,r.Message)end
end
function Service:assemble(mode)
 if self.Studio and self.Match.Phase~="Lobby"then return end
 local rows=self.Store:list(mode);local pool={};local now=os.time()
 for _,row in rows do
  local t=row.value
  if(t.Status=="Waiting"or t.Status=="Claimed")and t.Expires<=now then
   self.Store:update(mode,t.Id,function(old)
    if old.Expires>os.time()or(old.Status~="Waiting"and old.Status~="Claimed")then return nil end
    local v=table.clone(old);v.Status="Cancelled";return v
   end)
  end
  if t.Status=="Claimed"and(t.ClaimUntil or 0)<now then
   self.Store:update(mode,t.Id,function(old)
    if old.Status~="Claimed"or(old.ClaimUntil or 0)>=os.time()then return nil end
    local v=table.clone(old);v.Status="Waiting";v.MatchId=nil;return v
   end)
  end
  pool[#pool+1]=t
 end
 -- real queue size for the waiting players' status line (includes themselves)
 local waiting=0;for _,t in pool do if(t.Status=="Waiting"or t.Status=="Claimed")and t.Expires>now then waiting+=#t.Users end end
 self.QueueCounts[mode]=waiting
 local plan=Planner.pick(pool,mode,now);if not plan then return end
 -- Only the oldest selected ticket's owner coordinates. Atomic claims also fence stale coordinators.
 local first=nil;for _,team in plan do for _,t in team do if not first or t.Created<first.Created or(t.Created==first.Created and t.Id<first.Id)then first=t end end end
 if not first or first.Owner~=self.Owner then return end
 local id=Http:GenerateGUID(false);local selected={}
 local committed=false
 local ok,err=pcall(function()
  for team,items in plan do for _,t in items do
   local got=self.Store:update(mode,t.Id,function(old)
    if old.Status~="Waiting"or old.Expires<=os.time()then return nil end
    local v=table.clone(old);v.Status="Claimed";v.MatchId=id;v.ClaimUntil=os.time()+45;return v
   end)
   if not got or got.MatchId~=id or got.Status~="Claimed"then error("Ticket was claimed elsewhere")end
   selected[#selected+1]={Ticket=got,Team=team}
  end end
  local code,privateId="studio","studio"
  if not self.Studio then code,privateId=TP:ReserveServerAsync(game.PlaceId)end
  local room={Id=id,Protocol=33,Status="Preparing",Mode=mode,Difficulty=first.Difficulty,Guided=first.Guided==true,Campaign=first.Campaign,Place=game.PlaceId,Universe=game.GameId,PrivateId=privateId,AccessCode=code,Nonce=Http:GenerateGUID(false),Created=os.time(),Expires=os.time()+240,Users={},Groups={},Arrived={},Perks={},QueuedAt={},Leaders={}}
  for _,entry in selected do room.Leaders[entry.Ticket.Id]=entry.Ticket.Leader;for _,uid in entry.Ticket.Users do
   table.insert(room.Users,uid);room.QueuedAt[tostring(uid)]=entry.Ticket.Created;room.Groups[tostring(uid)]=entry.Ticket.Id;room.Perks[tostring(uid)]=entry.Ticket.Perks and entry.Ticket.Perks[tostring(uid)]or "WarDrums"
  end end
  self.Store:putRoom(room)
  for _,entry in selected do
   local t=entry.Ticket
   local got=self.Store:update(mode,t.Id,function(old)
    if old.Status~="Claimed"or old.MatchId~=id or(old.ClaimUntil or 0)<os.time()then return nil end
    local v=table.clone(old);v.Status="Assigned";return v
   end)
   if not got or got.Status~="Assigned"or got.MatchId~=id then error("Party cancelled before assignment")end
  end
  -- Cancellation may race assignment, so recheck every ticket before committing the manifest.
  for _,entry in selected do local t=self.Store:get(mode,entry.Ticket.Id);assert(t and t.Status=="Assigned"and t.MatchId==id,"Party left before commitment")end
  local result=self.Store:updateRoom(id,function(old)
   if not old or old.Status~="Preparing"then return nil end
   local r=table.clone(old);r.Status="Ready";return r
  end)
  assert(result and result.Status=="Ready","Room cancelled");committed=true
  if self.Studio then
   local roster={};for _,uid in room.Users do local p=Players:GetPlayerByUserId(uid);assert(p,"Local player left");table.insert(roster,p)end
   assert(self.Match:admit(roster,room.Mode,room.Groups,room.Difficulty,room.Guided,room.QueuedAt,room.Campaign))
   for _,entry in selected do local t=self.Tickets[entry.Ticket.Id];if t then self:clear(t,room.Guided and "Easy 1v1 found. Preparing Pine Highlands." or "Studio match found. Choose the battlefield.")end end
  end
 end)
 if ok then self.WakeUp=true end -- travel on the next pass, not 5 s later
 if not ok then
  pcall(function()self:abortRoom(id,"Match assembly was interrupted. Please queue again.")end)
  for _,entry in selected do pcall(function()
   self.Store:update(mode,entry.Ticket.Id,function(old)
    if old.MatchId~=id or old.Status=="Cancelled"then return nil end
    local v=table.clone(old);v.Status="Waiting";v.MatchId=nil;v.ClaimUntil=nil;return v
   end)
  end)end
  if committed or not tostring(err):find("claimed elsewhere")then warn("[RTS QUEUE] assembly:",err)end
 end
end
function Service:recover(p,message)
 local travel=self.Travel[p];self.Travel[p]=nil
 FirstMatch.resume(p)
 if travel then travel.Cancelled=true end
 local ticket=self.Tickets[self.PlayerTicket[p.UserId]]
 if ticket then
  self:clear(ticket,message)
  task.spawn(function()pcall(function()self:cancelTicket(ticket,message)end)end)
 end
 if p.Parent~=Players then return end
 if travel and travel.Released then task.spawn(function()self.Profiles:load(p)end)end
 p:SetAttribute("RTS_Queued",false);self:notify(p,message)
end
function Service:travelFailed(p,travel,message)
 if self.Travel[p]~=travel then return end
 if travel.Room then pcall(function()self:abortRoom(travel.Room.Id,"A player could not travel. Return to the lobby and queue again.")end)end
 FirstMatch.mark(p,"LoadingFailed","Travel")
 self:recover(p,"Travel failed: "..message..". Please queue again.")
end
function Service:retry(p,travel,message)
 if self.Travel[p]~=travel or travel.RetryPending then return end
 if travel.Attempts>=3 then self:travelFailed(p,travel,message);return end
 travel.RetryPending=true
 task.delay(3,function()
  travel.RetryPending=false
  if p.Parent~=Players or self.Travel[p]~=travel then return end
  self:sendTravel(p,travel)
 end)
end
function Service:sendTravel(p,travel)
 if self.Travel[p]~=travel or p.Parent~=Players or travel.Cancelled then return end
 if travel.Room then
  local ok,room=pcall(function()return self.Store:room(travel.Room.Id)end)
  if not ok then self:retry(p,travel,"matchmaking unavailable");return end
  if not room or room.Status=="Cancelled"or room.Expires<os.time()then self:travelFailed(p,travel,"match no longer available");return end
 end
 if self.Travel[p]~=travel or p.Parent~=Players or travel.Cancelled then return end
 travel.Attempts+=1
 FirstMatch.handoff(p)
 local ok,err=pcall(function()TP:TeleportAsync(game.PlaceId,{p},travel.Options)end)
 if not ok then FirstMatch.resume(p);self:retry(p,travel,tostring(err))end
end
function Service:travelPlayer(p,room)
 if self.Travel[p]or p.Parent~=Players then return end
 local opts=Instance.new("TeleportOptions");local token=Http:GenerateGUID(false)
 local data={TravelToken=token}
 local requeue=not room and self.RequeueMode[p];self.RequeueMode[p]=nil
 if requeue then data.Requeue=requeue end
 if room then opts.ReservedServerAccessCode=room.AccessCode;data.MatchId=room.Id;data.Nonce=room.Nonce;data.Protocol=33 end
 opts:SetTeleportData(data)
 local travel={Token=token,Room=room,Options=opts,Attempts=0,Started=os.clock(),Released=false,Preparing=true}
 self.Travel[p]=travel;self:notify(p,room and"Match found. Saving your profile and travelling…"or"Returning to the courtyard…")
 local released=self.Profiles:prepareTravel(p);travel.Preparing=false
 if self.Travel[p]~=travel or travel.Cancelled then
  if released and p.Parent==Players then task.spawn(function()self.Profiles:load(p)end)end
  return
 end
 if not released then self:travelFailed(p,travel,"your profile could not be saved safely");return end
 travel.Released=true
 -- tell the loading screen the save is done; it also re-copies itself as the teleport screen with this stage
 if p.Parent==Players then self:notify(p,room and"Joining your match server…"or"Returning to the courtyard…");self:sendTravel(p,travel)end
end
function Service:returnLobby(p)
 if self.Studio then self.Options.EnterLobby(p);return end
 self:travelPlayer(p,nil)
end
-- The party members who travel together when p leaves a battle: p plus teammates of the same
-- queued group who are on the results screen. A teammate still fighting stays in the match.
function Service:partyReturners(p)
 local room=self.Room;local gid=room and room.Groups and room.Groups[tostring(p.UserId)]
 local members={p}
 if not gid or self.RequeueMode[p]then return members,nil end
 for _,uid in room.Users do
  local m=uid~=p.UserId and room.Groups[tostring(uid)]==gid and Players:GetPlayerByUserId(uid)
  if m and not self.Travel[m]and(not self.Match:isParticipant(m)or self.Match.Phase=="Results")then members[#members+1]=m end
 end
 local ids={};for _,m in members do ids[#ids+1]=m.UserId end
 local leader=room.Leaders and room.Leaders[gid]
 return members,{Id="party_"..string.sub(gid,1,64),Leader=table.find(ids,leader)and leader or ids[1],Members=ids}
end
function Service:returnFromBattle(p)
 local members,party=self:partyReturners(p)
 if #members<2 then self:returnLobby(p);return end
 for _,m in members do
  if m~=p and self.Match:isParticipant(m)then self.Grouping[m]=true;self.Match:remove(m,false);self.Grouping[m]=nil end
 end
 self:travelGroup(members,party)
end
-- One teleport for the whole party so it lands in one lobby (RTSLobbyServer rebuilds it from
-- TeleportData.Party). Every profile is saved first; a member that fails retries alone.
function Service:travelGroup(players,party)
 local opts=Instance.new("TeleportOptions");local token=Http:GenerateGUID(false)
 opts:SetTeleportData({TravelToken=token,Party=party})
 local list={}
 for _,p in players do
  if not self.Travel[p]and p.Parent==Players then
   self.Travel[p]={Token=token,Options=opts,Attempts=0,Started=os.clock(),Released=false,Preparing=true}
   list[#list+1]=p;self:notify(p,"Returning to the courtyard with your party…")
  end
 end
 local pending,ready=#list,{}
 for _,p in list do task.spawn(function()
  local travel=self.Travel[p];local released=self.Profiles:prepareTravel(p);travel.Preparing=false
  if self.Travel[p]~=travel or travel.Cancelled then
   if released and p.Parent==Players then task.spawn(function()self.Profiles:load(p)end)end
  elseif not released then self:travelFailed(p,travel,"your profile could not be saved safely")
  else travel.Released=true;ready[#ready+1]=p end
  pending-=1
 end)end
 while pending>0 do task.wait(.1)end
 local going={};for _,p in ready do if p.Parent==Players and self.Travel[p]and not self.Travel[p].Cancelled then going[#going+1]=p end end
 if #going==0 then return end
 for _,p in going do self.Travel[p].Attempts+=1;FirstMatch.handoff(p)end
 local ok,err=pcall(function()TP:TeleportAsync(game.PlaceId,going,opts)end)
 if not ok then for _,p in going do FirstMatch.resume(p);self:retry(p,self.Travel[p],tostring(err))end end
end
function Service:admitArrival(p)
 local join=p:GetJoinData();local data=join.TeleportData
 if join.SourceGameId~=game.GameId or join.SourcePlaceId~=game.PlaceId or typeof(data)~="table"or data.Protocol~=33 or typeof(data.MatchId)~="string"or #data.MatchId>80 then
  self:notify(p,"This battle requires a lobby reservation.");task.delay(3,function()self:returnLobby(p)end);return
 end
 local ok,room=pcall(function()return self.Store:room(data.MatchId)end)
 if not ok or not room or room.Status~="Ready"or room.Expires<os.time()or room.PrivateId~=game.PrivateServerId or room.Nonce~=data.Nonce or not table.find(room.Users,p.UserId)then
  self:notify(p,"This reservation is unavailable. Returning to the lobby.");task.delay(3,function()self:returnLobby(p)end);return
 end
 if self.Room and self.Room.Id~=room.Id then task.spawn(function()self:returnLobby(p)end);return end
 self.Room=room;p:SetAttribute("RTS_Queued",true)
 local perk=room.Perks and room.Perks[tostring(p.UserId)];if require(self.Options.RTS.Constants).King.Perks[perk]then p:SetAttribute("RTS_LobbyPerk",perk)end
 self:notify(p,"Waiting for every reserved player to arrive…")
 -- admit as soon as this player's profile is in, not on the next heartbeat
 while p.Parent==Players and not guestReady(p)and os.clock()<self.ArrivalDeadline do task.wait(.25)end
 self.WakeUp=true
end
function Service:tick()
 for p,travel in pairs(self.Travel)do
  if p.Parent==Players and not travel.Preparing and os.clock()-travel.Started>45 then self:travelFailed(p,travel,"Roblox did not complete the teleport")end
 end
 if self.RoomServer then
  local room=self.Room
  if not room then return end
  if self.Admitted then
   if self.Match.Phase=="Ready"and(self.LastPhase~="Ready"or self.ReadyRound~=self.Match.Round)then
    self.ReadyDeadline=os.clock()+180;self.ReadyRound=self.Match.Round
   end
   self.LastPhase=self.Match.Phase
   if self.Match.Phase=="Ready"and os.clock()>(self.ReadyDeadline or math.huge)then
    self.Match:publish("The match did not restart. Returning to the courtyard.")
    for _,p in table.clone(self.Match.Participants)do self.Match:remove(p,false)end
   end
   return
  end
  local fresh=self.Store:room(room.Id)
  local roster={};local all=true
  for _,uid in room.Users do local p=Players:GetPlayerByUserId(uid);if not p or not guestReady(p)then all=false else roster[#roster+1]=p end end
  if not fresh or fresh.Status=="Cancelled"or os.clock()>self.ArrivalDeadline then
   pcall(function()self:abortRoom(room.Id,"Not every reserved player arrived.")end)
   for _,p in Players:GetPlayers()do if not self.Travel[p]then task.spawn(function()self:returnLobby(p)end)end end
   return
  end
  if all then
   for _,p in roster do
    local id=room.Perks and room.Perks[tostring(p.UserId)]or"WarDrums"
    p:SetAttribute("RTS_LobbyPerk",self.Profiles:ownsPlaystyle(p,id)and id or"WarDrums")
   end
   local started=self.Store:updateRoom(room.Id,function(old)
    if not old or old.Status~="Ready"then return nil end
    local r=table.clone(old);r.Status="Started";return r
   end)
   if not started then return end
   if self.Match:admit(roster,room.Mode,room.Groups,room.Difficulty,room.Guided,room.QueuedAt or {},room.Campaign)then
    self.Admitted=true;self.ReadyDeadline=os.clock()+180
    for _,p in roster do p:SetAttribute("RTS_Queued",false);self:notify(p,room.Guided and "Easy 1v1 found. Preparing the battlefield." or "Match found. Choose the battlefield.")end
   else for _,p in roster do task.spawn(function()self:returnLobby(p)end)end end
  end
  return
 end
 for _,t in pairs(table.clone(self.Tickets))do
  local present=false;for _,uid in t.Users do if Players:GetPlayerByUserId(uid)then present=true;break end end
  if not present then self.Tickets[t.Id]=nil;continue end
  local fresh=self.Store:update(t.Mode,t.Id,function(old)
   if old.Owner~=self.Owner or old.Status=="Cancelled"then return nil end
   local v=table.clone(old);v.Expires=os.time()+90;return v
  end)
  if not fresh or fresh.Status=="Cancelled"then self:clear(t,"Queue cancelled.")
  else
   t.Status,t.MatchId=fresh.Status,fresh.MatchId
   if fresh.Status=="Assigned"then
    local room=self.Store:room(fresh.MatchId)
    if not room or room.Status=="Cancelled"or room.Expires<os.time()then self:cancelTicket(t,"The match could not form. Please queue again.")
    elseif room.Status=="Ready"then
     for _,uid in t.Users do local p=Players:GetPlayerByUserId(uid);if p and not self.Travel[p]then task.spawn(function()self:travelPlayer(p,room)end)end end
    end
   else self:notifyTicket(t,t.Status=="Claimed"and"Confirming your match…"or"Searching across lobbies for "..Modes.label(t.Mode)..". Your party stays together.")end
  end
 end
 local activeModes={};for _,t in self.Tickets do if t.Status=="Waiting"then activeModes[t.Mode]=true end end
 for mode in activeModes do self:assemble(mode)end
end
return Service