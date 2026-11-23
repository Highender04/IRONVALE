local Players=game:GetService("Players")
local Rules=require(game.ReplicatedStorage.RTS.RTSArmyRules)
local Service={};Service.__index=Service
local Range=require(game.ReplicatedStorage.RTS.RTSRangeRules)
local function attr(o,k,v)if o:GetAttribute(k)~=v then o:SetAttribute(k,v)end end
local function alive(o)return o and o.Parent and(o:GetAttribute("RTS_Health")or 0)>0 end
local function owned(o,id)return o:GetAttribute("RTS_OwnerUserId")==id end
function Service.new(o)
 local self=setmetatable({O=o,C=o.Constants,Guarded=setmetatable({},{__mode="k"}),Inspired=setmetatable({},{__mode="k"})},Service)
 task.spawn(function()while true do task.wait(.25);if o.Playing()then self:tick()else self.Guarded={};self.Inspired={}end end end)
 return self
end
function Service:counts(id)
 local counts={Siege=0}
 local function add(kind,reserved)
  local d=self.C.Units[kind];if not d then return end
  counts[kind]=(counts[kind]or 0)+1;if d.CombatClass=="Siege"then counts.Siege+=1 end
  if reserved then for companion,n in pairs(d.Companions or{})do counts[companion]=(counts[companion]or 0)+n end end
 end
 for _,u in self.O.Units:GetChildren()do if alive(u)and owned(u,id)and u:GetAttribute("RTS_OutpostGuard")~=true then add(u:GetAttribute("RTS_UnitType"))end end
 for _,b in self.O.Buildings:GetChildren()do if owned(b,id)then
  -- Patrol slots count even while dead or under construction; training cannot consume their reservations.
  if alive(b)and b:GetAttribute("RTS_BuildingType")=="Outpost"then
   for _,kind in self.C.Outpost.Kinds do add(kind)end
  end
  local q=self.O.Queues[b]
  if q then
   if q.ActiveItem and not q.ActiveItem.Cancelled and not q.ActiveItem.Spawned then add(q.ActiveItem.UnitType,true)end
   for _,item in q.Items do if not item.Cancelled then add(item.UnitType,true)end end
  elseif b:GetAttribute("RTS_TrainingType")then add(b:GetAttribute("RTS_TrainingType"),true)end
 end end
 for _,b in self.O.Castles:GetChildren()do if owned(b,id)then
  local q=self.O.Queues[b];if q then
   if q.ActiveItem and not q.ActiveItem.Cancelled and not q.ActiveItem.Spawned then add(q.ActiveItem.UnitType,true)end
   for _,item in q.Items do if not item.Cancelled then add(item.UnitType,true)end end
  elseif b:GetAttribute("RTS_TrainingType")then add(b:GetAttribute("RTS_TrainingType"),true)end
 end end
 return counts
end
function Service:canRecruit(id,kind)
 local counts=self:counts(id);local allowed,message=Rules.allowed(self.C,counts,kind)
 if not allowed then return false,message end
 for companion,n in pairs(self.C.Units[kind].Companions or{})do
  if(counts[companion]or 0)+n>Rules.cap(self.C,companion)then return false,"No room for the accompanying hounds, including queued packs."end
 end
 return true
end
function Service:canBuild(owner,cf,size,kind)
 local team=self.O.Team(owner)
 local limit=self.C.BuildingLimits and self.C.BuildingLimits[kind]
 if limit then
  local count=0
  for _,b in self.O.Buildings:GetChildren()do if alive(b)and owned(b,owner.UserId)and b:GetAttribute("RTS_BuildingType")==kind then count+=1 end end
  if count>=limit then return false,"Maximum "..limit.." "..(self.C.Buildings[kind].DisplayName or kind)..", including construction."end
 end
 if kind=="Outpost"then
  if self.O.HousingAvailable(owner)<self.C.Outpost.GuardHousing then return false,"Outpost guards reserve 5 housing. Build a House first."end
  local counts=self:counts(owner.UserId)
  for _,unit in self.C.Outpost.Kinds do
   local ok,message=Rules.allowed(self.C,counts,unit)
   if not ok then return false,"Patrol reservation: "..message end
   counts[unit]=(counts[unit]or 0)+1
  end
 end
 for _,folder in {self.O.Units,self.O.Buildings,self.O.Castles}do
  local exclusion=folder==self.O.Units and self.C.ConstructionExclusion.Units or self.C.ConstructionExclusion.Buildings
  for _,enemy in folder:GetChildren()do
   local et=enemy:GetAttribute("RTS_TeamId")
   if alive(enemy)and et and et>0 and et~=team and enemy:GetAttribute("RTS_Garrisoned")~=true then
    local p=cf:PointToObjectSpace(enemy:GetPivot().Position)
    local dx=math.max(0,math.abs(p.X)-size.X/2);local dz=math.max(0,math.abs(p.Z)-size.Z/2)
    local radius=folder==self.O.Units and 2 or math.min(22,enemy:GetExtentsSize().Magnitude/3)
    if dx*dx+dz*dz<(exclusion+radius)^2 then return false,"This construction site is contested. Secure the area first."end
   end
  end
 end
 return true
end
function Service:members(commander)
 local list={};local id=commander:GetAttribute("RTS_NetworkId")
 if not id then return list end
 for _,u in self.O.Units:GetChildren()do if alive(u)and u:GetAttribute("RTS_CommanderId")==id and owned(u,commander:GetAttribute("RTS_OwnerUserId"))then list[#list+1]=u end end
 return list
end
function Service:assign(owner,commander,units)
 if not alive(commander)or not owned(commander,owner.UserId)or commander:GetAttribute("RTS_UnitType")~="Commander"then return false,"Select your Commander with the troops to assign."end
 local id=commander:GetAttribute("RTS_NetworkId");local count=#self:members(commander);local changed=0
 for _,u in units do
  local kind=u:GetAttribute("RTS_UnitType")
  if count>=self.C.Army.SquadCapacity then break end
  if alive(u)and owned(u,owner.UserId)and u:GetAttribute("RTS_OutpostGuard")~=true and not(self.C.Units[kind]or{}).Companion and kind~="King"and kind~="Commander"and u:GetAttribute("RTS_CommanderId")~=id then attr(u,"RTS_CommanderId",id);count+=1;changed+=1 end
 end
 attr(commander,"RTS_SquadCount",#self:members(commander))
 return changed>0,"Assigned "..changed.." troops. Squad: "..tostring(commander:GetAttribute("RTS_SquadCount")).."/"..self.C.Army.SquadCapacity.."."
end
function Service:expand(units)
 local result,seen={},{}
 local function add(u)if #result<128 and alive(u)and u:GetAttribute("RTS_OutpostGuard")~=true and not seen[u]then seen[u]=true;result[#result+1]=u end end
 for _,u in units do add(u);if u:GetAttribute("RTS_UnitType")=="Commander"then for _,m in self:members(u)do add(m)end end end
 return result
end
function Service:sound(owner,unit)
 if not alive(unit)or not owned(unit,owner.UserId)or unit:GetAttribute("RTS_UnitType")~="Hornbearer"then return false,"Select your Hornbearer."end
 if unit:GetAttribute("RTS_Garrisoned")==true then return false,"Leave the Warhorn before sounding the field horn."end
 local now=workspace:GetServerTimeNow()
 if (unit:GetAttribute("RTS_HornCooldownUntil")or 0)>now then return false,"The field horn is recovering."end
 unit:SetAttribute("RTS_HornPlayingUntil",now+self.C.Army.HornDuration);unit:SetAttribute("RTS_HornCooldownUntil",now+self.C.Army.HornCooldown)
 unit:SetAttribute("RTS_ActionStartedAt",now);unit:SetAttribute("RTS_ActionDuration",self.C.Army.HornDuration);unit:SetAttribute("RTS_ActionImpactAt",now+.4)
 return true,"Field horn: nearby troops gain 8% damage for six seconds."
end
function Service:bola(attacker,target)
 if not attacker or not target or target:GetAttribute("RTS_TeamId")==attacker:GetAttribute("RTS_TeamId")or attacker:GetAttribute("RTS_UnitType")~="Bola"or not alive(target)or target:GetAttribute("RTS_ObjectType")~="Unit"or (target:GetAttribute("RTS_TargetLayer")or"Ground")~="Ground"then return false end
 local now=workspace:GetServerTimeNow()
 if (target:GetAttribute("RTS_BolaImmuneUntil")or 0)>now then return false end
 target:SetAttribute("RTS_RootedUntil",now+self.C.Army.BolaSeconds)
 target:SetAttribute("RTS_BolaImmuneUntil",now+self.C.Army.BolaSeconds+self.C.Army.BolaImmunitySeconds)
 local h=target:FindFirstChildOfClass("Humanoid");if h then h.WalkSpeed=0 end
 return true
end
function Service:damageTaken(target)return self.Guarded[target]and self.C.Army.WarhornDamageTaken or 1 end
function Service:damageMultiplier(unit)
 local horn=self.Inspired[unit]and self.C.Army.HornDamage or 1
 local cry=unit and(unit:GetAttribute("RTS_BattleCryUntil")or 0)>workspace:GetServerTimeNow()and self.C.Spells.BattleCry.DamageMultiplier or 1
 return math.max(horn,cry)
end
function Service:repairWall(player,target,seconds)
 if not require(game.ReplicatedStorage.RTS.RTSGameplayRules).repairReady(self.C,target)then return end
 self.WallJobs=self.WallJobs or setmetatable({},{__mode="k"})
 local hp,max=target:GetAttribute("RTS_Health")or 0,target:GetAttribute("RTS_MaxHealth")or 0
 if not alive(target)or max<=hp then self.WallJobs[target]=nil;return end
 local state=self.O.State(player);local cost=(max-hp)*self.C.Repair.GoldPerHP
 if state.Gold<cost then target:SetAttribute("RTS_RepairStatus","Needs "..math.ceil(cost).." gold");return end
 local damage=target:GetAttribute("RTS_LastDamagedAt")
 local job=self.WallJobs[target]
 if not job or job.Damage~=damage then job={Work=0,Damage=damage};self.WallJobs[target]=job end
 job.LastAt=workspace:GetServerTimeNow();job.Work+=math.clamp(seconds,0,.5);target:SetAttribute("RTS_WallRepairProgress",math.min(1,job.Work/self.C.Army.WallRepairSeconds))
 target:SetAttribute("RTS_RepairStatus","Repairing wall")
 if job.Work>=self.C.Army.WallRepairSeconds then
  state.Gold-=cost;target:SetAttribute("RTS_Health",max);target:SetAttribute("RTS_WallRepairProgress",nil);target:SetAttribute("RTS_RepairStatus",nil);self.WallJobs[target]=nil
 end
end
-- Pass 201: a Commander's squad is one army. Members copy his stance, and idle members march to their slot in a
-- block behind him (rows of six, facing his way) whenever they drift away, so moving him moves the army.
Service.SlotColumns,Service.SlotSpacing,Service.SlotBehind,Service.FollowSlack=6,3.4,5,8
function Service.slot(index)
 local col=(index-1)%Service.SlotColumns;local row=math.floor((index-1)/Service.SlotColumns)
 return Vector3.new((col-(Service.SlotColumns-1)/2)*Service.SlotSpacing,0,Service.SlotBehind+row*Service.SlotSpacing)
end
do -- self-check: first row is centred behind the leader, the seventh troop starts the second row
 local a,b,g=Service.slot(1),Service.slot(6),Service.slot(7)
 assert(math.abs(a.X+b.X)<1e-6 and a.Z==Service.SlotBehind and g.Z>a.Z and g.X==a.X)
end
function Service:lead(commanders,units)
 if not self.O.Follow then return end
 self.NextFollow=self.NextFollow or setmetatable({},{__mode="k"})
 local squads={}
 for _,u in units do local id=u:GetAttribute("RTS_CommanderId");if id and commanders[id]and alive(u)then squads[id]=squads[id]or{};table.insert(squads[id],u)end end
 local now=os.clock()
 for id,members in squads do
  local commander=commanders[id]
  if commander:GetAttribute("RTS_Garrisoned")==true then continue end
  local stance=commander:GetAttribute("RTS_Stance")or"Defensive"
  table.sort(members,function(a,b)return(a:GetAttribute("RTS_NetworkId")or 0)<(b:GetAttribute("RTS_NetworkId")or 0)end)
  local pivot=commander:GetPivot();local look=Vector3.new(pivot.LookVector.X,0,pivot.LookVector.Z)
  look=look.Magnitude>.1 and look.Unit or Vector3.new(0,0,-1)
  local frame=CFrame.lookAt(pivot.Position,pivot.Position+look)
  for i,u in members do
   attr(u,"RTS_Stance",stance)
   attr(u,"RTS_DeliberateDefense115",stance=="Hold"or nil)
   if stance=="Hold"or u:GetAttribute("RTS_Busy")==true or u:GetAttribute("RTS_Garrisoned")==true or now<(self.NextFollow[u]or 0)then continue end
   local o=Service.slot(i);local goal=frame:PointToWorldSpace(Vector3.new(o.X,0,o.Z))
   local at=u:GetPivot().Position
   if Vector3.new(at.X-goal.X,0,at.Z-goal.Z).Magnitude>Service.FollowSlack then
    self.NextFollow[u]=now+1.5
    self.O.Follow(u,goal)
   end
  end
 end
end
function Service:tick()
 local units=self.O.Units:GetChildren();local buildings=self.O.Buildings:GetChildren();local guards,inspired={},{};local commanders={}
 local now=workspace:GetServerTimeNow()
 for _,u in units do if alive(u)then
  if u:GetAttribute("RTS_UnitType")=="Commander"then commanders[u:GetAttribute("RTS_NetworkId")]=u end
  if u:GetAttribute("RTS_UnitType")=="Hornbearer"then
   local building=self.O.GarrisonBuilding(u)
   if u:GetAttribute("RTS_Garrisoned")==true and alive(building)and building:GetAttribute("RTS_BuildingType")=="Warhorn"and building:GetAttribute("RTS_UnderConstruction")~=true then
    guards[#guards+1]={Position=building:GetPivot().Position,Team=u:GetAttribute("RTS_TeamId"),Building=building}
   elseif u:GetAttribute("RTS_Garrisoned")~=true and(u:GetAttribute("RTS_HornPlayingUntil")or 0)>now then inspired[#inspired+1]=u end
  end
 end end
 local squadCounts={}
 for _,u in units do
  local id=u:GetAttribute("RTS_CommanderId");local commander=id and commanders[id]
  if id and(not commander or not owned(u,commander:GetAttribute("RTS_OwnerUserId")))then attr(u,"RTS_CommanderId",nil)
  elseif commander and alive(u)then squadCounts[id]=(squadCounts[id]or 0)+1 end
 end
 self.Guarded={};self.Inspired={}
 for _,b in buildings do
  local kind=b:GetAttribute("RTS_BuildingType")
  local wallJob=self.WallJobs and self.WallJobs[b]
  if wallJob then
   if wallJob.Damage~=b:GetAttribute("RTS_LastDamagedAt")then
    self.WallJobs[b]=nil;attr(b,"RTS_WallRepairProgress",nil)
   elseif now-(wallJob.LastAt or now)>1 then attr(b,"RTS_RepairStatus","Repair paused")end
  end
  if alive(b)and b:GetAttribute("RTS_UnderConstruction")~=true then
   if kind=="Keep"then
    local owner=self.O.Owner(b);local upgraded=owner and self.O.HasUpgrade(owner,"KeepMuster2")
    if upgraded and b:GetAttribute("RTS_Level")~=2 then local hp=b:GetAttribute("RTS_Health")or 0;local max=b:GetAttribute("RTS_MaxHealth")or self.C.Buildings.Keep.MaxHealth;local gain=self.C.Buildings.Keep.MusterHealthBonus or 500;b:SetAttribute("RTS_MaxHealth",max+gain);b:SetAttribute("RTS_Health",hp/max*(max+gain));b:SetAttribute("RTS_Level",2);require(game.ReplicatedStorage.RTS.RTSModelFit99).level(b,2,true)end
    attr(b,"RTS_KeepProduction",upgraded and 1.25 or 1.15)
   end
   local defensive=b:GetAttribute("RTS_CombatClass")=="Fortification"or kind=="LinkedWall"or(self.C.Buildings[kind]and self.C.Buildings[kind].AttackRange)
   if defensive then for _,g in guards do
    local inReach=Range.inAttackRange(b,g.Position,self.C.Army.WarhornRadius)
    if inReach and g.Team==b:GetAttribute("RTS_TeamId") then self.Guarded[b]=true;break end
   end end
   if kind=="Warhorn"then local active=false;for _,g in guards do if g.Building==b then active=true end end;attr(b,"RTS_HornActive",active)end
  end
  attr(b,"RTS_HornGuard",self.Guarded[b]==true)
 end
 for _,b in self.O.Castles:GetChildren()do
  for _,g in guards do
   local inReach=Range.inAttackRange(b,g.Position,self.C.Army.WarhornRadius)
   if inReach and alive(b) and g.Team==b:GetAttribute("RTS_TeamId") then self.Guarded[b]=true;break end
  end
  attr(b,"RTS_HornGuard",self.Guarded[b]==true)
 end
 self:lead(commanders,units)
 for _,u in units do
  if u:GetAttribute("RTS_UnitType")=="Commander"then attr(u,"RTS_SquadCount",squadCounts[u:GetAttribute("RTS_NetworkId")]or 0)end
  if alive(u)and u:GetAttribute("RTS_Garrisoned")~=true then
   local d=self.C.Units[u:GetAttribute("RTS_UnitType")]
   if d and(d.AttackDamage or 0)>0 then for _,h in inspired do
    local inReach=Range.inAttackRange(h,u,self.C.Army.HornRadius)
    if inReach and h:GetAttribute("RTS_TeamId")==u:GetAttribute("RTS_TeamId") then self.Inspired[u]=true;break end
   end end
  end
  attr(u,"RTS_HornInspired",self.Inspired[u]==true)
 end
end
return Service
