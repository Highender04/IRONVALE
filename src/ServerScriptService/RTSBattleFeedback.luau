local Players=game:GetService("Players")
local Http=game:GetService("HttpService")
local Feedback={};Feedback.__index=Feedback
local kinds={Attack=true,Defend=true,Help=true,Expand=true}
local function remote(folder,name,class)local r=folder:FindFirstChild(name)or Instance.new(class);r.Name=name;r.Parent=folder;return r end
function Feedback.new(options)
 local self=setmetatable({Options=options,Stats={},Dead=setmetatable({},{__mode="k"}),RaidAt={},PingAt={},Recent={}},Feedback)
 self.Event=remote(options.RTS.Events,"BattleFeedback","RemoteEvent")
 self.Ping=remote(options.RTS.Events,"TeamPing","RemoteEvent")
 self.Ping.OnServerEvent:Connect(function(p,kind,pos)
  if not options.Playing(p)or not kinds[kind]or typeof(pos)~="Vector3"then return end
  for _,n in {pos.X,pos.Y,pos.Z}do if n~=n or math.abs(n)>100000 then return end end
  if os.clock()-(self.PingAt[p.UserId]or -math.huge)<3 then return end
  if not options.ValidPosition(pos)or not options.Visible(p,pos)then return end
  pos=options.Ground(pos)or pos
  self.PingAt[p.UserId]=os.clock()
  local data={Kind="Ping",Id=Http:GenerateGUID(false),Type=kind,Position=pos,UserId=p.UserId,Name=p.DisplayName,Expires=workspace:GetServerTimeNow()+8}
  for _,ally in Players:GetPlayers()do if options.Playing(ally)and ally:GetAttribute("RTS_TeamId")==p:GetAttribute("RTS_TeamId")then self.Event:FireClient(ally,data)end end
 end)
 Players.PlayerRemoving:Connect(function(p)self.PingAt[p.UserId]=nil;self.RaidAt[p.UserId]=nil end)
 -- pass 216: army value per team and Farms per player every SAMPLE seconds, for the results graph and tips
 if options.Units and options.Buildings then task.spawn(function()while true do task.wait(Feedback.SAMPLE)if self.Sampling then self:sample()end end end)end
 task.spawn(function()
  while true do task.wait(2)
   for _,p in Players:GetPlayers()do if options.Playing(p)then
    local allies={}
    for _,ally in Players:GetPlayers()do
     if ally~=p and options.Playing(ally)and ally:GetAttribute("RTS_TeamId")==p:GetAttribute("RTS_TeamId")then
      local row=options.Ally(ally);row.Name=ally.DisplayName;row.UserId=ally.UserId;table.insert(allies,row)
     end
    end
    self.Event:FireClient(p,{Kind="Allies",Players=allies})
   end end
  end
 end)
 return self
end
Feedback.SAMPLE=15
Feedback.MAX_SAMPLES=160 -- 40 minutes; later samples are dropped
function Feedback:reset()
 self.Stats={};self.Dead=setmetatable({},{__mode="k"});self.RaidAt={};self.PingAt={};self.Army={};self.Sampling=false
 self.Event:FireAllClients({Kind="Reset"})
end
function Feedback:stats(id)
 self.Stats[id]=self.Stats[id]or{GoldEarned=0,UnitsLost=0,BuildingsDestroyed=0,UnitsDefeated=0,FarmsLost=0,EnemyFarmsDestroyed=0,EnemyCastlesDestroyed=0,EnemyCastleDamage=0,LostToCastle=0,PeakFarms=0}
 return self.Stats[id]
end
function Feedback:income(p,amount)self:stats(p.UserId).GoldEarned+=amount end
function Feedback:hit(target,attacker,amount,killed)
 if target:GetAttribute("RTS_OutpostGuard")==true then return end
 local owner=target:GetAttribute("RTS_OwnerUserId")
 local attackerOwner=attacker and attacker:GetAttribute("RTS_OwnerUserId")
 local building=target:GetAttribute("RTS_BuildingType")
 local enemy=attacker and attacker:GetAttribute("RTS_TeamId")and target:GetAttribute("RTS_TeamId")and attacker:GetAttribute("RTS_TeamId")~=target:GetAttribute("RTS_TeamId")
 if amount>0 and enemy and attackerOwner then
  if building=="Castle" then self:stats(attackerOwner).EnemyCastleDamage+=amount end
  local p=Players:GetPlayerByUserId(attackerOwner)
  if p and self.Options.Progress then self.Options.Progress(p,"CombatDamage",amount,target:GetAttribute("RTS_NetworkId")or target.Name,attacker:GetAttribute("RTS_ObjectType")=="Unit"and attacker:GetAttribute("RTS_UnitType")~="King")end
 end
 if amount>0 and enemy and owner then self:raid(target,owner,building)end
 if not killed or self.Dead[target]then return end
 self.Dead[target]=true
 local unit=target:GetAttribute("RTS_ObjectType")=="Unit"
 if unit and owner then
  self:stats(owner).UnitsLost+=1
  if attacker and attacker:GetAttribute("RTS_BuildingType")=="Castle"then self:stats(owner).LostToCastle+=1 end
  local victim=Players:GetPlayerByUserId(owner)
  if victim and self.Options.Progress then self.Options.Progress(victim,"UnitsLost",1,target:GetAttribute("RTS_NetworkId")or target.Name,false)end
 end
 if building=="Farm" and enemy and owner then self:stats(owner).FarmsLost+=1 end
 if attackerOwner and attackerOwner~=owner then
  if enemy and self.Options.Progress then
   local p=Players:GetPlayerByUserId(attackerOwner)
   if p and(unit or building~="LinkedWall"and building~="SnareTrap"and building~="Caltrops")then
    self.Options.Progress(p,unit and"UnitsDefeated"or"BuildingsDestroyed",1,target:GetAttribute("RTS_NetworkId")or target.Name,attacker:GetAttribute("RTS_ObjectType")=="Unit"and attacker:GetAttribute("RTS_UnitType")~="King",{AttackerType=attacker:GetAttribute("RTS_UnitType"),TargetType=unit and target:GetAttribute("RTS_UnitType")or building})
   end
  end
  local stats=self:stats(attackerOwner)
  if unit then stats.UnitsDefeated+=1 else stats.BuildingsDestroyed+=1 end
  if enemy and building=="Farm" then stats.EnemyFarmsDestroyed+=1 end
  if enemy and building=="Castle" then stats.EnemyCastlesDestroyed+=1 end
 end
end
function Feedback:raid(target,owner,building)
 local p=Players:GetPlayerByUserId(owner);if not p or not self.Options.Playing(p)then return end
 local position=self.Options.Position(target);if not position then return end
 local kind=building=="Castle"and"Castle"or building=="Farm"and"Farm"or building and"Buildings"or"Army"
 local now=os.clock();local bucket=self.RaidAt[owner]
 if not bucket then bucket={Cells={},LastSend=-math.huge};self.RaidAt[owner]=bucket end
 for key,item in bucket.Cells do if now-item.At>12 then bucket.Cells[key]=nil end end
 local key=kind..":"..math.floor(position.X/36)..":"..math.floor(position.Z/36)
 local item=bucket.Cells[key];local fresh=not item
 if not item then item={At=now,Sent=-math.huge,Count=0};bucket.Cells[key]=item end
 item.At=now;item.Count=math.min(99,item.Count+1)
 if now-item.Sent<4 or now-bucket.LastSend<.75 then return end
 item.Sent=now;bucket.LastSend=now
 self.Event:FireClient(p,{Kind="Raid",Id=key,Building=kind,Position=position,Count=item.Count,Fresh=fresh,Expires=workspace:GetServerTimeNow()+8})
end
function Feedback:begin(participants)
 self.Roster={};for _,p in participants do table.insert(self.Roster,{UserId=p.UserId,Name=p.DisplayName,Team=p:GetAttribute("RTS_TeamId")})end
 self.Army={};self.Samples=0;self.Sampling=true
end
-- Gold value of every living non-King unit per team (bots included), and each roster player's finished Farms.
function Feedback:sample()
 if self.Samples>=Feedback.MAX_SAMPLES then return end
 local units=require(self.Options.RTS.Constants).Units
 local value={}
 for _,u in self.Options.Units:GetChildren()do
  local team=u:GetAttribute("RTS_TeamId");local def=units[u:GetAttribute("RTS_UnitType")or""]
  if team~=nil and def and(u:GetAttribute("RTS_Health")or 1)>0 then local key=tostring(team);value[key]=(value[key]or 0)+(def.GoldCost or 0)end
 end
 local farms={}
 for _,b in self.Options.Buildings:GetChildren()do
  local owner=b:GetAttribute("RTS_OwnerUserId")
  if owner and b:GetAttribute("RTS_BuildingType")=="Farm"and b:GetAttribute("RTS_UnderConstruction")~=true then farms[owner]=(farms[owner]or 0)+1 end
 end
 self.Samples+=1
 for _,p in self.Roster or{}do value[tostring(p.Team)]=value[tostring(p.Team)]or 0 end
 for key,v in value do local list=self.Army[key];if not list then list=table.create(self.Samples-1,0);self.Army[key]=list end;list[self.Samples]=v end
 for key,list in self.Army do if #list<self.Samples then list[self.Samples]=0 end end
 for _,p in self.Roster or{}do local s=self:stats(p.UserId);s.PeakFarms=math.max(s.PeakFarms,farms[p.UserId]or 0)end
end
function Feedback:snapshot(participants)
 self.Sampling=false
 local out={}
 for _,p in self.Roster or{}do
  local row=table.clone(self:stats(p.UserId));row.UserId=p.UserId;row.Name=p.Name;row.Team=p.Team
  local mine=tostring(p.Team);local enemy={}
  for key,list in self.Army or{}do if key~=mine then for i,v in list do enemy[i]=math.max(enemy[i]or 0,v)end end end
  row.Army=self.Army and self.Army[mine]or{};row.EnemyArmy=enemy;row.SampleSeconds=Feedback.SAMPLE
  table.insert(out,row)
 end
 return out
end
return Feedback

