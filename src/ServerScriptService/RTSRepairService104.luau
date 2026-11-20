-- Repair jobs share eligible work slots; travel and blocked faces never reserve active work.
local Repair={};Repair.__index=Repair
function Repair.new(o)
 return setmetatable({O=o,Jobs=setmetatable({},{__mode="k"}),Targets=setmetatable({},{__mode="k"}),Sequence=0},Repair)
end
function Repair:current(job)
 return self.Jobs[job.Unit]==job and job.Unit.Parent and self.O.Valid(job.Unit,job.Token)
end
function Repair:status(job,text,working)
 if not self:current(job)then return end
 job.Working=working==true
 job.Unit:SetAttribute("RTS_RepairWorkStatus",text)
 job.Unit:SetAttribute("RTS_Repairing",job.Working)
end
function Repair:dirty(job)
 local r=self.Targets[job.Target];if r then r.Dirty=true end
end
function Repair:releaseUnit(unit)
 local job=self.Jobs[unit];if not job then return end
 self.Jobs[unit]=nil
 local r=self.Targets[job.Target]
 if r then
  r.Jobs[unit]=nil;r.Dirty=true
  if next(r.Jobs)==nil then
   for _,c in ipairs(r.Connections)do c:Disconnect()end
   self.Targets[job.Target]=nil
   local t=job.Target;local text=t.Parent and t:GetAttribute("RTS_RepairStatus")
   if type(text)=="string"and text:sub(1,9)=="Repairing"then t:SetAttribute("RTS_RepairStatus","Repair paused")end
  end
 end
 if unit.Parent and unit:GetAttribute("RTS_CommandToken")==job.Token then
  if self.O.Cancel then self.O.Cancel(unit)end
  unit:SetAttribute("RTS_RepairTarget",nil);unit:SetAttribute("RTS_RepairStandPoint",nil)
  unit:SetAttribute("RTS_RepairWorkStatus",nil);unit:SetAttribute("RTS_Repairing",false);unit:SetAttribute("RTS_Busy",false)
 end
end
function Repair:reset()
 local units={};for u in pairs(self.Jobs)do units[#units+1]=u end
 for _,u in ipairs(units)do self:releaseUnit(u)end
 table.clear(self.Targets)
end
function Repair:targetRecord(target)
 local r=self.Targets[target];if r then return r end
 r={Jobs=setmetatable({},{__mode="k"}),Connections={},Dirty=true};self.Targets[target]=r
 r.Connections[1]=target:GetAttributeChangedSignal("RTS_LastDamagedAt"):Connect(function()
  r.Dirty=true
  for _,job in pairs(r.Jobs)do self:status(job,"Under fire · waiting for repair recovery",false)end
 end)
 r.Connections[2]=target.Destroying:Connect(function()
  local units={};for u in pairs(r.Jobs)do units[#units+1]=u end
  for _,u in ipairs(units)do self:releaseUnit(u)end
 end)
 return r
end
function Repair:funded(job)
 local t=job.Target;local state=self.O.State(job.Owner);local cfg=self.O.C.Repair
 if t:GetAttribute("RTS_BuildingType")=="LinkedWall"then
  return state.Gold>=math.max(0,(t:GetAttribute("RTS_MaxHealth")or 0)-(t:GetAttribute("RTS_Health")or 0))*cfg.GoldPerHP
 end
 return state.Gold>0
end
function Repair:eligible(job)
 return self:current(job)and not job.Moving and job.Target.Parent
  and job.Unit:GetAttribute("RTS_Garrisoned")~=true and self.O.Friendly(job.Owner,job.Target)
  and self.O.Ready(job.Target)and self.O.CanWork(job.Unit,job.Target)and self:funded(job)
end
function Repair:hasSlot(job)
 local r=self.Targets[job.Target];if not r or not self:eligible(job)then return false end
 for u in pairs(r.Slots or{})do local j=r.Jobs[u];if not j or not self:eligible(j)then r.Dirty=true;break end end
 if r.Dirty or os.clock()-(r.At or 0)>=.08 then
  local jobs={};for _,j in pairs(r.Jobs)do if self:current(j)then jobs[#jobs+1]=j end end
  table.sort(jobs,function(a,b)return a.Sequence<b.Sequence end)
  local slots={};local used=0
  local limit=job.Target:GetAttribute("RTS_BuildingType")=="LinkedWall"and 1 or self.O.C.Repair.MaxWorkers
  for _,j in ipairs(jobs)do if self:eligible(j)then
   slots[j.Unit]=true;used+=1;if used>=limit then break end
  end end
  r.Slots=slots;r.At=os.clock();r.Dirty=false
 end
 return r.Slots[job.Unit]==true
end
function Repair:start(owner,unit,target,token)
 local def=unit and self.O.C.Units[unit:GetAttribute("RTS_UnitType")]
 if not def or not def.CanRepair or not target or not target.Parent or not self.O.Owned(owner,unit)
  or not self.O.Friendly(owner,target)or target:GetAttribute("RTS_ObjectType")~="Building"
  or unit:GetAttribute("RTS_Garrisoned")==true or not self.O.Valid(unit,token)then return false end
 self:releaseUnit(unit);self.Sequence+=1
 local job={Owner=owner,Unit=unit,Target=target,Token=token,Sequence=self.Sequence,Rejected={},Failures=0}
 self.Jobs[unit]=job;local r=self:targetRecord(target);r.Jobs[unit]=job;r.Dirty=true
 unit:SetAttribute("RTS_RepairFailureUntil",nil);unit:SetAttribute("RTS_RepairRetryAfter",nil)
 unit:SetAttribute("RTS_Busy",true);unit:SetAttribute("RTS_RepairTarget",target:GetAttribute("RTS_NetworkId")or target.Name)
 self:status(job,"Approaching repairs",false)
 task.spawn(function()self:run(job)end);return true
end
function Repair:run(job)
 local unit,target=job.Unit,job.Target;local cfg=self.O.C.Repair;local workAt=os.clock()
 while self:current(job)and target.Parent do
  task.wait(.1)
  if not self:current(job)or not target.Parent then break end
  local hp,maxHP=target:GetAttribute("RTS_Health"),target:GetAttribute("RTS_MaxHealth")
  if not hp or not maxHP or hp<=0 or hp>=maxHP or target:GetAttribute("RTS_UnderConstruction")
   or not self.O.Friendly(job.Owner,target)then
   if hp and maxHP and hp>=maxHP then target:SetAttribute("RTS_RepairStatus",nil)end
   break
  end
  local now=os.clock();local dt=math.clamp(now-workAt,0,.2);workAt=now
  if not self.O.CanWork(unit,target)then
   self:status(job,"Finding a clear repair position",false);job.Moving=true;self:dirty(job)
   job.ApproachUntil=job.ApproachUntil or(now+24)
   local point=now<job.ApproachUntil and self.O.WorkPoint(unit,target,job.Rejected)
   unit:SetAttribute("RTS_RepairStandPoint",point or nil)
   local moved=point and self.O.Move(job.Owner,unit,point,job.Token,function()return self:current(job)and self.O.CanWork(unit,target)end,math.min(6,math.max(.1,job.ApproachUntil-os.clock())))
   job.Moving=false;self:dirty(job)
   if not self:current(job)or not target.Parent then break end
   if not moved or not self.O.CanWork(unit,target)then
    if point then job.Rejected[#job.Rejected+1]=point end
    job.Failures+=1
    if job.Failures>=5 or os.clock()>=job.ApproachUntil then
     unit:SetAttribute("RTS_RepairRetryAfter",os.clock()+5)
     unit:SetAttribute("RTS_RepairFailureUntil",workspace:GetServerTimeNow()+5)
     self.O.Info(job.Owner,"Repair route blocked. Clear space or move the worker to another side.")
     break
    end
    task.wait(.3)
   else job.Failures=0;job.ApproachUntil=nil;table.clear(job.Rejected);unit:SetAttribute("RTS_RepairStandPoint",nil)end
   workAt=os.clock();continue
  end
  job.ApproachUntil=nil;unit:SetAttribute("RTS_RepairStandPoint",nil)
  if not self.O.Ready(target)then
   local left=math.ceil(math.max(0,cfg.DamageLock-(os.clock()-(target:GetAttribute("RTS_LastDamagedAt")or -math.huge))))
   self:status(job,"Repair recovery · "..left.."s",false);continue
  end
  if not self:funded(job)then
   local wall=target:GetAttribute("RTS_BuildingType")=="LinkedWall"
   self:status(job,wall and("Need "..math.ceil((maxHP-hp)*cfg.GoldPerHP).."G for wall repair")or"More gold needed",false)
   continue
  end
  if not self:hasSlot(job)then self:status(job,"Waiting for a repair slot",false);continue end
  local state=self.O.State(job.Owner)
  if target:GetAttribute("RTS_BuildingType")=="LinkedWall"then
   self:status(job,"Repairing wall",true);self.O.Wall(job.Owner,target,dt)
  else
   local rate=(unit:GetAttribute("RTS_UnitType")=="Builder"and cfg.BuilderRate or cfg.RepairmanRate)*self.O.Efficiency(job.Owner)
   local restore=math.min(maxHP-hp,rate*dt,math.max(0,state.Gold)/cfg.GoldPerHP)
   if restore>0 then
    self:status(job,"Repairing",true);state.Gold-=restore*cfg.GoldPerHP
    target:SetAttribute("RTS_Health",hp+restore);target:SetAttribute("RTS_RepairStatus","Repairing · "..cfg.MaxWorkers.." workers maximum")
   else self:status(job,"More gold needed",false)end
  end
 end
 if self.Jobs[unit]==job then self:releaseUnit(unit)end
end
return Repair
