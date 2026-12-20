-- Pass 216: live systems on the server. Badges, friend co-play bonus, group reward, rating nudge, weekly live siege,
-- featured mode, daily Royal Gold deals, Royal Patron rewards and the weekly clan goal. Everything is decided here;
-- RTSLiveOps216.server (remote LiveOps216) and RTSProfileService call in. Player state is Data.Live216 (normalize).
-- Nothing here touches battles. No paid random items: the clan chest is a free gameplay reward.
local Players=game:GetService("Players")
local BadgeService=game:GetService("BadgeService")
local RunService=game:GetService("RunService")
local RTS=game.ReplicatedStorage:WaitForChild("RTS")
local O=require(RTS:WaitForChild("RTSLiveOps216"))
local Cosmetics=require(RTS:WaitForChild("RTSCosmetics189"))
local Store=require(RTS:WaitForChild("RTSStore190"))
local Pets=require(RTS:WaitForChild("RTSPets"))
local Sieges=require(RTS:WaitForChild("RTSSieges"))
local MatchModes=require(RTS:WaitForChild("RTSMatchModes86"))
local Config=require(script.Parent.RTSLiveConfig216)
local Clans=require(script.Parent.RTSClans197)
local L={}

-- OWNER: create these badges in the Creator Hub and paste the ids (0 = badge off).
L.Badges={FirstWin=224439470057817,TenMatches=3081816965811955,ChapterComplete=1312210948544143,StoryComplete=1322570152257870,FirstLiveSiege=431201566804600,ClanWin=0} -- ClanWin: not created yet (5 free badges a day)
-- OWNER: the IRONVALE Roblox group id (0 = no group reward).
L.GroupId=0

local function int(v,lo,hi,def)return typeof(v)=="number"and v==v and math.clamp(math.floor(v),lo,hi)or def end
function L.normalize(raw)
 raw=typeof(raw)=="table"and raw or{}
 local b={};if typeof(raw.Badges)=="table"then for k in L.Badges do if raw.Badges[k]==true then b[k]=true end end end
 return {Badges=b,GroupRewarded=raw.GroupRewarded==true,RatingAsked=raw.RatingAsked==true,StarterBought=raw.StarterBought==true,
  FirstMatchAt=int(raw.FirstMatchAt,0,2^31,0),SiegeDay=int(raw.SiegeDay,-1,2^31,-1),PatronDay=int(raw.PatronDay,-1,2^31,-1),
  ClanWeek=int(raw.ClanWeek,-1,2^31,-1),ClanTag=Clans.cleanTag(raw.ClanTag)or"",ClanClaimed=int(raw.ClanClaimed,-1,2^31,-1),
  LastJoin=int(raw.LastJoin,0,2^31,0),NewsSeen=typeof(raw.NewsSeen)=="string"and raw.NewsSeen:sub(1,40)or""}
end

-- live config, clamped to sane ranges
function L.siegeTimes()return int(Config.get("WeeklySiegeWeekday"),1,7,7),int(Config.get("WeeklySiegeHourUTC"),0,23,18),int(Config.get("WeeklySiegeMinutes"),10,600,60)end
function L.siegeLive(now)
 if not Config.get("WeeklySiegeEnabled")then return false end
 return O.siegeLive(now,L.siegeTimes())
end
function L.featured(now)return Config.get("FeaturedModeEnabled")and O.featuredMode(now)or nil end
function L.dealCount()return Config.get("ShopRotationEnabled")and int(Config.get("ShopRotationSize"),1,8,4)or 0 end
function L.clanTarget()return int(Config.get("ClanGoalTarget"),100,1000000,3000)end
function L.isPatron(p)return p:GetAttribute("RTS_Patron216")==true end

-- Roblox friends on this server, cached at join so match results never wait on a web call.
local friends={} -- [userId][otherUserId]=true
local function link(a,b)
 local ok,yes=pcall(function()return a:IsFriendsWith(b.UserId)end)
 if ok and yes and a.Parent==Players and b.Parent==Players then
  friends[a.UserId]=friends[a.UserId]or{};friends[b.UserId]=friends[b.UserId]or{}
  friends[a.UserId][b.UserId]=true;friends[b.UserId][a.UserId]=true
 end
end
Players.PlayerAdded:Connect(function(p)for _,o in Players:GetPlayers()do if o~=p then task.spawn(link,p,o)end end end)
Players.PlayerRemoving:Connect(function(p)friends[p.UserId]=nil;for _,f in friends do f[p.UserId]=nil end end)
local function inMatch(p)local phase=p:GetAttribute("RTS_MatchPhase");return phase~=nil and phase~="Lobby"end
function L.coPlay(p)
 local mine=friends[p.UserId];if not mine then return false end
 for id in mine do local o=Players:GetPlayerByUserId(id);if o and inMatch(o)then return true end end
 return false
end

-- Season XP multiplier for one qualified match, and the reasons (shown in the reward).
function L.seasonMultiplier(p,mode,now)
 local mult,why=1,{}
 local bonus=math.clamp(tonumber(Config.get("CoPlayXPBonus"))or 0,0,2)
 if bonus>0 and L.coPlay(p)then mult+=bonus;why[#why+1]="Friend bonus"end
 if L.isPatron(p)then mult+=O.PatronXPBonus;why[#why+1]="Royal Patron"end
 if mode and mode==L.featured(now)then mult*=math.clamp(tonumber(Config.get("FeaturedModeXPMultiplier"))or 1,1,5);why[#why+1]="Featured mode"end
 return mult,why
end

function L.award(p,live,key)
 local id=L.Badges[key]
 if not id or id<=0 or live.Badges[key]or RunService:IsStudio()then return end
 live.Badges[key]=true -- saved with the profile; cleared again if Roblox refuses
 task.spawn(function()
  local ok,res=pcall(function()return BadgeService:AwardBadge(p.UserId,id)end)
  if not ok or res~=true then
   local owns=pcall(function()res=BadgeService:UserHasBadgeAsync(p.UserId,id)end)
   if not(owns and res==true)then live.Badges[key]=nil end
  end
 end)
end

local function gold(d,n)local g=d.Progression;g.Gold=math.min(100000000,(g.Gold or 0)+n);g.LifetimeGold=math.min(100000000,(g.LifetimeGold or 0)+n)end
local function note(p,text)if p.Parent==Players then p:SetAttribute("RTS_LiveNote216",text)end end

-- RTSProfileService:addMatch, after the counters moved. qualified = a real match (3+ minutes, enough actions).
function L.afterMatch(p,d,won,mode,qualified,now)
 local live=d.Live216
 if qualified and live.FirstMatchAt==0 then live.FirstMatchAt=now end
 if d.Wins>=1 then L.award(p,live,"FirstWin")end
 if d.Matches>=10 then L.award(p,live,"TenMatches")end
 local tag=Clans.cleanTag(p:GetAttribute("RTS_ClanTag"))
 if won and tag and not MatchModes.hasBots(mode)then L.award(p,live,"ClanWin")end
 if won and Config.get("RatingPromptEnabled")and not live.RatingAsked then p:SetAttribute("RTS_RatingNudge216",true)end
 if qualified and tag and Config.get("ClanGoalEnabled")then
  local week=O.week(now);live.ClanWeek=week;live.ClanTag=tag
  local uid=tostring(p.UserId);local xp=won and O.ClanWinXP or O.ClanLossXP
  task.spawn(function()
   Clans.shared():update("clan_"..tag,function(old)
    if typeof(old)~="table"or typeof(old.Members)~="table"or not old.Members[uid]then return nil end
    local g=old.Goal;if typeof(g)~="table"or g.Week~=week then g={Week=week,XP=0}end
    g.XP=math.min((tonumber(g.XP)or 0)+xp,1000000);old.Goal=g;return old
   end)
  end)
 end
end

-- RTSProfileService:completeChapter, after a first-time chapter win.
function L.chapterDone(p,d,allWon)
 L.award(p,d.Live216,"ChapterComplete")
 if allWon then L.award(p,d.Live216,"StoryComplete")end
end

-- RTSProfileService:recordSiege. The week's siege finished while Siege Night is live: crest the first time,
-- Royal Gold once per window. Returns true when the profile changed.
function L.siegeFinished(p,d,id,now)
 local live,s=L.siegeLive(now)
 if not live or not Sieges.isOpen(id,now)then return false end
 local key=O.day(s)
 if d.Live216.SiegeDay==key then return false end
 d.Live216.SiegeDay=key;gold(d,O.SiegeGold)
 local crest=not d.Cosmetics.Owned[O.SiegeCrest];d.Cosmetics.Owned[O.SiegeCrest]=true
 L.award(p,d.Live216,"FirstLiveSiege")
 note(p,"Siege Night: +"..O.SiegeGold.." Royal Gold"..(crest and" and the Siege Night crest!"or"!"))
 return true
end

-- Player research 2026-12: a player back after ReturnerDays gets ReturnerGold, and everyone sees the current
-- "What's new" note (live config WhatsNewId + WhatsNew) once. Returns true when the profile changed.
function L.welcome(p,d,now)
 local s=d.Live216;local away=s.LastJoin>0 and now-s.LastJoin or 0
 s.LastJoin=now
 local days=int(Config.get("ReturnerDays"),1,365,7)
 if away>=days*O.Day then
  local g=int(Config.get("ReturnerGold"),0,10000,150)
  if g>0 then gold(d,g)end
  task.delay(6,function()if p.Parent==Players then note(p,string.format("Welcome back, commander. You were away %d days: +%d Royal Gold.",away//O.Day,g))end end)
 end
 local id,text=Config.get("WhatsNewId"),Config.get("WhatsNew")
 if typeof(id)=="string"and id~=""and typeof(text)=="string"and text~=""and s.NewsSeen~=id:sub(1,40)then
  s.NewsSeen=id:sub(1,40)
  task.delay(12,function()if p.Parent==Players then note(p,"What's new: "..text:sub(1,240))end end)
 end
 return true
end
-- Profile ready (RTSProfileService:load): returner welcome, then the one-time group reward.
function L.onReady(p,d)
 local changed=L.welcome(p,d,os.time())
 if L.GroupId<=0 or d.Live216.GroupRewarded then return changed end
 local ok,yes=pcall(function()return p:IsInGroup(L.GroupId)end)
 if not(ok and yes)then return changed end
 d.Live216.GroupRewarded=true;gold(d,O.GroupGold)
 note(p,"Thanks for joining the IRONVALE group: +"..O.GroupGold.." Royal Gold!")
 return true
end

-- Remote actions. Each returns ok, message, changed (true when the profile must be saved).
function L.buyDeal(p,d,id,now)
 local n=L.dealCount()
 if n==0 or typeof(id)~="string"or not O.isDeal(O.day(now),n,id)then return false,"That deal has ended."end
 local skin=Cosmetics.ById[id]
 if d.Cosmetics.Owned[id]then return false,"You already own this skin."end
 local price=O.dealPrice(skin);local g=d.Progression.Gold or 0
 if g<price then return false,"You need "..(price-g).." more Royal Gold."end
 d.Progression.Gold=g-price;d.Cosmetics.Owned[id]=true
 return true,skin.Name.." unlocked for "..price.." Royal Gold. Equip it in Skins.",true
end
function L.claimPatron(p,d,now)
 if not L.isPatron(p)then return false,"Become a Royal Patron to claim daily Royal Gold."end
 local day=O.day(now);local changed=not d.Cosmetics.Owned[O.PatronCrest]
 d.Cosmetics.Owned[O.PatronCrest]=true
 if d.Live216.PatronDay==day then return changed,changed and"Royal Patron crest unlocked."or"Already claimed today. Come back tomorrow.",changed end
 d.Live216.PatronDay=day;gold(d,O.PatronDailyGold)
 return true,"+"..O.PatronDailyGold.." Royal Gold. Thank you, Patron!",true
end
function L.clanStatus(p,d,now)
 local tag=Clans.cleanTag(p:GetAttribute("RTS_ClanTag"))
 if not tag or not Config.get("ClanGoalEnabled")then return nil end
 local week=O.week(now);local c=Clans.shared():clan(tag)
 local g=typeof(c)=="table"and typeof(c.Goal)=="table"and c.Goal.Week==week and c.Goal or{XP=0}
 local member=typeof(c)=="table"and typeof(c.Members)=="table"and c.Members[tostring(p.UserId)]==true
 local played=d.Live216.ClanWeek==week and d.Live216.ClanTag==tag
 local target=L.clanTarget();local xp=tonumber(g.XP)or 0
 return {Tag=tag,XP=math.min(xp,target),Target=target,Played=played,Claimed=d.Live216.ClanClaimed==week,
  Claimable=member and played and xp>=target and d.Live216.ClanClaimed~=week,SecondsLeft=Sieges.secondsLeft(now)}
end
function L.claimClan(p,d,now)
 local s=L.clanStatus(p,d,now)
 if not s then return false,"Join a clan to work on the weekly clan goal."end
 if s.Claimed then return false,"Already claimed this week."end
 if not s.Played then return false,"Finish a match this week to share the clan chest."end
 if not s.Claimable then return false,"The clan bar is not full yet."end
 d.Live216.ClanClaimed=O.week(now);gold(d,O.ClanChestGold)
 d.Pets=d.Pets or Pets.normalize(nil);local got=Pets.addChests(d.Pets,O.ClanChestPets)
 return true,"Clan chest: +"..O.ClanChestGold.." Royal Gold"..(got>0 and" and a Pet Chest!"or"!"),true
end
function L.state(p,d,now)
 local w,h,m=L.siegeTimes();local live,s,e=O.siegeLive(now,w,h,m)
 local deals={}
 for _,id in O.dealsFor(O.day(now),L.dealCount())do local sk=Cosmetics.ById[id]
  deals[#deals+1]={Id=id,Name=sk.Name,Rarity=sk.Rarity,Target=sk.Target,Was=sk.Price,Price=O.dealPrice(sk),Owned=d.Cosmetics.Owned[id]==true}end
 local siege=Sieges.current(now);local featured=L.featured(now)
 return {Now=now,
  Siege=Config.get("WeeklySiegeEnabled")and{Live=live,Start=s,End=e,Name=siege and siege.Title or"",Gold=O.SiegeGold,Done=d.Live216.SiegeDay==O.day(s)}or nil,
  Featured=featured and{Mode=featured,Label=MatchModes.label(featured),Multiplier=Config.get("FeaturedModeXPMultiplier")}or nil,
  Deals=deals,DealsEnd=(O.day(now)+1)*O.Day,
  Clan=L.clanStatus(p,d,now),
  Starter=O.starterOpen(d.Live216.FirstMatchAt,now,d.Live216.StarterBought)and Store.StarterPack.Id>0 and{Id=Store.StarterPack.Id,Price=Store.StarterPack.Price,Blurb=Store.StarterPack.Blurb,Until=d.Live216.FirstMatchAt+O.StarterHours*3600}or nil,
  Patron=Store.Patron.Id~=""and{Id=Store.Patron.Id,Price=Store.Patron.Price,Blurb=Store.Patron.Blurb,Active=L.isPatron(p),ClaimReady=L.isPatron(p)and d.Live216.PatronDay~=O.day(now)}or nil,
  Rating=p:GetAttribute("RTS_RatingNudge216")==true and not d.Live216.RatingAsked}
end

function L.test()
 assert(O.test())
 local n=L.normalize({Badges={FirstWin=true,Bogus=true},FirstMatchAt=12.7,ClanTag="ab<",SiegeDay=0/0})
 assert(n.Badges.FirstWin and not n.Badges.Bogus and n.FirstMatchAt==12 and n.ClanTag==""and n.SiegeDay==-1)
 local d={Progression={Gold=1000},Cosmetics={Owned={}},Live216=L.normalize(nil)}
 local fake={GetAttribute=function()return nil end,SetAttribute=function()end}
 local now=20800*O.Day+12*3600;local id=O.dealsFor(O.day(now),L.dealCount())[1]
 local ok,_,changed=L.buyDeal(fake,d,id,now);assert(ok and changed and d.Cosmetics.Owned[id]and d.Progression.Gold==1000-O.dealPrice(Cosmetics.ById[id]))
 assert(not L.buyDeal(fake,d,id,now)and not L.buyDeal(fake,d,"PlainCrest",now)and not L.buyDeal(fake,d,{},now))
 assert(not L.claimPatron(fake,d,now)and not L.claimClan(fake,d,now))
 return true
end
return L
