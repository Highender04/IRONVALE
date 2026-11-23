-- No independent scheduler, remotes or second balance table. Development ticks this service.
local S={};S.__index=S
local function alive(x)
 if not x or not x.Parent then return false end
 local h=x:FindFirstChildOfClass("Humanoid")
 return h and h.Health>0 or not h and(x:GetAttribute("RTS_Health")or 0)>0
end
function S.new(o)return setmetatable({O=o,Burns={}},S)end
function S:eligible(attacker,target)
 if not alive(target)or target:GetAttribute("RTS_ObjectType")~="Unit"or target:GetAttribute("RTS_Garrisoned")==true then return false end
 local d=self.O.C.Units[target:GetAttribute("RTS_UnitType")]
 if not d or(d.MovementLayer and d.MovementLayer~="Ground")or(d.TargetLayer and d.TargetLayer~="Ground")then return false end
 local team=self.O.Team(target)
 return team>0 and team~=self.O.Team(attacker)and self.O.Valid(attacker,target)
end
function S:ammunition(attacker)
 if not attacker or not attacker.Parent or attacker:GetAttribute("RTS_UnitType")~="Crossbowman"then return end
 local owner=self.O.Owner(attacker)
 if not owner or not self.O.Playing(owner)then return end
 if self.O.Has(owner,"WarArrows")then return "WarArrows"end
 if self.O.Has(owner,"BodkinPractice")then return "BodkinPractice"end
end
function S:aiChoices(units,enemies)
 local c=self.O.C.TacticalResearch142;local count=0
 for _,u in units do if alive(u)and u:GetAttribute("RTS_UnitType")=="Crossbowman"then count+=1 end end
 if count<c.AIMinimumCrossbows then return{WarArrows=false,BodkinPractice=false}end
 local owner;for _,u in units do if alive(u)then owner=self.O.Owner(u);if owner then break end end end
 local cells={};local crowded=false;local seen=0
 for _,u in enemies do
  if owner and alive(u)and self.O.CanSee(owner,u)then
   local p=self.O.Point(u)
   if p then
    local key=math.floor(p.X/c.AICrowdCell)..":"..math.floor(p.Z/c.AICrowdCell)
    cells[key]=(cells[key]or 0)+1;if cells[key]>=c.AICrowdThreshold then crowded=true;break end
    seen+=1;if seen>=64 then break end
   end
  end
 end
 return {WarArrows=count*10+(crowded and 0 or 15),BodkinPractice=count*10+(crowded and 15 or 0)}
end
function S:clear(target)
 self.Burns[target]=nil
 if target.Parent then target:SetAttribute("RTS_BurningUntil142",nil)end
end
-- pass 201: fire bolts also set enemy buildings alight
function S:burnableBuilding(attacker,target)
 local team=alive(target)and target:GetAttribute("RTS_ObjectType")=="Building"and self.O.Team(target)
 return team and team>0 and team~=self.O.Team(attacker)
end
function S:impact(attacker,target,damage,origin,hit,ammunition)
 if ammunition==nil or self:ammunition(attacker)~=ammunition then return end
 if not self:eligible(attacker,target)and not(ammunition=="WarArrows"and self:burnableBuilding(attacker,target))then return end
 if typeof(damage)~="number"or damage~=damage or damage<=0 or damage==math.huge then return end
 local c=self.O.C.TacticalResearch142;local t=self.O.Now()
 if ammunition=="WarArrows"then
  local focus=self.O.Focus145 and self.O.Focus145()
  if focus then focus:burn(attacker,target,damage*c.BurnDamageFraction,c.BurnSeconds);return end
  local dps=damage*c.BurnDamageFraction/c.BurnSeconds
  local j=self.Burns[target]
  if j and(j.Epoch~=self.O.Epoch()or j.Team~=self.O.Team(target)or j.Until<=t)then self:clear(target);j=nil end
  if not j then j={Last=t,Dps=dps,Attacker=attacker,Owner=self.O.Owner(attacker),Team=self.O.Team(target),Epoch=self.O.Epoch()};self.Burns[target]=j
  elseif dps>j.Dps then j.Dps=dps;j.Attacker=attacker;j.Owner=self.O.Owner(attacker)end
  j.Until=t+c.BurnSeconds;target:SetAttribute("RTS_BurningUntil142",j.Until)
  return
 end
 if ammunition~="BodkinPractice"or typeof(origin)~="Vector3"or typeof(hit)~="Vector3"then return end
 local delta=Vector3.new(hit.X-origin.X,0,hit.Z-origin.Z)
 if delta.Magnitude<.1 then return end
 local direction=delta.Unit;local centre=hit+direction*c.PierceDistance*.5
 local owner=self.O.Owner(attacker);local best,bestAt,bestDistance=nil,nil,math.huge
 for _,candidate in self.O.Query(centre,c.PierceDistance,"Unit")do
  if candidate~=target and self:eligible(attacker,candidate)and self.O.CanSee(owner,candidate)then
   local at=self.O.Point(candidate);local offset=at and at-hit
   local along=offset and Vector3.new(offset.X,0,offset.Z):Dot(direction)or -1
   local side=offset and(Vector3.new(offset.X,0,offset.Z)-direction*along).Magnitude or math.huge
   if along>.25 and along<=c.PierceDistance and side<=c.PierceWidth and math.abs(offset.Y)<=4 and along<bestDistance
    and self.O.Sight(attacker,candidate,origin,at)and self.O.Sight(attacker,candidate,hit,at)then
    best,bestAt,bestDistance=candidate,at,along
   end
  end
 end
 if best then
  self.O.Damage(best,self.O.RawDamage(attacker,best)*c.PierceDamageFraction,attacker,"Direct",true)
  self.O.Trace(hit,bestAt)
 end
end
function S:tick()
 local t=self.O.Now()
 for target,j in self.Burns do
  if not alive(target)or target:GetAttribute("RTS_Garrisoned")==true or j.Epoch~=self.O.Epoch()or self.O.Team(target)~=j.Team or not self.O.Playing(j.Owner)then self:clear(target)
  else
   local step=math.max(0,math.min(t,j.Until)-j.Last);j.Last=math.min(t,j.Until)
   if step>0 then self.O.Damage(target,j.Dps*step,j.Attacker.Parent and j.Attacker or nil,"Direct",true)end
   if t>=j.Until or not alive(target)then self:clear(target)end
  end
 end
end
function S:reset()
 for target in self.Burns do if target.Parent then target:SetAttribute("RTS_BurningUntil142",nil)end end
 table.clear(self.Burns)
end
return S
