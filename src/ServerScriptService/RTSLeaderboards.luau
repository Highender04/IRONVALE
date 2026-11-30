-- Pass 210: lobby leaderboards. Global boards in OrderedDataStores: the best score on each siege challenge and
-- multiplayer wins. Reads are cached (one DataStore read per board per minute for the whole server); writes keep
-- the higher value. Without DataStore access (an unpublished place in Studio) the boards live in memory.
local DataStoreService=game:GetService("DataStoreService")
local Players=game:GetService("Players")
local Sieges=require(game.ReplicatedStorage.RTS.RTSSieges)
local L={};L.__index=L
L.Boards={{Id="Wins",Title="Most multiplayer wins",Unit="wins"}}
for _,d in Sieges.SurvivalMaps do table.insert(L.Boards,{Id="Survival_"..d.Id,Title="Survival · "..d.Title,Unit="waves",Survival=d.Id})end -- pass 198
table.insert(L.Boards,{Id="ClanWins",Title="Top clans",Unit="wins",Clan=true}) -- pass 197: keys are clan tags
for _,f in require(game.ReplicatedStorage.RTS.RTSRanked193).Formats do table.insert(L.Boards,{Id="Ranked_"..f,Title="Ranked "..f,Unit="rating",Ranked=f})end -- pass 193
for _,s in Sieges.List do table.insert(L.Boards,1,{Id="Siege_"..s.Id,Title="Beat This Siege · "..s.Title,Unit="points",Siege=s.Id})end
L.TTL=60
function L.new()
 local self=setmetatable({Stores={},Memory={},Cache={},Names={}},L)
 for _,b in L.Boards do
  local ok,store=pcall(function()return DataStoreService:GetOrderedDataStore("RTS_LB_"..b.Id.."_v1")end)
  if ok then self.Stores[b.Id]=store end
  self.Memory[b.Id]={}
 end
 return self
end
-- Keeps the higher of the stored and the new value (scores), or adds to it (add=true: wins).
function L:submit(board,userId,value,add)
 if typeof(userId)~="number"or userId<=0 or typeof(value)~="number"or value~=value then return end
 value=math.floor(value);local mem=self.Memory[board];if not mem then return end
 local key=tostring(userId)
 mem[key]=add and(mem[key]or 0)+value or math.max(mem[key]or 0,value)
 local store=self.Stores[board]
 if store then task.spawn(function()
  local ok=pcall(function()store:UpdateAsync(key,function(old)old=tonumber(old)or 0;local new=add and old+value or math.max(old,value);return new~=old and new or nil end)end)
  if not ok then self.Stores[board]=nil end -- no DataStore (Studio): memory from now on
 end)end
 self.Cache[board]=nil
end
-- pass 193: ratings go up and down, so a ranked board stores the exact current value
function L:set(board,userId,value)
 if typeof(userId)~="number"or userId<=0 or typeof(value)~="number"or value~=value then return end
 value=math.max(0,math.floor(value));local mem=self.Memory[board];if not mem then return end
 mem[tostring(userId)]=value
 local store=self.Stores[board]
 if store then task.spawn(function()
  local ok=pcall(function()store:SetAsync(tostring(userId),value)end)
  if not ok then self.Stores[board]=nil end
 end)end
 self.Cache[board]=nil
end
-- pass 197: a clan win (keys are clan tags, not user ids)
function L:addClanWin(tag)
 if typeof(tag)~="string"or not tag:match("^[A-Z0-9]+$")then return end
 local mem=self.Memory.ClanWins;if not mem then return end
 mem[tag]=(mem[tag]or 0)+1
 local store=self.Stores.ClanWins
 if store then task.spawn(function()
  local ok=pcall(function()store:IncrementAsync(tag,1)end)
  if not ok then self.Stores.ClanWins=nil end
 end)end
 self.Cache.ClanWins=nil
end
function L:name(userId)
 local p=Players:GetPlayerByUserId(userId);if p then return p.DisplayName end
 if self.Names[userId]then return self.Names[userId]end
 local ok,n=pcall(function()return Players:GetNameFromUserIdAsync(userId)end)
 self.Names[userId]=ok and n or("Commander "..userId);return self.Names[userId]
end
function L:top(board,n)
 local hit=self.Cache[board];if hit and os.clock()-hit.At<L.TTL then return hit.Rows end
 local raw={}
 local store=self.Stores[board]
 local ok=store and pcall(function()
  for _,e in store:GetSortedAsync(false,n or 10):GetCurrentPage()do raw[#raw+1]={UserId=tonumber(e.key),Key=e.key,Score=e.value}end
 end)
 if not ok then
  raw={};for k,v in self.Memory[board]or{}do raw[#raw+1]={UserId=tonumber(k),Key=k,Score=v}end
  table.sort(raw,function(a,b)return a.Score>b.Score end)
 end
 local rows={}
 local clan=board=="ClanWins"
 for i=1,math.min(n or 10,#raw)do local r=raw[i]
  if clan then local mod=script.Parent:FindFirstChild("RTSClans197");local names=mod and require(mod).Names or{};rows[#rows+1]={Rank=i,Name="["..r.Key.."] "..(names[r.Key]or""),Score=r.Score}
  elseif r.UserId then rows[#rows+1]={Rank=i,UserId=r.UserId,Name=self:name(r.UserId),Score=r.Score}end
 end
 self.Cache[board]={At=os.clock(),Rows=rows}
 return rows
end
-- Everything the lobby shows: every board's top ten.
function L:snapshot()
 local out={}
 for _,b in L.Boards do out[#out+1]={Id=b.Id,Title=b.Title,Unit=b.Unit,Siege=b.Siege,Ranked=b.Ranked,Rows=self:top(b.Id,10)}end
 return out
end
function L.test()
 local lb=setmetatable({Stores={},Memory={Wins={},Siege_T1={}},Cache={},Names={[1]="A",[2]="B"}},L)
 lb:submit("Siege_T1",1,500);lb:submit("Siege_T1",1,300);lb:submit("Siege_T1",2,900)
 lb:submit("Wins",1,1,true);lb:submit("Wins",1,1,true);lb:submit("Wins",-5,1,true)
 local t=lb:top("Siege_T1",10);assert(#t==2 and t[1].Name=="B"and t[1].Score==900 and t[2].Score==500)
 assert(lb:top("Wins",10)[1].Score==2 and #lb:top("Wins",10)==1)
 lb.Memory.Ranked_1v1={};lb:set("Ranked_1v1",1,1100);lb:set("Ranked_1v1",1,1050);lb:set("Ranked_1v1",2,1200)
 local r=lb:top("Ranked_1v1",10);assert(r[1].Score==1200 and r[2].Score==1050) -- set lowers a rating too
 lb.Memory.ClanWins={};lb:addClanWin("WOLF");lb:addClanWin("WOLF");lb:addClanWin("BEAR");lb:addClanWin("bad tag")
 local c=lb:top("ClanWins",10);assert(#c==2 and c[1].Name:sub(1,6)=="[WOLF]"and c[1].Score==2)
 return "RTSLeaderboards: 4/4 checks passed"
end
return L
