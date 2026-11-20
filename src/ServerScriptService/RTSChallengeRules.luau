-- Pure bounded profile rules. No client requests can advance these counters.
local D=require(game.ReplicatedStorage.RTS.RTSChallengeDefinitions)
local R={Definitions=D}
local Progression=require(game.ReplicatedStorage.RTS.RTSProgressionRules87)
local Titles=require(game.ReplicatedStorage.RTS.RTSEarnedTitles)
local metrics={MatchesCompleted=5,FarmsBuilt=2,TroopsTrained=8,ResearchCompleted=1,UnitsDefeated=6,CombatDamage=600,BuildingsDestroyed=2}
local function number(value,maximum)
 return typeof(value)=="number"and value==value and math.clamp(math.floor(value),0,maximum)or 0
end
function R.normalize(raw,now)
 raw=typeof(raw)=="table"and raw or{}
 local day,week=D.periods(now)
 local state={Version=1,Day=day,Week=week,Renown=number(raw.Renown,100000000),Completed=number(raw.Completed,100000000),Campaigns=number(raw.Campaigns,100000000),Title="Commander",Daily={Metrics={},Paid={},Bonus=false},Weekly={Matches=0,Paid=false}}
 if raw.Day==day and typeof(raw.Daily)=="table"then
  for metric,limit in metrics do state.Daily.Metrics[metric]=number(typeof(raw.Daily.Metrics)=="table"and raw.Daily.Metrics[metric],limit)end
  for _,def in D.daily(day)do state.Daily.Paid[def.Id]=typeof(raw.Daily.Paid)=="table"and raw.Daily.Paid[def.Id]==true end
  state.Daily.Bonus=raw.Daily.Bonus==true
 end
 if raw.Week==week and typeof(raw.Weekly)=="table"then state.Weekly.Matches=number(raw.Weekly.Matches,5);state.Weekly.Paid=raw.Weekly.Paid==true end
 state.Title=Titles.get(raw.Title) and raw.Title or Titles.Default
 return state
end
function R.ensure(state,now)
 local day,week=D.periods(now);local changed=false
 if state.Day~=day then state.Day=day;state.Daily={Metrics={},Paid={},Bonus=false};changed=true end
 if state.Week~=week then state.Week=week;state.Weekly={Matches=0,Paid=false};changed=true end
 return changed
end
function R.advance(state,metric,amount,now)
 local rolled=R.ensure(state,now)
 local delta={XP=0,Renown=0,Gold=0,Names={},Changed=rolled}
 if not metrics[metric]or typeof(amount)~="number"or amount~=amount or amount<=0 or amount==math.huge then return delta end
 local defs=D.daily(state.Day);local wanted=false
 for _,def in defs do if def.Metric==metric then wanted=true end end
 if wanted then
  local before=state.Daily.Metrics[metric]or 0
  state.Daily.Metrics[metric]=math.min(metrics[metric],before+amount)
  delta.Changed=delta.Changed or state.Daily.Metrics[metric]~=before
 end
 if metric=="MatchesCompleted"then local before=state.Weekly.Matches;state.Weekly.Matches=math.min(5,before+amount);delta.Changed=delta.Changed or state.Weekly.Matches~=before end
 local function award(def)
  delta.XP+=def.XP;delta.Renown+=def.Renown;delta.Gold+=def.Gold or 0;delta.Names[#delta.Names+1]=def.Name;delta.Changed=true
 end
 local paid=0
 for _,def in defs do
  if not state.Daily.Paid[def.Id]and(state.Daily.Metrics[def.Metric]or 0)>=def.Goal then
   state.Daily.Paid[def.Id]=true;state.Completed+=1;award(def)
  end
  if state.Daily.Paid[def.Id]then paid+=1 end
 end
 if paid==3 and not state.Daily.Bonus then
  state.Daily.Bonus=true;award({Name="All daily orders",XP=D.DailyBonus.XP,Renown=D.DailyBonus.Renown,Gold=D.DailyBonus.Gold})
 end
 if state.Weekly.Matches>=D.Weekly.Goal and not state.Weekly.Paid then state.Weekly.Paid=true;state.Campaigns+=1;award(D.Weekly)end
 state.Renown=math.min(100000000,state.Renown+delta.Renown)
 return delta
end
function R.snapshot(state,now,progression)
 local _,_,dailyReset,weeklyReset=D.periods(now)
 local out={Daily={},Weekly={},Titles={},Renown=state.Renown,Completed=state.Completed,Campaigns=state.Campaigns,Bonus=state.Daily.Bonus,DailyResetAt=dailyReset,WeeklyResetAt=weeklyReset,Day=state.Day,Week=state.Week,Now=now,Title="Commander",PaidCount=0,DailyBonus=D.DailyBonus}
 for _,def in D.daily(state.Day)do
  local row=table.clone(def);row.Progress=math.min(def.Goal,state.Daily.Metrics[def.Metric]or 0);row.Earned=state.Daily.Paid[def.Id]==true
  out.Daily[#out.Daily+1]=row;if row.Earned then out.PaidCount+=1 end
 end
 out.Weekly=table.clone(D.Weekly);out.Weekly.Progress=state.Weekly.Matches;out.Weekly.Earned=state.Weekly.Paid
 local equipped=Titles.equipped(state.Title,state,progression)
 out.Title=equipped.Name;out.TitleId=equipped.Id
 for _,title in Titles.Catalogue do
  local row=table.clone(title)
  row.Unlocked=Titles.unlocked(title,state,progression)
  row.Equipped=equipped.Id==title.Id
  row.Requirement=Titles.requirement(title)
  local medal=title.Medal and Progression.badge(title.Medal)
  row.Goal=medal and medal.Goal or title.Renown
  local progress=medal and (progression and progression.Stats[medal.Metric] or 0) or state.Renown
  row.Progress=row.Unlocked and row.Goal or math.min(row.Goal,progress)
  out.Titles[#out.Titles+1]=row
 end
 return out
end
return R
