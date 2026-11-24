-- Queue funnel for every player (RTSFirstMatch149 covers first matches only): join, cancel,
-- switch to AI, leave before control, and seconds from queueing to battlefield control.
-- Live servers log AnalyticsService custom events "Queue_<Name>" (CustomField01 = mode,
-- CustomField02 = detail). Studio keeps the events in Funnel.Log for checks instead.
local Analytics=game:GetService("AnalyticsService")
local studio=game:GetService("RunService"):IsStudio()
local Funnel={Log={}}
local names={Joined=true,Cancelled=true,SwitchedToAI=true,LeftBeforeControl=true,ToControlSeconds=true,Requeued=true}
function Funnel.event(player,name,mode,detail,value)
 if not names[name]then return end
 local row={Name=name,Mode=tostring(mode or"?"),Detail=detail or"None",Value=value or 1,UserId=player and player.UserId,At=os.clock()}
 table.insert(Funnel.Log,row);if #Funnel.Log>200 then table.remove(Funnel.Log,1)end
 if studio or typeof(player)~="Instance"then return end
 pcall(Analytics.LogCustomEvent,Analytics,player,"Queue_"..name,row.Value,{
  [Enum.AnalyticsCustomFieldKeys.CustomField01.Name]=row.Mode,
  [Enum.AnalyticsCustomFieldKeys.CustomField02.Name]=row.Detail,
 })
end
return Funnel
