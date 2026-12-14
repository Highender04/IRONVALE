-- All eight tactical effects share semantic cues and the existing authoritative damage rules.
local S={};S.__index=S
local Rules=require(game.ReplicatedStorage.RTS.RTSSpellRules119)
local Signal=require(script.Parent.RTSSpellSignals119)
local function now()return workspace:GetServerTimeNow()end
local function alive(u)return u and u.Parent and(u:GetAttribute("RTS_Health")or 0)>0 end
function S.new(o)return setmetatable({O=o,Zones={}},S)end
function S:reset()
 for _,z in self.Zones do if z.Visual then z.Visual:Destroy()end end;table.clear(self.Zones)
end
function S:units(pos,radius,fn)
 for _,u in self.O.Units:GetChildren()do
  if alive(u)and(u:GetAttribute("RTS_TargetLayer")or"Ground")=="Ground"and u:GetAttribute("RTS_Garrisoned")~=true and Rules.distance(u:GetPivot().Position,pos)<=radius then fn(u)end
 end
end
function S:cast(id,p,b,pos,def)
 if not Rules.Meta[id]then return false end
 local epoch=self.O.Epoch();local team=self.O.Team(b)
 local function valid()return epoch==self.O.Epoch()and self.O.Playing(p)end
 local function cue(phase,duration)return Signal.emit(self.O.Effects,id,phase,pos,def,duration)end
 if id=="HealingAura"then
  local visual=cue("Zone",def.Duration)
  self.Zones[#self.Zones+1]={Owner=p,Team=team,Epoch=epoch,Position=pos,End=now()+def.Duration,Next=now()+1,Heal=def.HealPerSecond,Radius=def.Radius,Visual=visual}
 elseif id=="Rally"or id=="BattleCry"or id=="FrostNova"or id=="Mending"then
  cue("Impact",1.6) -- pass 226: long enough for the new animations
  self:units(pos,def.Radius,function(u)
   local friendly=self.O.Team(u)==team;local unit=self.O.C.Units[u:GetAttribute("RTS_UnitType")]
   if id=="Rally"and friendly then u:SetAttribute("RTS_RallySpellUntil",math.max(u:GetAttribute("RTS_RallySpellUntil")or 0,now()+def.Duration))
   elseif id=="BattleCry"and friendly and unit and(unit.AttackDamage or 0)>0 then u:SetAttribute("RTS_BattleCryUntil",math.max(u:GetAttribute("RTS_BattleCryUntil")or 0,now()+def.Duration))
   elseif id=="FrostNova"and not friendly and self.O.Team(u)>0 and u:GetAttribute("RTS_Flying")~=true then u:SetAttribute("RTS_FrostUntil",math.max(u:GetAttribute("RTS_FrostUntil")or 0,now()+def.Duration))
   elseif id=="Mending"and friendly and(u:GetAttribute("RTS_MendingResistUntil")or 0)<=now()then -- pass 225: works mid-fight
    local hum=u:FindFirstChildOfClass("Humanoid");if hum and hum.Health>0 then u:SetAttribute("RTS_MendingResistUntil",now()+8);hum.Health=math.min(hum.MaxHealth,hum.Health+def.Heal)end
   end
  end)
 else
  cue("Warning",def.Delay)
  task.delay(def.Delay,function()
   if not valid()then return end
   cue("Impact",1.6)
   self:units(pos,def.Radius,function(u)
    if self.O.Team(u)~=team and self.O.Team(u)>0 then
     if id=="Cinder"and(u:GetAttribute("RTS_CinderResistUntil")or 0)>now()then return end
     if id=="Cinder"then u:SetAttribute("RTS_CinderResistUntil",now()+6)end
     local d=Rules.distance(u:GetPivot().Position,pos);local falloff=id=="Meteor"and(1-.65*math.clamp(d/def.Radius,0,1))or 1
     local amount=def.Damage
     if def.SiegeDamage and(self.O.C.Units[u:GetAttribute("RTS_UnitType")]or{}).CombatClass=="Siege"then amount=def.SiegeDamage end -- pass 226: Siegebreaker
     self.O.Damage(u,amount*falloff,b.Parent and b or nil,"Splash")
    end
   end)
   if id=="Meteor"then
    for _,folder in {self.O.Buildings,self.O.Castles}do if folder then for _,target in folder:GetChildren()do
     if alive(target)and self.O.Team(target)>0 and self.O.Team(target)~=team then
      local d=Rules.distance(target:GetPivot().Position,pos)
      if d<=def.Radius then self.O.Damage(target,def.BuildingDamage*(1-.65*d/def.Radius),b.Parent and b or nil,"Splash")end
     end
    end end end
   end
  end)
 end
 return true
end
function S:tick()
 local t=now()
 for i=#self.Zones,1,-1 do local z=self.Zones[i]
  if z.Epoch~=self.O.Epoch()or t>=z.End or not self.O.Playing(z.Owner)then
   if z.Visual then z.Visual:Destroy()end;table.remove(self.Zones,i)
  elseif t>=z.Next then
   z.Next=t+1
   self:units(z.Position,z.Radius,function(u)
    if self.O.Team(u)~=z.Team or(u:GetAttribute("RTS_AuraHealedAt")or 0)>t-.95 then return end
    local h=u:FindFirstChildOfClass("Humanoid");if not h or h.Health<=0 then return end
    local amount=z.Heal*(os.clock()-(u:GetAttribute("RTS_LastDamagedAt")or -math.huge)<3 and .5 or 1)
    u:SetAttribute("RTS_AuraHealedAt",t);h.Health=math.min(h.MaxHealth,h.Health+amount)
   end)
  end
 end
end
return S
