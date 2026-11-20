-- Production muster owns one cancellable order. Commander rallies track their living leader until arrival.
local Service={};Service.__index=Service
local function flatDistance(a,b)return Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude end
local function alive(o)return typeof(o)=="Instance"and o.Parent~=nil and(o:GetAttribute("RTS_Health")or 0)>0 end
function Service.new(o)return setmetatable({O=o,Jobs=setmetatable({},{__mode="k"}),Sequence=0},Service)end
function Service:current(job)
 local u=job.Unit
 return self.Jobs[u]==job and alive(u)
  and u:GetAttribute("RTS_Garrisoned")~=true and u:GetAttribute("RTS_CommandToken")==job.Token
  and self.O.Epoch()==job.Epoch and self.O.Active(job.Owner)
end
function Service:cancel(unit,expected)
 local job=self.Jobs[unit];if expected and job~=expected then return false end;self.Jobs[unit]=nil
 if unit.Parent then
  unit:SetAttribute("RTS_ReinforcementStatus",nil)
  if job and unit:GetAttribute("RTS_CommandToken")==job.Token then unit:SetAttribute("RTS_Busy",false)end
 end
end
function Service:reset()
 local units={};for u in pairs(self.Jobs)do units[#units+1]=u end
 for _,u in ipairs(units)do self:cancel(u)end
end
function Service:commander(job)
 local c=job.Commander
 if alive(c)and c:GetAttribute("RTS_UnitType")=="Commander"and c:GetAttribute("RTS_Garrisoned")~=true
  and c:GetAttribute("RTS_OwnerUserId")==job.Unit:GetAttribute("RTS_OwnerUserId")
  and c:GetAttribute("RTS_NetworkId")==job.Unit:GetAttribute("RTS_CommanderId")then return c end
end
function Service:refresh(job)
 if not job.Commander then return false end
 local c=self:commander(job)
 if not c then
  job.Commander=nil;job.Anchor=job.FallbackAnchor;job.Explicit=job.FallbackExplicit
  job.Rejected=nil;job.Attempts=0;job.FellBack=true
  return true
 end
 local p=c:GetPivot().Position
 local changed=flatDistance(p,job.Anchor)>6 or math.abs(p.Y-job.Anchor.Y)>3
 job.Anchor=p
 if changed then job.Rejected=nil end
 return changed
end
function Service:joined(job)
 local c=self:commander(job);if not c then return false end
 local a,b=job.Unit:GetPivot().Position,c:GetPivot().Position
 return flatDistance(a,b)<=12 and math.abs(a.Y-b.Y)<=6
end
function Service:prepare(owner,unit,building,anchor,commander)
 if not unit or not unit.Parent or not self.O.Active(owner)then return end
 local explicit=typeof(anchor)=="Vector3"
 if not explicit then
  if unit:GetAttribute("RTS_MovementLayer")then return end
  local from=unit:GetPivot().Position;local centre=building:GetPivot().Position
  local delta=Vector3.new(from.X-centre.X,0,from.Z-centre.Z)
  anchor=from+(delta.Magnitude>.1 and delta.Unit or Vector3.new(0,0,-1))*7
 end
 self:cancel(unit);self.Sequence+=1
 local job={Owner=owner,Unit=unit,Anchor=anchor,FallbackAnchor=anchor,FallbackExplicit=explicit,
  Origin=unit:GetPivot().Position,Explicit=explicit,Commander=commander,
  Token=unit:GetAttribute("RTS_CommandToken"),Epoch=self.O.Epoch(),Sequence=self.Sequence,Attempts=0,At=0,
  Deadline=commander and(os.clock()+120)or not explicit and(os.clock()+12)or nil,
  AttemptLimit=not explicit and 8 or 3}
 self:refresh(job);self.Jobs[unit]=job
 unit:SetAttribute("RTS_Busy",true)
 unit:SetAttribute("RTS_ReinforcementStatus",job.Commander and"Joining Commander"or(explicit and"Preparing rally"or"Clearing the entrance"))
end
function Service:reserved(job)
 local points={};local u=job.Unit;local team=u:GetAttribute("RTS_TeamId")
 for _,other in ipairs(self.O.Units:GetChildren())do
  if other~=u and other.Parent and other.PrimaryPart and(other:GetAttribute("RTS_Health")or 0)>0
   and other:GetAttribute("RTS_Garrisoned")~=true and other:GetAttribute("RTS_TeamId")==team
   and not other:GetAttribute("RTS_MovementLayer")then
   local at=other:GetAttribute("RTS_OrderDestination")
   if typeof(at)~="Vector3"then at=other:GetPivot().Position end
   points[#points+1]={Position=at,Radius=self.O.Planner:bodyRadius(other)}
  end
 end
 return points
end
function Service:step()
 local jobs={};for _,job in pairs(self.Jobs)do jobs[#jobs+1]=job end
 table.sort(jobs,function(a,b)return a.Sequence<b.Sequence end)
 local processed=0
 for _,job in ipairs(jobs)do
  local u=job.Unit
  if not self:current(job)then self:cancel(u,job)
  elseif job.Deadline and os.clock()>job.Deadline then
   self:cancel(u,job);self.O.NewToken(u);u:SetAttribute("RTS_Busy",false)
   u:SetAttribute("RTS_ReinforcementStatus",job.Commander and"Commander approach blocked · give an order"or"Exit blocked · give an order")
  elseif not job.Moving and os.clock()>=job.At then
   processed+=1;if processed>8 then break end
   self:refresh(job)
   if job.Commander and self:joined(job)then self:cancel(u,job);continue end
   local positions=self.O.Planner:plan({u},job.Anchor,function()return Vector3.zero end,{
    MaxSurfaceProbes=48,Yield=true,ReservedPositions=self:reserved(job),Valid=function()return self:current(job)end,
    Accept=function(p)
     for _,bad in ipairs(job.Rejected or{})do if math.abs(p.Y-bad.Y)<4 and flatDistance(p,bad)<3 then return false end end
     if job.Commander then return flatDistance(p,job.Anchor)<=10 end
     return job.Explicit or flatDistance(p,job.Origin)<=12 and self.O.Clear(u,job.Origin,p)
    end,
   })
   if not self:current(job)then self:cancel(u,job);continue end
   local at=positions[1]
   if at then
    self.Jobs[u]=nil
    local token=self.O.NewToken(u)
    job.Token=token;job.Moving=true;self.Jobs[u]=job
    local plannedAnchor=job.Anchor;local from=u:GetPivot().Position
    local dynamic=job.Commander~=nil
    u:SetAttribute("RTS_Busy",true);u:SetAttribute("RTS_OrderDestination",at)
    u:SetAttribute("RTS_ReinforcementStatus",dynamic and"Joining Commander"or(job.FellBack and"Commander unavailable · moving to rally"or(job.Explicit and"Moving to rally"or"Clearing the entrance")))
    task.spawn(function()
     local refresh
     if dynamic then refresh=function()
      local c=self:commander(job)
      return not c or self:joined(job)or flatDistance(c:GetPivot().Position,plannedAnchor)>6
       or math.abs(c:GetPivot().Position.Y-plannedAnchor.Y)>3
     end end
     local executed,ok=pcall(self.O.Move,job.Owner,u,at,token,refresh)
     if not executed then warn("[RTS REINFORCEMENT] Movement callback failed: "..tostring(ok));ok=false end
     if self:current(job)then
      local changed=self:refresh(job)
      local progressed=flatDistance(from,u:GetPivot().Position)>2
      if job.Commander and self:joined(job)or ok and not job.Commander and not changed then self:cancel(u,job)
      elseif changed or job.Commander and(executed and(ok or progressed))then
       job.Moving=false;job.At=os.clock()+.1;u:SetAttribute("RTS_Busy",true)
      else
       job.Moving=false;job.Attempts+=1;job.Rejected=job.Rejected or{};table.insert(job.Rejected,at);job.At=os.clock()+.5
       if job.Attempts>=(job.AttemptLimit or 3)then self:cancel(u,job);u:SetAttribute("RTS_ReinforcementStatus","Exit blocked · give an order")
       else u:SetAttribute("RTS_Busy",true);u:SetAttribute("RTS_ReinforcementStatus","Exit blocked · finding clear ground")end
      end
     end
    end)
   else
    job.Attempts+=1;job.At=os.clock()+.5
    if job.Attempts>=(job.AttemptLimit or 3)then
     self:cancel(u,job);u:SetAttribute("RTS_ReinforcementStatus","Exit crowded · give an order")
     if job.Explicit then self.O.Info(job.Owner,"Rally area is crowded or blocked. The recruit is waiting safely at its production building.")end
    else u:SetAttribute("RTS_ReinforcementStatus","Waiting for clear ground")end
   end
  end
 end
end
return Service
