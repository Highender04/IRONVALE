-- Admin UI and its remotes are delivered only to authorized PlayerGui instances.
local Players=game:GetService("Players")
local ServerStorage=game:GetService("ServerStorage")
local TextService=game:GetService("TextService")
local Config=require(script.Parent.RTSAdminConfig89)
local Game=require(script.Parent.RTSAdminGame131)
local Roles={Moderator=1,Admin=2,Owner=3}
local rates,bans,frozen,audit,announced,recovered={},{},{},{},{},{}
local locked=false
local function level(p)
 if game.CreatorType==Enum.CreatorType.User and p.UserId==game.CreatorId then return 3 end
 return Roles[Config.Admins[p.UserId]]or 0
end
local function role(n)return n==3 and"Owner"or n==2 and"Admin"or"Moderator"end
local function id(value)return typeof(value)=="number"and value==value and value%1==0 and math.abs(value)<1000000000000 and value or nil end
local reasons={Spam="Repeated spam",Disruptive="Disruptive behavior",Exploiting="Suspected exploiting",Maintenance="Private session maintenance"}
local function log(actor,action,target,detail)
 table.insert(audit,1,{At=os.time(),Actor=actor.Name,Action=action,Target=target and target.Name or"",Detail=detail or""})
 while #audit>math.clamp(Config.MaxAuditEntries or 80,20,100)do table.remove(audit)end
end
local function snapshot(p)
 local list,blocked={},{}
 for _,v in Players:GetPlayers()do list[#list+1]={Id=v.UserId,Name=v.Name,DisplayName=v.DisplayName,Phase=v:GetAttribute("RTS_MatchPhase")or"Lobby",Queued=v:GetAttribute("RTS_Queued")==true,Profile=v:GetAttribute("RTS_ProfileStatus")or"Loading",Level=v:GetAttribute("RTS_Level")or 1,Rank=level(v),Match=Game.describe(v),Frozen=frozen[v.UserId]~=nil}end
 for userId,expires in bans do if expires>os.time()then blocked[#blocked+1]={UserId=userId,Expires=expires}else bans[userId]=nil end end
 table.sort(list,function(a,b)return a.Name:lower()<b.Name:lower()end)
 return {Ok=true,Role=role(level(p)),Rank=level(p),Players=list,Locked=locked,Audit=table.clone(audit),Bans=blocked,GameTools=level(p)>=2,Assisted=game.ReplicatedStorage.RTS:GetAttribute("RTS_AdminAssisted131")==true,BanSeconds=Config.SessionBanSeconds or 1800}
end
local function release(userId)
 local f=frozen[userId];frozen[userId]=nil
 if f and f.Root.Parent then f.Root.Anchored=f.WasAnchored end
end
local function handle(owner,caller,action,value)
 if caller~=owner or caller.Parent~=Players or level(caller)==0 then return {Ok=false,Message="Unavailable."}end
 if typeof(action)~="string"or #action>24 then return {Ok=false,Message="Invalid action."}end
 local now=os.clock()
 if now-(rates[caller.UserId]or -math.huge)<.5 then return {Ok=false,Message="Please wait."}end
 rates[caller.UserId]=now
 if action=="State"then return snapshot(caller)end
 local rank=level(caller);value=typeof(value)=="table"and value or{}
 local userId=id(value.UserId);local target=userId and Players:GetPlayerByUserId(userId)or nil
 local function fail(message)return {Ok=false,Message=message}end
 if Game.isAction(action)then
  local ok,message=Game.execute(caller,action,target or(not userId and caller or nil),value.Amount)
  if not ok then return fail(message)end
  log(caller,action,target or caller,tostring(value.Amount or message))
  local result=snapshot(caller);result.Message=message;return result
 elseif action=="LockServer"then
  if rank<2 or typeof(value.Locked)~="boolean"then return fail("Admin or Owner permission is required.")end
  locked=value.Locked;log(caller,locked and"Lock joins"or"Unlock joins");return snapshot(caller)
 elseif action=="Announce"then
  if rank<2 or typeof(value.Text)~="string"or #value.Text<1 or #value.Text>180 then return fail("Use a message of 1–180 characters.")end
  if now-(announced[caller.UserId]or -math.huge)<15 then return fail("Wait 15 seconds between announcements.")end
  announced[caller.UserId]=now
  local ok,filtered=pcall(function()return TextService:FilterStringAsync(value.Text,caller.UserId,Enum.TextFilterContext.PublicChat):GetNonChatStringForBroadcastAsync()end)
  if not ok or not filtered or filtered==""then return fail("Roblox text filtering is unavailable. Nothing was sent.")end
  if caller.Parent~=Players or level(caller)<2 then return fail("Unavailable.")end
  local events=game.ReplicatedStorage:FindFirstChild("RTS");events=events and events:FindFirstChild("Events")
  local notice=events and events:FindFirstChild("SystemNotice89")
  if not notice then return fail("The notification service is still connecting.")end
  notice:FireAllClients(filtered);log(caller,"Announcement",nil,filtered);return snapshot(caller)
 elseif action=="ClearSessionBan"then
  if rank<2 or not userId or not bans[userId]then return fail("No session ban for that user ID.")end
  bans[userId]=nil;log(caller,"Clear session ban",nil,tostring(userId));return snapshot(caller)
 elseif action=="RespawnSelf"then
  if now-(recovered[caller.UserId]or -math.huge)<30 then return fail("Wait 30 seconds between character recoveries.")end
  recovered[caller.UserId]=now
  log(caller,"Recover own character")
  task.spawn(function()pcall(function()caller:LoadCharacterAsync()end)end)
  return snapshot(caller)
 end
 if not target or target==caller or level(target)>=rank then return fail("Choose a connected player with a lower admin rank.")end
 if action=="Kick"or action=="SessionBan"then
  if not reasons[value.Reason]then return fail("Choose a moderation reason.")end
  if action=="SessionBan"and rank<2 then return fail("Admin permission is required for a session ban.")end
  if action=="SessionBan"then bans[target.UserId]=os.time()+math.clamp(Config.SessionBanSeconds or 1800,60,3600)end
  log(caller,action,target,reasons[value.Reason]);release(target.UserId)
  target:Kick("IRONVALE: "..reasons[value.Reason]..(action=="SessionBan"and". Temporarily blocked from rejoining this server."or"."))
 elseif action=="Freeze"then
  local root=target.Character and target.Character:FindFirstChild("HumanoidRootPart")
  if not root then return fail("That character is not loaded.")end
  if not frozen[target.UserId]then
   local f={Root=root,WasAnchored=root.Anchored};frozen[target.UserId]=f;root.Anchored=true
   task.delay(60,function()if frozen[target.UserId]==f then release(target.UserId)end end)
  end
  log(caller,"Freeze avatar (60s)",target)
 elseif action=="Unfreeze"then release(target.UserId);log(caller,"Unfreeze avatar",target)
 else return fail("Unknown action.")end
 return snapshot(caller)
end
local function connect(p)
 p.CharacterAdded:Connect(function()release(p.UserId)end)
 local expires=bans[p.UserId]
 if level(p)==0 and(expires and expires>os.time()or locked)then p:Kick(expires and expires>os.time()and"IRONVALE: This server is temporarily unavailable to you."or"IRONVALE: This server is not accepting new players.");return end
 if level(p)==0 then return end
 task.spawn(function()
  local gui=p:WaitForChild("PlayerGui",20);if not gui or p.Parent~=Players or level(p)==0 then return end
  if gui:FindFirstChild("IronvaleAdministration89")then return end
  local screen=Instance.new("ScreenGui");screen.Name="IronvaleAdministration89";screen.ResetOnSpawn=false;screen.DisplayOrder=95;screen.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
  local remote=Instance.new("RemoteFunction");remote.Name="Request";remote.Parent=screen
  remote.OnServerInvoke=function(caller,action,value)return handle(p,caller,action,value)end
  local client=ServerStorage:WaitForChild("RTSAdminClient89",20)
  if not client then screen:Destroy();return end
  local run=client:Clone();run.Enabled=true;run.Parent=screen;screen.Parent=gui
 end)
end
task.spawn(function()
 local events=game.ReplicatedStorage:WaitForChild("RTS"):WaitForChild("Events")
 local notice=events:FindFirstChild("SystemNotice89")or Instance.new("RemoteEvent");notice.Name="SystemNotice89";notice.Parent=events
end)
Players.PlayerAdded:Connect(connect)
Players.PlayerRemoving:Connect(function(p)release(p.UserId);rates[p.UserId]=nil;announced[p.UserId]=nil;recovered[p.UserId]=nil end)
for _,p in Players:GetPlayers()do connect(p)end
