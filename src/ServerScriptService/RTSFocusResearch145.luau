-- Capability research shares the authoritative combat path, spatial index and development tick.
local F={};F.__index=F
local Http=game:GetService("HttpService")
local Combat=require(game.ReplicatedStorage.RTS.RTSCombatRules)
local Forge=require(game.ReplicatedStorage.RTS.RTSForge36)
F.Supported={Hit={Fire=true,Poison=true,Bleed=true,Frost=true,Sabotage=true,SelfWard=true,Charge=true,FireCloud=true,PoisonCloud=true,FrostCloud=true,Lightning=true,Cleave=true,Quake=true,Pierce=true,Steel=true,Blood=true},Defense={Ward=true,Reflect=true,Snare=true},Aura={Heal=true,Cleanse=true,Ward=true,Foundation=true,RepairWard=true,RecruitWard=true},Capability={InvestmentRefund=true}}
local colors={Blood=Color3.fromRGB(226,64,68),Fire=Color3.fromRGB(238,145,62),Poison=Color3.fromRGB(126,193,82),Bleed=Color3.fromRGB(181,83,83),Frost=Color3.fromRGB(130,207,225),Lightning=Color3.fromRGB(178,190,255),Ward=Color3.fromRGB(208,189,126),Smoke=Color3.fromRGB(160,170,177),Cleanse=Color3.fromRGB(174,220,178)}
local function health(x)
 local h=x and x:FindFirstChildOfClass("Humanoid")
 return h and h.Health or x and(x:GetAttribute("RTS_Health")or 0)or 0,h
end
local function alive(x)return x and x.Parent and health(x)>0 end
local function flat(a,b)return Vector3.new(a.X-b.X,0,a.Z-b.Z).Magnitude end
local function layer(x)return x:GetAttribute("RTS_MovementLayer")or x:GetAttribute("RTS_TargetLayer")or"Ground"end
function F.new(o)
 for _,id in o.C.UpgradeOrder do local f=o.C.Upgrades[id].Focus145;local e=f and f.Effect;if e then assert(F.Supported[e.Trigger]and F.Supported[e.Trigger][e.Mode],"Missing research handler: "..id)end end
 return setmetatable({O=o,Records=setmetatable({},{__mode="k"}),Touched=setmetatable({},{__mode="k"}),Dots=setmetatable({},{__mode="k"}),Wards=setmetatable({},{__mode="k"}),WardRecovery=setmetatable({},{__mode="k"}),HealRecovery=setmetatable({},{__mode="k"}),Forged=setmetatable({},{__mode="k"}),Queue={},Index=1,Applying=false},F)
end
-- pass 201: techniques stack; a later doctrine adds to the earlier one instead of switching it off
function F:enabled(p,id,source)
 return self.O.Has(p,id)
end
function F:projectile(source)
 local p=self:owner(source);if not p then return end
 local r=self:record(source)
 local priority={Blood=2,Lightning=6,Poison=5,PoisonCloud=5,Frost=4,FrostCloud=4,Fire=3,FireCloud=3,Bleed=1}
 local best,rank=nil,0
 for _,id in r.Ids do local e=self.O.C.Upgrades[id].Focus145.Effect
  if e and e.Trigger=="Hit"and self:enabled(p,id,source)and(e.Forge or self:ready(r,id,e))and(priority[e.Mode]or 0)>rank
   and(not e.Every or((r.Counts[id]or 0)+1)%e.Every==0)then best,rank=e.Mode,priority[e.Mode]end
 end
 if best then local element=best:gsub("Cloud","");return colors[element],element end
end
function F:owner(x)
 local p=x and self.O.Owner(x)
 return p and self.O.Playing(p)and p or nil
end
-- Pass 237, the Blacksmith's damage types. An owner's choices, read at most once a second.
function F:forged(x)
 local p=self:owner(x);if not p then return end
 local t=self.O.Now();local set=self.Forged[p]
 if not set or t-set.At>1 then
  set={At=t};self.Forged[p]=set
  local function has(id)return self.O.Has(p,id)end
  for _,slot in Forge.Order do local choice=Forge.choice(slot,has);if choice then set[slot]={Choice=choice,Level=Forge.level(slot,has),Power=Forge.power(slot,has,choice)}end end
 end
 return set
end
function F:forge(x)
 local slot=Forge.WeaponOf[x:GetAttribute("RTS_UnitType")or x:GetAttribute("RTS_BuildingType")]
 local set=slot and x:GetAttribute("RTS_OutpostGuard")~=true and self:forged(x)
 return set and set[slot]
end
-- A rune shield weakens every damage type except Steel and Blood.
function F:resist(target)
 local set=Forge.ArmourOf[target:GetAttribute("RTS_UnitType")]and self:forged(target);local a=set and set.Armour
 return a and a.Choice=="Ward"and 1-Forge.Choices.Ward.Resist[a.Level]or 1
end
-- Extra damage on the hit itself.
function F:bonus(source,target)
 local w=self:forge(source);if not w then return 1 end
 local share=Forge.Choices[w.Choice].Share*w.Power
 if w.Choice=="Steel"then return 1+share end
 if w.Choice=="Fire"and target:GetAttribute("RTS_ObjectType")=="Building"or w.Choice=="Frost"and(target:GetAttribute("RTS_FocusFrostUntil145")or 0)>self.O.Now()then return 1+share*self:resist(target)end
 return 1
end
-- What happens after the hit.
function F:strike(source,target,raw,category,e,id,r)
 local w=self:forge(source);if not w then return end
 local d,t=Forge.Choices[w.Choice],self.O.Now();local unit=target:GetAttribute("RTS_ObjectType")=="Unit"
 if e.Mode=="Blood"then
  local hp,h=health(source);local max=source:GetAttribute("RTS_MaxHealth")or 0
  if hp>0 and hp<max then hp=math.min(max,hp+raw*d.Share*w.Power);if h then h.Health=hp else source:SetAttribute("RTS_Health",hp)end end
 elseif e.Mode=="Lightning"then
  if self:ready(r,id,e)then self:commit(r,id,source);self:proc(source,target,raw*w.Power,category,e)end
 elseif e.Mode=="Frost"then if unit then self:frost(source,target,d.Slow*w.Power*self:resist(target))end
 elseif unit and(e.Mode=="Fire"or e.Mode=="Poison")and t-(r.At[id]or-math.huge)>=1.5 then
  r.At[id]=t
  if e.Mode=="Fire"then self:dot(source,target,raw*d.Burn*w.Power*self:resist(target),3,"Fire","Direct")
  else self:dot(source,target,math.min((target:GetAttribute("RTS_MaxHealth")or 0)*d.Share,raw*4)*w.Power*self:resist(target),4,"Poison","Direct")end
 end
end
function F:record(x)
 local r=self.Records[x];if r then return r end
 local kind=x:GetAttribute("RTS_UnitType")or x:GetAttribute("RTS_BuildingType")
 local keys={kind};local def=self.O.C.Units[kind]
 if def and def.MovementLayer=="Sea"and not def.NoResearchUpgrades then keys[#keys+1]="@Sea";if(def.AttackDamage or 0)>0 then keys[#keys+1]="@ArmedSea"end end
 r={Ids={},At={},Counts={},TravelAt={},Travel=0,Position=self.O.Point(x),SampleAt=self.O.Now()}
 for _,key in keys do for _,id in self.O.C.FocusIndex145[key]or{}do r.Ids[#r.Ids+1]=id end end
 self.Records[x]=r;return r
end
function F:sample(x,r)
 local at=self.O.Point(x);local t=self.O.Now()
 if at and r.Position then
  local d=flat(at,r.Position);local def=self.O.C.Units[x:GetAttribute("RTS_UnitType")]
  local maximum=(def and def.WalkSpeed or 0)*math.min(3,math.max(0,t-r.SampleAt))*1.6+3
  if d<=maximum then r.Travel+=d end -- Teleports and spammed orders do not count as a charge.
 end
 r.Position=at;r.SampleAt=t
end
function F:ready(r,id,e)
 local t=self.O.Now()
 if t-(r.At[id]or -math.huge)<(e.Cooldown or 6)then return false end
 if e.Travel and r.Travel-(r.TravelAt[id]or 0)<e.Travel then return false end
 return true
end
function F:publish(source,r)
 if not source.Parent then return end
 local p=self:owner(source);if not p then source:SetAttribute("RTS_ResearchLoadout147",nil);return end
 r=r or self:record(source)
 local w=self:forge(source);local element=w and w.Choice or nil -- everyone can see it: weapons glow in this colour
 if source:GetAttribute("RTS_ForgeElement")~=element then source:SetAttribute("RTS_ForgeElement",element)end
 local rows={}
 for _,id in r.Ids do if self:enabled(p,id,source)then
  local f=self.O.C.Upgrades[id].Focus145;local e=f.Effect
  if e and e.Trigger~="Capability"or f.Capability=="Crossbow142"then
   local at=e and r.At[id]and(r.At[id]+(e.Cooldown or 6))or 0
   if e and e.Trigger=="Defense"and e.Mode=="Ward"then at=math.max(at,self.WardRecovery[source]or 0)end
   local hits=e and e.Every and(e.Every-(r.Counts[id]or 0)%e.Every)or 0
   local travel=e and e.Travel and r.Travel-(r.TravelAt[id]or 0)<e.Travel and 1 or 0
   local condition=0
   if e and e.Mode=="Foundation"and source:GetAttribute("RTS_Constructing")~=true then condition=1
   elseif e and e.Mode=="RepairWard"and source:GetAttribute("RTS_Repairing")~=true then condition=2
   elseif e and e.HornOnly and(source:GetAttribute("RTS_HornPlayingUntil")or 0)<=self.O.Now()then condition=3
   elseif e and e.Quiet and not self:quiet(source)then condition=4 end
   rows[#rows+1]={id,at,hits,travel,condition};if #rows>=16 then break end
  end
 end end
 local value=#rows>0 and Http:JSONEncode(rows)or nil
 if source:GetAttribute("RTS_ResearchLoadout147")~=value then source:SetAttribute("RTS_ResearchLoadout147",value)end
 if value then self.Touched[source]=true end
end
function F:commit(r,id,source)r.At[id]=self.O.Now();r.TravelAt[id]=r.Travel;if source then self:publish(source,r)end end
function F:tag(target,element,duration)
 if not target.Parent then return end
 self.Touched[target]=true
 if target:GetAttribute("RTS_ObjectType")=="Unit"and(element=="Poison"or element=="Bleed")then target:SetAttribute("RTS_"..element.."Until147",self.O.Now()+duration)end
 target:SetAttribute("RTS_ResearchElement145",element);target:SetAttribute("RTS_ResearchUntil145",self.O.Now()+duration)
end
function F:effect(from,to,element)
 local t=self.O.Now();local window=math.floor(t/.25)
 if self.FXWindow~=window then self.FXWindow=window;self.FXUsed=0 end
 if not from or not to then return end
 local delta=to-from;if delta.Magnitude<.05 then return end
 local lightning=element=="Lightning"
 local width=lightning and .68 or element=="Poison" and .26 or .15
 local lifetime=lightning and .65 or .18
 local function segment(a,b)
  if self.FXUsed>=self.O.C.FocusResearch145.EffectBudget then return false end
  local d=b-a;if d.Magnitude<.02 then return false end
  self.FXUsed+=1
  local p=Instance.new("Part");p.Name="Research"..element;p.Size=Vector3.new(width,width,d.Magnitude)
  p.CFrame=CFrame.lookAt((a+b)*.5,b);p.Color=lightning and Color3.fromRGB(195,221,255) or colors[element] or Color3.fromRGB(184,195,201);p.Material=element=="Bleed"and Enum.Material.SmoothPlastic or Enum.Material.Neon
  p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Transparency=lightning and .03 or .24
  if lightning then
   p:SetAttribute("RTS_LightningFrom",from)
   p:SetAttribute("RTS_LightningTo",to)
  end
  p.Parent=self.O.Effects
  game:GetService("Debris"):AddItem(p,lifetime);return true
 end
 if lightning then
  -- Keep all three segments together under the shared effect budget.
  if self.FXUsed+3>self.O.C.FocusResearch145.EffectBudget then return end
  local lift=Vector3.new(0,1.7,0)
  from+=lift;to+=lift
  local side=delta:Cross(Vector3.yAxis)
  side=side.Magnitude>.01 and side.Unit*math.min(1.25,delta.Magnitude*.23) or Vector3.xAxis*.3
  local a=from+delta/3+side+Vector3.new(0,.55,0)
  local b=from+delta*2/3-side+Vector3.new(0,.23,0)
  segment(from,a);segment(a,b);segment(b,to)
 elseif element=="Bleed"then segment(to+Vector3.new(-.4,.3,0),to+Vector3.new(.4,-.3,0))
 else segment(from,to)end
end
function F:damage(target,amount,source,category)
 if not alive(target)or amount<=0 then return end
 local prior=self.Applying;self.Applying=true
 local ok,err=pcall(self.O.Damage,target,amount,source and source.Parent and source or nil,category,true)
 self.Applying=prior;if not ok then warn("[Research damage] "..tostring(err))end
end
function F:enemy(source,target,reactive)
 if not alive(target)or target==source or target:GetAttribute("RTS_Garrisoned")==true then return false end
 local p=self:owner(source);if not p then return false end
 local a,b=self.O.Team(source),self.O.Team(target)
 return a>0 and b>0 and a~=b and self.O.CanSee(p,target)and(reactive or self.O.Valid(source,target))
end
function F:groundTroop(x)return x:GetAttribute("RTS_ObjectType")=="Unit"and layer(x)=="Ground"end
function F:primary(target,e)
 local building=target:GetAttribute("RTS_ObjectType")=="Building"
 if e.BuildingOnly then return building end
 if e.AirOnly then return not building and layer(target)=="Air"end
 if e.GroundOrBuilding then return building or self:groundTroop(target)end
 if e.MountedOnly then local d=self.O.C.Units[target:GetAttribute("RTS_UnitType")];return d and(d.CombatClass=="Cavalry"or d.CombatClass=="RangedCavalry")end
 if e.SameLayer then return not building end
 if e.Mode=="Fire"and building then return true end -- pass 201: fire also burns buildings
 -- Area siege effects can originate at a building, but only affect valid troops.
 if e.Mode=="Quake"or e.Mode=="PoisonCloud"or e.Mode=="FireCloud"or e.Mode=="FrostCloud"then return true end
 return self:groundTroop(target)
end
function F:frost(source,target,duration,reactive)
 if not self:enemy(source,target,reactive)or target:GetAttribute("RTS_ObjectType")~="Unit"then return end
 local t=self.O.Now();if(target:GetAttribute("RTS_FocusFrostImmune145")or 0)>t then return end
 target:SetAttribute("RTS_FocusFrostUntil145",t+duration)
 target:SetAttribute("RTS_FocusFrostImmune145",t+duration+self.O.C.FocusResearch145.SlowImmunity)
 self:tag(target,"Frost",duration)
end
function F:dotDamage(target,amount,source,category)
 local prior=self.DotApplying;self.DotApplying=true
 self:damage(target,amount,source,category)
 self.DotApplying=prior
end
function F:dot(source,target,total,duration,element,category)
 if not self:enemy(source,target)or total<=0 then return end
 local t=self.O.Now();local jobs=self.Dots[target];if not jobs then jobs={};self.Dots[target]=jobs end
 local j=jobs[element];local dps=total/math.max(.1,duration)
 category=category or"Direct"
 local def=self.O.C.Units[source:GetAttribute("RTS_UnitType")]or self.O.C.Buildings[source:GetAttribute("RTS_BuildingType")]or{}
 local targetDef=self.O.C.Units[target:GetAttribute("RTS_UnitType")]
 local strength=dps*Combat.takenMultiplier(def,targetDef,category)
 local valid=j and j.Team==self.O.Team(target)and j.Epoch==self.O.Epoch()and self.O.Playing(j.Owner)
 if valid then
  local at=math.min(t,j.Until);local step=math.max(0,at-j.Last);j.Last=at
  if step>0 then self:dotDamage(target,j.Dps*step,j.Source,j.Category)end
  if not alive(target)then jobs[element]=nil;return end
 end
 if not valid or j.Until<=t or strength>=(j.Strength or j.Dps)-.000001 then
  j={Last=t,Dps=dps,Strength=strength,Until=t+duration,Source=source,Owner=self:owner(source),Team=self.O.Team(target),Epoch=self.O.Epoch(),Category=category}
  jobs[element]=j
 end
 -- A weaker application never prolongs a stronger poison/fire/bleed.
 if element=="Fire"then target:SetAttribute("RTS_BurningUntil142",j.Until)end
 self:tag(target,element,math.max(0,j.Until-t))
end
function F:burn(source,target,total,duration)return self:dot(source,target,total,duration,"Fire","Direct")end
function F:ward(target,e)
 local t=self.O.Now();local old=self.Wards[target];if old and old.Until<=t then self.Wards[target]=nil end
 if not alive(target)or self.Wards[target]or(self.WardRecovery[target]or 0)>t then return false end
 local hp=target:GetAttribute("RTS_MaxHealth")or health(target)
 self.Wards[target]={Until=t+(e.Duration or 5),Amount=hp*(e.Fraction or self.O.C.FocusResearch145.WardFraction)}
 self.WardRecovery[target]=t+math.max(self.O.C.FocusResearch145.WardRecovery,e.Cooldown or 0)
 target:SetAttribute("RTS_FocusWardUntil145",self.Wards[target].Until);self:tag(target,e.Element or"Ward",e.Duration or 5);return true
end
function F:beforeDamage(target,amount,source,category)
 if not self.Applying and source and source.Parent and amount>0 then amount*=self:bonus(source,target)end
 if self.DotApplying or category~="Direct"or not alive(target)then return amount end
 local p=self:owner(target);local def=source and(self.O.C.Units[source:GetAttribute("RTS_UnitType")]or self.O.C.Buildings[source:GetAttribute("RTS_BuildingType")]or source:GetAttribute("RTS_BuildingType")=="Castle"and self.O.C.Castle)
 local ranged=def and(def.Ranged or(def.AttackRange or 0)>10)
 if p then local r=self:record(target)
  for _,id in r.Ids do local e=self.O.C.Upgrades[id].Focus145.Effect
   if e and e.Trigger=="Defense"and e.Mode=="Ward"and self:enabled(p,id,target)and self:ready(r,id,e)
    and(not e.RangedOnly or ranged)and(not e.SiegeOnly or def and def.CombatClass=="Siege")then
    if self:ward(target,e)then self:commit(r,id,target)end
   end
  end
 end
 local ward=self.Wards[target]
 if ward and ward.Until>self.O.Now()then
  self.Wards[target]=nil;target:SetAttribute("RTS_FocusWardUntil145",nil);self:tag(target,"Ward",.4)
  return math.max(0,amount-math.min(ward.Amount,amount*(self.O.C.FocusResearch145.WardAbsorbFraction or .5)))
 end
 return amount
end
function F:targets(source,target,e,origin)
 local result={};local centre=self.O.Point(target)or origin;if not centre then return result end
 local sourceAt=self.O.Point(source);if not sourceAt then return result end
 local direction=Vector3.new(centre.X-sourceAt.X,0,centre.Z-sourceAt.Z)
 if direction.Magnitude>.01 then direction=direction.Unit end
 for _,other in self.O.Query(centre,e.Radius or 6,"Unit")do
  if other~=target and self:enemy(source,other)and(not e.SameLayer or layer(other)==layer(target))
   and(not e.AirOnly or layer(other)=="Air")and(e.SameLayer or e.AirOnly or self:groundTroop(other))then
   local at=self.O.Point(other);local delta=at and at-centre
   local pass=at and flat(at,centre)<=(e.Radius or 6)and math.abs(at.Y-centre.Y)<=8
   if pass and e.Mode=="Pierce"then local along=Vector3.new(delta.X,0,delta.Z):Dot(direction);local side=(Vector3.new(delta.X,0,delta.Z)-direction*along).Magnitude;pass=along>.25 and side<=1.5 end
   if pass and self.O.Sight(source,other,centre+Vector3.new(0,.3,0),at)and self.O.Sight(source,other,sourceAt,at)then result[#result+1]={Unit=other,At=at,Distance=delta.Magnitude}end
  end
 end
 table.sort(result,function(a,b)if a.Distance~=b.Distance then return a.Distance<b.Distance end;return tostring(a.Unit:GetAttribute("RTS_NetworkId"))<tostring(b.Unit:GetAttribute("RTS_NetworkId"))end)
 return result
end
function F:secondaryRaw(source,primary,other,raw)
 local def=self.O.C.Units[source:GetAttribute("RTS_UnitType")]
 if not def then return raw end
 local function base(target)
  local d=self.O.C.Units[target:GetAttribute("RTS_UnitType")]
  return Combat.baseDamage(def,d,d and d.CombatClass or"Building",target:GetAttribute("RTS_ObjectType")=="Building")
 end
 local original=base(primary)
 -- Retain actor modifiers, while recalculating counter bonuses for the secondary victim.
 return original>0 and base(other)*(raw/original)or 0
end
function F:lightningCue(model,attribute)
 if not model.Parent then return end
 self.Touched[model]=true
 model:SetAttribute(attribute,self.O.Now()+1.4)
end
function F:proc(source,target,raw,category,e)
 local mode=e.Mode;local amount=raw*(e.Fraction or .5);local duration=e.Duration or 3
 if mode=="Fire"or mode=="Poison"or mode=="Bleed"then self:dot(source,target,amount,duration,mode,category)
 elseif mode=="Frost"then self:frost(source,target,duration)
 elseif mode=="Sabotage"then if target:GetAttribute("RTS_BuildingType")=="Farm"then target:SetAttribute("RTS_SabotagedUntil145",self.O.Now()+duration);self:tag(target,"Poison",duration)end
 elseif mode=="SelfWard"then self:ward(source,e)
 elseif mode=="Charge"then self:damage(target,amount,source,"Direct");self:frost(source,target,duration)
 else
  local at=self.O.Point(target);if not at then return end
  local burnable=mode=="FireCloud"and target:GetAttribute("RTS_ObjectType")=="Building" -- pass 201
  if(mode=="FireCloud"or mode=="PoisonCloud")and(self:groundTroop(target)or burnable)then self:dot(source,target,amount,duration,mode=="FireCloud"and"Fire"or"Poison","Splash")
  elseif mode=="FrostCloud"then self:frost(source,target,duration)end
  local list=self:targets(source,target,e,at)
  local lightningDealtDamage=false
  for i=1,math.min(#list,e.Targets or 2,self.O.C.FocusResearch145.MaximumExtraTargets)do
   local other=list[i].Unit
   local secondaryAmount=self:secondaryRaw(source,target,other,raw)*(e.Fraction or .5)*(mode=="Lightning"and self:resist(other)or 1)
   if mode=="PoisonCloud"or mode=="FireCloud"then self:dot(source,other,secondaryAmount,duration,mode=="FireCloud"and"Fire"or"Poison","Splash")
   elseif mode=="FrostCloud"then self:frost(source,other,duration)
   elseif mode=="Lightning" then
    local before=health(other)
    self:damage(other,secondaryAmount,source,"Direct")
    if not other.Parent or health(other)<before then
     lightningDealtDamage=true
     self:lightningCue(other,"RTS_LightningHitUntil")
     self:effect(at,list[i].At,"Lightning")
    end
    continue
   else
    self:damage(other,secondaryAmount,source,(mode=="Cleave"or mode=="Quake")and"Splash"or"Direct")
    if mode=="Quake"then self:frost(source,other,duration)end
   end
   self:effect(at,list[i].At,mode=="Cleave"and"Bleed"or mode=="PoisonCloud"and"Poison"or mode=="FireCloud"and"Fire"or mode=="Pierce"and"Pierce"or"Frost")
  end
  if lightningDealtDamage then self:lightningCue(source,"RTS_LightningCastUntil")end
 end
end
function F:hit(source,target,raw,category)
 if self.Applying or not source or not source.Parent or not target.Parent or raw<=0 then return end
 local p=self:owner(source)
 if p and source:GetAttribute("RTS_OutpostGuard")~=true and self.O.Team(source)~=self.O.Team(target)then
  local r=self:record(source);self:sample(source,r)
  for _,id in r.Ids do local e=self.O.C.Upgrades[id].Focus145.Effect
   if e and e.Forge then if self:enabled(p,id,source)then self:strike(source,target,raw,category,e,id,r)end;continue end
   if e and e.Trigger=="Hit"and self:enabled(p,id,source)and self:primary(target,e)then
    r.Counts[id]=(r.Counts[id]or 0)+1
    if(not e.Every or r.Counts[id]%e.Every==0)and self:ready(r,id,e)then self:commit(r,id,source);self:proc(source,target,raw,category,e)end
   end
  end
 end
 local defender=self:owner(target)
 if defender and alive(target)and alive(source)then
  local r=self:record(target)
  for _,id in r.Ids do local e=self.O.C.Upgrades[id].Focus145.Effect
   if e and e.Trigger=="Defense"and e.Mode~="Ward"and self:enabled(defender,id,target)and self:ready(r,id,e)then
    local from,to=self.O.Point(target),self.O.Point(source);local d=self.O.C.Units[source:GetAttribute("RTS_UnitType")]
    local melee=category=="Direct"and d and not d.Ranged and layer(source)=="Ground"
    if from and to and flat(from,to)<=(e.Radius or 7)and self:enemy(target,source,true)and self.O.Sight(target,source,from,to)
     and(e.Mode=="Reflect"and melee or e.Mode=="Snare"and layer(source)=="Sea")then
     self:commit(r,id,target)
     if e.Mode=="Reflect"then self:damage(source,raw*(e.Fraction or .35),target,"Direct");self:effect(from,to,"Poison")
     else self:frost(target,source,e.Duration or 2,true)end
    end
   end
  end
 end
end
function F:quiet(x)
 return x:GetAttribute("RTS_Attacking")~=true and os.clock()-(x:GetAttribute("RTS_LastDamagedAt")or -math.huge)>=math.max(self.O.C.Healing.DefaultCombatLockSeconds,self.O.C.FocusResearch145.RecoveryCombatLock or 6)
end
function F:cleanse(x)
 self.Dots[x]=nil
 if self.O.Tactical then self.O.Tactical:clear(x)end
 x:SetAttribute("RTS_BurningUntil142",nil);x:SetAttribute("RTS_FocusFrostUntil145",nil);x:SetAttribute("RTS_PoisonUntil147",nil);x:SetAttribute("RTS_BleedUntil147",nil)
 self:tag(x,"Cleanse",.8)
end
function F:aura(source,e)
 if e.HornOnly and(source:GetAttribute("RTS_HornPlayingUntil")or 0)<=self.O.Now()then return end
 if e.Mode=="Foundation"and source:GetAttribute("RTS_Constructing")~=true then return end
 if e.Mode=="RepairWard"and source:GetAttribute("RTS_Repairing")~=true then return end
 if e.Quiet and not self:quiet(source)then return end
 local pos=self.O.Point(source);if not pos then return end
 local buildings=e.Mode=="Foundation"or e.Mode=="RepairWard"
 local list={}
 for _,other in self.O.Query(pos,e.Radius+(buildings and 24 or 0),buildings and"Building"or"Unit")do
  if alive(other)and self.O.Team(other)==self.O.Team(source)and other:GetAttribute("RTS_Garrisoned")~=true
   and(not buildings or other:GetAttribute("RTS_OwnerUserId")==source:GetAttribute("RTS_OwnerUserId"))then
   local at=self.O.Point(other);local d=at and(buildings and self.O.Distance(pos,other)or flat(pos,at))
   local matches=not e.SeaOnly or layer(other)=="Sea"
   if d and d<=e.Radius and math.abs(at.Y-pos.Y)<8 and matches and(not e.Quiet or self:quiet(other))and self.O.Sight(source,other,pos,at)then list[#list+1]={Unit=other,Distance=d}end
  end
 end
 table.sort(list,function(a,b)local ah=health(a.Unit)/math.max(1,a.Unit:GetAttribute("RTS_MaxHealth")or 1);local bh=health(b.Unit)/math.max(1,b.Unit:GetAttribute("RTS_MaxHealth")or 1);if ah~=bh then return ah<bh end;return a.Distance<b.Distance end)
 local used=0
 for _,item in list do
  local u=item.Unit;local applied=false
  if e.Mode=="Heal"then local hp,h=health(u);local max=u:GetAttribute("RTS_MaxHealth")or 0
   if hp<max and self:quiet(u)and(self.HealRecovery[u]or 0)<=self.O.Now()then local fraction=math.min(e.Fraction,self.O.C.FocusResearch145.RecoveryMaxFraction or .12);local nextHP=math.min(max,hp+max*fraction)
    if h then h.Health=nextHP else u:SetAttribute("RTS_Health",nextHP)end;self.HealRecovery[u]=self.O.Now()+(self.O.C.FocusResearch145.RecoveryRecipientSeconds or 8);self:tag(u,"Cleanse",.8);applied=true end
  elseif e.Mode=="Cleanse"then if self.Dots[u]or(u:GetAttribute("RTS_BurningUntil142")or 0)>self.O.Now()or(u:GetAttribute("RTS_FocusFrostUntil145")or 0)>self.O.Now()then self:cleanse(u);applied=true end
  elseif e.Mode=="Foundation"then if u:GetAttribute("RTS_UnderConstruction")==true and not u:GetAttribute("RTS_FoundationWardUsed145")then applied=self:ward(u,e);if applied then u:SetAttribute("RTS_FoundationWardUsed145",true)end end
  elseif e.Mode=="RepairWard"then applied=self:ward(u,e)
  elseif e.Mode=="RecruitWard"then if u:GetAttribute("RTS_OwnerUserId")==source:GetAttribute("RTS_OwnerUserId")and not u:GetAttribute("RTS_RecruitWardUsed145")then applied=self:ward(u,e);if applied then u:SetAttribute("RTS_RecruitWardUsed145",true)end end
  elseif e.Mode=="Ward"then applied=self:ward(u,e)end
  if applied then used+=1;if used>=e.Targets then break end end
 end
end
function F:tick()
 local t=self.O.Now()
 for target,jobs in self.Dots do
  if not alive(target)or target:GetAttribute("RTS_Garrisoned")==true then self.Dots[target]=nil;if target.Parent then target:SetAttribute("RTS_BurningUntil142",nil);target:SetAttribute("RTS_PoisonUntil147",nil);target:SetAttribute("RTS_BleedUntil147",nil)end
  else for element,j in jobs do
   if j.Epoch~=self.O.Epoch()or self.O.Team(target)~=j.Team or not self.O.Playing(j.Owner)or j.Source.Parent and self.O.Team(j.Source)==j.Team then jobs[element]=nil;if target.Parent then if element=="Fire"then target:SetAttribute("RTS_BurningUntil142",nil)elseif element=="Poison"or element=="Bleed"then target:SetAttribute("RTS_"..element.."Until147",nil)end end
   else local at=math.min(t,j.Until);local step=math.max(0,at-j.Last);j.Last=at
    if step>0 then self:dotDamage(target,j.Dps*step,j.Source,j.Category)end
    if t>=j.Until or not alive(target)then jobs[element]=nil;if target.Parent then if element=="Fire"then target:SetAttribute("RTS_BurningUntil142",nil)elseif element=="Poison"or element=="Bleed"then target:SetAttribute("RTS_"..element.."Until147",nil)end end end
   end
  end;if next(jobs)==nil then self.Dots[target]=nil end end
 end
 for target,j in self.Wards do if not alive(target)or j.Until<=t then self.Wards[target]=nil;if target.Parent then target:SetAttribute("RTS_FocusWardUntil145",nil)end end end
 if t<(self.NextScan or 0)then return end;self.NextScan=t+self.O.C.FocusResearch145.Tick
 if self.Index>#self.Queue then
  self.Queue={};for _,root in {self.O.Units,self.O.Buildings,self.O.Castles}do for _,x in root:GetChildren()do self.Queue[#self.Queue+1]=x end end;self.Index=1
 end
 for _=1,self.O.C.FocusResearch145.ActorsPerTick do
  local x=self.Queue[self.Index];if not x then break end;self.Index+=1
  if alive(x)and x:GetAttribute("RTS_Garrisoned")~=true and x:GetAttribute("RTS_UnderConstruction")~=true and x:GetAttribute("RTS_OutpostGuard")~=true then
   local p=self:owner(x)
   if p then local r=self:record(x);self:sample(x,r)
    for _,id in r.Ids do local e=self.O.C.Upgrades[id].Focus145.Effect
     if e and e.Trigger=="Aura"and self:enabled(p,id,x)and self:ready(r,id,e)then self:commit(r,id,x);self:aura(x,e)end
    end
    self:publish(x,r)
    if(x:GetAttribute("RTS_ResearchUntil145")or 0)<=t then x:SetAttribute("RTS_ResearchElement145",nil);x:SetAttribute("RTS_ResearchUntil145",nil)end
    for _,key in {"RTS_LightningCastUntil","RTS_LightningHitUntil"} do
     local untilTime=x:GetAttribute(key)
     if untilTime and untilTime<=t then x:SetAttribute(key,nil)end
    end
   else x:SetAttribute("RTS_ResearchLoadout147",nil)end
  end
 end
end
function F:reset()
 for target in self.Dots do if target.Parent then target:SetAttribute("RTS_BurningUntil142",nil)end end
 for target in self.Wards do if target.Parent then target:SetAttribute("RTS_FocusWardUntil145",nil)end end
 for target in self.Touched do if target.Parent then for _,key in {"RTS_ResearchElement145","RTS_ResearchUntil145","RTS_FocusFrostUntil145","RTS_FocusFrostImmune145","RTS_SabotagedUntil145","RTS_FoundationWardUsed145","RTS_RecruitWardUsed145","RTS_ResearchLoadout147","RTS_PoisonUntil147","RTS_BleedUntil147","RTS_LightningCastUntil","RTS_LightningHitUntil","RTS_ForgeElement"}do target:SetAttribute(key,nil)end end end
 table.clear(self.Dots);table.clear(self.Forged);table.clear(self.Wards);table.clear(self.WardRecovery);table.clear(self.HealRecovery);table.clear(self.Records);table.clear(self.Touched);self.Queue={};self.Index=1;self.NextScan=nil;self.FXWindow=nil;self.FXUsed=0;self.DotApplying=false
end
function F:aiScore(id,units)
 local r=self.O.C.Upgrades[id];local f=r and r.Focus145;if not f or not f.Effect then return nil end
 local count=0
 for _,u in units do if alive(u)and u:GetAttribute("RTS_OutpostGuard")~=true then for _,candidate in self:record(u).Ids do if candidate==id then count+=1;break end end end end
 return count>0 and 10+count*8 or -100
end
return F
