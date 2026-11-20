-- Selection identity comes from replicated models, never from a hidden legacy label.
local Research=require(script.Parent.RTSResearchFeedback147)
local Summary={}
function Summary.describe(state,C,selection)
 local model=state.Building or state.FirstUnit
 if not model or not model.Parent then return {Name="",Role="",Vitals="",Health=0} end
 local building=state.Building~=nil
 local kind=state.BuildingType or model:GetAttribute("RTS_UnitType")
 local def=building and kind=="Castle"and C.Castle or(building and C.Buildings or C.Units)[kind]or{}
 local hp,maxHP,wounded,blocked=0,0,0,0
 for _,u in selection or{}do if u.Parent then
  hp+=u:GetAttribute("RTS_Health")or 0;maxHP+=u:GetAttribute("RTS_MaxHealth")or 0
  if u:GetAttribute("RTS_Wounded")==true then wounded+=1 end
  if u:GetAttribute("RTS_NavigationState")=="Blocked"and u:GetAttribute("RTS_Repairing")~=true and u:GetAttribute("RTS_Constructing")~=true then blocked+=1 end
 end end
 if building or state.UnitCount==1 then hp=model:GetAttribute("RTS_Health")or 0;maxHP=model:GetAttribute("RTS_MaxHealth")or 0 end
 local name=def.DisplayName or kind or"Selection"
 if not building and state.UnitCount>1 then name=state.UnitCount.." troops" end
 local role=building and("LEVEL "..(model:GetAttribute("RTS_Level")or 1)..(def.MaxLevel and(" / "..def.MaxLevel)or""))or(state.UnitCount>1 and"SELECTED COMPANY"or def.Role or"TROOP")
 local vitals=string.format("%d / %d HP",math.ceil(hp),math.ceil(maxHP))
 if wounded>0 then vitals=math.floor(hp/math.max(1,maxHP)*100+.5).."% HP · "..wounded.." wounded"end
 if building then
  if model:GetAttribute("RTS_UnderConstruction")==true then
   role=model:GetAttribute("RTS_ConstructionStatus")or"CONSTRUCTION"
   vitals=string.format("%d%% · %d Builders",100*(model:GetAttribute("RTS_ConstructionProgress")or 0),model:GetAttribute("RTS_ConstructionWorkers")or 0)
  else
   local q=model:GetAttribute("RTS_QueueCount")or 0
   if q>0 then role=q.." IN TRAINING QUEUE"
   elseif kind=="Outpost"then role="PATROL "..(model:GetAttribute("RTS_GuardCount")or 0).."/3 · 5 HOUSING"
   elseif kind=="Gatehouse"then role=model:GetAttribute("RTS_GateStatus")or"Closed"end
   local garrison=C.Garrison and C.Garrison.Buildings[kind]
   if garrison and(model:GetAttribute("RTS_GarrisonCount")or 0)>0 then
    vitals=vitals.." · "..(model:GetAttribute("RTS_GarrisonCount")or 0).."/"..garrison.Capacity.." inside"
   end
   if model:GetAttribute("RTS_Researching")then local research=C.Upgrades[model:GetAttribute("RTS_Researching")];role=(research and research.DisplayName or"RESEARCH").." · "..math.floor((model:GetAttribute("RTS_ResearchProgress")or 0)*100).."%"end
   if model:GetAttribute("RTS_UnloadStatus")then role="EXIT BLOCKED"end
  end
 elseif kind=="BeastTamer"and state.UnitCount==1 then
  role=(model:GetAttribute("RTS_MarkUntil")or 0)>workspace:GetServerTimeNow()and"PACK HUNTING"or"PACK FOLLOWING"
  vitals=math.ceil(hp).." HP · "..(model:GetAttribute("RTS_PackCount")or 0).."/2 hounds"
 elseif kind=="King"then role="KING · LOCKED COVENANT"end
 if not building then
  local work=state.UnitCount==1 and(model:GetAttribute("RTS_RepairWorkStatus")or model:GetAttribute("RTS_ReinforcementStatus")or model:GetAttribute("RTS_AttackApproachStatus"))
  if work then role=string.upper(work)
  elseif state.UnitCount==1 and(model:GetAttribute("RTS_RepairFailureUntil")or 0)>workspace:GetServerTimeNow()then role="REPAIR ROUTE BLOCKED · REPOSITION"
  elseif blocked>0 then role=state.UnitCount>1 and(blocked.." ROUTE(S) BLOCKED")or"ROUTE BLOCKED · REPOSITION"
  elseif state.UnitCount==1 then
   if model:GetAttribute("RTS_Repairing")==true then role="REPAIRING"
   elseif model:GetAttribute("RTS_Constructing")==true then role="BUILDING"
   elseif model:GetAttribute("RTS_WorkStatus")then role=string.upper(model:GetAttribute("RTS_WorkStatus"))
   elseif model:GetAttribute("RTS_NavigationState")=="Moving"then role="MOVING · "..string.upper(model:GetAttribute("RTS_TravelFormation101")or model:GetAttribute("RTS_Formation")or"Box")..(model:GetAttribute("RTS_TravelFormation101")and" · TRAVEL"or"")
   elseif model:GetAttribute("RTS_RepairTarget")then role="WAITING TO REPAIR"end
   local queued=model:GetAttribute("RTS_QueuedOrderCount101")or 0;if queued>0 then role..=" · +"..queued.." QUEUED"end
  end
 elseif hp<maxHP and model:GetAttribute("RTS_UnderConstruction")~=true then
  local ready=model:GetAttribute("RTS_RepairReadyAt")or 0
  local left=math.ceil(ready-workspace:GetServerTimeNow())
  if left>0 then role="REPAIR RECOVERY · "..left.."s"
  elseif model:GetAttribute("RTS_WallRepairProgress")then role="WALL REPAIR · "..math.floor(model:GetAttribute("RTS_WallRepairProgress")*100).."%"
  elseif model:GetAttribute("RTS_RepairStatus")then role=string.upper(model:GetAttribute("RTS_RepairStatus"))end
 end
 if not building and state.UnitCount==1 then
  if math.max(model:GetAttribute("RTS_FrostUntil")or 0,model:GetAttribute("RTS_FocusFrostUntil145")or 0)>workspace:GetServerTimeNow()then role..=" · FROST SLOWED"
  elseif(model:GetAttribute("RTS_BattleCryUntil")or 0)>workspace:GetServerTimeNow()then role..=" · BATTLE CRY"end
 end
 local researchBrief,researchText=Research.selection(C,model,workspace:GetServerTimeNow())
 local status=Research.status(model,workspace:GetServerTimeNow(),2)
 local fullStatus=Research.status(model,workspace:GetServerTimeNow());if fullStatus~=""then researchText=fullStatus..(researchText~=""and("\n"..researchText)or"")end
 if building or state.UnitCount==1 then if status~=""then vitals..=" · "..status end end
 if not building and state.UnitCount==1 and researchBrief and blocked==0 and #role<34 then role..=" · "..researchBrief end
 return {ResearchText=researchText,Name=name,Role=role,Vitals=vitals,Health=math.clamp(hp/math.max(1,maxHP),0,1),Blocked=blocked>0 or(model:GetAttribute("RTS_UnloadStatus")~=nil)}
end
return Summary
