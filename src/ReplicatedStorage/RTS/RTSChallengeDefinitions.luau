-- Rotating objectives and cosmetic-only progression. All progress is awarded by the server.
local D={Version=1,DaySeconds=86400,WeekSeconds=604800,MinimumMatchSeconds=180,MinimumActions=3}
D.Match={Id="March",Name="Answer the call",Metric="MatchesCompleted",Goal=1,XP=30,Renown=10,Description="Finish a match after 3 minutes and 3 active actions. Wins and losses count."}
D.Economy={
 {Id="Fields",Name="Roots of a kingdom",Metric="FarmsBuilt",Goal=2,XP=30,Renown=10,Description="Complete Farms on two different fields. Rebuilding the same field in one match counts once."},
 {Id="Muster",Name="Raise the banners",Metric="TroopsTrained",Goal=8,XP=30,Renown=10,Description="Finish training 8 combat troops. Cancelled recruits and free guards do not count."},
 {Id="Craft",Name="Knowledge is strength",Metric="ResearchCompleted",Goal=1,XP=30,Renown=10,Description="Complete a unit or kingdom research upgrade. Cancelling research does not count."},
}
D.Battle={
 {Id="Skirmish",Name="Hold your ground",Metric="UnitsDefeated",Goal=6,XP=30,Renown=10,Description="Defeat 6 enemy troops. Outpost guards do not count."},
 {Id="Pressure",Name="Press the advantage",Metric="CombatDamage",Goal=600,XP=30,Renown=10,Description="Deal 600 actual damage to enemy troops or structures. Friendly fire and overkill do not count."},
 {Id="Siegebreaker",Name="Break their foothold",Metric="BuildingsDestroyed",Goal=2,XP=30,Renown=10,Description="Destroy 2 enemy buildings. Free linked walls and traps do not count."},
}
D.DailyBonus={XP=40,Renown=20,Gold=5}
D.Weekly={Id="Campaign",Name="A campaign to remember",Metric="MatchesCompleted",Goal=5,XP=150,Renown=100,Gold=15,Description="Finish 5 active matches this week. All finished modes count; victory is not required."}
D.Match.Gold=5
for _,list in {D.Economy,D.Battle}do for _,def in list do def.Gold=5 end end
function D.periods(now)
 local day=math.floor(now/D.DaySeconds)
 -- Unix epoch was a Thursday. Weekly campaigns begin Monday00:00 UTC.
 local week=math.floor((day+3)/7)
 return day,week,(day+1)*D.DaySeconds,((week+1)*7-3)*D.DaySeconds
end
function D.daily(day)
 return {D.Match,D.Economy[day%#D.Economy+1],D.Battle[math.floor(day/3)%#D.Battle+1]}
end
return D
