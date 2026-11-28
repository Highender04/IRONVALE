-- Construction assignments keep paid sites recoverable without taking nearby manual orders.
local Construction={}
Construction.__index=Construction
local function alive(unit)
 local hum=unit and unit.Parent and unit:FindFirstChildOfClass("Humanoid")
 return hum and hum.Health>0 and unit:GetAttribute("RTS_Garrisoned")~=true
end
local function distance(a,b)return Vector3.new(a.X-b.X,0,a.Z-b.Z).Magnitude end
local function setWorking(unit, site)
 if site then
  -- Stream a facing direction instead of exposing a separate construction position.
  if unit:GetAttribute("RTS_Constructing")~=true then
   local delta=site:GetPivot().Position-unit:GetPivot().Position
   local facing=Vector3.new(delta.X,0,delta.Z)
   unit:SetAttribute("RTS_BuildFacing177",facing.Magnitude>.01 and facing.Unit or nil)
  end
 else
  unit:SetAttribute("RTS_BuildFacing177",nil)
 end
 unit:SetAttribute("RTS_Constructing",site~=nil)
end
function Construction.new(options)
 return setmetatable({Options=options,BuildQueues=setmetatable({},{__mode="k"}),Sites=setmetatable({},{__mode="k"}),Workers=setmetatable({},{__mode="k"}),Evacuations=setmetatable({},{__mode="k"})},Construction)
end
function Construction:releaseUnit(unit)
 local work=self.Workers[unit]
 if not work then return end
 self.Workers[unit]=nil
 local site=self.Sites[work.Site];if site then site.Workers[unit]=nil end
 if unit.Parent then
  setWorking(unit,nil);unit:SetAttribute("RTS_WorkStatus",nil)
  if unit:GetAttribute("RTS_CommandToken")==work.Token then
   if self.Options.Navigation then self.Options.Navigation:cancel(unit)end
   unit:SetAttribute("RTS_Busy",false)
  end
 end
end
function Construction:release(site)
 local record=self.Sites[site]
 if not record then return end
 local list={}for unit in pairs(record.Workers)do list[#list+1]=unit end
 for _,unit in ipairs(list)do if self.Workers[unit]and self.Workers[unit].Site==site then self:releaseUnit(unit)end end
 if record.Connection then record.Connection:Disconnect()end
 self.Sites[site]=nil
end
function Construction:reset()
 local list={}for site in pairs(self.Sites)do list[#list+1]=site end
 for _,site in ipairs(list)do self:release(site)end
 table.clear(self.Workers);table.clear(self.Evacuations);table.clear(self.BuildQueues)
end
function Construction:workDistance(position,site,def)
 if self.Options.SurfaceDistance then return self.Options.SurfaceDistance(position,site)end
 return distance(position,site:GetPivot().Position)
end
function Construction:bounds(site,def)
 local root=site.PrimaryPart;local cf=site:GetAttribute("RTS_BodyCF99");local size=site:GetAttribute("RTS_BodySize99")
 if root and typeof(cf)=="CFrame"and typeof(size)=="Vector3"then return root.CFrame*cf,size end
 return site:GetPivot(),def.Size
end
function Construction:outside(site,def,position)
 local cf,size=self:bounds(site,def);local p=cf:PointToObjectSpace(position)
 return math.abs(p.X)>=size.X/2+2.5 or math.abs(p.Z)>=size.Z/2+2.5
end
function Construction:standPoint(site,def,unit,options)
 options=options or{};local range=options.Range or self.Options.Config.BuildRange
 local position=self.Options.Position(unit);if not position then return nil end
 local cf,size=self:bounds(site,def)
 local record=self.Sites[site]
 local function reachableWork(point)
  if options.SurfaceDistance then
   if self.Options.SurfaceDistance(point,site)>range-.15 then return false end
  elseif self:workDistance(point,site,def)>range-.15 then return false end
  return not self.Options.AccessibleAt or self.Options.AccessibleAt(point,site,def)
 end
 local function unreserved(point)
  for _,at in options.Rejected or{}do if distance(point,at)<1.5 then return false end end
  if options.Repair then
   local id=site:GetAttribute("RTS_NetworkId")or site.Name
   for _,other in self.Options.Units:GetChildren()do
    local at=other:GetAttribute("RTS_RepairStandPoint")
    if other~=unit and other:GetAttribute("RTS_RepairTarget")==id and typeof(at)=="Vector3"and distance(point,at)<3.6 then return false end
   end
  end
  for other,work in record and record.Workers or{}do
   if other~=unit and work.Point and distance(point,work.Point)<3.6 then return false end
  end
  return true
 end
 if self:outside(site,def,position)and reachableWork(position)and unreserved(position)then
  local standing=self.Options.StandClear(position,unit)
  if standing and reachableWork(standing)then return standing end
 end
 local relative=cf:PointToObjectSpace(position)
 local best,score
 for _,margin in ipairs({3.5,5,8,11})do
  local x,z=size.X/2+margin,size.Z/2+margin
  for _,offset in ipairs({
   Vector3.new(x,0,math.clamp(relative.Z,-size.Z/2,size.Z/2)),
   Vector3.new(-x,0,math.clamp(relative.Z,-size.Z/2,size.Z/2)),
   Vector3.new(math.clamp(relative.X,-size.X/2,size.X/2),0,z),
   Vector3.new(math.clamp(relative.X,-size.X/2,size.X/2),0,-z),
   Vector3.new(x,0,z),Vector3.new(-x,0,z),Vector3.new(x,0,-z),Vector3.new(-x,0,-z),
  })do
   local point=cf:PointToWorldSpace(offset);point=Vector3.new(point.X,position.Y,point.Z)
   local standing=self.Options.StandClear(point,unit)
   if standing and reachableWork(standing)and unreserved(standing)then
    point=standing
    local d=distance(point,position)
    if not score or d<score then best,score=point,d end
   end
  end
 end
 return best
end
-- Work Boats build water works from the nearest clear water; Builders use a standing point on land.
function Construction:workPoint(site,def,unit,options)
 if unit:GetAttribute("RTS_MovementLayer")then return self.Options.WaterPoint(unit,site,def)end
 return self:standPoint(site,def,unit,options)
end
function Construction:canWork(unit,site,def)
 local p=self.Options.Position(unit)
 if p and unit:GetAttribute("RTS_MovementLayer")then return self:workDistance(p,site,def)<=self.Options.Config.BuildRange+2 end
 return p and self:workDistance(p,site,def)<=self.Options.Config.BuildRange
  and self:outside(site,def,p)and math.abs(p.Y-site:GetPivot().Position.Y)<6
  and(not self.Options.Accessible or self.Options.Accessible(unit,site,def))
end
function Construction:approach(owner,unit,site,record,work,automatic)
 work.Moving=true;setWorking(unit,nil)
 task.spawn(function()
  local point=work.Point;local arrived=false;local deadline=os.clock()+(unit:GetAttribute("RTS_MovementLayer")and 45 or 15)
  for attempt=1,3 do
   if self.Workers[unit]~=work or not alive(unit)or unit:GetAttribute("RTS_CommandToken")~=work.Token then return end
   local remaining=deadline-os.clock();if remaining<=.5 then break end
   work.Point=point
   local function reached()
    local current=self.Options.Position(unit)
    return current and distance(current,point)<=2 and self:canWork(unit,site,record.Def)
   end
   local navigation=unit:GetAttribute("RTS_MovementLayer")and self.Options.SeaNavigation()or self.Options.Navigation
   if not navigation then break end
   arrived=navigation:move(unit,point,work.Token,.65,reached,unit:GetAttribute("RTS_MovementLayer")and remaining or math.min(remaining,6))
   if arrived and self:canWork(unit,site,record.Def)then break end
   arrived=false
   if self.Workers[unit]~=work or unit:GetAttribute("RTS_CommandToken")~=work.Token then return end
   work.Rejected[#work.Rejected+1]=point
   point=self:workPoint(site,record.Def,unit,{Rejected=work.Rejected})
   if not point then break end
   unit:SetAttribute("RTS_WorkStatus","Trying another side of the site")
   task.wait(.05)
  end
  if self.Workers[unit]~=work then return end
  work.Moving=false
  if not arrived then
   self:releaseUnit(unit);unit:SetAttribute("RTS_AutoBuildRetryAfter",os.clock()+5)
   if not automatic then self.Options.Info(owner,"A Builder could not reach the construction site. Clear a route and right-click the site to try again.")end
  elseif unit.Parent and unit:GetAttribute("RTS_CommandToken")==work.Token then
   unit:SetAttribute("RTS_Busy",true);setWorking(unit,site)
   unit:SetAttribute("RTS_WorkStatus","Building")
  end
 end)
end
function Construction:assist(owner,unit,site,automatic)
 local record=self.Sites[site]
 if not record or record.Owner.UserId~=owner.UserId or not alive(unit)
  or not self.Options.CanBuild(unit,site)or unit:GetAttribute("RTS_OwnerUserId")~=owner.UserId then return false end
 if self.Workers[unit]and self.Workers[unit].Site==site then return true end
 local count=0;for _ in record.Workers do count+=1 end
 if count>=self.Options.Config.MaxAssistBuilders then return false end
 local point=self:workPoint(site,record.Def,unit)
 if not point then unit:SetAttribute("RTS_WorkStatus","No accessible work position");return false end
 self:releaseUnit(unit)
 local token=self.Options.NewToken(unit)
 local work={Site=site,Token=token,Moving=false,Point=point,Rejected={},Recoveries=0}
 self.Workers[unit]=work;record.Workers[unit]=work
 unit:SetAttribute("RTS_AutoBuildRetryAfter",nil)
 unit:SetAttribute("RTS_WorkStatus","Approaching construction")
 local hum=unit:FindFirstChildOfClass("Humanoid");hum:MoveTo(unit:GetPivot().Position)
 unit:SetAttribute("RTS_Busy",true)
 if distance(point,self.Options.Position(unit))>.6 or not self:canWork(unit,site,record.Def)then
  self:approach(owner,unit,site,record,work,automatic)
 else setWorking(unit,site)end
 return true
end
function Construction:movingCount(site)
 local record=self.Sites[site];local count=0
 for u,work in record and record.Workers or{}do if alive(u)and work.Moving and u:GetAttribute("RTS_CommandToken")==work.Token then count+=1 end end
 return count
end
function Construction:cancelQueued(unit)
 for _,site in self.BuildQueues[unit]or{}do local r=self.Sites[site];if r then r.QueuedUntil115=nil;site:SetAttribute("RTS_BuildQueued115",nil)end end
 self.BuildQueues[unit]=nil
end
function Construction:prioritize(owner,unit,site)
 local old=self.Workers[unit];local prior=old and old.Site
 if not self:assist(owner,unit,site)then return false end
 local list=self.BuildQueues[unit]or{};self.BuildQueues[unit]=list
 for i=#list,1,-1 do if list[i]==prior or list[i]==site then table.remove(list,i)end end
 local current=self.Sites[site];if current then current.QueuedUntil115=nil;site:SetAttribute("RTS_BuildQueued115",nil)end
 if prior and prior~=site and self.Sites[prior]and #list<8 then
  table.insert(list,1,prior);local r=self.Sites[prior];r.QueuedUntil115=os.clock()+180;r.QueuedWorker115=unit;prior:SetAttribute("RTS_BuildQueued115",true)
 end
 return true
end
function Construction:queueCount(unit)return #(self.BuildQueues[unit]or{})end
function Construction:queued(site)
 local r=self.Sites[site]
 return r and r.QueuedUntil115 and r.QueuedUntil115>os.clock()and alive(r.QueuedWorker115)
end
function Construction:start(owner,site,def,primary,queued)
 local record={Owner=owner,Def=def,Workers=setmetatable({},{__mode="k"})}
 self.Sites[site]=record
 record.Connection=site.Destroying:Connect(function()self:release(site)end)
 if primary and queued and(primary:GetAttribute("RTS_Busy")==true or self.Workers[primary])then
  local list=self.BuildQueues[primary]or{};self.BuildQueues[primary]=list
  if #list>=8 then self:release(site);return false end
  list[#list+1]=site;record.QueuedUntil115=os.clock()+180;record.QueuedWorker115=primary
  site:SetAttribute("RTS_BuildQueued115",true);return true
 end
 -- A paid plan survives until an eligible Builder can reach a working position.
 if primary then self:assist(owner,primary,site)end
 local count=primary and self.Workers[primary]and self.Workers[primary].Site==site and 1 or 0
 for _,unit in ipairs(self.Options.Units:GetChildren())do
  if count>=self.Options.Config.MaxAssistBuilders then break end
  if unit~=primary and unit:GetAttribute("RTS_OwnerUserId")==owner.UserId
   and self.Options.CanBuild(unit,site)and alive(unit)
   and unit:GetAttribute("RTS_Busy")~=true and not self.Workers[unit]
   and self.Options.Idle(unit)then
   local p=self.Options.Position(unit)
   local anchor=unit:GetAttribute("RTS_AssistAnchor115")
   local inArea=typeof(anchor)~="Vector3"or distance(anchor,site:GetPivot().Position)<=self.Options.Config.BuildRange
   if inArea and p and self:workDistance(p,site,def)<=self.Options.Config.BuildRange and self:assist(owner,unit,site)then count+=1 end
  end
 end
 return true
end
function Construction:recruitNearby()
 if os.clock()<(self.NextScan or 0)then return end;self.NextScan=os.clock()+.65
 for unit,list in self.BuildQueues do
  if not alive(unit)then self:cancelQueued(unit)
  else
   while list[1]and(not self.Sites[list[1]]or not list[1].Parent or not self:queued(list[1]))do
    local site=table.remove(list,1);local r=self.Sites[site];if r then r.QueuedUntil115=nil;site:SetAttribute("RTS_BuildQueued115",nil)end
   end
   if list[1]and not self.Workers[unit]and unit:GetAttribute("RTS_Busy")~=true and self.Options.Idle(unit)then
    local site=list[1];local r=self.Sites[site]
    if self:assist(r.Owner,unit,site,true)then table.remove(list,1);r.QueuedUntil115=nil;site:SetAttribute("RTS_BuildQueued115",nil)end
   end
   if #list==0 then self.BuildQueues[unit]=nil end
  end
 end
 for _,unit in ipairs(self.Options.Units:GetChildren())do
  if alive(unit)and self.Options.IsWorker(unit)and not self.Workers[unit]
   and unit:GetAttribute("RTS_Busy")~=true and self.Options.Idle(unit)and(unit:GetAttribute("RTS_AutoBuildRetryAfter")or 0)<=os.clock()then
   local pos=self.Options.Position(unit);local candidates={}
   for site,record in pairs(self.Sites)do
    if site.Parent and site:GetAttribute("RTS_UnderConstruction")==true and record.Owner.UserId==unit:GetAttribute("RTS_OwnerUserId")then
     local count=0;for _ in pairs(record.Workers)do count+=1 end
     local d=pos and self:workDistance(pos,site,record.Def)
     local assist=unit:GetAttribute("RTS_AssistAnchor115")
     local inArea=typeof(assist)~="Vector3"or(Vector2.new(site:GetPivot().Position.X-assist.X,site:GetPivot().Position.Z-assist.Z)).Magnitude<=self.Options.Config.BuildRange
     if inArea and count<self.Options.Config.MaxAssistBuilders and d and d<=self.Options.Config.BuildRange
      and self.Options.CanBuild(unit,site)and(unit:GetAttribute("RTS_MovementLayer")or math.abs(pos.Y-site:GetPivot().Position.Y)<6)then
      candidates[#candidates+1]={Site=site,Record=record,Distance=d}
     end
    end
   end
   table.sort(candidates,function(a,b)
    if a.Distance~=b.Distance then return a.Distance<b.Distance end
    return tostring(a.Site:GetAttribute("RTS_NetworkId")or a.Site.Name)<tostring(b.Site:GetAttribute("RTS_NetworkId")or b.Site.Name)
   end)
   local assigned=false
   for i,candidate in ipairs(candidates)do
    if i>3 then break end
    if self:assist(candidate.Record.Owner,unit,candidate.Site,true)then assigned=true;break end
   end
   if not assigned and #candidates>0 then unit:SetAttribute("RTS_AutoBuildRetryAfter",os.clock()+5)end
  end
 end
end
function Construction:workers(site)
 self:recruitNearby()
 local record=self.Sites[site];if not record then return {}end
 local list,remove={},{}
 for unit,work in pairs(record.Workers)do
  if not alive(unit)or unit:GetAttribute("RTS_CommandToken")~=work.Token then remove[#remove+1]=unit
  else
   local working=not work.Moving and self:canWork(unit,site,record.Def)
   if not work.Moving and not working then
    work.Rejected[#work.Rejected+1]=work.Point
    local point=(work.Recoveries or 0)<2 and self:workPoint(site,record.Def,unit,{Rejected=work.Rejected})or nil
    if point then
     work.Recoveries=(work.Recoveries or 0)+1;work.Point=point
     unit:SetAttribute("RTS_WorkStatus","Repositioning around construction")
     self:approach(record.Owner,unit,site,record,work,true)
    else
     unit:SetAttribute("RTS_AutoBuildRetryAfter",os.clock()+5)
     remove[#remove+1]=unit;continue
    end
   elseif working then work.Recoveries=0;table.clear(work.Rejected)end
   unit:SetAttribute("RTS_Busy",true);setWorking(unit,working and site or nil);unit:SetAttribute("RTS_WorkStatus",working and"Building"or"Approaching construction")
   if working then list[#list+1]=unit end
  end
 end
 for _,unit in ipairs(remove)do self:releaseUnit(unit)end
 table.sort(list,function(a,b)return tostring(a:GetAttribute("RTS_NetworkId")or a.Name)<tostring(b:GetAttribute("RTS_NetworkId")or b.Name)end)
 return list
end
function Construction:evacuate(owner,site,def)
 local attempts=self.Evacuations[site]
 if not attempts then attempts=setmetatable({},{__mode="k"});self.Evacuations[site]=attempts end
 for _,unit in ipairs(self.Options.Units:GetChildren())do
  if alive(unit)and unit:GetAttribute("RTS_OwnerUserId")==owner.UserId
   and unit:GetAttribute("RTS_Busy")~=true and self.Options.Idle(unit)and(attempts[unit]or 0)<2 then
   local p=self.Options.Position(unit)
   if p and not self:outside(site,def,p)then
    local point=self:standPoint(site,def,unit)
    attempts[unit]=(attempts[unit]or 0)+1
    if point then
     local token=self.Options.NewToken(unit)
     task.spawn(function()self.Options.Navigation:move(unit,point,token,1.6,nil,10)end)
    end
   end
  end
 end
end
return Construction
