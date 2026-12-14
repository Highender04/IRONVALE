-- In-game feedback (Profile -> Send feedback). Text is filtered by TextService and stored in the DataStore
-- "IronvaleFeedback" under one key per UTC day; it is never shown to other players. Read it in Studio with
-- tools/check/read_feedback.lua. Limits: 400 characters, one note per 2 minutes, 5 per server visit.
local Players=game:GetService("Players")
local DataStoreService=game:GetService("DataStoreService")
local TextService=game:GetService("TextService")
local RTS=game.ReplicatedStorage:WaitForChild("RTS")
local events=RTS:WaitForChild("Events")
local MAX_LEN,GAP,PER_VISIT,PER_DAY_KEY=400,120,5,300
local remote=events:FindFirstChild("SendFeedback")or Instance.new("RemoteFunction")
remote.Name="SendFeedback";remote.Parent=events
local okStore,store=pcall(function()return DataStoreService:GetDataStore("IronvaleFeedback")end)
local last,count={},{}
Players.PlayerRemoving:Connect(function(p)last[p]=nil;count[p]=nil end)
local function clean(text)
 if typeof(text)~="string"then return nil end
 text=text:gsub("[%c]"," "):gsub("%s+"," "):match("^%s*(.-)%s*$")
 if #text<3 then return nil end
 return text:sub(1,MAX_LEN)
end
remote.OnServerInvoke=function(p,text)
 text=clean(text)
 if not text then return {Ok=false,Message="Write a few words first."}end
 local now=os.time()
 if last[p]and now-last[p]<GAP then return {Ok=false,Message="Thanks! You can send another note in a minute or two."}end
 if(count[p]or 0)>=PER_VISIT then return {Ok=false,Message="Thanks for all the notes! That's the limit for this visit."}end
 if not okStore then return {Ok=false,Message="Feedback is offline right now. Please try later."}end
 local okF,filtered=pcall(function()return TextService:FilterStringAsync(text,p.UserId):GetNonChatStringForBroadcastAsync()end)
 if not okF then return {Ok=false,Message="Couldn't send that right now. Please try again."}end
 last[p]=now;count[p]=(count[p]or 0)+1
 local entry={u=p.UserId,t=now,m=filtered,v=game.PlaceVersion,mode=p:GetAttribute("RTS_MatchPhase")}
 local okS=pcall(function()
  store:UpdateAsync("day:"..(now//86400),function(list)
   list=typeof(list)=="table"and list or{}
   if #list>=PER_DAY_KEY then table.remove(list,1)end
   table.insert(list,entry);return list
  end)
 end)
 if not okS then last[p]=nil;count[p]-=1;return {Ok=false,Message="Couldn't save that right now. Please try again."}end
 return {Ok=true,Message="Thank you! The developer reads every note."}
end
