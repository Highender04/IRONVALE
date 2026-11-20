-- Only the new chart house uses these rows; other administration panels are unchanged.
local V={}
function V.render(view,b)
 local C=view.O.C;local N=require(script.Parent.RTSNavyResearch76)
 local active=b:GetAttribute('RTS_Researching');local pending=function(id)return active==id end
 if active then
  local r=C.Upgrades[active]
  view:row('Researching '..(r and r.DisplayName or active)..' - '..math.floor((b:GetAttribute('RTS_ResearchProgress')or 0)*100)..'%',
   'Cancel to recover '..math.floor((r and r.GoldCost or 0)*C.Research.CancelRefund)..' gold. Unlocks are kept for this match if the facility is destroyed.',function()view.O.Cancel(b)end,96)
 end
 view:row('Ship designs and fleet doctrines','Scouts and basic Patrol Ships start unlocked. Research follows the listed prerequisites. Final doctrines are mutually exclusive for the rest of this match.',nil,100)
 for _,id in N.Order do
  local r=C.Upgrades[id];local done=view.O.HasResearch(id);local allowed,reason=N.researchAllowed(C,id,view.O.HasResearch,pending)
  if allowed then for _,need in r.RequiresUpgrades or{}do if not view.O.HasResearch(need)then allowed=false;reason='Requires '..C.Upgrades[need].DisplayName..'.';break end end end
  local details=r.Description;local needs={}
  for _,need in r.RequiresUpgrades or{}do needs[#needs+1]=C.Upgrades[need].DisplayName end
  if #needs>0 then details..='\nRequires: '..table.concat(needs,', ')end
  local disabled=done and 'Already completed.'or active and(id==active and 'Research in progress.'or 'The facility is busy.')or not allowed and reason or view.O.Gold()<r.GoldCost and 'Need '..math.ceil(r.GoldCost-view.O.Gold())..' more gold.'or nil
  view:row((done and 'Completed - 'or '')..r.DisplayName..' - '..r.GoldCost..'G / '..r.ResearchTime..'s',details,
   not done and function()view.O.Upgrade:FireServer(id,b)end or nil,128,nil,disabled)
 end
end
return V
