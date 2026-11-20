-- Linked, bounded patrols. A dead guard slot has one server-owned respawn deadline.
local S={};S.__index=S
local function alive(x)return x and x.Parent and(x:GetAttribute("RTS_Health")or 0)>0 end
local function flat(a,b)return Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude end
local function now()return workspace:GetServerTimeNow()end
function S.new(o)
 local self=setmetatable({O=o,Posts={},Epoch=o.Epoch()},S)
 task.spawn(function()while true do task.wait(.35);self:tick()end end)
 return self
end
function S:active(post,j)
 return self.Posts[post]==j and not j.Cancelled and j.Epoch==self.O.Epoch()
  and alive(post)and self.O.Playing()and self.O.Owner(post)==j.Owner
end
function S:remove(post)
 local j=self.Posts[post];if not j then return end
 self.Posts[post]=nil;j.Cancelled=true
 if j.Connection then j.Connection:Disconnect();j.Connection=nil end
 for _,slot in j.Slots do
  slot.SpawnTicket=(slot.SpawnTicket or 0)+1;slot.Spawning=false
  if slot.Connection then slot.Connection:Disconnect();slot.Connection=nil end
  if slot.Unit then self.O.Stop(slot.Unit);slot.Unit:Destroy();slot.Unit=nil end
 end
end
function S:reset()
 local list={};for b in self.Posts do list[#list+1]=b end
 for _,b in list do self:remove(b)end
 self.Epoch=self.O.Epoch()
end
function S:register(post)
 local owner=self.O.Owner(post);if not owner then return end
 local old=self.Posts[post]
 if old and not old.Cancelled and old.Epoch==self.O.Epoch()and old.Owner==owner then return old end
 if old then self:remove(post)end
 local j={Owner=owner,Epoch=self.O.Epoch(),Slots={}}
 for i,kind in self.O.C.Outpost.Kinds do j.Slots[i]={Kind=kind,Due=now(),Index=i}end
 self.Posts[post]=j;j.Connection=post.Destroying:Connect(function()self:remove(post)end)
 post:SetAttribute("RTS_GuardHousing",self.O.C.Outpost.GuardHousing)
end
function S:lost(post,j,slot,u)
 if slot.Unit~=u then return end
 if slot.Connection then slot.Connection:Disconnect();slot.Connection=nil end
 slot.Unit=nil;slot.Target=nil;slot.Returning=false
 if not j.Cancelled and self.Posts[post]==j and j.Epoch==self.O.Epoch()then slot.Due=now()+self.O.C.Outpost.RespawnSeconds end
end
function S:spawn(post,j,slot)
 if not self:active(post,j)or slot.Spawning or alive(slot.Unit)then return end
 -- Claims are invalidated by removal/reset/re-registration. Both callbacks may
 -- yield while geometry or art is prepared; no cancelled request may commit.
 slot.Spawning=true;slot.SpawnTicket=(slot.SpawnTicket or 0)+1
 local ticket=slot.SpawnTicket
 local function current()return slot.SpawnTicket==ticket and self:active(post,j)end
 local function finish(retry)
  if slot.SpawnTicket~=ticket then return end
  slot.Spawning=false
  if retry and current()then slot.Due=now()+1 end
 end
 local function failure(stage,why)
  if now()>=(j.LogAfter or 0)then
   j.LogAfter=now()+5;warn("[RTS Outpost] "..stage.." failed: "..tostring(why))
  end
  finish(true)
 end
 local ok,cf=pcall(self.O.Spawn,post,slot.Kind,slot.Index,j.Slots)
 if not ok then failure("exit search",cf);return end
 if not current()then finish(false);return end
 if not cf then finish(true);return end
 local made,unit=pcall(self.O.Create,j.Owner,slot.Kind,cf,post)
 if not made then failure("guard creation",unit);return end
 if not current()or not alive(unit)then
  if unit then if unit.Parent then self.O.Stop(unit)end;unit:Destroy()end
  finish(true);return
 end
 slot.Unit=unit;slot.Target=nil;slot.Due=nil;slot.Spawning=false;slot.Home=cf.Position
 unit:SetAttribute("RTS_GuardSlot",slot.Index)
 unit:SetAttribute("RTS_OutpostHome",post:GetPivot().Position)
 unit:SetAttribute("RTS_Stance","Defensive")
 local hum=unit:FindFirstChildOfClass("Humanoid")
 if hum then slot.Connection=hum.Died:Connect(function()self:lost(post,j,slot,unit)end)end
end
function S:choose(post,j)
 local origin=post:GetPivot().Position;local best,score
 for _,u in self.O.Enemies(origin,self.O.C.Outpost.ThreatRadius)do
  if alive(u)and self.O.Team(u)~=self.O.Team(post)and self.O.Team(u)>0 and u:GetAttribute("RTS_Garrisoned")~=true and self.O.CanSee(j.Owner,u)then
   local d=flat(u:GetPivot().Position,origin)
   if d<=self.O.C.Outpost.ThreatRadius then
    local targetId=u:GetAttribute("RTS_AttackTarget")
    local threatened=targetId and self.O.Resolve(targetId)
    local priority=0
    if targetId==post:GetAttribute("RTS_NetworkId")then priority=-100
    elseif alive(threatened)and self.O.Team(threatened)==self.O.Team(post)and flat(threatened:GetPivot().Position,origin)<=self.O.C.Outpost.Leash then priority=-60 end
    local n=d+priority
    if not score or n<score then best=u;score=n end
   end
  end
 end
 return best
end
function S:tick()
 local o=self.O
 if self.Epoch~=o.Epoch()then self:reset()end
 if not o.Playing()then return end
 for _,b in o.Buildings:GetChildren()do
  if alive(b)and b:GetAttribute("RTS_BuildingType")=="Outpost"and b:GetAttribute("RTS_UnderConstruction")~=true and not self.Posts[b]then self:register(b)end
 end
 for post,j in self.Posts do
  if not alive(post)or j.Epoch~=o.Epoch()or not o.Owner(post)then self:remove(post);continue end
  if o.Elevation then o.Elevation:update(post)end
  local origin=post:GetPivot().Position;local target=self:choose(post,j);local count=0;local status={}
  for _,slot in j.Slots do
   if not self:active(post,j)then break end
   local u=slot.Unit
   if u and not alive(u)then self:lost(post,j,slot,u);u=nil end
   if not u and not slot.Spawning and now()>=(slot.Due or math.huge)then self:spawn(post,j,slot);u=slot.Unit end
   if not self:active(post,j)then break end
   if alive(u)then
    count+=1
    local outside=flat(u:GetPivot().Position,origin)>o.C.Outpost.Leash
    local validTarget=target and flat(target:GetPivot().Position,origin)<=o.C.Outpost.Leash
    if outside or not validTarget then
     if slot.Target then o.Stop(u);slot.Target=nil;slot.Returning=false end
     local home=slot.Home or origin
     if flat(u:GetPivot().Position,home)>o.C.Outpost.ReturnRadius then
      if not slot.Returning or u:GetAttribute("RTS_Busy")~=true then
       slot.Returning=true;o.Move(j.Owner,u,home)
      end
     elseif slot.Returning then o.Stop(u);slot.Returning=false end
    elseif not outside and(slot.Target~=target or u:GetAttribute("RTS_Busy")~=true)then
     slot.Target=target;slot.Returning=false;o.Attack(j.Owner,u,target)
    end
   end
   status[#status+1]={Kind=slot.Kind,Alive=alive(u)==true,RespawnAt=slot.Due or 0}
  end
  if not self:active(post,j)then continue end
  post:SetAttribute("RTS_GuardCount",count)
  local data=game.HttpService:JSONEncode(status)
  if data~=post:GetAttribute("RTS_GuardSlots")then post:SetAttribute("RTS_GuardSlots",data)end
 end
end
return S
