-- Server-only, session-locked profiles. Studio uses a separate data store.
local FirstMatch = require(script.Parent.RTSFirstMatch149)
local Players=game:GetService("Players")
local DataStoreService=game:GetService("DataStoreService")
local HttpService=game:GetService("HttpService")
local RunService=game:GetService("RunService")
local Avatar=require(game.ReplicatedStorage.RTS.Constants).Avatar
local MatchModes=require(game.ReplicatedStorage.RTS.RTSMatchModes86)
local Challenges=require(script.Parent.RTSChallengeRules)
local Titles=require(game.ReplicatedStorage.RTS.RTSEarnedTitles)
local Progression=require(game.ReplicatedStorage.RTS.RTSProgressionRules87)
local Appearance=require(game.ReplicatedStorage.RTS.RTSProfileAppearance88)
local Cosmetics=require(game.ReplicatedStorage.RTS.RTSCosmetics189)
local Season=require(game.ReplicatedStorage.RTS.RTSSeason189)
local Referral=require(game.ReplicatedStorage.RTS.RTSReferral190)
local Campaign=require(game.ReplicatedStorage.RTS.RTSCampaign)
local Sieges=require(game.ReplicatedStorage.RTS.RTSSieges)
local Ranked=require(game.ReplicatedStorage.RTS.RTSRanked193) -- pass 193
local Codes=require(script.Parent.RTSRedeemCodes211) -- pass 211
local Pets=require(game.ReplicatedStorage.RTS.RTSPets) -- pets: chests, one equipped pet, one small match perk
local Analytics=game:GetService("AnalyticsService")
local Live=require(script.Parent.RTSLive216) -- pass 216: badges, co-play, live siege, clan goal
local ProfileService={}
ProfileService.__index=ProfileService
local QOL=require(game.ReplicatedStorage.RTS.RTSQOLRules115)
-- ProfileService:request rate gates: actions in one group share a 0.35 s gate; unknown actions share "Other".
local RATE_GROUPS={UnlockPlaystyle="Unlock",RedeemCode="Code",ClaimDaily="Claim",ClaimSeason="Claim",BuySkin="Buy",BuyPetChest="Buy",
 OpenPetChest="Chest",EquipSkin="Equip",EquipSkinType="Equip",EquipPet="Pet",FeatureMedal="Profile",Appearance="Appearance",Settings="Settings",
 Title="Profile",Banner="Profile"}
local DEFAULT_SETTINGS={QOLIdleBuilderKey="Period",QOLIdleArmyKey="Comma",QOLProductionKey="F2",QOLShowPaths=true,MusicVolume=0.35,SfxVolume=0.65,Quality="Balanced",CameraMode="Follow",ShowTutorial=true,VisualGuideSeen132=false,Tutorial="",TutorialStep=0,AvatarSpeed=18,ReducedMotion=false,HideOtherPets=false}
local BANNERS={{Name="Royal Blue",XP=0},{Name="King's Gold",XP=200},{Name="War Banner",XP=500},{Name="Forest Guard",XP=1000}}
local function copy(value)
	if typeof(value)~="table" then return value end
	local result={};for k,v in pairs(value) do result[k]=copy(v) end;return result
end
local function defaults()
	return {Schema=3,Wins=0,Losses=0,Matches=0,XP=0,Banner="Royal Blue",Settings=copy(DEFAULT_SETTINGS),RecentRounds={},Challenges=Challenges.normalize(nil,os.time()),Progression=Progression.normalize(nil,nil,os.time()),Appearance=Appearance.normalize(nil),Cosmetics=Cosmetics.normalize(nil),Season=Season.normalize(nil),Referral=Referral.normalize(nil),Campaign={},Sieges={},Ranked={},Live216=Live.normalize(nil)}
end
local function normalize(raw)
	local d=defaults()
	if typeof(raw)=="table" then
		for _,key in ipairs({"Wins","Losses","Matches","XP"}) do
			local v=raw[key];if typeof(v)=="number" and v==v then d[key]=math.clamp(math.floor(v),0,100000000) end
		end
		for _,b in ipairs(BANNERS) do if raw.Banner==b.Name and d.XP>=b.XP then d.Banner=b.Name end end
		if typeof(raw.Settings)=="table" then
			for k,v in pairs(raw.Settings) do if DEFAULT_SETTINGS[k]~=nil then d.Settings[k]=v end end
		end
		if typeof(raw.RecentRounds)=="table" then for i=math.max(1,#raw.RecentRounds-19),#raw.RecentRounds do
			if typeof(raw.RecentRounds[i])=="string" then table.insert(d.RecentRounds,raw.RecentRounds[i]) end
		end end
	end
 d.Challenges=Challenges.normalize(typeof(raw)=="table"and raw.Challenges,os.time())
 d.Progression=Progression.normalize(typeof(raw)=="table"and raw.Progression,d,os.time())
 d.Challenges.Title=Titles.equipped(d.Challenges.Title,d.Challenges,d.Progression).Id
 d.Appearance=Appearance.normalize(typeof(raw)=="table"and raw.Appearance)
 d.Cosmetics=Cosmetics.normalize(typeof(raw)=="table"and raw.Cosmetics)
 d.Season=Season.normalize(typeof(raw)=="table"and raw.Season)
 d.Referral=Referral.normalize(typeof(raw)=="table"and raw.Referral) -- friend referrals (RTSReferralService)
 d.Campaign=Campaign.normalize(typeof(raw)=="table"and raw.Campaign)
 d.Codes=Codes.normalize(typeof(raw)=="table"and raw.Codes) -- pass 211: redeemed codes
 d.Pets=Pets.normalize(typeof(raw)=="table"and raw.Pets)
 -- pass 210: best score per siege challenge (RTSSieges); only known ids, whole numbers
 d.Sieges={};if typeof(raw)=="table"and typeof(raw.Sieges)=="table"then for id,v in raw.Sieges do if Sieges.ById[id]and typeof(v)=="number"and v==v then d.Sieges[id]=math.clamp(math.floor(v),0,1000000)end end end
 d.Ranked=Ranked.normalize(typeof(raw)=="table"and raw.Ranked or nil) -- pass 193: ranked ratings per format
 d.Live216=Live.normalize(typeof(raw)=="table"and raw.Live216 or nil)
 -- lifetime funnel flags (RTSFirstMatch149.sessionStarted / firstWin)
 local f=typeof(raw)=="table"and typeof(raw.Funnel)=="table"and raw.Funnel or{}
 d.Funnel={FirstSeen=typeof(f.FirstSeen)=="number"and f.FirstSeen==f.FirstSeen and math.max(0,math.floor(f.FirstSeen))or 0,Second=f.Second==true,FirstWin=f.FirstWin==true or d.Wins>0}
 if Campaign.allWon(d.Campaign)then d.Cosmetics.Owned[Campaign.RewardSkin]=true end -- pass 201: story King skin, also for earlier winners
 d.Receipts={} -- pass 190: processed Robux purchase ids (last 60)
 if typeof(raw)=="table"and typeof(raw.Receipts)=="table"then for i=math.max(1,#raw.Receipts-59),#raw.Receipts do if typeof(raw.Receipts[i])=="string"then table.insert(d.Receipts,raw.Receipts[i])end end end
	for _,key in ipairs({"MusicVolume","SfxVolume"}) do local v=d.Settings[key];d.Settings[key]=typeof(v)=="number" and v==v and math.clamp(v,0,1) or DEFAULT_SETTINGS[key] end
	if d.Settings.Quality~="Low" and d.Settings.Quality~="Balanced" and d.Settings.Quality~="High" then d.Settings.Quality="Balanced" end
	d.Settings.CameraMode="Follow" -- Migrate older strategy-camera preferences.
	d.Settings.ShowTutorial=d.Settings.ShowTutorial~=false
 d.Settings.VisualGuideSeen132=d.Settings.VisualGuideSeen132==true
 d.Settings.Tutorial=(d.Settings.Tutorial=="Skipped"or d.Settings.Tutorial=="Done")and d.Settings.Tutorial or""
 local step=d.Settings.TutorialStep;d.Settings.TutorialStep=typeof(step)=="number"and step==step and math.clamp(math.floor(step),0,8)or 0
 d.Settings.ReducedMotion=d.Settings.ReducedMotion==true
 if not QOL.validBindings(d.Settings)then for k,v in QOL.Bindings do d.Settings[k]=v end end
 d.Settings.QOLShowPaths=d.Settings.QOLShowPaths~=false
 local speed=d.Settings.AvatarSpeed;d.Settings.AvatarSpeed=typeof(speed)=="number"and speed==speed and math.clamp(math.floor(speed+.5),Avatar.MinWalkSpeed,Avatar.MaxWalkSpeed)or 18
	return d
end
local function remote(folder,name,class)
	local r=folder:FindFirstChild(name)
	if not r then r=Instance.new(class);r.Name=name;r.Parent=folder end
	assert(r:IsA(class),"Wrong profile remote class")
	return r
end

function ProfileService.new(options)
	local self=setmetatable({Profiles={},Rates={},Session=HttpService:GenerateGUID(false),RTS=options.RTS,KeyPrefix=options.KeyPrefix or "player_",BeforeClose=options.BeforeClose},ProfileService)
 if RunService:IsStudio()then
  -- pass189 Studio-only test hook: finish the current round through the normal addMatch path
  local hook=game.ServerStorage:FindFirstChild("RTSProfileTest189")or Instance.new("BindableFunction")
  hook.Name="RTSProfileTest189";hook.Parent=game.ServerStorage
  hook.OnInvoke=function(action,userId,won,mode)
   local p=Players:GetPlayerByUserId(userId);if not p then return "no player"end
   if action=="Finish"then local r=self.ChallengeRounds[p.UserId];if not r then return "no round"end;self:addMatch(p,won==true,mode or"Singleplayer",r.Key,true);return self:snapshot(p)end
   if action=="Snapshot"then return self:snapshot(p)end
   if action=="SeasonXP"then local pr=self.Profiles[p.UserId];if not pr then return "no profile"end;pr.Data.Season=pr.Data.Season or Season.normalize(nil);Season.addXP(pr.Data.Season,tonumber(won)or 0,self.Now());pr.Revision=(pr.Revision or 0)+1;self:publish(p);return self:snapshot(p)end
  end
 end

	self.Store=options.Store
 if not self.Store then
  local ok,store=pcall(DataStoreService.GetDataStore,DataStoreService,RunService:IsStudio() and "RTS_Profiles_Studio_v1" or "RTS_Profiles_v1")
  if ok then self.Store=store
  elseif RunService:IsStudio()then
   -- An unpublished local copy has no DataStore access: keep profiles in memory for this session only.
   warn("RTSProfileService: DataStore unavailable in Studio, using an in-memory profile store ("..tostring(store)..")")
   local rows={}
   self.Store={UpdateAsync=function(_,key,fn)local v=fn(rows[key]);if v~=nil then rows[key]=v end;return rows[key]end}
  else error(store)end
 end
	local events=self.RTS:WaitForChild("Events")
 self.ChallengeRounds={};self.Now=options.Now or os.time;self.Clock=options.Clock or os.clock
 self.PublicRates={}
 self.Changed=remote(events,"ProfileChanged","RemoteEvent")
 self.PublicGet=remote(events,"GetPublicProfile87","RemoteFunction")
 self.PublicGet.OnServerInvoke=function(p,id)return self:publicProfile(p,id)end
	self.Get=remote(events,"GetProfile","RemoteFunction")
	self.Action=remote(events,"ProfileAction","RemoteFunction")
	self.Get.OnServerInvoke=function(p) return self:snapshot(p) end
	self.Action.OnServerInvoke=function(p,action,value) return self:request(p,action,value) end
 self.Referral=require(script.Parent.RTSReferralService).new(self)
	Players.PlayerAdded:Connect(function(p) self:bindTitle(p);task.spawn(function() self:load(p) end) end)
	Players.PlayerRemoving:Connect(function(p)
		local profile=self.Profiles[p.UserId]
		if profile then
   profile.Closing=true
   if not profile.Loaded and profile.Status~="Loading"then profile.Released=true
   else task.delay(0.1,function()if self.Profiles[p.UserId]==profile then self:save(p,true)end end)end
  end
		self.Rates[p.UserId]=nil;self.ChallengeRounds[p.UserId]=nil;self.PublicRates[p.UserId]=nil
	end)
	for _,p in ipairs(Players:GetPlayers()) do self:bindTitle(p);task.spawn(function() self:load(p) end) end
	task.spawn(function()
		while true do task.wait(30);self:savePending(false)end
	end)
	game:BindToClose(function()
		self:savePending(true)
		local deadline=os.clock()+25;local retryAt=os.clock()+5
  repeat
   local pending=false
   for _,profile in pairs(self.Profiles)do if not profile.Released and(profile.Loaded or profile.Status=="Loading")then pending=true;break end end
   if not pending then break end
   if os.clock()>=retryAt then self:savePending(true);retryAt=os.clock()+5 end
   task.wait(.1)
  until os.clock()>deadline
	end)
	ProfileService.Current=self
	return self
end

function ProfileService:snapshot(p)
	local profile=self.Profiles[p.UserId]
	local d=profile and profile.Data or defaults()
 if Challenges.ensure(d.Challenges,self.Now())and profile then profile.Revision=(profile.Revision or 0)+1 end
 local orders=Challenges.snapshot(d.Challenges,self.Now(),d.Progression)
 local banners={}
	for _,b in ipairs(BANNERS) do table.insert(banners,{Name=b.Name,RequiredXP=b.XP,Unlocked=d.XP>=b.XP}) end
	return {UserId=p.UserId,DisplayName=p.DisplayName,Appearance=copy(d.Appearance),Status=profile and profile.Status or "Loading",Wins=d.Wins,Losses=d.Losses,Matches=d.Matches,XP=d.XP,Level=1+math.floor(d.XP/200),Banner=d.Banner,Settings=copy(d.Settings),Banners=banners,Challenges=orders,Title=orders.Title,TitleId=orders.TitleId,ChallengeReward=profile and copy(profile.LastChallengeReward)or nil,Progression=Progression.snapshot(d.Progression,profile and profile.PendingPurchase and profile.PendingPurchase.Id),ProgressionReward=profile and copy(profile.LastProgressionReward)or nil,Cosmetics=Cosmetics.snapshot(d.Cosmetics or Cosmetics.normalize(nil),self.Now()),Season=Season.snapshot(d.Season or Season.normalize(nil),self.Now()),Referral=Referral.snapshot(d.Referral or Referral.normalize(nil)),Campaign=copy(d.Campaign or{}),Sieges=copy(d.Sieges or{}),Ranked=copy(d.Ranked or{}),Pets=Pets.snapshot(d.Pets or Pets.normalize(nil))}
end

function ProfileService:publish(p)
	if p.Parent~=Players then return end
	local state=self:snapshot(p)
	p:SetAttribute("RTS_ProfileStatus",state.Status)
 p:SetAttribute("RTS_VisualGuideSeen132",state.Settings.VisualGuideSeen132==true)
 p:SetAttribute("RTS_Tutorial",state.Settings.Tutorial or"");p:SetAttribute("RTS_TutorialStep",state.Settings.TutorialStep or 0)
 p:SetAttribute("RTS_RoyalGold",state.Progression.Gold)
 p:SetAttribute("RTS_SkinUnits189",state.Cosmetics.Equipped.Units);p:SetAttribute("RTS_Crest190",state.Cosmetics.Equipped.Crest);p:SetAttribute("RTS_Effect190",state.Cosmetics.Equipped.Effect);p:SetAttribute("RTS_SkinBuildings189",state.Cosmetics.Equipped.Buildings)
 do local d=self.Profiles[p.UserId]and self.Profiles[p.UserId].Data;p:SetAttribute("RTS_SkinTypes190",d and d.Cosmetics and Cosmetics.encodeTypes(d.Cosmetics)or"")end
 p:SetAttribute("RTS_DailyReady189",state.Cosmetics.Daily.Available==true)
 -- read by RTSKingPerks/RTSServer for the pet perk and by clients to show the pet; changes only in the lobby (EquipPet)
 p:SetAttribute("RTS_Pet",state.Pets.Equipped or"");p:SetAttribute("RTS_HideOtherPets",state.Settings.HideOtherPets==true)
 p:SetAttribute("RTS_FeaturedMedals",HttpService:JSONEncode(state.Progression.Featured))
 local phase=p:GetAttribute("RTS_MatchPhase")or"Lobby"
 if p:GetAttribute("RTS_Queued")~=true and(phase=="Lobby"or phase=="Results")then p:SetAttribute("RTS_LobbyPerk",state.Progression.Selected)end
	p:SetAttribute("RTS_Wins",state.Wins);p:SetAttribute("RTS_Losses",state.Losses);p:SetAttribute("RTS_Matches",state.Matches)
 FirstMatch.open(p, not game:GetService("RunService"):IsStudio() and game.PrivateServerId~="" and game.PrivateServerOwnerId==0)
	p:SetAttribute("RTS_CommanderTitle",state.Title);p:SetAttribute(Titles.Attribute,state.TitleId);p:SetAttribute("RTS_Renown",state.Challenges.Renown)
 self:decorateTitle(p)
	p:SetAttribute("RTS_XP",state.XP);p:SetAttribute("RTS_Level",state.Level);p:SetAttribute("RTS_BannerTheme",state.Banner)
 for key in QOL.Bindings do p:SetAttribute("RTS_"..key,state.Settings[key])end
 p:SetAttribute("RTS_QOLShowPaths",state.Settings.QOLShowPaths)
	p:SetAttribute("RTS_AvatarWalkSpeed",state.Settings.AvatarSpeed)
 local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
 if h and h.WalkSpeed>0 then h.WalkSpeed=state.Settings.AvatarSpeed end
 self.Changed:FireClient(p,state)
end

function ProfileService:load(p)
 local previous=self.Profiles[p.UserId]
 if previous then
  if not previous.Closing and not previous.Released then return end
  p:SetAttribute("RTS_ProfileStatus","Loading")
  local deadline=os.clock()+20
  while not previous.Released and p.Parent==Players and os.clock()<deadline do task.wait(.1)end
  if p.Parent~=Players then return end
  if not previous.Released then p:Kick("Your previous session is still saving. Please rejoin in a moment.");return end
  if self.Profiles[p.UserId]and self.Profiles[p.UserId]~=previous then return end
  self.Profiles[p.UserId]=nil
 end
	local profile={Data=defaults(),Status="Loading",Loaded=false,Saving=false,Closing=false,Player=p}
	self.Profiles[p.UserId]=profile;self:publish(p)
	local key=self.KeyPrefix..p.UserId
	local succeeded,locked=false,false
	-- another server can still hold the session (a quick rejoin, a teleport, a crash): wait for it, the lock
	-- expires within 120 s. Giving up early left the player "Locked" with every menu button disabled.
	local lockDeadline=os.clock()+130;local attempt=0
	while true do
		attempt+=1;locked=false
		local ok,value=pcall(function()
			return self.Store:UpdateAsync(key,function(previous)
				previous=typeof(previous)=="table" and previous or {}
				local session=previous.Session
				if typeof(session)=="table" and session.Id~=self.Session and (session.Expires or 0)>os.time() then locked=true;return nil end
				local d=normalize(previous.Data or previous);d.Session={Id=self.Session,Expires=os.time()+120}
				return {Data=d,Session=d.Session,Schema=3},p.UserId>0 and {p.UserId} or nil
			end)
		end)
		if ok and value and value.Session and value.Session.Id==self.Session then
			profile.Data=normalize(value.Data);profile.Loaded=true;profile.Status="Ready";succeeded=true
			FirstMatch.sessionStarted(p,profile.Data.Funnel,os.time());break
		end
		if not ok then profile.LastError=tostring(value) end
		if profile.Closing or p.Parent~=Players then break end
		if locked and os.clock()<lockDeadline then task.wait(3)
		elseif attempt<3 then task.wait(attempt*2)
		else break end
	end
	if not succeeded then
		profile.Status=locked and "Locked" or "Guest"
		-- Unloaded defaults are never written over existing saved data.
		warn("[RTS PROFILE] "..p.Name.." uses temporary progress: "..tostring(profile.LastError or "session lock"))
	end
	self:publish(p)
 if succeeded and self.Referral and not profile.Closing then task.spawn(self.Referral.onReady,self.Referral,p)end
 if succeeded then task.spawn(function()if Live.onReady(p,profile.Data)and self.Profiles[p.UserId]==profile and not profile.Released then profile.Revision=(profile.Revision or 0)+1;self:publish(p)end end)end
	if profile.Closing then
  if profile.Loaded then self:save(p,true)else profile.Released=true end
 end
end

-- Retry retained closing profiles too; disconnected players are absent from Players:GetPlayers().
function ProfileService:savePending(release)
 for id,profile in pairs(self.Profiles)do
  if profile.Released and profile.Player and profile.Player.Parent~=Players then self.Profiles[id]=nil;continue end
  if release then
   profile.Closing=true
   if not profile.Loaded and profile.Status~="Loading"then profile.Released=true end
  end
  if profile.Player and profile.Loaded and not profile.Released and not profile.Saving then
   task.spawn(function()if self.Profiles[id]==profile then self:save(profile.Player,release or profile.Closing==true)end end)
  end
 end
end
function ProfileService:prepareClose(p,profile)
 profile.Closing=true
 if profile.ClosePrepared then return true end
 profile.ClosePrepared=true
 if self.BeforeClose then
  local ok,why=pcall(self.BeforeClose,p)
  if not ok then profile.ClosePrepared=false;profile.LastError="Departure finalization failed: "..tostring(why);profile.Status="SaveRetry";warn("[RTS PROFILE] "..profile.LastError);return false end
 end
 return true
end
function ProfileService:save(p,release)
 local profile=self.Profiles[p.UserId]
 if not profile then return false end
 if profile.Released then return true end
 if not profile.Loaded then return false end
 if release and not self:prepareClose(p,profile)then return false end
 if profile.Saving then
  local deadline=os.clock()+12
  while profile.Saving and os.clock()<deadline do task.wait(.1)end
  return profile.Released or(not release and not profile.Saving and profile.LastSaveOk==true)
 end
 profile.Saving=true;profile.LastSaveOk=false
 local saved=false
 -- A closing request arriving during an autosave is serviced by this same writer.
 -- A dirty snapshot is flushed again before surrendering the session lease.
 for pass=1,4 do
  -- A close can arrive while an autosave yields. Finalize before that writer releases the lease too.
  if profile.Closing and not self:prepareClose(p,profile)then saved=false;break end
  local revision=profile.Revision or 0
  local payload=copy(profile.Data);local releaseSession=profile.Closing==true
  saved=false
  for attempt=1,3 do
   local ok,value=pcall(function()
    return self.Store:UpdateAsync(self.KeyPrefix..p.UserId,function(previous)
     if typeof(previous)~="table"or typeof(previous.Session)~="table"or previous.Session.Id~=self.Session then return nil end
     local session=not releaseSession and{Id=self.Session,Expires=os.time()+120}or nil
     return {Schema=3,Data=payload,Session=session},p.UserId>0 and{p.UserId}or nil
    end)
   end)
   if ok and value then saved=true;break end
   if ok and value==nil then profile.LastError="Session ownership lost";profile.Loaded=false;profile.Released=true;break end
   profile.LastError=tostring(value)
   if attempt<3 then task.wait(attempt)end
  end
  if not saved then break end
  profile.SavedRevision=revision
  if profile.PendingPurchase and revision>=profile.PendingPurchase.Revision then profile.PendingPurchase=nil end
  if releaseSession then profile.Released=true;break end
  if revision==(profile.Revision or 0)and not profile.Closing then break end
 end
 profile.Saving=false;profile.LastSaveOk=saved
 if saved then profile.Status="Ready"
 else profile.Status=profile.Released and"Locked"or"SaveRetry";warn("[RTS PROFILE] Save pending: "..tostring(profile.LastError))end
 self:publish(p)
 return saved and(not release or profile.Released)
end

-- Release our lease before another server loads it; reacquire on failed travel.
function ProfileService:prepareTravel(p)
 local profile=self.Profiles[p.UserId]
 if not profile or profile.Status=="Loading"or profile.Status=="Locked"then return false end
 if profile.Closing and profile.Released then return true end
 if not profile.Loaded then profile.Closing=true;profile.Released=true;return true end
 local ok=self:save(p,true)
 if not ok and not profile.Released and not profile.Saving then profile.Closing=false;profile.ClosePrepared=false end
 return ok
end

function ProfileService:addMatch(p,won,mode,roundKey,allowChallengeCompletion)
 if game.ReplicatedStorage.RTS:GetAttribute("RTS_AdminAssisted131")==true then
  self.ChallengeRounds[p.UserId]=nil
  local profile=self.Profiles[p.UserId]
  if profile then profile.LastProgressionReward={Round=roundKey,Gold=0,Medals={},At=self.Now(),Reason="Admin-assisted playtest: no match progression."};self:publish(p)end
  return
 end
	local profile=self.Profiles[p.UserId]
	-- PlayerRemoving closes the profile before match elimination records its result.
 if not profile or profile.Released then return end
	local d=profile.Data
	if table.find(d.RecentRounds,roundKey) then return end
	table.insert(d.RecentRounds,roundKey);while #d.RecentRounds>20 do table.remove(d.RecentRounds,1) end
	profile.Revision=(profile.Revision or 0)+1
 local round=self.ChallengeRounds[p.UserId]
 local qualified=allowChallengeCompletion~=false and round and round.Key==roundKey and self.Clock()-round.Started>=Challenges.Definitions.MinimumMatchSeconds and round.Actions>=Challenges.Definitions.MinimumActions
 if allowChallengeCompletion~=false then self:finishChallenges(p,roundKey)end
 if qualified then
  local gold,medals=Progression.match(d.Progression,won,MatchModes.hasBots(mode),round.Metrics,self.Now(),{Mode=MatchModes.battlefield(mode),Seconds=self.Clock()-round.Started,Playstyle=round.Playstyle})
  profile.LastProgressionReward={Round=roundKey,Gold=gold,Medals=medals,At=self.Now()}
  d.Season=d.Season or Season.normalize(nil)
  local sxp,boosted=Season.matchXPBoosted(d.Season,won,MatchModes.hasBots(mode))
  local mult,why=Live.seasonMultiplier(p,mode,self.Now());sxp=math.floor(sxp*mult+.5);profile.LastProgressionReward.SeasonBonus=#why>0 and table.concat(why," + ")or nil
  profile.LastProgressionReward.SeasonXP=Season.addXP(d.Season,sxp,self.Now());profile.LastProgressionReward.SeasonBoosted=boosted
  d.Pets=d.Pets or Pets.normalize(nil)
  if Random.new():NextNumber()<(won and Pets.WinChestChance or Pets.LossChestChance)then profile.LastProgressionReward.PetChest=Pets.addChests(d.Pets,1)end
  if self.Referral then self.Referral:matchQualified(p)end
 else d.Progression.Stats.CurrentStreak=0;profile.LastProgressionReward={Round=roundKey,Gold=0,Medals={},At=self.Now(),Reason="Finish an active match lasting at least three minutes. Leaving or surrendering grants no Royal Gold."}end
 if won and d.Wins==0 then FirstMatch.firstWin(p,d.Funnel,d.Matches)end
 d.Matches+=1;if won then d.Wins+=1 else d.Losses+=1 end
	d.XP+=MatchModes.hasBots(mode)and (won and 25 or 10) or (won and 75 or 35)
 Live.afterMatch(p,d,won,mode,qualified==true,self.Now())
	self:publish(p)
	if not profile.Closing then task.spawn(function() self:save(p,false) end)end
end

-- Story mode: may this player start the chapter (earlier chapters won)?
function ProfileService:campaignUnlocked(p,id)
 local profile=self.Profiles[p.UserId]
 return profile~=nil and Campaign.unlocked(profile.Data.Campaign or{},id)
end
-- Records a chapter win. The first win pays the chapter's Royal Gold; the final chapter grants its title.
-- Returns a message for the player, or nil when there is nothing new.
function ProfileService:completeChapter(p,id)
 local profile=self.Profiles[p.UserId];local chapter=Campaign.ById[id]
 if not profile or profile.Released or not chapter then return nil end
 local d=profile.Data;d.Campaign=d.Campaign or{}
 if not Campaign.complete(d.Campaign,id)then return nil end
 local g=d.Progression
 g.Gold=math.min(100000000,(g.Gold or 0)+chapter.Reward);g.LifetimeGold=math.min(100000000,(g.LifetimeGold or 0)+chapter.Reward)
 if chapter.Final then g.Badges=g.Badges or{};g.Badges[Campaign.FinalTitle]=g.Badges[Campaign.FinalTitle]or math.max(1,math.floor(self.Now()))end
 local hero=Campaign.allWon(d.Campaign)and d.Cosmetics and not d.Cosmetics.Owned[Campaign.RewardSkin]
 if hero then d.Cosmetics.Owned[Campaign.RewardSkin]=true end
 Live.chapterDone(p,d,Campaign.allWon(d.Campaign))
 profile.Revision=(profile.Revision or 0)+1
 self:publish(p)
 if not profile.Closing then task.spawn(function()self:save(p,false)end)end
 return string.format("Chapter %d complete: %s! +%d Royal Gold%s%s",chapter.Number,chapter.Title,chapter.Reward,chapter.Final and" and the title 'Hero of Ironvale'. The war is won."or". The next chapter is unlocked.",
  hero and" New King skin unlocked: Hero of Ironvale. Equip it in your Skin Locker."or"")
end

-- pass 193: ranked ratings. ranked() reads a player's entry for a format (default 1000, 0-0); setRanked stores a result.
function ProfileService:ranked(p,format)
 local profile=self.Profiles[p.UserId]
 return Ranked.entry(profile and profile.Data.Ranked,format)
end
function ProfileService:setRanked(p,format,rating,won)
 local profile=self.Profiles[p.UserId]
 if not profile or profile.Released or not Ranked.isRanked(format)then return nil end
 local d=profile.Data;d.Ranked=d.Ranked or{}
 local e=Ranked.entry(d.Ranked,format)
 d.Ranked[format]={R=math.max(0,math.floor(rating)),W=e.W+(won and 1 or 0),L=e.L+(won and 0 or 1)}
 profile.Revision=(profile.Revision or 0)+1
 self:publish(p)
 if not profile.Closing then task.spawn(function()self:save(p,false)end)end
 return d.Ranked[format]
end
-- pass 210: a finished siege. Keeps the best score; returns best, whether this run set it.
function ProfileService:recordSiege(p,id,score)
 local profile=self.Profiles[p.UserId]
 if not profile or profile.Released or not Sieges.ById[id]then return score,false end
 local d=profile.Data;d.Sieges=d.Sieges or{}
 local old=d.Sieges[id]or 0
 local live=Live.siegeFinished(p,d,id,self.Now()) -- pass 216: Siege Night reward
 if score<=old then
  if live then profile.Revision=(profile.Revision or 0)+1;self:publish(p);if not profile.Closing then task.spawn(function()self:save(p,false)end)end end
  return old,false
 end
 d.Sieges[id]=math.floor(score);profile.Revision=(profile.Revision or 0)+1
 self:publish(p)
 if not profile.Closing then task.spawn(function()self:save(p,false)end)end
 return d.Sieges[id],true
end

-- One stored chest earned in a match (map events): kind "Pet" (default) or "Royal". Returns how many were added (0 when the profile is not loaded).
function ProfileService:addPetChest(p,kind)
 local profile=self.Profiles[p.UserId]
 if not profile or profile.Released then return 0 end
 local got=Pets.addChests(profile.Data.Pets,1,kind)
 profile.Revision=(profile.Revision or 0)+1
 self:publish(p)
 if not profile.Closing then task.spawn(function()self:save(p,false)end)end
 return got
end

-- Royal Gold earned in a match (map events). Returns how much was added (0 when the profile is not loaded).
function ProfileService:addGold(p,amount)
 local profile=self.Profiles[p.UserId]
 if not profile or profile.Released then return 0 end
 local g=profile.Data.Progression;local before=g.Gold or 0
 g.Gold=math.min(100000000,before+math.max(0,math.floor(amount)))
 g.LifetimeGold=math.min(100000000,(g.LifetimeGold or 0)+(g.Gold-before))
 profile.Revision=(profile.Revision or 0)+1
 self:publish(p)
 if not profile.Closing then task.spawn(function()self:save(p,false)end)end
 return g.Gold-before
end

-- pass 211: redeem codes; the server owns the list and the once-per-player check
function ProfileService:redeemCode(p,value)
 local profile=self.Profiles[p.UserId];local d=profile.Data
 if (profile.CodeFails or 0)>=Codes.MaxFails then return {Ok=false,Message="Too many wrong codes. Rejoin to try again.",Profile=self:snapshot(p)}end
 local reward,why=Codes.redeem(d.Codes,d.Progression,d.Cosmetics,value,self.Now())
 if not reward then
  if why~="You already used this code."then profile.CodeFails=(profile.CodeFails or 0)+1 end
  return {Ok=false,Message=why,Profile=self:snapshot(p)}
 end
 profile.Revision=(profile.Revision or 0)+1
 self:publish(p)
 task.spawn(function()self:save(p,false)end)
 pcall(Analytics.LogCustomEvent,Analytics,p,"Code_"..reward.Code,reward.Gold)
 return {Ok=true,Message="Code "..reward.Code.." redeemed: +"..reward.Gold.." Royal Gold!",Profile=self:snapshot(p)}
end
function ProfileService:request(p,action,value)
	local profile=self.Profiles[p.UserId]
	if not profile or profile.Closing or profile.Status=="Loading" or profile.Status=="Locked" then return {Ok=false,Message="Your profile is still loading.",Profile=self:snapshot(p)} end
	-- One gate per kind of action (equip a pet, then change a setting, both go through), plus a short shared gap against spam.
	local now=os.clock();local gates=self.Rates[p.UserId] or {};self.Rates[p.UserId]=gates
	local gate=typeof(action)=="string" and RATE_GROUPS[action] or "Other"
	if now-(gates[gate] or -math.huge)<0.35 or now-(gates.Any or -math.huge)<0.08 then return {Ok=false,Message="Please wait a moment."} end
	gates[gate]=now;gates.Any=now
	if profile.ProgressionBusy then return {Ok=false,Message="Your unlock is saving. Please wait.",Profile=self:snapshot(p)}end
 if action=="UnlockPlaystyle"then return self:unlockPlaystyle(p,value)
 elseif action=="RedeemCode"then return self:redeemCode(p,value)
 elseif action=="ClaimDaily"or action=="BuySkin"or action=="EquipSkin"or action=="EquipSkinType"or action=="ClaimSeason"or action=="OpenPetChest"or action=="BuyPetChest"or action=="EquipPet"then return self:cosmeticAction(p,action,value)
 elseif action=="FeatureMedal"then
  local ok,why=Progression.feature(profile.Data.Progression,value)
  if not ok then return {Ok=false,Message=why,Profile=self:snapshot(p)}end
 elseif action=="Appearance"then
  local appearance,why=Appearance.validate(value,profile.Data.Appearance)
  if not appearance then return {Ok=false,Message=why,Profile=self:snapshot(p)}end
  profile.Data.Appearance=appearance
 elseif action=="Settings" and typeof(value)=="table" then
		local candidate=copy(profile.Data);candidate.Settings=copy(profile.Data.Settings)
		for k,v in pairs(value) do
			if k=="MusicVolume" or k=="SfxVolume" then if typeof(v)~="number" or v~=v then return {Ok=false} end;candidate.Settings[k]=math.clamp(v,0,1)
			elseif k=="AvatarSpeed"then if typeof(v)~="number"or v~=v then return {Ok=false}end;candidate.Settings.AvatarSpeed=math.clamp(math.floor(v+.5),Avatar.MinWalkSpeed,Avatar.MaxWalkSpeed)
			elseif k=="Quality" then if v~="Low" and v~="Balanced" and v~="High" then return {Ok=false} end;candidate.Settings[k]=v
			elseif k=="CameraMode" then if v~="Overview" and v~="Follow" then return {Ok=false} end;candidate.Settings[k]="Follow"
   elseif QOL.Bindings[k]then if typeof(v)~="string"or not QOL.Keys[v]then return {Ok=false,Message="Choose an available shortcut."}end;candidate.Settings[k]=v
   elseif k=="QOLShowPaths"or k=="HideOtherPets"then if typeof(v)~="boolean"then return {Ok=false}end;candidate.Settings[k]=v
			elseif k=="ShowTutorial"or k=="ReducedMotion"or k=="VisualGuideSeen132"then if typeof(v)~="boolean"then return {Ok=false}end;candidate.Settings[k]=v
   elseif k=="Tutorial"then if v~=""and v~="Skipped"and v~="Done"then return {Ok=false}end;candidate.Settings[k]=v
   elseif k=="TutorialStep"then if typeof(v)~="number"or v~=v then return {Ok=false}end;candidate.Settings[k]=math.clamp(math.floor(v),0,8)
			else return {Ok=false} end
		end
  if not QOL.validBindings(candidate.Settings)then return {Ok=false,Message="Each action needs a different shortcut."}end
		profile.Data=normalize(candidate)
 elseif action=="Title" then
  local title=Titles.get(value)
  local data=profile.Data
  if not Titles.unlocked(title,data.Challenges,data.Progression)then
   return {Ok=false,Message=title and Titles.requirement(title) or "Unknown title.",Profile=self:snapshot(p)}
  end
  if data.Challenges.Title==title.Id then return {Ok=true,Profile=self:snapshot(p)}end
  data.Challenges.Title=title.Id
	elseif action=="Banner" and typeof(value)=="string" then
		local valid=false;for _,b in ipairs(BANNERS) do if b.Name==value and profile.Data.XP>=b.XP then valid=true end end
		if not valid then return {Ok=false,Message="Earn more experience to unlock this banner."} end
		profile.Data.Banner=value
	else return {Ok=false} end
	profile.Revision=(profile.Revision or 0)+1
 self:publish(p)
 if action=="Title"or action=="Appearance"or action=="FeatureMedal"or action=="Settings"and typeof(value)=="table"and(value.VisualGuideSeen132==true or value.Tutorial~=nil or value.TutorialStep~=nil)then task.spawn(function()self:save(p,false)end)end
	return {Ok=true,Profile=self:snapshot(p)}
end


-- Replace the Roblox overhead name only while the courtyard title is visible.
function ProfileService:decorateTitle(p)
 local character=p.Character
 local head=character and character:FindFirstChild("Head")
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 if not head or not humanoid then return end
 local board=head:FindFirstChild("IronvaleCommanderTitle")
 local id=p:GetAttribute(Titles.Attribute)
 local show=Titles.prefix(id)~="" and (p:GetAttribute("RTS_MatchPhase") or "Lobby")=="Lobby"
 if not show then
  if board and board.Enabled then
   board.Enabled=false
   local previous=board:GetAttribute("PreviousDisplayType")
   if previous and humanoid.DisplayDistanceType==Enum.HumanoidDisplayDistanceType.None then
    humanoid.DisplayDistanceType=Enum.HumanoidDisplayDistanceType[previous]
   end
  end
  return
 end
 if not board then
  board=Instance.new("BillboardGui")
  board.Name="IronvaleCommanderTitle";board.Enabled=false
  board.Size=UDim2.fromOffset(310,26);board.StudsOffsetWorldSpace=Vector3.new(0,2,0)
  board.MaxDistance=70;board.Parent=head
  local label=Instance.new("TextLabel")
  label.Name="Title";label.Size=UDim2.fromScale(1,1);label.BackgroundTransparency=1
  label.RichText=true;label.Font=Enum.Font.BuilderSansBold;label.TextSize=14
  label.TextColor3=Color3.fromRGB(245,242,231);label.TextStrokeTransparency=.35
  label.TextTruncate=Enum.TextTruncate.AtEnd;label.Parent=board
 end
 if not board.Enabled then board:SetAttribute("PreviousDisplayType",humanoid.DisplayDistanceType.Name) end
 board.Title.Text=Titles.name(id,p.DisplayName)
 humanoid.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
 board.Enabled=true
end
function ProfileService:bindTitle(p)
 local function characterAdded(character)
  task.spawn(function()
   local head=character:WaitForChild("Head",8)
   local humanoid=character:WaitForChild("Humanoid",8)
   if head and humanoid and p.Parent==Players and p.Character==character then self:decorateTitle(p)end
  end)
 end
 p.CharacterAdded:Connect(characterAdded)
 if p.Character then characterAdded(p.Character)end
 p:GetAttributeChangedSignal("RTS_MatchPhase"):Connect(function()self:decorateTitle(p)end)
end
function ProfileService:beginChallenges(participants,roundKey)
 self.ChallengeRounds={}
 for _,p in participants do if typeof(p)=="Instance"and p:IsA("Player")then
  self.ChallengeRounds[p.UserId]={Key=roundKey,Started=self.Clock(),Seen={},Actions=0,SeenCount=0,Ended=false,Metrics={},Playstyle=p:GetAttribute("RTS_LobbyPerk")or"WarDrums"}
 end end
end
function ProfileService:applyChallengeProgress(p,metric,amount)
 local profile=self.Profiles[p.UserId];if not profile or profile.Released then return end
 local delta=Challenges.advance(profile.Data.Challenges,metric,amount,self.Now())
 if not delta.Changed then return end
 profile.Revision=(profile.Revision or 0)+1
 profile.Data.XP=math.min(100000000,profile.Data.XP+delta.XP)
 local progression=profile.Data.Progression
 progression.Gold=math.min(100000000,progression.Gold+(delta.Gold or 0))
 progression.LifetimeGold=math.min(100000000,progression.LifetimeGold+(delta.Gold or 0))
 progression.Stats.LifetimeGold=progression.LifetimeGold
 progression.Stats.DailyOrders=profile.Data.Challenges.Completed
 progression.Stats.WeeklyCampaigns=profile.Data.Challenges.Campaigns
 for _,id in Progression.award(progression,self.Now())do if #progression.Featured<3 then progression.Featured[#progression.Featured+1]=id end end
 if delta.XP>0 or delta.Renown>0 or(delta.Gold or 0)>0 then
  local previous=profile.LastChallengeReward
  local round=self.ChallengeRounds[p.UserId];local key=round and round.Key or""
  local same=previous and previous.Round==key
  profile.LastChallengeReward={Round=key,XP=delta.XP+(same and previous.XP or 0),Renown=delta.Renown+(same and previous.Renown or 0),Gold=(delta.Gold or 0)+(same and previous.Gold or 0),At=self.Now(),Names=delta.Names}
  self:publish(p)
  if not profile.ChallengeSavePending then
   profile.ChallengeSavePending=true
   task.delay(2,function()
    profile.ChallengeSavePending=false
    if self.Profiles[p.UserId]==profile and not profile.Closing and not profile.Released then self:save(p,false)end
   end)
  end
 elseif not profile.ChallengePublishPending then
  profile.ChallengePublishPending=true
  task.delay(3,function()
   profile.ChallengePublishPending=false
   if self.Profiles[p.UserId]==profile and not profile.Closing and p.Parent==Players then self:publish(p)end
  end)
 end
end
function ProfileService:challengeEvent(p,metric,amount,token,activeAction,detail)
 if game.ReplicatedStorage.RTS:GetAttribute("RTS_AdminAssisted131")==true then return end
 if typeof(p)~="Instance"or not p:IsA("Player")or p.Parent~=Players or p:GetAttribute("RTS_MatchPhase")~="Playing"then return end
 local profile=self.Profiles[p.UserId];local round=self.ChallengeRounds[p.UserId]
 if not profile or profile.Closing or profile.Released or not round or round.Ended then return end
 if not({FarmsBuilt=true,TroopsTrained=true,ResearchCompleted=true,UnitsDefeated=true,CombatDamage=true,BuildingsDestroyed=true,UnitsLost=true})[metric]then return end
 if typeof(amount)~="number"or amount~=amount or amount<=0 or amount==math.huge then return end
 if typeof(token)~="string"or #token>180 then return end
 local key=metric..":"..token;local seen=round.Seen[key]
 if not seen and round.SeenCount<2048 then round.Seen[key]=true;round.SeenCount+=1;if activeAction~=false then round.Actions+=1 end
 elseif metric~="CombatDamage"then
  if not seen then round.Metrics.TrackingIncomplete=1 end
  return
 end
 if metric~="CombatDamage"then round.Metrics[metric]=math.min(100000000,(round.Metrics[metric]or 0)+1)end
 local function plus(key)round.Metrics[key]=math.min(100000000,(round.Metrics[key]or 0)+1)end
 if typeof(detail)=="table"then
  local kind=detail.UnitType
  if metric=="TroopsTrained"and typeof(kind)=="string"then
   if ({Swordsman=true,Spearman=true,Halberdier=true,Shieldman=true,Bandit=true})[kind]then plus("InfantryTrained")end
   if kind=="Spearman"or kind=="Halberdier"then plus("SpearsTrained")end
   if kind=="Knight"or kind=="LightCavalry"then plus("CavalryTrained")end
   if ({Bowman=true,Longbowman=true,Crossbowman=true})[kind]then plus("RangedTrained")end
   if ({Catapult=true,Trebuchet=true,Ballista=true,BatteringRam=true})[kind]then plus("SiegeTrained")end
   if kind=="Wizard"then plus("WizardsTrained")end
   if kind=="BeastTamer"then plus("TamersTrained")end
   if ({RiverScout=true,PatrolShip=true,ArrowGalley=true,FireBarge=true,Cruiser=true,Destroyer=true,Battleship=true})[kind]then plus("BoatsTrained")end
  elseif metric=="UnitsDefeated"then
   if detail.AttackerType=="Wizard"then plus("WizardKills")end
   if detail.TargetType=="King"then plus("KingsDefeated")end
   if detail.TargetType=="Gryphon"or detail.TargetType=="Wyvern"then plus("AirUnitsDefeated")end
   if(detail.AttackerType=="Spearman"or detail.AttackerType=="Halberdier")and({Knight=true,LightCavalry=true,MountedArcher=true})[detail.TargetType]then plus("CavalryKillsWithSpears")end
  elseif metric=="BuildingsDestroyed"and detail.TargetType=="Keep"then plus("KeepsDestroyed")end
 end
 self:applyChallengeProgress(p,metric,metric=="CombatDamage"and math.min(amount,100000)or 1)
end
function ProfileService:finishChallenges(p,roundKey)
 if game.ReplicatedStorage.RTS:GetAttribute("RTS_AdminAssisted131")==true then return false end
 local round=self.ChallengeRounds[p.UserId];local profile=self.Profiles[p.UserId]
 if not round or round.Key~=roundKey or round.Ended then return false end
 round.Ended=true
 if not profile or profile.Closing or p.Parent~=Players then return false end
 if self.Clock()-round.Started<Challenges.Definitions.MinimumMatchSeconds or round.Actions<Challenges.Definitions.MinimumActions then return false end
 self:applyChallengeProgress(p,"MatchesCompleted",1)
 return true
end

-- Ownership checks are shared by lobby selection, matchmaking and match locking.
function ProfileService:ownsPlaystyle(p,id)
 local profile=self.Profiles[p.UserId]
 if not profile or profile.Closing or profile.Released or profile.Status=="Loading"or profile.Status=="Locked"then return false end
 return Progression.owns(profile.Data.Progression,id)and not(profile.PendingPurchase and profile.PendingPurchase.Id==id)
end
function ProfileService:selectPlaystyle(p,id)
 if not self:ownsPlaystyle(p,id)then return false end
 local profile=self.Profiles[p.UserId]
 profile.Data.Progression.Selected=id;profile.Revision=(profile.Revision or 0)+1
 self:publish(p);return true
end
-- pass189: daily rewards and skins. Gold-changing actions are only confirmed after the profile write succeeds.
function ProfileService:cosmeticAction(p,action,value)
 local profile=self.Profiles[p.UserId]
 if not profile or not profile.Loaded or profile.Status~="Ready"or profile.Closing then return {Ok=false,Message="A saved profile is required for rewards and skins. Please wait for your profile to load.",Profile=self:snapshot(p)}end
 if profile.PendingPurchase then return {Ok=false,Message="A purchase is still saving. Please wait.",Profile=self:snapshot(p)}end
 local d=profile.Data;d.Cosmetics=d.Cosmetics or Cosmetics.normalize(nil)
 local ok,res
 d.Season=d.Season or Season.normalize(nil)
 d.Pets=d.Pets or Pets.normalize(nil)
 if action=="ClaimDaily"then ok,res=Cosmetics.claim(d.Cosmetics,d.Progression,self.Now());if ok then res.SeasonXP=Season.addXP(d.Season,Season.XP.Daily,self.Now());local row=Cosmetics.Daily[res.Slot];if row and row.PetChest then res.PetChest=Pets.addChests(d.Pets,row.PetChest)end end
 elseif action=="OpenPetChest"or action=="BuyPetChest"then
  -- value picks the chest kind ("Pet" default, "Royal"); anything else from the client is refused
  local kind=value==nil and"Pet"or(typeof(value)=="string"and Pets.Chests[value]and value)or nil
  if not kind then return {Ok=false,Message="Unknown chest.",Profile=self:snapshot(p)}end
  if action=="OpenPetChest"then ok,res=Pets.open(d.Pets,d.Progression,Random.new(),kind)else ok,res=Pets.buyChest(d.Pets,d.Progression,kind)end
 elseif action=="EquipPet"then
  local phase=p:GetAttribute("RTS_MatchPhase")or"Lobby"
  if phase~="Lobby"and phase~="Results"then return {Ok=false,Message="Change your pet in the lobby. Pet perks lock when a match starts.",Profile=self:snapshot(p)}end
  ok,res=Pets.equip(d.Pets,value)
 elseif action=="ClaimSeason"then ok,res=Season.claim(d.Season,d.Cosmetics,d.Progression,value,Random.new(),self.Now())
 elseif action=="BuySkin"then ok,res=Cosmetics.buy(d.Cosmetics,d.Progression,value)
 elseif action=="EquipSkinType"then
  -- skin selector: {Target="Units"|"Buildings",Kind="Swordsman",Id="OrcWarband"}
  if typeof(value)~="table"or typeof(value.Target)~="string"or typeof(value.Kind)~="string"or typeof(value.Id)~="string"then return {Ok=false,Message="Invalid skin choice.",Profile=self:snapshot(p)}end
  ok,res=Cosmetics.equipType(d.Cosmetics,value.Target,value.Kind,value.Id)
 else ok,res=Cosmetics.equip(d.Cosmetics,value)end
 if not ok then return {Ok=false,Message=res,Profile=self:snapshot(p)}end
 profile.Revision=(profile.Revision or 0)+1
 local revision=profile.Revision
 local committed=true
 if action=="ClaimDaily"or action=="ClaimSeason"or action=="OpenPetChest"then
  -- Answer at once: waiting for the DataStore write made claims hang for seconds (a second write to the same key
  -- within ~6 s is throttled). The profile is session-locked and saved as one record, so a crash before this save
  -- only rolls the whole claim back (the tier or chest comes back, the reward goes); nothing can be duplicated.
  -- Autosave and leave-save retry it. Gold purchases below still wait for the save before confirming.
  task.spawn(function()pcall(self.save,self,p,false)end)
 elseif action~="EquipSkin"and action~="EquipSkinType"and action~="EquipPet"then
  profile.PendingPurchase={Id=action,Revision=revision};profile.ProgressionBusy=true
  local called,saved=pcall(function()return self:save(p,false)end)
  profile.ProgressionBusy=false
  committed=called and saved and(profile.SavedRevision or -1)>=revision and not profile.PendingPurchase
  if not called then warn("[RTS PROFILE] Cosmetic save deferred:",saved)end
 end
 self:publish(p)
 local skin=typeof(value)=="string"and Cosmetics.ById[value]or typeof(value)=="table"and Cosmetics.ById[value.Id]
 local function skinNames(list)local t={};for _,id in ipairs(list or{})do t[#t+1]=Cosmetics.ById[id]and Cosmetics.ById[id].Name or id end;return table.concat(t,", ")end
 local message=action=="ClaimDaily"and("Day "..res.Slot.." reward claimed: +"..res.Gold.." Royal Gold"..(res.Skin and(" and the "..Cosmetics.ById[res.Skin].Name.." skin!")or".")..((res.SeasonXP or 0)>0 and(" +"..res.SeasonXP.." Season XP")or"")..((res.PetChest or 0)>0 and" +1 Pet Chest!"or""))
  or action=="OpenPetChest"and(res.New and("New pet: "..res.Name.."!")or(res.Name.." again: +"..res.Gold.." Royal Gold."))
  or action=="BuyPetChest"and((Pets.Chests[res.Kind]and Pets.Chests[res.Kind].Name or"Pet Chest").." bought. Open it in Pets.")
  or action=="EquipPet"and(value==""and"Pet put away."or((Pets.ById[value]and Pets.ById[value].Name or"Pet").." now follows you. Its perk works in your next match."))
  or action=="ClaimSeason"and(function()local full=res;local t={};local prize={};local chestBoost=0
   for _,c in ipairs(full.Chests)do t[#t+1]="War Chest: "..c.Name..(c.Kind=="Title"and" title"or c.Kind=="Crest"and" crest"or c.Kind=="Skin"and" skin"or"");prize[c.Id]=true;if c.Kind=="Boost"then chestBoost+=tonumber(c.Id)or 0 end end
   -- chest prizes are also in the lists below; name each one once (a shadow copy, the real result is untouched)
   local function rest(ids)local out={};for _,id in ipairs(ids)do if not prize[id]then out[#out+1]=id end end;return out end
   local res={Gold=full.Gold,Skins=rest(full.Skins),Crests=rest(full.Crests),Titles=rest(full.Titles),Boost=full.Boost-chestBoost}
   if res.Gold>0 then t[#t+1]="+"..res.Gold.." Royal Gold"end;if #res.Skins>0 then t[#t+1]=skinNames(res.Skins)end;if #res.Crests>0 then t[#t+1]=skinNames(res.Crests).." crest"end;for _,id in ipairs(res.Titles)do local ti=Titles.get(id);t[#t+1]="the title '"..(ti and ti.Name or id).."'"end;if res.Boost>0 then t[#t+1]="Double Season XP for "..res.Boost.." matches"end;return "Season rewards: "..table.concat(t,", ").."!"end)()
  or action=="BuySkin"and((skin and skin.Name or"Skin").." unlocked. Equip it from the Shop.")
  or action=="EquipSkinType"and((skin and skin.Name or"Skin").." "..tostring(value.Kind).." selected. It shows in your next match.")
  or((skin and skin.Name or"Skin").." equipped. It shows in your next match.")
 if not committed then message="Saving… your reward is kept and will save automatically."end
 return {Ok=true,Committed=committed==true,Reward=typeof(res)=="table"and res or nil,Message=message,Profile=self:snapshot(p)}
end
function ProfileService:unlockPlaystyle(p,id)
 local profile=self.Profiles[p.UserId]
 if not profile or profile.ProgressionBusy or profile.PendingPurchase then return {Ok=false,Message="An unlock is still saving.",Profile=self:snapshot(p)}end
 if not profile.Loaded or profile.Status~="Ready"or profile.Closing then return {Ok=false,Message="A saved profile is required to spend Royal Gold. Reconnect after saving is available.",Profile=self:snapshot(p)}end
 local phase=p:GetAttribute("RTS_MatchPhase")or"Lobby"
 if phase~="Lobby"or p:GetAttribute("RTS_Queued")==true then return {Ok=false,Message="Unlock playstyles in the Home menu before queuing.",Profile=self:snapshot(p)}end
 local ok,why=Progression.purchase(profile.Data.Progression,id)
 if not ok then return {Ok=false,Message=why,Profile=self:snapshot(p)}end
 profile.Revision=(profile.Revision or 0)+1
 local revision=profile.Revision
 profile.PendingPurchase={Id=id,Revision=revision};profile.ProgressionBusy=true
 -- Gold and ownership are one session-locked profile write. Never confirm an unsaved purchase.
 local called,saved=pcall(function()return self:save(p,false)end)
 profile.ProgressionBusy=false
 local committed=called and saved and(profile.SavedRevision or -1)>=revision and not profile.PendingPurchase
 if not called then warn("[RTS PROFILE] Unlock save deferred:",saved)end
 self:publish(p)
 return {Ok=committed==true,Message=committed and"Playstyle unlocked. Select it for your next match."or"Purchase pending: saving will retry automatically. No second payment is needed.",Profile=self:snapshot(p)}
end
function ProfileService:publicProfile(requester,id)
 if os.clock()-(self.PublicRates[requester.UserId]or -math.huge)<.6 then return {Ok=false,Message="Please wait a moment."}end
 self.PublicRates[requester.UserId]=os.clock()
 if typeof(id)~="number"or id~=id or math.abs(id)>1000000000000 or id%1~=0 then return {Ok=false,Message="Unknown commander."}end
 local target=Players:GetPlayerByUserId(id);local profile=target and self.Profiles[id]
 if not target or not profile or profile.Closing or profile.Status=="Loading"or profile.Status=="Locked"then return {Ok=false,Message="That commander's profile is unavailable."}end
 local d=self:snapshot(target);local earned={}
 for _,b in d.Progression.Badges do if b.Earned then earned[#earned+1]=b end end
 return {Ok=true,Profile={UserId=id,DisplayName=target.DisplayName,Appearance=copy(d.Appearance),Public=true,Level=d.Level,XP=d.XP,Wins=d.Wins,Losses=d.Losses,Matches=d.Matches,Title=d.Title,TitleId=d.TitleId,Banner=d.Banner,Progression={Badges=earned,Featured=d.Progression.Featured}}}
end

return ProfileService


