-- Pass 189/190: free Season Pass. Shared rules (server + client). Season XP comes only from qualifying matches
-- (same rule as Royal Gold: active, at least 3 minutes) and the daily login claim. Stored in profile Data.Season.
-- Pass 190: every tier is a different kind of reward: Royal Gold, War Chests (random gold), Double-XP boosts,
-- titles (season medals -> RTSEarnedTitles), portrait crests and model skins (RTSCosmetics189).
local S={}
S.Current={Id="S1",Name="Season 1: Banners of Ironvale",Starts=1794960000,Ends=1799798400} -- 2026-11-18 .. 2027-01-13 UTC
S.XPPerTier=250
S.Tiers=30
S.XP={SoloWin=120,SoloLoss=70,MultiWin=200,MultiLoss=110,Daily=60}
-- Claimed uses string keys "t<n>" (DataStores reject sparse numeric tables)
-- Kinds: Gold | Chest {Min,Max} | Boost (matches of double Season XP) | Title (season medal id) | Crest | Skin
S.Rewards={
 {Gold=40},
 {Title="S1Levy"},
 {Boost=2},
 {Crest="BronzeRim"},
 {Gold=100},
 {Chest={Min=40,Max=120}},
 {Title="S1Shieldbearer"},
 {Crest="OakWreath"},
 {Boost=3},
 {Gold=150},
 {Chest={Min=60,Max=160}},
 {Title="S1Pathfinder"},
 {Crest="SilverRim"},
 {Boost=3},
 {Skin="SkeletonLegion"},
 {Gold=80},
 {Title="S1Wallbreaker"},
 {Crest="EmberCrown"},
 {Chest={Min=80,Max=200}},
 {Gold=200},
 {Boost=4},
 {Title="S1Warlord"},
 {Crest="RavenSigil"},
 {Gold=120},
 {Chest={Min=150,Max=350}},
 {Title="S1BoneCollector"},
 {Crest="GoldRim"},
 {Boost=5},
 {Gold=250},
 {Skin="Necropolis",Title="S1CryptLord",Crest="GraveCrown"},
}
-- medal ids used by season titles (granted into Progression.Badges on claim)
S.Medals={}
for t,r in ipairs(S.Rewards)do if r.Title then S.Medals[r.Title]=t end end

local function n(v)return typeof(v)=="number"and v==v and v~=math.huge and v~=-math.huge and math.floor(v)or nil end
function S.active(now)now=now or os.time();return now>=S.Current.Starts and now<S.Current.Ends end
function S.normalize(raw)
 raw=typeof(raw)=="table"and raw or{}
 local st={Id=S.Current.Id,XP=0,Claimed={},Boost=0}
 if raw.Id==S.Current.Id then
  st.XP=math.clamp(n(raw.XP)or 0,0,S.XPPerTier*S.Tiers)
  st.Boost=math.clamp(n(raw.Boost)or 0,0,100)
  if typeof(raw.Claimed)=="table"then for t=1,S.Tiers do if raw.Claimed["t"..t]==true then st.Claimed["t"..t]=true end end end
 end
 return st
end
function S.tier(state)return math.min(S.Tiers,math.floor(state.XP/S.XPPerTier))end
function S.addXP(state,amount,now)
 if not S.active(now)then return 0 end
 local before=state.XP
 state.XP=math.min(S.XPPerTier*S.Tiers,state.XP+math.max(0,math.floor(amount)))
 return state.XP-before
end
function S.matchXP(won,solo)
 if solo then return won and S.XP.SoloWin or S.XP.SoloLoss end
 return won and S.XP.MultiWin or S.XP.MultiLoss
end
-- match XP with a Double-XP boost applied (uses one charge). Returns xp, boosted
function S.matchXPBoosted(state,won,solo)
 local xp=S.matchXP(won,solo)
 if(state.Boost or 0)>0 then state.Boost-=1;return xp*2,true end
 return xp,false
end
-- grants one tier (or all unlocked unclaimed tiers when t==nil).
-- cosmetics = Data.Cosmetics, progression = Data.Progression, rng = optional Random for chests
function S.claim(state,cosmetics,progression,t,rng,now)
 local unlocked=S.tier(state)
 local list={}
 if t==nil then for i=1,unlocked do if not state.Claimed["t"..i]then list[#list+1]=i end end
 else
  t=n(t);if not t or t<1 or t>S.Tiers then return false,"Unknown tier."end
  if t>unlocked then return false,"Reach tier "..t.." first."end
  if state.Claimed["t"..t]then return false,"Already claimed."end
  list={t}
 end
 if #list==0 then return false,"Nothing to claim yet. Play matches to earn Season XP."end
 rng=rng or Random.new()
 local reward={Gold=0,Skins={},Titles={},Crests={},Boost=0,Chests={},Tiers=list}
 for _,i in ipairs(list)do
  local r=S.Rewards[i];state.Claimed["t"..i]=true
  if r.Skin then
   if cosmetics.Owned[r.Skin]then reward.Gold+=100 else cosmetics.Owned[r.Skin]=true;reward.Skins[#reward.Skins+1]=r.Skin end
  end
  if r.Crest then
   if cosmetics.Owned[r.Crest]then reward.Gold+=40 else cosmetics.Owned[r.Crest]=true;reward.Crests[#reward.Crests+1]=r.Crest end
  end
  if r.Title then
   progression.Badges=progression.Badges or{}
   if progression.Badges[r.Title]then reward.Gold+=40 else progression.Badges[r.Title]=math.max(1,math.floor(now or os.time()));reward.Titles[#reward.Titles+1]=r.Title end
  end
  if r.Boost then state.Boost=math.min(100,(state.Boost or 0)+r.Boost);reward.Boost+=r.Boost end
  if r.Chest then local g=rng:NextInteger(r.Chest.Min,r.Chest.Max);reward.Gold+=g;reward.Chests[#reward.Chests+1]=g end
  reward.Gold+=r.Gold or 0
 end
 progression.Gold=math.min(100000000,(progression.Gold or 0)+reward.Gold)
 progression.LifetimeGold=math.min(100000000,(progression.LifetimeGold or 0)+reward.Gold)
 return true,reward
end
function S.snapshot(state,now)
 now=now or os.time()
 local claimable=0;local tier=S.tier(state)
 for i=1,tier do if not state.Claimed["t"..i]then claimable+=1 end end
 return{Id=S.Current.Id,Name=S.Current.Name,XP=state.XP,Tier=tier,XPPerTier=S.XPPerTier,Tiers=S.Tiers,Claimed=table.clone(state.Claimed),
  Claimable=claimable,Active=S.active(now),EndsIn=math.max(0,S.Current.Ends-now),Boost=state.Boost or 0}
end
return S
