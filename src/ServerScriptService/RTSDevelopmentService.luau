-- Authoritative investments, upgrades, spells, theft and locked loadouts.
local Service={};Service.__index=Service
local Covenants=require(game.ReplicatedStorage.RTS.RTSCovenantRules)
local SpellRules=require(game.ReplicatedStorage.RTS.RTSSpellRules119)
local function now()return workspace:GetServerTimeNow()end
local function alive(x)return x and x.Parent and(x:GetAttribute("RTS_Health")or 0)>0 end
local function flat(a,b)return Vector3.new(a.X-b.X,0,a.Z-b.Z).Magnitude end
function Service.new(o)
 local self=setmetatable({O=o,Jobs={},Investments={},Spells={},FarmLocks=setmetatable({},{__mode="k"}),CastTimes={},Times={},Serial=0},Service)
 self.ExtraSpells=require(script.Parent.RTSSpellEffects).new(o)
 local e=o.Events:FindFirstChild("DevelopmentAction")or Instance.new("RemoteEvent",o.Events);e.Name="DevelopmentAction";self.Remote=e
 e.OnServerEvent:Connect(function(p,action,target,value)
  if typeof(action)~="string"or #action>24 then return end
  if not({ChoosePerk=true,Invest=true,CancelInvestment=true,UpgradeBuilding=true,UpgradeGroup=true,CancelBuildingUpgrade=true,PrepareSpell=true,CastSpell=true,CancelSpell=true})[action]then return end
  local spellAction=action=="PrepareSpell"or action=="CastSpell"or action=="CancelSpell"
  local request=spellAction and typeof(value)=="table"and value.RequestId
  if request and(typeof(request)~="string"or #request>64)then return end
  local arg=request and value.Value or value
  local function reply(ok,reason)
   if spellAction then e:FireClient(p,"SpellReply119",{RequestId=request,Action=action,Accepted=ok==true,Reason=reason or(ok and"Confirmed"or"Action unavailable")})end
  end
  local t=self.Times[p.UserId]or {};self.Times[p.UserId]=t
  if now()-(t[action]or -math.huge)<.25 then reply(false,"Please wait a moment before retrying.");return end;t[action]=now()
  if action=="ChoosePerk"then self:choose(p,value);return end
  if not o.Playing(p)then reply(false,"Spells are only available during the match.");return end
  -- a double-clicked group: one request; every building is checked and paid like a single upgrade
  if action=="UpgradeGroup"then
   if typeof(target)~="table"or #target>40 then return end
   local n=0
   for _,id in target do
    local b=o.Resolve(id)
    if b and b:GetAttribute("RTS_OwnerUserId")==p.UserId and alive(b)and b:GetAttribute("RTS_UnderConstruction")~=true and self:upgrade(p,b)then n+=1 end
   end
   if n>1 then o.Info(p,"Upgrading "..n.." buildings.")end
   return
  end
  target=o.Resolve(target)
  if not target or target:GetAttribute("RTS_OwnerUserId")~=p.UserId or not alive(target)or target:GetAttribute("RTS_UnderConstruction")==true then reply(false,"Choose your completed Spell Maker.");return end
  if action=="Invest"then self:invest(p,target,value)
  elseif action=="CancelInvestment"then self:cancelInvestment(p,target,value)
  elseif action=="UpgradeBuilding"then self:upgrade(p,target)
  elseif action=="CancelBuildingUpgrade"then self:cancelUpgrade(p,target)
  elseif action=="PrepareSpell"then local ok,why=self:prepareSpell(p,target,arg);reply(ok,why)
  elseif action=="CancelSpell"then local ok,why=self:cancelSpell119(p,target);reply(ok,why)
  elseif action=="CastSpell"then local ok,why=self:cast(p,target,arg);reply(ok,why)end
 end)
 local function init(p)if not p:GetAttribute("RTS_LobbyPerk")then p:SetAttribute("RTS_LobbyPerk","WarDrums")end end
 game.Players.PlayerAdded:Connect(init);for _,p in ipairs(game.Players:GetPlayers())do init(p)end
 task.spawn(function()while true do task.wait(.25);self:tick()end end)
 return self
end
function Service:choose(p,id)
 local phase=self.O.Phase()
 local rematch=phase=="Ready"and p:GetAttribute("RTS_RematchLoadout")==true and p:GetAttribute("RTS_LobbyReady")~=true
 if phase~="Lobby"and phase~="Results"and not rematch then self.O.Info(p,"Your perk is locked for this match.");return false end
 if typeof(id)~="string"or not self.O.C.King.Perks[id]then return false end
 if p:GetAttribute("RTS_Queued")==true then self.O.Info(p,"Leave the queue before changing your covenant.");return false end
 if not self.O.OwnsPerk(p,id)then self.O.Info(p,"Unlock this playstyle in the Home menu with Royal Gold before selecting it.");return false end
 if not self.O.SelectPerk(p,id)then self.O.Info(p,"Your profile is not ready for this selection.");return false end
 p:SetAttribute("RTS_LobbyPerk",id);self.O.Info(p,self.O.C.King.Perks[id].Name.." selected for your next match.")
 self.Remote:FireClient(p,"Perk",id);return true
end
function Service:lock(p)
 local id=p:GetAttribute("RTS_LobbyPerk")
 if not self.O.C.King.Perks[id]or not self.O.OwnsPerk(p,id)then id="WarDrums";p:SetAttribute("RTS_LobbyPerk",id)end
 self.O.Set(p,"RTS_KingPerk_1",id);self.O.Set(p,"RTS_PerkLocked",true)
end
function Service:allowed(p,kind,id)
 if kind=="Unit"then
  local ok,why=require(game.ReplicatedStorage.RTS.RTSNavyResearch76).unitAllowed(self.O.C,id,function(need)return self.O.HasUpgrade(p,need)end)
  if not ok then return false,why end
 end
 for perk,def in pairs(self.O.C.King.Perks)do
  if(kind=="Unit"and def.UnlockUnit==id)or(kind=="Building"and def.UnlockBuilding==id)then
   return self.O.Get(p,"RTS_KingPerk_1")==perk,def.Name.." lobby perk required."
  end
 end
 return true
end
function Service:research(p,def,effect)
 local result=0
 if effect=="MoveSpeed"or effect=="Heal"then result=1 end
 for id,r in pairs(self.O.C.SpecialistResearch)do
  if r.Effect==effect and(def==self.O.C.Units[r.Unit]or(r.Class and(def.CombatClass==r.Class or(r.Class=="Cavalry"and def.CombatClass=="RangedCavalry"))))and self.O.HasUpgrade(p,id)then
   if effect=="MoveSpeed"or effect=="Heal"then result*=r.Value else result+=r.Value end
  end
 end
 if effect=="Heal"then result*=require(game.ReplicatedStorage.RTS.RTSResearchRules78).modifier(self.O.C,function(id)return self.O.HasUpgrade(p,id)end,def,effect)end
 return result
end
function Service:invest(p,b,amount)
 local c=self.O.C.Investments
 if b:GetAttribute("RTS_BuildingType")~="Market"or typeof(amount)~="number"or not table.find(c.Amounts,amount)then return false end
 local count=0;for _,v in pairs(self.Investments)do if v.Owner==p.UserId then count+=1 end end
 if count>=c.Limit then self.O.Info(p,"Two investments are already active across your Markets.");return false end
 local state=self.O.State(p);if state.Gold<amount then self.O.Info(p,"Not enough gold to invest.");return false end
 self.Serial+=1;local id=tostring(self.Serial)
 state.Gold-=amount
 local profit=Covenants.investmentProfit(self.O.C,self.O.Get(p,"RTS_KingPerk_1"),self.O.HasUpgrade(p,"TradeRoutes"))
 self.Investments[id]={Id=id,Owner=p.UserId,Player=p,Building=b,Principal=amount,Return=amount*(1+profit),Matures=now()+c.Duration,Epoch=self.O.Epoch()}
 self:investmentAttributes(b);self.O.Send();return true
end
function Service:investmentAttributes(b)
 if not b.Parent then return end
 local list={};for _,v in pairs(self.Investments)do if v.Building==b then list[#list+1]={Id=v.Id,Principal=v.Principal,Return=v.Return,Matures=v.Matures}end end
 table.sort(list,function(a,c)return a.Matures<c.Matures end)
 b:SetAttribute("RTS_Investments",game.HttpService:JSONEncode(list))
end
function Service:cancelInvestment(p,b,id)
 local v=typeof(id)=="string"and self.Investments[id]
 if not v or v.Owner~=p.UserId or v.Building~=b then return false end
 self.Investments[id]=nil -- consume before payout: no yield or duplicate refund
 self.O.State(p).Gold+=v.Principal*(self.O.HasUpgrade(p,"TradeRoutes")and 1 or self.O.C.Investments.CancelRefund)
 self:investmentAttributes(b);self.O.Send();return true
end
function Service:completeUpgrade(b,j)
 self.Jobs[b]=nil;local x=j.Definition
 b:SetAttribute("RTS_Level",math.min(2,j.Level))
 require(game.ReplicatedStorage.RTS.RTSModelFit99).level(b,math.min(2,j.Level),true)
 b:SetAttribute("RTS_MaxHealth",(b:GetAttribute("RTS_MaxHealth")or 0)+(x.HP or 0))
 b:SetAttribute("RTS_Health",(b:GetAttribute("RTS_Health")or 0)+(x.HP or 0))
 if x.Income then b:SetAttribute("RTS_BaseFarmIncome",x.Income)end
 b:SetAttribute("RTS_ExtraHousing",(b:GetAttribute("RTS_ExtraHousing")or 0)+(x.Housing or 0))
 b:SetAttribute("RTS_LocalProductionBonus",(b:GetAttribute("RTS_LocalProductionBonus")or 0)+(x.Production or 0))
 b:SetAttribute("RTS_ExtraDamage",(b:GetAttribute("RTS_ExtraDamage")or 0)+(x.Damage or 0))
 b:SetAttribute("RTS_UpgradeFinishes",nil);b:SetAttribute("RTS_UpgradeProgress",nil)
 self.O.Info(j.Player,"Building upgraded to level "..j.Level..".")
end
function Service:upgrade(p,b)
 local rows=self.O.C.BuildingLevels[b:GetAttribute("RTS_BuildingType")]
 local level=b:GetAttribute("RTS_Level")or 1
 local kind=b:GetAttribute("RTS_BuildingType");local catalog=self.O.C.Buildings[kind]
 local maximum=math.min(2,catalog and catalog.MaxLevel or(rows and #rows+1 or 1))
 if level>=maximum then return false end
 local def=rows and rows[level]
 if not def or self.Jobs[b]or b:GetAttribute("RTS_Researching")then return false end
 if kind=="Farm"then def=table.clone(def);def.Cost=Covenants.farmUpgradeCost(self.O.C,self.O.Get(p,"RTS_KingPerk_1"),def.Cost)end
 local s=self.O.State(p);if s.Gold<def.Cost then self.O.Info(p,"Not enough gold for this upgrade.");return false end
 s.Gold-=def.Cost
 local job={Owner=p.UserId,Player=p,Definition=def,Level=level+1,Start=now(),Epoch=self.O.Epoch()}
 if (def.Time or 0)<=0 then self:completeUpgrade(b,job);self.O.Send();return true end
 self.Jobs[b]=job
 b:SetAttribute("RTS_UpgradeFinishes",now()+def.Time);b:SetAttribute("RTS_UpgradeProgress",0);self.O.Send();return true
end
function Service:cancelUpgrade(p,b)
 local j=self.Jobs[b];if not j or j.Owner~=p.UserId then return false end
 self.Jobs[b]=nil;self.O.State(p).Gold+=j.Definition.Cost*.8
 b:SetAttribute("RTS_UpgradeFinishes",nil);b:SetAttribute("RTS_UpgradeProgress",nil);self.O.Send();return true
end
function Service:prepareSpell(p,b,id)
 local def=typeof(id)=="string"and self.O.C.Spells[id]
 if b:GetAttribute("RTS_BuildingType")~="SpellFactory"or not def or not SpellRules.Meta[id]then return false,"Choose a valid spell at a Spell Maker."end
 if self.Spells[b]then return false,"This Maker already holds a spell. Aim it or cancel it first."end
 if(b:GetAttribute("RTS_SpellCooldownUntil")or 0)>now()then return false,"This Maker is recovering."end
 local s=self.O.State(p);if s.Gold<def.Cost then return false,"Not enough gold to prepare this spell."end
 s.Gold-=def.Cost
 local speed=(b:GetAttribute("RTS_Level")or 1)>1 and 1.1 or 1
 local ready=now()+Covenants.spellPrepare(self.O.C,self.O.Get(p,"RTS_KingPerk_1"),def.Prepare)/speed
 self.Spells[b]={Owner=p.UserId,Id=id,Ready=ready,Epoch=self.O.Epoch(),Paid=def.Cost}
 b:SetAttribute("RTS_SpellPreparedAt",now());b:SetAttribute("RTS_PreparedSpell",id);b:SetAttribute("RTS_SpellReadyAt",ready)
 b:SetAttribute("RTS_SpellGlobalReadyAt119",self.CastTimes[p.UserId])
 self.O.Send();return true,"Preparing "..def.Name..". It will stay ready until you cast or discard it."
end
function Service:cancelSpell119(p,b)
 local j=self.Spells[b];if not j or j.Owner~=p.UserId or j.Epoch~=self.O.Epoch()then return false,"No prepared spell to cancel."end
 self.Spells[b]=nil
 local refund=now()<j.Ready and math.floor((j.Paid or self.O.C.Spells[j.Id].Cost)*.8)or 0
 self.O.State(p).Gold+=refund
 b:SetAttribute("RTS_PreparedSpell",nil);b:SetAttribute("RTS_SpellReadyAt",nil);b:SetAttribute("RTS_SpellPreparedAt",nil)
 self.O.Send();return true,refund>0 and("Preparation cancelled · "..refund.."G refunded.")or"Prepared spell discarded. No refund."
end
function Service:effect(pos,radius,color,duration)
 local p=Instance.new("Part");p.Name="TacticalEffect";p.Shape=Enum.PartType.Cylinder
 p.Size=Vector3.new(.12,radius*2,radius*2);p.CFrame=CFrame.new(pos)*CFrame.Angles(0,0,math.pi/2)
 p.Color=color;p.Material=Enum.Material.Neon;p.Transparency=.5;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Parent=self.O.Effects
 game.Debris:AddItem(p,duration or .6)
end
function Service:cast(p,b,pos)
 local j=self.Spells[b]
 if not j or j.Owner~=p.UserId or j.Epoch~=self.O.Epoch()then return false,"No prepared spell at this Maker."end
 if now()<j.Ready then return false,"The spell is still preparing."end
 if(self.CastTimes[p.UserId]or 0)>now()then return false,"Wait for the shared eight-second spell cooldown."end
 local def=self.O.C.Spells[j.Id]
 local ok,reason,at=SpellRules.target(def,b:GetPivot().Position,pos,self.O.OnMap,function(q)return self.O.SeePoint(p,q)end,self.O.Ground)
 if not ok then return false,reason.." Your spell is still ready."end
 local id=j.Id;self.Spells[b]=nil;self.CastTimes[p.UserId]=now()+SpellRules.GlobalCooldown
 b:SetAttribute("RTS_LastSpell",id);b:SetAttribute("RTS_PreparedSpell",nil);b:SetAttribute("RTS_SpellReadyAt",nil);b:SetAttribute("RTS_SpellPreparedAt",nil)
 b:SetAttribute("RTS_SpellCooldownUntil",now()+def.Cooldown);b:SetAttribute("RTS_SpellCooldownStarted",now())
 for _,maker in self.O.Buildings:GetChildren()do if maker:GetAttribute("RTS_BuildingType")=="SpellFactory"and maker:GetAttribute("RTS_OwnerUserId")==p.UserId then maker:SetAttribute("RTS_SpellGlobalReadyAt119",self.CastTimes[p.UserId])end end
 self.ExtraSpells:cast(id,p,b,at,def);self.O.Send();return true,def.Name.." cast."
end
function Service:steal(p,u,farm,token)
 if not alive(farm)or farm:GetAttribute("RTS_BuildingType")~="Farm"or farm:GetAttribute("RTS_UnderConstruction")==true or self.O.Team(u)==self.O.Team(farm)then return end
 local c=self.O.C.Theft
 local maxGold,duration=Covenants.theft(self.O.C,self.O.Get(p,"RTS_KingPerk_1"),c.Gold+self:research(p,self.O.C.Units.Thief,"TheftGold"),c.Duration)
 duration*=require(game.ReplicatedStorage.RTS.RTSResearchRules78).modifier(self.O.C,function(id)return self.O.HasUpgrade(p,id)end,self.O.C.Units.Thief,"TheftDuration")
 task.spawn(function()
  u:SetAttribute("RTS_Busy",true)
  local function close()return alive(farm)and flat(u:GetPivot().Position,farm:GetPivot().Position)<=10 end
  if not close()and not self.O.Move(p,u,self.O.Approach(u:GetPivot().Position,farm,c.Range),token,.8,close)then
   if self.O.Valid(u,token)then u:SetAttribute("RTS_Busy",false)end;return
  end
  local lock=self.FarmLocks[farm]
  if not self.O.Valid(u,token)or not close()or(lock and(lock.Unit or lock.Until>now()))or(u:GetAttribute("RTS_TheftCooldownUntil")or 0)>now()then
   if self.O.Valid(u,token)then u:SetAttribute("RTS_Busy",false)end;return
  end
  local claim={Unit=u,Until=now()+duration};self.FarmLocks[farm]=claim
  local hit=u:GetAttribute("RTS_LastDamagedAt")or 0
  u:SetAttribute("RTS_StealingUntil",now()+duration);farm:SetAttribute("RTS_BeingRobbedUntil",now()+duration)
  local victim=self.O.Owner(farm);if victim then self.O.Info(victim,"A thief is stealing from a Farm! Intercept it before the channel finishes.")end
  local finish=now()+duration
  while now()<finish and self.O.Valid(u,token)and alive(u)and alive(farm)and close()
   and self.O.CanSee(p,farm)and(u:GetAttribute("RTS_LastDamagedAt")or 0)==hit and self.O.Playing(p)do task.wait(.1)end
  local success=now()>=finish and self.O.Valid(u,token)and alive(u)and alive(farm)and close()and(u:GetAttribute("RTS_LastDamagedAt")or 0)==hit and self.O.Playing(p)
  -- Claim is consumed before any treasury mutation; one channel per Farm.
  if self.FarmLocks[farm]==claim then self.FarmLocks[farm]={Until=now()+(success and c.FarmCooldown or 1)}end
  if farm.Parent then farm:SetAttribute("RTS_BeingRobbedUntil",nil)end
  if u.Parent then
   u:SetAttribute("RTS_StealingUntil",nil)
   if self.O.Valid(u,token)then u:SetAttribute("RTS_Busy",false)end
  end
  if success and victim then
   local amount=math.min(self.O.State(victim).Gold,maxGold)
   self.O.State(victim).Gold=math.max(0,self.O.State(victim).Gold-amount);self.O.State(p).Gold+=amount
   u:SetAttribute("RTS_TheftCooldownUntil",now()+c.Cooldown)
   self.O.Damage(farm,c.Damage,u,"Direct");self.O.Info(p,"Stole "..math.floor(amount).." gold and damaged the Farm.");self.O.Send()
  end
 end)
end
function Service:tick()
 if self.O.FocusResearch145 then self.O.FocusResearch145:tick()end
 if self.O.TacticalResearch then self.O.TacticalResearch:tick()end
 self.ExtraSpells:tick()
 local t=now();local dirty=false
 for id,j in pairs(self.Investments)do
  if j.Epoch~=self.O.Epoch()or not alive(j.Building)or not self.O.Playing(j.Player)then self.Investments[id]=nil;self:investmentAttributes(j.Building)
  elseif t>=j.Matures then
   self.Investments[id]=nil;self.O.State(j.Player).Gold+=j.Return;dirty=true
   self:investmentAttributes(j.Building);self.O.Info(j.Player,"Investment matured: "..math.floor(j.Return).." gold returned.")
  end
 end
 for b,j in pairs(self.Jobs)do
  if j.Epoch~=self.O.Epoch()or not alive(b)or not self.O.Playing(j.Player)then self.Jobs[b]=nil
  else
   local elapsed=t-j.Start;b:SetAttribute("RTS_UpgradeProgress",math.clamp(elapsed/math.max(.001,j.Definition.Time or 0),0,1))
   if elapsed>=j.Definition.Time then
    self:completeUpgrade(b,j);dirty=true
   end
  end
 end
 for b,j in pairs(self.Spells)do if not alive(b)or j.Epoch~=self.O.Epoch()then self.Spells[b]=nil end end
 if dirty then self.O.Send()end
end
function Service:reset()
 if self.O.FocusResearch145 then self.O.FocusResearch145:reset()end
 if self.O.TacticalResearch then self.O.TacticalResearch:reset()end
 self.ExtraSpells:reset()
 table.clear(self.CastTimes);table.clear(self.Jobs);table.clear(self.Investments);table.clear(self.Spells);table.clear(self.FarmLocks);table.clear(self.Times)
end
return Service
