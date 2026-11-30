-- Pass 197: clan actions (Events.ClanAction) and the clan tag above each player's head.
-- Create / Join / Leave / Mine. Names and tags pass Roblox text filtering; anything the filter changes is refused.
local Players=game:GetService("Players")
local TextService=game:GetService("TextService")
local RTS=game.ReplicatedStorage:WaitForChild("RTS")
local events=RTS:WaitForChild("Events")
local K=require(script.Parent:WaitForChild("RTSClans197"))
local clans=K.shared()

local remote=events:FindFirstChild("ClanAction")or Instance.new("RemoteFunction")
remote.Name="ClanAction";remote.Parent=events

local function filtered(text,userId)
 local ok,out=pcall(function()
  return TextService:FilterStringAsync(text,userId,Enum.TextFilterContext.PublicChat):GetNonChatStringForBroadcastAsync()
 end)
 return ok and out==text
end
local function nametag(player)
 local tag=player:GetAttribute("RTS_ClanTag")
 local head=player.Character and player.Character:FindFirstChild("Head")
 if not head then return end
 local gui=head:FindFirstChild("ClanTag197")
 if not tag then if gui then gui:Destroy()end;return end
 if not gui then
  gui=Instance.new("BillboardGui");gui.Name="ClanTag197";gui.Size=UDim2.fromOffset(90,22);gui.StudsOffset=Vector3.new(0,2.6,0);gui.MaxDistance=60;gui.AlwaysOnTop=false;gui.Parent=head
  local t=Instance.new("TextLabel");t.Name="Tag";t.Size=UDim2.fromScale(1,1);t.BackgroundTransparency=1;t.Font=Enum.Font.LuckiestGuy;t.TextScaled=true
  t.TextColor3=Color3.fromRGB(240,196,84);t.TextStrokeTransparency=.3;t.Parent=gui
 end
 gui.Tag.Text="["..tag.."]"
end
local function setTag(player,tag,name)
 player:SetAttribute("RTS_ClanTag",tag);player:SetAttribute("RTS_ClanName",name)
 nametag(player)
end
local function summary(c)
 return c and{Tag=c.Tag,Name=c.Name,Count=c.Count,Wins=c.Wins or 0,Max=K.MaxMembers}or nil
end

local last={}
remote.OnServerInvoke=function(player,action,a,b)
 local now=os.clock();if now-(last[player]or 0)<1 then return{Ok=false,Message="One moment…"}end;last[player]=now
 if action=="Mine"then
  local tag=player:GetAttribute("RTS_ClanTag")
  return{Ok=true,Clan=summary(tag and clans:clan(tag))}
 elseif action=="Create"then
  local tag,name=K.cleanTag(a),K.cleanName(b)
  if not tag then return{Ok=false,Message="Tags are 2 to 5 letters or digits."}end
  if not name then return{Ok=false,Message="Names are 3 to 24 letters, digits or spaces."}end
  if not filtered(tag,player.UserId)or not filtered(name,player.UserId)then return{Ok=false,Message="That name or tag is not allowed."}end
  local ok,msg,c=clans:create(player.UserId,tag,name)
  if ok then setTag(player,tag,name)end
  return{Ok=ok,Message=msg,Clan=summary(c)}
 elseif action=="Join"then
  local tag=K.cleanTag(a);if not tag then return{Ok=false,Message="Enter a clan tag."}end
  local ok,msg,c=clans:join(player.UserId,tag)
  if ok then setTag(player,tag,c.Name)end
  return{Ok=ok,Message=msg,Clan=summary(c)}
 elseif action=="Leave"then
  local ok,msg=clans:leave(player.UserId)
  if ok then setTag(player,nil,nil)end
  return{Ok=ok,Message=msg}
 end
 return{Ok=false,Message="Unknown clan action."}
end

local function joined(player)
 task.spawn(function()
  local tag=clans:tagOf(player.UserId)
  local c=tag and clans:clan(tag)
  if c and player.Parent then setTag(player,tag,c.Name)end
 end)
 player.CharacterAdded:Connect(function()task.wait(.5);nametag(player)end)
end
Players.PlayerAdded:Connect(joined)
for _,p in Players:GetPlayers()do joined(p)end
Players.PlayerRemoving:Connect(function(p)last[p]=nil end)
