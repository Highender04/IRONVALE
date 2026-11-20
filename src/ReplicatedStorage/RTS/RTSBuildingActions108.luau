-- Quotes only: the server remains authoritative for every action, price and prerequisite.
local A={}
local Covenants=require(script.Parent.RTSCovenantRules)
function A.upgrade(C,b,gold,perk,researched)
 if not b then return nil end
 local kind=b:GetAttribute("RTS_BuildingType");local level=b:GetAttribute("RTS_Level")or 1
 local maximum=math.min(2,(C.Buildings[kind]and C.Buildings[kind].MaxLevel)or 2)
 local rows=C.BuildingLevels[kind];local row=level<maximum and rows and rows[level]
 local id
 if kind=="Keep"and level<2 and not(researched and researched("KeepMuster2"))then
  local r=C.Upgrades.KeepMuster2
  if r then row={Cost=r.GoldCost,Time=r.ResearchTime,Summary=r.Description};id="KeepMuster2"end
 end
 if not row then return rows and{Label="Level "..maximum.." / "..maximum,Enabled=false,Reason="Fully upgraded"}or nil end
 local finish=b:GetAttribute("RTS_UpgradeFinishes")
 if finish then return{Label="Upgrading · "..math.max(0,math.ceil(finish-workspace:GetServerTimeNow())).."s",Enabled=false,Reason="Upgrade in progress"}end
 local cost=kind=="Farm"and Covenants.farmUpgradeCost(C,perk,row.Cost)or row.Cost
 local reason=b:GetAttribute("RTS_UnderConstruction")==true and"Finish construction first"
  or b:GetAttribute("RTS_Researching")and"Research in progress"
  or(gold or 0)<cost and("Need "..math.ceil(cost-(gold or 0)).." more gold")or nil
 return{Label="Upgrade · "..cost.."G",Enabled=not reason,Reason=reason,ResearchId=id,Cost=cost,Time=row.Time,Summary=row.Summary}
end
return A
