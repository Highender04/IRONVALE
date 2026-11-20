-- One bounded manager owns companion orders. No pet respawning or client damage authority.
local S={};S.__index=S
local function alive(u)return u and u.Parent and(u:GetAttribute("RTS_Health")or 0)>0 end
local function pos(u)return u and u.PrimaryPart and u.PrimaryPart.Position end
local function flat(a,b)return Vector3.new(a.X-b.X,0,a.Z-b.Z).Magnitude end
function S.new(o)
 local self=setmetatable({O=o,Packs={},Handlers=setmetatable({},{__mode="k"})},S)
 task.spawn(function()while true do task.wait(o.C.Beasts.Tick);self:tick()end end)
 return self
end
function S:attach(owner,handler)
 if owner.UserId==0 or self.Packs[handler]then return end
 local pack={Owner=owner,Hounds={},Epoch=self.O.Epoch(),Next={},Orders={},Pending={},SpawnAt=0}
 self.Packs[handler]=pack
 for i=1,self.O.C.Beasts.Count do pack.Pending[i]=true end
 self:spawnPending(handler,pack)
 handler:SetAttribute("RTS_PackCount",#pack.Hounds)
end
function S:spawnPending(handler,pack)
 if workspace:GetServerTimeNow()<(pack.SpawnAt or 0)then return end
 pack.SpawnAt=workspace:GetServerTimeNow()+1
 for index in pack.Pending do
  local cf=self.O.Spawn and self.O.Spawn(handler,index,pack.Hounds)
  if not cf then continue end
  local hound=self.O.Create(pack.Owner,"WarHound",cf)
  if hound then
   pack.Pending[index]=nil;pack.Hounds[#pack.Hounds+1]=hound;self.Handlers[hound]=handler
   hound:SetAttribute("RTS_HandlerId",handler:GetAttribute("RTS_NetworkId"))
   hound:SetAttribute("RTS_PackSide",index==1 and -1 or 1)
  end
 end
end
function S:handler(unit)return self.Handlers[unit]end
function S:resolve(objects)
 local result,seen={},{}
 for _,u in objects do local handler=self.Handlers[u]or u
  if alive(handler)and not seen[handler]then seen[handler]=true;result[#result+1]=handler end
 end
 return result
end
function S:recall(handler)
 local pack=self.Packs[handler];if not pack then return end
 pack.Target=nil;pack.Until=0;handler:SetAttribute("RTS_PackTarget",nil);handler:SetAttribute("RTS_MarkUntil",nil)
 for _,hound in pack.Hounds do if alive(hound)then self.O.Stop(hound);pack.Orders[hound]=nil;pack.Next[hound]=0 end end
end
function S:mark(handler,target)
 local pack=self.Packs[handler]
 if not pack or not alive(handler)or not alive(target)or not self.O.Playing()then return end
 if target:GetAttribute("RTS_ObjectType")~="Unit"or target:GetAttribute("RTS_Garrisoned")==true or (target:GetAttribute("RTS_TargetLayer")or"Ground")~="Ground"or self.O.Team(target)==self.O.Team(handler)then return end
 local a,b=pos(handler),pos(target)
 if not a or not b or flat(a,b)>self.O.C.Beasts.Leash or not self.O.CanSee(pack.Owner,target)then return end
 pack.Target=target;pack.Until=workspace:GetServerTimeNow()+self.O.C.Beasts.MarkSeconds+self.O.Research(pack.Owner)
 handler:SetAttribute("RTS_PackTarget",target:GetAttribute("RTS_NetworkId"));handler:SetAttribute("RTS_MarkUntil",pack.Until)
end
function S:retire(handler,pack)
 self.Packs[handler]=nil
 for _,hound in pack.Hounds do self.Handlers[hound]=nil;if hound.Parent then self.O.Stop(hound);hound:Destroy()end end
 if handler.Parent then handler:SetAttribute("RTS_PackCount",0);handler:SetAttribute("RTS_PackTarget",nil);handler:SetAttribute("RTS_MarkUntil",nil)end
end
function S:reset()
 local list={};for h,p in self.Packs do list[#list+1]={h,p}end
 for _,entry in list do self:retire(entry[1],entry[2])end
 table.clear(self.Handlers)
end
function S:tick()
 local o=self.O;local now=workspace:GetServerTimeNow()
 for handler,pack in self.Packs do
  if not alive(handler)or pack.Epoch~=o.Epoch()or not o.Playing()or(typeof(pack.Owner)=="Instance"and pack.Owner.Parent~=game:GetService("Players"))then self:retire(handler,pack);continue end
  local origin=pos(handler);if not origin then continue end
  if next(pack.Pending)then self:spawnPending(handler,pack)end
  local target=pack.Target;local tpos=pos(target)
  if target and(not alive(target)or target:GetAttribute("RTS_Garrisoned")==true or (target:GetAttribute("RTS_TargetLayer")or"Ground")~="Ground"or o.Team(target)==o.Team(handler)or now>pack.Until or not tpos or flat(origin,tpos)>o.C.Beasts.Leash or not o.CanSee(pack.Owner,target))then self:recall(handler);target=nil end
  local count=0
  for index,hound in pack.Hounds do
   if not alive(hound)then continue end
   count+=1
   if not hound:GetAttribute("RTS_HandlerId")then hound:SetAttribute("RTS_HandlerId",handler:GetAttribute("RTS_NetworkId"))end
   if now<(pack.Next[hound]or 0)then continue end
   if target then
    if pack.Orders[hound]~=target or hound:GetAttribute("RTS_Busy")~=true then
     o.Stop(hound);o.Attack(pack.Owner,hound,target);pack.Orders[hound]=target;pack.Next[hound]=now+o.C.Beasts.RetrySeconds
    end
   else
    local hp=pos(hound)
    if hp and flat(hp,origin)>o.C.Beasts.FollowDistance then
     if pack.Orders[hound]~="Follow"or hound:GetAttribute("RTS_Busy")~=true then
      o.Stop(hound);o.Follow(pack.Owner,hound,handler,Vector3.new((hound:GetAttribute("RTS_PackSide")or 1)*3,0,3));pack.Orders[hound]="Follow";pack.Next[hound]=now+o.C.Beasts.RetrySeconds
     end
    elseif pack.Orders[hound]and pack.Orders[hound]~="Follow"then o.Stop(hound);pack.Orders[hound]=nil end
   end
  end
  if handler:GetAttribute("RTS_PackCount")~=count then handler:SetAttribute("RTS_PackCount",count)end
 end
end
return S
