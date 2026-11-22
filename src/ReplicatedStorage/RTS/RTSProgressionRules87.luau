-- Persistent horizontal unlocks and earned profile medals. No battlefield gold or combat modifiers.
local R={}
R.CurrencyName="Royal Gold"
R.Prices={WarDrums=0,MusterRolls=0,RoyalGuard=0,MarchingOrders=75,RoyalEngineers=100,HarvestCharter=100,EmberCovenant=125,AdmiraltyCharter76=100}
R.Rewards={Multiplayer={Win=45,Loss=25},Singleplayer={Win=25,Loss=15}}
R.Rarities={Common={Color=Color3.fromRGB(177,189,201),Order=1},Uncommon={Color=Color3.fromRGB(113,196,154),Order=2},Rare={Color=Color3.fromRGB(109,172,243),Order=3},Epic={Color=Color3.fromRGB(187,143,239),Order=4},Legendary={Color=Color3.fromRGB(244,192,91),Order=5}}
function R.rarity(id)return R.Rarities[id]or R.Rarities.Common end
R.Badges={
 -- pass 190: Season 1 pass medals (granted only by Season Pass claims; SeasonOnly190 is never counted)
 {Id="S1Levy",Name="Season 1 Levy",Description="Season 1 Pass reward (tier 2).",Metric="SeasonOnly190",Goal=1,Icon="Flag",Rarity="Common",Tier="I"},
 {Id="S1Shieldbearer",Name="Season 1 Shieldbearer",Description="Season 1 Pass reward (tier 7).",Metric="SeasonOnly190",Goal=1,Icon="Flag",Rarity="Uncommon",Tier="I"},
 {Id="S1Pathfinder",Name="Season 1 Pathfinder",Description="Season 1 Pass reward (tier 12).",Metric="SeasonOnly190",Goal=1,Icon="Flag",Rarity="Uncommon",Tier="II"},
 {Id="S1Wallbreaker",Name="Season 1 Wallbreaker",Description="Season 1 Pass reward (tier 17).",Metric="SeasonOnly190",Goal=1,Icon="Flag",Rarity="Rare",Tier="II"},
 {Id="S1Warlord",Name="Season 1 Warlord",Description="Season 1 Pass reward (tier 22).",Metric="SeasonOnly190",Goal=1,Icon="Crown",Rarity="Epic",Tier="III"},
 {Id="S1BoneCollector",Name="Season 1 Bone Collector",Description="Season 1 Pass reward (tier 26).",Metric="SeasonOnly190",Goal=1,Icon="Crown",Rarity="Epic",Tier="III"},
 {Id="Recruiter190",Name="Banner Recruiter",Description="Invite 5 friends who finish their first match.",Metric="ReferralOnly190",Goal=1,Icon="Flag",Rarity="Epic",Tier="II"},
 {Id="S1CryptLord",Name="Season 1 Crypt Lord",Description="Season 1 Pass final reward (tier 30).",Metric="SeasonOnly190",Goal=1,Icon="Crown",Rarity="Legendary",Tier="III"},
 -- pass 192: War Chest prizes (SeasonOnly190: granted only by a chest roll)
 {Id="ChestTreasureHunter",Name="Treasure Hunter",Description="Found in a War Chest.",Metric="SeasonOnly190",Goal=1,Icon="Gold",Rarity="Rare",Tier="II"},
 {Id="ChestFortune",Name="Fortune's Favourite",Description="Found in a War Chest.",Metric="SeasonOnly190",Goal=1,Icon="Gold",Rarity="Epic",Tier="III"},
 {Id="ChestDragonHoard",Name="Keeper of the Hoard",Description="Found in a War Chest.",Metric="SeasonOnly190",Goal=1,Icon="Crown",Rarity="Legendary",Tier="III"},
 -- story mode (SeasonOnly190: never counted, granted only by finishing the last chapter)
 {Id="StoryHero",Name="Hero of Ironvale",Description="Finish the last chapter of The Ironvale Chronicle.",Metric="SeasonOnly190",Goal=1,Icon="Crown",Rarity="Legendary",Tier="III"},
 {Id="FirstCampaign",Name="Campaign Ribbon",Description="Finish your first active match.",Metric="Completed",Goal=1,Icon="Flag",Rarity="Common",Tier="I"},
 {Id="FirstVictory",Name="Victor's Crest",Description="Win an active match.",Metric="Victories",Goal=1,Icon="Crown",Rarity="Common",Tier="I"},
 {Id="Campaigner",Name="Veteran Standard",Description="Finish 10 active matches.",Metric="Completed",Goal=10,Icon="Flag",Rarity="Uncommon",Tier="II"},
 {Id="Marshal",Name="Marshal's Star",Description="Win 10 active matches.",Metric="Victories",Goal=10,Icon="Army",Rarity="Rare",Tier="III"},
 {Id="Builder",Name="Steward's Seal",Description="Complete 25 Farms across finished active matches.",Metric="FarmsBuilt",Goal=25,Icon="House",Rarity="Uncommon",Tier="II"},
 {Id="Scholar",Name="Scholar's Sigil",Description="Complete 20 research projects across finished active matches.",Metric="ResearchCompleted",Goal=20,Icon="Book",Rarity="Rare",Tier="III"},
 {Id="Vanguard",Name="Vanguard Medal",Description="Defeat 100 enemy units across finished active matches.",Metric="UnitsDefeated",Goal=100,Icon="Army",Rarity="Rare",Tier="III"},
 {Id="Siegebreaker",Name="Siegebreaker",Description="Destroy 20 enemy buildings across finished active matches.",Metric="BuildingsDestroyed",Goal=20,Icon="Castle",Rarity="Epic",Tier="IV"},
 {Id="FirstSkirmish",Name="First Blood",Description="Defeat 6 enemy troops in one finished active match.",Metric="FirstSkirmish",Goal=1,Icon="Army",Rarity="Common",Tier="I"},
 {Id="HarvestHost",Name="Bread and Steel",Description="Complete 4 Farms and defeat 20 troops in one finished match.",Metric="HarvestHost",Goal=1,Icon="House",Rarity="Rare",Tier="III"},
 {Id="CombinedArms",Name="The Whole Toolbox",Description="Train at least 3 infantry, 3 cavalry and 3 ranged troops in one finished match.",Metric="CombinedArms",Goal=1,Icon="Army",Rarity="Uncommon",Tier="II"},
 {Id="PikeCompany",Name="No Horse Shall Pass",Description="Train 12 Spearmen or Halberdiers in one finished match.",Metric="PikeCompany",Goal=1,Icon="Army",Rarity="Uncommon",Tier="II"},
 {Id="CavalryColumn",Name="Rolling Thunder",Description="Train 8 Knights or Light Cavalry in one finished match.",Metric="CavalryColumn",Goal=1,Icon="Flag",Rarity="Uncommon",Tier="II"},
 {Id="Fireline",Name="A Sky Full of Arrows",Description="Train 12 archers, longbows or crossbows in one finished match.",Metric="Fireline",Goal=1,Icon="Army",Rarity="Uncommon",Tier="II"},
 {Id="SiegeParade",Name="Knock, Knock",Description="Train 3 siege engines in one finished match.",Metric="SiegeParade",Goal=1,Icon="Castle",Rarity="Uncommon",Tier="II"},
 {Id="ArcaneCircle",Name="A Little Too Much Magic",Description="Train 5 Wizards in one finished match.",Metric="ArcaneCircle",Goal=1,Icon="Book",Rarity="Rare",Tier="III"},
 {Id="PackLeader",Name="Who's a Good Warhound?",Description="Train 3 Beast Tamers in one finished match.",Metric="PackLeader",Goal=1,Icon="Army",Rarity="Rare",Tier="III"},
 {Id="CavalryHunter",Name="Horses Meet Hedgehogs",Description="Defeat 15 cavalry with Spearmen or Halberdiers across finished matches.",Metric="CavalryKillsWithSpears",Goal=15,Icon="Army",Rarity="Rare",Tier="III"},
 {Id="WizardFire",Name="Now That's Splash",Description="Defeat 25 enemy troops with Wizards across finished matches.",Metric="WizardKills",Goal=25,Icon="Book",Rarity="Epic",Tier="IV"},
 {Id="Kingslayer",Name="Checkmate",Description="Defeat an enemy King in a finished active match.",Metric="KingsDefeated",Goal=1,Icon="Crown",Rarity="Epic",Tier="IV"},
 {Id="Skywarden",Name="Keep Your Feet on the Ground",Description="Defeat 15 flying units across finished matches.",Metric="AirUnitsDefeated",Goal=15,Icon="Castle",Rarity="Rare",Tier="III"},
 {Id="Sailor",Name="Launch Day",Description="Train 4 armed boats in one finished active match.",Metric="Sailor",Goal=1,Icon="Flag",Rarity="Uncommon",Tier="II"},
 {Id="BulwarkBreaker",Name="The Walls Had Other Plans",Description="Destroy 3 Keeps across finished matches.",Metric="KeepsDestroyed",Goal=3,Icon="Castle",Rarity="Epic",Tier="IV"},
 {Id="WellRead",Name="Six Impossible Things",Description="Complete 6 different research projects in one finished match.",Metric="WellRead",Goal=1,Icon="Book",Rarity="Rare",Tier="III"},
 {Id="SwiftVictory",Name="Before the Tea Goes Cold",Description="Win an active match in 15 minutes or less.",Metric="SwiftVictory",Goal=1,Icon="Crown",Rarity="Rare",Tier="III"},
 {Id="LongWatch",Name="The Last Watch",Description="Win an active match lasting at least 40 minutes.",Metric="LongWatch",Goal=1,Icon="Flag",Rarity="Epic",Tier="IV"},
 {Id="SmallBanner",Name="The Few",Description="Win an active match after training 3–12 combat troops.",Metric="SmallBanner",Goal=1,Icon="Army",Rarity="Epic",Tier="IV"},
 {Id="CleanStandard",Name="Bring Everyone Home",Description="Win after training at least 10 troops and losing none to enemy combat.",Metric="CleanStandard",Goal=1,Icon="Flag",Rarity="Legendary",Tier="V"},
 {Id="WinStreak3",Name="Third Time's a Charm",Description="Win 3 consecutive qualified active matches.",Metric="BestStreak",Goal=3,Icon="Crown",Rarity="Epic",Tier="IV"},
 {Id="WinStreak5",Name="Unbroken Oath",Description="Win 5 consecutive qualified active matches.",Metric="BestStreak",Goal=5,Icon="Crown",Rarity="Legendary",Tier="V"},
 {Id="Duelist",Name="One Banner",Description="Finish an active 1v1, against a player or bots.",Metric="Duelist",Goal=1,Icon="Flag",Rarity="Common",Tier="I"},
 {Id="Ally",Name="Two Banners",Description="Finish an active 2v2, against players or bots.",Metric="Ally",Goal=1,Icon="Army",Rarity="Uncommon",Tier="II"},
 {Id="GrandAlliance",Name="Three Banners",Description="Finish an active 3v3, against players or bots.",Metric="GrandAlliance",Goal=1,Icon="Army",Rarity="Rare",Tier="III"},
 {Id="Versatile",Name="Many Roads to Victory",Description="Win with 4 different playstyles.",Metric="DistinctWinningStyles",Goal=4,Icon="Book",Rarity="Epic",Tier="IV"},
 {Id="DailyFive",Name="By Royal Appointment",Description="Complete 5 daily orders.",Metric="DailyOrders",Goal=5,Icon="Book",Rarity="Common",Tier="I"},
 {Id="DailyTwentyFive",Name="Nothing Left on the Noticeboard",Description="Complete 25 daily orders.",Metric="DailyOrders",Goal=25,Icon="Book",Rarity="Rare",Tier="III"},
 {Id="CampaignThree",Name="Long May We Serve",Description="Complete 3 weekly campaigns.",Metric="WeeklyCampaigns",Goal=3,Icon="Flag",Rarity="Epic",Tier="IV"},
 {Id="RoyalTreasury",Name="A Crown Well Earned",Description="Earn 500 Royal Gold from matches and orders.",Metric="LifetimeGold",Goal=500,Icon="Crown",Rarity="Rare",Tier="III"},
 {Id="HumanChampion",Name="Across the Table",Description="Win 10 active multiplayer matches.",Metric="MultiplayerWins",Goal=10,Icon="Crown",Rarity="Epic",Tier="IV"},
 {Id="IronvaleLegend",Name="A Name Remembered",Description="Win 50 active matches.",Metric="Victories",Goal=50,Icon="Crown",Rarity="Legendary",Tier="V"},
}
local metrics={Completed=true,Victories=true,FarmsBuilt=true,TroopsTrained=true,ResearchCompleted=true,UnitsDefeated=true,BuildingsDestroyed=true,CavalryKillsWithSpears=true,WizardKills=true,KingsDefeated=true,AirUnitsDefeated=true,KeepsDestroyed=true,BestStreak=true,CurrentStreak=true,DailyOrders=true,WeeklyCampaigns=true,LifetimeGold=true,MultiplayerWins=true,FirstSkirmish=true,HarvestHost=true,CombinedArms=true,PikeCompany=true,CavalryColumn=true,Fireline=true,SiegeParade=true,ArcaneCircle=true,PackLeader=true,Sailor=true,WellRead=true,SwiftVictory=true,LongWatch=true,SmallBanner=true,CleanStandard=true,Duelist=true,Ally=true,GrandAlliance=true,DistinctWinningStyles=true}
local earnedMetrics={FarmsBuilt=true,TroopsTrained=true,ResearchCompleted=true,UnitsDefeated=true,BuildingsDestroyed=true,CavalryKillsWithSpears=true,WizardKills=true,KingsDefeated=true,AirUnitsDefeated=true,KeepsDestroyed=true}
function R.number(value,maximum)
 return typeof(value)=="number"and value==value and value~=math.huge and value~=-math.huge and math.clamp(math.floor(value),0,maximum or 100000000)or 0
end
function R.badge(id)for _,d in R.Badges do if d.Id==id then return d end end end
function R.owns(state,id)return R.Prices[id]~=nil and state.Owned[id]==true end
function R.award(state,now)
 local earned={}
 for _,d in R.Badges do
  if not state.Badges[d.Id]and(state.Stats[d.Metric]or 0)>=d.Goal then state.Badges[d.Id]=math.max(1,R.number(now,9999999999));earned[#earned+1]=d.Id end
 end
 return earned
end
function R.normalize(raw,legacy,now)
 local existing=typeof(raw)=="table";raw=existing and raw or{}
 local s={Version=1,Gold=R.number(raw.Gold),LifetimeGold=R.number(raw.LifetimeGold),Owned={},Selected="WarDrums",Stats={},Badges={},Featured={},WinningStyles={}}
 for id,cost in R.Prices do s.Owned[id]=cost==0 or(typeof(raw.Owned)=="table"and raw.Owned[id]==true)end
 if R.owns(s,raw.Selected)then s.Selected=raw.Selected end
 for metric in metrics do s.Stats[metric]=R.number(typeof(raw.Stats)=="table"and raw.Stats[metric])end
 if not existing then s.Stats.Completed=R.number(legacy and legacy.Matches);s.Stats.Victories=R.number(legacy and legacy.Wins)end
 for _,d in R.Badges do local at=typeof(raw.Badges)=="table"and raw.Badges[d.Id];if typeof(at)=="number"and at>0 then s.Badges[d.Id]=math.max(1,R.number(at,9999999999))end end
 s.Stats.DailyOrders=math.max(s.Stats.DailyOrders or 0,R.number(legacy and legacy.Challenges and legacy.Challenges.Completed))
 s.Stats.WeeklyCampaigns=math.max(s.Stats.WeeklyCampaigns or 0,R.number(legacy and legacy.Challenges and legacy.Challenges.Campaigns))
 s.Stats.LifetimeGold=s.LifetimeGold
 for id in R.Prices do if typeof(raw.WinningStyles)=="table"and raw.WinningStyles[id]==true then s.WinningStyles[id]=true end end
 local distinct=0;for _ in s.WinningStyles do distinct+=1 end;s.Stats.DistinctWinningStyles=distinct
 R.award(s,now)
 local seen={}
 if typeof(raw.Featured)=="table"then for _,id in raw.Featured do if #s.Featured>=3 then break end;if R.badge(id)and s.Badges[id]and not seen[id]then s.Featured[#s.Featured+1]=id;seen[id]=true end end
 else for _,d in R.Badges do if #s.Featured<3 and s.Badges[d.Id]then s.Featured[#s.Featured+1]=d.Id end end end
 return s
end
function R.purchase(state,id)
 local cost=typeof(id)=="string"and R.Prices[id]
 if cost==nil then return false,"Unknown playstyle."end
 if R.owns(state,id)then return false,"You already own this playstyle."end
 if state.Gold<cost then return false,"Earn "..(cost-state.Gold).." more Royal Gold by finishing matches."end
 state.Gold-=cost;state.Owned[id]=true
 return true
end
function R.feature(state,id)
 if typeof(id)~="string"or not R.badge(id)or not state.Badges[id]then return false,"Earn this medal first."end
 local index=table.find(state.Featured,id)
 if index then table.remove(state.Featured,index);return true end
 if #state.Featured>=3 then return false,"Remove a featured medal first. Your profile holds three."end
 state.Featured[#state.Featured+1]=id;return true
end
function R.match(state,won,solo,roundMetrics,now,context)
 state.Stats.Completed=math.min(100000000,state.Stats.Completed+1)
 if won then state.Stats.Victories=math.min(100000000,state.Stats.Victories+1)end
 for metric,amount in roundMetrics or{}do if earnedMetrics[metric]then state.Stats[metric]=math.min(100000000,(state.Stats[metric]or 0)+R.number(amount))end end
 local m=roundMetrics or{};context=context or{}
 local function mark(id,condition)if condition then state.Stats[id]=math.min(100000000,(state.Stats[id]or 0)+1)end end
 mark("FirstSkirmish",(m.UnitsDefeated or 0)>=6)
 mark("HarvestHost",(m.FarmsBuilt or 0)>=4 and(m.UnitsDefeated or 0)>=20)
 mark("CombinedArms",(m.InfantryTrained or 0)>=3 and(m.CavalryTrained or 0)>=3 and(m.RangedTrained or 0)>=3)
 mark("PikeCompany",(m.SpearsTrained or 0)>=12);mark("CavalryColumn",(m.CavalryTrained or 0)>=8)
 mark("Fireline",(m.RangedTrained or 0)>=12);mark("SiegeParade",(m.SiegeTrained or 0)>=3)
 mark("ArcaneCircle",(m.WizardsTrained or 0)>=5);mark("PackLeader",(m.TamersTrained or 0)>=3)
 mark("Sailor",(m.BoatsTrained or 0)>=4);mark("WellRead",(m.ResearchCompleted or 0)>=6)
 local seconds=context.Seconds or 0
 mark("SwiftVictory",won and seconds>=180 and seconds<=900);mark("LongWatch",won and seconds>=2400)
 mark("SmallBanner",won and(m.TroopsTrained or 0)>=3 and(m.TroopsTrained or 0)<=12)
 mark("CleanStandard",won and(m.TroopsTrained or 0)>=10 and(m.UnitsLost or 0)==0 and not m.TrackingIncomplete)
 local format=context.Mode
 mark("Duelist",format=="1v1");mark("Ally",format=="2v2");mark("GrandAlliance",format=="3v3")
 state.Stats.CurrentStreak=won and math.min(100000000,(state.Stats.CurrentStreak or 0)+1)or 0
 state.Stats.BestStreak=math.max(state.Stats.BestStreak or 0,state.Stats.CurrentStreak)
 mark("MultiplayerWins",won and not solo)
 if won and R.Prices[context.Playstyle]~=nil then state.WinningStyles[context.Playstyle]=true end
 local distinct=0;for _ in state.WinningStyles do distinct+=1 end;state.Stats.DistinctWinningStyles=distinct
 local reward=(solo and R.Rewards.Singleplayer or R.Rewards.Multiplayer)[won and"Win"or"Loss"]
 state.Gold=math.min(100000000,state.Gold+reward);state.LifetimeGold=math.min(100000000,state.LifetimeGold+reward)
 state.Stats.LifetimeGold=state.LifetimeGold
 local earned=R.award(state,now)
 for _,id in earned do if #state.Featured<3 then state.Featured[#state.Featured+1]=id end end
 return reward,earned
end
function R.snapshot(state,pending)
 local out={Gold=state.Gold,Selected=state.Selected,Playstyles={},Badges={},Featured=table.clone(state.Featured),PurchasePending=pending}
 for id,cost in R.Prices do out.Playstyles[id]={Owned=R.owns(state,id)and pending~=id,Cost=cost,Starter=cost==0,Pending=pending==id}end
 for _,d in R.Badges do local row=table.clone(d);row.Earned=state.Badges[d.Id]~=nil;row.EarnedAt=state.Badges[d.Id];row.Progress=math.min(d.Goal,state.Stats[d.Metric]or 0);row.Featured=table.find(state.Featured,d.Id)~=nil;out.Badges[#out.Badges+1]=row end
 return out
end
return R
