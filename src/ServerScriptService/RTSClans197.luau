-- Pass 197: clans. A clan has a 2-5 character tag (letters and digits, unique) and a 3-24 character name, both
-- passed through Roblox text filtering. Clans are open: anyone can join by tag while there is room. One clan per
-- player; the owner leaving hands the clan to another member, the last member leaving disbands it.
-- Storage (one DataStore): "clan_<TAG>" = clan record, "user_<id>" = the player's tag. Without DataStore access
-- (an unpublished place in Studio) everything lives in memory. Clan names are cached for leaderboard rows.
local DataStoreService=game:GetService("DataStoreService")
local K={};K.__index=K
K.MaxMembers=30
K.Names={} -- tag -> name, shared with RTSLeaderboards (module is required once per server)

function K.cleanTag(tag)
 if typeof(tag)~="string"then return nil end
 tag=string.upper(tag:gsub("%s",""))
 if #tag<2 or #tag>5 or tag:find("[^A-Z0-9]")then return nil end
 return tag
end
function K.cleanName(name)
 if typeof(name)~="string"then return nil end
 name=name:gsub("^%s+",""):gsub("%s+$",""):gsub("%s+"," ")
 if #name<3 or #name>24 or name:find("[^%w %-'&]")then return nil end
 return name
end
function K.new(store)
 local self=setmetatable({Mem={},Store=store},K)
 if not store then
  local ok,s=pcall(function()return DataStoreService:GetDataStore("RTS_Clans_v1")end)
  if ok then self.Store=s end
 end
 return self
end
-- update(key, fn): atomic read-modify-write; memory when the DataStore is unavailable
function K:update(key,fn)
 if self.Store then
  local ok,res=pcall(function()return self.Store:UpdateAsync(key,fn)end)
  if ok then return res end
  self.Store=nil -- no DataStore (Studio): memory from now on
 end
 local v=fn(self.Mem[key]);if v~=nil then self.Mem[key]=v end;return self.Mem[key]
end
function K:get(key)
 if self.Store then
  local ok,res=pcall(function()return self.Store:GetAsync(key)end)
  if ok then return res end
  self.Store=nil
 end
 return self.Mem[key]
end
local shared
function K.shared()shared=shared or K.new();return shared end -- one instance per server (clan service + match results)
function K:tagOf(userId)local t=self:get("user_"..userId);return t~=""and t or nil end -- "" = left a clan
function K:clan(tag)
 local c=tag and self:get("clan_"..tag)
 if c then K.Names[tag]=c.Name end
 return c
end
-- Returns ok, message, clan
function K:create(userId,tag,name)
 if self:tagOf(userId)then return false,"Leave your clan first."end
 local made
 local c=self:update("clan_"..tag,function(old)
  if old then return nil end
  made={Tag=tag,Name=name,Owner=userId,Members={[tostring(userId)]=true},Count=1,Wins=0,Created=os.time()};return made
 end)
 if not made then return false,"That tag is taken. Try another."end
 self:update("user_"..userId,function()return tag end)
 K.Names[tag]=name
 return true,"Clan ["..tag.."] "..name.." founded!",c
end
function K:join(userId,tag)
 if self:tagOf(userId)then return false,"Leave your clan first."end
 local why
 local c=self:update("clan_"..tag,function(old)
  if not old then why="No clan has that tag.";return nil end
  if old.Count>=K.MaxMembers then why="That clan is full.";return nil end
  old.Members[tostring(userId)]=true;old.Count+=1;return old
 end)
 if why or not c then return false,why or"Could not join."end
 self:update("user_"..userId,function()return tag end)
 K.Names[tag]=c.Name
 return true,"You joined ["..tag.."] "..c.Name.."!",c
end
function K:leave(userId)
 local tag=self:tagOf(userId);if not tag then return false,"You are not in a clan."end
 self:update("clan_"..tag,function(old)
  if not old then return nil end
  if old.Members[tostring(userId)]then old.Members[tostring(userId)]=nil;old.Count=math.max(0,old.Count-1)end
  if old.Owner==userId then old.Owner=tonumber((next(old.Members)))end -- hand over to another member (nil when empty)
  return old
 end)
 self:update("user_"..userId,function()return""end)
 return true,"You left ["..tag.."]."
end
function K:addWin(tag)
 if not tag then return end
 self:update("clan_"..tag,function(old)if not old then return nil end;old.Wins=(old.Wins or 0)+1;return old end)
end

function K.test()
 local k=setmetatable({Mem={}},K)
 assert(K.cleanTag(" ab1 ")=="AB1"and K.cleanTag("a")==nil and K.cleanTag("TOOLONG")==nil and K.cleanTag("A!")==nil)
 assert(K.cleanName("  Iron   Wolves ")=="Iron Wolves"and K.cleanName("ab")==nil and K.cleanName("bad<name>")==nil)
 assert(k:create(1,"WOLF","Iron Wolves")and not k:create(2,"WOLF","Other"))
 assert(not k:create(1,"BEAR","Second clan")) -- one clan per player
 assert(k:join(2,"WOLF")and not k:join(3,"NONE"))
 assert(k:clan("WOLF").Count==2 and k:tagOf(2)=="WOLF")
 k:addWin("WOLF");assert(k:clan("WOLF").Wins==1)
 assert(k:leave(1)and k:clan("WOLF").Owner==2 and k:clan("WOLF").Count==1 and k:tagOf(1)==nil)
 assert(k:join(1,"WOLF")and k:tagOf(1)=="WOLF") -- a player who left can join again
 return "RTSClans197: 9/9 checks passed"
end
return K
