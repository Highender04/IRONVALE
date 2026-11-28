-- One owner for loan transactions, fishing claims, ferry passengers and trap triggers.
local S={};S.__index=S
local Transport=require(game.ReplicatedStorage.RTS.RTSTransportRules)
local navalRules=require(game.ReplicatedStorage.RTS.RTSNavalRules)
local function now()return workspace:GetServerTimeNow()end
local function alive(x)return x and x.Parent and(x:GetAttribute("RTS_Health")or 0)>0 end
local function flat(a,b)return Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude end
local function pos(x)return x:GetPivot().Position end
local function productionNavalClass(def,kind,producer)
 if (kind=="FishingBoat" or kind=="Ferry") and producer
  and producer:GetAttribute("RTS_BuildingType")=="OceanDock" then
  return "Ocean"
 end
 return def.NavalClass
end
local function finite(n)return typeof(n)=="number"and n==n and math.abs(n)<100000 end
function S.new(o)
 local self=setmetatable({O=o,Loans={},History={},Defaulted={},Penalty={},Rates={},Passengers={},Boarding=setmetatable({},{__mode="k"}),Fishing={},TrapTimes=setmetatable({},{__mode="k"}),Last=now(),LastLedger=0},S)
 self.Nav=require(script.Parent.RTSExpansionNavigation).new(o)
 self.Shore=require(script.Parent.RTSFerryShore58).new(o,self.Nav)
 local remote=o.Events:FindFirstChild("ExpansionAction")or Instance.new("RemoteEvent");remote.Name="ExpansionAction";remote.Parent=o.Events;self.Remote=remote
 remote.OnServerEvent:Connect(function(p,action,id,value)
  if typeof(action)~="string"or not({Board=true,Unload=true,PreviewUnload115=true,Borrow=true,Repay=true,Ledger=true,ChainToggle=true})[action]or not o.Playing(p)then return end
  local t=now();local key=p.UserId..":"..action;if t-(self.Rates[key]or 0)<.3 then return end;self.Rates[key]=t
  local target=o.Resolve(id)
  if action=="Board"then self:board(p,target,value);return end
  if action=="PreviewUnload115"then self:previewUnload115(p,target);return end
  if action=="ChainToggle"then require(script.Parent.RTSHarborChain).toggle(o,p,target);return end
  if action=="Unload"then if value~=nil and typeof(value)~="string"and typeof(value)~="number"then return end;self:unload(p,target,value);return end
  if not alive(target)or target:GetAttribute("RTS_OwnerUserId")~=p.UserId or target:GetAttribute("RTS_BuildingType")~="Bank"or target:GetAttribute("RTS_UnderConstruction")==true then return end
  if action=="Borrow"then self:borrow(p,value)
  elseif action=="Repay"then self:repay(p)
  elseif action~="Ledger"then return end
  self:ledger(p)
 end)
 game.Players.PlayerRemoving:Connect(function(p)
  self.Loans[p.UserId]=nil;self.Penalty[p.UserId]=nil;self.History[p.UserId]=nil;self.Defaulted[p.UserId]=nil
  -- Passenger deaths are handled before disconnected owners' private runtime objects disappear.
  for ferry,list in self.Passengers do if ferry:GetAttribute("RTS_OwnerUserId")==p.UserId then self:lost(ferry,list)else for u in list do if u:GetAttribute("RTS_OwnerUserId")==p.UserId then list[u]=nil;u:Destroy()end end end end
 end)
 task.spawn(function()while true do task.wait(o.C.Expansion.Tick);self:tick()end end)
 return self
end
function S:attach(unit,def,producer)
 unit:SetAttribute("RTS_ProducerType",producer and producer:GetAttribute("RTS_BuildingType")or nil)
 if Transport.isTransport(self.O.C,unit)then unit:SetAttribute("RTS_TransportCapacity",self:capacity(unit))end
 if not def.MovementLayer then return end
 unit:SetAttribute("RTS_MovementLayer",def.MovementLayer);unit:SetAttribute("RTS_NavalClass73",productionNavalClass(def,unit:GetAttribute("RTS_UnitType"),producer));unit:SetAttribute("RTS_NavalRadius73",def.MovementLayer=="Sea"and require(game.ReplicatedStorage.RTS.RTSNavalRules).radius(def)or nil);unit:SetAttribute("RTS_Flying",def.MovementLayer=="Air")
 if def.MovementLayer=="Air"then local at=self.Nav:nearest("Air",pos(unit),12);if at then unit:PivotTo(CFrame.new(at)*unit:GetPivot().Rotation)end end
 for _,p in unit:GetDescendants()do if p:IsA("BasePart")then p.Anchored=true;p.CanCollide=false end end
end
function S:cap(p,cap)return(self.Penalty[p.UserId]or 0)>now()and math.floor(cap*self.O.C.Loans.CapMultiplier)or cap end
function S:borrow(p,amount)
 local c=self.O.C.Loans;local id=p.UserId
 if not finite(amount)or not table.find(c.Amounts,amount)then return false end
 if self.Loans[id]or self.Defaulted[id]or(self.History[id]or 0)>=c.SuccessfulLimit then self.O.Info(p,"One active loan; two repayments per match. Default closes borrowing for this match.");return false end
 self.Loans[id]={Principal=amount,Owed=amount*(1+c.Interest),Due=now()+c.Deadline,Epoch=self.O.Epoch(),Player=p}
 self.O.State(p).Gold+=amount;self.O.Send();self.O.Info(p,"Loan received. Repay "..amount*(1+c.Interest).."G within four minutes. Destroying a Bank does not erase debt.");return true
end
function S:repay(p)
 local loan=self.Loans[p.UserId];if not loan then return false end
 if now()>=loan.Due then self:default(p.UserId,loan);return false end
 local state=self.O.State(p);if state.Gold<loan.Owed then self.O.Info(p,"Repayment requires "..loan.Owed.." gold.");return false end
 -- Consume the contract before changing gold; this code never yields.
 self.Loans[p.UserId]=nil;state.Gold-=loan.Owed;self.History[p.UserId]=(self.History[p.UserId]or 0)+1
 self.O.Send();self.O.Info(p,"Loan repaid in full.");return true
end
function S:default(id,loan)
 if self.Loans[id]~=loan then return end
 self.Loans[id]=nil;self.Defaulted[id]=true;self.Penalty[id]=now()+self.O.C.Loans.PenaltySeconds
 self.O.Info(loan.Player,"Loan default: recruitment capacity reduced by 25% for three minutes. Existing troops remain.");self:ledger(loan.Player);self.O.Send()
end
function S:ledger(p)
 if typeof(p)~="Instance"or p.Parent~=game.Players then return end
 local l=self.Loans[p.UserId];self.Remote:FireClient(p,"Ledger",{Loan=l and{Principal=l.Principal,Owed=l.Owed,Due=l.Due}or false,PenaltyUntil=self.Penalty[p.UserId]or 0,Defaulted=self.Defaulted[p.UserId]==true,Repaid=self.History[p.UserId]or 0})
end
function S:recruitmentBlock(building,owner)
 if building:GetAttribute("RTS_DockLavaBerth")==true and not (owner and self.O.HasUpgrade(owner,"ObsidianHulls")) then
  return "Research Obsidian Hulls before launching boats into lava."
 end
end
function S:spawn(building,kind,ignoreUnits)
 local d=self.O.C.Units[kind]
 if not d or not d.MovementLayer then return end
 local owner=self.O.Owner(building)
 local allowLava=owner and self.O.HasUpgrade(owner,"ObsidianHulls") or false
 if d.MovementLayer=="Sea" then
  local producer=building:GetAttribute("RTS_BuildingType")
  if self:recruitmentBlock(building,owner) then return end
  local waterClass=building:GetAttribute("RTS_DockLavaBerth")==true and "Lava"
   or navalRules.dockWater(producer) or productionNavalClass(d,kind,building)
  local at=pos(building)
  local bankHeight=building:GetAttribute("RTS_BuildSurfaceY")
  if (producer=="Dock" or producer=="OceanDock") and bankHeight then at=Vector3.new(at.X,bankHeight,at.Z) end
  local radius=(producer=="Dock" or waterClass=="River") and 24 or 36
  local launch,heading=self.Nav:launch(at,radius,d,waterClass,not ignoreUnits)
  if launch or producer~="OceanDock" or not allowLava or waterClass=="Lava" then return launch,heading end
  return self.Nav:launch(at,radius,d,"Lava",not ignoreUnits)
 end
 return self.Nav:nearest(d.MovementLayer,pos(building),24,function(at)
  for _,u in self.O.Units:GetChildren()do
   if alive(u)and u:GetAttribute("RTS_TargetLayer")==d.MovementLayer and flat(pos(u),at)<6 then return false end
  end
  return true
 end,allowLava,d)
end
function S:canBuild(kind,cf)
 local def=self.O.C.Buildings[kind]
 if def.WaterTrap107 then
  local at,why=require(game.ReplicatedStorage.RTS.RTSNavalFeatures107).waterPlacement(self.O.Map(),cf,def.Size)
  return at~=nil,why
 end
 if def.NavalOnly then
  if self.O.Map():GetAttribute("RTS_NavalEnabled")~=true then return false,"Naval recruitment is unavailable on this battlefield."end
  local waterClass=navalRules.dockWater(kind)
  if kind=="OceanDock" then
   local map=self.O.Map()
   if navalRules.shoreAccess(map,cf.Position,28,waterClass) then return true end
   if navalRules.shoreAccess(map,cf.Position,28,"Lava") then return true,nil,true end
   return false,"Choose a low, dry shore by water or lava."
  end
  if def.ShipRepairRadius then
   local map=self.O.Map()
   return navalRules.shoreAccess(map,cf.Position,18,waterClass)or navalRules.shoreAccess(map,cf.Position,18,"Lava"),"Choose a supported shore beside water or lava."
  end
  local profile=self.O.C.Units.RiverScout
  if self.Nav:launch(cf.Position,18,profile,waterClass,false) then return true end
  if kind=="Dock" and self.Nav:launch(cf.Position,18,profile,"Lava",false) then
   return true,nil,true
  end
  return false,"Choose a low, dry shore with room to launch a River Scout into water or lava."
 end
 return true
end
function S:capacity(ferry)
 local owner=self.O.Owner(ferry)
 return Transport.capacity(self.O.C,ferry,function(id)return owner and self.O.HasUpgrade(owner,id)or false end)
end
function S:passengerCount(ferry)
 local n=0;local manifest={}
 for u in self.Passengers[ferry]or{}do if alive(u)then n+=1;manifest[#manifest+1]={Id=u:GetAttribute("RTS_NetworkId"),Kind=u:GetAttribute("RTS_UnitType")}end end
 if ferry.Parent then ferry:SetAttribute("RTS_PassengerManifest115",#manifest>0 and game.HttpService:JSONEncode(manifest)or nil)end
 return n
end
function S:previewUnload115(p,ferry)
 if not alive(ferry)or not Transport.isTransport(self.O.C,ferry)or ferry:GetAttribute("RTS_OwnerUserId")~=p.UserId then return end
 local shore=self.Shore:context(ferry);local points,reserved={},{}
 if shore then for u in self.Passengers[ferry]or{}do if alive(u)then
  local at=self.Shore:slot(u,shore,reserved)
  if at then reserved[#reserved+1]=at;points[#points+1]={at.X,at.Y,at.Z}end
  if #points>=self:capacity(ferry) then break end
 end end end
 self.Remote:FireClient(p,"LandingPreview115",{Ferry=ferry:GetAttribute("RTS_NetworkId"),Positions=points})
end
function S:board(p,ferry,ids)
 if not alive(ferry)or not Transport.isTransport(self.O.C,ferry)or self.O.Team(ferry)~=self.O.State(p).TeamId or typeof(ids)~="table"or #ids>128 then return false end
 local shore=self.Shore:context(ferry)
 if not shore then self.O.Info(p,"Move the ferry close to a clear, low shore before boarding.");return false end
 self.Passengers[ferry]=self.Passengers[ferry]or{};local list=self.Passengers[ferry]
 local reserved=self:passengerCount(ferry);for _,claim in self.Boarding do if claim.Ferry==ferry then reserved+=1 end end
 local sent=0;local slots={}
 for _,id in ids do
  if reserved>=self:capacity(ferry) then break end
  local u=self.O.Resolve(id);local d=u and self.O.C.Units[u:GetAttribute("RTS_UnitType")]
  if not alive(u)or not d or u:GetAttribute("RTS_OwnerUserId")~=p.UserId or u:GetAttribute("RTS_Garrisoned")==true or self.Boarding[u]or not Transport.accepts(self.O.C,ferry,u)or u:GetAttribute("RTS_OutpostGuard")==true then continue end
  if flat(pos(u),shore.Origin)>55 then continue end
  local at=self.Shore:slot(u,shore,slots,pos(u))
  if not at then continue end
  slots[#slots+1]=at;reserved+=1;sent+=1
  local token=self.O.Stop(u);local claim={Ferry=ferry,Epoch=self.O.Epoch(),Shore=at};self.Boarding[u]=claim
  task.spawn(function()
   local reached=self.O.MoveGround(p,u,at,token,1.5)
   if self.Boarding[u]~=claim then return end;self.Boarding[u]=nil
   if self.O.Valid(u,token)and u.Parent then u:SetAttribute("RTS_Busy",false)end
   if not reached or not alive(u)or not alive(ferry)or claim.Epoch~=self.O.Epoch()or not self.O.Playing(p)or not self.O.Valid(u,token)or flat(pos(u),at)>2.5 or self:passengerCount(ferry)>=self:capacity(ferry) then return end
   local current=self.Shore:context(ferry)
   if not current or not self.Shore:safe(u,at,current,{})then
    self.O.Info(p,"Boarding stopped: the ferry moved or the shore became blocked.");return
   end
   list[u]={Owner=p};u:SetAttribute("RTS_Garrisoned",true);u:SetAttribute("RTS_Transported",true);u:SetAttribute("RTS_TransportId",ferry:GetAttribute("RTS_NetworkId"))
   local root=u.PrimaryPart;if root then root.Anchored=true;root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero end
   u:SetAttribute("RTS_Busy",false);ferry:SetAttribute("RTS_Passengers",self:passengerCount(ferry));self.O.Send()
  end)
 end
 local siege=Transport.definition(self.O.C,ferry).SiegeTransport
 self.O.Info(p,sent>0 and("Boarding "..sent..(siege and " siege engines."or " troops.").." Passengers die if the ferry sinks.")or(siege and "Select up to two nearby siege engines and move the ferry beside a clear, wide shore."or "Select eligible nearby foot troops and move the transport beside a clear, low shore."))
 return sent>0
end
function S:unload(p,ferry,passengerId)
 if not alive(ferry)or not Transport.isTransport(self.O.C,ferry)or ferry:GetAttribute("RTS_OwnerUserId")~=p.UserId then return false end
 local shore=self.Shore:context(ferry)
 if not shore then
  ferry:SetAttribute("RTS_UnloadStatus","Move close to a clear, low shore.")
  self.O.Info(p,"Move close to a clear, low shore to disembark. No landing marker is needed.");return false
 end
 local count=0;local reserved={}
 for u in self.Passengers[ferry]or{}do
  if passengerId~=nil and u:GetAttribute("RTS_NetworkId")~=passengerId then continue end
  if alive(u)then
   local at=self.Shore:slot(u,shore,reserved)
   if at then
    if count==0 then self.O.Stop(ferry)end
    self.Passengers[ferry][u]=nil;reserved[#reserved+1]=at;self.O.Stop(u)
    local outward=Vector3.new(at.X-shore.Origin.X,0,at.Z-shore.Origin.Z)
    u:PivotTo(outward.Magnitude>.01 and CFrame.lookAt(at,at+outward)or CFrame.new(at))
    u:SetAttribute("RTS_Garrisoned",false);u:SetAttribute("RTS_Transported",nil);u:SetAttribute("RTS_TransportId",nil);u:SetAttribute("RTS_Busy",false)
    if u.PrimaryPart then
     u.PrimaryPart.Anchored=false;u.PrimaryPart.AssemblyLinearVelocity=Vector3.zero;u.PrimaryPart.AssemblyAngularVelocity=Vector3.zero
     local humanoid=u:FindFirstChildOfClass("Humanoid");if humanoid then humanoid:MoveTo(u.PrimaryPart.Position)end
    end
    count+=1
   end
  else self.Passengers[ferry][u]=nil end
 end
 local remaining=self:passengerCount(ferry)
 ferry:SetAttribute("RTS_Passengers",remaining)
 ferry:SetAttribute("RTS_UnloadStatus",remaining>0 and"Not enough safe shore space. Clear room or move along the bank."or nil)
 self.O.Send()
 self.O.Info(p,count>0 and("Disembarked "..count.." troops."..(remaining>0 and(" "..remaining.." remain aboard; clear room or move along the bank.")or""))or remaining>0 and"No safe exit here. Move closer to a clear, low shore; troops remain aboard."or"No passengers aboard.")
 return remaining==0
end
function S:lost(ferry,list)
 self.Passengers[ferry]=nil
 for u in list do if u.Parent then u:Destroy()end end -- lost passengers give no artificial kill rewards
end
function S:trapVisible(p,model)
 local d=self.O.C.Buildings[model:GetAttribute("RTS_BuildingType")]
 if not d or not d.Trap then return true end
 if not p then return false end
 if self.O.Team(model)==self.O.State(p).TeamId then return true end
 if(model:GetAttribute("RTS_TrapRevealedUntil")or 0)>now()then return true end
 for _,u in self.O.Units:GetChildren()do
  if alive(u)and self.O.Team(u)==self.O.State(p).TeamId and (u:GetAttribute("RTS_UnitType")=="Scout"or d.WaterTrap107 and(u:GetAttribute("RTS_UnitType")=="RiverScout"or u:GetAttribute("RTS_UnitType")=="PatrolShip"))and u:GetAttribute("RTS_Garrisoned")~=true and flat(pos(u),pos(model))<=self.O.C.Expansion.TrapDetection and self.O.Sight(u,model)then return true end
 end
 return false
end
function S:tickTraps()
 local t=now()
 for _,b in self.O.Buildings:GetChildren()do
  local kind=b:GetAttribute("RTS_BuildingType");local d=self.O.C.Buildings[kind]
  if not d or not d.Trap or not alive(b)or b:GetAttribute("RTS_UnderConstruction")==true then continue end
  if not self.TrapTimes[b]then self.TrapTimes[b]=t+self.O.C.Expansion.TrapArm;b:SetAttribute("RTS_TrapArmsAt",self.TrapTimes[b]);b:SetAttribute("RTS_TrapStatus","Arming")end
  if t<self.TrapTimes[b]or b:GetAttribute("RTS_TrapSpent")then continue end
  b:SetAttribute("RTS_TrapStatus","Armed")
  local radius=d.TriggerRadius107 or 4
  local victims={};for _,u in self.O.Enemies(pos(b),radius)do
   local layer=u:GetAttribute("RTS_TargetLayer")or"Ground"
   if alive(u)and self.O.Team(u)~=self.O.Team(b)and self.O.Team(u)>0 and layer==(d.WaterTrap107 and"Sea"or"Ground")and u:GetAttribute("RTS_Garrisoned")~=true and flat(pos(u),pos(b))<=radius then victims[#victims+1]=u end
  end
  if #victims==0 then continue end
  if d.WaterTrap107 then
   local centre=pos(b)
    local edgeMultiplier=d.TrapEdgeDamageMultiplier169 or 1
    for _,u in victims do
     local fraction=math.clamp(flat(pos(u),centre)/radius,0,1)
     local damage=d.TrapDamage107*(1-(1-edgeMultiplier)*fraction)
     self.O.Damage(u,damage,b,"Splash")
    end
  elseif kind=="SnareTrap"then
   local u=victims[1];if(u:GetAttribute("RTS_BolaImmuneUntil")or 0)>t then continue end
   u:SetAttribute("RTS_RootedUntil",t+2);u:SetAttribute("RTS_BolaImmuneUntil",t+8)
  else for _,u in victims do local class=u:GetAttribute("RTS_CombatClass");self.O.Damage(u,(self.O.C.Expansion.TrapDamage or 18)+((class=="Cavalry"or class=="RangedCavalry")and(self.O.C.Expansion.TrapCavalryBonus or 15)or 0),b,"Splash")end end
  b:SetAttribute("RTS_TrapSpent",true);b:SetAttribute("RTS_TrapStatus","Triggered");b:SetAttribute("RTS_TrapRevealedUntil",t+2)
  self.O.Effect(pos(b),4,Color3.fromRGB(185,160,109),.6)
  local epoch=self.O.Epoch();task.delay(.7,function()if b.Parent and self.O.Epoch()==epoch then b:Destroy()end end)
 end
end
function S:tickLava(dt)
 local map=self.O.Map();if not map then return end
 self.Nav:refresh()
 local Surface=require(game.ReplicatedStorage.RTS.RTSBuildSurface)
 local function exposed(object)
  local at=object:GetPivot().Position;local liquid=self.Nav:waterAt(at,0)
  if not liquid or not liquid:GetAttribute("RTS_Lava63")then return false end
  local surfaceY=liquid.Position.Y+liquid.Size.Y/2
  if at.Y>surfaceY+6 or at.Y<liquid.Position.Y-liquid.Size.Y/2-.8 then return false end
  local hit=Surface.sample(map,at,{Rise=0,Drop=12,MinimumNormal=.5})
  return not hit or hit.Position.Y<=surfaceY+.08
 end
 for _,u in self.O.Units:GetChildren()do if alive(u)then
  local d=self.O.C.Units[u:GetAttribute("RTS_UnitType")]
  if d and d.MovementLayer=="Sea"then
   local owner=self.O.Owner(u);local safe=owner and self.O.HasUpgrade(owner,"ObsidianHulls")or false
   if u:GetAttribute("RTS_LavaSailing63")~=safe then u:SetAttribute("RTS_LavaSailing63",safe)end
  end
  if u:GetAttribute("RTS_Garrisoned")~=true and(not d or d.MovementLayer~="Air")and not u:GetAttribute("RTS_LavaSailing63")and exposed(u)then
   self.O.Damage(u,(d and d.MovementLayer=="Sea"and(self.O.C.Expansion.LavaBoatDamagePerSecond or 40)or(self.O.C.Expansion.LavaGroundDamagePerSecond or 30))*dt,nil,"Environment")
  end
 end end
 for _,player in game.Players:GetPlayers()do
  local c=player.Character;local hum=c and c:FindFirstChildOfClass("Humanoid")
  if hum and hum.Health>0 and self.O.Playing(player)and exposed(c)then hum:TakeDamage(20*dt)end
 end
end
function S:tick()
 local t=now();local dt=math.clamp(t-self.Last,0,.5);self.Last=t
 if not self.O.Playing()then return end
 for id,l in self.Loans do
  if l.Epoch~=self.O.Epoch()or not self.O.Playing(l.Player)then self.Loans[id]=nil
  elseif t>=l.Due then
   self:default(id,l)
  end
 end
 for id,untilAt in self.Penalty do if t>=untilAt then self.Penalty[id]=nil;self.O.Send()end end
 for ferry,list in self.Passengers do if not alive(ferry)then self:lost(ferry,list)end end
 self:tickLava(dt)
 self:tickTraps()
 require(script.Parent.RTSShipyardRepair).tick(self.O,dt,os.clock(),t)
 require(script.Parent.RTSMarineFleet).tick(self.O,os.clock())
 require(script.Parent.RTSHarborChain).tick(self.O,os.clock(),self.Nav)
 require(script.Parent.RTSFireShip).tick(self.O,os.clock(),require(script.Parent.RTSHarborChain))
 for _,u in self.O.Units:GetChildren()do
  local d=self.O.C.Units[u:GetAttribute("RTS_UnitType")]
  if d and d.MovementLayer=="Sea"then
   if d.TransportCapacity then local capacity=self:capacity(u);if u:GetAttribute("RTS_TransportCapacity")~=capacity then u:SetAttribute("RTS_TransportCapacity",capacity)end end
   local buff=alive(u)and d.CanAttackUnits and require(game.ReplicatedStorage.RTS.RTSNavalFeatures107).admiralMultiplier(u,u,self.O.Units)>1 or false
   if u:GetAttribute("RTS_AdmiralBuffed107")~=buff then u:SetAttribute("RTS_AdmiralBuffed107",buff)end
  end
 end
 local sites=self.O.Map():FindFirstChild("NavalSites");local claimed={};self.Fishing={}
 local Harbor=require(script.Parent.RTSFishingHarbor);local harbors=Harbor.list(self.O)
 local boats={};for _,u in self.O.Units:GetChildren()do if alive(u)and u:GetAttribute("RTS_UnitType")=="FishingBoat"then boats[#boats+1]=u end end
 table.sort(boats,function(a,b)return tostring(a:GetAttribute("RTS_NetworkId"))<tostring(b:GetAttribute("RTS_NetworkId"))end)
 for _,u in boats do
  local owner=self.O.Owner(u);local chosen
  if owner and self.O.Playing(owner)and u:GetAttribute("RTS_Busy")~=true and os.clock()-(u:GetAttribute("RTS_LastDamagedAt")or 0)>=self.O.C.Expansion.FishingDamageLock then
   for _,spot in sites and sites:GetChildren()or{}do if spot:GetAttribute("RTS_FishingSpot")==true and not(self.Nav:waterAt(spot.Position,0)and self.Nav:waterAt(spot.Position,0):GetAttribute("RTS_Lava63"))and not claimed[spot]and flat(pos(u),spot.Position)<=5 then chosen=spot;break end end
  end
  if chosen then
   local bonus=Harbor.multiplier(self.O,u,harbors)
   claimed[chosen]=u;local rate=self.O.C.Expansion.FishingPerSecond*bonus
   self.Fishing[owner.UserId]=(self.Fishing[owner.UserId]or 0)+rate
   u:SetAttribute("RTS_FishingIncome",rate);u:SetAttribute("RTS_FishingStatus",string.format("Gathering · %.1f gold/min%s",rate*60,bonus>1 and" · harbor bonus"or""))
  else u:SetAttribute("RTS_FishingIncome",0);u:SetAttribute("RTS_FishingStatus",u:GetAttribute("RTS_Busy")and"Sailing"or"Move beside an unoccupied shoal")end
 end
 if t-self.LastLedger>=1 then self.LastLedger=t;for _,p in game.Players:GetPlayers()do if self.O.Playing(p)then self:ledger(p)end end end
end
function S:aiFerries(owner,units,castlePosition)
 self.AITrips=self.AITrips or setmetatable({},{__mode="k"})
 local sites=self.O.Map():FindFirstChild("NavalSites");if not sites then return end
 local landings={};for _,s in sites:GetChildren()do if s:GetAttribute("RTS_Landing")then landings[#landings+1]=s end end
 table.sort(landings,function(a,b)return flat(a.Position,castlePosition)<flat(b.Position,castlePosition)end)
 local entry=landings[1];if not entry then return end
 local exit
 for _,s in landings do if(s.Position.X-castlePosition.X)*(entry.Position.X-castlePosition.X)<0 or math.sign(s.Position.X)~=math.sign(entry.Position.X)then
  if not exit or flat(s.Position,entry.Position)<flat(exit.Position,entry.Position)then exit=s end
 end end
 if not exit then return end
 for _,ferry in units do if alive(ferry)and ferry:GetAttribute("RTS_UnitType")=="Ferry"then
  local trip=self.AITrips[ferry]or{Phase="Approach",At=now()};self.AITrips[ferry]=trip
  if ferry:GetAttribute("RTS_Busy")then continue end
  local function sail(at)
   local token=self.O.Stop(ferry);ferry:SetAttribute("RTS_Busy",true)
   task.spawn(function()self.Nav:move(ferry,at,token,2)end)
  end
  if trip.Phase=="Approach"then
   if flat(pos(ferry),entry.Position)>15 then sail(entry.Position)
   else
    local candidates={};for _,u in units do
     local d=self.O.C.Units[u:GetAttribute("RTS_UnitType")]
     if #candidates<24 and u~=ferry and alive(u)and d and d.CanAttackUnits and not d.MovementLayer and not d.Companion and d.CombatClass~="Cavalry"and d.CombatClass~="RangedCavalry"and d.CombatClass~="Siege"and u:GetAttribute("RTS_UnitType")~="King"and flat(pos(u),entry.Position)<=55 then candidates[#candidates+1]=u:GetAttribute("RTS_NetworkId")end
    end
    self:board(owner,ferry,candidates);trip.Phase="Boarding";trip.At=now()
   end
  elseif trip.Phase=="Boarding"and now()-trip.At>=12 then
   if self:passengerCount(ferry)>0 then trip.Phase="Crossing";sail(exit.Position)else trip.Phase="Approach"end
  elseif trip.Phase=="Crossing"then
   if flat(pos(ferry),exit.Position)<=15 then self:unload(owner,ferry);if self:passengerCount(ferry)==0 then trip.Phase="Returning";sail(entry.Position)end
   else sail(exit.Position)end
  elseif trip.Phase=="Returning"then if flat(pos(ferry),entry.Position)<=15 then trip.Phase="Approach"else sail(entry.Position)end end
 end end
end
function S:reset()
 for _,name in {"Loans","History","Defaulted","Penalty","Rates","Passengers","Boarding","Fishing","TrapTimes"}do table.clear(self[name])end
 self.Nav.Map=nil;self.Last=now()
 if self.AITrips then table.clear(self.AITrips)end
end
return S

