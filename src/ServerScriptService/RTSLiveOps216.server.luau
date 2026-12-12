-- Pass 216: remote LiveOps216 for the lobby Live panel (RTSLiveHub216), world attributes for the live siege and the
-- featured mode, and the Royal Patron subscription check. Rules live in RTSLive216; this script validates and saves.
-- Actions: Get, BuyDeal(skinId), ClaimClanChest, ClaimPatron, AckRating. One action per player per 0.5 s.
local Players=game:GetService("Players")
local MPS=game:GetService("MarketplaceService")
local RTS=game.ReplicatedStorage:WaitForChild("RTS")
local Store=require(RTS:WaitForChild("RTSStore190"))
local Live=require(script.Parent:WaitForChild("RTSLive216"))
local PS=require(script.Parent:WaitForChild("RTSProfileService"))

local events=RTS:WaitForChild("Events")
local remote=events:FindFirstChild("LiveOps216")or Instance.new("RemoteFunction")
remote.Name="LiveOps216";remote.Parent=events

local last={}
local ACTIONS={Get=true,BuyDeal=true,ClaimClanChest=true,ClaimPatron=true,AckRating=true}
local function ready(ps,p)
 local profile=ps and ps.Profiles[p.UserId]
 if not profile or not profile.Loaded or profile.Released or profile.Closing or profile.Status=="Loading"or profile.ProgressionBusy then return nil end
 return profile
end
local function commit(ps,p,profile)
 profile.Revision=(profile.Revision or 0)+1
 ps:publish(p)
 task.spawn(function()ps:save(p,false)end)
end
remote.OnServerInvoke=function(p,action,value)
 if typeof(action)~="string"or not ACTIONS[action]then return {Ok=false}end
 local now=os.clock()
 if now-(last[p.UserId]or -math.huge)<0.5 then return {Ok=false,Message="Please wait a moment."}end
 last[p.UserId]=now
 local ps=PS.Current;local profile=ready(ps,p)
 if not profile then return {Ok=false,Message="Your profile is still loading."}end
 local d=profile.Data;local t=os.time()
 local ok,msg,changed=true,nil,false
 if action=="BuyDeal"then ok,msg,changed=Live.buyDeal(p,d,value,t)
 elseif action=="ClaimClanChest"then ok,msg,changed=Live.claimClan(p,d,t)
 elseif action=="ClaimPatron"then ok,msg,changed=Live.claimPatron(p,d,t)
 elseif action=="AckRating"then p:SetAttribute("RTS_RatingNudge216",false);changed=not d.Live216.RatingAsked;d.Live216.RatingAsked=true end
 if changed then commit(ps,p,profile)end
 return {Ok=ok,Message=msg,State=Live.state(p,d,t)}
end

-- Royal Patron: checked on join and every 10 minutes. A failed check keeps the last answer.
local function checkPatron(p)
 if Store.Patron.Id==""then return end
 local ok,status=pcall(function()return MPS:GetUserSubscriptionStatusAsync(p,Store.Patron.Id)end)
 if ok and typeof(status)=="table"and p.Parent==Players then p:SetAttribute("RTS_Patron216",status.IsSubscribed==true)end
end
Players.PlayerAdded:Connect(function(p)task.spawn(checkPatron,p)end)
for _,p in Players:GetPlayers()do task.spawn(checkPatron,p)end
Players.PlayerRemoving:Connect(function(p)last[p.UserId]=nil end)
pcall(function()MPS.UserSubscriptionStatusChanged:Connect(function(p,id)if id==Store.Patron.Id then checkPatron(p)end end)end) -- event may be missing on older engines; the 10-minute poll covers it

-- World attributes for clients: live siege window and the featured mode (refreshed every 30 s).
task.spawn(function()
 local n=0
 while true do
  local t=os.time()
  local live,s,e=Live.siegeLive(t)
  if s then RTS:SetAttribute("RTS_LiveSiegeStart216",s);RTS:SetAttribute("RTS_LiveSiegeEnd216",e)end
  RTS:SetAttribute("RTS_LiveSiegeLive216",live==true)
  RTS:SetAttribute("RTS_FeaturedMode216",Live.featured(t)or"")
  n+=1
  if n%20==0 then for _,p in Players:GetPlayers()do task.spawn(checkPatron,p)end end
  task.wait(30)
 end
end)
