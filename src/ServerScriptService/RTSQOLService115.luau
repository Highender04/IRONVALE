-- Authoritative extensions to existing production, order and army services.
local S={};S.__index=S
local function alive(o)return typeof(o)=="Instance"and o.Parent~=nil and(o:GetAttribute("RTS_Health")or 0)>0 end
function S.new(o)return setmetatable({O=o},S)end
function S:producers(player,objects,kind)
 local result,seen={},{}
 for _,b in objects do if not seen[b]and alive(b)and self.O.OwnsProducer(player,b)then
  local list=self.O.TrainingList(b)
  if list and(not kind or table.find(list,kind))then seen[b]=true;result[#result+1]=b end
 end end
 return result
end
function S:workload(player,b)
 local q=self.O.Queues[b];local total=0
 if q then
  local item=q.ActiveItem
  if item and not item.Cancelled then total+=(item.TrainTime or 1)*(1-(b:GetAttribute("RTS_TrainingProgress")or 0))end
  for _,v in q.Items do if not v.Cancelled then total+=v.TrainTime or 1 end end
 end
 return total/math.max(.1,self.O.Speed(player,b))
end
function S:handle(player,command,objects,position,target)
 local o=self.O
 if command=="RecruitBatch"then
  if typeof(target)~="table"or typeof(target.Kind)~="string"or typeof(target.Count)~="number"or target.Count~=target.Count then return true end
  local count=math.clamp(math.floor(target.Count),1,5);local list=self:producers(player,objects,target.Kind)
  local trained,why=0,"No completed production building can train this unit."
  for _=1,count do
   table.sort(list,function(a,b)local x,y=self:workload(player,a),self:workload(player,b);if x~=y then return x<y end;return tostring(a:GetAttribute("RTS_NetworkId"))<tostring(b:GetAttribute("RTS_NetworkId"))end)
   local accepted=false
   for _,b in list do local ok,msg=o.Train(player,target.Kind,b);if ok then trained+=1;accepted=true;break else why=msg or why end end
   if not accepted then break end
  end
  o.Info(player,trained>0 and("Queued "..trained.." "..((o.C.Units[target.Kind]or{}).DisplayName or target.Kind)..(trained<count and(" · "..why)or""))or why)
  o.Send();return true
 elseif command=="RallyCommander"or command=="ClearRallyGroup"then
  return true -- Legacy recruitment-rally requests are intentionally disabled.
 elseif command=="RemoveLastOrder"or command=="RemoveQueued"then
  for _,u in objects do if alive(u)and o.Owned(player,u)and u:GetAttribute("RTS_ObjectType")=="Unit"then
   local q=o.OrderQueues[u]
   if q then
    if command=="RemoveLastOrder"then table.remove(q)
    elseif typeof(target)=="table"and typeof(target.Id)=="number"then for i=#q,1,-1 do if q[i].Id115==target.Id then table.remove(q,i);break end end end
    o.Publish(u)
   end
  end end
  return true
 elseif command=="ClearBuildQueue"or command=="PrioritizeBuild"then
  for _,u in objects do if alive(u)and o.Owned(player,u)and u:GetAttribute("RTS_UnitType")=="Builder"and not u:GetAttribute("RTS_Garrisoned")then
   if command=="ClearBuildQueue"then o.Construction:cancelQueued(u)
   elseif alive(target)and o.Owned(player,target)and target:GetAttribute("RTS_UnderConstruction")==true then
    local ok=o.Construction:prioritize(player,u,target);o.Info(player,ok and"Builder prioritizing this site."or"No reachable working position at this site.")
   end
  end end
  return true
 elseif command=="DefendArea"or command=="GuardUnit"or command=="AssistArea"then
  if command=="GuardUnit"and(not alive(target)or not o.Owned(player,target)or target:GetAttribute("RTS_ObjectType")~="Unit")then o.Info(player,"Choose a friendly unit to guard.");return true end
  for _,u in objects do if alive(u)and o.Owned(player,u)and u:GetAttribute("RTS_ObjectType")=="Unit"and not u:GetAttribute("RTS_Garrisoned")and not u:GetAttribute("RTS_OutpostGuard")then
   local d=o.C.Units[u:GetAttribute("RTS_UnitType")]or{}
   if command=="AssistArea"then
    if d.CanBuild then u:SetAttribute("RTS_AssistAnchor115",u:GetPivot().Position);o.Info(player,"Idle assistance limited to this area. A manual move clears it.")end
   else
    o.OrderQueues[u]=nil;o.Construction:cancelQueued(u);local token=o.Stop(u)
    u:SetAttribute("RTS_GuardTarget115",nil);u:SetAttribute("RTS_DefendAnchor115",nil);u:SetAttribute("RTS_AssistAnchor115",nil)
    u:SetAttribute("RTS_DeliberateDefense115",true);u:SetAttribute("RTS_Stance","Defensive")
    if command=="DefendArea"then u:SetAttribute("RTS_DefendAnchor115",u:GetPivot().Position);u:SetAttribute("RTS_Busy",false)
    elseif u~=target then u:SetAttribute("RTS_GuardTarget115",target:GetAttribute("RTS_NetworkId"));o.Follow(player,u,target,token)
    else u:SetAttribute("RTS_DeliberateDefense115",nil);u:SetAttribute("RTS_Busy",false)end
   end
  end end
  return true
 end
 return false
end
return S
